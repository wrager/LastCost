local function money(amount, separateThousands)
    assert(separateThousands == true and amount >= 0)
    return "<" .. amount .. ">"
end
GetMoneyString = money
local addonName, ns = ...
assert(addonName == "LastCost")

local onItem
Enum = { TooltipDataType = { Item = 0 } }
TooltipDataProcessor = {
    AddTooltipPostCall = function(kind, callback)
        assert(kind == Enum.TooltipDataType.Item and not onItem)
        onItem = callback
    end,
}
ns.AttachTooltips()
ns.AttachTooltips()
assert(onItem)

local now, shifted = 1800000000, false
function time() return now end
function IsShiftKeyDown() return shifted end
function GetClassColor(class)
    assert(class)
    if class == "MAGE" then return 0.25, 0.78, 0.92 end
    if class == "UNKNOWN" then return 0.25, nil, 0.92 end
end
C_Container = { GetContainerNumSlots = function() return 0 end }
Enum.BagIndex = { Backpack = 0 }
NUM_TOTAL_EQUIPPED_BAG_SLOTS = 5
local hidden = {}
issecretvalue = function(value) return value == hidden end
ns.OpenMarket("Test")
ns.SaveRecord(101, 100000, "craft", now, "Test Smith-Alpha", "MAGE")
ns.SaveRecord(102, 20, "craft", now - 3 * 86400)
local prices, reads = { [101] = 110000, [102] = 21 }, 0
Auctionator = { API = { v1 = {
    GetAuctionPriceByItemID = function(caller, id)
        assert(shifted and caller == addonName, "Only request the market price while Shift is held")
        reads = reads + 1
        return prices[id]
    end,
} } }

local normalFont = { path = "Fonts\\FRIZQT__.TTF", size = 12, flags = "" }
local function font(text)
    local field = {
        text = text, shown = true, font = normalFont,
        path = normalFont.path, size = normalFont.size, flags = normalFont.flags,
    }
    function field:GetFontObject() return self.font end
    function field:SetFontObject(value)
        if value == self.font then return end
        self.font = value
        if value then
            self.overridden = false
            self.path, self.size, self.flags = value.path, value.size, value.flags
        end
    end
    function field:GetFont() return self.path, self.size, self.flags end
    function field:SetFont(path, size, flags)
        self.overridden = true
        self.path, self.size, self.flags = path, size, flags
    end
    function field:SetText(value) self.text = value end
    function field:SetTextColor(r, g, b) self.color = { r, g, b } end
    function field:Show() self.shown = true end
    function field:Hide() self.shown = false end
    return field
end

local function checkColor(field, r, g, b)
    local color = assert(field.color, field.text)
    assert(color[1] == r and color[2] == g and color[3] == b, field.text)
end

local function checkRow(tip, row, label, value)
    local left, right = tip:GetLeftLine(row), tip:GetRightLine(row)
    assert(left.shown and right.shown, tostring(row))
    assert(left.text == label, "Expected left '" .. label .. "', got '" .. tostring(left.text) .. "'")
    assert(right.text == value, "Expected right '" .. value .. "', got '" .. tostring(right.text) .. "'")
    assert(left.font == normalFont and right.font == normalFont and left.size == 12 and right.size == 12)
    checkColor(left, 1, 0.82, 0)
    checkColor(right, 1, 1, 1)
end

local function tooltip(data)
    local tip = { lines = {}, hooks = {}, data = data, shown = true }
    function tip:HookScript(event, callback)
        assert(not self.hooks[event])
        self.hooks[event] = callback
    end
    function tip:NumLines() return #self.lines end
    function tip:GetLeftLine(index) return self.lines[index][1] end
    function tip:GetRightLine(index) return self.lines[index][2] end
    function tip:IsForbidden() return self.forbidden end
    function tip:IsShown() return self.shown end
    function tip:Show() self.shown = true end
    function tip:GetPrimaryTooltipData() return self.data end
    function tip:AddLine(text)
        self.lines[#self.lines + 1] = { font(text) }
    end
    function tip:AddDoubleLine(label, value, lr, lg, lb, r, g, b)
        local left, right = font(label), font(value)
        left:SetTextColor(lr, lg, lb)
        right:SetTextColor(r, g, b)
        self.lines[#self.lines + 1] = { left, right }
    end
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
local profitLabel = ns.Text.profit
local dot = " |cff777777\194\183|r "
local mageTest = "|cff40c7ebTest|r"
local whiteTest = "|cffffffffTest|r"
local function badge(days)
    return "|cff9e9e9e(" .. string.format(ns.Text.age, days) .. ")|r"
end
local function header(source, meta)
    local base = ns.SourceLabel(source)
    return meta and (base .. dot .. meta) or base
end
local function amount(value)
    return "<" .. value .. ">"
end
local function profitText(value, materials)
    local mark = value > 0 and "+" or value < 0 and "-" or "="
    return ns.FormatProfitText(value, materials, mark, function(v) return money(v, true) end)
end
local function stackLabel(count) return ns.CountLabel(ns.Text.stack, count) end
local function bagsLabel(count) return ns.CountLabel(ns.Text.bags, count) end

local bag = tooltip({ id = 101 })
bag:AddDoubleLine(hidden, hidden)
onItem(bag, bag.data)
bag:AddDoubleLine("Seller", "Banker")
onItem(bag, bag.data)
local bagSpacer = bag:GetLeftLine(2)
assert(bagSpacer.text == " " and bagSpacer.size == 6, "Expected a half-height spacer line before the cost")
assert(bag:NumLines() == 4)
checkRow(bag, 3, header("craft", mageTest .. " " .. badge(0)), amount(100000))
assert(not bag:value(profitLabel) and reads == 0)
assert(bag:GetLeftLine(4).text == "Seller")
now = now + 86399
ns.RefreshTooltips()
checkRow(bag, 3, header("craft", mageTest .. " " .. badge(0)), amount(100000))
now = now + 1
ns.RefreshTooltips()
checkRow(bag, 3, header("craft", mageTest .. " " .. badge(1)), amount(100000))

local link = tooltip({ hyperlink = "|Hitem:102:0|h[Item]|h" })
link:AddDoubleLine("Unrelated line", "19c")
link:AddDoubleLine("Mail", "Attachment")
onItem(link, link.data)
assert(link:GetLeftLine(3).text == " " and link:GetLeftLine(3).size == 6)
assert(link:NumLines() == 4)
checkRow(link, 4, header("craft", badge(4)), amount(20))

local purchased = tooltip({ id = 104 })
onItem(purchased, purchased.data)
for _, record in ipairs({
    { source = "vendor", player = "Test-Alpha", class = "MAGE", meta = mageTest },
    { source = "auction", player = "Test Smith", class = "UNKNOWN", date = now, meta = whiteTest .. " " .. badge(0) },
    { source = "vendor", player = "Test", date = "unknown", meta = whiteTest },
    { source = "auction" },
}) do
    ns.SaveRecord(104, 50, record.source, record.date, record.player, record.class)
    ns.RefreshTooltips()
    checkRow(purchased, 1, header(record.source, record.meta), amount(50))
end
ns.SaveRecord(104, 50, "vendor", nil, "Test-Alpha", "MAGE")

shifted = true
local comparison = tooltip({ id = 102 })
onItem(comparison, comparison.data)
assert(comparison:NumLines() == 2, "The expanded single-item tooltip should show cost and profit without an author row")
checkRow(comparison, 1, header("craft", badge(4)), amount(20))
checkRow(comparison, 2, profitLabel, profitText(-1, 20))
ns.RefreshTooltips()
assert(bag:visible() == 5)
checkRow(bag, 3, header("craft", mageTest .. " " .. badge(1)), amount(100000))
checkRow(bag, 5, profitLabel, profitText(4500, 100000))
assert(link:value(profitLabel) == profitText(-1, 20) and reads > 0)
assert(purchased:visible() == 1 and not purchased:value(profitLabel))
checkRow(purchased, 1, header("vendor", mageTest), amount(50))
ns.batches[104] = nil

ns.SaveRecord(101, 1450, "craft", now)
ns.SaveRecord(102, 19, "craft", now)
ns.RefreshTooltips()
assert(bag:NumLines() == 5 and bag:value(header("craft", badge(0))) == amount(1450))
checkRow(bag, 5, profitLabel, profitText(103050, 1450))
ns.SaveRecord(101, 1450, "craft", now, "Smith", "UNKNOWN")
ns.RefreshTooltips()
checkRow(bag, 3, header("craft", "|cffffffffSmith|r " .. badge(0)), amount(1450))
assert(bag:value("Seller") == "Banker" and bag:GetLeftLine(1).text == hidden)
assert(link:value("Mail") == "Attachment" and link:value("Unrelated line") == "19c")
assert(link:value(profitLabel) == profitText(0, 19))
checkRow(comparison, 2, profitLabel, profitText(0, 19))
prices[102] = nil
ns.RefreshTooltips()
assert(comparison:visible() == 1 and not comparison:value(profitLabel))
prices[102] = 23
ns.RefreshTooltips()
checkRow(comparison, 2, profitLabel, profitText(2, 19))

shifted = false
ns.RefreshTooltips()
assert(bag:visible() == 4 and not bag:value(profitLabel))
assert(bag:value("Seller") == "Banker" and bag:GetLeftLine(1).text == hidden)
assert(comparison:visible() == 1 and link:visible() == 4)
checkRow(bag, 3, header("craft", "|cffffffffSmith|r " .. badge(0)), amount(1450))
shifted = true
ns.RefreshTooltips()
checkRow(comparison, 1, header("craft", badge(0)), amount(19))
assert(comparison:visible() == 2 and bag:NumLines() == 5 and bag:visible() == 5)
assert(link:NumLines() == 5 and comparison:NumLines() == 2)

ns.batches[101] = nil
ns.RefreshTooltips()
assert(bag:visible() == 2 and bag:value("Seller") == "Banker")
assert(not bagSpacer.shown and bagSpacer.size == 12, "Hiding the spacer must restore its default font size")
ns.SaveRecord(101, 1, "craft", now + 60)
ns.RefreshTooltips()
assert(bag:NumLines() == 5 and bag:value(header("craft", badge(0))) == amount(1))
assert(bagSpacer.shown and bagSpacer.text == " " and bagSpacer.size == 6)
ns.SaveRecord(101, 1, "craft")
ns.RefreshTooltips()
assert(bag:visible() == 5)
checkRow(bag, 5, profitLabel, profitText(104499, 1))
ns.SaveRecord(101, 10000000)
ns.RefreshTooltips()
assert(bag:value(header("craft")) == amount(10000000))

comparison.shown = false
ns.batches[102] = nil
ns.RefreshTooltips()
assert(link:visible() == 2 and link:value("Mail") == "Attachment")
assert(not comparison.shown)
ns.SaveRecord(102, 20, "craft", now)
ns.RefreshTooltips()
assert(link:NumLines() == 5 and link:value(header("craft", badge(0))) == amount(20))

local clearedSpacer = bagSpacer
bag.hooks.OnTooltipCleared(bag)
assert(clearedSpacer.size == 12 and clearedSpacer.font == normalFont and not clearedSpacer.overridden,
    "Clearing the tooltip must detach and reattach the pooled spacer FontObject")
local skinned = tooltip({ id = 101 })
skinned:AddLine("Header")
function skinned:AddLine(text)
    local line = font(text)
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
bag.lines = {}
bag.data = { id = 103 }
onItem(bag, bag.data)
assert(bag:NumLines() == 0)
ns.SaveRecord(103, 20, "craft", now)
ns.RefreshTooltips()
assert(bag:value(header("craft", badge(0))) == amount(20))
bag:replace({ id = hidden, hyperlink = hidden })
assert(bag:NumLines() == 0)
bag:replace({ id = 102 })
assert(bag:value(header("craft", badge(0))) == amount(20))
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
    [5] = { { itemID = 2841, stackCount = 14 } },
    [6] = { { itemID = 2841, stackCount = 50 } },
}
C_Container = {
    GetContainerNumSlots = function(index)
        assert(shifted and index >= 0 and index <= 6)
        return contents[index] and #contents[index] or 0
    end,
    GetContainerItemID = function(index, slot)
        assert(index >= 0 and index <= 5, "Bag total must exclude bank bags")
        return contents[index][slot].itemID
    end,
    GetContainerItemInfo = function(index, slot)
        assert(shifted)
        return contents[index] and contents[index][slot]
    end,
}

ns.SaveRecord(2841, 248, "craft", now)
prices[2841] = 314
local bars = tooltip({ id = 2841 })
local source = { getterName = "GetBagItem", getterArgs = { 0, 1 } }
function bars:GetProcessingTooltipInfo() return self.processing end
function bars:GetPrimaryTooltipInfo() return source end
local function update()
    ns.RefreshTooltips()
    return bars:visible()
end

local barHeader = header("craft", badge(0))
bars.processing = source
onItem(bars, bars.data)
bars.processing = nil
assert(bars:visible() == 6)
checkRow(bars, 1, barHeader, amount(248))
checkRow(bars, 2, stackLabel(14), amount(3472))
checkRow(bars, 3, bagsLabel(28), amount(6944))
checkRow(bars, 4, profitLabel, profitText(50, 248))
checkRow(bars, 5, stackLabel(14), profitText(704, 3472))
checkRow(bars, 6, bagsLabel(28), profitText(1408, 6944))
assert(update() == 6 and bars:NumLines() == 6)

bars.data.hyperlink = "|cnIQ1:|Hitem:2841|h[Bronze Bar]|h|r"
contents[0][1].hyperlink = "|cffffffff|Hitem:2841|h[Bronze Bar]|h|r"
assert(update() == 6, "Link colors must not drop the hovered stack or bag total")
checkRow(bars, 2, stackLabel(14), amount(3472))
checkRow(bars, 3, bagsLabel(28), amount(6944))
contents[0][1].hyperlink = "item:2841::::::::::::1"
assert(update() == 2 and bars:value(barHeader) == amount(248) and bars:value(profitLabel) == profitText(50, 248))
bars.data.hyperlink, contents[0][1].hyperlink = nil, nil

contents[5] = {}
assert(update() == 4)
checkRow(bars, 1, barHeader, amount(248))
checkRow(bars, 2, bagsLabel(14), amount(3472))
checkRow(bars, 3, profitLabel, profitText(50, 248))
checkRow(bars, 4, bagsLabel(14), profitText(704, 3472))

contents[0][1].stackCount = 1
assert(update() == 2 and bars:value(profitLabel) == profitText(50, 248))
contents[5][1] = { itemID = 2841, stackCount = 1 }
prices[2841] = 262
assert(update() == 4)
checkRow(bars, 1, barHeader, amount(248))
checkRow(bars, 2, bagsLabel(2), amount(496))
checkRow(bars, 3, profitLabel, profitText(0, 248))
checkRow(bars, 4, bagsLabel(2), profitText(1, 496))
prices[2841] = 261
assert(update() == 4)
checkRow(bars, 3, profitLabel, profitText(-1, 248))
checkRow(bars, 4, bagsLabel(2), profitText(-1, 496))

prices[2841] = 314
contents[0][1].stackCount = 14
for _, info in ipairs({
    { getterName = "GetHyperlink", getterArgs = { "item:2841" } },
    { getterName = "GetBagItem", getterArgs = { 0, 2 } },
    { getterName = "GetBagItem", getterArgs = { hidden, 1 } },
    { getterName = "GetBagItem", getterArgs = hidden },
}) do
    source = info
    assert(update() == 4)
    checkRow(bars, 2, bagsLabel(15), amount(3720))
    checkRow(bars, 4, bagsLabel(15), profitText(754, 3720))
end

source = { getterName = "GetBagItem", getterArgs = { 6, 1 } }
assert(update() == 6)
checkRow(bars, 2, stackLabel(50), amount(12400))
checkRow(bars, 3, bagsLabel(15), amount(3720))
checkRow(bars, 5, stackLabel(50), profitText(2515, 12400))
checkRow(bars, 6, bagsLabel(15), profitText(754, 3720))

function BankButtonIDToInvSlotID(buttonID) return 39 + buttonID end
source = { getterName = "GetInventoryItem", getterArgs = { "player", 40 } }
assert(update() == 6, "Main bank slots must show their hovered stack alongside bag totals")
checkRow(bars, 2, stackLabel(30), amount(7440))
checkRow(bars, 3, bagsLabel(15), amount(3720))
BankButtonIDToInvSlotID = nil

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
    if slot == 2 then return "Bronze Bar", 2841, nil, 15 end
end
for _, info in ipairs({
    { getterName = "GetInboxItem", getterArgs = { 7 } },
    { getterName = "GetSendMailItem", getterArgs = { 2 } },
}) do
    source = info
    assert(update() == 6, info.getterName .. " must show the mail stack separately from an equal bag total")
    checkRow(bars, 2, stackLabel(15), amount(3720))
    checkRow(bars, 3, bagsLabel(15), amount(3720))
end
GetInboxItem, GetSendMailItem = nil, nil

contents[0], contents[5] = {}, {}
assert(update() == 2 and bars:value(profitLabel) == profitText(50, 248))
prices[2841] = nil
assert(update() == 1 and not bars:value(profitLabel) and bars:value(barHeader) == amount(248))
shifted = false
prices[2841] = 314
assert(update() == 1 and bars:value(barHeader) == amount(248))

local bear = "|cnIQ2:|Hitem:8211:::::::101:14:1485::1:1:12722:1:28:5239:::::|h[Wild Leather Vest of the Bear]|h|r"
local eagle = "|cnIQ2:|Hitem:8211:::::::102:14:1485::1:1:12718:1:28:5239:::::|h[Wild Leather Vest of the Eagle]|h|r"
local anotherBear = bear:gsub("101:14", "103:21")
C_Item = {}
function C_Item.GetItemInfoInstant(id)
    return id, nil, nil, id == 8211 and "INVTYPE_CHEST" or ""
end
ns.SaveRecord(8211, 1000, "craft", now)
prices[8211], prices[bear], prices[eagle] = 900, 1200, 900
Auctionator.API.v1.GetAuctionPriceByItemLink = function(caller, itemLink)
    assert(shifted and caller == addonName)
    return prices[itemLink]
end
contents[0] = {
    { itemID = 8211, hyperlink = bear, stackCount = 1 },
    { itemID = 8211, hyperlink = eagle, stackCount = 1 },
    { itemID = 8212, hyperlink = bear:gsub("8211", "8212"), stackCount = 1 },
}
contents[5] = { { itemID = 8211, hyperlink = anotherBear, stackCount = 1 } }
source = { getterName = "GetBagItem", getterArgs = { 0, 1 } }
local vestHeader = header("craft", badge(0))
local bearUnit = profitText(140, 1000)
local bearTotal = profitText(280, 2000)
local eagleUnit = profitText(-145, 1000)
bars:replace({ id = 8211, hyperlink = bear })
assert(bars:visible() == 1)
shifted = true
assert(update() == 4, "Shift lost the vest's variant price or count")
checkRow(bars, 1, vestHeader, amount(1000))
checkRow(bars, 2, bagsLabel(2), amount(2000))
checkRow(bars, 3, profitLabel, bearUnit)
checkRow(bars, 4, bagsLabel(2), bearTotal)
prices[eagle] = 1200
assert(update() == 4)
checkRow(bars, 4, bagsLabel(2), bearTotal)
prices[eagle] = nil
assert(update() == 4)
checkRow(bars, 4, bagsLabel(2), bearTotal)
source.getterArgs[2] = 2
bars.data = { hyperlink = eagle }
assert(update() == 1 and not bars:value(profitLabel))
prices[eagle] = 900
assert(update() == 2 and bars:value(profitLabel) == eagleUnit)

source.getterArgs[2] = 1
bars.data = { id = 8211 }
assert(update() == 4)
checkRow(bars, 4, bagsLabel(2), bearTotal)
contents[0][2].hyperlink = nil
assert(update() == 2 and bars:value(profitLabel) == bearUnit)
contents[0][2].hyperlink = eagle
assert(update() == 4)
checkRow(bars, 4, bagsLabel(2), bearTotal)
source = nil
assert(update() == 2 and bars:value(profitLabel) == eagleUnit)
function bars:GetItem() return "Wild Leather Vest", bear, 8211 end
assert(update() == 4)
checkRow(bars, 4, bagsLabel(2), bearTotal)
bars.data = { id = 8211, hyperlink = eagle }
assert(update() == 2 and bars:value(profitLabel) == eagleUnit)
bars.data = { id = 8211, hyperlink = hidden }
bars.GetItem = nil
assert(update() == 2 and bars:value(profitLabel) == eagleUnit)

bars.data = { id = 8211 }
local function bearLink() return bear end
GetInboxItemLink, GetSendMailItemLink = bearLink, bearLink
for getter, args in pairs({
    GetHyperlink = { bear }, GetInboxItem = { 7, 1 }, GetSendMailItem = { 2 },
}) do
    source = { getterName = getter, getterArgs = args }
    assert(update() == 4, getter .. " lost the vest's item link")
    checkRow(bars, 4, bagsLabel(2), bearTotal)
end

for _, bad in ipairs({ hidden, -1, "bad", false, 0, 1.5 }) do
    source = { getterName = "GetInboxItem", getterArgs = { 7, bad } }
    assert(update() == 2 and bars:value(profitLabel) == eagleUnit, "Do not substitute the first attachment")
end
source = nil
function C_Item.GetItemInfoInstant(id) return id, nil, nil, "" end
bars.data.hyperlink = bear
assert(update() == 4)
checkRow(bars, 4, bagsLabel(2), bearTotal)
contents[0][2].hyperlink = nil
assert(update() == 2 and bars:value(profitLabel) == bearUnit, "Do not show a partial bag total")

Enum.TooltipDataType.Spell = 1
contents[0], contents[5] = {}, {}
shifted = false
ns.SaveRecord(101, 100000, "craft", now, "Smith")
local smithCraft = header("craft", "|cffffffffSmith|r " .. badge(0))
local spell = tooltip({ type = Enum.TooltipDataType.Spell, id = 9001 })
spell:AddLine("Craft Item")
onItem(spell, { type = Enum.TooltipDataType.Item, id = 101 })
assert(spell:NumLines() == 3 and spell:visible() == 3)
assert(spell:GetLeftLine(2).text == " " and spell:GetLeftLine(2).size == 6)
checkRow(spell, 3, smithCraft, amount(100000))
shifted = true
ns.RefreshTooltips()
assert(spell:NumLines() == 4 and spell:visible() == 4)
checkRow(spell, 3, smithCraft, amount(100000))
checkRow(spell, 4, profitLabel, profitText(4500, 100000))
shifted = false
ns.RefreshTooltips()
assert(spell:NumLines() == 4 and spell:visible() == 3 and not spell:value(profitLabel))
checkRow(spell, 3, smithCraft, amount(100000))

ns.SaveRecord(2841, 248, "auction", now, "Buyer")
ns.SaveRecord(8211, 1000, "craft", now, "Tailor")
local buyerHeader = header("auction", "|cffffffffBuyer|r " .. badge(0))
local tailorHeader = header("craft", "|cffffffffTailor|r " .. badge(0))
prices[2841], prices[8211] = 314, 1200
local pattern = tooltip({ type = Enum.TooltipDataType.Item, id = 2841 })
pattern:AddLine("Pattern: Wild Leather Vest")
onItem(pattern, pattern.data)
pattern:AddLine("Wild Leather Vest")
onItem(pattern, { type = Enum.TooltipDataType.Item, id = 8211 })
assert(pattern:NumLines() == 6 and pattern:visible() == 6)
assert(pattern:GetLeftLine(2).text == " " and pattern:GetLeftLine(5).text == " ")
checkRow(pattern, 3, buyerHeader, amount(248))
assert(pattern:GetLeftLine(4).text == "Wild Leather Vest")
checkRow(pattern, 6, tailorHeader, amount(1000))

shifted = true
ns.RefreshTooltips()
assert(pattern:NumLines() == 7 and pattern:visible() == 7)
checkRow(pattern, 3, buyerHeader, amount(248))
assert(pattern:GetLeftLine(4).text == "Wild Leather Vest")
checkRow(pattern, 6, tailorHeader, amount(1000))
checkRow(pattern, 7, profitLabel, bearUnit)

shifted = false
ns.RefreshTooltips()
assert(pattern:NumLines() == 7 and pattern:visible() == 6 and not pattern:value(profitLabel))
checkRow(pattern, 3, buyerHeader, amount(248))
checkRow(pattern, 6, tailorHeader, amount(1000))

shifted = true
local shiftedPattern = tooltip({ type = Enum.TooltipDataType.Item, id = 2841 })
shiftedPattern:AddLine("Pattern: Wild Leather Vest")
onItem(shiftedPattern, shiftedPattern.data)
assert(shiftedPattern:NumLines() == 4 and shiftedPattern:visible() == 4)
shiftedPattern:AddLine("Wild Leather Vest")
onItem(shiftedPattern, { type = Enum.TooltipDataType.Item, id = 8211 })
assert(shiftedPattern:NumLines() == 8 and shiftedPattern:visible() == 7)
checkRow(shiftedPattern, 3, buyerHeader, amount(248))
assert(not shiftedPattern:GetLeftLine(4).shown)
assert(shiftedPattern:GetLeftLine(5).text == "Wild Leather Vest" and shiftedPattern:GetLeftLine(6).text == " ")
checkRow(shiftedPattern, 7, tailorHeader, amount(1000))
checkRow(shiftedPattern, 8, profitLabel, bearUnit)

contents[0] = { {}, { itemID = 2841, stackCount = 14 }, { itemID = hidden, stackCount = 5 } }
source = { getterName = "GetBagItem", getterArgs = { 0, 2 } }
local secretBag = tooltip({ id = 2841 })
function secretBag:GetPrimaryTooltipInfo() return source end
onItem(secretBag, secretBag.data)
assert(secretBag:visible() == 4)
checkRow(secretBag, 1, buyerHeader, amount(248))
checkRow(secretBag, 2, stackLabel(14), amount(3472))
checkRow(secretBag, 3, profitLabel, profitText(50, 248))
checkRow(secretBag, 4, stackLabel(14), profitText(704, 3472))
contents[0][3] = nil
onItem(secretBag, secretBag.data)
assert(secretBag:visible() == 4)
checkRow(secretBag, 2, bagsLabel(14), amount(3472))
checkRow(secretBag, 4, bagsLabel(14), profitText(704, 3472))
