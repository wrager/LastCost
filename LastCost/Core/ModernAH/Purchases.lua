local _, ns = ...

local PURCHASE_TTL = 10
local quoteAttempt, confirmedCommodity, pendingItem
local auctionsByID, attached = {}, {}
local events = {}
ns.PurchaseEvents = events

local function isCurrent(purchase)
    return purchase and GetTime() - purchase.at <= PURCHASE_TTL
end

local function startCommodity(itemID, quantity)
    quoteAttempt = nil
    itemID, quantity = ns.ItemID(itemID), ns.ItemID(quantity)
    if not itemID or not quantity then return end
    quoteAttempt = { itemID = itemID, quantity = quantity, at = GetTime() }
end

function events.COMMODITY_PRICE_UPDATED(_, updatedTotalPrice)
    if not isCurrent(quoteAttempt) then return end
    local total = ns.WholeCopper(updatedTotalPrice)
    quoteAttempt.unitCost = total and math.ceil(total / quoteAttempt.quantity)
end

local function confirmCommodity(itemID, quantity)
    confirmedCommodity = nil
    if not isCurrent(quoteAttempt) or not quoteAttempt.unitCost
        or ns.ItemID(itemID) ~= quoteAttempt.itemID or ns.ItemID(quantity) ~= quoteAttempt.quantity then return end
    local player, class = ns.CurrentPlayer()
    confirmedCommodity = {
        itemID = quoteAttempt.itemID, unitCost = quoteAttempt.unitCost, at = GetTime(), player = player, class = class,
    }
    quoteAttempt = nil
end

local function cancelCommodity()
    -- The Blizzard confirm dialog cancels its quote when it hides after submitting a purchase.
    quoteAttempt = nil
end
events.COMMODITY_PRICE_UNAVAILABLE = cancelCommodity

function events.COMMODITY_PURCHASE_FAILED()
    quoteAttempt, confirmedCommodity = nil, nil
end

local function recordPurchase(purchase)
    if not isCurrent(purchase) then return end
    ns.SaveRecord(purchase.itemID, purchase.unitCost, "auction", time(), purchase.player, purchase.class)
    return true
end

function events.COMMODITY_PURCHASE_SUCCEEDED()
    local purchase = confirmedCommodity
    events.COMMODITY_PURCHASE_FAILED()
    return recordPurchase(purchase)
end

local function auctionBuyout(info, searchItemID)
    info = ns.ReadableTable(info)
    if not info then return end
    local key = ns.ReadableTable(info.itemKey)
    local itemID = ns.ItemID(key and key.itemID) or ns.ItemID(info.itemID) or ns.LinkItemID(info.itemLink) or searchItemID
    local buyout = ns.WholeCopper(info.buyoutAmount)
    if itemID and buyout then return { itemID = itemID, buyout = buyout } end
end

local function indexAuction(info, searchItemID)
    info = ns.ReadableTable(info)
    local auctionID = info and ns.WholeCopper(info.auctionID)
    if auctionID then auctionsByID[auctionID] = auctionBuyout(info, searchItemID) end
end

function events.ITEM_SEARCH_RESULTS_UPDATED(itemKey)
    itemKey = ns.ReadableTable(itemKey)
    local itemID = itemKey and ns.ItemID(itemKey.itemID)
    local ah = C_AuctionHouse
    if not itemID or not ah or not ah.GetNumItemSearchResults or not ah.GetItemSearchResultInfo then return end
    for i = 1, ns.ItemID(ah.GetNumItemSearchResults(itemKey)) or 0 do
        indexAuction(ah.GetItemSearchResultInfo(itemKey, i), itemID)
    end
end

function events.ITEM_SEARCH_RESULTS_ADDED(itemKeyOrResults)
    local results = ns.ReadableTable(itemKeyOrResults)
    if not results then return end
    if ns.ItemID(results.itemID) then
        events.ITEM_SEARCH_RESULTS_UPDATED(results)
    else
        for _, info in ipairs(results) do indexAuction(info) end
    end
end

function events.BIDS_UPDATED()
    local ah = C_AuctionHouse
    if not ah or not ah.GetNumBids or not ah.GetBidInfo then return end
    for i = 1, ns.ItemID(ah.GetNumBids()) or 0 do indexAuction(ah.GetBidInfo(i)) end
end

local function placeBid(auctionID, bidAmount)
    pendingItem = nil
    auctionID, bidAmount = ns.WholeCopper(auctionID), ns.WholeCopper(bidAmount)
    if not auctionID or not bidAmount then return end
    local auction = auctionsByID[auctionID]
    if not auction and C_AuctionHouse.GetAuctionInfoByID then
        auction = auctionBuyout(C_AuctionHouse.GetAuctionInfoByID(auctionID))
    end
    if not auction or bidAmount < auction.buyout then return end
    local player, class = ns.CurrentPlayer()
    pendingItem = {
        auctionID = auctionID, itemID = auction.itemID, unitCost = auction.buyout, at = GetTime(),
        player = player, class = class,
    }
end

local function cancelItem()
    pendingItem = nil
end
events.AUCTION_HOUSE_SHOW_ERROR = cancelItem
events.UI_ERROR_MESSAGE = cancelItem

local function confirmItem()
    local purchase = pendingItem
    pendingItem = nil
    return recordPurchase(purchase)
end

function events.AUCTION_HOUSE_PURCHASE_COMPLETED(auctionID)
    if pendingItem and ns.WholeCopper(auctionID) == pendingItem.auctionID then return confirmItem() end
end

function events.AUCTION_HOUSE_SHOW_NOTIFICATION(notification)
    notification = ns.Readable(notification)
    local kinds = Enum and Enum.AuctionHouseNotification
    if not kinds or notification == nil then return end
    if notification == kinds.AuctionWon then return confirmItem() end
    if notification == kinds.BidPlaced then cancelItem() end
end

function events.AUCTION_HOUSE_CLOSED()
    events.COMMODITY_PURCHASE_FAILED()
    cancelItem()
    auctionsByID = {}
end

local hooks = {
    StartCommoditiesPurchase = startCommodity,
    ConfirmCommoditiesPurchase = confirmCommodity,
    CancelCommoditiesPurchase = cancelCommodity,
    PlaceBid = placeBid,
}

function ns.AttachAuctionPurchases()
    if not hooksecurefunc or not C_AuctionHouse then return end
    for method, callback in pairs(hooks) do
        if not attached[method] and type(C_AuctionHouse[method]) == "function" then
            hooksecurefunc(C_AuctionHouse, method, callback)
            attached[method] = true
        end
    end
end
