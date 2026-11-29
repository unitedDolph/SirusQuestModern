local widgets = {}
local function widget()
 local w = { scripts = {} }
 setmetatable(w, {__index = function(t, k) return function() end end})
 function w:SetText(s) self.value = s; self.textUpdates = (rawget(self, "textUpdates") or 0) + 1 end
 function w:SetScript(k, f) self.scripts[k] = f end
 function w:IsShown() return true end
 function w:SetActive(v) self.active = v end
 function w:SetVerticalScroll(v) self.scrollPosition = v end
 widgets[#widgets + 1] = w
 return w
end
SirusQuestModern = {db = {}, UI = {Panel = function() return widget() end, Text = function() return widget() end, Button = function(parent, label, width, click) local w = widget(); w.label = label; w.click = click; return w end}}
CreateFrame = function() return widget() end
UIParent = {}; UISpecialFrames = {}; ChatFontNormal = {}
local skills = {{"Алхимия", 75, 75}, {"Горное дело", 320, 375}}
GetNumSkillLines = function() return #skills end
GetSkillLineInfo = function(i) local s = skills[i]; return s[1], false, nil, s[2], nil, nil, s[3] end
local active, activeRank, activeMaximum = nil, nil, nil
GetTradeSkillLine = function() return active, activeRank, activeMaximum end
GetNumTradeSkills = function() return 3 end
GetTradeSkillInfo = function(i) local d = {{"grey", "trivial"}, {"yellow", "medium"}, {"orange", "optimal"}}; return d[i][1], d[i][2], i == 2 and 2 or 0 end
GetTradeSkillNumReagents = function() return 1 end
GetTradeSkillReagentInfo = function(i) return "herb", nil, i == 3 and 10 or 2 end
local have = 5
GetItemCount = function() return have end
GetTradeSkillReagentItemLink = function(i) return "item:" .. i end
UnitName = function() return "Player" end
local earlyAuction = true
GetNumAuctionItems = function() return earlyAuction and 1 or 0 end
GetAuctionItemInfo = function() return "herb", nil, 10, nil, nil, nil, nil, nil, 100, nil, nil, "Other" end
GetAuctionItemLink = function() return "item:3" end
assert(loadfile("SirusQuestModern/ProfessionGuide.lua"))()
local auctionWatcher = widgets[1]
auctionWatcher.scripts.OnEvent(auctionWatcher, "AUCTION_ITEM_LIST_UPDATE")
earlyAuction = false
skills[1][1] = "Неизвестно"
SirusQuestModern:OpenProfessionGuide()
local function text() for _, w in ipairs(widgets) do if rawget(w, "value") and w.value:find("Навык:", 1, true) then return w.value end end end
assert(text():find("Горное дело", 1, true) and text():find("320 / 375", 1, true))
skills[1][1] = "Алхимия"
for _, w in ipairs(widgets) do if rawget(w, "label") == "Алхимия" then w.click() end end
SirusQuestModern:OpenProfessionGuide()
assert(text():find("Алхимия", 1, true) and text():find("75 / 75", 1, true))
local guideFrame = widgets[2]
guideFrame.scroll:SetVerticalScroll(120)
local updates = guideFrame.text.textUpdates
guideFrame.scripts.OnEvent(guideFrame, "BAG_UPDATE")
assert(guideFrame.text.textUpdates == updates)
assert(guideFrame.scroll.scrollPosition == 120)
for _, w in ipairs(widgets) do if rawget(w, "label") == "Экономно" then w.click() end end
assert(guideFrame.scroll.scrollPosition == 0)
guideFrame.scroll:SetVerticalScroll(120)
for _, w in ipairs(widgets) do if rawget(w, "label") == "Горное дело" then w.click() end end
assert(guideFrame.scroll.scrollPosition == 0)
for _, w in ipairs(widgets) do if rawget(w, "label") == "Алхимия" then w.click() end end
for _, w in ipairs(widgets) do if rawget(w, "label") == "Быстро" then w.click() end end
updates = guideFrame.text.textUpdates
skills[1][2] = 76
guideFrame.scripts.OnEvent(guideFrame, "SKILL_LINES_CHANGED")
assert(guideFrame.text.textUpdates == updates + 1 and text():find("76 / 75", 1, true))
skills[1][2] = 75
guideFrame.scripts.OnEvent(guideFrame, "SKILL_LINES_CHANGED")
assert(text():find("75 / 75", 1, true) and text():find("наставника", 1, true))
assert(text():find("Пока предел не повышен, изготовление и сбор не увеличат навык", 1, true))
skills[1][2] = 49
SirusQuestModern:OpenProfessionGuide()
assert(not text():find("Пока предел не повышен, изготовление и сбор не увеличат навык", 1, true))
assert(not text():find("Следующий разряд в WotLK", 1, true))
skills[1][2] = 50
SirusQuestModern:OpenProfessionGuide()
assert(text():find("До текущего предела осталось 25", 1, true))
skills[1][2], skills[1][3] = 125, 150
SirusQuestModern:OpenProfessionGuide()
assert(text():find("Следующий разряд в WotLK", 1, true))
skills[1][2], skills[1][3] = 75, 75
SirusQuestModern:OpenProfessionGuide()
assert(text():find("Ориентир до 110", 1, true) and text():find("Малое лечебное зелье", 1, true))
assert(text():find("Подготовьтесь к этапу с 110", 1, true) and text():find("магорозы и синячника", 1, true))
for _, w in ipairs(widgets) do if rawget(w, "label") == "Все этапы" then w.click() end end
assert(text():find("Все этапы стандартного маршрута", 1, true) and text():find("435–450:", 1, true))
for _, w in ipairs(widgets) do if rawget(w, "label") == "Горное дело" then w.click() end end
assert(text():find("400–450:", 1, true) and text():find("саронит", 1, true))
for _, w in ipairs(widgets) do if rawget(w, "label") == "Все этапы" then w.click() end end
assert(not text():find("Все этапы стандартного маршрута", 1, true))
for _, w in ipairs(widgets) do if rawget(w, "label") == "Алхимия" then w.click() end end
active = "Алхимия"
SirusQuestModern:OpenProfessionGuide()
skills[1][1], activeRank, activeMaximum = "Неизвестно", 75, 150
SirusQuestModern:OpenProfessionGuide()
assert(text():find("Навык: 75 / 150", 1, true) and not text():find("Профессия не найдена", 1, true))
skills[1][1], activeRank, activeMaximum = "Алхимия", nil, nil
skills[1][2], skills[1][3] = 425, 450
SirusQuestModern:OpenProfessionGuide()
assert(text():find("Earthsiege Diamond", 1, true) and not text():find("Bloodstone, Chalcedony и Eternal Air", 1, true))
skills[1][2] = 430
SirusQuestModern:OpenProfessionGuide()
assert(text():find("Bloodstone, Chalcedony и Eternal Air", 1, true))
skills[1][2] = 435
SirusQuestModern:OpenProfessionGuide()
assert(text():find("7 Lichbloom, 3 Goldclover", 1, true) and text():find("персональный", 1, true))
for _, w in ipairs(widgets) do if rawget(w, "label") == "Экономно" then w.click() end end
assert(text():find("учитывая комиссию аукциона", 1, true))
for _, w in ipairs(widgets) do if rawget(w, "label") == "Быстро" then w.click() end end
assert(text():find("затем готовьте оранжевые обычные настои", 1, true))
skills[1][2], skills[1][3] = 75, 75
SirusQuestModern:OpenProfessionGuide()
assert(text():find("orange", 1, true) < text():find("yellow", 1, true))
assert(text():find("Сравниваются только рецепты, видимые в окне профессии", 1, true))
assert(text():find("только последняя просмотренная страница аукциона", 1, true))
assert(text():find("лоты без загруженных имен игрока или продавца исключаются", 1, true))
assert(text():find("Сбросьте поиск и фильтры", 1, true))
assert(text():find("herb 5/2", 1, true) and not text():find("grey", 1, true))
GetTradeSkillTools = function(i) if i == 3 then return "Алхимическая лаборатория", false end end
BuildColoredListString = function(name, available) if name then return (available and "|cff00ff00" or "|cffff2020") .. name .. "|r" end end
SirusQuestModern:OpenProfessionGuide()
assert(text():find("Требования: |cffff2020Алхимическая лаборатория|r", 1, true))
GetTradeSkillTools, BuildColoredListString = nil, nil
assert(text():find("Не хватает на одно изготовление: herb × 5", 1, true))
assert(text():find("Из имеющихся материалов по данным игры: 2", 1, true))
assert(text():find("Из имеющихся материалов по данным игры: 0", 1, true))
do
 local skip, restore
 for _, w in ipairs(widgets) do
  if rawget(w, "label") == "Исключить первый" then skip = w.click end
  if rawget(w, "label") == "Вернуть рецепты" then restore = w.click end
 end
 skip()
 assert(not text():find("1. orange", 1, true) and text():find("1. yellow", 1, true))
 assert(text():find("Исключено видимых рецептов: 1", 1, true))
 skip()
 assert(text():find("Все видимые подходящие рецепты исключены", 1, true))
 restore()
 assert(text():find("1. orange", 1, true) and text():find("2. yellow", 1, true))
end
do
 local stock, extended, seller, merchantPrice, merchantQuantity = 2, nil, "A", 20, 5
 UnitGUID = function() return seller end
 UnitName = function() return "Продавец " .. seller end
 skills[1][2] = 70
 GetMerchantNumItems = function() return 1 end
 GetMerchantItemLink = function() return "item:3" end
 GetMerchantItemInfo = function() return "herb", nil, merchantPrice, merchantQuantity, stock, true, extended end
 have = 0
 auctionWatcher.scripts.OnEvent(auctionWatcher, "MERCHANT_SHOW")
 SirusQuestModern.db.professionMode = "budget"
 SirusQuestModern:OpenProfessionGuide()
 assert(text():find("Недостающие материалы: примерно 0 з. 1 с. 0 м.", 1, true))
 stock, extended = -1, true
 auctionWatcher.scripts.OnEvent(auctionWatcher, "MERCHANT_UPDATE")
 assert(text():find("Недостающие материалы: примерно 0 з. 1 с. 0 м.", 1, true))
 extended = nil
 auctionWatcher.scripts.OnEvent(auctionWatcher, "MERCHANT_UPDATE")
 assert(text():find("Недостающие материалы: примерно 0 з. 0 с. 40 м.", 1, true))
 assert(text():find("По просмотренным ценам купить: herb: торговец × 50", 1, true))
 GetAuctionItemInfo = function() return "herb", nil, 5, nil, nil, nil, nil, nil, 7, nil, nil, "Other" end
 GetNumAuctionItems = function() return 1 end
 auctionWatcher.scripts.OnEvent(auctionWatcher, "AUCTION_ITEM_LIST_UPDATE")
 assert(text():find("Недостающие материалы: примерно 0 з. 0 с. 27 м.", 1, true))
 assert(text():find("По просмотренным ценам купить: herb: аукцион × 5, торговец × 45", 1, true))
 seller, merchantPrice, merchantQuantity = "B", 8, 12
 auctionWatcher.scripts.OnEvent(auctionWatcher, "MERCHANT_SHOW")
 assert(text():find("Недостающие материалы: примерно 0 з. 0 с. 8 м.", 1, true))
 assert(text():find("По просмотренным ценам купить: herb: аукцион × 5, торговец × 48, у торговцев: Продавец B × 48", 1, true))
 assert(text():find("Лоты аукциона (цена за лот): herb: 5 шт. за 0 з. 0 с. 7 м.", 1, true))
 merchantPrice = 100
 auctionWatcher.scripts.OnEvent(auctionWatcher, "MERCHANT_UPDATE")
 assert(text():find("Недостающие материалы: примерно 0 з. 0 с. 27 м.", 1, true))
 assert(text():find("По просмотренным ценам купить: herb: аукцион × 5, торговец × 45, у торговцев: Продавец A × 45", 1, true))
 for _, w in ipairs(widgets) do if rawget(w, "label") == "Сбросить цены" then w.click() end end
 assert(text():find("Стоимость недостающих материалов неизвестна", 1, true))
 skills[1][2] = 75
 UnitGUID, UnitName = nil, function() return "Player" end
 GetMerchantNumItems, GetMerchantItemLink, GetMerchantItemInfo = nil, nil, nil
 GetAuctionItemInfo = function() return "herb", nil, 10, nil, nil, nil, nil, nil, 100, nil, nil, "Other" end
 auctionWatcher.scripts.OnEvent(auctionWatcher, "AUCTION_ITEM_LIST_UPDATE")
 have, SirusQuestModern.db.professionMode = 5, "fast"
 SirusQuestModern:OpenProfessionGuide()
end
do
 local savedNum = GetNumTradeSkills
 GetNumTradeSkills = function() return 0 end
 SirusQuestModern:OpenProfessionGuide()
 assert(text():find("Быстрого старта", 1, true) and text():find("рецепты автоматически не изучаются", 1, true))
 assert(text():find("Сбросьте фильтры", 1, true))
 GetNumTradeSkills = savedNum
end
do
 GetTradeSkillItemLink = function(i) return i == 3 and "item:123" end
 GetTradeSkillNumMade = function() return 1, 3 end
 GetItemInfo = function() return nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, 125 end
 SirusQuestModern:OpenProfessionGuide()
 assert(text():find("Продажа результата торговцу за одно изготовление: 0 з. 1 с. 25 м. – 0 з. 3 с. 75 м.", 1, true))
 assert(text():find("в сортировке не учтена", 1, true))
 GetItemInfo = function() end
 SirusQuestModern:OpenProfessionGuide()
 assert(not text():find("Продажа результата торговцу", 1, true))
 GetTradeSkillItemLink, GetTradeSkillNumMade, GetItemInfo = nil, nil, nil
end
for _, w in ipairs(widgets) do if rawget(w, "label") == "Экономно" then w.click() end end
assert(SirusQuestModern.db.professionMode == "budget")
assert(text():find("yellow", 1, true) < text():find("orange", 1, true))
do
 local savedNum, savedInfo, savedReagents = GetNumTradeSkills, GetTradeSkillInfo, GetTradeSkillReagentInfo
 GetNumTradeSkills = function() return 4 end
 GetTradeSkillInfo = function(i) return ({"green one", "green two", "green three", "orange comparison"})[i], i == 4 and "optimal" or "easy", i == 4 and 0 or 1 end
 GetTradeSkillReagentInfo = function(i) return "herb", nil, 1, i == 4 and 0 or 1 end
 SirusQuestModern:OpenProfessionGuide()
 assert(text():find("4. orange comparison", 1, true) and text():find("Для сравнения также показан", 1, true))
 GetTradeSkillCooldown = function(i) if i == 4 then return 60 end end
 SirusQuestModern:OpenProfessionGuide()
 assert(not text():find("4. orange comparison", 1, true))
 GetTradeSkillCooldown = nil
 GetNumTradeSkills, GetTradeSkillInfo, GetTradeSkillReagentInfo = savedNum, savedInfo, savedReagents
end
have = 0
SirusQuestModern:OpenProfessionGuide()
assert(text():find("Недостающие материалы: примерно 0 з. 1 с. 0 м.", 1, true))
GetNumAuctionItems = function() return 1 end
GetAuctionItemInfo = function() return "herb", nil, 1, nil, nil, nil, nil, nil, 0 end
auctionWatcher.scripts.OnEvent(auctionWatcher, "AUCTION_ITEM_LIST_UPDATE")
assert(text():find("не хватает лотов или цен", 1, true))
-- 3.3.5 returns buyout ninth and bid tenth; own lots cannot be bought.
UnitName = function() return "Player" end
GetNumAuctionItems = function() return 2 end
GetAuctionItemInfo = function(_, i)
 return "herb", nil, 10, nil, nil, nil, nil, nil, i == 1 and 1 or 100, 2, nil, i == 1 and "Player" or "Other"
end
auctionWatcher.scripts.OnEvent(auctionWatcher, "AUCTION_ITEM_LIST_UPDATE")
assert(text():find("Недостающие материалы: примерно 0 з. 1 с. 0 м.", 1, true))
GetAuctionItemInfo = function(_, i)
 return "herb", nil, 10, nil, nil, nil, nil, nil, i == 1 and 1 or 100, 2, nil, i == 2 and "Other" or nil
end
auctionWatcher.scripts.OnEvent(auctionWatcher, "AUCTION_ITEM_LIST_UPDATE")
assert(text():find("Недостающие материалы: примерно 0 з. 1 с. 0 м.", 1, true))
UnitName = nil
auctionWatcher.scripts.OnEvent(auctionWatcher, "AUCTION_ITEM_LIST_UPDATE")
assert(text():find("Стоимость недостающих материалов неизвестна", 1, true))
UnitName = function() return "Player" end
GetNumAuctionItems = function() return 1 end
GetAuctionItemInfo = function() return "herb", nil, 1, nil, nil, nil, nil, nil, 0 end
auctionWatcher.scripts.OnEvent(auctionWatcher, "AUCTION_ITEM_LIST_UPDATE")
local auctionCount, orangePrice = 1, 1
GetNumAuctionItems = function() return auctionCount end
GetAuctionItemInfo = function(_, i) return "herb", nil, 10, nil, nil, nil, nil, nil, i == 1 and 1000 or orangePrice, nil, nil, "Other" end
GetAuctionItemLink = function(_, i) return "item:" .. (i + 1) end
auctionWatcher.scripts.OnEvent(auctionWatcher, "AUCTION_ITEM_LIST_UPDATE")
assert(text():find("yellow", 1, true) < text():find("orange", 1, true))
assert(text():find("Недостающие материалы: примерно", 1, true))
assert(text():find("Стоимость недостающих материалов неизвестна", 1, true))
assert(text():find("могут оказаться дешевле", 1, true))
auctionCount = 2
auctionWatcher.scripts.OnEvent(auctionWatcher, "AUCTION_ITEM_LIST_UPDATE")
assert(text():find("orange", 1, true) < text():find("yellow", 1, true))
assert(text():find("по последним просмотренным ценам торговцев", 1, true))
assert(text():find("Недостающие материалы: примерно", 1, true))
orangePrice = 2000
auctionWatcher.scripts.OnEvent(auctionWatcher, "AUCTION_ITEM_LIST_UPDATE")
assert(text():find("yellow", 1, true) < text():find("orange", 1, true))
orangePrice = 0
auctionWatcher.scripts.OnEvent(auctionWatcher, "AUCTION_ITEM_LIST_UPDATE")
assert(text():find("Стоимость недостающих материалов неизвестна", 1, true))
GetNumAuctionItems = function() return 3 end
GetAuctionItemLink = function() return "item:3" end
GetAuctionItemInfo = function(_, i)
 local lots = {{6, 8}, {5, 7}, {10, 30}}
 return "herb", nil, lots[i][1], nil, nil, nil, nil, nil, lots[i][2], nil, nil, "Other"
end
auctionWatcher.scripts.OnEvent(auctionWatcher, "AUCTION_ITEM_LIST_UPDATE")
assert(text():find("Недостающие материалы: примерно 0 з. 0 с. 15 м.", 1, true))
have = 35
skills[1][2] = 70
SirusQuestModern:OpenProfessionGuide()
assert(text():find("Недостающие материалы: примерно 0 з. 0 с. 0 м.", 1, true))
assert(text():find("Стоимость замены всех материалов: примерно 0 з. 0 с. 15 м.", 1, true))
assert(text():find("На партию из 5 изготовлений: докупить herb × 15. Стоимость по просмотренным ценам: примерно 0 з. 0 с. 37 м.", 1, true))
GetMoney = function() return 12 end
guideFrame.scripts.OnEvent(guideFrame, "PLAYER_MONEY")
assert(text():find("На покупку не хватает примерно 0 з. 0 с. 25 м.", 1, true))
GetMoney = function() return 37 end
guideFrame.scripts.OnEvent(guideFrame, "PLAYER_MONEY")
assert(not text():find("На покупку не хватает примерно", 1, true))
GetMoney = nil
assert(text():find("По просмотренным ценам купить: herb: аукцион × 15", 1, true))
assert(text():find("Лоты аукциона (цена за лот): herb: 10 шт. за 0 з. 0 с. 30 м.; 5 шт. за 0 з. 0 с. 7 м.", 1, true))
assert(text():find("Изготовления не гарантируют столько же очков навыка", 1, true))
have = 38
SirusQuestModern:OpenProfessionGuide()
assert(text():find("докупить herb × 12", 1, true))
assert(text():find("По просмотренным ценам купить: herb: аукцион × 15", 1, true))
have = 9
skills[1][2] = 74
SirusQuestModern.db.professionMode = "fast"
SirusQuestModern:OpenProfessionGuide()
assert(text():find("На партию из 1 изготовления: докупить herb × 1.", 1, true))
assert(text():find("Недостающие материалы: примерно", 1, true))
assert(text():find("Стоимость замены всех материалов: примерно", 1, true))
assert(text():find("Для сравнения показаны расходы на одно изготовление", 1, true))
skills[1][2], skills[1][3], have = 108, 150, 0
SirusQuestModern:OpenProfessionGuide()
assert(text():find("На партию из 2 изготовления: докупить herb × 20.", 1, true))
skills[1][3] = 75
SirusQuestModern.db.professionMode = "budget"
skills[1][2] = 75
SirusQuestModern:OpenProfessionGuide()
assert(text():find("включая те, что уже есть", 1, true))
have = 0
GetNumAuctionItems = function() return 1 end
auctionWatcher.scripts.OnEvent(auctionWatcher, "AUCTION_ITEM_LIST_UPDATE")
assert(text():find("Стоимость недостающих материалов неизвестна", 1, true))
assert(text():find("Стоимость замены всех материалов неизвестна", 1, true))
local reagentInfo = GetTradeSkillReagentInfo
GetTradeSkillReagentInfo = function(i) if i == 2 then return nil end return reagentInfo(i) end
SirusQuestModern:OpenProfessionGuide()
assert(text():find("Данные о материале не загружены", 1, true))
assert(text():find("Стоимость недостающих материалов неизвестна", 1, true))
assert(not text():find("Недостающие материалы: примерно", 1, true))
GetTradeSkillReagentInfo = function(i) return "herb", nil, i == 3 and 10 or 2, 7 end
SirusQuestModern:OpenProfessionGuide()
assert(text():find("herb 7/2", 1, true) and text():find("herb 7/10", 1, true))
GetTradeSkillReagentInfo = reagentInfo
local itemCount = GetItemCount
GetItemCount = nil
SirusQuestModern:OpenProfessionGuide()
assert(text():find("herb ?/2", 1, true) and text():find("Стоимость недостающих материалов неизвестна", 1, true))
assert(text():find("Количество некоторых материалов неизвестно", 1, true))
GetItemCount = itemCount
local numReagents = GetTradeSkillNumReagents
GetTradeSkillNumReagents = function() return nil end
SirusQuestModern:OpenProfessionGuide()
assert(text():find("Данные о материалах не загружены", 1, true) and text():find("Стоимость недостающих материалов неизвестна", 1, true))
GetTradeSkillNumReagents = numReagents
do
 local savedNum, savedInfo, savedReagent, savedLink = GetNumTradeSkills, GetTradeSkillInfo, GetTradeSkillReagentInfo, GetTradeSkillReagentItemLink
 local savedAuctionInfo, savedAuctionLink, savedAuctionCount = GetAuctionItemInfo, GetAuctionItemLink, GetNumAuctionItems
 GetNumTradeSkills = function() return 2 end
 GetTradeSkillInfo = function(i) return i == 1 and "A expensive" or "B cheap", "optimal", 0 end
 GetTradeSkillReagentInfo = function() return "material", nil, 1, 0 end
 GetTradeSkillReagentItemLink = function(i) return "item:" .. (200 + i) end
 GetNumAuctionItems = function() return 2 end
 GetAuctionItemLink = function(_, i) return "item:" .. (200 + i) end
 GetAuctionItemInfo = function(_, i) return "material", nil, 1, nil, nil, nil, nil, nil, i == 1 and 1000 or 10, nil, nil, "Other" end
 GetTradeSkillItemLink = function(i) return "item:" .. (300 + i) end
 GetTradeSkillNumMade = function() return 1, 1 end
 GetItemInfo = function(link) return nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, link == "item:301" and 1200 or 0 end
 auctionWatcher.scripts.OnEvent(auctionWatcher, "AUCTION_ITEM_LIST_UPDATE")
 assert(text():find("A expensive", 1, true) < text():find("B cheap", 1, true))
 assert(text():find("минимальная выручка учтена в сортировке", 1, true))
 assert(text():find("Замена материалов за вычетом минимальной выручки: возврат 0 з. 2 с. 0 м.", 1, true))
 assert(text():find("Замена материалов за вычетом минимальной выручки: расход 0 з. 0 с. 10 м.", 1, true))
 GetTradeSkillReagentInfo = function() return "material", nil, 1, 1 end
 GetItemInfo = function(link) return nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, link == "item:301" and 500 or 0 end
 SirusQuestModern:OpenProfessionGuide()
 assert(text():find("B cheap", 1, true) < text():find("A expensive", 1, true))
 assert(text():find("учитывается ценность имеющихся запасов", 1, true))
 GetTradeSkillReagentInfo = function() return "material", nil, 1, 0 end
 GetItemInfo = function(link) if link == "item:301" then return nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, 1200 end end
 SirusQuestModern:OpenProfessionGuide()
 assert(text():find("B cheap", 1, true) < text():find("A expensive", 1, true))
 assert(text():find("в сортировке не учтена", 1, true))
 GetNumTradeSkills, GetTradeSkillInfo, GetTradeSkillReagentInfo, GetTradeSkillReagentItemLink = savedNum, savedInfo, savedReagent, savedLink
 GetAuctionItemInfo, GetAuctionItemLink, GetNumAuctionItems = savedAuctionInfo, savedAuctionLink, savedAuctionCount
 GetTradeSkillItemLink, GetTradeSkillNumMade, GetItemInfo = nil, nil, nil
end
for _, w in ipairs(widgets) do if rawget(w, "label") == "Быстро" then w.click() end end
assert(text():find("orange", 1, true) < text():find("yellow", 1, true))
do
 local savedInfo, savedLink = GetTradeSkillInfo, GetTradeSkillReagentItemLink
 local savedAuctionInfo, savedAuctionLink, savedAuctionCount = GetAuctionItemInfo, GetAuctionItemLink, GetNumAuctionItems
 GetTradeSkillInfo = function(i) return ({"A expensive", "B cheap", "C unknown"})[i], "optimal", 1 end
 GetTradeSkillReagentItemLink = function(i) return "item:" .. (100 + i) end
 GetTradeSkillReagentInfo = function() return "material", nil, 1, 1 end
 GetNumAuctionItems = function() return 2 end
 GetAuctionItemLink = function(_, i) return "item:" .. (100 + i) end
 GetAuctionItemInfo = function(_, i) return "material", nil, 1, nil, nil, nil, nil, nil, i == 1 and 1000 or 10, nil, nil, "Other" end
 auctionWatcher.scripts.OnEvent(auctionWatcher, "AUCTION_ITEM_LIST_UPDATE")
 assert(text():find("A expensive", 1, true) < text():find("B cheap", 1, true))
 for _, w in ipairs(widgets) do if rawget(w, "label") == "Экономно" then w.click() end end
 assert(text():find("B cheap", 1, true) < text():find("A expensive", 1, true))
 assert(text():find("A expensive", 1, true) < text():find("C unknown", 1, true))
 assert(text():find("При равной стоимости недостающих материалов", 1, true))
 for _, w in ipairs(widgets) do if rawget(w, "label") == "Сбросить цены" then w.click() end end
 assert(text():find("Стоимость замены всех материалов неизвестна", 1, true))
 assert(SirusQuestModern.db.professionMode == "budget")
 auctionWatcher.scripts.OnEvent(auctionWatcher, "AUCTION_ITEM_LIST_UPDATE")
 assert(text():find("B cheap", 1, true) < text():find("A expensive", 1, true))
 GetTradeSkillInfo, GetTradeSkillReagentItemLink, GetTradeSkillReagentInfo = savedInfo, savedLink, reagentInfo
 GetAuctionItemInfo, GetAuctionItemLink, GetNumAuctionItems = savedAuctionInfo, savedAuctionLink, savedAuctionCount
 for _, w in ipairs(widgets) do if rawget(w, "label") == "Быстро" then w.click() end end
end
local originalTradeSkillInfo = GetTradeSkillInfo
GetTradeSkillInfo = function(i)
 local d = {{"a-orange", "optimal", 0}, {"yellow", "medium", 4}, {"z-orange", "optimal", 1}}
 return d[i][1], d[i][2], d[i][3]
end
SirusQuestModern:OpenProfessionGuide()
assert(text():find("z-orange", 1, true) < text():find("a-orange", 1, true))
assert(text():find("a-orange", 1, true) < text():find("yellow", 1, true))
GetTradeSkillInfo = originalTradeSkillInfo
GetTradeSkillCooldown = function(i) if i == 3 then return 121 end end
SirusQuestModern:OpenProfessionGuide()
assert(text():find("yellow", 1, true) < text():find("orange", 1, true) and text():find("примерно 3 мин.", 1, true))
for _, w in ipairs(widgets) do if rawget(w, "label") == "Экономно" then w.click() end end
assert(text():find("yellow", 1, true) < text():find("orange", 1, true))
GetTradeSkillCooldown = nil
for _, w in ipairs(widgets) do if rawget(w, "label") == "Быстро" then w.click() end end
for _, w in ipairs(widgets) do if rawget(w, "label") == "Горное дело" then w.click() end end
assert(text():find("Полуостров Адского Пламени", 1, true))
assert(text():find("кирку в сумке", 1, true) and text():find("поиск минералов", 1, true))
assert(text():find("Затем, примерно с 325", 1, true) and text():find("Зангартопь", 1, true))
assert(text():find("до навыка 325", 1, true) and text():find("руда оскверненного железа", 1, true))
for _, w in ipairs(widgets) do if rawget(w, "label") == "Экономно" then w.click() end end
assert(text():find("добывайте руду сами", 1, true) and not text():find("до навыка 325", 1, true))
for _, w in ipairs(widgets) do if rawget(w, "label") == "Быстро" then w.click() end end
for _, case in ipairs({
    {230, "до навыка 250", "плавка изучается с 230"},
    {249, "до навыка 250", "Плавка тория изучается с 250"},
    {250, "до навыка 290", "плавьте ториевую руду"},
    {289, "до навыка 290", "плавьте ториевую руду"},
    {290, "до навыка 300", "добывайте торий"},
    {299, "до навыка 300", "добывайте торий"},
    {300, "до навыка 325", "руда оскверненного железа"},
    {324, "до навыка 325", "руда оскверненного железа"},
    {325, "до навыка 340", "адамантитовая руда"},
    {339, "до навыка 340", "адамантитовая руда"},
    {340, "до навыка 350", "добывайте адамантитовые залежи"},
    {349, "до навыка 350", "добывайте адамантитовые залежи"},
    {350, "до навыка 375", "плавку кобальта"},
    {374, "до навыка 375", "оскверненной стали"},
}) do
    skills[2][2] = case[1]
    SirusQuestModern:OpenProfessionGuide()
    assert(text():find(case[2], 1, true) and text():find(case[3], 1, true))
end
skills[2][2] = 375
SirusQuestModern:OpenProfessionGuide()
assert(text():find("богатый — с 375", 1, true) and not text():find("до навыка 375", 1, true))
skills[2][2] = 400
SirusQuestModern:OpenProfessionGuide()
assert(text():find("богатый — с 425", 1, true) and text():find("титановая жила — с 450", 1, true))
skills[#skills + 1] = {"Травничество", 350, 450}
for _, w in ipairs(widgets) do if rawget(w, "label") == "Травничество" then w.click() end end
assert(text():find("включите поиск трав", 1, true))
assert(text():find("тигровую лилию — с 375", 1, true))
skills[#skills][2] = 400
SirusQuestModern:OpenProfessionGuide()
assert(text():find("Язык аспида доступен с 400", 1, true))
skills[#skills][2] = 325
SirusQuestModern:OpenProfessionGuide()
assert(text():find("терошишку у деревьев", 1, true))
skills[#skills][2] = 425
SirusQuestModern:OpenProfessionGuide()
assert(text():find("С 425 можно перейти", 1, true) and text():find("ледошип доступен с 435", 1, true))
skills[#skills][2] = 435
SirusQuestModern:OpenProfessionGuide()
assert(text():find("личецвет (Lichbloom, с 425)", 1, true) and text():find("ледошип (Icethorn, с 435)", 1, true))
assert(not text():find("С 425 можно перейти", 1, true))
skills[#skills][2] = 50
SirusQuestModern:OpenProfessionGuide()
assert(text():find("с 15 собирайте землистый корень", 1, true) and text():find("с 50 ищите магорозу", 1, true))
skills[#skills][2] = 115
SirusQuestModern:OpenProfessionGuide()
assert(text():find("королевскую кровь собирайте с 125", 1, true) and text():find("живокорень с 150", 1, true))
skills[#skills][2] = 170
SirusQuestModern:OpenProfessionGuide()
assert(text():find("кадгаров ус собирайте с 185", 1, true))
skills[#skills][2] = 350
SirusQuestModern:OpenProfessionGuide()
for _, w in ipairs(widgets) do if rawget(w, "label") == "Экономно" then w.click() end end
assert(text():find("по пути выполнения заданий", 1, true))
for _, w in ipairs(widgets) do if rawget(w, "label") == "Быстро" then w.click() end end
for _, w in ipairs(widgets) do if rawget(w, "label") == "Кулинария" then w.click() end end
local absent = false
for _, w in ipairs(widgets) do if rawget(w, "value") and w.value:find("не найдена", 1, true) then absent = true end end
assert(absent)
for _, w in ipairs(widgets) do if rawget(w, "label") == "Первая помощь" then w.click() end end
local preview = false
for _, w in ipairs(widgets) do if rawget(w, "value") and w.value:find("Льняные бинты", 1, true) and w.value:find("не найдена", 1, true) then preview = true end end
assert(preview)
skills[#skills + 1] = {"Первая помощь", 274, 300}
SirusQuestModern:OpenProfessionGuide()
assert(not text():find("Aresella", 1, true))
skills[#skills][2] = 275
SirusQuestModern:OpenProfessionGuide()
assert(text():find("Aresella", 1, true) and text():find("Burko", 1, true))
skills[#skills][2] = 300
SirusQuestModern:OpenProfessionGuide()
assert(text():find("Aresella", 1, true))
skills[#skills][2], skills[#skills][3] = 350, 375
SirusQuestModern:OpenProfessionGuide()
assert(text():find("Olisarra the Kind", 1, true) and text():find("Brynna Wilson", 1, true))
skills[#skills][2], skills[#skills][3] = 399, 450
SirusQuestModern:OpenProfessionGuide()
assert(text():find("Frostweave Bandage", 1, true) and text():find("Зул'Драке", 1, true))
assert(text():find("Rageclaw Primalist", 1, true) and text():find("Drakuru Berserker", 1, true))
assert(text():find("боссов подземелий Нордскола", 1, true))
assert(text():find("изучить его можно с 400", 1, true) and text():find("160–200", 1, true))
for _, w in ipairs(widgets) do if rawget(w, "label") == "Экономно" then w.click() end end
assert(text():find("добывайте ткань и руководство одновременно", 1, true))
for _, w in ipairs(widgets) do if rawget(w, "label") == "Быстро" then w.click() end end
assert(text():find("ткань докупите на аукционе", 1, true))
skills[#skills][2] = 400
SirusQuestModern:OpenProfessionGuide()
assert(text():find("Heavy Frostweave Bandage", 1, true))
assert(text():find("боссов подземелий Нордскола", 1, true))
skills[#skills + 1] = {"Портняжное дело", 440, 450}
for _, w in ipairs(widgets) do if rawget(w, "label") == "Портняжное дело" then w.click() end end
assert(text():find("до 450", 1, true) and text():find("Frostweave Bag", 1, true))
skills[#skills + 1] = {"Инженерное дело", 299, 450}
for _, w in ipairs(widgets) do if rawget(w, "label") == "Инженерное дело" then w.click() end end
assert(text():find("Thorium Shells", 1, true))
skills[#skills][2] = 160
SirusQuestModern:OpenProfessionGuide()
assert(text():find("сохраните 5", 1, true) and text():find("гоблинскую специализацию", 1, true))
skills[#skills][2] = 175
SirusQuestModern:OpenProfessionGuide()
assert(text():find("до инструмента на 195", 1, true) and text():find("6 мифриловых трубок", 1, true))
skills[#skills][2] = 300
SirusQuestModern:OpenProfessionGuide()
assert(text():find("Fel Iron Bolts", 1, true) and text():find("сохраните", 1, true))
assert(text():find("80 единиц стихийного взрывчатого вещества", 1, true) and text():find("дает 4 единицы", 1, true))
skills[#skills][2] = 350
SirusQuestModern:OpenProfessionGuide()
assert(text():find("24 устройства", 1, true) and text():find("выход винтов непостоянен", 1, true))
skills[#skills][2] = 435
SirusQuestModern:OpenProfessionGuide()
assert(text():find("30 гномских", 1, true) and text():find("с 445 рецепт зеленый", 1, true) and text():find("Быстро: сравните", 1, true))
for _, w in ipairs(widgets) do if rawget(w, "label") == "Экономно" then w.click() end end
assert(text():find("покупайте материалы частями", 1, true))
for _, w in ipairs(widgets) do if rawget(w, "label") == "Быстро" then w.click() end end
skills[#skills + 1] = {"Ювелирное дело", 425, 450}
for _, w in ipairs(widgets) do if rawget(w, "label") == "Ювелирное дело" then w.click() end end
assert(text():find("Frozen Orb, Chalcedony, Shadow Crystal и Dark Jade", 1, true) and text():find("20 часов", 1, true))
assert(text():find("Быстро: продолжайте огранять", 1, true))
for _, w in ipairs(widgets) do if rawget(w, "label") == "Экономно" then w.click() end end
assert(text():find("делайте призму по мере восстановления", 1, true))
skills[#skills][2] = 450
SirusQuestModern:OpenProfessionGuide()
assert(not text():find("Восстановление — 20 часов", 1, true))
table.remove(skills)
for _, w in ipairs(widgets) do if rawget(w, "label") == "Быстро" then w.click() end end
skills[#skills + 1] = {"Начертание", 430, 450}
for _, w in ipairs(widgets) do if rawget(w, "label") == "Начертание" then w.click() end end
assert(text():find("исследование начертания Нордскола", 1, true) and text():find("Для скорости", 1, true))
assert(text():find("около 90 морских чернил", 1, true) and text():find("Ледяной пигмент", 1, true))
assert(text():find("заранее купите недостающие чернила", 1, true))
assert(text():find("восстановление около 20 часов", 1, true))
assert(text():find("пока исследование восстанавливается", 1, true))
for _, w in ipairs(widgets) do if rawget(w, "label") == "Экономно" then w.click() end end
assert(text():find("сравните стоимость трав, пигментов и готовых чернил", 1, true))
assert(text():find("проводите доступное исследование", 1, true))
skills[#skills][2] = 429
SirusQuestModern:OpenProfessionGuide()
assert(text():find("1 морские чернила и 2 прочных пергамента", 1, true))
assert(not text():find("восстановление около 20 часов", 1, true))
skills[#skills][2] = 399
SirusQuestModern:OpenProfessionGuide()
assert(not text():find("1 морские чернила и 2 прочных пергамента", 1, true))
skills[#skills][2] = 450
SirusQuestModern:OpenProfessionGuide()
assert(not text():find("восстановление около 20 часов", 1, true))
skills[#skills][2] = 349
SirusQuestModern:OpenProfessionGuide()
assert(not text():find("около 90 морских чернил", 1, true))
assert(text():find("по 5 трав одного вида", 1, true))
for _, w in ipairs(widgets) do if rawget(w, "label") == "Быстро" then w.click() end end
skills[#skills + 1] = {"Наложение чар", 299, 450}
for _, w in ipairs(widgets) do if rawget(w, "label") == "Наложение чар" then w.click() end end
assert(text():find("Runed Arcanite Rod", 1, true))
skills[#skills][2] = 445
SirusQuestModern:OpenProfessionGuide()
assert(text():find("Abyssal Shatter", 1, true) and text():find("с 447 рецепт зеленый", 1, true))
skills[#skills + 1] = {"Кожевничество", 325, 450}
for _, w in ipairs(widgets) do if rawget(w, "label") == "Кожевничество" then w.click() end end
assert(text():find("Heavy Knothide Leather", 1, true))
skills[#skills][2] = 440
SirusQuestModern:OpenProfessionGuide()
assert(text():find("Trollwoven Girdle", 1, true))
assert(text():find("100 тяжелых борейских кож", 1, true) and text():find("2 арктических меха", 1, true))
assert(text():find("Быстро: заранее приобретите рецепт", 1, true))
skills[#skills][2] = 435
SirusQuestModern:OpenProfessionGuide()
assert(text():find("около 10 арктических мехов", 1, true))
for _, w in ipairs(widgets) do if rawget(w, "label") == "Экономно" then w.click() end end
assert(text():find("сравните цену меха с обменом", 1, true))
for _, w in ipairs(widgets) do if rawget(w, "label") == "Быстро" then w.click() end end
skills[#skills + 1] = {"Кулинария", 350, 450}
for _, w in ipairs(widgets) do if rawget(w, "label") == "Кулинария" then w.click() end end
assert(text():find("Northern Stew", 1, true))
skills[#skills][2] = 400
SirusQuestModern:OpenProfessionGuide()
assert(text():find("Northern Spices", 1, true))
assert(text():find("fishing-and-cooking-leveling-guide-wotlk-classic", 1, true))
assert(text():find("за 3 кулинарных знака", 1, true) and text():find("купите пряности", 1, true))
for _, w in ipairs(widgets) do if rawget(w, "label") == "Экономно" then w.click() end end
assert(text():find("сравните цены мяса и рыбы", 1, true))
for _, w in ipairs(widgets) do if rawget(w, "label") == "Быстро" then w.click() end end
skills[#skills + 1] = {"Ювелирное дело", 324, 450}
for _, w in ipairs(widgets) do if rawget(w, "label") == "Ювелирное дело" then w.click() end end
assert(text():find("Glinting Flame Spessarite", 1, true))
skills[#skills][2] = 300
SirusQuestModern:OpenProfessionGuide()
assert(not text():find("Prismatic Black Diamond", 1, true))
for _, w in ipairs(widgets) do if rawget(w, "label") == "Экономно" then w.click() end end
assert(text():find("Prismatic Black Diamond", 1, true) and text():find("становится серым на 320", 1, true))
skills[#skills][2] = 319
SirusQuestModern:OpenProfessionGuide()
assert(text():find("Prismatic Black Diamond", 1, true))
skills[#skills][2] = 320
SirusQuestModern:OpenProfessionGuide()
assert(not text():find("Prismatic Black Diamond", 1, true))
skills[#skills][2] = 299
SirusQuestModern:OpenProfessionGuide()
assert(not text():find("Prismatic Black Diamond", 1, true))
for _, w in ipairs(widgets) do if rawget(w, "label") == "Быстро" then w.click() end end
skills[#skills][2] = 325
SirusQuestModern:OpenProfessionGuide()
assert(text():find("48 Adamantite Powder", 1, true) and text():find("12 Adamantite Bar", 1, true))
skills[#skills][2] = 334
SirusQuestModern:OpenProfessionGuide()
assert(text():find("48 Adamantite Powder", 1, true))
skills[#skills][2] = 335
SirusQuestModern:OpenProfessionGuide()
assert(not text():find("48 Adamantite Powder", 1, true))
for _, case in ipairs({{1, "около 55 Delicate Copper Wire"}, {50, "около 50 оправ"}, {150, "около 71"}, {225, "около 56"}}) do
    skills[#skills][2] = case[1]
    SirusQuestModern:OpenProfessionGuide()
    assert(text():find(case[2], 1, true))
end
skills[#skills][2] = 440
SirusQuestModern:OpenProfessionGuide()
assert(text():find("Icy Prism", 1, true) and text():find("20 часов", 1, true) and text():find("содержимое случайно", 1, true))
skills[#skills + 1] = {"Снятие шкур", 329, 450}
for _, w in ipairs(widgets) do if rawget(w, "label") == "Снятие шкур" then w.click() end end
assert(text():find("Зет'Гора", 1, true) and text():find("Быстро:", 1, true))
skills[#skills][2] = 330
SirusQuestModern:OpenProfessionGuide()
assert(text():find("Награнд", 1, true))
for _, w in ipairs(widgets) do if rawget(w, "label") == "Экономно" then w.click() end end
assert(text():find("совмещайте сбор", 1, true))
skills[#skills + 1] = {"Рыбная ловля", 274, 300}
for _, w in ipairs(widgets) do if rawget(w, "label") == "Рыбная ловля" then w.click() end end
assert(not text():find("Juno Dufrain", 1, true))
skills[#skills][2] = 275
SirusQuestModern:OpenProfessionGuide()
assert(text():find("Juno Dufrain", 1, true))
skills[#skills][2] = 300
SirusQuestModern:OpenProfessionGuide()
assert(text():find("Juno Dufrain", 1, true))
skills[#skills][2], skills[#skills][3] = 350, 375
SirusQuestModern:OpenProfessionGuide()
assert(text():find("Следующий разряд рыболовства: Marcia Chase", 1, true))
skills[#skills][3] = 450
SirusQuestModern:OpenProfessionGuide()
assert(not text():find("Следующий разряд рыболовства: Marcia Chase", 1, true))
assert(text():find("Озере Ледяных Оков", 1, true) and text():find("Экономно:", 1, true))
assert(text():find("fishing-and-cooking-leveling-guide-wotlk-classic", 1, true))
assert(text():find("С 350 проверьте обучение следующему разряду", 1, true))
assert(text():find("в любом доступном водоеме", 1, true))
skills[#skills][2] = 300
SirusQuestModern:OpenProfessionGuide()
assert(text():find("следующий разряд в WotLK доступен с навыка 350", 1, true))
skills[#skills][2] = 75
SirusQuestModern:OpenProfessionGuide()
assert(text():find("Raw Brilliant Smallfish", 1, true) and text():find("Raw Bristle Whisker Catfish", 1, true))
skills[#skills][2] = 350
SirusQuestModern:OpenProfessionGuide()
for _, w in ipairs(widgets) do if rawget(w, "label") == "Быстро" then w.click() end end
assert(text():find("не ускоряет повышение навыка", 1, true))
skills[#skills][2], skills[#skills][3] = 450, 525
SirusQuestModern:OpenProfessionGuide()
assert(text():find("маршрут 3.3.5 заканчивается на 450", 1, true))
assert(text():find("открытом тестировании Sirus Reborn", 1, true))
assert(text():find("Фельярд: ищите новую рыбу", 1, true))
assert(text():find("острове Копий", 1, true) and text():find("Старый должок", 1, true) and text():find("На ОБТ", 1, true))
assert(text():find("Быстро: выбирайте доступные источники", 1, true))
for _, w in ipairs(widgets) do if rawget(w, "label") == "Экономно" then w.click() end end
assert(text():find("Экономно: совмещайте сбор с заданиями Фельярда", 1, true))
for _, w in ipairs(widgets) do if rawget(w, "label") == "Быстро" then w.click() end end
assert(text():find("forum.sirus.org/resources/categories/professii.7/", 1, true))
assert(not text():find("Текущий этап:", 1, true))
skills[#skills][2] = 525
SirusQuestModern:OpenProfessionGuide()
assert(text():find("Достигнут текущий предел профессии: 525", 1, true))
assert(not text():find("Фельярд: ищите новую рыбу", 1, true))
skills[#skills][2] = 450
skills[#skills][3] = 450
SirusQuestModern:OpenProfessionGuide()
assert(text():find("Достигнут стандартный предел", 1, true))
local cooking
for _, skill in ipairs(skills) do if skill[1] == "Кулинария" then cooking = skill end end
cooking[2] = 424
for _, w in ipairs(widgets) do if rawget(w, "label") == "Кулинария" then w.click() end end
assert(text():find("Ориентир до 425", 1, true))
assert(not text():find("После 425 сравните", 1, true))
cooking[2] = 425
SirusQuestModern:OpenProfessionGuide()
assert(text():find("Ориентир до 450", 1, true))
assert(text():find("Small Feast", 1, true) and text():find("После 425 сравните", 1, true))
assert(text():find("425–434", 1, true) and text():find("435–454", 1, true))
assert(text():find("2 Rhino Meat", 1, true) and text():find("2 Rockfin Grouper", 1, true))
cooking[2] = 350
SirusQuestModern:OpenProfessionGuide()
assert(text():find("4 Chilled Meat", 1, true))
for _, case in ipairs({
    {"Горное дело", "обсидиановая и элементиевая руда"},
    {"Травничество", "вуаль Азшары, пепельник"},
    {"Снятие шкур", "новые шкуры и чешую"},
}) do
    local existing
    for _, skill in ipairs(skills) do if skill[1] == case[1] then existing = skill end end
    if existing then existing[1] = "hidden test skill" end
    skills[#skills + 1] = {case[1], 450, 525}
    for _, w in ipairs(widgets) do if rawget(w, "label") == case[1] then w.click() end end
    assert(text():find(case[2], 1, true))
    skills[#skills] = nil
    if existing then existing[1] = case[1] end
end
do
    local oldRank, oldMaximum, oldActive = skills[1][2], skills[1][3], active
    skills[1][2], skills[1][3], active = 475, 525, "Алхимия"
    for _, w in ipairs(widgets) do if rawget(w, "label") == "Алхимия" then w.click() end end
    for _, w in ipairs(widgets) do if rawget(w, "label") == "Быстро" then w.click() end end
    assert(text():find("До текущего предела осталось 50 очков", 1, true))
    assert(text():find("в том числе выше 450", 1, true))
    assert(text():find("Кель'Данасе и Тол'Гароде", 1, true))
    assert(text():find("Многие предметы профессий", 1, true) and text():find("Быстро: заранее найдите доступный рецепт", 1, true))
    assert(text():find("orange", 1, true) < text():find("yellow", 1, true))
    for _, w in ipairs(widgets) do if rawget(w, "label") == "Экономно" then w.click() end end
    assert(text():find("yellow", 1, true) < text():find("orange", 1, true))
    assert(text():find("Экономно: сначала проверьте состав доступных рецептов", 1, true))
    skills[1][2], skills[1][3], active = oldRank, oldMaximum, oldActive
end
local enchanting
for _, skill in ipairs(skills) do if skill[1] == "Наложение чар" then enchanting = skill end end
enchanting[2], enchanting[3] = 265, 300
for _, w in ipairs(widgets) do if rawget(w, "label") == "Наложение чар" then w.click() end end
assert(text():find("Lorelae Wintersong", 1, true) and text():find("Golden Pearl", 1, true))
for _, w in ipairs(widgets) do if rawget(w, "label") == "Экономно" then w.click() end end
assert(text():find("Mythrin'dir", 1, true) and text():find("персональная", 1, true))
enchanting[2], enchanting[3] = 320, 375
SirusQuestModern:OpenProfessionGuide()
assert(text():find("100 Arcane Dust", 1, true) and text():find("20 Greater Planar Essence", 1, true))
assert(not text():find("Lorelae Wintersong", 1, true))
enchanting[2] = 335
SirusQuestModern:OpenProfessionGuide()
assert(not text():find("100 Arcane Dust", 1, true))
local tailoring
for _, skill in ipairs(skills) do if skill[1] == "Портняжное дело" then tailoring = skill end end
tailoring[2], tailoring[3] = 300, 375
for _, w in ipairs(widgets) do if rawget(w, "label") == "Портняжное дело" then w.click() end end
assert(text():find("140 рулонов ткани Пустоты", 1, true))
tailoring[2] = 350
SirusQuestModern:OpenProfessionGuide()
assert(text():find("более 600 рулонов ледяной ткани", 1, true))
tailoring[2], tailoring[3] = 400, 450
SirusQuestModern:OpenProfessionGuide()
assert(text():find("120 рулонов зачарованной ледяной ткани", 1, true))
tailoring[2] = 405
SirusQuestModern:OpenProfessionGuide()
assert(not text():find("120 рулонов зачарованной ледяной ткани", 1, true))
for _, case in ipairs({
    {"Алхимия", "alximija-3-3-5-gaid-i-prokachka-1-450.420/"},
    {"Кузнечное дело", "kuznechnoe-delo-1-450.632/"},
    {"Наложение чар", "prokachka-nalozhenija-char-cherez-aukcion-s-1-do-450.104/"},
    {"Инженерное дело", "inzhenernoe-delo.390/"},
    {"Начертание", "nachertanie-3-3-5-gaid-i-prokachka-1-450.405/"},
    {"Ювелирное дело", "juvelirnoe-delo.394/"},
    {"Кожевничество", "kozhevnichestvo.210/"},
    {"Портняжное дело", "portnjazhnoe-delo-3-3-5-gaid-i-prokachka-1-450.421/"},
}) do
    local learned = false
    for _, skill in ipairs(skills) do if skill[1] == case[1] then learned = true end end
    if not learned then skills[#skills + 1] = {case[1], 1, 75} end
    for _, w in ipairs(widgets) do if rawget(w, "label") == case[1] then w.click() end end
    assert(text():find(case[2], 1, true), case[1])
end
local blacksmithing
for _, skill in ipairs(skills) do if skill[1] == "Кузнечное дело" then blacksmithing = skill end end
blacksmithing[2], blacksmithing[3] = 389, 450
for _, w in ipairs(widgets) do if rawget(w, "label") == "Кузнечное дело" then w.click() end end
assert(not text():find("Reinforced Cobalt Chestpiece", 1, true))
blacksmithing[2] = 390
SirusQuestModern:OpenProfessionGuide()
for _, w in ipairs(widgets) do if rawget(w, "label") == "Экономно" then w.click() end end
assert(text():find("208 Cobalt Bar", 1, true) and text():find("сравните стоимость обоих наборов", 1, true))
blacksmithing[2] = 415
SirusQuestModern:OpenProfessionGuide()
for _, w in ipairs(widgets) do if rawget(w, "label") == "Быстро" then w.click() end end
assert(text():find("если не хотите искать чертеж", 1, true))
blacksmithing[2] = 416
SirusQuestModern:OpenProfessionGuide()
assert(not text():find("Reinforced Cobalt Chestpiece", 1, true))
print("Profession guide tests passed")
