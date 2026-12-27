local _, ns = ...
local frame = CreateFrame("Frame")
local queued, loggedIn, inWorld, active, watchingAuctionator
local auctionator, blizzard = ns.AuctionatorAdapter, ns.BlizzardAdapter
local trippedAdapters = {}

function ns.SafeCallAdapter(adapter, method, ...)
    if trippedAdapters[adapter.name] or type(adapter[method]) ~= "function" then return end
    local ok, result = pcall(adapter[method], ...)
    if ok then return result end
    trippedAdapters[adapter.name] = true
    if adapter.close then pcall(adapter.close) end
end

function ns.IsAdapterDegraded()
    return next(trippedAdapters) ~= nil
end

local function refresh()
    queued = nil
    pcall(ns.RefreshTooltips)
    if watchingAuctionator then ns.SafeCallAdapter(auctionator, "refresh") end
    if ns.SafeCallAdapter(blizzard, "isAvailable") then ns.SafeCallAdapter(blizzard, "refresh") end
end

function ns.ScheduleRefresh()
    if not active or not inWorld or queued then return end
    queued = true
    C_Timer.After(0, refresh)
end

local function connect()
    if not loggedIn then return end
    if not active then
        active = true
        ns.InitStore()
        ns.AttachCrafts()
        ns.AttachMerchant()
        ns.AttachAuctionPurchases()
        pcall(ns.AttachTooltips)
    end
    if not watchingAuctionator and ns.SafeCallAdapter(auctionator, "isAvailable") then
        watchingAuctionator = true
        ns.SafeCallAdapter(auctionator, "attach")
    end
    if not inWorld then return end
    ns.OpenMarket(ns.MarketKey())
    ns.ScheduleRefresh()
end

local events = {}
for event, fn in pairs(ns.CraftEvents) do events[event] = fn end
local purchases = ns.PurchaseEvents
for event, purchase in pairs(purchases) do
    events[event] = function(...)
        if purchase(...) then ns.ScheduleRefresh() end
    end
end

function events.UNIT_SPELLCAST_SUCCEEDED(...)
    if ns.CraftEvents.UNIT_SPELLCAST_SUCCEEDED(...) then ns.ScheduleRefresh() end
end

function events.PLAYER_LOGIN()
    loggedIn = true
    ns.InitSettings()
    pcall(ns.RegisterSettings)
    connect()
end

function events.PLAYER_ENTERING_WORLD()
    inWorld = true
    connect()
end

function events.ADDON_LOADED(name)
    if name == "Auctionator" or name == "TradeSkillMaster" then
        connect()
    elseif name == "Blizzard_AuctionHouseUI" then
        ns.AttachAuctionPurchases()
        ns.ScheduleRefresh()
    end
end

function events.MODIFIER_STATE_CHANGED(key)
    if key == "LSHIFT" or key == "RSHIFT" then pcall(ns.RefreshTooltips) end
end

function events.ITEM_DATA_LOAD_RESULT(itemID, success)
    if ns.Readable(success) and ns.CostAndThreshold(itemID) then ns.ScheduleRefresh() end
end

function events.AUCTION_HOUSE_CLOSED()
    purchases.AUCTION_HOUSE_CLOSED()
    ns.SafeCallAdapter(blizzard, "close")
    ns.SafeCallAdapter(auctionator, "close")
end

function events.BAG_UPDATE_DELAYED()
    ns.ConfirmMerchantPurchases()
    ns.ScheduleRefresh()
end

function events.ITEM_SEARCH_RESULTS_UPDATED(...)
    purchases.ITEM_SEARCH_RESULTS_UPDATED(...)
    ns.ScheduleRefresh()
end

events.COMMODITY_SEARCH_RESULTS_UPDATED = ns.ScheduleRefresh
events.AUCTION_HOUSE_SHOW = ns.ScheduleRefresh
events.AUCTION_HOUSE_AUCTION_CREATED = ns.ScheduleRefresh

frame:SetScript("OnEvent", function(_, event, ...)
    if not active and event ~= "PLAYER_LOGIN" and event ~= "PLAYER_ENTERING_WORLD" and event ~= "ADDON_LOADED" then return end
    events[event](...)
end)
for event in pairs(events) do frame:RegisterEvent(event) end
