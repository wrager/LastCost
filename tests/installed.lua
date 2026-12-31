local addonName, ns = ...
local item, reagent, faction = 2841, 2840, "Alliance"
local listener
function time() return 1700000000 end
function LibStub(name)
    assert(name == "LibCBOR-1.0")
    return {}
end
function UnitFactionGroup() return faction end
function GetCurrentRegion() return 3 end
function GetNormalizedRealmName() return "Beta" end
local connected = true
function GetAutoCompleteRealms() return connected and { "Beta", "Alpha" } or {} end

Auctionator = {
    API = { v1 = {} }, Variables = {}, EventBus = {},
    Constants = { IsForever = true, IsRetail = true, SCAN_DAY_0 = 1600000000 },
    Config = { Options = {}, Get = function() return 30 end },
    IncrementalScan = { Events = { PricesProcessed = "prices" } },
    FullScan = { Events = { ScanComplete = "complete" } },
}
function Auctionator.EventBus:Register(receiver, events)
    assert(events[1] == "prices" and events[2] == "complete")
    listener = receiver
end
loadInstalled("Auctionator/Source/API/Internal.lua")
loadInstalled("Auctionator/Source/API/v1/GetAuctionPrice.lua")
loadInstalled("Auctionator/Source/API/v1/GetVendorPrice.lua")
loadInstalled("Auctionator/Source_ModernAH/Variables/Main.lua")
loadInstalled("Auctionator/Source/Database/Mixin.lua")
loadInstalled("Auctionator/Source_ModernAH/API/v1/RegisterForDBUpdate.lua")

local function checkMarket(realm)
    local root = Auctionator.Variables.GetConnectedRealmRoot()
    assert(root == realm .. " " .. faction)
    assert(ns.MarketKey() == "3:" .. root)
end
checkMarket("Alpha")
faction = "Horde"
checkMarket("Alpha")
connected = false
checkMarket("Beta")
connected = true
local rules = { PvPRuleset = 1, RPRuleset = 2, HardcoreRuleset = 3 }
local active = {}
Enum = { GameRule = rules }
C_GameRules = { IsGameRuleActive = function(rule) return active[rule] or false end }
function RegionalUniqueNamesEnabled() return true end
checkMarket("PvE")
active[rules.HardcoreRuleset] = true
checkMarket("HC")
active[rules.RPRuleset] = true
checkMarket("RP")
active[rules.PvPRuleset] = true
checkMarket("RPPvP")
active[rules.RPRuleset] = false
checkMarket("PvP")
RegionalUniqueNamesEnabled = nil

AUCTIONATOR_VENDOR_PRICE_CACHE = { [tostring(reagent)] = 12000, [tostring(item)] = 100 }
Auctionator.Database = Auctionator.DatabaseMixin
local db = Auctionator.Database
db:Init({})
assert(ns.AuctionPrice(item) == nil and ns.ReagentPrice(reagent) == 12000)
db:SetPrice(tostring(reagent), 13000)
assert(ns.AuctionPrice(reagent) == 13000 and ns.ReagentPrice(reagent) == 12000)
db:SetPrice(tostring(reagent), 11000)
assert(ns.ReagentPrice(reagent) == 11000)

ns.OpenMarket("Test")
ns.SaveRecord(item, 15000, "craft", 123)
local quoteProfit, quotePrice
Auctionator.API.v1.RegisterForDBUpdate(addonName, function()
    _, quoteProfit, quotePrice = ns.GetQuote(item)
end)
db:SetPrice(tostring(item), 14000)
listener:ReceiveEvent("prices")
assert(quotePrice == 14000 and quoteProfit == -1700)
db:SetPrice(tostring(item), 16000)
listener:ReceiveEvent("complete")
assert(quotePrice == 16000 and quoteProfit == 200)

local bear = "item:8211::::::::14:1485::1:1:12722:1:28:5239:::::"
local eagle = "item:8211::::::::14:1485::1:1:12718:1:28:5239:::::"
local names = {
    [2847] = "Copper Shortsword",
    [8211] = "Wild Leather Vest",
    [bear] = "Wild Leather Vest of the Bear",
    [eagle] = "Wild Leather Vest of the Eagle",
}
Enum = { ItemClass = { Weapon = 2, Armor = 4 }, TooltipDataType = { Item = 0 }, BagIndex = { Backpack = 0 } }
local classes = { [2847] = Enum.ItemClass.Weapon, [8211] = Enum.ItemClass.Armor }
Auctionator.Utilities = {}
loadInstalled("Auctionator/Source/Utilities/DBKeyFromLink.lua")
loadInstalled("Auctionator/Source_ModernAH/Utilities/IsEquipment.lua")
function strsplit(delimiter, text)
    assert(delimiter == ":")
    return text:match("^([^:]+):([^:]+)")
end
C_Item = {
    GetItemInfoInstant = function(link)
        local id = ns.LinkItemID(link)
        return id, nil, nil, nil, nil, classes[id]
    end,
    GetItemNameByID = function(key)
        if names[key] then return names[key] end
        if ns.LinkItemID(key) == 2847 then return names[2847] end
        local bonus = tonumber(key:match("::1:1:(%d+):"))
        local utilities = Auctionator.Utilities
        return "Sample " .. utilities.SuffixLabels[utilities.SuffixBonusIDs[bonus]]
    end,
}
local loaded, sample = false, { callbacks = {} }
Item = {}
function Item:CreateFromItemID(id)
    assert(id == 10259)
    names[id] = "Sample"
    return sample
end
function sample:ContinueOnItemLoad(callback)
    if self.loaded then callback() else table.insert(self.callbacks, callback) end
end
function Item:CreateFromItemLink() return self end
function Item:IsItemEmpty() return false end
function Item:ContinueOnItemLoad(callback)
    if loaded then callback() end
end
loadInstalled("Auctionator/Data_Forever/Suffixes.lua")
db:SetPrice("8211", 900)
db:SetPrice("gr:8211:7", 1200)

local onItem
TooltipDataProcessor = { AddTooltipPostCall = function(_, callback) onItem = callback end }
local shifted = false
function IsShiftKeyDown() return shifted end
local tip = createTooltip({ id = 8211, hyperlink = bear })
local function login()
    loadEvents(addonName, ns)
    assert(fireAddonEvent("PLAYER_LOGIN"))
    assert(fireAddonEvent("PLAYER_ENTERING_WORLD"))
    tickTimers()
end
login()
ns.SaveRecord(8211, 1000)
assert(select(2, ns.GetQuote(8211, bear)) == -145)
loaded = true
assert(select(2, ns.GetQuote(8211, bear)) == -145, "The vest loaded before Auctionator's suffixes")
onItem(tip, tip.data)
assert(tip:GetLeftLine(1).text == "LastCost" and tip:GetLeftLine(2).text == ns.Text.tooltipProfit)
assert(tip:GetRightLine(2).text == ns.FormatProfitAmount(-145, "-", function(v) return GetMoneyString(v, true) end))
sample.loaded = true
assert(fireAddonEvent("ITEM_DATA_LOAD_RESULT", 10259, true))
for _, callback in ipairs(sample.callbacks) do callback() end
tickTimers()
assert(select(2, ns.GetQuote(8211, bear)) == 140)
assert(select(2, ns.GetQuote(8211, eagle)) == -145)
local expected = ns.FormatProfitAmount(140, "+", function(v) return GetMoneyString(v, true) end)
local expectedCost = "|cff9e9e9e" .. ns.Text.tooltipCraft .. " |r<1000>"
assert(tip:GetRightLine(2).text == expected, "Stale profit after suffixes loaded: " .. tip:GetRightLine(2).text)
assert(tip:NumLines() == 2 and tip:GetRightLine(1).text == expectedCost)
shifted = true
ns.RefreshTooltips()
assert(tip:GetLeftLine(1).text == "LastCost|cff88aaff x1|r"
    and tip:GetLeftLine(2).text == ns.Text.tooltipProfit .. "|cff88aaff x1|r")
assert(tip:GetRightLine(1).text == expectedCost and tip:GetRightLine(2).text == expected)
login()
local uncolored = createTooltip({ hyperlink = "|H" .. bear .. "|h[" .. names[bear] .. "]|h" })
onItem(uncolored, uncolored.data)
assert(uncolored:GetRightLine(2).text == expected, "Tooltip lost the variant price for an uncolored link")
assert(uncolored:NumLines() == 2)
