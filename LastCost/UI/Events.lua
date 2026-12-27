local _, ns = ...
local frame = CreateFrame("Frame")
local queued, loggedIn, inWorld, active, watchingAuctionator, auctionOpen
local auctionator, blizzard = ns.AuctionatorAdapter, ns.BlizzardAdapter

local function refresh()
    queued = nil
    ns.RefreshTooltips()
    if not auctionOpen then return end
    if watchingAuctionator then auctionator.refresh() end
    if blizzard.isAvailable() then blizzard.refresh() end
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
        ns.AttachTooltips()
    end
    if not watchingAuctionator and auctionator.isAvailable() then
        watchingAuctionator = true
        auctionator.attach()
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
    ns.RegisterSettings()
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
    if key == "LSHIFT" or key == "RSHIFT" then ns.RefreshTooltips() end
end

function events.ITEM_DATA_LOAD_RESULT(itemID, success)
    if ns.Readable(success) and ns.GetRecord(ns.ItemID(itemID)) then ns.ScheduleRefresh() end
end

function events.AUCTION_HOUSE_SHOW()
    auctionOpen = true
    ns.ScheduleRefresh()
end

function events.AUCTION_HOUSE_CLOSED()
    auctionOpen = false
    purchases.AUCTION_HOUSE_CLOSED()
    blizzard.close()
    auctionator.close()
end

function events.BAG_UPDATE_DELAYED()
    ns.ConfirmMerchantPurchases()
    ns.ScheduleRefresh()
end

events.AUCTION_HOUSE_AUCTION_CREATED = ns.ScheduleRefresh

frame:SetScript("OnEvent", function(_, event, ...)
    if not active and event ~= "PLAYER_LOGIN" and event ~= "PLAYER_ENTERING_WORLD" and event ~= "ADDON_LOADED" then return end
    events[event](...)
end)
for event in pairs(events) do
    if event:match("^UNIT_SPELLCAST_") then
        frame:RegisterUnitEvent(event, "player")
    else
        frame:RegisterEvent(event)
    end
end
