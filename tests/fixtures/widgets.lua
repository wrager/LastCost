local _, ns = ...

normalFont = { path = "Fonts\\FRIZQT__.TTF", size = 12, flags = "" }
LIGHTBLUE_FONT_COLOR = {
    WrapTextInColorCode = function(_, text) return "|cff88aaff" .. text .. "|r" end,
}
timerQueue = {}
addonEvents = {}
local addonFrame, addonOnEvent

function GetMoneyString(value, separateThousands)
    assert(separateThousands == true and value >= 0)
    return "<" .. value .. ">"
end

C_Timer = {
    After = function(delay, fn)
        assert(delay == 0 and type(fn) == "function")
        timerQueue[#timerQueue + 1] = fn
    end,
}

function tickTimers(required)
    if required then assert(#timerQueue == 1) end
    if #timerQueue == 0 then return false end
    assert(#timerQueue == 1)
    table.remove(timerQueue, 1)()
    assert(#timerQueue == 0)
    return true
end

function checkSaleRows(anchor, cost, profit, quantity, source)
    if not cost and #anchor.labels == 0 then
        assert(not profit)
        return
    end
    assert(#anchor.labels == 4, "Expected a unit cost row and a sale profit row")
    local costLabel, unit, profitLabel, result = unpack(anchor.labels)
    assert(costLabel.hidden == (not cost) and unit.hidden == (not cost))
    assert(profitLabel.hidden == (not profit) and result.hidden == (not profit))
    if cost then
        assert(costLabel.text == ns.SourceLabel(source or "craft"), costLabel.text)
        assert(unit.text == GetMoneyString(cost, true), unit.text)
        assert(table.concat(unit.color, ",") == "1,1,1")
    end
    if profit then
        quantity = quantity or 1
        local mark = profit > 0 and "+" or profit < 0 and "-" or "="
        local expected = ns.FormatProfitText(profit, cost * quantity, mark, function(v)
            return GetMoneyString(v, true)
        end)
        assert(profitLabel.text == ns.Text.profit and table.concat(result.color, ",") == "1,1,1")
        assert(result.text == expected, "Expected " .. expected .. ", got " .. result.text)
    end
end

function createRegion(font, text)
    local frame = {
        labels = {}, textures = {}, scripts = {}, points = {},
        text = text, shown = true, hidden = false, font = font or normalFont,
        path = normalFont.path, size = normalFont.size, flags = normalFont.flags,
    }
    function frame:ClearAllPoints()
        self.point = nil
        self.points = {}
    end
    function frame:SetPoint(...)
        local point = { ... }
        self.point = self.point or point
        table.insert(self.points, point)
    end
    function frame:SetSize(w, h) self.width, self.height = w, h end
    function frame:SetJustifyH(value) self.justifyH = value end
    function frame:GetWidth() return self.width or 600 end
    function frame:SetWidth(value) self.width = value end
    function frame:SetWordWrap(value) self.wrapped = value end
    function frame:CanWordWrap() return self.wrapped ~= false end
    function frame:GetFontObject() return self.font end
    function frame:SetFontObject(value)
        if value == self.font then return end
        self.font = value
        if value then
            self.overridden = false
            self.path, self.size, self.flags = value.path, value.size, value.flags
        end
    end
    function frame:GetFont() return self.path, self.size, self.flags end
    function frame:SetFont(path, size, flags)
        self.overridden = true
        self.path, self.size, self.flags = path, size, flags
    end
    function frame:SetText(value) self.text = value end
    function frame:SetTextColor(...) self.color = { ... } end
    function frame:GetStringWidth() return #(self.text or "") * 5 end
    function frame:GetUnboundedStringWidth() return self:GetStringWidth() end
    function frame:SetShown(value)
        self.shown = not not value
        self.hidden = not value
    end
    function frame:Hide() self:SetShown(false) end
    function frame:Show() self:SetShown(true) end
    function frame:CreateFontString(_, _, template)
        local label = createRegion(template)
        table.insert(self.labels, label)
        return label
    end
    function frame:CreateTexture()
        local texture = createRegion()
        function texture:SetTexture(path) self.path = path end
        function texture:SetTexCoord(...) self.coords = { ... } end
        function texture:SetVertexColor(...) self.color = { ... } end
        table.insert(self.textures, texture)
        return texture
    end
    function frame:HookScript(name, fn)
        assert(not self.scripts[name], name)
        self.scripts[name] = fn
    end
    return frame
end

function CreateFrame(kind, name, parent)
    assert(kind == "Frame" and not name)
    local frame = createRegion()
    if parent then
        assert(not parent.anchor)
        parent.anchor = frame
        return frame
    end
    local events = {}
    addonFrame, addonEvents, addonOnEvent = frame, events, nil
    function frame:SetScript(script, fn)
        assert(script == "OnEvent" and type(fn) == "function" and not addonOnEvent)
        addonOnEvent = fn
    end
    function frame:RegisterEvent(event)
        assert(type(event) == "string" and not events[event], event)
        events[event] = true
    end
    function frame:UnregisterEvent(event)
        assert(type(event) == "string" and events[event], event)
        events[event] = nil
    end
    function frame:RegisterUnitEvent(event, unit)
        assert(unit == "player")
        self:RegisterEvent(event)
        events[event] = unit
    end
    return frame
end

function fireAddonEvent(event, ...)
    if not addonEvents[event] then return false end
    addonOnEvent(addonFrame, event, ...)
    return true
end

local function tooltipTextWidth(value)
    if type(value) ~= "string" then return 0 end
    local plain = value:gsub("|cff%x%x%x%x%x%x", ""):gsub("|r", "")
    local width = 0
    for char in plain:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
        width = width + (char == "." and 3 or char == "!" and 2 or 7)
    end
    return width
end

function createTooltip(data)
    local tip = { lines = {}, hooks = {}, data = data, shown = true, width = 0 }
    local function updateWidth(self)
        local width = 0
        for _, row in ipairs(self.lines) do
            local left, right = row[1], row[2]
            if left.shown then
                local line = tooltipTextWidth(left.text)
                if right and right.shown and type(right.text) == "string" and right.text ~= "" then
                    line = line + 40 + tooltipTextWidth(right.text)
                end
                if line > 0 then width = math.max(width, 20 + line) end
            end
        end
        self.width = width
    end
    function tip:HookScript(event, callback)
        assert(not self.hooks[event])
        self.hooks[event] = callback
    end
    function tip:NumLines() return #self.lines end
    function tip:GetLeftLine(index) return self.lines[index][1] end
    function tip:GetRightLine(index) return self.lines[index][2] end
    function tip:IsForbidden() return self.forbidden end
    function tip:IsShown() return self.shown end
    function tip:GetWidth() return self.width end
    function tip:Show()
        self.shown = true
        updateWidth(self)
    end
    function tip:GetPrimaryTooltipData() return self.data end
    function tip:GetProcessingTooltipInfo() return self.processing end
    function tip:GetPrimaryTooltipInfo() return self.primaryInfo end
    function tip:AddLine(text)
        self.lines[#self.lines + 1] = { createRegion(nil, text) }
        updateWidth(self)
    end
    function tip:AddDoubleLine(label, value, lr, lg, lb, r, g, b)
        local left, right = createRegion(nil, label), createRegion(nil, value)
        left:SetTextColor(lr, lg, lb)
        right:SetTextColor(r, g, b)
        self.lines[#self.lines + 1] = { left, right }
        updateWidth(self)
    end
    return tip
end
