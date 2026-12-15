-- The steward's interaction handler calls SupplyContracts:openBoard(pPlayer).
-- Row values stay on the specific SUI page, so a refresh cannot retarget a stale click.
local function page(title, prompt)
	local box = SuiListBox.new("SupplyContracts", "boardChoice")
	box.setTitle(title)
	box.setPrompt(prompt)
	return box
end

local function visible(o)
	return o and o.destination.city == "mos_eisley"
		and (o.status == "open" or o.status == "claimed" or o.status == "held" or o.status == "review")
end

local function actions(o, id)
	if not visible(o) or o.secondsLeft == 0 or o.status == "review" or o.closing then return {} end
	if o.status == "open" then return { claim = "Claim", submit = "Deliver goods" } end
	if not o.claimant or tostring(o.claimant.id) ~= id then return {} end
	if o.status == "held" then return { submit = "Deliver remaining (" .. o.missing .. ")" } end
	return { submit = "Deliver goods", release = "Release claim" }
end

function SupplyContracts:openBoard(pPlayer)
	if not pPlayer then return end
	local owed = self:getOwedBalance(SceneObject(pPlayer):getObjectID())
	local box = page("Mos Eisley | Supply contracts", "Select an order for delivery details. Owed to you: " .. owed .. " credits.")
	for _, o in ipairs(self:listOrders()) do
		if visible(o) then
			local holder = o.claimant and (" - " .. o.claimant.name) or ""
			box.add(o.orderId .. " [" .. o.status .. holder .. "] " .. o.goods.label .. " x" .. o.missing, "view:" .. o.orderId)
		end
	end
	if owed > 0 then box.add("Collect owed payouts (" .. owed .. " credits)", "collect") end
	box.add("My delivery journal", "journal")
	box.add("Refresh", "refresh")
	box.sendTo(pPlayer)
end

local function detail(pPlayer, o, id)
	local prompt = string.format("%s | %s\n%s x%d (%d missing) - undamaged, outside bags\n%d credits after fees | Due %s UTC\n%s",
		o.contact.name, o.contact.where, o.goods.label, o.quantity, o.missing,
		o.payout - math.floor(o.payout * o.feeRate), os.date("!%Y-%m-%d %H:%M", o.deadline), o.goods.howToGet or "")
	if o.status == "review" then
		prompt = prompt .. "\nHeld for review: the kitchen will check your delivery. Nothing more is taken meanwhile."
	end
	local box = page(o.orderId .. " | " .. o.status .. " | " .. o.destination.label, prompt)
	local allowed = actions(o, id)
	for _, name in ipairs({ "claim", "submit", "release" }) do
		if allowed[name] then box.add(allowed[name], name .. ":" .. o.orderId) end
	end
	box.add("Back to board", "refresh")
	box.sendTo(pPlayer)
end

local function journal(pPlayer, id, receiptId)
	local rows, counts = SupplyContractJournal:read(id)
	local box = page("Delivery journal", #rows .. " receipts. Select a delivery for contact details.")
	for _, row in ipairs(rows) do
		if row.receiptId == receiptId then
			local order = SupplyContracts:getOrder(row.orderId)
			local payout = order and order.receipt and order.receipt.payoutState or "unknown"
			box = page(row.contact, string.format("%s | %s x%d | %d credits (%s)\nCompleted jobs here: %d\n%s",
				row.receiptId, row.label, row.units, row.net, payout, counts[row.issuer] or 0,
				row.partial and ("Partial delivery - " .. row.closedBy) or row.nextJob or ""))
			box.add("My delivery journal", "journal")
			break
		end
		box.add(row.receiptId .. (row.partial and " (partial) " or " ") .. row.contact, "receipt:" .. row.receiptId)
	end
	box.add("Back to board", "refresh")
	box.sendTo(pPlayer)
end

function SupplyContracts:boardChoice(pPlayer, pSui, eventIndex, args)
	if not pPlayer or not pSui or eventIndex == 1 or not tonumber(args) or tonumber(args) < 0 then return end
	local data = LuaSuiBoxPage(pSui):getSuiPageData()
	if not data then return end
	local choice = LuaSuiPageData(data):getStoredData(tostring(args)) or ""
	local id = tostring(SceneObject(pPlayer):getObjectID())
	local action, key = choice:match("^(%a+):([%w_%-]+)$")
	if choice == "journal" or action == "receipt" then return journal(pPlayer, id, key) end
	local request
	if choice == "collect" then
		request = self:requestCollect(pPlayer)
	else
		local o = key and self:getOrder(key)
		if not visible(o) then return self:openBoard(pPlayer) end
		if action == "view" then return detail(pPlayer, o, id) end
		if not actions(o, id)[action] or SceneObject(pPlayer):getParentID() ~= o.destination.cell then
			self:tell(id, { message = "Check the claim and visit " .. o.contact.where .. "." })
			return self:openBoard(pPlayer)
		end
		local send = { claim = self.requestClaim, submit = self.requestSubmit, release = self.requestRelease }
		request = send[action](self, pPlayer, key)
	end
	-- The worker sends the actual outcome via tell. Never wait in a conversation callback.
	self:tell(id, { message = request and "Queued. Watch for the result, then refresh." or "Could not queue. Try again later." })
	self:openBoard(pPlayer)
end
