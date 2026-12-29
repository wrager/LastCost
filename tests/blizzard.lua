local _, ns = ...
local bronze, sword = 2841, 2847
ns.OpenMarket("Test")
ns.SaveRecord(bronze, 248)
ns.SaveRecord(sword, 1450, "vendor")
local inCombat = true
function InCombatLockdown() return inCombat end

local function location(id)
    return { id = id, IsValid = function(self) return self.id ~= nil end }
end
C_Item = { GetItemID = function(item) return assert(item.id) end }
function CreateFrame(kind, name, parent)
    assert(kind == "Frame" and not name and not parent.anchor)
    local anchor = createRegion()
    parent.anchor = anchor
    function anchor:SetSize(width, height) assert(width == 320 and height == 34) end
    function anchor:SetPoint(point, owner, relPoint, x, y)
        assert(point == "TOPLEFT" and owner == parent and relPoint == "TOPLEFT" and x == 200 and y == 38)
    end
    return anchor
end

local function checkCoupled(anchor)
    if #anchor.labels == 0 then return end
    local costLabel, costValue, profitLabel, profitValue = unpack(anchor.labels)
    for _, label in ipairs(anchor.labels) do
        assert(label.font == "GameFontNormal" and label.wrapped == false)
    end
    assert(costLabel.justifyH == "LEFT" and profitLabel.justifyH == "LEFT")
    local top, bottom = costLabel.points[1], profitLabel.points[1]
    assert(top[1] == "TOPLEFT" and top[2] == anchor and top[3] == "TOPLEFT" and top[4] == 0 and top[5] == -1)
    assert(bottom[1] == "TOPLEFT" and bottom[2] == anchor and bottom[3] == "TOPLEFT" and bottom[4] == 0 and bottom[5] == -17)
    if not costLabel.hidden then
        local complete = not profitLabel.hidden
        local labelsWidth = math.ceil(math.max(costLabel:GetStringWidth(), complete and profitLabel:GetStringWidth() or 0))
        local valuesWidth = math.ceil(math.max(costValue:GetStringWidth(), complete and profitValue:GetStringWidth() or 0))
        local right = labelsWidth + 10 + valuesWidth
        local upper, lower = costValue.points[1], profitValue.points[1]
        assert(upper[1] == "TOPRIGHT" and upper[2] == anchor and upper[3] == "TOPLEFT" and upper[4] == right and upper[5] == -1)
        assert(lower[1] == "TOPRIGHT" and lower[2] == anchor and lower[3] == "TOPLEFT" and lower[4] == right and lower[5] == -17)
    end
end

local function checkDisplay(form, ...)
    local anchor = form.anchor
    checkCoupled(anchor)
    checkSaleRows(anchor, ...)
end
function hooksecurefunc(form, method, callback)
    assert(method == "UpdateTotalPrice" and not form.update)
    form.update = callback
end
local function sale(item, price, count)
    local form = { item = item, quantity = count, PriceInput = { value = price }, visible = true }
    function form:IsVisible() return self.visible end
    function form:GetItem() return self.item end
    function form:GetQuantity() return self.quantity end
    function form.PriceInput:GetAmount() return self.value end
    function form:HookScript(key, fn)
        assert(not self[key])
        self[key] = fn
    end
    function form:GetTotalPrice()
        local buyout = self.PriceInput:GetAmount()
        return (buyout > 0 and buyout or self.bid or 0) * self:GetQuantity()
    end
    function form:UpdateTotalPrice()
        self.total = self:GetTotalPrice()
        self:update()
    end
    return form
end

ns.RefreshBlizzard()
ns.CloseBlizzard()
AuctionHouseFrame = { ItemSellFrame = {} }
ns.RefreshBlizzard()
local house = AuctionHouseFrame
local item = sale(location(sword), 1527, 1)
local commodity = sale(location(bronze), 314, 1)
commodity.visible = false
house.ItemSellFrame, house.CommoditiesSellFrame = item, commodity
ns.RefreshBlizzard()
assert(not item.anchor and not commodity.anchor)
inCombat = false
ns.RefreshBlizzard()
ns.RefreshBlizzard()
checkDisplay(item, 1450, 0, 1, "vendor")
ns.SaveRecord(sword, 1450, "auction")
item.PriceInput.value = 1526
item:UpdateTotalPrice()
checkDisplay(item, 1450, -1, 1, "auction")
assert(#commodity.anchor.labels == 0)
checkDisplay(commodity)
item.bid, item.PriceInput.value = 900, 0
item:UpdateTotalPrice()
assert(item.total == 900)
checkDisplay(item, 1450, nil, nil, "auction")
item.PriceInput.value, item.quantity = 1528, 3
item:UpdateTotalPrice()
checkDisplay(item, 1450, 4, 3, "auction")
item.visible = false
item:OnHide()
checkDisplay(item)
commodity.visible, commodity.item = true, location(9999)
commodity:OnShow()
assert(#commodity.anchor.labels == 0)
checkDisplay(commodity)
commodity.item = location(bronze)
commodity:OnShow()
checkDisplay(commodity, 248, 50)
commodity.quantity = 14
commodity:UpdateTotalPrice()
checkDisplay(commodity, 248, 704, 14)
commodity.quantity = 0
commodity:UpdateTotalPrice()
checkDisplay(commodity, 248)
commodity.item = location(nil)
commodity:UpdateTotalPrice()
checkDisplay(commodity)
commodity.item = location(sword)
commodity:UpdateTotalPrice()
checkDisplay(commodity, 1450, nil, nil, "auction")
commodity.item = nil
commodity:UpdateTotalPrice()
checkDisplay(commodity)

item.visible, commodity.item = true, location(bronze)
ns.RefreshBlizzard()
checkDisplay(item, 1450, 4, 3, "auction")
checkDisplay(commodity, 248)
ns.CloseBlizzard()
assert(#item.anchor.labels == 4 and #commodity.anchor.labels == 4)
checkDisplay(item)
checkDisplay(commodity)
