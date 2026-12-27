local _, ns = ...
local SCHEMA_VERSION = 1
local VALID_SOURCES = { craft = true, vendor = true, auction = true }

function ns.InitStore()
    if type(LastCostDB) ~= "table" then
        LastCostDB = { version = SCHEMA_VERSION }
    elseif not ns.ItemID(LastCostDB.version) then
        LastCostDB.version = SCHEMA_VERSION
    end
end

local function name(value)
    if type(value) == "string" and value ~= "" then return value end
end

local function recordDate(value)
    if type(value) == "number" and value > 0 and value < 4e9 then return value end
end

function ns.OpenMarket(market)
    ns.InitStore()
    if type(market) ~= "string" or market == "" or market == "version" then
        ns.batches = nil
        return
    end
    if type(LastCostDB[market]) ~= "table" then LastCostDB[market] = {} end
    local batches = LastCostDB[market]
    if batches == ns.batches then return end
    for key, batch in pairs(batches) do
        if ns.ItemID(key) and type(batch) == "table" and batch.complete ~= false and ns.WholeCopper(batch.cost) then
            if not VALID_SOURCES[batch.source] then batch.source = "craft" end
            batch.date = recordDate(batch.date)
            batch.player = name(batch.player) or name(batch.crafter)
            batch.class = name(batch.class) or name(batch.crafterClass)
            batch.complete = nil
            batch.crafter = nil
            batch.crafterClass = nil
        else
            batches[key] = nil
        end
    end
    ns.batches = batches
end

function ns.GetRecord(itemID)
    return ns.batches and ns.batches[itemID]
end

function ns.SaveRecord(itemID, cost, source, timestamp, player, class)
    if not ns.batches or not ns.ItemID(itemID) or not ns.WholeCopper(cost) then return end
    ns.batches[itemID] = {
        cost = cost,
        source = VALID_SOURCES[source] and source or "craft",
        date = recordDate(timestamp),
        player = name(player),
        class = name(class),
    }
end
