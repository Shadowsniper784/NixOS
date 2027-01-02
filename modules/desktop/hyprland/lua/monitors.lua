hl.monitor({
	output = "",
	mode = "preferred",
	position = "auto",
	scale = 1,
})
hl.monitor({
	output = "desc:BNQ BenQ EW277HDR 99J01861SL0",
	mode = "preferred",
	position = "auto-right",
	scale = 1,
})
hl.monitor({
	output = "desc:Microstep MAG 271QP X28 0x01010101",
	mode = "2560x1440@280",
	position = "0x0",
	scale = 1.25,
})
hl.monitor({
	output = "desc:BNQ BenQ xl2420t 99D06760SL0",
	mode = "preferred",
	position = "-1080x-400",
	scale = 1,
	transform = 3,
})

-- Binds workspaces to my monitors (find desc with: hyprctl monitors)
hl.workspace_rule({ workspace = "1", persistent = true, monitor = "desc:Microstep MAG 271QP X28 0x01010101", default = true })
hl.workspace_rule({ workspace = "2", persistent = true, monitor = "desc:Microstep MAG 271QP X28 0x01010101" })
hl.workspace_rule({ workspace = "3", persistent = true, monitor = "desc:Microstep MAG 271QP X28 0x01010101" })
hl.workspace_rule({ workspace = "4", persistent = true, monitor = "desc:Microstep MAG 271QP X28 0x01010101" })
hl.workspace_rule({ workspace = "5", persistent = true, monitor = "desc:BNQ BenQ EW277HDR 99J01861SL0", default = true })
hl.workspace_rule({ workspace = "6", persistent = true, monitor = "desc:BNQ BenQ EW277HDR 99J01861SL0" })
hl.workspace_rule({ workspace = "7", persistent = true, monitor = "desc:BNQ BenQ EW277HDR 99J01861SL0" })
hl.workspace_rule({ workspace = "8", persistent = true, monitor = "desc:BNQ BenQ xl2420t 99D06760SL0", default = true })
hl.workspace_rule({ workspace = "9", persistent = true, monitor = "desc:BNQ BenQ xl2420t 99D06760SL0" })
hl.workspace_rule({ workspace = "10", persistent = true, monitor = "desc:Microstep MAG 271QP X28 0x01010101" })
