local addonName, ns = ...
local view, form, titleArea, database, watching
local marked = setmetatable({}, { __mode = "k" })

local function hook(owner, method, fn)
    if owner and type(owner[method]) == "function" then
        hooksecurefunc(owner, method, fn)
    end
end

local function product(info, count)
    if not info or not ns.ItemID(count) then return end
    local itemID = ns.ItemID(info.itemID)
    if ns.MatchingLink(itemID, info.itemLink) then return itemID end
end

local function showPrice()
    if not form or not form:IsVisible() then return end
    local info = form.itemInfo
    local id = info and product(info, info.count)
    ns.ShowSale(titleArea, id, form.Price:GetAmount(), form.Quantity:GetNumber(), true)
end

local function attachForm(frame)
    if not frame or form == frame then return end
    local price, title, quantity = frame.Price, frame.TitleArea, frame.Quantity
    if not (price and price.GetAmount and price.MoneyInput and title and title.CreateFontString
        and quantity and quantity.GetNumber and quantity.InputBox) then return end
    form, titleArea = frame, title
    quantity.InputBox:HookScript("OnTextChanged", showPrice)
    hook(quantity, "SetNumber", showPrice)
    for _, name in ipairs({ "GoldBox", "SilverBox", "CopperBox" }) do
        local box = price.MoneyInput[name]
        if box and box.HookScript then box:HookScript("OnTextChanged", showPrice) end
    end
    hook(form, "UpdateSalesPrice", showPrice)
    hook(form, "Update", showPrice)
    hook(form, "UnlockItem", showPrice)
end

local function mark(target, state)
    marked[target] = state and true or nil
    ns.ShowMarker(target, state)
end

local function showList()
    if not view or not view:IsVisible() then return end
    for _, group in ipairs(view.groups or {}) do
        for _, button in ipairs(group.buttons or {}) do
            local info = button.itemInfo
            local state
            if info and info.auctionable and ns.ItemID(info.itemCount) and info.itemLink then
                state = ns.GetQuote(info.itemID, info.itemLink)
            end
            mark(button, state)
        end
    end
end

function ns.CloseSelling()
    ns.ShowSale(titleArea, nil)
    for target in pairs(marked) do
        ns.ShowMarker(target, nil)
        marked[target] = nil
    end
end

local function priceChanged()
    if view and view:IsVisible() then
        ns.ScheduleRefresh()
    end
end

function ns.RefreshSelling(tab)
    tab = tab or AuctionatorSellingFrame
    local listing = tab and tab.BagListing
    if listing and Auctionator.Database and database ~= Auctionator.Database then
        database = Auctionator.Database
        hook(database, "SetPrice", priceChanged)
    end
    if not tab then return end
    if listing and listing.View and listing.View ~= view then
        view = listing.View
        hook(view, "UpdateGroupHeights", showList)
    end
    attachForm(tab.SaleItemFrame)
    showList()
    showPrice()
end

function ns.WatchSelling()
    if watching then return end
    watching = true
    local register = Auctionator.API.v1.RegisterForDBUpdate
    if register then register(addonName, ns.ScheduleRefresh) end
    if Auctionator.Constants and Auctionator.Constants.IsForever then
        -- Auctionator builds its localized gear suffix index when this sample loads.
        if Item and Item.CreateFromItemID then
            Item:CreateFromItemID(10259):ContinueOnItemLoad(ns.ScheduleRefresh)
        end
    end
    hook(AuctionatorSellingTabMixin, "OnLoad", ns.RefreshSelling)
    ns.RefreshSelling()
end
