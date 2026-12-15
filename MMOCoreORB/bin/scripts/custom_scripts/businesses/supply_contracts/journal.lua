-- Only the settlement worker calls sync. Receipt set, standing and cursor share one atomic replace.
-- v2 (design §8): every sync reads the canonical receipts on the orders. Events never carry content for the
-- journal, so a relabelled, missing or malformed event cannot hide a receipt or stop the sync (J1-J4).
SupplyContractJournal = {}

local function store()
	return SupplyContractsFileStore.new(SupplyContracts:path("journal.lua"))
end

local function entry(order)
	local r = order.receipt
	return {
		receiptId = r.receiptId, orderId = order.orderId, playerId = tostring(r.claimantId), kind = r.claimantKind,
		contact = order.contact and order.contact.name, issuer = order.issuer.id, label = order.goods.label,
		units = r.units, net = r.net, at = r.settledAt, partial = r.partial, closedBy = r.closedBy,
		nextJob = not r.partial and order.nextJob and order.nextJob.text or nil,
	}
end

-- Contact progress counts completed player jobs only (J2). Recomputed, never incremented.
local function standing(entries)
	local out = {}
	for _, e in pairs(entries) do
		if not e.partial and e.kind == "player" then
			local counts = out[e.playerId] or {}
			counts[e.issuer] = (counts[e.issuer] or 0) + 1
			out[e.playerId] = counts
		end
	end
	return out
end

local function same(a, b)
	for k, v in pairs(a) do
		if type(v) == "table" then
			if type(b[k]) ~= "table" or not same(v, b[k]) or not same(b[k], v) then return false end
		elseif b[k] ~= v then
			return false
		end
	end
	for k in pairs(b) do if a[k] == nil then return false end end
	return true
end

function SupplyContractJournal:sync(e)
	local L = e:load() -- validated: a relabelled or malformed ledger never reaches the journal
	local file = store()
	local ok, state = pcall(function() return file:load() end)
	if not ok or type(state) ~= "table" or type(state.entries) ~= "table" then
		state = { lastSeq = 0, entries = {}, standing = {} } -- J3: rebuilt from the ledger
	end
	local changed = false
	local present = {}
	for _, order in pairs(L.orders) do
		if order.receipt then
			present[order.receipt.receiptId] = true
			if state.entries[order.receipt.receiptId] == nil then
				state.entries[order.receipt.receiptId] = entry(order)
				changed = true
			end
		end
	end
	local extra = {}
	for id in pairs(state.entries) do
		if not present[id] then table.insert(extra, id) end -- J4: never deleted, only reported
	end
	table.sort(extra)
	local counts = standing(state.entries)
	if not same(counts, state.standing or {}) then
		changed = true
	end
	state.standing = counts
	state.extra = #extra > 0 and extra or nil
	if changed or state.lastSeq ~= L.seq then
		state.lastSeq = L.seq
		assert(file:save(state))
	end
	return #extra
end

function SupplyContractJournal:read(playerId)
	local state = store():load()
	local rows, id = {}, tostring(playerId)
	if not state then return rows, {} end
	for _, entry in pairs(state.entries) do
		if entry.playerId == id then table.insert(rows, entry) end
	end
	table.sort(rows, function(a, b)
		if a.at == b.at then return a.receiptId > b.receiptId end
		return a.at > b.at
	end)
	return rows, state.standing[id] or {}
end
