--!strict
return {
	Name = "setstat",
	Aliases = { "setStat", "stat" },
	Description = "Sets a numeric player data stat (coins, playtimeSeconds).",
	Group = "Admin",
	Args = {
		{
			Type = "players",
			Name = "Players",
			Description = "Players to modify. Use . for yourself.",
		},
		{
			Type = "numberStat",
			Name = "Stat",
			Description = "Which stat to set.",
		},
		{
			Type = "number",
			Name = "Value",
			Description = "New value.",
		},
	},
}
