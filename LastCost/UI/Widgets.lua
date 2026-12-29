local _, ns = ...
local displays = {}
-- Auctionator anchors Refresh 110 pixels past TitleArea. Leave 8 pixels before the 32-pixel button.
local titleRight = 110 - 32 - 8
local COUPLED_GAP = 10
local markers = setmetatable({}, { __mode = "k" })

local function money(value)
    return GetMoneyString(value, true)
end

local function makeDisplay(anchor, title)
    local font = title and "GameFontNormalSmall" or "GameFontNormal"
    local function label()
        local text = anchor:CreateFontString(nil, "OVERLAY", font)
        text:SetWordWrap(false)
        return text
    end
    local costLabel, costValue, profitLabel, profitValue = label(), label(), label(), label()
    profitLabel:SetText(ns.Text.profit)
    costValue:SetTextColor(1, 1, 1)
    profitValue:SetTextColor(1, 1, 1)
    if not title then
        costLabel:SetJustifyH("LEFT")
        profitLabel:SetJustifyH("LEFT")
        costLabel:SetPoint("TOPLEFT", anchor, "TOPLEFT", 0, -1)
        profitLabel:SetPoint("TOPLEFT", anchor, "TOPLEFT", 0, -17)
    end
    displays[anchor] = { costLabel, costValue, profitLabel, profitValue }
    return displays[anchor]
end

local function fitName(anchor, display, left)
    local name = anchor.Text
    if not name then return end
    local available = left and math.max(1, anchor:GetWidth() + left - 9)
    if available and name:GetUnboundedStringWidth() > available then
        if display.wrap == nil then display.wrap = name:CanWordWrap() or false end
        name:SetWordWrap(false)
        name:SetWidth(available)
    elseif display.wrap ~= nil then
        name:SetWidth(0)
        name:SetWordWrap(display.wrap)
        display.wrap = nil
    end
end

local function columnWidth(upper, lower, complete)
    return math.ceil(math.max(upper:GetStringWidth(), complete and lower:GetStringWidth() or 0))
end

local function positionColumn(anchor, upper, lower, right, complete)
    upper:ClearAllPoints()
    lower:ClearAllPoints()
    upper:SetPoint("TOPRIGHT", anchor, "TOPRIGHT", right, 5)
    lower:SetPoint("TOPRIGHT", anchor, "TOPRIGHT", right, -9)
    return right - columnWidth(upper, lower, complete) - 8
end

local function coupleColumns(anchor, costLabel, costValue, profitLabel, profitValue, complete)
    local right = columnWidth(costLabel, profitLabel, complete)
        + COUPLED_GAP + columnWidth(costValue, profitValue, complete)
    costValue:ClearAllPoints()
    profitValue:ClearAllPoints()
    costValue:SetPoint("TOPRIGHT", anchor, "TOPLEFT", right, -1)
    profitValue:SetPoint("TOPRIGHT", anchor, "TOPLEFT", right, -17)
end

function ns.ShowSale(anchor, itemID, buyout, quantity, inTitle)
    if not anchor then return end
    local record = itemID and ns.GetRecord(itemID)
    local display = displays[anchor]
    if not record then
        if display then
            for _, label in ipairs(display) do label:Hide() end
            fitName(anchor, display)
        end
        return
    end
    display = display or makeDisplay(anchor, inTitle)

    local costLabel, costValue, profitLabel, profitValue = unpack(display)
    local cost = record.cost
    costLabel:SetText(ns.SourceLabel(record.source))
    costValue:SetText(money(cost))
    costLabel:Show()
    costValue:Show()

    quantity = ns.ItemID(quantity)
    buyout = ns.WholeCopper(buyout)
    local complete = quantity ~= nil and buyout ~= nil
    profitLabel:SetShown(complete)
    profitValue:SetShown(complete)
    if complete then
        local amount, mark = ns.SaleResult(buyout, cost, quantity)
        profitValue:SetText(ns.FormatProfitText(amount, cost * quantity, mark, money))
    end

    if inTitle then
        local right = positionColumn(anchor, costValue, profitValue, titleRight, complete)
        local left = positionColumn(anchor, costLabel, profitLabel, right, complete)
        fitName(anchor, display, left)
    else
        coupleColumns(anchor, costLabel, costValue, profitLabel, profitValue, complete)
    end
end

local function createMarker(button, inRow)
    local arrow = button:CreateTexture(nil, "OVERLAY")
    arrow:SetTexture("Interface\\Buttons\\UI-SortArrow")
    if inRow then
        arrow:SetSize(10, 9)
        arrow:SetPoint("LEFT", button, "LEFT", 0, 0)
    else
        arrow:SetSize(12, 10)
        arrow:SetPoint("TOPRIGHT", button, "TOPRIGHT", -2, -2)
    end
    local equal = button:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    equal:SetPoint("CENTER", arrow, "CENTER")
    equal:SetText("=")
    equal:SetTextColor(ns.MarkColor("="))
    local function hide()
        arrow:Hide()
        equal:Hide()
    end
    if type(button.SetItemInfo) == "function" then hooksecurefunc(button, "SetItemInfo", hide) end
    local marker = { arrow = arrow, equal = equal, hide = hide }
    markers[button] = marker
    return marker
end

function ns.ShowMarker(button, quote, inRow)
    local marker = markers[button]
    if not quote then
        if marker then marker.hide() end
        return
    end
    if not marker then
        if not button.CreateTexture or not button.CreateFontString then return end
        marker = createMarker(button, inRow)
    end
    if quote.mark == "=" then
        marker.arrow:Hide()
        marker.equal:Show()
    else
        local up = quote.mark == "+"
        marker.equal:Hide()
        marker.arrow:SetTexCoord(0, 0.5625, up and 1 or 0, up and 0 or 1)
        marker.arrow:SetVertexColor(ns.MarkColor(quote.mark))
        marker.arrow:Show()
    end
end
