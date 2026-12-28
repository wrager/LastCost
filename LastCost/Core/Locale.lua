local _, ns = ...

local locales = {
    enUS = {
        sourceCraft = "LastCost: Crafted", sourceVendor = "LastCost: Vendor", sourceAuction = "LastCost: Auction",
        age = "%dd", unit = "%s each", profit = "Profit",
        pricePriority = "Preferred price source",
        pricePriorityHint = "If the preferred addon has no price for an item, LastCost checks the other one.",
        statusInactive = "Enable Auctionator or TradeSkillMaster for craft costs and market prices. LastCost still records purchases and shows saved costs.",
        months = { "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" },
    },
    ruRU = {
        sourceCraft = "LastCost: Изготовление", sourceVendor = "LastCost: Торговец", sourceAuction = "LastCost: Аукцион",
        age = "%d дн.", unit = "%s / шт.", profit = "Прибыль", decimal = ",",
        pricePriority = "Основной источник цен",
        pricePriorityHint = "Если в выбранном аддоне нет цены предмета, LastCost берёт её из другого.",
        statusInactive = "Включите Auctionator или TradeSkillMaster для записи стоимости изготовления и оценки рыночной прибыли. Покупки и сохранённую стоимость LastCost записывает и показывает сам.",
        months = { "янв.", "фев.", "мар.", "апр.", "мая", "июн.", "июл.", "авг.", "сен.", "окт.", "ноя.", "дек." },
    },
    deDE = {
        sourceCraft = "LastCost: Herstellung", sourceVendor = "LastCost: Händler", sourceAuction = "LastCost: Auktion",
        age = "%d Tg.", unit = "%s / Stk.", profit = "Gewinn", decimal = ",",
        pricePriority = "Bevorzugte Preisquelle",
        pricePriorityHint = "Kennt das bevorzugte Addon keinen Preis, fragt LastCost das andere ab.",
        statusInactive = "Für Herstellungskosten und Marktpreise wird Auctionator oder TradeSkillMaster benötigt. LastCost erfasst weiterhin Käufe und zeigt gespeicherte Kosten an.",
        months = { "Jan.", "Feb.", "März", "Apr.", "Mai", "Juni", "Juli", "Aug.", "Sept.", "Okt.", "Nov.", "Dez." }, daySuffix = ". ",
    },
    esES = {
        sourceCraft = "LastCost: Fabricación", sourceVendor = "LastCost: Vendedor", sourceAuction = "LastCost: Subasta",
        age = "%d d", unit = "%s / ud.", profit = "Beneficio", decimal = ",",
        pricePriority = "Fuente de precios preferida",
        pricePriorityHint = "Si el addon elegido no tiene precio para el objeto, LastCost consulta el otro.",
        statusInactive = "Activa Auctionator o TradeSkillMaster para costes de fabricación y precios de mercado. LastCost sigue registrando las compras y mostrando los costes guardados.",
        months = { "ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sept", "oct", "nov", "dic" },
    },
    frFR = {
        sourceCraft = "LastCost : Fabrication", sourceVendor = "LastCost : Marchand", sourceAuction = "LastCost : Enchères",
        age = "%d j", unit = "%s / unité", profit = "Bénéfice", decimal = ",",
        pricePriority = "Source de prix préférée",
        pricePriorityHint = "Si l'addon choisi n'a pas de prix pour l'objet, LastCost consulte l'autre.",
        statusInactive = "Activez Auctionator ou TradeSkillMaster pour les coûts de fabrication et les prix du marché. LastCost continue d'enregistrer vos achats et d'afficher les coûts enregistrés.",
        months = { "janv.", "févr.", "mars", "avr.", "mai", "juin", "juil.", "août", "sept.", "oct.", "nov.", "déc." },
    },
    itIT = {
        sourceCraft = "LastCost: Creazione", sourceVendor = "LastCost: Mercante", sourceAuction = "LastCost: Asta",
        age = "%d g", unit = "%s / unità", profit = "Profitto", decimal = ",",
        pricePriority = "Fonte dei prezzi preferita",
        pricePriorityHint = "Se l'addon scelto non ha un prezzo per l'oggetto, LastCost consulta l'altro.",
        statusInactive = "Attiva Auctionator o TradeSkillMaster per i costi di creazione e i prezzi di mercato. LastCost continua a registrare gli acquisti e a mostrare i costi salvati.",
        months = { "gen", "feb", "mar", "apr", "mag", "giu", "lug", "ago", "set", "ott", "nov", "dic" },
    },
    ptBR = {
        sourceCraft = "LastCost: Fabricação", sourceVendor = "LastCost: Comerciante", sourceAuction = "LastCost: Leilão",
        age = "%d d", unit = "%s / un.", profit = "Lucro", decimal = ",",
        pricePriority = "Fonte de preços preferida",
        pricePriorityHint = "Se o addon escolhido não tiver preço para o item, o LastCost consulta o outro.",
        statusInactive = "Ative Auctionator ou TradeSkillMaster para custos de fabricação e preços de mercado. O LastCost continua registrando compras e mostrando os custos salvos.",
        months = { "jan", "fev", "mar", "abr", "mai", "jun", "jul", "ago", "set", "out", "nov", "dez" },
    },
    koKR = {
        sourceCraft = "LastCost: 제작", sourceVendor = "LastCost: 상인", sourceAuction = "LastCost: 경매장",
        age = "%d일", unit = "%s/개", profit = "이익",
        pricePriority = "우선 가격 출처",
        pricePriorityHint = "선택한 애드온에 아이템 가격이 없으면 다른 애드온을 확인합니다.",
        statusInactive = "제작 비용과 시장 가격을 사용하려면 Auctionator 또는 TradeSkillMaster를 활성화하십시오. 상인 및 경매장 구매 기록과 저장된 비용 표시는 그대로 작동합니다.",
        monthDay = "%d월 %d일",
    },
    zhCN = {
        sourceCraft = "LastCost：制作", sourceVendor = "LastCost：商人", sourceAuction = "LastCost：拍卖行",
        age = "%d天", unit = "%s/件", profit = "利润",
        pricePriority = "首选价格来源",
        pricePriorityHint = "首选插件没有该物品的价格时，LastCost 会查询另一个插件。",
        statusInactive = "启用 Auctionator 或 TradeSkillMaster 可记录制作成本并按市价估算利润。商人和拍卖行购买记录及已保存的成本仍可正常使用。",
        monthDay = "%d月%d日",
    },
    zhTW = {
        sourceCraft = "LastCost：製作", sourceVendor = "LastCost：商人", sourceAuction = "LastCost：拍賣場",
        age = "%d天", unit = "%s/件", profit = "利潤",
        pricePriority = "優先價格來源",
        pricePriorityHint = "優先插件沒有該物品的價格時，LastCost 會查詢另一個插件。",
        statusInactive = "啟用 Auctionator 或 TradeSkillMaster 可記錄製作成本並按市價估算利潤。商人與拍賣場購買記錄及已儲存的成本仍可正常使用。",
        monthDay = "%d月%d日",
    },
}
locales.esMX = {
    sourceCraft = locales.esES.sourceCraft, sourceVendor = locales.esES.sourceVendor, sourceAuction = locales.esES.sourceAuction,
    age = locales.esES.age, unit = locales.esES.unit, profit = "Ganancia",
    pricePriority = locales.esES.pricePriority,
    pricePriorityHint = locales.esES.pricePriorityHint,
    statusInactive = "Activa Auctionator o TradeSkillMaster para costos de fabricación y precios de mercado. LastCost sigue registrando las compras y mostrando los costos guardados.",
    months = locales.esES.months,
}
locales.ptPT = locales.ptBR

ns.Text = locales[GetLocale()] or locales.enUS
locales = nil

function ns.SourceLabel(source)
    if source == "vendor" then return ns.Text.sourceVendor end
    if source == "auction" then return ns.Text.sourceAuction end
    return ns.Text.sourceCraft
end

function ns.SaleSourceLabel(source)
    return (ns.SourceLabel(source):gsub("^LastCost%s*:%s*", ""):gsub("^LastCost%s*\239\188\154%s*", ""))
end

function ns.WithUnit(moneyText, quantity)
    if quantity and quantity > 1 then return string.format("%s (x%d)", moneyText, quantity) end
    return string.format(ns.Text.unit, moneyText)
end

function ns.FormatPercent(profit, materials)
    if profit == 0 then return "0%" end
    local percent = math.abs(profit) * 100 / materials
    local value = percent < 0.05 and "<0.1" or string.format("%.1f", percent)
    local sign = profit > 0 and "+" or "-"
    return sign .. value:gsub("[.,]", ns.Text.decimal or ".") .. "%"
end

function ns.AgeBadge(timestamp)
    if not timestamp then return nil end
    local days = math.max(0, math.floor((time() - timestamp) / 86400))
    return "(" .. string.format(ns.Text.age, days) .. ")"
end

function ns.CraftDate(timestamp)
    if not timestamp then return nil end
    local t = date("*t", timestamp)
    local day = ns.Text.monthDay and string.format(ns.Text.monthDay, t.month, t.day)
        or (t.day .. (ns.Text.daySuffix or " ") .. ns.Text.months[t.month])
    return day .. string.format(" %02d:%02d", t.hour, t.min)
end
