-- Set false to disable fishing
fishingEnabled = true

fishTypes = {"blackfish", "blowfish", "bluefish", "faa", "laa", "ray", "striped"}

fishColors = {
	{"corellia", 61},
	{"dantooine", 51},
	{"dathomir", 21},
	{"endor", 32},
	{"lok", 8},
	{"naboo", 14},
	{"rori", 55},
	{"talus", 0},
	{"tatooine", 7},
	{"yavin4", 41},
}

-- Solo: custom planets join once their zone is enabled (docs/planets/ADDING-A-PLANET.md)
dofile("scripts/managers/planet/zones_enabled.lua")
if ZoneEnabledInConfig("zeltros") then
	table.insert(fishColors, {"zeltros", 14}) -- Naboo's colour
end
if ZoneEnabledInConfig("chandrila") then
	table.insert(fishColors, {"chandrila", 61}) -- Corellia's colour
end
if ZoneEnabledInConfig("hutta") then
	table.insert(fishColors, {"hutta", 41}) -- Yavin IV's colour (swamp)
end

fishLengths = {
	{"blackfish", 25.0},
	{"blowfish", 15.0},
	{"bluefish", 30.0},
	{"faa", 30.0},
	{"laa", 30.0},
	{"ray", 35.0},
	{"striped", 40.0},
 }

fishingActions = {"None", "Tug Up", "Tug Right", "Tug Left", "Small Reel", "Stop Fishing"}

fishingStates = {"Nothing", "Waiting.....", "Snagged", "Nibble...", "BITE!", "CAUGHT SOMETHING!"}

baitStatus = {"Fresh", "Soggy", "Mush"}