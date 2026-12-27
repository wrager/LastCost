local _, ns = ...
function time() return 1800000000 end

local secretName = "Hidden Smith"
function issecretvalue(value) return value == secretName end
local fullName, fallbackName, classToken = "Test Smith-Alpha", "Test", "MAGE"
function GetUnitName(unit, full) assert(unit == "player" and full == true) return fullName end
function UnitName(unit) assert(unit == "player") return fallbackName, "Alpha" end
function UnitClass(unit) assert(unit == "player") return "Mage", classToken, 8 end
local function checkPlayer(expectedName, expectedClass)
    local player, class = ns.CurrentPlayer()
    assert(player == expectedName and class == expectedClass)
end
checkPlayer("Test Smith-Alpha", "MAGE")
for _, invalid in ipairs({ "", true, secretName }) do
    fullName = invalid
    checkPlayer("Test", "MAGE")
end
fullName, classToken = nil, ""
checkPlayer("Test", nil)
GetUnitName, classToken = nil, secretName
checkPlayer("Test", nil)
fallbackName = secretName
checkPlayer(nil, nil)
UnitName, UnitClass = nil, nil
checkPlayer(nil, nil)
assert(ns.ShortName("Test Smith-Alpha") == "Test" and ns.ShortName("Test-Alpha") == "Test")
assert(ns.ShortName("Test") == "Test" and ns.ShortName("Test\tSmith") == "Test")
assert(not ns.ShortName(nil))

LastCostDB = "corrupt"
ns.InitStore()
assert(LastCostDB.version == 1)
local key, item = "3:Alpha Alliance", 2841
local valid = { complete = true, cost = 248, date = time() * 1000, extra = "kept", crafter = "Old Smith", crafterClass = "WARRIOR" }
local market = {
    [item] = valid,
    [1] = { complete = false, cost = 80 },
    [2] = { cost = -10 },
    [3] = { cost = 0 / 0 },
    [4] = { cost = math.huge },
    [5] = "bad",
    [6] = {},
}
local other = { [item] = { complete = true, cost = 10 } }
market["2841"] = { cost = 100 }
market[7] = { cost = 11.5 }
market[8] = { cost = 20, source = "unknown", crafter = {}, crafterClass = true }
market[9] = { cost = 50, source = "vendor", player = "New Smith", crafter = "Old Smith", class = "MAGE", crafterClass = "PRIEST" }
market[10] = {
    cost = 60, source = "auction", date = time(), player = "", crafter = "Other Smith", class = {}, crafterClass = "MAGE",
}
LastCostDB = { version = 0 / 0, [key] = market, other = other, metadata = "kept" }
ns.OpenMarket(key)
assert(LastCostDB.version == 1 and LastCostDB.metadata == "kept")
assert(ns.batches == market and other[item].complete)
for i = 1, 7 do assert(market[i] == nil) end
assert(not market["2841"] and market[8].cost == 20 and market[8].source == "craft")
assert(not market[8].player and not market[8].class and not market[8].crafter and not market[8].crafterClass)
assert(market[9].source == "vendor" and market[9].player == "New Smith" and market[9].class == "MAGE")
assert(market[10].source == "auction" and market[10].player == "Other Smith" and market[10].class == "MAGE")
assert(market[10].date == time(), "Opening a market must preserve a valid purchase date")
local vendor = market[9]
ns.SaveRecord(9, 1.5)
assert(ns.GetRecord(9) == vendor, "An invalid price must preserve the vendor record")
local batch = ns.GetRecord(item)
assert(batch == valid and batch.cost == 248 and batch.source == "craft" and batch.extra == "kept")
assert(batch.date == nil, "Opening a market must discard an invalid date without losing the cost")
assert(batch.player == "Old Smith" and batch.class == "WARRIOR")
assert(not batch.complete and not batch.crafter and not batch.crafterClass)
assert(not ns.AgeBadge(batch.date) and not ns.CraftDate(batch.date))
ns.OpenMarket(key)
assert(ns.batches == market and ns.GetRecord(item) == batch)
ns.SaveRecord(item, nil)
assert(market[item] == valid, "A missing price must preserve the migrated record")
ns.SaveRecord(item, 125, "vendor", time(), "Test Smith", "MAGE")
batch = ns.GetRecord(item)
assert(batch.cost == 125 and batch.source == "vendor" and batch.date == time() and batch.complete == nil)
assert(batch.player == "Test Smith" and batch.class == "MAGE")
ns.SaveRecord(item, 130, "bad source", "bad timestamp", "", false)
batch = ns.GetRecord(item)
assert(batch.cost == 130 and batch.source == "craft" and not batch.date and not batch.player and not batch.class)
ns.OpenMarket("")
ns.SaveRecord(item, 24)
assert(not ns.GetRecord(item) and ns.batches == nil and market[item] == batch)
LastCostDB.version = 2
ns.OpenMarket("other")
assert(LastCostDB.version == 2 and LastCostDB.metadata == "kept")
assert(ns.GetRecord(item).cost == 10 and market[item] == batch)
ns.SaveRecord(item, 100, "auction", time() * 1000)
assert(ns.GetRecord(item).cost == 100 and ns.GetRecord(item).date == nil, "Purchase dates must be in seconds")
ns.OpenMarket("version")
assert(LastCostDB.version == 2 and ns.batches == nil, "A market must not replace the schema version")
