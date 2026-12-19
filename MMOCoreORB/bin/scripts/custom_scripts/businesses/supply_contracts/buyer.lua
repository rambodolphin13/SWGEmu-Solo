-- Called by a bot behaviour at the delivery venue. Never reserve stock or create/fund an order.
SupplyContractBuyer = {}

local function candidate(e, who, ledger, order)
	if not order or order.destination.city ~= "mos_eisley" or order.issuer.account ~= "city:mos_eisley"
		or order.goods.kind ~= "item" or e.clock.now() > SupplyContractsCore.dueAt(order) then return false end
	if order.status == "open" then
		-- createdAt is written alongside order_created and survives event rotation. The grace day pauses while the
		-- server is stopped (offline decision 2): pausedSeconds holds those stops.
		if order.claimant or not order.createdAt
			or e.clock.now() < order.createdAt + (order.pausedSeconds or 0) + e.config.botGraceSeconds
			or (ledger.accounts[order.issuer.account] or 0) < math.max(e.config.botReserve, order.payout) then
			return false
		end
	elseif order.status ~= "held" or tostring(order.claimant.id) ~= who.id or order.claimant.kind ~= "bot" then
		return false
	end
	local _, units = e:qualifyItems(order, e.goods.items(who.id))
	return units >= order.quantity - order.takenUnits
end

-- Repeat the policy at dequeue time against the latest account and claim.
function SupplyContractBuyer:eligible(e, who, orderId)
	local ledger = e:load()
	local order = ledger.orders[orderId]
	local pBot = getSceneObject(tonumber(who.id))
	return who.kind == "bot" and pBot and order and SceneObject(pBot):getParentID() == order.destination.cell
		and candidate(e, who, ledger, order)
end

function SupplyContractBuyer:trySubmit(pBot)
	if not pBot then return end
	local who = SupplyContracts:claimantFor(SceneObject(pBot):getObjectID())
	if who.kind ~= "bot" then return end
	local e = SupplyContracts:engine()
	local ledger = e:load()
	local chosen
	for _, order in pairs(ledger.orders) do
		if order.destination.cell == SceneObject(pBot):getParentID() and candidate(e, who, ledger, order) then
			if not chosen or (order.status == "held" and chosen.status ~= "held")
				or (order.status == chosen.status and order.orderId < chosen.orderId) then
				chosen = order
			end
		end
	end
	if chosen then return SupplyContracts:requestSubmit(pBot, chosen.orderId) end
end
