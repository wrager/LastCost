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

function ns.FormatProfitAmount(amount, mark, moneyText)
    local color = PROFIT_HEX[mark] or PROFIT_HEX["="]
    return string.format("|cff%s%s|r", color, ns.FormatProfit(amount, moneyText))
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

function ns.GetQuote(itemID, itemLink)
    local record = ns.GetRecord(itemID)
    if not record then return end
    local buyout = ns.AuctionPrice(itemID, itemLink)
    if not buyout then return end
    local profit, mark = ns.SaleResult(buyout, record.cost, 1)
    return mark, profit, buyout
end
