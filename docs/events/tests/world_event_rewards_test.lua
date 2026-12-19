-- World event rewards (ISSUES SWG-151): each participant is paid at most once per run, also when the payment loop
-- fails part-way and the run is read again, and a player without a player object does not stop the loop.
--
-- Runs outside core3 with stand-ins for the engine calls. From the SWGEmu-Solo root, any Lua 5.3:
--   lua5.3 docs/events/tests/world_event_rewards_test.lua [path to world_event_runner.lua]

local runnerPath = arg and arg[1] or "MMOCoreORB/bin/scripts/custom_scripts/world_events/world_event_runner.lua"

-- Engine stand-ins -------------------------------------------------------------------------------------
local store, players = {}, {}

ScreenPlay = {}
function ScreenPlay:new(o) setmetatable(o, { __index = self }); return o end
function registerScreenPlay() end
function logLua() end
function createEvent() end
LT_LOG, LT_WARNING = 1, 2
function writeStringData(k, v) store[k] = v end
function readStringData(k) return store[k] or "" end
function deleteStringData(k) store[k] = nil end
function writeData(k, v) store[k] = v end
function readData(k) return store[k] or 0 end
function getRandomNumber(a) return a end
function createLoot(inv) inv.owner.items = inv.owner.items + 1 end
function getSceneObject(oid) return players[oid] end

function SceneObject(p)
	return { isPlayerCreature = function() return true end, getObjectID = function() return p.oid end }
end

function CreatureObject(p)
	return {
		getFirstName = function() return p.name end,
		addCashCredits = function(_, n) p.cash = p.cash + n end,
		getSlottedObject = function() return { owner = p } end,
		getPlayerObject = function() return p.ghost end,
		sendSystemMessage = function(_, text)
			if p.failOnMessage and not text:find("^wev%-") then error("message failed for " .. p.name) end
		end,
	}
end

function PlayerObject(g)
	if g == nil then error("PlayerObject(nil)") end
	return { isPrivileged = function() return g.privileged == true end }
end

dofile(runnerPath)

-- Test helpers -----------------------------------------------------------------------------------------
local pass, fail = 0, 0
local function eq(got, want, what)
	if got == want then
		pass = pass + 1
	else
		fail = fail + 1
		print(string.format("  FAIL %s (got %s, want %s)", what, tostring(got), tostring(want)))
	end
end

local function player(oid, name, opts)
	local p = { oid = oid, name = name, cash = 0, items = 0, ghost = {} }
	for k, v in pairs(opts or {}) do p[k] = v end
	players[oid] = p
	return p
end

local function newRun(id, list)
	local run = { id = id, name = "test_event", participants = {},
		def = { rewards = { credits = 100, message = "You helped.", loot = { { group = "junk", count = 2 } } } } }
	for _, p in ipairs(list) do run.participants[tostring(p.oid)] = p.name end
	return run
end

local function reset() store, players = {}, {} end

-- Cases ------------------------------------------------------------------------------------------------
reset()
do
	local a, b = player(11, "Ana"), player(12, "Bo")
	local run = newRun("r1", { a, b })
	local given = WorldEventRunner:giveRewards(run)
	eq(given.players, 2, "normal: two players counted")
	eq(given.credits, 200, "normal: 200 credits logged")
	eq(given.items, 4, "normal: 4 items logged")
	eq(a.cash, 100, "normal: Ana paid once")
	eq(b.cash, 100, "normal: Bo paid once")

	local again = WorldEventRunner:giveRewards(run)
	eq(a.cash + b.cash, 200, "second call on the same run pays nothing")
	eq(again.players, 0, "second call counts nobody")

	local saved = WorldEventRunner:loadTable("wev:run:r1")
	eq(saved ~= nil and saved.paid ~= nil and saved.paid["11"] == true and saved.paid["12"] == true, true,
		"the saved run remembers who was paid")
	if saved ~= nil then
		WorldEventRunner:giveRewards(saved)
	end
	eq(a.cash + b.cash, 200, "a run read back from the store pays nothing more")
end

reset()
do
	-- The loop fails at one player (after their credits). The tick's pcall keeps the runner alive and the run,
	-- still "running" in the store, is finished again on the next tick.
	local a, b, c = player(21, "Ana", { failOnMessage = true }), player(22, "Bo", { failOnMessage = true }),
		player(23, "Cy", { failOnMessage = true })
	local run = newRun("r2", { a, b, c })
	WorldEventRunner:saveRun(run)
	for _ = 1, 4 do
		pcall(function() WorldEventRunner:giveRewards(WorldEventRunner:loadTable("wev:run:r2")) end)
	end
	eq(a.cash <= 100 and b.cash <= 100 and c.cash <= 100, true,
		string.format("failing loop, 4 tries: nobody paid twice (Ana %d, Bo %d, Cy %d)", a.cash, b.cash, c.cash))
	eq(a.cash + b.cash + c.cash, 300, "failing loop, 4 tries: everyone paid in the end")
end

reset()
do
	local a, b = player(31, "Ana", { ghost = false }), player(32, "Bo")
	a.ghost = nil
	local run = newRun("r3", { a, b })
	local ok = pcall(function() WorldEventRunner:giveRewards(run) end)
	eq(ok, true, "a player without a player object does not stop the loop")
	eq(a.cash + b.cash, 200, "both still paid")
end

print(string.format("WORLD EVENT REWARDS TOTAL %d pass, %d fail", pass, fail))
os.exit(fail == 0 and 0 or 1)
