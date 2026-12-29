local _, ns = ...
local AH_FEE_DIVISOR = 20
local PROFIT_HEX = { ["+"] = "3ce16f", ["-"] = "ff5c54", ["="] = "c2c2c2" }

function ns.MarkColor(mark)
    if mark == "+" then return 0.25, 1, 0.32 end
    if mark == "-" then return 1, 0.23, 0.18 end
    return 0.76, 0.76, 0.76
end

function ns.FormatProfit(amount, moneyText)
    local sign = amount > 0 and "+" or amount < 0 and "-" or ""
    return sign .. moneyText(math.abs(amount))
end

function ns.FormatProfitText(amount, materials, mark, moneyText)
    local color = PROFIT_HEX[mark] or PROFIT_HEX["="]
    return string.format("|cff%s%s (%s)|r", color, ns.FormatProfit(amount, moneyText),
        ns.FormatPercent(amount, materials))
end

function ns.SaleResult(price, cost, quantity)
    local gross = price * quantity
    local profit = gross - math.ceil(gross / AH_FEE_DIVISOR) - cost * quantity
    return profit, profit > 0 and "+" or profit < 0 and "-" or "="
end

function ns.QuoteAt(cost, buyout)
    if not buyout then return end
    local profit, mark = ns.SaleResult(buyout, cost, 1)
    return { price = buyout, profit = profit, mark = mark }
end

function ns.GetQuote(itemID, itemLink)
    local record = ns.GetRecord(itemID)
    if record then return ns.QuoteAt(record.cost, ns.AuctionPrice(itemID, itemLink)) end
end
