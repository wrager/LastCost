import { readFileSync, readdirSync } from "node:fs";
import { join, resolve, sep } from "node:path";
import assert from "node:assert/strict";
import { parseArgs } from "node:util";
import { Lua } from "wasmoon-lua5.1";
import { modulesFor, parseToc } from "./toc.mjs";

const { values, positionals: selected } = parseArgs({
  options: { client: { type: "string", default: "camelot" }, list: { type: "boolean" } },
  allowPositionals: true,
});
const addon = "LastCost";
const normalize = path => path.replaceAll(sep, "/");
const compiled = new Set();
const read = file => readFileSync(file, "utf8").replace(/^\uFEFF/, "");
const toc = read(join(addon, addon + ".toc"));
const manifest = parseToc(toc);
const modules = modulesFor(manifest, values.client);
assert.match(toc, /^## Interface: 16001$/m);
assert.match(toc, /^## Title: LastCost$/m);
assert.doesNotMatch(toc, /^## (?:RequiredDeps|Dependencies):/m);
assert.match(toc, /^## OptionalDeps: Auctionator, TradeSkillMaster$/m);
assert.match(toc, /^## SavedVariables: LastCostDB, LastCostSettings$/m);
const files = readdirSync(addon, { recursive: true }).filter(path => path.endsWith(".lua"));
assert.deepEqual(manifest.map(entry => entry.path).sort(), files.map(normalize).sort());
if (values.list) {
  assert.equal(selected.length, 0, "Choose either --list or test suites");
  console.log(modules.join("\n"));
  process.exit(0);
}
assert.equal(modules.at(-1), "UI/Events.lua", "No addon entry point for " + values.client);

const locales = ["enUS", "ruRU", "deDE", "esES", "esMX", "frFR", "itIT", "koKR", "ptBR", "zhCN", "zhTW"];
for (const code of locales) {
  const key = code === "enUS" ? "Notes" : "Notes-" + code;
  assert.match(toc, new RegExp("^## " + key + ": \\S", "m"));
  assert.match(toc, new RegExp("^## Category-" + code + ": \\S", "m"));
}

const auctionatorFiles = [
  "Auctionator/Data_Forever/Suffixes.lua",
  "Auctionator/Source/API/Internal.lua",
  "Auctionator/Source/API/v1/GetAuctionPrice.lua",
  "Auctionator/Source/API/v1/GetVendorPrice.lua",
  "Auctionator/Source_ModernAH/Variables/Main.lua",
  "Auctionator/Source/Database/Mixin.lua",
  "Auctionator/Source/Utilities/DBKeyFromLink.lua",
  "Auctionator/Source_ModernAH/Utilities/IsEquipment.lua",
  "Auctionator/Source/Groups/BagCache.lua",
  "Auctionator/Source/Groups/Utilities.lua",
  "Auctionator/Source/Utilities/EventBusMixin.lua",
  "Auctionator/Source/Cancelling/Events.lua",
  "Auctionator/Source/Components/ResultsListing/Mixins/AuctionatorResultsRow.lua",
  "Auctionator/Source_ModernAH/Tabs/ResultsListing/Mixins/CancellingListResultsRow.lua",
  "Auctionator/Source_ModernAH/Utilities/ItemKeyString.lua",
  "Auctionator/Source_ModernAH/Tabs/Cancelling/Mixins/UndercutScan.lua",
  "Auctionator/Source_ModernAH/API/v1/RegisterForDBUpdate.lua",
];

const localSources = new Map([
  ["installed", auctionatorFiles],
  ["tsm-installed", [
    "TradeSkillMaster/App/API.lua",
    "TradeSkillMaster/LibBonusId/LibStub/LibStub.lua",
    "TradeSkillMaster/LibBonusId/LibBonusId.lua",
    "TradeSkillMaster/LibTSMTypes/Source/Item/BonusIds.lua",
    "TradeSkillMaster/LibTSMTypes/Source/Item/ItemString.lua",
    "TradeSkillMaster/LibTSMService/Source/Item/VendorBuy.lua",
    "TradeSkillMaster/LibTSMService/Source/AuctionDB/AuctionDB.lua",
    "TradeSkillMaster/LibTSMApp/Source/Config/AuctionDBConfig.lua",
  ]],
]);

async function run(suite, locale) {
  const lua = await Lua.create();
  try {
    const chunk = async (name, code, module = false) => {
      lua.ctx.sourceText = code;
      lua.ctx.chunkName = "@" + normalize(name);
      await lua.doString(module
        ? "compileAddon(sourceText, chunkName)(addonName, addon)"
        : "assert(loadstring(sourceText, chunkName))(addonName, addon)");
      compiled.add(normalize(module ? join(addon, name) : name));
    };
    const isolated = suite === "core-isolation";
    lua.ctx.addonName = addon;
    lua.ctx.isolated = isolated;
    lua.ctx.clientLocale = locale;
    await lua.doString(`
      assert(_VERSION == "Lua 5.1")
      addon = {}
      function GetLocale() return clientLocale end
      function time() return 1800000000 end
      function date() return { month = 12, day = 20, hour = 8, min = 5 } end
      function GetTime() return 100 end
      function GetUnitName() return "Player-Alpha" end
      function UnitName() return "Player", "Alpha" end
      function UnitClass() return "Warrior", "WARRIOR", 1 end
      function GetCurrentRegion() return 3 end
      function UnitFactionGroup() return "Alliance", "Alliance" end
      function GetNormalizedRealmName() return "Alpha" end
      function GetAutoCompleteRealms() return {} end
      function InCombatLockdown() return false end
      function IsShiftKeyDown() return false end
      function hooksecurefunc(owner, name, fn)
        if type(owner) == "string" then owner, name, fn = _G, owner, name end
        local original = assert(type(owner) == "table" and type(owner[name]) == "function" and owner[name])
        owner[name] = function(...)
          original(...)
          fn(...)
        end
      end
      function BuyMerchantItem() end
      function BuybackItem() end
      function GetMerchantItemLink() end
      function GetMerchantItemCostInfo() return 0 end
      function GetBuybackItemLink() end
      function GetInboxItemLink() end
      function GetSendMailItemLink() end
      function GetMoneyString(value) return tostring(value) end
      function GetClassColor(class)
        if class == "MAGE" then return 0.25, 0.78, 0.92 end
        if class == "WARRIOR" then return 0.78, 0.61, 0.43 end
      end
      GameFontNormalSmall = {}
      NUM_TOTAL_EQUIPPED_BAG_SLOTS = 4
      C_Container = {
        GetContainerNumSlots = function() return 0 end,
        GetContainerItemID = function() end,
        GetContainerItemInfo = function() end,
      }
      C_MerchantFrame = { GetItemInfo = function() end }
      C_TradeSkillUI = {
        CraftRecipe = function() end,
        GetRecipeInfo = function() end,
        GetRecipeSchematic = function() end,
      }
      C_AuctionHouse = {
        StartCommoditiesPurchase = function() end,
        ConfirmCommoditiesPurchase = function() end,
        CancelCommoditiesPurchase = function() end,
        PlaceBid = function() end,
        GetNumItemSearchResults = function() return 0 end,
        GetItemSearchResultInfo = function() end,
        GetNumBids = function() return 0 end,
        GetBidInfo = function() end,
        GetAuctionInfoByID = function() end,
      }
      C_Item = {
        GetItemID = function(item) return type(item) == "table" and item.id or nil end,
        GetItemInfoInstant = function(item)
          local id = type(item) == "number" and item or tonumber(tostring(item):match("item:(%d+)"))
          return id, nil, nil, ""
        end,
      }
      C_GameRules = { IsGameRuleActive = function() return false end }
      C_Timer = { After = function(_, fn) fn() end }
      Enum = {
        AuctionHouseNotification = { AuctionWon = 1, BidPlaced = 2 },
        BagIndex = { Backpack = 0 },
        GameRule = { PvPRuleset = 1, RPRuleset = 2, HardcoreRuleset = 3 },
        TooltipDataType = { Item = 0 },
      }
      TooltipDataProcessor = { AddTooltipPostCall = function() end }
      Settings = {
        CreateControlTextContainer = function()
          local data = {}
          return {
            Add = function(_, value, label) data[#data + 1] = { value = value, label = label } end,
            GetData = function() return data end,
          }
        end,
        RegisterVerticalLayoutCategory = function(name) return { name = name } end,
        RegisterAddOnSetting = function(_, variable, key, db, _, _, default)
          if db[key] == nil then db[key] = default end
          return { variable = variable, SetValueChangedCallback = function() end }
        end,
        CreateDropdownInitializer = function(setting, options, tooltip)
          return { setting = setting, options = options, tooltip = tooltip }
        end,
        RegisterInitializer = function() end,
        RegisterAddOnCategory = function() end,
      }
      local leak
      local function writeGlobal(_, key, value)
        if key ~= "LastCostDB" and (isolated or key ~= "LastCostSettings") then
          leak = leak or "Global leak: " .. tostring(key)
          error(leak, 2)
        end
        rawset(_G, key, value)
      end
      local env = {}
      env._G = env
      setmetatable(env, { __index = _G, __newindex = writeGlobal })
      function compileAddon(source, name)
        return setfenv(assert(loadstring(source, name)), env)
      end
      function checkAddonGlobals()
        if leak then
          local message = leak
          leak = nil
          error(message)
        end
        for key in pairs(env) do
          if key ~= "_G" then error("Global leak: " .. tostring(key)) end
        end
      end
      if isolated then
        sourceText, chunkName = "", ""
        setmetatable(_G, { __newindex = writeGlobal })
      end
    `);
    if (localSources.has(suite)) {
      assert(process.env.WOW_ADDONS_DIR, "Set WOW_ADDONS_DIR to the local AddOns directory");
      const root = resolve(process.env.WOW_ADDONS_DIR);
      const dependency = suite === "installed" ? "Auctionator" : "TradeSkillMaster";
      const addonToc = read(join(root, dependency, dependency + ".toc"));
      const versions = addonToc.match(/^## Interface:\s*(.+)$/m)?.[1].split(",").map(value => value.trim());
      assert.ok(versions?.includes("16001"), dependency + " must support interface 16001");
      for (const code of locales) {
        const field = new RegExp("^## Category-" + code + ": (.+)$", "m");
        assert.equal(toc.match(field)[1], addonToc.match(field)?.[1], dependency + " " + code);
      }
      const sources = Object.fromEntries(localSources.get(suite).map(path => [path, read(join(root, path))]));
      lua.ctx.installed = sources;
      await lua.doString(`
        function loadInstalled(path, ...)
          local code = assert(installed[path], path)
          return assert(loadstring(code, "@" .. path))(...)
        end
      `);
    }
    if (suite === "locale") {
      lua.ctx.localeCodes = [...locales, "enGB", "ptPT", "unknown"].join(" ");
      await chunk("Core/Guard.lua", read(join(addon, "Core/Guard.lua")), true);
      lua.ctx.localeSource = read(join(addon, "Core/Locale.lua"));
    } else {
      for (const file of modules.slice(0, -1)) {
        if (isolated && !file.startsWith("Core/")) continue;
        await chunk(file, read(join(addon, file)), true);
      }
      if (["blizzard", "selling", "cancelling", "purchases"].includes(suite)) {
        await lua.doString(`
          local events, onEvent = {}
          function CreateFrame(kind)
            assert(kind == "Frame")
            return {
              SetScript = function(_, name, fn)
                assert(name == "OnEvent" and type(fn) == "function")
                onEvent = fn
              end,
              RegisterUnitEvent = function(self, name, unit)
                assert(unit == "player")
                self:RegisterEvent(name)
              end,
              RegisterEvent = function(_, name)
                assert(type(name) == "string" and not events[name])
                events[name] = true
              end,
              UnregisterEvent = function(_, name)
                assert(type(name) == "string" and events[name])
                events[name] = nil
              end,
            }
          end
          function fireAddonEvent(name, ...)
            if not events[name] then return false end
            onEvent(nil, name, ...)
            return true
          end
        `);
        await chunk(modules.at(-1), read(join(addon, modules.at(-1))), true);
      } else if (suite === "events" || suite === "settings" || suite === "installed") {
        lua.ctx.eventSource = read(join(addon, "UI/Events.lua"));
        await lua.doString('loadEvents = compileAddon(eventSource, "@UI/Events.lua")');
      }
    }
    if (["selling", "cancelling", "blizzard", "installed"].includes(suite)) {
      const fixture = join("tests", "fixtures", "widgets.lua");
      await chunk(fixture, read(fixture));
    }
    if (["selling", "cancelling"].includes(suite)) {
      const fixture = join("tests", "fixtures", "selling.lua");
      await chunk(fixture, read(fixture));
    }
    const test = join("tests", suite + ".lua");
    await chunk(test, read(test));
    if (suite === "installed") {
      for (const name of ["selling", "auctionator-selling", "auctionator-cancelling"]) {
        const file = join("tests", "fixtures", name + ".lua");
        await chunk(file, read(file));
      }
    }
    await lua.doString("checkAddonGlobals()");
    console.log("PASS", suite, suite === "locale" ? "all locales" : locale);
  } finally {
    lua.global.close();
  }
}

const suites = readdirSync("tests").filter(name => name.endsWith(".lua")).map(name => name.slice(0, -4));
for (const suite of selected.length ? selected : suites) {
  assert(suites.includes(suite), "Unknown suite: " + suite);
  if (!selected.length && localSources.has(suite) && !process.env.WOW_ADDONS_DIR) {
    console.log("SKIP", suite, "(WOW_ADDONS_DIR not set)");
    continue;
  }
  try {
    await run(suite, "ruRU");
  } catch (error) {
    console.error("FAIL", suite, "ruRU", error.message);
    process.exitCode = 1;
  }
}

if (!selected.length) {
  const uncompiled = [addon, "tests"].flatMap(directory =>
    readdirSync(directory, { recursive: true })
      .filter(file => file.endsWith(".lua"))
      .map(file => normalize(join(directory, file)))
  ).filter(path => !compiled.has(path));
  if (uncompiled.length) {
    const lua = await Lua.create();
    try {
      for (const path of uncompiled) {
        try {
          lua.ctx.sourceText = read(path);
          lua.ctx.chunkName = "@" + path;
          await lua.doString("assert(loadstring(sourceText, chunkName))");
          compiled.add(path);
        } catch (error) {
          console.error("FAIL", path, error.message);
          process.exitCode = 1;
        }
      }
    } finally {
      lua.global.close();
    }
  }
}
