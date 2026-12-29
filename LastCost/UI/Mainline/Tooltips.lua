local _, ns = ...

local SPACER_HEIGHT = 6
local attached = false
local windows = setmetatable({}, { __mode = "k" })

local function displayedItem(tip, data)
    local id
    data = ns.Readable(data)
    if type(data) == "table" then
        if not ns.ReadableTable(data) then return end
        local kind = ns.Readable(data.type)
        if kind and kind ~= Enum.TooltipDataType.Item then return end
        local linked = ns.LinkItemID(data.hyperlink)
        id = ns.ItemID(data.id) or linked
        if linked and linked == id then return id, data.hyperlink end
    end
    if tip.GetItem then
        local _, link, tipID = tip:GetItem()
        local linked = ns.LinkItemID(link)
        id = id or ns.ItemID(tipID) or linked
        if linked and linked == id then return id, link end
    end
    return id
end

local function bagStack(bag, slot, itemID)
    local info = ns.ReadableTable(C_Container.GetContainerItemInfo(bag, slot))
    if info and ns.ItemID(info.itemID) == itemID then
        return ns.ItemID(info.stackCount), ns.Readable(info.hyperlink)
    end
end

local function bagVariant(itemID, link)
    if link then return ns.VariantKey(itemID, link) end
    local equipSlot = ns.Readable(select(4, C_Item.GetItemInfoInstant(itemID)))
    if equipSlot ~= "" then return end
    return tostring(itemID)
end

local function bagTotal(itemID, link)
    local variant = bagVariant(itemID, link)
    if not variant then return end
    local total = 0
    for bag = Enum.BagIndex.Backpack, NUM_TOTAL_EQUIPPED_BAG_SLOTS do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local id = C_Container.GetContainerItemID(bag, slot)
            if not ns.IsReadable(id) then return end
            if id == itemID then
                local count, slotLink = bagStack(bag, slot, itemID)
                local other = bagVariant(itemID, slotLink)
                if not count or not other then return end
                if variant == other then
                    total = total + count
                elseif not link or not slotLink then
                    return
                end
            end
        end
    end
    return total
end

local function mailStack(link, getSlot, itemID, ...)
    if not getSlot then return link end
    local _, slotItemID, _, count = getSlot(...)
    if link or ns.ItemID(slotItemID) == itemID then return link, ns.ItemID(count) end
end

local function hoveredTarget(tip, itemID)
    local info = tip.GetProcessingTooltipInfo and ns.ReadableTable(tip:GetProcessingTooltipInfo())
    if not info and tip.GetPrimaryTooltipInfo then info = ns.ReadableTable(tip:GetPrimaryTooltipInfo()) end
    local args = info and ns.ReadableTable(info.getterArgs)
    if not args then return end
    local getter = ns.Readable(info.getterName)
    local first, second = ns.Readable(args[1]), ns.Readable(args[2])
    if getter == "GetBagItem" and type(first) == "number" and ns.ItemID(second) then
        local count, link = bagStack(first, second, itemID)
        local inBags = first >= Enum.BagIndex.Backpack and first <= NUM_TOTAL_EQUIPPED_BAG_SLOTS
        return ns.MatchingLink(itemID, link), count, inBags
    elseif getter == "GetHyperlink" then
        return ns.MatchingLink(itemID, first)
    elseif getter == "GetInboxItem" and ns.ItemID(first) then
        if not ns.IsReadable(args[2]) then return end
        local index = second == nil and 1 or ns.ItemID(second)
        if index then
            return mailStack(ns.MatchingLink(itemID, GetInboxItemLink(first, index)),
                GetInboxItem, itemID, first, index)
        end
    elseif getter == "GetSendMailItem" and ns.ItemID(first) then
        return mailStack(ns.MatchingLink(itemID, GetSendMailItemLink(first)),
            GetSendMailItem, itemID, first)
    elseif getter == "GetInventoryItem" and first == "player" and ns.ItemID(second) then
        if BankButtonIDToInvSlotID then
            local bankFirst = BankButtonIDToInvSlotID(1)
            if type(bankFirst) == "number" and second >= bankFirst
                and second < bankFirst + (NUM_BANKGENERIC_SLOTS or 28) then
                local bankBag = Enum.BagIndex and Enum.BagIndex.Bank or -1
                local count, link = bagStack(bankBag, second - bankFirst + 1, itemID)
                return ns.MatchingLink(itemID, link), count, false
            end
        end
        if GetInventoryItemLink then
            return ns.MatchingLink(itemID, GetInventoryItemLink("player", second))
        end
    end
end

local function shrinkSpacer(block)
    local line = block.spacer
    if not line or block.spacerShrunk or not line.GetFont or not line.SetFont then return end
    local path, size, flags = line:GetFont()
    if not path or not size then return end
    block.spacerFont = line.GetFontObject and line:GetFontObject() or nil
    block.spacerPath, block.spacerSize, block.spacerFlags = path, size, flags or ""
    line:SetFont(path, SPACER_HEIGHT, block.spacerFlags)
    block.spacerShrunk = true
end

local function restoreSpacer(block)
    if not block.spacerShrunk then return end
    local line = block.spacer
    if line then
        if line.SetFont then
            line:SetFont(block.spacerPath, block.spacerSize, block.spacerFlags)
        end
        if block.spacerFont and line.SetFontObject then
            line:SetFontObject(nil)
            line:SetFontObject(block.spacerFont)
        end
    end
    block.spacerShrunk, block.spacerFont = nil, nil
    block.spacerPath, block.spacerSize, block.spacerFlags = nil, nil, nil
end

local function writeRow(tip, rows, index, label, value)
    local row = rows[index]
    if not row then
        tip:AddDoubleLine(label, value, 1, 0.82, 0, 1, 1, 1)
        local line = tip:NumLines()
        row = { left = tip:GetLeftLine(line), right = tip:GetRightLine(line) }
        rows[index] = row
    else
        row.left:SetText(label)
        row.left:SetTextColor(1, 0.82, 0)
        row.right:SetText(value)
        row.right:SetTextColor(1, 1, 1)
        row.left:Show()
        row.right:Show()
    end
    return row
end

local function money(amount)
    return GetMoneyString(amount, true)
end

local function classHex(class)
    if not class then return end
    local r, g, b = GetClassColor(class)
    if type(r) == "number" and type(g) == "number" and type(b) == "number" then
        return string.format("%02x%02x%02x",
            math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5))
    end
end

local function sourceHeader(record)
    local label = ns.SourceLabel(record.source)
    local parts = {}
    local short = ns.ShortName(record.player)
    if short then
        parts[#parts + 1] = string.format("|cff%s%s|r", classHex(record.class) or "ffffff", short)
    end
    local age = ns.AgeBadge(record.date)
    if age then parts[#parts + 1] = "|cff9e9e9e" .. age .. "|r" end
    if #parts == 0 then return label end
    return label .. " |cff777777\194\183|r " .. table.concat(parts, " ")
end

local function showRecord(tip, block, allowExpand)
    local record = ns.GetRecord(block.itemID)
    if not record then return 0 end
    local rows = block.rows
    local cost = record.cost
    local header = sourceHeader(record)
    -- AddDoubleLine only appends at the bottom, so only the last block can expand.
    if not allowExpand then
        if #rows == 0 then return 0 end
        writeRow(tip, rows, 1, header, money(cost))
        return 1
    end
    if #rows == 0 and tip:NumLines() > 0 then
        tip:AddLine(" ")
        block.spacer = tip:GetLeftLine(tip:NumLines())
    end
    if not IsShiftKeyDown() then
        writeRow(tip, rows, 1, header, money(cost))
        return 1
    end

    local targetLink, stackCount, inPlayerBag = hoveredTarget(tip, block.itemID)
    local link = block.itemLink or targetLink
    if stackCount and block.itemLink and targetLink
        and bagVariant(block.itemID, block.itemLink) ~= bagVariant(block.itemID, targetLink) then
        stackCount, inPlayerBag = nil, false
    end
    local total = bagTotal(block.itemID, link)
    local stack = stackCount and stackCount > 1 and stackCount or nil
    local bags = total and total > 1 and total or nil
    if inPlayerBag and stack and bags and stack == bags then
        stack = nil
    end

    local count = 1
    writeRow(tip, rows, count, header, money(cost))
    if stack then
        count = count + 1
        writeRow(tip, rows, count, ns.CountLabel(ns.Text.stack, stack), money(cost * stack))
    end
    if bags then
        count = count + 1
        writeRow(tip, rows, count, ns.CountLabel(ns.Text.bags, bags), money(cost * bags))
    end

    local buyout = ns.AuctionPrice(block.itemID, link)
    if not buyout then return count end

    local function writeProfit(label, quantity)
        local profit, mark = ns.SaleResult(buyout, cost, quantity)
        count = count + 1
        writeRow(tip, rows, count, label, ns.FormatProfitText(profit, cost * quantity, mark, money))
    end
    writeProfit(ns.Text.profit, 1)
    if stack then writeProfit(ns.CountLabel(ns.Text.stack, stack), stack) end
    if bags then writeProfit(ns.CountLabel(ns.Text.bags, bags), bags) end
    return count
end

local function hideRows(block, from)
    local rows = block.rows
    for index = from, #rows do
        local row = rows[index]
        row.left:SetText("")
        row.right:SetText("")
        row.left:Hide()
        row.right:Hide()
    end
end

local function render(tip, block, allowExpand)
    local count = showRecord(tip, block, allowExpand)
    if block.spacer then
        if count > 0 then
            shrinkSpacer(block)
            block.spacer:SetText(" ")
            block.spacer:Show()
        else
            restoreSpacer(block)
            block.spacer:SetText("")
            block.spacer:Hide()
        end
    end
    -- Rebuilding the tooltip can remove manually added auction or mail details.
    hideRows(block, count + 1)
    if #block.rows > 0 then tip:Show() end
end

local function hideBlocks(tip, state)
    local shown = false
    for _, block in ipairs(state.blocks) do
        if block.spacer then
            restoreSpacer(block)
            block.spacer:SetText("")
            block.spacer:Hide()
        end
        hideRows(block, 1)
        if #block.rows > 0 then shown = true end
    end
    if shown then tip:Show() end
end

local function primaryIdentity(tip)
    local primary = ns.ReadableTable(tip:GetPrimaryTooltipData())
    if not primary or not ns.IsReadable(primary.type) then return end
    local kind = primary.type
    if kind == nil then kind = Enum.TooltipDataType.Item end
    local id
    if kind == Enum.TooltipDataType.Item then
        id = ns.ItemID(primary.id) or ns.LinkItemID(primary.hyperlink)
    else
        id = ns.Readable(primary.id)
    end
    if id then return kind, id, primary end
end

local function clearRows(tip)
    local state = windows[tip]
    if state then
        for _, block in ipairs(state.blocks) do restoreSpacer(block) end
    end
    windows[tip] = { blocks = {} }
end

local function onItem(tip, data)
    if tip:IsForbidden() or not tip.GetLeftLine or not tip.GetRightLine or not tip.AddDoubleLine then
        return
    end
    if not windows[tip] then
        tip:HookScript("OnTooltipCleared", clearRows)
        clearRows(tip)
    end
    local state = windows[tip]
    if tip.GetPrimaryTooltipData then
        local kind, id = primaryIdentity(tip)
        if #state.blocks > 0 and (kind == nil or kind ~= state.primaryType or id ~= state.primaryID) then
            hideBlocks(tip, state)
            state.blocks = {}
        end
        state.primaryType, state.primaryID = kind, id
    end
    local itemID, itemLink = displayedItem(tip, data)
    if not itemID then return end
    local blocks = state.blocks
    for index, block in ipairs(blocks) do
        if block.itemID == itemID then
            block.itemLink = itemLink
            render(tip, block, index == #blocks)
            return
        end
    end
    if #blocks > 0 then
        render(tip, blocks[#blocks], false)
    end
    local block = { itemID = itemID, itemLink = itemLink, rows = {} }
    blocks[#blocks + 1] = block
    render(tip, block, true)
end

function ns.AttachTooltips()
    if attached then return end
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, onItem)
    attached = true
end

function ns.RefreshTooltips()
    for tip, state in pairs(windows) do
        local blocks = state.blocks
        if #blocks > 0 and not tip:IsForbidden() and ns.Readable(tip:IsShown()) then
            local valid = true
            if tip.GetPrimaryTooltipData then
                local kind, id, primary = primaryIdentity(tip)
                if kind == nil or kind ~= state.primaryType or id ~= state.primaryID then
                    hideBlocks(tip, state)
                    valid = false
                elseif kind == Enum.TooltipDataType.Item then
                    for _, block in ipairs(blocks) do
                        if block.itemID == id then
                            block.itemID, block.itemLink = displayedItem(tip, primary)
                        end
                    end
                end
            end
            if valid then
                for index, block in ipairs(blocks) do
                    render(tip, block, index == #blocks)
                end
            end
        end
    end
end
