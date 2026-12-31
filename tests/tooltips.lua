local addonName, ns = ...
local money = GetMoneyString
assert(addonName == "LastCost")

local onItem
Enum = { TooltipDataType = { Item = 0, Spell = 1 }, BagIndex = { Backpack = 0, Bank = -1 } }
TooltipDataProcessor = {
    AddTooltipPostCall = function(kind, callback)
        assert(kind == Enum.TooltipDataType.Item and not onItem)
        onItem = callback
    end,
}
ns.AttachTooltips()
ns.AttachTooltips()
assert(onItem)

local GRAY_CHANNEL = 0x9e / 255
local now, shifted = 1800000000, false
function time() return now end
function IsShiftKeyDown() return shifted end
function GetClassColor(class)
    assert(class)
    if class == "MAGE" then return 0.25, 0.78, 0.92 end
    if class == "UNKNOWN" then return 0.25, nil, 0.92 end
end
C_Container = { GetContainerItemInfo = function() end }
local hidden, secretID, secretWidth = {}, 999, -1
issecretvalue = function(value) return value == hidden or value == secretID or value == secretWidth end
ns.OpenMarket("Test")
ns.SaveRecord(101, 100000, "craft", now, "Test Smith-Alpha", "MAGE")
ns.SaveRecord(102, 20, "craft", now - 3 * 86400)
local prices, reads = { [101] = 110000, [102] = 21 }, 0
Auctionator = { API = { v1 = {
    GetAuctionPriceByItemID = function(caller, id)
        assert(caller == addonName)
        reads = reads + 1
        return prices[id]
    end,
} } }

local function checkColor(field, r, g, b)
    local color = assert(field.color, field.text)
    assert(color[1] == r and color[2] == g and color[3] == b, field.text)
end

local function checkRow(tip, row, label, value, lr, lg, lb)
    local left, right = tip:GetLeftLine(row), tip:GetRightLine(row)
    assert(left.shown and right.shown, tostring(row))
    assert(left.text == label, "Expected left '" .. label .. "', got '" .. tostring(left.text) .. "'")
    assert(right.text == value, "Expected right '" .. value .. "', got '" .. tostring(right.text) .. "'")
    assert(left.font == normalFont and right.font == normalFont and left.size == 12 and right.size == 12)
    checkColor(left, lr, lg, lb)
    checkColor(right, 1, 1, 1)
end

local function checkCostRow(tip, row, label, value)
    checkRow(tip, row, label, value, 1, 0.82, 0)
end

local function checkProfitRow(tip, row, label, value)
    checkRow(tip, row, label, value, GRAY_CHANNEL, GRAY_CHANNEL, GRAY_CHANNEL)
end

local function tooltip(data)
    local tip = createTooltip(data)
    function tip:visible()
        local count = 0
        for _, row in ipairs(self.lines) do
            if row[2] then assert(row[1].shown == row[2].shown) end
            if row[1].shown then count = count + 1 end
        end
        return count
    end
    function tip:replace(item)
        self.hooks.OnTooltipCleared(self)
        self.lines = {}
        self.data = item
        onItem(self, item)
    end
    function tip:value(label)
        local value
        for _, row in ipairs(self.lines) do
            if row[2] and row[1].shown and row[1].text == label then
                assert(value == nil, "Duplicate line for " .. label)
                value = row[2].text
            end
        end
        return value
    end
    return tip
end

ns.InitSettings()
local profitLabel = ns.Text.tooltipProfit
local mageTest = "|cff40c7ebTest|r"
local whiteTest = "|cffffffffTest|r"
local function countSuffix(count)
    return "|cff88aaff x" .. count .. "|r"
end
local function costLabel(count)
    return count and ("LastCost" .. countSuffix(count)) or "LastCost"
end
local function profitHeader(count)
    return count and (profitLabel .. countSuffix(count)) or profitLabel
end
local function amount(value)
    return "<" .. value .. ">"
end
local function costText(source, copper, days, player)
    local head = ns.TooltipSource(source)
    if days ~= nil then head = head .. " (" .. string.format(ns.Text.age, days) .. ")" end
    if player then
        return "|cff9e9e9e" .. head .. " |r" .. player .. " " .. amount(copper)
    end
    return "|cff9e9e9e" .. head .. " |r" .. amount(copper)
end
local function profitText(value)
    local mark = value > 0 and "+" or value < 0 and "-" or "="
    return ns.FormatProfitAmount(value, mark, function(v) return money(v, true) end)
end

local unsaved = tooltip({ id = 103 })
onItem(unsaved, unsaved.data)
assert(unsaved:NumLines() == 0 and reads == 0, "Do not query prices without a saved record")

local bag = tooltip({ id = 101 })
bag:AddDoubleLine(hidden, hidden)
onItem(bag, bag.data)
bag:AddDoubleLine("Seller", "Banker")
onItem(bag, bag.data)
local bagSpacer = bag:GetLeftLine(2)
assert(bagSpacer.text == " " and bagSpacer.size == 6, "Expected a half-height spacer line before LastCost")
assert(bag:NumLines() == 5 and bag:visible() == 5 and reads > 0)
checkCostRow(bag, 3, "LastCost", costText("craft", 100000, 0, mageTest))
checkProfitRow(bag, 4, profitLabel, profitText(4500))
assert(bag:GetLeftLine(5).text == "Seller" and bag:value("Seller") == "Banker")
now = now + 86399
ns.RefreshTooltips()
checkCostRow(bag, 3, "LastCost", costText("craft", 100000, 0, mageTest))
now = now + 1
ns.RefreshTooltips()
checkCostRow(bag, 3, "LastCost", costText("craft", 100000, 1, mageTest))

local link = tooltip({ hyperlink = "|Hitem:102:0|h[Item]|h" })
link:AddDoubleLine("Unrelated line", "19c")
link:AddDoubleLine("Mail", "Attachment")
onItem(link, link.data)
assert(link:GetLeftLine(3).text == " " and link:GetLeftLine(3).size == 6)
assert(link:NumLines() == 5 and link:visible() == 5)
checkCostRow(link, 4, "LastCost", costText("craft", 20, 4))
checkProfitRow(link, 5, profitLabel, profitText(-1))

local purchased = tooltip({ id = 104 })
onItem(purchased, purchased.data)
for _, record in ipairs({
    { source = "vendor", player = "Test-Alpha", class = "MAGE", expected = costText("vendor", 50, nil, mageTest) },
    { source = "auction", player = "Test Smith", class = "UNKNOWN", date = now,
        expected = costText("auction", 50, 0, whiteTest) },
    { source = "vendor", player = "Test", date = "unknown", expected = costText("vendor", 50, nil, whiteTest) },
    { source = "auction", expected = costText("auction", 50) },
}) do
    ns.SaveRecord(104, 50, record.source, record.date, record.player, record.class)
    ns.RefreshTooltips()
    assert(purchased:visible() == 1 and not purchased:value(profitLabel))
    checkCostRow(purchased, 1, "LastCost", record.expected)
end
ns.batches[104] = nil

shifted = true
local comparison = tooltip({ id = 102 })
onItem(comparison, comparison.data)
assert(comparison:NumLines() == 2)
checkCostRow(comparison, 1, costLabel(1), costText("craft", 20, 4))
checkProfitRow(comparison, 2, profitHeader(1), profitText(-1))
ns.RefreshTooltips()
assert(bag:visible() == 5)
checkCostRow(bag, 3, costLabel(1), costText("craft", 100000, 1, mageTest))
checkProfitRow(bag, 4, profitHeader(1), profitText(4500))
checkCostRow(link, 4, costLabel(1), costText("craft", 20, 4))
checkProfitRow(link, 5, profitHeader(1), profitText(-1))
assert(purchased:visible() == 0)

ns.SaveRecord(101, 1450, "craft", now, "Alex", "UNKNOWN")
ns.SaveRecord(102, 19, "craft", now)
ns.RefreshTooltips()
checkCostRow(bag, 3, costLabel(1), costText("craft", 1450, 0, "|cffffffffAlex|r"))
checkProfitRow(bag, 4, profitHeader(1), profitText(103050))
assert(bag:value("Seller") == "Banker" and bag:GetLeftLine(1).text == hidden)
assert(link:value("Mail") == "Attachment" and link:value("Unrelated line") == "19c")
checkProfitRow(comparison, 2, profitHeader(1), profitText(0))
prices[102] = nil
ns.RefreshTooltips()
assert(comparison:visible() == 1 and not comparison:value(profitHeader(1)))
prices[102] = 23
ns.RefreshTooltips()
checkProfitRow(comparison, 2, profitHeader(1), profitText(2))

shifted = false
ns.RefreshTooltips()
assert(bag:visible() == 5 and comparison:visible() == 2 and link:visible() == 5)
checkCostRow(bag, 3, "LastCost", costText("craft", 1450, 0, "|cffffffffAlex|r"))
checkProfitRow(bag, 4, profitLabel, profitText(103050))
checkCostRow(comparison, 1, "LastCost", costText("craft", 19, 0))
checkProfitRow(comparison, 2, profitLabel, profitText(2))

ns.batches[101] = nil
ns.RefreshTooltips()
assert(bag:visible() == 2 and bag:value("Seller") == "Banker")
assert(not bagSpacer.shown and bagSpacer.size == 12, "Hiding the spacer must restore its default font size")
ns.SaveRecord(101, 1, "craft", now + 60)
ns.RefreshTooltips()
assert(bag:visible() == 5 and bagSpacer.shown and bagSpacer.text == " " and bagSpacer.size == 6)
checkCostRow(bag, 3, "LastCost", costText("craft", 1, 0))
checkProfitRow(bag, 4, profitLabel, profitText(104499))

comparison.shown = false
ns.batches[102] = nil
ns.RefreshTooltips()
assert(link:visible() == 2 and link:value("Mail") == "Attachment")
assert(not comparison.shown)
ns.SaveRecord(102, 20, "craft", now)
ns.RefreshTooltips()
assert(link:visible() == 5 and link:value("LastCost") == costText("craft", 20, 0))

local clearedSpacer = bagSpacer
bag.hooks.OnTooltipCleared(bag)
assert(clearedSpacer.size == 12 and clearedSpacer.font == normalFont and not clearedSpacer.overridden,
    "Clearing the tooltip must detach and reattach the pooled spacer FontObject")
local skinned = tooltip({ id = 101 })
skinned:AddLine("Header")
function skinned:AddLine(text)
    local line = createRegion(nil, text)
    line:SetFontObject(nil)
    line:SetFont("Fonts\\Custom.ttf", 13, "OUTLINE")
    self.lines[#self.lines + 1] = { line }
end
ns.SaveRecord(101, 50, "vendor", now)
onItem(skinned, skinned.data)
local skinnedSpacer = skinned:GetLeftLine(2)
assert(skinnedSpacer.size == 6 and skinnedSpacer.font == nil)
ns.RefreshTooltips()
skinned.hooks.OnTooltipCleared(skinned)
assert(skinnedSpacer.size == 13 and skinnedSpacer.path == "Fonts\\Custom.ttf" and skinnedSpacer.flags == "OUTLINE",
    "Clearing a custom-skinned tooltip must restore the spacer line font")

ns.SaveRecord(103, 20, "craft", now)
ns.RefreshTooltips()
assert(unsaved:value("LastCost") == costText("craft", 20, 0))
ns.SaveRecord(secretID, 20, "craft", now)
bag:replace({ id = secretID, hyperlink = hidden })
assert(bag:NumLines() == 0)
bag:replace({ id = 102 })
assert(bag:value("LastCost") == costText("craft", 20, 0))
bag.data = nil
ns.RefreshTooltips()
assert(bag:visible() == 0, "Missing primary data must hide the previous item")
bag:replace({ id = 102 })
bag.data = { id = 104 }
ns.RefreshTooltips()
assert(bag:visible() == 0)
local forbidden = tooltip({ id = 102 })
forbidden.forbidden = true
onItem(forbidden, forbidden.data)
assert(forbidden:NumLines() == 0)

local contents = {
    [-1] = { { itemID = 2841, stackCount = 30 } },
    [0] = { { itemID = 2841, stackCount = 14 }, { itemID = 2840, stackCount = 20 } },
    [6] = { { itemID = 2841, stackCount = 50 } },
}
C_Container = {
    GetContainerItemInfo = function(index, slot)
        return contents[index] and contents[index][slot]
    end,
}

ns.SaveRecord(2841, 248, "craft", now, "Opus", "MAGE")
prices[2841] = 314
local opus = "|cff40c7ebOpus|r"
local bars = tooltip({ id = 2841 })
local source = { getterName = "GetBagItem", getterArgs = { 0, 1 } }
function bars:GetProcessingTooltipInfo() return self.processing end
function bars:GetPrimaryTooltipInfo() return source end
local function update()
    ns.RefreshTooltips()
    return bars:visible()
end

bars.processing = source
onItem(bars, bars.data)
bars.processing = nil
assert(bars:visible() == 2)
checkCostRow(bars, 1, "LastCost", costText("craft", 248, 0, opus))
checkProfitRow(bars, 2, profitLabel, profitText(50))

shifted = true
assert(update() == 2 and bars:NumLines() == 2)
checkCostRow(bars, 1, costLabel(14), costText("craft", 3472, 0, opus))
checkProfitRow(bars, 2, profitHeader(14), profitText(704))

bars.data.hyperlink = "|cnIQ1:|Hitem:2841|h[Bronze Bar]|h|r"
contents[0][1].hyperlink = "|cffffffff|Hitem:2841|h[Bronze Bar]|h|r"
assert(update() == 2, "Link colors must not drop the hovered stack")
checkCostRow(bars, 1, costLabel(14), costText("craft", 3472, 0, opus))
contents[0][1].hyperlink = "item:2841::::::::::::1"
assert(update() == 2)
checkCostRow(bars, 1, costLabel(1), costText("craft", 248, 0, opus))
checkProfitRow(bars, 2, profitHeader(1), profitText(50))
bars.data.hyperlink, contents[0][1].hyperlink = nil, nil

contents[0][1].stackCount = 2
prices[2841] = 262
shifted = false
assert(update() == 2)
checkProfitRow(bars, 2, profitLabel, profitText(0))
shifted = true
assert(update() == 2)
checkCostRow(bars, 1, costLabel(2), costText("craft", 496, 0, opus))
checkProfitRow(bars, 2, profitHeader(2), profitText(1))
prices[2841] = 261
assert(update() == 2)
checkProfitRow(bars, 2, profitHeader(2), profitText(-1))

prices[2841] = 314
contents[0][1].stackCount = 14
for _, info in ipairs({
    { getterName = "GetHyperlink", getterArgs = { "item:2841" } },
    { getterName = "GetBagItem", getterArgs = { 0, 2 } },
    { getterName = "GetBagItem", getterArgs = { hidden, 1 } },
    { getterName = "GetBagItem", getterArgs = hidden },
}) do
    source = info
    assert(update() == 2)
    checkCostRow(bars, 1, costLabel(1), costText("craft", 248, 0, opus))
    checkProfitRow(bars, 2, profitHeader(1), profitText(50))
end

local function expectStack(info, expectedCount)
    source = info
    assert(update() == 2)
    checkCostRow(bars, 1, costLabel(expectedCount), costText("craft", 248 * expectedCount, 0, opus))
    local expectedProfit = ns.SaleResult(314, 248, expectedCount)
    checkProfitRow(bars, 2, profitHeader(expectedCount), profitText(expectedProfit))
end

expectStack({ getterName = "GetBagItem", getterArgs = { 6, 1 } }, 50)

function BankButtonIDToInvSlotID(buttonID) return 39 + buttonID end
expectStack({ getterName = "GetInventoryItem", getterArgs = { "player", 40 } }, 30)
function GetInventoryItemLink(unit, slot)
    if unit == "player" and slot == 16 then return "item:2841" end
end
local equippedCount = 5
function GetInventoryItemCount(unit, slot)
    if unit == "player" and slot == 16 then return equippedCount end
    return 0
end
expectStack({ getterName = "GetInventoryItem", getterArgs = { "player", 16 } }, 5)
equippedCount = 0
expectStack({ getterName = "GetInventoryItem", getterArgs = { "player", 16 } }, 1)
BankButtonIDToInvSlotID, GetInventoryItemLink, GetInventoryItemCount = nil, nil, nil

function GetInboxItemLink(mailIndex, attachIndex)
    if mailIndex == 7 and attachIndex == 1 then return "item:2841" end
end
function GetInboxItem(mailIndex, attachIndex)
    if mailIndex == 7 and attachIndex == 1 then return "Bronze Bar", 2841, nil, 15 end
end
function GetSendMailItemLink(slot)
    if slot == 2 then return "item:2841" end
end
function GetSendMailItem(slot)
    if slot == 2 then return "Bronze Bar", 2841, nil, 12 end
end
expectStack({ getterName = "GetInboxItem", getterArgs = { 7 } }, 15)
expectStack({ getterName = "GetSendMailItem", getterArgs = { 2 } }, 12)
for _, bad in ipairs({ hidden, -1, "bad", false, 0, 1.5 }) do
    expectStack({ getterName = "GetInboxItem", getterArgs = { 7, bad } }, 1)
end
GetInboxItem, GetSendMailItem = nil, nil

function GetMerchantItemLink(index)
    return index == 3 and "item:2841" or "item:2840"
end
C_MerchantFrame = {
    GetItemInfo = function(index)
        if index == 3 then return { stackCount = 4 } end
        return { stackCount = 20 }
    end,
}
expectStack({ getterName = "GetMerchantItem", getterArgs = { 3 } }, 4)
expectStack({ getterName = "GetMerchantItem", getterArgs = { 1 } }, 1)
function GetBuybackItemLink(index)
    if index == 2 then return "item:2841" end
end
function GetBuybackItemInfo(index)
    if index == 2 then return "Bronze Bar", nil, 100, 6 end
end
expectStack({ getterName = "GetBuybackItem", getterArgs = { 2 } }, 6)
GetBuybackItemInfo = nil

C_TradeSkillUI = {
    GetRecipeSchematic = function(recipeID, recraft, level)
        assert(not recraft)
        if recipeID == 99 then error("unavailable") end
        if recipeID == 500 then
            return {
                outputItemID = 2841, quantityMin = level == 2 and 4 or 3,
                reagentSlotSchematics = {
                    { dataSlotIndex = 1, quantityRequired = 8, reagents = { { itemID = 2840 }, { itemID = 2841 } } },
                    { dataSlotIndex = 2, quantityRequired = 5, reagents = { { itemID = 2840 } } },
                },
            }
        end
    end,
}
expectStack({ getterName = "GetRecipeReagentItem", getterArgs = { 500, 1 } }, 8)
expectStack({ getterName = "GetRecipeReagentItem", getterArgs = { 500, 2 } }, 1)
expectStack({ getterName = "GetRecipeResultItem", getterArgs = { 500 } }, 3)
expectStack({ getterName = "GetRecipeResultItem", getterArgs = { 500, nil, nil, 2 } }, 4)
expectStack({ getterName = "GetRecipeResultItem", getterArgs = { 99 } }, 1)

function GetGuildBankItemLink(tab, slot)
    if tab == 2 and slot == 9 then return "item:2841" end
end
function GetGuildBankItemInfo(tab, slot)
    if tab == 2 and slot == 9 then return nil, 11 end
end
expectStack({ getterName = "GetGuildBankItem", getterArgs = { 2, 9 } }, 11)
GetGuildBankItemLink, GetGuildBankItemInfo = nil, nil

function GetLootSlotLink(slot) if slot == 1 then return "item:2841" end end
function GetLootSlotInfo(slot) if slot == 1 then return nil, "Bronze Bar", 5 end end
function GetLootRollItemLink(id) if id == 4 then return "item:2841" end end
function GetLootRollItemInfo(id) if id == 4 then return nil, "Bronze Bar", 3 end end
expectStack({ getterName = "GetLootItem", getterArgs = { 1 } }, 5)
expectStack({ getterName = "GetLootRollItem", getterArgs = { 4 } }, 3)
GetLootSlotLink, GetLootSlotInfo, GetLootRollItemLink, GetLootRollItemInfo = nil, nil, nil, nil

function GetQuestItemLink(kind, index) if kind == "reward" and index == 1 then return "item:2841" end end
function GetQuestItemInfo(kind, index) if kind == "reward" and index == 1 then return "Bronze Bar", nil, 7 end end
function GetQuestLogItemLink(kind, index) if index == 2 then return "item:2841" end end
function GetQuestLogChoiceInfo(index) if index == 2 then return "Bronze Bar", nil, 6 end end
function GetQuestLogRewardInfo(index) if index == 2 then return "Bronze Bar", nil, 9 end end
expectStack({ getterName = "GetQuestItem", getterArgs = { "reward", 1 } }, 7)
expectStack({ getterName = "GetQuestLogItem", getterArgs = { "choice", 2 } }, 6)
expectStack({ getterName = "GetQuestLogItem", getterArgs = { "reward", 2 } }, 9)
GetQuestItemLink, GetQuestItemInfo = nil, nil
GetQuestLogItemLink, GetQuestLogChoiceInfo, GetQuestLogRewardInfo = nil, nil, nil

function GetTradePlayerItemLink(id) if id == 1 then return "item:2841" end end
function GetTradePlayerItemInfo(id) if id == 1 then return "Bronze Bar", nil, 10 end end
function GetTradeTargetItemLink(id) if id == 3 then return "item:2841" end end
function GetTradeTargetItemInfo(id) if id == 3 then return "Bronze Bar", nil, 13 end end
expectStack({ getterName = "GetTradePlayerItem", getterArgs = { 1 } }, 10)
expectStack({ getterName = "GetTradeTargetItem", getterArgs = { 3 } }, 13)
GetTradePlayerItemLink, GetTradePlayerItemInfo = nil, nil
GetTradeTargetItemLink, GetTradeTargetItemInfo = nil, nil

prices[2841] = nil
assert(update() == 1 and not bars:value(profitHeader(1)))
shifted = false
prices[2841] = 314
assert(update() == 2 and bars:value(profitLabel) == profitText(50))

local bear = "|cnIQ2:|Hitem:8211:::::::101:14:1485::1:1:12722:1:28:5239:::::|h[Wild Leather Vest of the Bear]|h|r"
local eagle = "|cnIQ2:|Hitem:8211:::::::102:14:1485::1:1:12718:1:28:5239:::::|h[Wild Leather Vest of the Eagle]|h|r"
ns.SaveRecord(8211, 1000, "craft", now)
prices[8211], prices[bear], prices[eagle] = 900, 1200, 900
Auctionator.API.v1.GetAuctionPriceByItemLink = function(caller, itemLink)
    assert(caller == addonName)
    return prices[itemLink]
end
contents[0] = {
    { itemID = 8211, hyperlink = bear, stackCount = 1 },
    { itemID = 8211, hyperlink = eagle, stackCount = 1 },
}
source = { getterName = "GetBagItem", getterArgs = { 0, 1 } }
local bearUnit = profitText(140)
local eagleUnit = profitText(-145)
bars:replace({ id = 8211, hyperlink = bear })
assert(bars:visible() == 2)
checkCostRow(bars, 1, "LastCost", costText("craft", 1000, 0))
checkProfitRow(bars, 2, profitLabel, bearUnit)

bars.data = { id = 8211 }
assert(update() == 2 and bars:value(profitLabel) == bearUnit, "Resolve hovered variant links without Shift")
shifted = true
assert(update() == 2 and bars:value(profitHeader(1)) == bearUnit)

source.getterArgs[2] = 2
bars.data = { hyperlink = eagle }
prices[eagle] = nil
assert(update() == 1 and not bars:value(profitHeader(1)))
prices[eagle] = 900
assert(update() == 2 and bars:value(profitHeader(1)) == eagleUnit)

source = nil
bars.data = { id = 8211 }
assert(update() == 2 and bars:value(profitHeader(1)) == eagleUnit)
function bars:GetItem() return "Wild Leather Vest", bear, 8211 end
assert(update() == 2 and bars:value(profitHeader(1)) == bearUnit)
bars.data = { id = 8211, hyperlink = hidden }
bars.GetItem = nil
assert(update() == 2 and bars:value(profitHeader(1)) == eagleUnit)

local function bearLink() return bear end
GetInboxItemLink, GetSendMailItemLink = bearLink, bearLink
shifted = false
for getter, args in pairs({
    GetHyperlink = { bear }, GetInboxItem = { 7, 1 }, GetSendMailItem = { 2 },
}) do
    source = { getterName = getter, getterArgs = args }
    assert(update() == 2, getter .. " lost the vest's item link")
    checkProfitRow(bars, 2, profitLabel, bearUnit)
end

ns.SaveRecord(101, 100000, "craft", now, "Mage")
local mageCost = costText("craft", 100000, 0, "|cffffffffMage|r")
local spell = tooltip({ type = Enum.TooltipDataType.Spell, id = 9001 })
spell:AddLine("Craft Item")
onItem(spell, { type = Enum.TooltipDataType.Item, id = 101 })
assert(spell:NumLines() == 4 and spell:visible() == 4)
assert(spell:GetLeftLine(2).text == " " and spell:GetLeftLine(2).size == 6)
checkCostRow(spell, 3, "LastCost", mageCost)
checkProfitRow(spell, 4, profitLabel, profitText(4500))
shifted = true
ns.RefreshTooltips()
assert(spell:NumLines() == 4 and spell:visible() == 4)
checkCostRow(spell, 3, costLabel(1), mageCost)
checkProfitRow(spell, 4, profitHeader(1), profitText(4500))
shifted = false
ns.RefreshTooltips()
checkCostRow(spell, 3, "LastCost", mageCost)
checkProfitRow(spell, 4, profitLabel, profitText(4500))

ns.SaveRecord(2841, 248, "auction", now, "Alex")
ns.SaveRecord(8211, 1000, "craft", now, "Opus")
prices[2841], prices[8211] = 314, 1200
contents[0] = { { itemID = 2841, stackCount = 3 } }
local pattern = tooltip({ type = Enum.TooltipDataType.Item, id = 2841 })
function pattern:GetPrimaryTooltipInfo() return { getterName = "GetBagItem", getterArgs = { 0, 1 } } end
pattern:AddLine("Pattern: Wild Leather Vest")
onItem(pattern, pattern.data)
pattern:AddLine("Wild Leather Vest")
onItem(pattern, { type = Enum.TooltipDataType.Item, id = 8211, hyperlink = bear })
assert(pattern:NumLines() == 8 and pattern:visible() == 8)
assert(pattern:GetLeftLine(2).text == " " and pattern:GetLeftLine(6).text == " ")
checkCostRow(pattern, 3, "LastCost", costText("auction", 248, 0, "|cffffffffAlex|r"))
checkProfitRow(pattern, 4, profitLabel, profitText(50))
assert(pattern:GetLeftLine(5).text == "Wild Leather Vest")
checkCostRow(pattern, 7, "LastCost", costText("craft", 1000, 0, "|cffffffffOpus|r"))
checkProfitRow(pattern, 8, profitLabel, bearUnit)

shifted = true
ns.RefreshTooltips()
assert(pattern:NumLines() == 8 and pattern:visible() == 8)
checkCostRow(pattern, 3, costLabel(3), costText("auction", 744, 0, "|cffffffffAlex|r"))
checkProfitRow(pattern, 4, profitHeader(3), profitText(ns.SaleResult(314, 248, 3)))
checkCostRow(pattern, 7, costLabel(1), costText("craft", 1000, 0, "|cffffffffOpus|r"))
checkProfitRow(pattern, 8, profitHeader(1), bearUnit)

shifted = false
prices[2841] = nil
local asyncItem = tooltip({ id = 2841 })
asyncItem:AddLine("Bronze Bar")
onItem(asyncItem, asyncItem.data)
asyncItem:AddDoubleLine("Auction", "<314>")
assert(asyncItem:NumLines() == 5 and asyncItem:visible() == 4)
prices[2841] = 314
ns.RefreshTooltips()
assert(asyncItem:NumLines() == 5 and asyncItem:visible() == 5,
    "Reserved profit row must light up above later addon lines")
checkCostRow(asyncItem, 3, "LastCost", costText("auction", 248, 0, "|cffffffffAlex|r"))
checkProfitRow(asyncItem, 4, profitLabel, profitText(50))
assert(asyncItem:GetLeftLine(5).text == "Auction" and asyncItem:value("Auction") == "<314>")

prices[2841] = nil
local unpricedPattern = tooltip({ type = Enum.TooltipDataType.Item, id = 2841 })
unpricedPattern:AddLine("Pattern: Wild Leather Vest")
onItem(unpricedPattern, unpricedPattern.data)
unpricedPattern:AddLine("Wild Leather Vest")
onItem(unpricedPattern, { type = Enum.TooltipDataType.Item, id = 8211, hyperlink = bear })
assert(unpricedPattern:NumLines() == 8 and unpricedPattern:visible() == 7)
prices[2841] = 314
ns.RefreshTooltips()
assert(unpricedPattern:NumLines() == 8 and unpricedPattern:visible() == 8,
    "Reserved upper profit row must light up in place above the lower block")
checkCostRow(unpricedPattern, 3, "LastCost", costText("auction", 248, 0, "|cffffffffAlex|r"))
checkProfitRow(unpricedPattern, 4, profitLabel, profitText(50))
assert(unpricedPattern:GetLeftLine(5).text == "Wild Leather Vest")
checkCostRow(unpricedPattern, 7, "LastCost", costText("craft", 1000, 0, "|cffffffffOpus|r"))
checkProfitRow(unpricedPattern, 8, profitLabel, bearUnit)

local savedAuctionator = Auctionator
Auctionator = nil
local standalonePattern = tooltip({ type = Enum.TooltipDataType.Item, id = 2841 })
standalonePattern:AddLine("Pattern: Wild Leather Vest")
onItem(standalonePattern, standalonePattern.data)
standalonePattern:AddLine("Wild Leather Vest")
onItem(standalonePattern, { type = Enum.TooltipDataType.Item, id = 8211, hyperlink = bear })
assert(standalonePattern:NumLines() == 6 and standalonePattern:visible() == 6,
    "Standalone tooltips without a pricing addon must not allocate hidden profit rows")
Auctionator = savedAuctionator
ns.RefreshTooltips()
assert(standalonePattern:NumLines() == 7 and standalonePattern:visible() == 7,
    "An unreserved upper block must not append a late profit row below a lower block")
checkCostRow(standalonePattern, 3, "LastCost", costText("auction", 248, 0, "|cffffffffAlex|r"))
assert(standalonePattern:GetLeftLine(4).text == "Wild Leather Vest")
checkCostRow(standalonePattern, 6, "LastCost", costText("craft", 1000, 0, "|cffffffffOpus|r"))
checkProfitRow(standalonePattern, 7, profitLabel, bearUnit)

local cyrillicChars = {
    "\208\159", "\208\176", "\208\189", "\209\130", "\208\181", "\208\187",
    "\208\181", "\208\185", "\208\188", "\208\190", "\208\189", "\209\139",
}
local fullCyrillic = table.concat(cyrillicChars)
local function mageName(text) return "|cff40c7eb" .. text .. "|r" end

ns.SaveRecord(2841, 248, "craft", now, fullCyrillic .. "-Alpha", "MAGE")
contents[0] = { { itemID = 2841, stackCount = 20 } }

local narrow = tooltip({ id = 2841 })
narrow:AddLine("Bronze Bar")
onItem(narrow, narrow.data)
checkCostRow(narrow, 3, "LastCost", costText("craft", 248, 0, mageName(table.concat(cyrillicChars, "", 1, 3) .. "...")))

local medium = tooltip({ id = 2841 })
function medium:GetPrimaryTooltipInfo() return { getterName = "GetBagItem", getterArgs = { 0, 1 } } end
medium:AddLine(string.rep("W", 50))
local mediumBase = medium:GetWidth()
onItem(medium, medium.data)
assert(medium:GetWidth() == mediumBase, "Row 1 must not widen a medium tooltip")
checkCostRow(medium, 3, "LastCost", costText("craft", 248, 0, mageName(table.concat(cyrillicChars, "", 1, 9) .. "...")))

shifted = true
ns.RefreshTooltips()
assert(medium:GetWidth() == mediumBase, "Shifted Row 1 must not widen a medium tooltip")
checkCostRow(medium, 3, costLabel(20),
    costText("craft", 4960, 0, mageName(table.concat(cyrillicChars, "", 1, 4) .. "...")))
shifted = false
ns.RefreshTooltips()
assert(medium:GetWidth() == mediumBase)
checkCostRow(medium, 3, "LastCost", costText("craft", 248, 0, mageName(table.concat(cyrillicChars, "", 1, 9) .. "...")))

local wide = tooltip({ id = 2841 })
wide:AddLine(string.rep("W", 55))
local wideBase = wide:GetWidth()
onItem(wide, wide.data)
assert(wide:GetWidth() == wideBase)
checkCostRow(wide, 3, "LastCost", costText("craft", 248, 0, mageName(fullCyrillic)))

local growable = tooltip({ type = Enum.TooltipDataType.Item, id = 2841 })
growable:AddLine("Pattern")
onItem(growable, growable.data)
checkCostRow(growable, 3, "LastCost",
    costText("craft", 248, 0, mageName(table.concat(cyrillicChars, "", 1, 3) .. "...")))
growable:AddLine(string.rep("W", 55))
onItem(growable, { type = Enum.TooltipDataType.Item, id = 8211, hyperlink = bear })
checkCostRow(growable, 3, "LastCost", costText("craft", 248, 0, mageName(fullCyrillic)))

ns.SaveRecord(2841, 248, "craft", now, "!!!!!", "MAGE")
local narrowGlyphs = tooltip({ id = 2841 })
narrowGlyphs:AddLine("Bar")
onItem(narrowGlyphs, narrowGlyphs.data)
checkCostRow(narrowGlyphs, 3, "LastCost", costText("craft", 248, 0, mageName("!!!!!")))

ns.SaveRecord(2841, 248, "craft", now, fullCyrillic, "MAGE")
local secretTip = tooltip({ id = 2841 })
function secretTip:GetWidth() return secretWidth end
secretTip:AddLine("Bar")
onItem(secretTip, secretTip.data)
checkCostRow(secretTip, 3, "LastCost", costText("craft", 248, 0, mageName(fullCyrillic)))
