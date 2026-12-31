local _, ns = ...

local locales = {
    enUS = {
        sourceCraft = "LastCost: crafted", sourceVendor = "LastCost: vendor", sourceAuction = "LastCost: auction",
        tooltipCraft = "Crafted", tooltipVendor = "Vendor", tooltipAuction = "Auction",
        tooltipProfit = "Estimated profit now",
        age = "%dd", profit = "Profit",
        pricePriority = "Preferred price source",
        pricePriorityHint = "If the preferred addon has no price for an item, LastCost checks the other one.",
        statusInactive = "Enable Auctionator or TradeSkillMaster for craft costs and market prices. LastCost still records purchases and shows saved costs.",
    },
    ruRU = {
        sourceCraft = "LastCost: изготовлено", sourceVendor = "LastCost: торговец", sourceAuction = "LastCost: аукцион",
        tooltipCraft = "Изготовлено", tooltipVendor = "Торговец", tooltipAuction = "Аукцион",
        tooltipProfit = "Прогноз прибыли сейчас",
        age = "%d дн.", profit = "Прибыль", decimal = ",",
        pricePriority = "Основной источник цен",
        pricePriorityHint = "Если в выбранном аддоне нет цены предмета, LastCost берёт её из другого.",
        statusInactive = "Включите Auctionator или TradeSkillMaster для записи стоимости изготовления и оценки рыночной прибыли. Без них LastCost записывает покупки и показывает сохранённую стоимость.",
    },
    deDE = {
        sourceCraft = "LastCost: hergestellt", sourceVendor = "LastCost: Händler", sourceAuction = "LastCost: Auktion",
        tooltipCraft = "Hergestellt", tooltipVendor = "Händler", tooltipAuction = "Auktion",
        tooltipProfit = "Aktuell geschätzter Gewinn",
        age = "%d Tg.", profit = "Gewinn", decimal = ",",
        pricePriority = "Bevorzugte Preisquelle",
        pricePriorityHint = "Kennt das bevorzugte Addon keinen Preis, fragt LastCost das andere ab.",
        statusInactive = "Für Herstellungskosten und Marktpreise wird Auctionator oder TradeSkillMaster benötigt. LastCost erfasst weiterhin Käufe und zeigt gespeicherte Kosten an.",
    },
    esES = {
        sourceCraft = "LastCost: fabricado", sourceVendor = "LastCost: vendedor", sourceAuction = "LastCost: subasta",
        tooltipCraft = "Fabricado", tooltipVendor = "Vendedor", tooltipAuction = "Subasta",
        tooltipProfit = "Beneficio estimado actual",
        age = "%d d", profit = "Beneficio", decimal = ",",
        pricePriority = "Fuente de precios preferida",
        pricePriorityHint = "Si el addon elegido no tiene precio para el objeto, LastCost consulta el otro.",
        statusInactive = "Activa Auctionator o TradeSkillMaster para los costes de fabricación y precios de mercado. LastCost sigue registrando las compras y mostrando los costes guardados.",
    },
    frFR = {
        sourceCraft = "LastCost : fabriqué", sourceVendor = "LastCost : marchand", sourceAuction = "LastCost : enchères",
        tooltipCraft = "Fabriqué", tooltipVendor = "Marchand", tooltipAuction = "Enchères",
        tooltipProfit = "Bénéfice estimé actuel",
        age = "%d j", profit = "Bénéfice", decimal = ",",
        pricePriority = "Source de prix préférée",
        pricePriorityHint = "Si l'addon choisi n'a pas de prix pour l'objet, LastCost consulte l'autre.",
        statusInactive = "Activez Auctionator ou TradeSkillMaster pour les coûts de fabrication et les prix du marché. LastCost continue d'enregistrer vos achats et d'afficher les coûts sauvegardés.",
    },
    itIT = {
        sourceCraft = "LastCost: creato", sourceVendor = "LastCost: mercante", sourceAuction = "LastCost: asta",
        tooltipCraft = "Creato", tooltipVendor = "Mercante", tooltipAuction = "Asta",
        tooltipProfit = "Profitto stimato attuale",
        age = "%d g", profit = "Profitto", decimal = ",",
        pricePriority = "Fonte dei prezzi preferita",
        pricePriorityHint = "Se l'addon scelto non ha un prezzo per l'oggetto, LastCost consulta l'altro.",
        statusInactive = "Attiva Auctionator o TradeSkillMaster per i costi di creazione e i prezzi di mercato. LastCost continua a registrare gli acquisti e a mostrare i costi salvati.",
    },
    ptBR = {
        sourceCraft = "LastCost: fabricado", sourceVendor = "LastCost: comerciante", sourceAuction = "LastCost: leilão",
        tooltipCraft = "Fabricado", tooltipVendor = "Comerciante", tooltipAuction = "Leilão",
        tooltipProfit = "Lucro estimado atual",
        age = "%d d", profit = "Lucro", decimal = ",",
        pricePriority = "Fonte de preços preferida",
        pricePriorityHint = "Se o addon escolhido não tiver preço para o item, o LastCost consulta o outro.",
        statusInactive = "Ative Auctionator ou TradeSkillMaster para os custos de fabricação e preços de mercado. O LastCost continua registrando compras e mostrando os custos salvos.",
    },
    koKR = {
        sourceCraft = "LastCost: 제작됨", sourceVendor = "LastCost: 상인", sourceAuction = "LastCost: 경매장",
        tooltipCraft = "제작됨", tooltipVendor = "상인", tooltipAuction = "경매장",
        tooltipProfit = "현재 예상 이익",
        age = "%d일", profit = "이익",
        pricePriority = "우선 가격 출처",
        pricePriorityHint = "선택한 애드온에 아이템 가격이 없으면 다른 애드온을 확인합니다.",
        statusInactive = "제작 비용과 시장 가격을 사용하려면 Auctionator 또는 TradeSkillMaster를 활성화하십시오. 상인 및 경매장 구매 기록과 저장된 비용 표시는 그대로 작동합니다.",
    },
    zhCN = {
        sourceCraft = "LastCost：已制造", sourceVendor = "LastCost：商人", sourceAuction = "LastCost：拍卖行",
        tooltipCraft = "已制造", tooltipVendor = "商人", tooltipAuction = "拍卖行",
        tooltipProfit = "当前预计利润",
        age = "%d天", profit = "利润",
        pricePriority = "首选价格来源",
        pricePriorityHint = "所选插件没有该物品的价格时，LastCost 会查询另一个插件。",
        statusInactive = "启用 Auctionator 或 TradeSkillMaster 可记录制造成本并按市价估算利润。商人和拍卖行购买记录及已保存的成本仍可正常使用。",
    },
    zhTW = {
        sourceCraft = "LastCost：已製作", sourceVendor = "LastCost：商人", sourceAuction = "LastCost：拍賣場",
        tooltipCraft = "已製作", tooltipVendor = "商人", tooltipAuction = "拍賣場",
        tooltipProfit = "目前預估利潤",
        age = "%d天", profit = "利潤",
        pricePriority = "優先價格來源",
        pricePriorityHint = "所選插件沒有該物品的價格時，LastCost 會查詢另一個插件。",
        statusInactive = "啟用 Auctionator 或 TradeSkillMaster 可記錄製作成本並按市價估算利潤。商人與拍賣場購買記錄及已儲存的成本仍可正常使用。",
    },
}
locales.esMX = {
    sourceCraft = locales.esES.sourceCraft, sourceVendor = locales.esES.sourceVendor, sourceAuction = locales.esES.sourceAuction,
    tooltipCraft = locales.esES.tooltipCraft, tooltipVendor = locales.esES.tooltipVendor, tooltipAuction = locales.esES.tooltipAuction,
    tooltipProfit = "Ganancia estimada actual",
    age = locales.esES.age, profit = "Ganancia",
    pricePriority = locales.esES.pricePriority,
    pricePriorityHint = locales.esES.pricePriorityHint,
    statusInactive = "Activa Auctionator o TradeSkillMaster para los costos de fabricación y precios de mercado. LastCost sigue registrando las compras y mostrando los costos guardados.",
}
locales.ptPT = locales.ptBR

ns.Text = locales[GetLocale()] or locales.enUS
locales = nil

function ns.SourceLabel(source)
    if source == "vendor" then return ns.Text.sourceVendor end
    if source == "auction" then return ns.Text.sourceAuction end
    return ns.Text.sourceCraft
end

function ns.TooltipSource(source)
    if source == "vendor" then return ns.Text.tooltipVendor end
    if source == "auction" then return ns.Text.tooltipAuction end
    return ns.Text.tooltipCraft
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
