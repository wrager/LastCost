local addonName, ns = ...
local loadLocale = compileAddon(localeSource, "@Core/Locale.lua")
local translations = {}
local required = {
    "sourceCraft", "sourceVendor", "sourceAuction", "age", "unit", "profit",
    "pricePriority", "pricePriorityHint", "statusInactive",
}
local sources = {
    craft = { "sourceCraft", "LastCost: Crafted", "Crafted" },
    vendor = { "sourceVendor", "LastCost: Vendor", "Vendor" },
    auction = { "sourceAuction", "LastCost: Auction", "Auction" },
}
local now, currentMonth = 1800000000, 12
function time() return now end
function date(format, timestamp)
    assert(format == "*t" and type(timestamp) == "number")
    return { month = currentMonth, day = 20, hour = 8, min = 5 }
end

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
    local batch = ns.WithUnit("+704", 14)
    assert(batch == "+704 (x14)", code .. ": " .. batch)
    local unit = ns.WithUnit("248")
    assert(ns.WithUnit("248", 1) == unit and unit:match("^248.+"), code)
    if english then assert(unit == "248 each", code) end
    local chinese = code == "zhCN" or code == "zhTW"
    if code == "koKR" or chinese then
        assert(unit:match("^248/%S"), code .. ": " .. unit)
    end
    local separator = chinese and string.char(239, 188, 154) or code == "frFR" and " :" or ":"
    local prefix = "LastCost" .. separator .. (chinese and "" or " ")
    local seen, shortSeen = {}, {}
    for source, field in pairs(sources) do
        local label = text[field[1]]
        local short = ns.SaleSourceLabel(source)
        assert(label:find("LastCost" .. separator, 1, true) == 1 and not seen[label], code)
        assert((label == field[2]) == english, code .. "." .. source)
        assert(ns.SourceLabel(source) == label, code)
        assert(type(short) == "string" and short:find("%S") and not short:find("LastCost", 1, true), code)
        assert(not shortSeen[short] and prefix .. short == label, code .. "." .. source)
        if english then assert(short == field[3], code .. "." .. source) end
        seen[label], shortSeen[short] = true, true
    end
    assert(ns.SourceLabel(nil) == text.sourceCraft and ns.SourceLabel("unknown") == text.sourceCraft, code)
    local craftShort = ns.SaleSourceLabel("craft")
    assert(ns.SaleSourceLabel(nil) == craftShort and ns.SaleSourceLabel("unknown") == craftShort, code)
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
    if not text.monthDay then
        assert(#text.months == 12, code)
        for _, month in ipairs(text.months) do assert(month:find("%S"), code) end
    end
    for _, month in ipairs({ 5, 12 }) do
        currentMonth = month
        local day
        if text.monthDay then
            day = string.format(text.monthDay, month, 20)
            assert(day:find(month .. ".*20"), code)
        else
            day = "20" .. (text.daySuffix or " ") .. text.months[month]
        end
        local formatted = ns.CraftDate(now)
        assert(formatted == day .. " 08:05", code)
        if month == 5 and code == "ruRU" then
            assert(formatted == "20 \208\188\208\176\209\143 08:05", code)
        end
    end
    assert(ns.CraftDate(nil) == nil, code)
end
assert(count == 14)

for alias, target in pairs({ unknown = "enUS", enGB = "enUS", ptPT = "ptBR" }) do
    for key, value in pairs(translations[target]) do
        local actual = translations[alias][key]
        if key == "months" then
            assert(table.concat(actual, ",") == table.concat(value, ","), alias)
        else
            assert(actual == value, alias .. "." .. key)
        end
    end
end
