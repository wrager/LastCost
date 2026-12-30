local _, ns = ...

local PURCHASE_TTL = 5
local pendingByItem = {}
local attached

local function bagCount(itemID)
    local total = 0
    for bag = Enum.BagIndex.Backpack, NUM_TOTAL_EQUIPPED_BAG_SLOTS do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local id = C_Container.GetContainerItemID(bag, slot)
            if not ns.IsReadable(id) then return end
            if id == itemID then
                local info = ns.ReadableTable(C_Container.GetContainerItemInfo(bag, slot))
                if not info or ns.ItemID(ns.Readable(info.itemID)) ~= itemID then return end
                local count = ns.ItemID(ns.Readable(info.stackCount))
                if not count then return end
                total = total + count
            end
        end
    end
    return total
end

local function prune(now)
    for itemID, queue in pairs(pendingByItem) do
        while queue[1] and now - queue[1].at > PURCHASE_TTL do table.remove(queue, 1) end
        if #queue == 0 then pendingByItem[itemID] = nil end
    end
end

local function captureBuy(index, quantity)
    index = ns.ItemID(index)
    if not index then return end
    local itemID = ns.LinkItemID(GetMerchantItemLink(index))
    if not itemID then return end
    local info = C_MerchantFrame.GetItemInfo(index)
    if type(info) ~= "table" then return end
    local price, stackCount = ns.WholeCopper(info.price), ns.ItemID(info.stackCount)
    if not price or not stackCount or info.hasExtendedCost or info.currencyID ~= nil
        or GetMerchantItemCostInfo(index) ~= 0 then return end
    local expected = quantity == nil and stackCount or ns.ItemID(quantity)
    if not expected then return end

    local now = GetTime()
    prune(now)
    local queue = pendingByItem[itemID]
    if not queue then
        local baseline = bagCount(itemID)
        if not baseline then return end
        queue = { baseline = baseline }
        pendingByItem[itemID] = queue
    end
    local player, class = ns.CurrentPlayer()
    queue[#queue + 1] = {
        expected = expected, unitCost = math.ceil(price / stackCount), at = now, player = player, class = class,
    }
end

local function cancelBuyback(index)
    index = ns.ItemID(index)
    if not index then return end
    local itemID = ns.LinkItemID(GetBuybackItemLink(index))
    if itemID then pendingByItem[itemID] = nil end
end

function ns.AttachMerchant()
    if attached then return end
    hooksecurefunc("BuyMerchantItem", captureBuy)
    hooksecurefunc("BuybackItem", cancelBuyback)
    attached = true
end

function ns.ConfirmMerchantPurchases()
    if not next(pendingByItem) then return end
    prune(GetTime())
    for itemID, queue in pairs(pendingByItem) do
        local count = bagCount(itemID)
        while count and queue[1] and count >= queue.baseline + queue[1].expected do
            local entry = table.remove(queue, 1)
            queue.baseline = queue.baseline + entry.expected
            ns.SaveRecord(itemID, entry.unitCost, "vendor", time(), entry.player, entry.class)
        end
        if #queue == 0 then pendingByItem[itemID] = nil end
    end
end
