-- Living World: who is online, doing what, standing where. Pure functions of (seed, resident, local time).
-- Mirrors DevKit/swgkit/living.py (lwhash, sessions, online, pick_activity, assign, plan_checksum): change both
-- together, or `swg living who` and the server stop agreeing. See docs/living-world/LAYER-1-SPEC.md, section 4.2.

LivingWorldSchedule = {
	MODULUS = 2147483647,
	SHIFT_MINUTES = 20,

	windows = { evening = { 16, 23 }, daytime = { 8, 16 }, nightowl = { 20, 27 }, weekend = { 10, 23 } },

	-- archetype -> { activity, weight } in a fixed order (the order matters for the pick)
	weights = {
		dancer = { { "dance", 60 }, { "bar", 15 }, { "table", 10 }, { "starport", 10 }, { "plaza", 5 } },
		musician = { { "music", 60 }, { "bar", 20 }, { "table", 10 }, { "starport", 10 } },
		barfly = { { "table", 35 }, { "bar", 30 }, { "watch", 25 }, { "plaza", 10 } },
		crafter = { { "bazaar", 45 }, { "plaza", 25 }, { "bar", 15 }, { "starport", 15 } },
		hunter = { { "edge", 35 }, { "table", 25 }, { "bazaar", 20 }, { "starport", 20 } },
		traveller = { { "starport", 50 }, { "bar", 30 }, { "table", 20 } },
		medic = { { "med", 50 }, { "table", 30 }, { "plaza", 20 } },
		afk = { { "afk", 60 }, { "rp", 40 } },
	},

	-- activity -> venue, spot type (bazaar, plaza, edge and med have no venue yet: "elsewhere")
	activitySpot = {
		dance = { "cantina", "dance" }, afk = { "cantina", "dance" }, music = { "cantina", "music" },
		bar = { "cantina", "bar" }, table = { "cantina", "table" }, rp = { "cantina", "table" },
		watch = { "cantina", "watch" }, starport = { "starport", "wait" },
	},

	fallback = {
		dance = { "watch", "bar" }, music = { "watch", "bar" }, bar = { "table", "watch" },
		table = { "bar", "watch" }, watch = { "bar", "table" }, wait = {},
	},
}

function LivingWorldSchedule.hash(...)
	local parts = { ... }

	for i = 1, #parts, 1 do
		parts[i] = tostring(parts[i])
	end

	local s = table.concat(parts, ":")
	local h = 0

	for i = 1, #s, 1 do
		h = (h * 31 + string.byte(s, i)) % LivingWorldSchedule.MODULUS
	end

	return h
end

-- Local time as a table plus the unix time it came from, shifted by config clockOffsetHours
function LivingWorldSchedule.now(offsetHours)
	local t = os.time() + math.floor((offsetHours or 0) * 3600)
	return t, os.date("*t", t)
end

function LivingWorldSchedule.dayKey(t)
	return os.date("%Y%m%d", t)
end

function LivingWorldSchedule.isoWeekday(t)
	local wday = os.date("*t", t).wday -- Sunday = 1

	if (wday == 1) then
		return 7
	end

	return wday - 1
end

function LivingWorldSchedule.sessions(seed, res, t)
	local sched = res.schedule

	if (sched == "always") then
		return { { 0, 1440 } }
	end

	local hash = LivingWorldSchedule.hash
	local key = LivingWorldSchedule.dayKey(t)
	local weekend = LivingWorldSchedule.isoWeekday(t) >= 6
	local n

	if (sched == "weekend") then
		if (weekend) then
			n = 2 + hash(seed, res.id, key, "n") % 2
		else
			n = hash(seed, res.id, key, "n") % 2
		end
	elseif (sched == "evening" or sched == "nightowl") then
		n = 2 + hash(seed, res.id, key, "n") % 2
	else
		n = 1 + hash(seed, res.id, key, "n") % 3
	end

	local window = LivingWorldSchedule.windows[sched]
	local lo, hi = window[1], window[2]
	local part = ((hi - lo) * 60) // math.max(n, 1)
	local out = {}

	for i = 0, n - 1, 1 do
		local start = lo * 60 + i * part + hash(seed, res.id, key, "s", i) % part
		local length = 60 + hash(seed, res.id, key, "d", i) % 151
		table.insert(out, { start, start + length })
	end

	return out
end

function LivingWorldSchedule.isOnline(seed, res, t)
	local lt = os.date("*t", t)
	local m = lt.hour * 60 + lt.min
	m = m - m % LivingWorldSchedule.SHIFT_MINUTES

	for _, s in ipairs(LivingWorldSchedule.sessions(seed, res, t)) do
		if (s[1] <= m and m < s[2]) then
			return true
		end
	end

	for _, s in ipairs(LivingWorldSchedule.sessions(seed, res, t - 86400)) do
		if (s[1] <= m + 1440 and m + 1440 < s[2]) then
			return true
		end
	end

	return false
end

function LivingWorldSchedule.shiftIndex(t)
	local lt = os.date("*t", t)
	return (lt.hour * 60 + lt.min) // LivingWorldSchedule.SHIFT_MINUTES
end

function LivingWorldSchedule.pickActivity(seed, res, key, shift)
	local tbl = LivingWorldSchedule.weights[res.archetype]
	local total = 0

	for _, e in ipairs(tbl) do
		total = total + e[2]
	end

	local r = LivingWorldSchedule.hash(seed, res.id, key, shift, "a") % total

	for _, e in ipairs(tbl) do
		if (r < e[2]) then
			return e[1]
		end

		r = r - e[2]
	end

	return tbl[#tbl][1]
end

-- Returns a list, in roster order, of { res = resident, activity, venue (or nil), spot (index or nil) } for every
-- online resident.
function LivingWorldSchedule.assign(roster, venues, t)
	local seed = roster.seed
	local key = LivingWorldSchedule.dayKey(t)
	local shift = LivingWorldSchedule.shiftIndex(t)
	local used, count, plan = {}, {}, {}

	for name, _ in pairs(venues) do
		used[name] = {}
		count[name] = 0
	end

	for _, res in ipairs(roster.residents) do
		if (LivingWorldSchedule.isOnline(seed, res, t)) then
			local act = LivingWorldSchedule.pickActivity(seed, res, key, shift)
			local vs = LivingWorldSchedule.activitySpot[act]
			local venue, spot = nil, nil

			if (vs ~= nil and venues[vs[1]] ~= nil and count[vs[1]] < venues[vs[1]].cap) then
				local types = { vs[2] }

				for _, f in ipairs(LivingWorldSchedule.fallback[vs[2]] or {}) do
					table.insert(types, f)
				end

				for _, wanted in ipairs(types) do
					for i, s in ipairs(venues[vs[1]].spots) do
						if (s.type == wanted and not used[vs[1]][i]) then
							spot = i
							break
						end
					end

					if (spot ~= nil) then
						break
					end
				end

				if (spot ~= nil) then
					venue = vs[1]
					used[venue][spot] = true
					count[venue] = count[venue] + 1
				end
			end

			table.insert(plan, { res = res, activity = act, venue = venue, spot = spot })
		end
	end

	return plan
end

function LivingWorldSchedule.checksum(plan)
	local parts = {}

	for _, p in ipairs(plan) do
		if (p.venue ~= nil) then
			table.insert(parts, p.res.id .. "," .. p.venue .. "," .. p.spot .. ";")
		end
	end

	return LivingWorldSchedule.hash(table.concat(parts))
end

-- Progression (spec section 4.3), faked from the calendar. Same integer maths as DevKit living.level(), so the two
-- agree exactly (`swg living verify` checks `lw levels <t>`). 90 = master of the resident's profession.
LivingWorldSchedule.LEVEL_CAP = 90
LivingWorldSchedule.LEVEL_SHARE = { evening = 30, daytime = 25, nightowl = 30, weekend = 15, always = 100 }

function LivingWorldSchedule.level(roster, res, t)
	local days = math.max(0, math.floor((t - roster.epoch) / 86400))
	local growth100 = math.floor(res.growth * 100 + 0.5)
	local gain = math.floor(growth100 * days * (LivingWorldSchedule.LEVEL_SHARE[res.schedule] or 25) / 10000)
	return math.min(LivingWorldSchedule.LEVEL_CAP, res.startLevel + gain)
end
