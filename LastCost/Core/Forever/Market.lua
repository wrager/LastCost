local _, ns = ...

local function marketRealm()
    -- Keep the ruleset names and precedence used by saved Auctionator markets.
    if RegionalUniqueNamesEnabled and RegionalUniqueNamesEnabled() then
        local active, rules = C_GameRules.IsGameRuleActive, Enum.GameRule
        local pvp, rp = active(rules.PvPRuleset), active(rules.RPRuleset)
        if pvp then return rp and "RPPvP" or "PvP" end
        if rp then return "RP" end
        return active(rules.HardcoreRuleset) and "HC" or "PvE"
    end

    local realms = GetAutoCompleteRealms()
    if not realms or #realms == 0 then return GetNormalizedRealmName() end
    local first
    for i = 1, #realms do
        local name = realms[i]
        if type(name) ~= "string" or name == "" then return end
        if not first or name < first then first = name end
    end
    return first
end

function ns.MarketKey()
    local region = GetCurrentRegion()
    local faction = UnitFactionGroup("player")
    local realm = marketRealm()
    if not region or type(faction) ~= "string" or faction == "" or type(realm) ~= "string" or realm == "" then return end
    return region .. ":" .. realm .. " " .. faction
end
