local _, ns = ...
local offers, offersBox = cancellingTab()
tab.CurrentPricesListing = offers.ResultsListing
local offer = offersBox.rows[1]
offer.rowData = { itemLink = sword.itemLink, itemID = sword.itemID }
ns.WatchSelling()
ns.RefreshSelling({})
AuctionatorSellingTabMixin.OnLoad(tab)
assert(tab.loaded)
AuctionatorSellingFrame = tab
ns.RefreshSelling()
ns.RefreshSelling()
local title = form.TitleArea
assert(#form.Price.labels == 0, "Keep sale estimates in the title area")
assert(#title.labels == 0)
checkSaleRows(title)
function title:GetWidth() return 600 end
function title.Text:SetWidth(width) self.width = width end
function title.Text:CanWordWrap() return self.wrapped ~= false end
function title.Text:GetUnboundedStringWidth() return self:GetStringWidth() end
local list = assert(first.textures[1], "Missing triangle texture for the indicator")
for _, owners in ipairs({ 1, 2, 0 }) do
    offer.rowData.totalNumberOfOwners = math.max(1, owners)
    offer.rowData.containsOwnerItem = owners > 0
    tab.CurrentPricesListing:UpdateTable()
    ns.RefreshSelling()
    assert(#offer.textures == 0 and #offer.labels == 0, "Leave the public price list unmarked")
end
local equal = first.labels[1]
assert(list.path == "Interface\\Buttons\\UI-SortArrow" and list.width > 0 and list.height > 0)
local function greenUp()
    return not list.hidden and equal.hidden and list.coords[3] == 1 and list.coords[4] == 0
        and list.color[2] == 1 and list.color[1] < 0.5
end
local function redDown()
    return not list.hidden and equal.hidden and list.coords[3] == 0 and list.coords[4] == 1
        and list.color[1] == 1 and list.color[2] < 0.5
end
assert(#title.labels == 0)
checkSaleRows(title)
assert(greenUp() and #first.labels == 1 and #first.textures == 1)
assert(first:OnClick() == sword and first:OnEnter() == sword.itemLink)
Auctionator.Database:SetPrice(sword.itemLink, 900000)
assert(redDown(), "The indicator missed a delayed price update from Auctionator")
Auctionator.Database:SetPrice(sword.itemLink, 1100000)
local slot = {}
local copper = {
    itemID = 2847, itemName = "Copper Shortsword", quality = 2, auctionable = true,
    itemLink = "|cnIQ2:|Hitem:2847::::::::32:1490:::::::::|h[Copper Shortsword]|h|r",
    itemCount = 2, locations = { slot, {} },
}
form.itemInfo = { itemID = copper.itemID, itemLink = copper.itemLink, location = slot, count = 2 }
form:UpdateSalesPrice(2000)
assert(#title.labels == 0)
checkSaleRows(title)
ns.SaveRecord(2847, 1450, "vendor")
prices[copper.itemLink] = 2000
first:SetItemInfo(copper)
view:Hide()
form:Hide()
form:UpdateSalesPrice(2000)
view:UpdateGroupHeights()
assert(list.hidden and #title.labels == 0, "Hidden selling frames must skip price and bag updates")
view:Show()
form:Show()
form:Update()
view:UpdateGroupHeights()
local costLabel, cost, profitLabel, profit = unpack(title.labels)
for _, label in ipairs(title.labels) do
    assert(label.font == "GameFontNormalSmall" and label.wrapped == false)
end
function profit:GetStringWidth()
    local text = (self.text or ""):gsub("|T.-|t", "  "):gsub("|cff%x%x%x%x%x%x(.-)|r", "%1")
    return #text * 5
end
local function checkColumns()
    assert(cost.point[4] <= 70, "Keep the sale amounts clear of Refresh")
    local right = title:GetWidth()
    for _, pair in ipairs({ {cost, profit}, {costLabel, profitLabel} }) do
        local upper, lower = unpack(pair)
        for _, value in ipairs(pair) do
            assert(value.point[1] == "TOPRIGHT" and value.point[2] == title and value.point[3] == "TOPRIGHT")
            assert(value.point[4] < right)
        end
        assert(upper.point[4] == lower.point[4] and upper.point[5] > lower.point[5])
        right = upper.point[4] - math.max(upper:GetStringWidth(), lower:GetStringWidth())
    end
    if title.Text.width and title.Text.width > 0 then
        assert(title.Text.width + 9 < title:GetWidth() + right and not title.Text.wrapped)
    end
end
form:Update()
assert(greenUp(), "Expected an indicator for a sword with a known price and no auction key")
checkSaleRows(title, 1450, 450, 1, "vendor")
checkColumns()
local name = title.Text
title.Text = nil
form:UpdateSalesPrice(2000)
assert(not profit.hidden)
title.Text = name
form:UpdateSalesPrice(1076.5)
assert(profit.hidden and not cost.hidden, "Buyouts must use whole copper")
form:UpdateSalesPrice(1076)
checkSaleRows(title, 1450, -428, 1, "vendor")
form.Price:input("SilverBox", 2076)
checkSaleRows(title, 1450, 522, 1, "vendor")
GetCoinTextureString, C_CurrencyInfo = C_CurrencyInfo.GetCoinTextureString, nil
form:Update()
checkSaleRows(title, 1450, 522, 1, "vendor")
C_CurrencyInfo, GetCoinTextureString = { GetCoinTextureString = GetCoinTextureString }, nil
Auctionator.Database:SetPrice(copper.itemLink, 1200)
assert(redDown() and profit.text:sub(1, 1) == "+", "The indicator missed a delayed price update from Auctionator")
first:SetItemInfo(sword)
view:UpdateGroupHeights()
form.itemInfo = sword
form:UpdateSalesPrice(1100000)
checkSaleRows(title, 1000000, 45000)
form.Price:input("GoldBox", 1000000)
checkSaleRows(title, 1000000, -50000)
assert(greenUp() and prices[sword.itemLink] == 1100000)
form.Price:input("SilverBox", 1052700)
assert(profit.text:sub(1, 1) == "+")
form.Price:input("CopperBox", 1052631)
checkSaleRows(title, 1000000, -1)
form.Price:input("GoldBox", 0)
assert(profit.hidden and greenUp())
form:UnlockItem()
assert(profit.hidden)
form.itemInfo = potion
form:UpdateSalesPrice(20000)
checkSaleRows(title, 10000, 9000)
form.Quantity:input(30)
checkSaleRows(title, 10000, 270000, 30)
form.Quantity:SetNumber(1)
checkSaleRows(title, 10000, 9000)
form.itemInfo = sword
form:UpdateSalesPrice(1000000)
checkSaleRows(title, 1000000, -50000)

first:SetItemInfo(potion)
assert(list.hidden and equal.hidden)
prices[potion.itemLink] = 9900
view:UpdateGroupHeights()
assert(redDown() and first:OnEnter() == potion.itemLink)
first:Hide()
view:UpdateGroupHeights()
first:Show()
assert(redDown())
first:SetItemInfo({ itemID = 25, auctionable = true, locations = {} })
view:UpdateGroupHeights()
assert(list.hidden and equal.hidden)
first:SetItemInfo(nil)
view:UpdateGroupHeights()
assert(list.hidden and equal.hidden)
first:SetItemInfo(copper)
form.itemInfo = { itemID = 2847, itemLink = copper.itemLink, count = 1 }
form:UpdateSalesPrice(2000, 1000)
ns.RefreshSelling()
assert(redDown())
checkSaleRows(title, 1450, 450, 1, "vendor")
assert(form.Price:GetAmount() == 2000 and form.BidPrice:GetAmount() == 1000)
local secret = {}
function issecretvalue(value) return value == secret end
for _, count in ipairs({ 0, secret }) do
    copper.itemCount, form.itemInfo.count = count, count
    view:UpdateGroupHeights()
    form:Update()
    assert(list.hidden and equal.hidden and profit.hidden and cost.hidden)
end
copper.itemCount, form.itemInfo.count = 2, 2
prices[copper.itemLink] = nil
ns.RefreshSelling()
assert(list.hidden and equal.hidden and not profit.hidden)
prices[copper.itemLink] = 2000
ns.batches[2847] = nil
ns.RefreshSelling()
assert(list.hidden and equal.hidden and profit.hidden)
ns.SaveRecord(2847, 100000)
prices[copper.itemLink] = 110000
form.Price:input("GoldBox", 100000)
ns.RefreshSelling()
assert(greenUp())
checkSaleRows(title, 100000, -5000)
assert(profit.color[1] == 1 and form.Price:GetAmount() == 100000)
ns.SaveRecord(2847, 95000)
prices[copper.itemLink] = 100000
ns.RefreshSelling()
checkSaleRows(title, 95000, 0)
assert(list.hidden and not equal.hidden and equal.text == "=")
assert(equal.color[1] == equal.color[2] and equal.color[2] == equal.color[3])
first:SetItemInfo(sword)
assert(list.hidden and equal.hidden)
view:UpdateGroupHeights()
assert(greenUp())
assert(#first.textures == 1 and #first.labels == 1)
local currency = C_CurrencyInfo
C_CurrencyInfo = nil
form.Price:input("CopperBox", 100001)
assert(profit.text == "0%, " .. ns.WithUnit("<fallback:0>") .. " " .. ns.InlineMarker("="))
ns.SaveRecord(2847, 10000000)
form:Update()
assert(cost.text == ns.WithUnit("<fallback:10000000>"))
C_CurrencyInfo = currency
ns.SaveRecord(2847, 95000)
ns.batches[118] = nil
ns.RefreshSelling()
assert(second.labels[1].hidden and second.textures[1].hidden)
ns.RefreshSelling({ SaleItemFrame = { Price = {} }, BagListing = { View = { IsVisible = function() return false end } } })

ns.SaveRecord(2841, 248, "auction", 1800000000)
form.itemInfo = { itemID = 2841, itemLink = "item:2841", count = 95 }
form:UpdateSalesPrice(314, 10)
checkSaleRows(title, 248, 50, 1, "auction")
ns.SaveRecord(2841, 248, "craft", 1800000000)
ns.RefreshSelling()
assert(costLabel.text == ns.Text.sourceCraft)
title.Text:SetText(string.rep("W", 110))
form.Quantity:input(95)
checkSaleRows(title, 248, 4778, 95)
assert(title.Text.width and title.Text.width > 0, "Long item names must not overlap the estimates")
checkColumns()
title.Text:SetText("Bronze Bar")
form.Quantity:input(14)
assert(title.Text.width == 0 and title.Text.wrapped, "Restore Auctionator's natural name width")
checkSaleRows(title, 248, 704, 14)
form.Quantity:SetNumber(28)
checkSaleRows(title, 248, 1408, 28)
form.Price:input("CopperBox", 262)
checkSaleRows(title, 248, 25, 28)
form.Price:input("CopperBox", 261)
checkSaleRows(title, 248, -2, 28)
assert(form.Price:GetAmount() == 261 and form.BidPrice:GetAmount() == 10)
assert(form.Quantity:GetNumber() == 28)
form.Quantity:input(0)
checkSaleRows(title, 248)
form.Quantity:input(14)
form.Price:input("CopperBox", 0)
checkSaleRows(title, 248)
form:UpdateSalesPrice(314)
checkSaleRows(title, 248, 704, 14)
form:UnlockItem()
checkSaleRows(title)
form.itemInfo = sword
form:UpdateSalesPrice(1000000)
assert(cost.text == ns.WithUnit("<1000000>") and not profit.hidden)
ns.batches[sword.itemID] = nil
ns.RefreshSelling()
checkSaleRows(title)

ns.SaveRecord(sword.itemID, 1000000)
title.Text:SetText(string.rep("W", 110))
ns.RefreshSelling()
assert(not profit.hidden and greenUp())
assert(title.Text.width > 0)
checkColumns()
ns.CloseSelling()
checkSaleRows(title)
assert(title.Text.width == 0 and title.Text.wrapped)
assert(list.hidden and equal.hidden)
