--!strict
return function(registry)
	registry:RegisterType(
		"numberStat",
		registry.Cmdr.Util.MakeEnumType("Number Stat", {
			"coins",
			"playtimeSeconds",
		})
	)
end
