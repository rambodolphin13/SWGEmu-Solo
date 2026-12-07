-- World event: Tusken Raid on Mos Eisley
-- Example event. Plain data, read by WorldEventRunner when the event starts.
return {
	title = "Tusken Raid on Mos Eisley",
	about = "Three waves of Tusken Raiders hit the edge of Mos Eisley; a war master leads the last wave.",
	planet = "tatooine",
	x = 3600,
	y = -4400,
	radius = 30,
	range = 200,
	duration = 1800,
	galaxy = true,
	announce = {
		start = "Tusken Raiders have been sighted moving on Mos Eisley!",
		finish = "The Tusken raid on Mos Eisley has been broken.",
		expire = "The Tusken Raiders have withdrawn into the Jundland Wastes.",
	},
	waves = {
		{
			delay = 10,
			announce = "Tusken scouts open fire on the outskirts!",
			spawns = {
				{ template = "tusken_raider", count = 5 },
				{ template = "tusken_sniper", count = 2 },
			},
		},
		{
			after = "cleared",
			delay = 20,
			announce = "A second band of Tuskens charges in!",
			spawns = {
				{ template = "tusken_warrior", count = 5 },
				{ template = "tusken_raider", count = 3 },
			},
		},
		{
			after = "cleared",
			delay = 20,
			announce = "The Tusken war master has come to lead the raid himself!",
			spawns = {
				{ template = "tusken_war_master", count = 1, name = "Raid War Master", dx = 0, dy = 0 },
				{ template = "tusken_warrior", count = 4 },
			},
		},
	},
	rewards = {
		credits = 1500,
		loot = {
			{ group = "tusken_common", level = 40, chance = 100, count = 2 },
			{ group = "armor_attachments", level = 40, chance = 25, count = 1 },
		},
		message = "Mos Eisley thanks you for breaking the Tusken raid.",
	},
}
