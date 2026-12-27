local _, ns = ...
local anchors = {}

local function showSale(form)
    local item = ns.Readable(form:IsVisible()) and ns.Readable(form:GetItem())
    local id = item and item:IsValid() and ns.ItemID(C_Item.GetItemID(item))
    if not id then
        ns.ShowSale(anchors[form], nil)
        return
    end
    -- GetTotalPrice can fall back to the bid when the buyout is empty.
    ns.ShowSale(anchors[form], id, form.PriceInput:GetAmount(), form:GetQuantity())
end

local function watchSale(form)
    if not form or not form.GetItem or not form.GetQuantity or not form.UpdateTotalPrice
        or not form.PriceInput or not form.PriceInput.GetAmount then return end
    if not anchors[form] then
        if InCombatLockdown and InCombatLockdown() then return end
        local anchor = CreateFrame("Frame", nil, form)
        anchor:SetSize(320, 32)
        -- The space below Post shrinks when both quantity and bid are shown.
        anchor:SetPoint("TOPLEFT", form, "TOPLEFT", 246, 39)
        anchors[form] = anchor
        form:HookScript("OnShow", showSale)
        form:HookScript("OnHide", showSale)
        -- Commodities apply the stack count after the initial post state update.
        hooksecurefunc(form, "UpdateTotalPrice", showSale)
    end
    showSale(form)
end

function ns.RefreshBlizzard(form)
    if form then return showSale(form) end
    local frame = AuctionHouseFrame
    if not frame then return end
    watchSale(frame.ItemSellFrame)
    watchSale(frame.CommoditiesSellFrame)
end

ns.BlizzardAdapter = {
    isAvailable = function() return AuctionHouseFrame ~= nil end,
    refresh = ns.RefreshBlizzard,
    close = function()
        for _, anchor in pairs(anchors) do ns.ShowSale(anchor, nil) end
    end,
}
