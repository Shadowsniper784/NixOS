pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    // CPU properties
    property real cpuPerc: 0
    property real cpuTemp: 0 // Average from /sys/class/thermal
    property real packageTemp: 0 // Specific "Package id 0" temp from coretemp
    property var coreTemps: [] // Array of individual core temps
    property int lastCpuIdle: 0
    property int lastCpuTotal: 0

    // GPU properties
    property real gpuPerc: 0
    property real gpuTemp: 0 // Average from PCI adapter

    // Memory properties
    property int memUsed: 0
    property int memTotal: 0
    readonly property real memPerc: memTotal > 0 ? memUsed / memTotal : 0

    // Storage properties
    property int storageUsed: 0
    property int storageTotal: 0
    readonly property real storagePerc: storageTotal > 0 ? storageUsed / storageTotal : 0
    property real nvmeTemp: 0 // NVMe composite temperature

    // Fan properties
    property real cpuFanRpm: 0
    property real gpuFanRpm: 0
    property var fanPwm: [] // Array of PWM percentages

    // Battery properties
    property real batteryVoltage: 0
    property real batteryCurrent: 0
    property real batteryTemp: 0

    // Ambient properties
    property var ambientTemps: [] // Array of ambient temperatures

    // Utility function to format KiB to MiB/GiB/TiB
    function formatKib(kib: int): var {
        const mib = 1024;
        const gib = 1024 ** 2;
        const tib = 1024 ** 3;

        if (kib >= tib)
            return {
                value: kib / tib,
                unit: "TiB"
            };
        if (kib >= gib)
            return {
                value: kib / gib,
                unit: "GiB"
            };
        if (kib >= mib)
            return {
                value: kib / mib,
                unit: "MiB"
            };
        return {
            value: kib,
            unit: "KiB"
        };
    }

    // Main timer to trigger updates
    Timer {
        running: true
        interval: 3000 // Update every 3 seconds
        repeat: true
        onTriggered: {
            stat.reload(); // /proc/stat
            meminfo.reload(); // /proc/meminfo
            storage.running = true; // df
            cpuThermalTemp.running = true; // /sys/class/thermal/
            gpuUsage.running = true; // /sys/class/drm/
            sensorReader.running = true; // `sensors` command for various data
        }
    }

    // FileView for CPU statistics (/proc/stat)
    FileView {
        id: stat
        path: "/proc/stat"
        onLoaded: {
            const data = text().match(
                /^cpu\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)/
            );
            if (data) {
                const stats = data.slice(1).map(n => parseInt(n, 10));
                const total = stats.reduce((a, b) => a + b, 0);
                const idle = stats[3];

                const totalDiff = total - root.lastCpuTotal;
                const idleDiff = idle - root.lastCpuIdle;
                root.cpuPerc = totalDiff > 0 ? 1 - idleDiff / totalDiff : 0;

                root.lastCpuTotal = total;
                root.lastCpuIdle = idle;
            }
        }
    }

    // FileView for memory information (/proc/meminfo)
    FileView {
        id: meminfo
        path: "/proc/meminfo"
        onLoaded: {
            const data = text();
            root.memTotal =
                parseInt(data.match(/MemTotal: *(\d+)/)?.[1], 10) || 1;
            root.memUsed =
                (root.memTotal -
                    parseInt(data.match(/MemAvailable: *(\d+)/)?.[1], 10)) ||
                0;
        }
    }

    // Process for storage usage (df)
    Process {
        id: storage
        running: true
        command: ["sh", "-c", "df -k | grep '^/dev/' | awk '{print $3, $4}'"] // -k for 1KB blocks
        stdout: SplitParser {
            splitMarker: "" // Ensure all data is read
            onRead: data => {
                let used = 0;
                let avail = 0;
                for (const line of data.trim().split("\n")) {
                    const [u, a] = line.split(" ");
                    used += parseInt(u, 10);
                    avail += parseInt(a, 10);
                }
                root.storageUsed = used; // in 1KB blocks
                root.storageTotal = used + avail; // in 1KB blocks
            }
        }
    }

    // Process for CPU average temperature (/sys/class/thermal)
    Process {
        id: cpuThermalTemp
        running: true
        command: ["fish", "-c", "cat /sys/class/thermal/thermal_zone*/temp | string join ' '"]
        stdout: SplitParser {
            onRead: data => {
                const temps = data.trim().split(" ");
                const sum = temps.reduce((acc, d) => acc + parseInt(d, 10), 0);
                root.cpuTemp = sum / temps.length / 1000; // Convert to Celsius
            }
        }
    }

    // Process for GPU usage percentage (/sys/class/drm)
    Process {
        id: gpuUsage
        running: true
        command: ["sh", "-c", "cat /sys/class/drm/card*/device/gpu_busy_percent"]
        stdout: SplitParser {
            splitMarker: ""
            onRead: data => {
                const percs = data.trim().split("\n");
                const sum = percs.reduce((acc, d) => acc + parseInt(d, 10), 0);
                root.gpuPerc = sum / percs.length / 100; // Convert to percentage [0.0 - 1.0]
            }
        }
    }

    // Process to run `sensors` and parse complex output
    Process {
        id: sensorReader
        running: true
        command: ["sh", "-c", "sensors | jq -nRc '[inputs]'"] // Read sensors output as JSON array of lines
        stdout: SplitParser {
            onRead: data => {
                const lines = JSON.parse(data);

                // Reset values before populating
                root.cpuFanRpm = 0;
                root.gpuFanRpm = 0;
                root.ambientTemps = [];
                root.batteryVoltage = 0;
                root.batteryTemp = 0;
                root.batteryCurrent = 0;
                root.packageTemp = 0;
                root.coreTemps = [];
                root.nvmeTemp = 0;
                root.fanPwm = [];

                let currentSection = null;
                let pciTempSum = 0;
                let pciTempCount = 0;
                let eligiblePci = false; // For GPU Temp

                for (const line of lines) {
                    if (line.includes("Adapter:")) {
                        // Reset eligible flag for PCI adapter
                        eligiblePci = line.includes("Adapter: PCI adapter");
                        continue;
                    }
                    if (line.trim() === "") {
                        currentSection = null;
                        eligiblePci = false; // Reset on empty line to prevent false positives
                        continue;
                    }

                    // Identify sections based on adapter names from the input data
                    if (line.startsWith("coretemp-isa")) currentSection = "coretemp";
                    else if (line.startsWith("dell_ddv-virtual"))
                        currentSection = "dell_ddv";
                    else if (line.startsWith("BAT0-acpi")) currentSection = "battery";
                    else if (line.startsWith("nvme-pci")) currentSection = "nvme";
                    else if (line.startsWith("dell_smm-isa"))
                        currentSection = "dell_smm";

                    // --- Parse GPU Temps (PCI adapter) ---
                    if (eligiblePci) {
                        const match = line.match(
                            /^(Composite|temp[0-9]+|GPU core|edge):\s+\+([0-9]+\.[0-9]+)°C/
                        );
                        if (match) {
                            pciTempSum += parseFloat(match[2]);
                            pciTempCount++;
                        }
                    }

                    // --- Parse coretemp (CPU Cores & Package) ---
                    if (currentSection === "coretemp") {
                        const packageMatch = line.match(
                            /^Package id 0:\s+\+([0-9]+\.[0-9]+)°C/
                        );
                        if (packageMatch) root.packageTemp = parseFloat(packageMatch[1]);
                        const coreMatch = line.match(
                            /^Core \d+:\s+\+([0-9]+\.[0-9]+)°C/
                        );
                        if (coreMatch) root.coreTemps.push(parseFloat(coreMatch[1]));
                    }

                    // --- Parse dell_ddv (CPU/Video Fan, Ambient) ---
                    if (currentSection === "dell_ddv") {
                        const cpuFanMatch = line.match(/^CPU Fan:\s+([0-9]+) RPM/);
                        if (cpuFanMatch) root.cpuFanRpm = parseInt(cpuFanMatch[1]);
                        const gpuFanMatch = line.match(/^Video Fan:\s+([0-9]+) RPM/);
                        if (gpuFanMatch) root.gpuFanRpm = parseInt(gpuFanMatch[1]);
                        const ambMatch = line.match(/Ambient:\s+\+([0-9]+\.[0-9]+)°C/);
                        if (ambMatch) root.ambientTemps.push(parseFloat(ambMatch[1]));
                    }

                    // --- Parse BAT0-acpi (Battery) ---
                    if (currentSection === "battery") {
                        const volt = line.match(/^in0:\s+([0-9]+\.[0-9]+)/);
                        if (volt) root.batteryVoltage = parseFloat(volt[1]);
                        const curr = line.match(/^curr1:\s+([0-9]+\.[0-9]+)/);
                        if (curr) root.batteryCurrent = parseFloat(curr[1]);
                        const temp = line.match(/^temp:\s+\+([0-9]+\.[0-9]+)°C/);
                        if (temp) root.batteryTemp = parseFloat(temp[1]);
                    }

                    // --- Parse nvme-pci (NVMe SSD temp) ---
                    if (currentSection === "nvme") {
                        const nvmeMatch = line.match(
                            /^Composite:\s+\+([0-9]+\.[0-9]+)°C/
                        );
                        if (nvmeMatch) root.nvmeTemp = parseFloat(nvmeMatch[1]);
                    }

                    // --- Parse dell_smm (Fan RPMs and PWM) ---
                    if (currentSection === "dell_smm") {
                        // This adapter also reports fans and temps, might be redundant with dell_ddv
                        // Prioritize dell_ddv if available for named fans.
                        // However, this one has PWM.
                        const fan1Match = line.match(/^fan1:\s+([0-9]+) RPM/);
                        if (fan1Match && root.cpuFanRpm === 0)
                            root.cpuFanRpm = parseInt(fan1Match[1]);
                        const fan2Match = line.match(/^fan2:\s+([0-9]+) RPM/);
                        if (fan2Match && root.gpuFanRpm === 0)
                            root.gpuFanRpm = parseInt(fan2Match[1]);

                        const pwmMatch = line.match(/^pwm([0-9]+):\s+([0-9]+)%/);
                        if (pwmMatch) {
                            // Ensure fanPwm is an array before pushing
                            if (!Array.isArray(root.fanPwm)) root.fanPwm = [];
                            root.fanPwm.push({
                                id: parseInt(pwmMatch[1]),
                                percent: parseInt(pwmMatch[2])
                            });
                        }
                    }
                }
                root.gpuTemp = pciTempCount > 0 ? pciTempSum / pciTempCount : 0;
            }
        }
    }
}