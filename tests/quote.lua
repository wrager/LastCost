local addonName, ns = ...
local id, reads, price = 2841, 0, 14000
local function quote() return ns.GetQuote(id) end

assert(not quote())
ns.OpenMarket("Test")
assert(not quote())
ns.SaveRecord(id, 15000)
Auctionator = { API = { v1 = {
    GetAuctionPriceByItemID = function(caller, item)
        reads = reads + 1
        assert(caller == addonName and item == id)
        return price
    end,
} } }
for _, row in ipairs({
    { 14000, "-", -1700 }, { 15789, "-", -1 }, { 15790, "=", 0 }, { 15791, "+", 1 },
}) do
    price = row[1]
    local mark, profit, quotedPrice = quote()
    assert(mark == row[2] and profit == row[3], price)
    assert(quotedPrice == price)
end
ns.SaveRecord(id, 19)
price = 21
local zeroMark, zeroProfit = quote()
assert(zeroProfit == 0 and zeroMark == "=")
ns.SaveRecord(id, 20)
local lossMark, lossProfit = quote()
assert(lossProfit == -1 and lossMark == "-")

local secret, inaccessible = 2841, 2842
issecretvalue = function(value) return value == secret end
canaccessvalue = function(value) return value ~= inaccessible end
local blocked = {}
canaccesstable = function(value) return value ~= blocked end
assert(ns.Readable(id) == nil and not ns.IsReadable(inaccessible) and ns.Readable(2840) == 2840)
assert(not ns.ReadableTable(secret) and not ns.ReadableTable(blocked))
assert(not ns.ReadableTable(42) and not ns.ReadableTable(nil))
local link = "|Hitem:2841|h[Bronze Bar]|h"
assert(ns.LinkItemID(link) == id and ns.MatchingLink(id, link) == link)
assert(not ns.MatchingLink(2840, link) and not ns.MatchingLink(nil, "bad"))
assert(not ns.LinkItemID("item:0") and not ns.LinkItemID(42) and not ns.LinkItemID("bad"))
assert(not ns.LinkItemID("questitem:2841") and not ns.LinkItemID("item:2841abc"), "Match only complete item IDs")
for _, bad in ipairs({ -1, 0, 1.5, "2841", 2147483648, math.huge }) do
    assert(ns.GetQuote(bad) == nil)
end
assert(ns.ValidPrice(0.07) == 0.07)
for _, value in ipairs({ 0, -1, 21.5, math.huge, 0 / 0, "21" }) do
    price = value
    assert(not quote())
end
price = nil
assert(not quote() and ns.GetRecord(id).cost == 20)
price, reads = 23, 0
local gainMark, gainProfit = quote()
assert(gainMark == "+" and gainProfit == 1 and reads == 1)
assert(not ns.GetQuote(2840) and reads == 1, "Only items with saved costs need market prices")

local function copper(amount) return amount .. "c" end
assert(ns.FormatProfit(50, copper) == "+50c")
assert(ns.FormatProfit(-20, copper) == "-20c")
assert(ns.FormatProfit(0, copper) == "0c")
assert(ns.FormatProfitAmount(50, "+", copper) == "|cff3ce16f+50c|r")
assert(ns.FormatProfitAmount(-20, "-", copper) == "|cffff5c54-20c|r")
assert(ns.FormatProfitAmount(0, "=", copper) == "|cffc2c2c20c|r")
assert(ns.FormatProfitText(50, 248, "+", copper) == "|cff3ce16f+50c (" .. ns.FormatPercent(50, 248) .. ")|r")
assert(ns.FormatProfitText(-20, 248, "-", copper) == "|cffff5c54-20c (" .. ns.FormatPercent(-20, 248) .. ")|r")
assert(ns.FormatProfitText(0, 248, "=", copper) == "|cffc2c2c20c (0%)|r")

local largeProfit, largeMark = ns.SaleResult(99999999940, 94999999943, 4999)
assert(largeProfit == 0 and largeMark == "=", "Large sale at break-even returned " .. largeProfit)

for _, row in ipairs({
    { 314, 1, 50, "+" }, { 314, 14, 704, "+" }, { 314, 28, 1408, "+" },
    { 262, 1, 0, "=" }, { 262, 2, 1, "+" }, { 261, 2, -1, "-" }, { 240, 1, -20, "-" },
}) do
    local profit, mark = ns.SaleResult(row[1], 248, row[2])
    assert(profit == row[3] and mark == row[4])
end

assert(ns.VariantKey(2841, "item:2841") == "2841")
assert(ns.VariantKey(2841, "|cnIQ1:|Hitem:2841::::::::32:1490:::::::::|h[Bronze Bar]|h|r") == "2841")
assert(not ns.VariantKey(8211, "item:8212"))
assert(not ns.VariantKey(8211, 8211) and not ns.VariantKey(8211, nil))
local function variant(link) return ns.VariantKey(8211, link) end
assert(not variant("questitem:8211"))
for _, bad in ipairs({ "nan", "inf", "0x10", "1.5", "1e2" }) do
    assert(not variant("item:8211:" .. bad), "Invalid enchant " .. bad)
    assert(not variant("item:8211::::::::::::" .. bad), "Invalid bonus count " .. bad)
    assert(not variant("item:8211::::::::::::1:" .. bad), "Invalid bonus " .. bad)
    assert(not variant("item:8211::::::::::::0:" .. bad), "Invalid modifier count " .. bad)
    assert(not variant("item:8211::::::::::::0:1:" .. bad .. ":3"), "Invalid modifier type " .. bad)
    assert(not variant("item:8211::::::::::::0:1:29:" .. bad), "Invalid stat " .. bad)
end
assert(variant("item:8211:::::::viewer:::::0:1:28:unused:extra") == "8211")
local key = assert(variant("item:8211::::::-1:123:14:1485::1:2:12722:3524"))
assert(key == variant("item:8211:0:0:0:0:0:-1:456:21:1490::1:2:3524:12722"))
assert(key ~= variant("item:8211::::::-2:123:14:1485::1:2:12722:3524"))
assert(key ~= variant("item:8211::::::-1:123:14:1485::1:2:12718:3524"))
assert(not variant("item:8211::::::-1:123:14:1485::1:2:12722"))
local strength = assert(variant("item:8211::::::::::::1:12722:1:29:4"))
assert(strength ~= variant("item:8211::::::::::::1:12722:1:29:5"))
assert(strength == variant("item:8211::::::::::::1:12722:2:28:5239:29:4"))
assert(variant("item:8211::::::::::::0:1:9:20") ~= variant("item:8211::::::::::::0:1:9:21"))
assert(variant("item:8211::::::::::::0:1:30:1") ~= variant("item:8211::::::::::::0:1:30:2"))
