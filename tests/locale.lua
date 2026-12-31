local addonName, ns = ...
local loadLocale = compileAddon(localeSource, "@Core/Locale.lua")
local translations = {}
local required = {
    "sourceCraft", "sourceVendor", "sourceAuction",
    "tooltipCraft", "tooltipVendor", "tooltipAuction", "tooltipProfit",
    "age", "profit", "pricePriority", "pricePriorityHint", "statusInactive",
}
local sources = {
    craft = { "sourceCraft", "LastCost: crafted", "LastCost: hergestellt" },
    vendor = { "sourceVendor", "LastCost: vendor", "LastCost: H\195\164ndler" },
    auction = { "sourceAuction", "LastCost: auction", "LastCost: Auktion" },
}
local tooltipSources = {
    craft = { "tooltipCraft", "Crafted", "Hergestellt", "\208\152\208\183\208\179\208\190\209\130\208\190\208\178\208\187\208\181\208\189\208\190" },
    vendor = { "tooltipVendor", "Vendor", "H\195\164ndler", "\208\162\208\190\209\128\208\179\208\190\208\178\208\181\209\134" },
    auction = { "tooltipAuction", "Auction", "Auktion", "\208\144\209\131\208\186\209\134\208\184\208\190\208\189" },
}
local now = 1800000000
function time() return now end

local count = 0
for code in localeCodes:gmatch("%S+") do
    assert(not translations[code], code)
    count = count + 1
    clientLocale = code
    loadLocale(addonName, ns)
    local text = ns.Text
    local english = code == "enUS" or code == "enGB" or code == "unknown"
    translations[code] = text
    for _, key in ipairs(required) do
        assert(type(text[key]) == "string" and text[key]:find("%S"), code .. "." .. key)
    end
    assert(text.stack == nil and text.bags == nil and ns.CountLabel == nil, code)
    assert(text.tooltipProfit ~= text.profit, code)
    if english then
        assert(text.tooltipProfit == "Estimated profit now", code)
    elseif code == "ruRU" then
        assert(text.tooltipProfit == "\208\159\209\128\208\190\208\179\208\189\208\190\208\183 \208\191\209\128\208\184\208\177\209\139\208\187\208\184 \209\129\208\181\208\185\209\135\208\176\209\129", code)
    end
    local chinese = code == "zhCN" or code == "zhTW"
    local separator = chinese and string.char(239, 188, 154) or code == "frFR" and " :" or ":"
    local prefix = "LastCost" .. separator .. (chinese and "" or " ")
    local seen, seenTooltip = {}, {}
    for source, field in pairs(sources) do
        local label = text[field[1]]
        assert(label:find(prefix, 1, true) == 1 and not seen[label], code .. "." .. source)
        local tail = label:sub(#prefix + 1)
        assert(tail:find("%S"), code .. "." .. source)
        assert((label == field[2]) == english, code .. "." .. source)
        if code == "deDE" then
            assert(label == field[3], code .. "." .. source)
        elseif not chinese and code ~= "koKR" then
            assert(not tail:match("^[A-Z]"), code .. "." .. source .. ": " .. tail)
            if code == "ruRU" then
                assert(not tail:match("^\208[\144-\175]") and not tail:match("^\208\129"), code .. "." .. source)
            end
        end
        assert(ns.SourceLabel(source) == label, code)
        seen[label] = true

        local tipField = tooltipSources[source]
        local tipLabel = text[tipField[1]]
        assert(not seenTooltip[tipLabel] and not tipLabel:find("LastCost", 1, true), code .. ".tooltip." .. source)
        assert((tipLabel == tipField[2]) == english, code .. ".tooltip." .. source)
        if code == "deDE" then
            assert(tipLabel == tipField[3], code .. ".tooltip." .. source)
        elseif code == "ruRU" then
            assert(tipLabel == tipField[4], code .. ".tooltip." .. source)
        elseif not chinese and code ~= "koKR" then
            assert(tipLabel:match("^[A-Z]"), code .. ".tooltip." .. source .. ": " .. tipLabel)
        end
        assert(ns.TooltipSource(source) == tipLabel, code)
        seenTooltip[tipLabel] = true
    end
    assert(ns.SourceLabel(nil) == text.sourceCraft and ns.SourceLabel("unknown") == text.sourceCraft, code)
    assert(ns.TooltipSource(nil) == text.tooltipCraft and ns.TooltipSource("unknown") == text.tooltipCraft, code)
    for _, addon in ipairs({ "Auctionator", "TradeSkillMaster" }) do
        assert(text.statusInactive:find(addon, 1, true), code .. ".statusInactive")
    end
    local comma = code == "ruRU" or code == "deDE" or code == "esES" or code == "frFR"
        or code == "itIT" or code == "ptBR" or code == "ptPT"
    local decimal = comma and "," or "."
    assert(ns.FormatPercent(50, 248) == "+20" .. decimal .. "2%", code)
    assert(ns.FormatPercent(704, 3472) == "+20" .. decimal .. "3%", code)
    assert(ns.FormatPercent(-20, 248) == "-8" .. decimal .. "1%", code)
    assert(ns.FormatPercent(0, 248) == "0%", code)
    assert(ns.FormatPercent(1, 10000) == "+<0" .. decimal .. "1%", code)
    assert(ns.FormatPercent(-1, 10000) == "-<0" .. decimal .. "1%", code)
    assert(text.age:find("%d", 1, true), code)
    for age, days in pairs({ [-1] = 0, [0] = 0, [86399] = 0, [86400] = 1, [172800] = 2 }) do
        assert(ns.AgeBadge(now - age) == "(" .. string.format(text.age, days) .. ")", code)
    end
    if english then assert(ns.AgeBadge(now - 172800) == "(2d)") end
    assert(ns.AgeBadge(nil) == nil, code)
end
assert(count == 14)

for alias, target in pairs({ unknown = "enUS", enGB = "enUS", ptPT = "ptBR" }) do
    for key, value in pairs(translations[target]) do
        assert(translations[alias][key] == value, alias .. "." .. key)
    end
end
