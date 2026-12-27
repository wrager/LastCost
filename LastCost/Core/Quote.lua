local _, ns = ...
local AH_FEE_DIVISOR = 20

function ns.MarkColor(mark)
    if mark == "+" then return 0.25, 1, 0.32 end
    if mark == "-" then return 1, 0.23, 0.18 end
    return 0.76, 0.76, 0.76
end

function ns.InlineMarker(mark)
    if mark == "+" then return "|TInterface\\Buttons\\UI-SortArrow:9:10:0:0:16:16:0:9:16:0:64:255:82|t" end
    if mark == "-" then return "|TInterface\\Buttons\\UI-SortArrow:9:10:0:0:16:16:0:9:0:16:255:59:46|t" end
    return "|cffc2c2c2=|r"
end

function ns.FormatProfit(amount, mark, moneyText, suffix)
    local sign = (mark == "=" or amount == 0) and "" or mark
    return sign .. moneyText(math.abs(amount)) .. (suffix and (" " .. suffix) or "")
end

function ns.SaleResult(price, cost, quantity)
    local gross = price * quantity
    local profit = gross - math.ceil(gross / AH_FEE_DIVISOR) - cost * quantity
    return profit, profit > 0 and "+" or profit < 0 and "-" or "="
end

function ns.QuoteAt(cost, buyout)
    if not buyout then return end
    local profit, mark = ns.SaleResult(buyout, cost, 1)
    return { cost = cost, price = buyout, profit = profit, mark = mark }
end

function ns.GetQuote(itemID, itemLink)
    local record = ns.GetRecord(itemID)
    if record then return ns.QuoteAt(record.cost, ns.AuctionPrice(itemID, itemLink)) end
end
