pragma Singleton

import Quickshell
import Quickshell.Io
import QtQml
import Qt.labs.qmlmodels // For ListModel if we decide to use it, otherwise keep 'var'

Singleton {
    id: root

    property var containers: []
    property var containerStats: ({})

    signal refreshComplete()
    signal dockerCommandError(string command, string errorMessage)

    function refresh(): void {
        listContainersProcess.running = true;
    }

    function startContainer(id: string): void {
        execCommand(`docker start ${id}`);
    }

    function stopContainer(id: string): void {
        execCommand(`docker stop ${id}`);
    }

    function restartContainer(id: string): void {
        execCommand(`docker restart ${id}`);
    }

    function pauseContainer(id: string): void {
        execCommand(`docker pause ${id}`);
    }

    function unpauseContainer(id: string): void {
        execCommand(`docker unpause ${id}`);
    }

    function removeContainer(id: string): void {
        execCommand(`docker rm ${id}`);
        this.containers = this.containers.filter(c => c.id !== id);
    }

    function killContainer(id: string): void {
        execCommand(`docker kill ${id}`);
    }

    function execShell(id: string): void {
        execCommand(`kitty -e docker exec -it ${id} /bin/sh`);
    }

    function viewLogs(id: string): void {
        execCommand(`kitty -e docker logs -f ${id}`);
    }

    function execCommand(cmd: string): void {
        const proc = Qt.createQmlObject(`
            import Quickshell.Io
            Process {
                running: true
                command: ["sh", "-c", "${cmd}"]
                onExited: {
                    destroy();
                }
            }
        `, root);

        proc.exited.connect(() => {
            Qt.callLater(refresh);
        });
    }

    /**
     * Parses the 'RunningFor' string from docker ps output to get a clean duration.
     * Examples: "17 minutes ago" -> "17m", "3 hours ago" -> "3h", "Less than a second" -> "<1s"
     * This function is *not* calculating uptime, but extracting the existing uptime from Docker's output.
     */
    function parseRunningForDuration(runningFor: string): string {
        if (!runningFor || runningFor.toLowerCase() === "less than a second") {
            return "<1s";
        }

        const parts = runningFor.split(' '); // e.g., ["17", "minutes", "ago"]

        if (parts.length >= 2) {
            const value = parseInt(parts[0]);
            const unit = parts[1].toLowerCase();

            if (isNaN(value)) return runningFor; // Fallback

            if (unit.startsWith("second")) return `${value}s`;
            if (unit.startsWith("minute")) return `${value}m`;
            if (unit.startsWith("hour")) return `${value}h`;
            if (unit.startsWith("day")) return `${value}d`;
            if (unit.startsWith("week")) return `${value}w`;
            if (unit.startsWith("month")) return `${value}M`; // Capital M for month
            if (unit.startsWith("year")) return `${value}y`;
        }
        return runningFor; // Fallback to original string if parsing fails
    }

    /**
     * Parses the ports string from docker ps output.
     * Example: "0.0.0.0:8080->80/tcp, [::]:8080->80/tcp"
     * Returns an array of port objects.
     */
    function parsePorts(portsString: string): var {
        if (!portsString || portsString === "None" || portsString.trim() === "") return [];

        const parsedPorts = [];
        const mappings = portsString.split(', ');

        for (const mapping of mappings) {
            const portInfo = {};
            const parts = mapping.split('->'); // e.g., ["0.0.0.0:8080", "80/tcp"]

            if (parts.length === 2) {
                const hostPart = parts[0];
                const containerPart = parts[1];

                let hostIP = "";
                let hostPort = 0;
                let isIPv6 = false;

                if (hostPart.startsWith('[') && hostPart.includes(']:')) {
                    const ipEndIndex = hostPart.indexOf(']:');
                    hostIP = hostPart.substring(1, ipEndIndex);
                    hostPort = parseInt(hostPart.substring(ipEndIndex + 2));
                    isIPv6 = true;
                } else if (hostPart.includes(':')) {
                    const lastColonIndex = hostPart.lastIndexOf(':');
                    hostIP = hostPart.substring(0, lastColonIndex);
                    hostPort = parseInt(hostPart.substring(lastColonIndex + 1));
                } else {
                    // This case is less common for exposed ports, but can happen for container-only ports
                    hostIP = "0.0.0.0"; // Default
                    hostPort = parseInt(hostPart);
                }

                const protocolIndex = containerPart.indexOf('/');
                const containerPort = parseInt(containerPart.substring(0, protocolIndex));
                const protocol = containerPart.substring(protocolIndex + 1);

                // Check for valid numbers before pushing
                if (!isNaN(hostPort) && !isNaN(containerPort)) {
                    parsedPorts.push({
                        hostIP: hostIP || "0.0.0.0",
                        hostPort: hostPort,
                        containerPort: containerPort,
                        protocol: protocol,
                        isIPv6: isIPv6
                    });
                } else {
                    console.warn("Skipping invalid port mapping:", mapping);
                }
            } else if (parts.length === 1 && !isNaN(parseInt(parts[0]))) {
                // Handle cases like "80/tcp" where there's no host mapping
                const protocolIndex = parts[0].indexOf('/');
                const containerPort = parseInt(parts[0].substring(0, protocolIndex));
                const protocol = parts[0].substring(protocolIndex + 1);

                if (!isNaN(containerPort)) {
                     parsedPorts.push({
                        hostIP: "", // No host IP mapped
                        hostPort: 0, // No host port mapped
                        containerPort: containerPort,
                        protocol: protocol,
                        isIPv6: false
                    });
                }
            }
        }
        return parsedPorts;
    }


    /**
     * Formats bytes into human-readable units (B, KB, MB, GB, TB).
     * @param bytes A string representation of bytes.
     * @returns A formatted string, e.g., "1.5 MB".
     */
    function formatBytes(bytes: string): string {
        const b = parseFloat(bytes);
        if (isNaN(b) || b < 0) return "0 B";

        const units = ["B", "KB", "MB", "GB", "TB", "PB"];
        let i = 0;
        let size = b;

        while (size >= 1024 && i < units.length - 1) {
            size /= 1024;
            i++;
        }

        return `${size.toFixed(1)} ${units[i]}`;
    }

    Process {
        id: listContainersProcess

        command: ["docker", "ps", "-a", "--format", "{{json .}}"]

        stdout: SplitParser {
            onRead: data => {
                try {
                    const containersList = root.containers ?? [];

                    const lines = data.trim().split('\n');

                    for (const line of lines) {
                        if (!line.trim()) continue;

                        try {
                            JSON.parse(line);
                        } catch (e) {
                            console.warn("Skipping invalid JSON line from docker ps:", line);
                            continue;
                        }
                        const container = JSON.parse(line);

                        let index = containersList.findIndex(c => c.id === container.ID);

                        if (index !== -1) {
                            containersList.splice(index, 1);
                        }

                        containersList.push({
                            id: container.ID,
                            name: container.Names,
                            image: container.Image,
                            state: container.State.toLowerCase(),
                            status: container.Status,
                            ports: root.parsePorts(container.Ports),
                            // Using the new, more accurate duration parsing from RunningFor
                            uptimeDuration: root.parseRunningForDuration(container.RunningFor),
                            // Keep the original string as well if needed for display
                            uptimeString: container.RunningFor,
                            createdAt: container.CreatedAt,
                            command: container.Command,
                            size: container.Size,
                            labels: container.Labels,
                            stats: root.containerStats[container.ID] || {}
                        });
                    }

                    root.containers = containersList;

                    if (containersList.length > 0) {
                        statsProcess.running = true;
                    } else {
                        root.containerStats = {};
                        root.refreshComplete();
                    }
                } catch (e) {
                    console.error("Error parsing docker ps output:", e.message);
                    root.dockerCommandError("docker ps", e.message);
                }
            }
        }

        onExited: exitCode => {
            if (exitCode !== 0) {
                console.error("docker ps exited with code:", exitCode, "Stderr:", listContainersProcess.stderr.readAll());
                root.dockerCommandError("docker ps", listContainersProcess.stderr.readAll());
            }
            if (!statsProcess.running && root.containers.length === 0) {
                 root.refreshComplete();
            }
        }
    }

    Process {
        id: statsProcess

        command: ["docker", "stats", "--no-stream", "--format", "{{json .}}"]

        stdout: SplitParser {
            onRead: data => {
                try {
                    const currentStats = {};
                    const lines = data.trim().split('\n');

                    for (const line of lines) {
                        if (!line.trim()) continue;

                        const stat = JSON.parse(line);
                        currentStats[stat.ID] = {
                            cpu: stat.CPUPerc,
                            memoryUsed: root.formatBytes(stat.MemUsage.split('/')[0].trim()),
                            memoryTotal: root.formatBytes(stat.MemUsage.split('/')[1].trim()),
                            memoryPercent: parseFloat(stat.MemPerc),
                            networkRx: root.formatBytes(stat.NetIO.split('/')[0].trim()),
                            networkTx: root.formatBytes(stat.NetIO.split('/')[1].trim()),
                            blockRead: root.formatBytes(stat.BlockIO.split('/')[0].trim()),
                            blockWrite: root.formatBytes(stat.BlockIO.split('/')[1].trim()),
                            pids: parseInt(stat.PIDs)
                        };
                    }

                    root.containerStats = currentStats;

                    const updatedContainers = root.containers.map(c => {
                        c.stats = currentStats[c.id] || {};
                        return c
                    });

                    root.containers = updatedContainers;
                    root.refreshComplete();
                } catch (e) {
                    console.error("Error parsing docker stats output:", e.message);
                    root.dockerCommandError("docker stats", e.message);
                    root.refreshComplete();
                }
            }
        }
        onExited: exitCode => {
            if (exitCode !== 0) {
                console.error("docker stats exited with code:", exitCode, "Stderr:", statsProcess.stderr.readAll());
                root.dockerCommandError("docker stats", statsProcess.stderr.readAll());
            }
            root.refreshComplete();
        }
    }

    Component.onCompleted: refresh()
}