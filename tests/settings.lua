local addonName, ns = ...
local category, controls = {}, {}
local onEvent, options, hint, registrations, pending
local saved = { [2841] = { cost = 248, source = "vendor" } }
LastCostDB = { ["3:Alpha Alliance"] = saved }
LastCostSettings = { priority = "bad" }
ns.InitSettings()
assert(LastCostSettings.priority == "Auctionator")
LastCostSettings.priority = "TradeSkillMaster"

Settings = {}
function Settings.RegisterVerticalLayoutCategory(name)
    assert(name == addonName and not registrations)
    registrations = true
    return category
end
function Settings.RegisterAddOnSetting(parent, variable, key, db, kind, label, default)
    assert(parent == category and variable == addonName .. "_" .. key and db == LastCostSettings)
    assert(key == "priority" and kind == "string" and default == "Auctionator" and label == ns.Text.pricePriority)
    local control = {}
    function control:SetValueChangedCallback(callback) self.changed = callback end
    function control:SetValue(value)
        db[key] = value
        if self.changed then self.changed(self, value) end
    end
    controls[key] = control
    return control
end
function Settings.CreateControlTextContainer()
    local choices = {}
    return {
        Add = function(_, key, label) assert(key == label) table.insert(choices, key) end,
        GetData = function() return choices end,
    }
end
function Settings.CreateDropdownInitializer(control, getChoices, tooltip)
    assert(control == controls.priority)
    options, hint = getChoices, tooltip
    return { kind = "dropdown", control = control }
end
local registeredControls = {}
function Settings.RegisterInitializer(parent, initializer)
    assert(parent == category and type(initializer) == "table")
    registeredControls[initializer.kind] = initializer.control
end
function Settings.RegisterAddOnCategory(parent)
    assert(parent == category and options and registeredControls.dropdown)
end

function CreateFrame()
    local events = {}
    return {
        RegisterEvent = function(_, name)
            assert(type(name) == "string" and not events[name])
            events[name] = true
        end,
        UnregisterEvent = function(_, name)
            assert(type(name) == "string" and events[name])
            events[name] = nil
        end,
        RegisterUnitEvent = function(self, name, unit)
            assert(unit == "player")
            self:RegisterEvent(name)
        end,
        SetScript = function(_, _, fn) onEvent = fn end,
    }
end
local function fire(event, ...) onEvent(nil, event, ...) end
C_Timer = { After = function(delay, fn) assert(delay == 0 and not pending) pending = fn end }
local function tick()
    local fn = assert(pending)
    pending = nil
    fn()
end
function GetCurrentRegion() return 3 end
function UnitFactionGroup() return "Alliance" end
function GetNormalizedRealmName() return "Alpha" end
local forecast
function ns.RefreshTooltips() forecast = ns.GetQuote(2841) end
loadEvents(addonName, ns)
fire("PLAYER_LOGIN")
ns.RegisterSettings()
assert(registrations and LastCostSettings.priority == "TradeSkillMaster")
assert(registeredControls.dropdown == controls.priority)
assert(hint() == ns.Text.pricePriorityHint .. "\n" .. ns.Text.statusInactive)
assert(not ns.batches)
fire("PLAYER_ENTERING_WORLD")
assert(ns.GetRecord(2841) == saved[2841] and ns.QuoteAt(saved[2841].cost, 314).profit == 50)
tick()
assert(not forecast, "Automatic market quotes require a pricing addon")
TSM_API = { GetCustomPriceValue = function() return 240 end }
fire("ADDON_LOADED", "TradeSkillMaster")
tick()
assert(forecast.profit == -20, "TradeSkillMaster prices work without its auction window")
assert(hint() == ns.Text.pricePriorityHint, "Loading a price source must clear the inactive status in the tooltip")
Auctionator = { API = { v1 = { GetAuctionPriceByItemID = function() return 314 end } } }
fire("ADDON_LOADED", "Auctionator")
tick()
assert(hint() == ns.Text.pricePriorityHint and forecast.profit == -20)
local choices = options()
assert(#choices == 2 and choices[1] == "Auctionator" and choices[2] == "TradeSkillMaster")
controls.priority:SetValue(choices[1])
tick()
assert(forecast.profit == 50)
controls.priority:SetValue(choices[2])
tick()
assert(forecast.profit == -20)
assert(LastCostDB["3:Alpha Alliance"] == saved and saved[2841].cost == 248)
