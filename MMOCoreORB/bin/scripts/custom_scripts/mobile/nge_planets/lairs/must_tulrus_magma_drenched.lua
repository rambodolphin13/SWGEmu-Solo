-- Solo (goal 7, nge_creatures2): lair for must_tulrus_magma_drenched
must_tulrus_magma_drenched_herd = Lair:new {
	mobiles = {{"must_tulrus_magma_drenched", 1}},
	spawnLimit = 8,
	buildingsVeryEasy = {},
	buildingsEasy = {},
	buildingsMedium = {},
	buildingsHard = {},
	buildingsVeryHard = {},
	buildingType = "none"
}

addLairTemplate("must_tulrus_magma_drenched_herd", must_tulrus_magma_drenched_herd)
