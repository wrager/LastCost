local addonName, ns = ...
local loadLocale = compileAddon(localeSource, "@Core/Locale.lua")
local translations = {}
local required = {
    "sourceCraft", "sourceVendor", "sourceAuction", "age", "stack", "bags", "profit",
    "pricePriority", "pricePriorityHint", "statusInactive",
}
local sources = {
    craft = { "sourceCraft", "LastCost: crafted", "LastCost: Herstellung" },
    vendor = { "sourceVendor", "LastCost: vendor", "LastCost: H\195\164ndler" },
    auction = { "sourceAuction", "LastCost: auction", "LastCost: Auktion" },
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
    assert(text.stack ~= text.bags, code)
    assert(ns.CountLabel(text.stack, 20) == "  " .. text.stack .. " |cff7fbfffx20|r", code)
    assert(ns.CountLabel(text.bags, 42) == "  " .. text.bags .. " |cff7fbfffx42|r", code)
    if english then
        assert(text.stack == "Stack" and text.bags == "In bags", code)
    end
    local chinese = code == "zhCN" or code == "zhTW"
    local separator = chinese and string.char(239, 188, 154) or code == "frFR" and " :" or ":"
    local prefix = "LastCost" .. separator .. (chinese and "" or " ")
    local seen = {}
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
    end
    assert(ns.SourceLabel(nil) == text.sourceCraft and ns.SourceLabel("unknown") == text.sourceCraft, code)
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
