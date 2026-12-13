-- Only the settlement worker calls sync. Cursor, receipt set and contact progress share one atomic replace.
SupplyContractJournal = {}

local function store()
	return SupplyContractsFileStore.new(SupplyContracts:path("journal.lua"))
end

local function record(state, order)
	local r = order.receipt
	if not r or state.entries[r.receiptId] then return end
	local id = tostring(r.claimantId)
	state.entries[r.receiptId] = {
		receiptId = r.receiptId, orderId = order.orderId, playerId = id, kind = r.claimantKind,
		contact = order.contact.name, issuer = order.issuer.id, label = order.goods.label,
		units = r.units, net = r.net, at = r.settledAt, partial = r.partial, closedBy = r.closedBy,
		nextJob = not r.partial and order.nextJob and order.nextJob.text or nil,
	}
	-- Contact progress counts completed player jobs only. Partial payouts still get a receipt.
	if not r.partial and r.claimantKind == "player" then
		local counts = state.standing[id] or {}
		counts[order.issuer.id] = (counts[order.issuer.id] or 0) + 1
		state.standing[id] = counts
	end
end

function SupplyContractJournal:sync(e)
	local file = store()
	local state = file:load() or { lastSeq = 0, entries = {}, standing = {} }
	local events = e:eventsSince(state.lastSeq)
	if #events == 0 then return end
	if events[1].seq > state.lastSeq + 1 then
		-- Missed the bounded event window. Orders retain their canonical receipts.
		for _, order in ipairs(e:listOrders()) do record(state, order) end
	else
		for _, event in ipairs(events) do
			if event.type == "settled" or event.type == "expired" or event.type == "cancelled" then
				local order = assert(e:getOrder(event.orderId), "missing receipt source")
				if event.type == "settled" then
					assert(order.receipt and order.receipt.receiptId == event.receiptId, "receipt mismatch")
					record(state, order)
				elseif order.receipt and order.receipt.partial then
					record(state, order)
				end
			end
		end
	end
	state.lastSeq = events[#events].seq
	assert(file:save(state))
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
