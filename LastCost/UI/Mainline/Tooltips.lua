local _, ns = ...

local SPACER_HEIGHT = 6
local MIN_NAME_CHARS = 3
local KEEP_NAME_CHARS = 4
local GRAY_HEX = "9e9e9e"
local GRAY_CHANNEL = 0x9e / 255
local attached = false
local windows = setmetatable({}, { __mode = "k" })

local function displayedItem(tip, data)
    local id
    data = ns.ReadableTable(data)
    if data then
        local kind = ns.Readable(data.type)
        if kind and kind ~= Enum.TooltipDataType.Item then return end
        local hyperlink = ns.Readable(data.hyperlink)
        local linked = ns.LinkItemID(hyperlink)
        id = ns.ItemID(ns.Readable(data.id)) or linked
        if linked and linked == id then return id, hyperlink end
    end
    if tip.GetItem then
        local _, link, tipID = tip:GetItem()
        link = ns.Readable(link)
        local linked = ns.LinkItemID(link)
        id = id or ns.ItemID(ns.Readable(tipID)) or linked
        if linked and linked == id then return id, link end
    end
    return id
end

local function bagStack(bag, slot, itemID)
    local info = ns.ReadableTable(C_Container.GetContainerItemInfo(bag, slot))
    if info and ns.ItemID(ns.Readable(info.itemID)) == itemID then
        return ns.MatchingLink(itemID, ns.Readable(info.hyperlink)), ns.ItemID(ns.Readable(info.stackCount))
    end
end

local function mailStack(link, getSlot, itemID, ...)
    if not getSlot then return link end
    local _, slotItemID, _, count = getSlot(...)
    if link or ns.ItemID(ns.Readable(slotItemID)) == itemID then return link, ns.ItemID(ns.Readable(count)) end
end

local function slotStack(getLink, getInfo, countIndex, itemID, ...)
    if not getLink then return end
    local link = ns.MatchingLink(itemID, ns.Readable(getLink(...)))
    if not link then return end
    local count = getInfo and ns.ItemID(ns.Readable((select(countIndex, getInfo(...)))))
    return link, count
end

local function recipeStack(getter, args, recipeID, slotID, itemID)
    local ok, plan = pcall(C_TradeSkillUI.GetRecipeSchematic, recipeID, false,
        ns.ItemID(ns.Readable(args[getter == "GetRecipeReagentItem" and 3 or 4])))
    plan = ok and ns.ReadableTable(plan)
    if not plan then return end
    if getter == "GetRecipeResultItem" then
        if ns.ItemID(ns.Readable(plan.outputItemID)) == itemID then
            return nil, ns.ItemID(ns.Readable(plan.quantityMin))
        end
        return
    end
    if type(slotID) ~= "number" then return end
    for _, slot in ipairs(ns.ReadableTable(plan.reagentSlotSchematics) or {}) do
        slot = ns.ReadableTable(slot)
        if slot and ns.Readable(slot.dataSlotIndex) == slotID then
            for _, reagent in ipairs(ns.ReadableTable(slot.reagents) or {}) do
                reagent = ns.ReadableTable(reagent)
                if reagent and ns.ItemID(ns.Readable(reagent.itemID)) == itemID then
                    return nil, ns.ItemID(ns.Readable(slot.quantityRequired))
                end
            end
            return
        end
    end
end

local function hoveredTarget(tip, itemID)
    local info = ns.ReadableTable(tip:GetProcessingTooltipInfo())
    if not info then info = ns.ReadableTable(tip:GetPrimaryTooltipInfo()) end
    local args = info and ns.ReadableTable(info.getterArgs)
    if not args then return end
    local getter = ns.Readable(info.getterName)
    local first, second = ns.Readable(args[1]), ns.Readable(args[2])
    if getter == "GetBagItem" and type(first) == "number" and ns.ItemID(second) then
        return bagStack(first, second, itemID)
    elseif getter == "GetHyperlink" then
        return ns.MatchingLink(itemID, first)
    elseif getter == "GetInboxItem" and ns.ItemID(first) then
        if not ns.IsReadable(args[2]) then return end
        local index = second == nil and 1 or ns.ItemID(second)
        if index then
            return mailStack(ns.MatchingLink(itemID, ns.Readable(GetInboxItemLink(first, index))),
                GetInboxItem, itemID, first, index)
        end
    elseif getter == "GetSendMailItem" and ns.ItemID(first) then
        return mailStack(ns.MatchingLink(itemID, ns.Readable(GetSendMailItemLink(first))),
            GetSendMailItem, itemID, first)
    elseif getter == "GetInventoryItem" and type(first) == "string" and ns.ItemID(second) then
        if first == "player" and BankButtonIDToInvSlotID then
            local bankFirst = BankButtonIDToInvSlotID(1)
            if type(bankFirst) == "number" and second >= bankFirst
                and second < bankFirst + (NUM_BANKGENERIC_SLOTS or 28) then
                local bankBag = Enum.BagIndex and Enum.BagIndex.Bank or -1
                return bagStack(bankBag, second - bankFirst + 1, itemID)
            end
        end
        return slotStack(GetInventoryItemLink, GetInventoryItemCount, 1, itemID, first, second)
    elseif getter == "GetMerchantItem" and ns.ItemID(first) then
        local link = ns.MatchingLink(itemID, ns.Readable(GetMerchantItemLink(first)))
        if not link then return end
        local merchant = ns.ReadableTable(C_MerchantFrame.GetItemInfo(first))
        return link, merchant and ns.ItemID(ns.Readable(merchant.stackCount))
    elseif getter == "GetBuybackItem" and ns.ItemID(first) then
        return slotStack(GetBuybackItemLink, GetBuybackItemInfo, 4, itemID, first)
    elseif (getter == "GetRecipeReagentItem" or getter == "GetRecipeResultItem") and ns.ItemID(first) then
        return recipeStack(getter, args, first, second, itemID)
    elseif getter == "GetGuildBankItem" and ns.ItemID(first) and ns.ItemID(second) then
        return slotStack(GetGuildBankItemLink, GetGuildBankItemInfo, 2, itemID, first, second)
    elseif getter == "GetLootItem" and ns.ItemID(first) then
        return slotStack(GetLootSlotLink, GetLootSlotInfo, 3, itemID, first)
    elseif getter == "GetLootRollItem" and ns.ItemID(first) then
        return slotStack(GetLootRollItemLink, GetLootRollItemInfo, 3, itemID, first)
    elseif getter == "GetQuestItem" and type(first) == "string" and ns.ItemID(second) then
        return slotStack(GetQuestItemLink, GetQuestItemInfo, 3, itemID, first, second)
    elseif getter == "GetQuestLogItem" and type(first) == "string" and ns.ItemID(second) then
        local link = GetQuestLogItemLink and ns.MatchingLink(itemID, ns.Readable(GetQuestLogItemLink(first, second)))
        if not link then return end
        local getQuestInfo = first == "choice" and GetQuestLogChoiceInfo or GetQuestLogRewardInfo
        return link, getQuestInfo and ns.ItemID(ns.Readable((select(3, getQuestInfo(second)))))
    elseif getter == "GetTradePlayerItem" and ns.ItemID(first) then
        return slotStack(GetTradePlayerItemLink, GetTradePlayerItemInfo, 3, itemID, first)
    elseif getter == "GetTradeTargetItem" and ns.ItemID(first) then
        return slotStack(GetTradeTargetItemLink, GetTradeTargetItemInfo, 3, itemID, first)
    end
end

local function shrinkSpacer(block)
    local line = block.spacer
    if not line or block.spacerShrunk then return end
    local path, size, flags = line:GetFont()
    if not path or not size then return end
    block.spacerFont = line:GetFontObject()
    block.spacerPath, block.spacerSize, block.spacerFlags = path, size, flags or ""
    line:SetFont(path, SPACER_HEIGHT, block.spacerFlags)
    block.spacerShrunk = true
end

local function restoreSpacer(block)
    if not block.spacerShrunk then return end
    local line = block.spacer
    if line then
        line:SetFont(block.spacerPath, block.spacerSize, block.spacerFlags)
        if block.spacerFont then
            line:SetFontObject(nil)
            line:SetFontObject(block.spacerFont)
        end
    end
    block.spacerShrunk, block.spacerFont = nil, nil
    block.spacerPath, block.spacerSize, block.spacerFlags = nil, nil, nil
end

local function writeRow(tip, rows, index, label, value, lr, lg, lb)
    local row = rows[index]
    if not row then
        tip:AddDoubleLine(label, value, lr, lg, lb, 1, 1, 1)
        local line = tip:NumLines()
        row = { left = tip:GetLeftLine(line), right = tip:GetRightLine(line) }
        rows[index] = row
    else
        row.left:SetText(label)
        row.left:SetTextColor(lr, lg, lb)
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

local function utf8Chars(text)
    local chars = {}
    for char in text:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
        chars[#chars + 1] = char
    end
    return chars
end

local function formatCostValue(source, player, color, amountText)
    if player then
        return string.format("|cff%s%s |r|cff%s%s|r %s", GRAY_HEX, source, color, player, amountText)
    end
    return string.format("|cff%s%s |r%s", GRAY_HEX, source, amountText)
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

local function prepareBlock(tip, block, allowExpand)
    block.fit = nil
    local record = ns.GetRecord(block.itemID)
    local rows = block.rows
    -- AddDoubleLine only appends at the bottom, so earlier blocks can only reuse existing rows.
    if not record or (not allowExpand and #rows == 0) then
        if block.spacer then
            restoreSpacer(block)
            block.spacer:SetText("")
            block.spacer:Hide()
        end
        hideRows(block, 1)
        return #rows > 0
    end
    if #rows == 0 and tip:NumLines() > 0 then
        tip:AddLine(" ")
        block.spacer = tip:GetLeftLine(tip:NumLines())
    end
    if block.spacer then
        shrinkSpacer(block)
        block.spacer:SetText(" ")
        block.spacer:Show()
    end

    local shifted = IsShiftKeyDown()
    local targetLink, stackCount
    if shifted or not block.itemLink then
        targetLink, stackCount = hoveredTarget(tip, block.itemID)
    end
    local link = block.itemLink or targetLink
    if stackCount and block.itemLink and targetLink
        and ns.VariantKey(block.itemID, block.itemLink) ~= ns.VariantKey(block.itemID, targetLink) then
        stackCount = nil
    end
    local quantity = shifted and (stackCount or 1) or 1
    local suffix = shifted and LIGHTBLUE_FONT_COLOR:WrapTextInColorCode(" x" .. quantity) or ""
    local cost = record.cost
    local source = ns.TooltipSource(record.source)
    local age = ns.AgeBadge(record.date)
    if age then source = source .. " " .. age end
    local short = ns.ShortName(record.player)
    local color = short and (classHex(record.class) or "ffffff")
    local amountText = money(cost * quantity)
    local costHeader = "LastCost" .. suffix
    local fullRight = formatCostValue(source, short, color, amountText)

    local row1 = writeRow(tip, rows, 1, costHeader, fullRight, 1, 0.82, 0)
    local atBottom = tip:GetLeftLine(tip:NumLines()) == row1.left
    local count = 1
    local buyout = ns.AuctionPrice(block.itemID, link)
    if buyout and (rows[2] or atBottom) then
        local profit, mark = ns.SaleResult(buyout, cost, quantity)
        writeRow(tip, rows, 2, ns.Text.tooltipProfit .. suffix,
            ns.FormatProfitAmount(profit, mark, money), GRAY_CHANNEL, GRAY_CHANNEL, GRAY_CHANNEL)
        count = 2
    elseif not rows[2] and atBottom and ns.HasPrices() then
        writeRow(tip, rows, 2, " ", " ", GRAY_CHANNEL, GRAY_CHANNEL, GRAY_CHANNEL)
    end
    -- Hide unused rows in place because rebuilding the tooltip drops lines added by mail or other addons.
    hideRows(block, count + 1)

    local chars = short and utf8Chars(short)
    if chars and #chars > KEEP_NAME_CHARS then
        block.fit = {
            row = row1, label = costHeader, full = fullRight,
            source = source, chars = chars, color = color, amount = amountText,
        }
    end
    return true
end

local function fitName(tip, fit, baseWidth)
    local row = fit.row
    row.left:SetText(fit.label)
    row.right:SetText(fit.full)
    row.left:Show()
    row.right:Show()
    tip:Show()
    local fullWidth = ns.Readable(tip:GetWidth())
    if not baseWidth or baseWidth <= 0 or not fullWidth or fullWidth <= baseWidth + 0.5 then
        return fullWidth
    end
    local minRight = formatCostValue(fit.source,
        table.concat(fit.chars, "", 1, MIN_NAME_CHARS) .. "...", fit.color, fit.amount)
    row.right:SetText(minRight)
    tip:Show()
    local minWidth = ns.Readable(tip:GetWidth())
    if not minWidth or minWidth >= fullWidth - 0.5 then
        row.right:SetText(fit.full)
        tip:Show()
        return fullWidth
    end
    if minWidth <= baseWidth + 0.5 and #fit.chars - 1 > MIN_NAME_CHARS then
        local low, high = MIN_NAME_CHARS, #fit.chars - 1
        while low < high do
            local mid = math.floor((low + high + 1) / 2)
            row.right:SetText(formatCostValue(fit.source,
                table.concat(fit.chars, "", 1, mid) .. "...", fit.color, fit.amount))
            tip:Show()
            local width = ns.Readable(tip:GetWidth())
            if width and width <= baseWidth + 0.5 and width < fullWidth - 0.5 then
                low = mid
            else
                high = mid - 1
            end
        end
        row.right:SetText(formatCostValue(fit.source,
            table.concat(fit.chars, "", 1, low) .. "...", fit.color, fit.amount))
        tip:Show()
    end
    return ns.Readable(tip:GetWidth())
end

local function renderBlocks(tip, blocks)
    local shown, needsFit = false, false
    for index, block in ipairs(blocks) do
        if prepareBlock(tip, block, index == #blocks) then shown = true end
        if block.fit then needsFit = true end
    end
    if not needsFit then
        if shown then tip:Show() end
        return
    end
    for _, block in ipairs(blocks) do
        local fit = block.fit
        if fit then
            fit.row.left:SetText("")
            fit.row.right:SetText("")
            fit.row.left:Hide()
            fit.row.right:Hide()
        end
    end
    tip:Show()
    local baseWidth = ns.Readable(tip:GetWidth())
    for _, block in ipairs(blocks) do
        local fit = block.fit
        if fit then
            local width = fitName(tip, fit, baseWidth)
            if baseWidth and width and width > baseWidth then baseWidth = width end
            block.fit = nil
        end
    end
end

local function hideBlocks(tip, state)
    local shown = false
    for _, block in ipairs(state.blocks) do
        block.fit = nil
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
        id = ns.ItemID(ns.Readable(primary.id)) or ns.LinkItemID(ns.Readable(primary.hyperlink))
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
    local kind, id = primaryIdentity(tip)
    if #state.blocks > 0 and (kind == nil or kind ~= state.primaryType or id ~= state.primaryID) then
        hideBlocks(tip, state)
        state.blocks = {}
    end
    state.primaryType, state.primaryID = kind, id
    local itemID, itemLink = displayedItem(tip, data)
    if not itemID then return end
    local blocks = state.blocks
    for _, block in ipairs(blocks) do
        if block.itemID == itemID then
            block.itemLink = itemLink
            renderBlocks(tip, blocks)
            return
        end
    end
    blocks[#blocks + 1] = { itemID = itemID, itemLink = itemLink, rows = {} }
    renderBlocks(tip, blocks)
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
            if valid then renderBlocks(tip, blocks) end
        end
    end
end
