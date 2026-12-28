local _, ns = ...

function GetMoneyString(value, separateThousands)
    assert(separateThousands == true and value >= 0)
    return "<" .. value .. ">"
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
        assert(costLabel.text == ns.SaleSourceLabel(source or "craft"), costLabel.text)
        assert(unit.text == ns.WithUnit(GetMoneyString(cost, true)), unit.text)
        assert(table.concat(unit.color, ",") == "1,1,1")
    end
    if profit then
        quantity = quantity or 1
        local mark = profit > 0 and "+" or profit < 0 and "-" or "="
        local amount = (profit == 0 and "" or mark) .. GetMoneyString(math.abs(profit), true)
        local expected = ns.FormatPercent(profit, cost * quantity) .. ", " .. ns.WithUnit(amount, quantity)
            .. " " .. ns.InlineMarker(mark)
        assert(profitLabel.text == ns.Text.profit and table.concat(result.color, ",") == "1,1,1")
        assert(result.text == expected, "Expected " .. expected .. ", got " .. result.text)
    end
end

function createRegion()
    local frame = { labels = {}, textures = {}, scripts = {}, points = {} }
    function frame:ClearAllPoints()
        self.point = nil
        self.points = {}
    end
    function frame:SetPoint(...)
        local point = { ... }
        self.point = self.point or point
        table.insert(self.points, point)
    end
    function frame:SetJustifyH(value) self.justifyH = value end
    function frame:GetWidth() return self.width or 600 end
    function frame:SetWidth(value) self.width = value end
    function frame:SetWordWrap(value) self.wrapped = value end
    function frame:CanWordWrap() return self.wrapped ~= false end
    function frame:SetText(value) self.text = value end
    function frame:SetTextColor(...) self.color = { ... } end
    function frame:GetStringWidth() return #(self.text or "") * 5 end
    function frame:GetUnboundedStringWidth() return self:GetStringWidth() end
    function frame:SetShown(value) self.hidden = not value end
    function frame:Hide() self.hidden = true end
    function frame:Show() self.hidden = false end
    function frame:CreateFontString(_, layer, font)
        local label = createRegion()
        label.font = font
        table.insert(self.labels, label)
        return label
    end
    function frame:CreateTexture()
        local texture = createRegion()
        function texture:SetTexture(path) self.path = path end
        function texture:SetSize(w, h) self.width, self.height = w, h end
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

function hooksecurefunc(owner, name, fn)
    if type(owner) == "string" then owner, name, fn = _G, owner, name end
    local original = assert(owner[name])
    owner[name] = function(...)
        original(...)
        fn(...)
    end
end
