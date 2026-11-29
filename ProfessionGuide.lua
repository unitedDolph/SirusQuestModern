local A = SirusQuestModern
local professions = {
    {"Алхимия", "Alchemy"}, {"Кузнечное дело", "Blacksmithing"},
    {"Наложение чар", "Enchanting"}, {"Инженерное дело", "Engineering"},
    {"Травничество", "Herbalism", "herb"}, {"Начертание", "Inscription"},
    {"Ювелирное дело", "Jewelcrafting"}, {"Кожевничество", "Leatherworking"},
    {"Горное дело", "Mining", "mine"}, {"Снятие шкур", "Skinning", "skin"},
    {"Портняжное дело", "Tailoring"}, {"Кулинария", "Cooking"},
    {"Первая помощь", "First Aid"}, {"Рыбная ловля", "Fishing", "fish"},
}
local gathering = {
    herb = {"Мирноцвет, серебролист и землистый корень", "Магороза, синячник и удавник", "Кадгаров ус, златошип и огнецвет", "Сансам, чумоцвет и горный серебряный шалфей", "Травы Запределья", "Травы Нордскола"},
    mine = {"Медные жилы", "Оловянные и серебряные жилы", "Железные, золотые и мифриловые залежи", "Ториевые жилы", "Залежи оскверненного железа и адамантита в Запределье", "Залежи кобальта и саронита в Нордсколе"},
    skin = {"Звери начальных локаций", "Звери локаций среднего уровня", "Звери высокоуровневых локаций старого мира", "Звери 50–60 уровня", "Звери Запределья", "Звери Нордскола"},
    fish = {"Водоемы начальных локаций", "Водоемы локаций среднего уровня", "Водоемы высокоуровневых локаций старого мира", "Водоемы старого мира", "Водоемы Запределья", "Водоемы Нордскола"},
}
local thresholds = {75, 150, 225, 300, 375}
local frame, selected, redraw, showRoute
local auctionPrices, merchantPrices = {}, {}
local excludedRecipes, recommendedRecipe = {}, nil

local function itemID(link)
    return link and tonumber(link:match("item:(%d+)"))
end

local function captureAuctionPrices()
    if not GetNumAuctionItems or not GetAuctionItemInfo or not GetAuctionItemLink then return end
    local pageLots, observed = {}, {}
    for i = 1, GetNumAuctionItems("list") do
        local _, _, count, _, _, _, _, _, buyout, _, _, owner = GetAuctionItemInfo("list", i)
        local id = itemID(GetAuctionItemLink("list", i))
        if id then observed[id] = true end
        local player = UnitName and UnitName("player")
        if id and count and count > 0 and buyout and buyout > 0 and player and owner and owner ~= player then
            pageLots[id] = pageLots[id] or {}
            pageLots[id][#pageLots[id] + 1] = {count, buyout}
        end
    end
    for id in pairs(observed) do auctionPrices[id] = pageLots[id] end
end

local function captureMerchantPrices()
    if not GetMerchantNumItems or not GetMerchantItemInfo or not GetMerchantItemLink then return end
    local sellerName = UnitName and UnitName("npc")
    local seller = (UnitGUID and UnitGUID("npc")) or sellerName or "unknown"
    for id, offers in pairs(merchantPrices) do
        for key, offer in pairs(offers) do
            if offer.seller == seller then offers[key] = nil end
        end
        if not next(offers) then merchantPrices[id] = nil end
    end
    for i = 1, GetMerchantNumItems() do
        local _, _, price, quantity, available, _, extendedCost = GetMerchantItemInfo(i)
        local id = itemID(GetMerchantItemLink(i))
        if id and type(price) == "number" and price > 0 and type(quantity) == "number" and quantity > 0 and available == -1 and not extendedCost then
            merchantPrices[id] = merchantPrices[id] or {}
            merchantPrices[id][seller .. ":" .. i] = {quantity, price, seller = seller, name = sellerName}
        end
    end
end

local function purchaseCost(id, needed, details)
    local lots, merchant = auctionPrices[id], merchantPrices[id]
    if not lots and not merchant then return nil end
    local costs = {[0] = {price = 0, auction = 0, merchant = 0}}
    for _, lot in ipairs(lots or {}) do
        for count = needed - 1, 0, -1 do
            local previous = costs[count]
            if previous then
                local total, cost = math.min(needed, count + lot[1]), previous.price + lot[2]
                if not costs[total] or cost < costs[total].price then
                    costs[total] = {price = cost, auction = previous.auction + lot[1], merchant = 0, lots = details and {previous.lots, lot}}
                end
            end
        end
    end
    for _, offer in pairs(merchant or {}) do
        for count = 0, needed - 1 do
            local previous = costs[count]
            if previous then
                local total = math.min(needed, count + offer[1])
                local cost = previous.price + offer[2]
                if not costs[total] or cost < costs[total].price then
                    costs[total] = {price = cost, auction = previous.auction, merchant = previous.merchant + offer[1], path = details and {previous.path, offer.name, offer[1]}, lots = previous.lots}
                end
            end
        end
    end
    local result = costs[needed]
    if result then
        if not details then return result.price end
        local sellers, path = {}, result.path
        while path do
            if path[2] then sellers[path[2]] = (sellers[path[2]] or 0) + path[3] end
            path = path[1]
        end
        local selectedLots, lotPath = {}, result.lots
        while lotPath do
            selectedLots[#selectedLots + 1] = lotPath[2]
            lotPath = lotPath[1]
        end
        return result.price, result.auction, result.merchant, sellers, selectedLots
    end
end
local auctionWatcher = CreateFrame("Frame")
auctionWatcher:RegisterEvent("AUCTION_ITEM_LIST_UPDATE")
auctionWatcher:RegisterEvent("MERCHANT_SHOW")
auctionWatcher:RegisterEvent("MERCHANT_UPDATE")
auctionWatcher:SetScript("OnEvent", function(_, event)
    if event == "AUCTION_ITEM_LIST_UPDATE" then captureAuctionPrices() else captureMerchantPrices() end
    if frame and frame:IsShown() then redraw() end
end)

local guideSlugs = {"alchemy", "blacksmithing", "enchanting", "engineering", "herbalism", "inscription", "jewelcrafting", "leatherworking", "mining", "skinning", "tailoring", "cooking", "first-aid", "fishing"}
local sirusGuides = {
    ["Алхимия"] = "alximija-3-3-5-gaid-i-prokachka-1-450.420/",
    ["Кузнечное дело"] = "kuznechnoe-delo-1-450.632/",
    ["Наложение чар"] = "prokachka-nalozhenija-char-cherez-aukcion-s-1-do-450.104/",
    ["Инженерное дело"] = "inzhenernoe-delo.390/",
    ["Начертание"] = "nachertanie-3-3-5-gaid-i-prokachka-1-450.405/",
    ["Ювелирное дело"] = "juvelirnoe-delo.394/",
    ["Кожевничество"] = "kozhevnichestvo.210/",
    ["Портняжное дело"] = "portnjazhnoe-delo-3-3-5-gaid-i-prokachka-1-450.421/",
}
local smeltingRoutes = {
    {65, "медная руда (примерно 110–130 на этап 1–65; сохраните слитки для бронзы)"},
    {75, "оловянная руда (примерно 70 на этап 65–75; сохраните слитки для бронзы)"},
    {105, "медные и оловянные слитки в бронзу (примерно 70 плавок на этап 75–105)"},
    {125, "серебряная руда (примерно 25–35 на этап 105–125)"},
    {155, "железная руда (примерно 50–65 на этап 125–155)"},
    {175, "золотая руда (примерно 20–25 на этап 155–175)"},
    {230, "мифриловая руда (примерно 40 на этап 175–200 и еще 170–240 на этап 200–230)"},
    {250, "сравните цену истинного серебра: его плавка изучается с 230 и в базе 3.3.5 оранжевая до 250. Либо добывайте мифрил; с 245 ищите малые ториевые жилы. Плавка тория изучается с 250"},
    {290, "плавьте ториевую руду с 250; также сравните плавку истинного серебра, пока рецепты дают навык"},
    {300, "добывайте торий: в базе 3.3.5 плавка тория серая с 290, а оскверненное железо изучается с 300"},
    {325, "руда оскверненного железа: изучите плавку с 300, нужно 2 руды на слиток; если рецепт посерел, добывайте залежи"},
    {340, "адамантитовая руда: изучите плавку с 325, нужно 2 руды на слиток; если рецепт посерел, добывайте залежи"},
    {350, "добывайте адамантитовые залежи до 350: плавка адамантита в базе 3.3.5 уже не дает навык"},
    {375, "с 350 проверьте у учителя плавку кобальта (1 руда на слиток), этерния (2 руды) и оскверненной стали (3 слитка оскверненного железа и 2 этерниевых слитка). Сравните цены и цвет рецептов: в базе 3.3.5 этерний становится серым на 365, кобальт и оскверненная сталь — на 375; при высокой цене добывайте кобальт"},
}
local gatheringRoutes = {
    skin = {
        {75, "Дуротар: звери от деревни Сен'джин к Оргриммару; Альянс: звери вокруг озера в Дун Мороге. Нож для снятия шкур держите в сумке"},
        {115, "Орда: звери Степей по пути к лагерю Таурахо; Альянс: Лок Модан"},
        {155, "Орда: юг Степей к Тысяче Игл; Альянс: звери вдоль реки в Болотине"},
        {205, "Тысяча Игл или ящеры Нагорья Арати; переходите к более сильным зверям по мере роста навыка"},
        {230, "Фералас: звери вокруг лагеря Мохаче"}, {260, "Фералас: йети в пещере или гиппогрифы южнее"},
        {280, "Фералас: более сильные йети и звери возле их пещеры"}, {300, "Кратер Ун'Горо или подходящие звери Фераласа"},
        {330, "Полуостров Адского Пламени: начните с голодающих скверноботов возле Зет'Гора, затем переходите к более сильным зверям"},
        {350, "Награнд: талбуки и копытни"}, {395, "Борейская тундра: шерстистые носороги севернее или южнее Крепости Песни Войны"},
        {450, "Низина Шолазар: гориллы возле Холма Бешеного Сердца"},
    },
    fish = {
        {50, "Купите и возьмите в руки удочку; ловите в столице возле наставника"},
        {200, "Ловите возле наставника или в удобной локации; в оазисах Степей можно добывать Deviate Fish на продажу или для кулинарии"},
        {275, "Оскверненный лес, Фералас, Внутренние земли или Кратер Ун'Горо; сохраняйте рыбу для кулинарии"},
        {300, "Зимние Ключи, Восточные Чумные земли или озеро Джади Мир в Фераласе; используйте наживку"},
        {350, "Ловите в удобном водоеме или отправляйтесь в Нордскол за рыбой для кулинарии; следующий разряд в WotLK доступен с навыка 350"},
        {450, "С 350 проверьте обучение следующему разряду у Marcia Chase в Даларане или у наставника Нордскола. Ловите рыбу для кулинарии или в Озере Ледяных Оков на продажу; наживка уменьшает долю мусора"},
    },
    herb = {{70, "Начальные локации: мирноцвет и серебролист; с 15 собирайте землистый корень, с 50 ищите магорозу — она повышает навык надежнее"}, {115, "Степи, Серебряный бор или Темные берега: магороза и синячник"}, {170, "Предгорья Хилсбрада или Болотина: синячник; королевскую кровь собирайте с 125, живокорень с 150"}, {205, "Нагорье Арати или Тернистая долина: златошип и бледнолист; кадгаров ус собирайте с 185"}, {230, "Танарис: огнецвет и лиловый лотос"}, {270, "Внутренние земли: солнечник"}, {300, "Оскверненный лес: солнечник, сансам и другие травы"},
        {315, "Полуостров Адского Пламени: сквернопля"}, {325, "Награнд или Острогорье: сквернопля и слава Сновидения"}, {350, "Лес Тероккар: собирайте терошишку у деревьев, а также скверноплю и славу Сновидения"}, {375, "Борейская тундра или Ревущий фьорд: золотой клевер; можно остаться в Запределье до 375"}, {400, "Борейская тундра или Ревущий фьорд: золотой клевер и тигровая лилия"}, {435, "Низина Шолазар: язык аспида, золотой клевер и тигровая лилия"}, {450, "Грозовая Гряда или Ледяная Корона: личецвет (Lichbloom, с 425) и ледошип (Icethorn, с 435)"}},
    mine = {{65, "Начальные локации: медь"}, {125, "Предгорья Хилсбрада или Степи: олово и серебро"}, {175, "Нагорье Арати или Пустоши: железо и золото"}, {245, "Внутренние земли или Танарис: мифрил"}, {300, "Кратер Ун'Горо, Восточные Чумные земли или Зимние Ключи: торий"}, {325, "Полуостров Адского Пламени: оскверненное железо; при высокой конкуренции собирайте торий до 325"}, {350, "Зангартопь или лес Тероккар: адамантит"}, {400, "Борейская тундра или Ревущий фьорд: кобальт"}, {450, "Низина Шолазар или Грозовая Гряда: саронит"}},
}
local craftingRoutes = {
    ["Кулинария"] = {
        {40, "Spice Bread: мука и специи у торговца"}, {65, "Roasted Boar Meat, Spiced Wolf Meat или Brilliant Smallfish; выберите доступное сырье"},
        {110, "Boiled Clams, Coyote Steak или Longjaw Mud Snapper"}, {130, "Crab Cake, Dry Pork Ribs или Bristle Whisker Catfish"},
        {175, "Curiously Tasty Omelet; рецепт у Kendor Kabonka в Штормграде или Keena в Нагорье Арати"},
        {225, "Roast Raptor; рецепт у Keena или Hammon Karwn в Нагорье Арати; альтернатива: Mithril Headed Trout"},
        {250, "Undermine Clam Chowder, Spotted Yellowtail, Monster Omelet или Tender Wolf Steak; сравните цены"},
        {285, "Juicy Bear Burger; рецепт у Malygen или Bale в Оскверненном лесу; альтернатива: Nightfin Soup"},
        {300, "Smoked Desert Dumplings: задания Desert Recipe и Sharing the Knowledge в Силитусе; либо Baked Salmon или Lobster Stew"},
        {325, "Ravager Dog: рецепт у Cookie One-Eye или Sid Limbardi на полуострове Адского Пламени; либо Buzzard Bites по заданиям"},
        {350, "Talbuk Steak или Roasted Clefthoof: рецепт у Nula the Butcher или Uriku в Награнде; либо Warp Burger"},
        {365, "Northern Stew: задание Northern Cooking у кулинарного наставника Нордскола; для задания нужны 4 Chilled Meat, дополнительное мясо сохраните для готовки"},
        {400, "Worm Delight, Rhino Dogs, Shoveltusk Steak или рыбные блюда у наставника; сравните стоимость мяса и рыбы"},
        {425, "Рецепты Даларана за награды ежедневных заданий: Tracker Snacks, Spiced Mammoth Treats или рыбные блюда; нужны Northern Spices"},
        {450, "Сравните изученные блюда с Small Feast и Gigantic Feast: рецепты пиров доступны с 425 за кулинарные награды Даларана. В WotLK они оранжевые на 425–434 и желтые на 435–454; проверьте цвет и стоимость ингредиентов на Sirus"},
    },
    ["Ювелирное дело"] = {
        {35, "Delicate Copper Wire; сохраните для следующих рецептов"}, {50, "Tigerseye Band или Malachite Pendant; сравните стоимость камней"},
        {80, "Bronze Setting; сохраните для следующих рецептов"}, {100, "Gloom Band, Simple Pearl Ring или Ring of Silver Might"},
        {110, "Ring of Twilight Shadows или Ring of Silver Might; с 105 доступен Heavy Jade Ring"}, {120, "Heavy Stone Statue"},
        {150, "Pendant of Agate Shield: рецепт у Jandia в Тысяче Игл или Neal Allen в Болотине; альтернатива Heavy Jade Ring и Golden Dragon Ring"},
        {180, "Mithril Filigree; сохраните для следующих рецептов"}, {185, "Solid Stone Statue"},
        {210, "Engraved Truesilver Ring или Citrine Ring of Rapid Healing; сравните стоимость материалов"},
        {220, "Aquamarine Signet"}, {225, "Aquamarine Pendant of the Warrior"}, {250, "Thorium Setting; сохраните для следующих рецептов"},
        {260, "Ruby Pendant of Fire"}, {281, "Simple Opal Ring; сравните Diamond Focus Ring и Ruby Pendant of Fire"},
        {295, "Diamond Focus Ring"}, {300, "Emerald Lion Ring; сравните другие доступные кольца и подвески"},
        {320, "Ограняйте недорогие зеленые камни Запределья по изученным рецептам"}, {325, "Glinting Flame Spessarite, Bright Blood Garnet или другая доступная огранка"},
        {335, "Mercurial Adamantite из Adamantite Powder и Primal Earth; сохраните"}, {340, "Sovereign Shadow Draenite, Smooth Golden Draenite или другая доступная огранка"},
        {350, "Heavy Adamantite Ring из сохраненного Mercurial Adamantite"}, {395, "Ограняйте зеленые камни Нордскола; сравните цены цветов и изучите рецепты у наставника"},
        {400, "Bloodstone Band, Crystal Chalcedony Amulet, Crystal Citrine Necklace или Sun Rock Ring"},
        {420, "Stoneguard Band или Shadowmight Ring; сравните цену Eternal Earth и Eternal Shadow"},
        {425, "Огранка метакамней у наставника или Dream Signet; выполняйте ежедневные задания ювелира в Даларане"},
        {450, "Экономно: Icy Prism с 425 (в 3.3.5 восстановление 20 часов); содержимое случайно, сравните цену реагентов и камней. Быстро: продолжайте огранку метакамней"},
    },
    ["Наложение чар"] = {
        {2, "Рунический медный жезл (Runed Copper Rod); сохраните"}, {90, "Чары для наручей: малое здоровье (Minor Health); распыляйте ненужные вещи"},
        {100, "Чары для наручей: малая выносливость (Minor Stamina)"}, {101, "Рунический серебряный жезл (Runed Silver Rod); сохраните"},
        {110, "Большой магический жезл (Greater Magic Wand)"}, {135, "Чары для плаща: слабая ловкость (Minor Agility); формула у Kulwia или Dalria"},
        {155, "Чары для наручей: выносливость I (Lesser Stamina)"}, {156, "Рунический золотой жезл (Runed Golden Rod); сохраните"},
        {185, "Чары для наручей: сила I (Lesser Strength); с 165 сравните Spirit по цене эссенции"}, {200, "Чары для наручей: сила (Strength)"},
        {201, "Рунический жезл истинного серебра (Runed Truesilver Rod); сохраните"}, {220, "Чары для наручей: сила (Strength); желтый рецепт"},
        {225, "Чары для плаща: большая защита (Greater Defense)"}, {230, "Чары для перчаток: ловкость (Agility)"}, {235, "Чары для обуви: выносливость (Stamina)"},
        {250, "Чары для нагрудника: превосходное здоровье (Superior Health)"}, {265, "Простое масло маны (Lesser Mana Oil); формула у Kania в Силитусе"},
        {290, "Чары для щита: большая выносливость (Greater Stamina); формула у Daniel Bartlett или Mythrin'dir, персональная"},
        {299, "Чары для нагрудника: сильная мана (Major Mana)"}, {300, "Рунический арканитовый жезл (Runed Arcanite Rod); формула в Лунной поляне"},
        {310, "Рунический жезл из оскверненного железа, затем чары для наручей: штурм (Assault)"}, {316, "Чары для наручей: мощь (Brawn)"},
        {330, "Чары для перчаток: штурм (Assault); сравните Chest - Major Spirit"}, {335, "Чары для щита: сильная выносливость (Major Stamina); формула у Madame Ruby в Шаттрате"},
        {340, "Чары для щита: устойчивость (Resilience) или предыдущий рецепт"}, {350, "Превосходное волшебное масло (Superior Wizard Oil); формула у Madame Ruby"},
        {351, "Рунический адамантитовый жезл (Runed Adamantite Rod); сохраните"}, {360, "Чары для плаща: скорость (Speed)"},
        {375, "Чары для наручей: удар (Striking)"}, {376, "Рунический этерниевый жезл (Runed Eternium Rod); сохраните"},
        {380, "Чары для наручей: удар (Striking)"}, {385, "Чары для наручей: исключительный интеллект (Exceptional Intellect)"},
        {395, "Чары для обуви: ледопроходец (Icewalker)"}, {410, "Чары для плаща: превосходная ловкость (Superior Agility)"},
        {415, "Чары для перчаток: мастерство (Expertise)"}, {420, "Чары для обуви: большой дух (Greater Spirit)"},
        {425, "Чары для щита: защита (Defense)"}, {426, "Рунический титановый жезл (Runed Titanium Rod)"}, {430, "Чары для щита: защита (Defense)"},
        {435, "Чары для плаща: могучая броня (Mighty Armor); формула у Vanessa Sellers в Даларане"}, {445, "Чары для перчаток: оружейник (Armsman); формула у Vanessa Sellers"},
        {450, "Разрушение кристалла Бездны (Abyssal Shatter) изучается с 445; с 447 рецепт зеленый, понадобится запас. Сравните цену кристалла с ценой получаемых материалов"},
    },
    ["Кожевничество"] = {
        {20, "Тонкая кожа из обрывков (Light Leather); либо сразу накладки"}, {45, "Тонкая накладка на броню (Light Armor Kit)"},
        {55, "Рукодельный кожаный плащ (Handstitched Leather Cloak)"}, {100, "Тисненые кожаные перчатки (Embossed Leather Gloves)"},
        {120, "Тонкий кожаный пояс (Fine Leather Belt); сохраните для следующего этапа"}, {135, "Темные кожаные сапоги (Dark Leather Boots); либо Dark Leather Belt из сохраненных поясов и выделанных шкур"},
        {150, "Темные кожаные штаны (Dark Leather Pants)"}, {155, "Тяжелая кожа (Heavy Leather) из средней"},
        {165, "Выделанная тяжелая шкура (Cured Heavy Hide); сохраните, либо Heavy Armor Kit"}, {180, "Тяжелая накладка на броню (Heavy Armor Kit)"},
        {190, "Варварские наплечники (Barbaric Shoulders); без шкур сравните Guardian Pants или Barbaric Leggings"}, {200, "Перчатки стража (Guardian Gloves) или Barbaric Leggings"},
        {205, "Плотная накладка на броню (Thick Armor Kit)"}, {235, "Головная повязка ночного пейзажа (Nightscape Headband)"},
        {250, "Штаны ночного пейзажа (Nightscape Pants)"}, {265, "Грубая накладка на броню (Rugged Armor Kit)"},
        {290, "Гибельные кожаные наручи (Wicked Leather Bracers)"}, {300, "Гибельная кожаная головная повязка (Wicked Leather Headband)"},
        {325, "Накладка из узловатой кожи (Knothide Armor Kit); сравните Wicked Leather Belt"}, {335, "Тяжелая узловатая кожа (Heavy Knothide Leather); сохраните"},
        {350, "Толстый дренейский жилет (Thick Draenic Vest); сравните Scaled Draenic Boots"}, {380, "Борейская накладка на броню (Borean Armor Kit); сначала используйте обрывки через рецепт"},
        {386, "Арктические сапоги (Arctic Boots)"}, {390, "Арктические перчатки (Arctic Gloves)"},
        {405, "Тяжелая борейская кожа (Heavy Borean Leather); сохраните, либо Arctic Belt и Arctic Wristguards"}, {410, "Арктические наручи (Arctic Wristguards)"},
        {420, "Dark Frostscale Leggings или Dark Iceborne Leggings; сравните цену воды и тьмы"}, {425, "Overcast Bracers; рецепт у Braeg Stoutbeard в Даларане"},
        {435, "Overcast Handwraps; рецепт у Braeg Stoutbeard"}, {440, "Frosthide Leg Armor или Icescale Leg Armor; сравните материалы"},
        {450, "Trollwoven Girdle, Revenant's Treads или Windripper Boots; сравните стоимость стихий и рецептов"},
    },
    ["Инженерное дело"] = {
        {30, "Грубое взрывчатое вещество (Rough Blasting Powder); сохраните"}, {50, "Горсть медных винтов (Handful of Copper Bolts); сохраните"},
        {51, "Шлицевой гироинструмент (Arclight Spanner); сохраните инструмент"}, {75, "Грубая медная бомба (Rough Copper Bomb)"},
        {90, "Зернистое взрывчатое вещество (Coarse Blasting Powder); сохраните"}, {100, "Зернистый динамит (Coarse Dynamite)"},
        {105, "Серебряный контакт (Silver Contact); если серебро дорого, сравните Flying Tiger Goggles"}, {125, "Бронзовая трубка (Bronze Tube); сохраните часть"},
        {135, "Обычный прицел (Standard Scope) или тяжелое взрывчатое вещество"}, {150, "Тяжелое взрывчатое вещество и трещащий бронзовый механизм (Heavy Blasting Powder / Whirring Bronze Gizmo); сохраните"},
        {160, "Бронзовый каркас (Bronze Framework); сохраните"}, {175, "Взрывоопасная овца (Explosive Sheep)"},
        {194, "Твердое взрывчатое вещество (Solid Blasting Powder); сохраните"}, {195, "Гирохронатом (Gyromatic Micro-Adjustor); сохраните инструмент"},
        {200, "Мифриловая трубка (Mithril Tube); сохраните часть"}, {215, "Нестабильное пусковое устройство (Unstable Trigger); сохраните"},
        {238, "Мифриловая обшивка (Mithril Casing); сохраните"}, {250, "Фугасная бомба (Hi-Explosive Bomb)"},
        {260, "Массивное взрывчатое вещество (Dense Blasting Powder); сохраните часть"}, {285, "Ториевое устройство (Thorium Widget)"},
        {300, "Ториевые патроны (Thorium Shells)"}, {320, "Винты, обшивка из оскверненного железа и стихийное взрывчатое вещество (Fel Iron Bolts / Fel Iron Casing / Elemental Blasting Powder); сохраните"},
        {325, "Бомба из оскверненного железа (Fel Iron Bomb)"}, {335, "Адамантитовая граната (Adamantite Grenade)"},
        {350, "Белая дымовая сигнальная ракета (White Smoke Flare); схема продается в Шаттрате и других городах, зеленый рецепт потребует запаса"},
        {375, "Кобальтовые винты, затем взрывное пусковое устройство (Cobalt Bolts / Volatile Blasting Trigger); сохраните"},
        {385, "Перегруженный конденсатор (Overcharged Capacitor); сохраните"}, {390, "Взрывная приманка (Explosive Decoy)"},
        {400, "Ледостальная труба (Froststeel Tube); сохраните"}, {405, "Прицел с алмазной линзой (Diamond-cut Refractor Scope)"},
        {410, "Коробка бомб (Box of Bombs)"}, {415, "Гоблинский сварочный аппарат (Goblin Beam Welder)"},
        {425, "Набор инъектора маны (Mana Injector Kit)"}, {430, "Механизированные снежные очки (Mechanized Snow Goggles)"},
        {435, "Шумовая машина (Noise Machine)"}, {450, "Гномский армейский нож (Gnomish Army Knife); последние очки зеленые, для скорости сравните эпические очки и генератор червоточины"},
    },
    ["Начертание"] = {
        {18, "Чернила слоновой кости (Ivory Ink) из алебастрового пигмента"}, {35, "Свиток выносливости (Scroll of Stamina)"},
        {53, "Чернила лунного сияния (Moonglow Ink)"}, {75, "Свиток чар для доспеха (Armor Vellum)"},
        {80, "Полуночные чернила (Midnight Ink); сохраните для символов"}, {100, "Любые оранжевые символы на полуночных чернилах; изучайте новые по мере роста"},
        {105, "Львиные чернила (Lion's Ink); сохраните"}, {125, "Оранжевые символы на львиных чернилах"},
        {130, "Чернила зари (Dawnstar Ink) из редкого пигмента или оранжевые символы"}, {147, "Оранжевые символы на львиных чернилах"},
        {150, "Загадочное таро (Strange Tarot) или доступные символы"}, {155, "Нефритовые чернила (Jadefire Ink); сохраните"},
        {195, "Оранжевые символы на нефритовых чернилах; обновляйте рецепты каждые несколько очков"}, {200, "Желтые символы или чародейское таро (Arcane Tarot)"},
        {205, "Небесные чернила (Celestial Ink); сохраните"}, {245, "Оранжевые символы на небесных чернилах"},
        {250, "Свиток чар для оружия II (Weapon Vellum II) или желтые символы"}, {255, "Мерцающие чернила (Shimmering Ink); сохраните"},
        {260, "Свиток духа V (Scroll of Spirit V)"}, {275, "Оранжевые символы на мерцающих чернилах"},
        {290, "Небесно-синие чернила (Ink of the Sky) из редкого пигмента или доступные символы"}, {305, "Эфирные чернила (Ethereal Ink); сохраните"},
        {350, "Оранжевые символы на эфирных чернилах"}, {355, "Морские чернила (Ink of the Sea); сохраните"},
        {360, "Свиток духа VII (Scroll of Spirit VII)"}, {365, "Свиток интеллекта VII (Scroll of Intellect VII)"},
        {370, "Свиток силы VII (Scroll of Strength VII)"}, {375, "Свиток ловкости VII (Scroll of Agility VII)"},
        {380, "Чернила снегопада (Snowfall Ink) из редкого пигмента; сохраните для исследования"}, {385, "Символ средоточия (Glyph of Focus) или доступный символ"},
        {386, "Исследование начертания Нордскола (Northrend Inscription Research)"}, {400, "Изученные через исследование большие символы"},
        {405, "Свиток выносливости VIII (Scroll of Stamina VIII)"}, {410, "Свиток духа VIII (Scroll of Spirit VIII)"},
        {415, "Свиток интеллекта VIII (Scroll of Intellect VIII)"}, {420, "Свиток силы VIII (Scroll of Strength VIII)"},
        {430, "Свиток ловкости VIII (Scroll of Agility VIII)"}, {450, "Экономно: регулярно выполняйте исследование начертания Нордскола. Для скорости сравните доступные оранжевые рецепты в окне профессии"},
    },
    ["Кузнечное дело"] = {
        {30, "Грубое точило (Rough Sharpening Stone)"}, {65, "Грубый шлифовальный камень (Rough Grinding Stone); сохраните часть"},
        {75, "Зернистое точило (Coarse Sharpening Stone)"}, {90, "Зернистый шлифовальный камень (Coarse Grinding Stone); сохраните"},
        {100, "Рунический медный пояс (Runed Copper Belt)"}, {105, "Серебряный жезл (Silver Rod) или рунический медный пояс"},
        {110, "Рунический медный пояс (Runed Copper Belt)"}, {125, "Грубые бронзовые поножи (Rough Bronze Leggings)"},
        {140, "Тяжелый шлифовальный камень (Heavy Grinding Stone); сохраните"}, {150, "Узорчатые бронзовые наручи (Patterned Bronze Bracers)"},
        {155, "Золотой жезл (Golden Rod)"}, {165, "Зеленые железные поножи (Green Iron Leggings)"},
        {190, "Зеленые железные наручи (Green Iron Bracers)"}, {200, "Золотые чешуйчатые наручи (Golden Scale Bracers)"},
        {210, "Твердый шлифовальный камень (Solid Grinding Stone); сохраните часть"}, {225, "Тяжелая мифриловая перчатка (Heavy Mithril Gauntlet)"},
        {235, "Стальной латный шлем (Steel Plate Helm)"}, {250, "Мифриловые шпоры (Mithril Spurs); чертеж ищите на аукционе"},
        {260, "Массивное точило (Dense Sharpening Stone)"}, {270, "Ториевый пояс (Thorium Belt)"},
        {275, "Ториевые наручи (Thorium Bracers)"}, {290, "Имперские латные наручи (Imperial Plate Bracers); задание на чертеж в Танарисе требует ториевые слитки"},
        {300, "Ториевые сапоги или шлем (Thorium Boots / Thorium Helm)"}, {305, "Грузило из оскверненного железа (Fel Weightstone)"},
        {316, "Латный пояс из оскверненного железа (Fel Iron Plate Belt)"}, {321, "Кольчужные перчатки из оскверненного железа (Fel Iron Chain Gloves)"},
        {325, "Латные сапоги из оскверненного железа (Fel Iron Plate Boots)"}, {335, "Малая руна оберегания (Lesser Rune of Warding); зеленый рецепт может потребовать больше материалов"},
        {340, "Кольчужный мундир из оскверненного железа (Fel Iron Chain Tunic)"}, {350, "Малый оберег защиты (Lesser Ward of Shielding); чертеж у торговцев Запределья"},
        {360, "Кобальтовые сапоги (Cobalt Boots)"}, {370, "Кобальтовый треугольный щит (Cobalt Triangle Shield)"},
        {375, "Кобальтовые ножные латы (Cobalt Legplates)"}, {380, "Кобальтовые рукавицы (Cobalt Gauntlets)"},
        {385, "Шипованные кобальтовые сапоги (Spiked Cobalt Boots)"}, {390, "Шипованные кобальтовые наплечники (Spiked Cobalt Shoulders)"},
        {395, "Зазубренный кобальтовый боевой топор (Notched Cobalt War Axe)"}, {400, "Сверкающий саронитовый пояс (Brilliant Saronite Belt)"},
        {405, "Рогатый кобальтовый шлем (Horned Cobalt Helm)"}, {416, "Смертоносный саронитовый кортик (Deadly Saronite Dirk)"},
        {425, "Извечная поясная пряжка (Eternal Belt Buckle)"}, {430, "Титановая оружейная цепь (Titanium Weapon Chain)"},
        {450, "Устрашающие ножные латы (Daunting Legplates); после 445 рецепт зеленый, для скорости сравните эпические рецепты"},
    },
    ["Первая помощь"] = {
        {40, "Льняные бинты (Linen Bandage)"}, {80, "Плотные льняные бинты (Heavy Linen Bandage)"},
        {115, "Шерстяные бинты (Wool Bandage)"}, {150, "Плотные шерстяные бинты (Heavy Wool Bandage)"},
        {180, "Шелковые бинты (Silk Bandage)"}, {210, "Плотные шелковые бинты (Heavy Silk Bandage)"},
        {240, "Бинты из магической ткани (Mageweave Bandage)"}, {260, "Плотные бинты из магической ткани (Heavy Mageweave Bandage)"},
        {290, "Бинты из рунической ткани (Runecloth Bandage)"}, {300, "Плотные бинты из рунической ткани (Heavy Runecloth Bandage)"},
        {340, "Бинты из ткани Пустоты (Netherweave Bandage)"}, {360, "Плотные бинты из ткани Пустоты (Heavy Netherweave Bandage)"},
        {400, "Бинты из ледяной ткани (Frostweave Bandage). С навыка 390 ищите руководство для следующего рецепта в Зул'Драке у Rageclaw Primalist или Drakuru Berserker, а также у боссов подземелий Нордскола; изучить его можно с 400"},
        {450, "Плотные бинты из ледяной ткани (Heavy Frostweave Bandage); персональное руководство выпадает с навыка 390, в том числе в Зул'Драке и с боссов подземелий Нордскола; изучается с 400"},
    },
    ["Портняжное дело"] = {
        {45, "Рулон льняной ткани (Bolt of Linen Cloth); сохраните для следующих рецептов"},
        {67, "Льняной пояс (Linen Belt)"}, {75, "Усиленный льняной плащ (Reinforced Linen Cape)"},
        {100, "Рулон шерсти (Bolt of Woolen Cloth); сохраните"}, {110, "Простой килт (Simple Kilt)"},
        {125, "Дважды прошитые шерстяные наплечники (Double-stitched Woolen Shoulders)"},
        {145, "Рулон шелка (Bolt of Silk Cloth); сохраните"}, {160, "Лазурный шелковый капюшон (Azure Silk Hood)"},
        {170, "Шелковая головная повязка (Silk Headband)"}, {175, "Белая праздничная рубашка (Formal White Shirt)"},
        {185, "Рулон магической ткани (Bolt of Mageweave); сохраните"}, {205, "Багровый шелковый жилет (Crimson Silk Vest)"},
        {215, "Багровые шелковые панталоны (Crimson Silk Pantaloons)"}, {220, "Оранжевая рубашка из магической ткани (Orange Mageweave Shirt)"},
        {230, "Черные перчатки из магической ткани (Black Mageweave Gloves)"}, {250, "Черная головная повязка из магической ткани (Black Mageweave Headband)"},
        {260, "Рулон рунической ткани (Bolt of Runecloth); сохраните"}, {280, "Пояс из рунической ткани (Runecloth Belt)"},
        {300, "Перчатки из рунической ткани (Runecloth Gloves)"}, {325, "Рулон ткани Пустоты (Bolt of Netherweave); сохраните"},
        {331, "Рулон зачарованной ткани Пустоты (Bolt of Imbued Netherweave); выкройка продается у Eiin в Шаттрате"},
        {336, "Штаны из ткани Пустоты (Netherweave Pants)"}, {346, "Сапоги из ткани Пустоты (Netherweave Boots)"},
        {350, "Мундир из ткани Пустоты (Netherweave Tunic); выкройка продается у Eiin в Шаттрате"},
        {375, "Рулон ледяной ткани (Bolt of Frostweave); сохраните"}, {380, "Пояс из ледяной ткани (Frostwoven Belt)"},
        {385, "Сапоги из ледяной ткани (Frostwoven Boots)"}, {395, "Клобук из ледяной ткани (Frostwoven Cowl)"},
        {400, "Пояс из сумеречной ткани (Duskweave Belt)"}, {405, "Рулон зачарованной ледяной ткани (Bolt of Imbued Frostweave); сохраните"},
        {410, "Наручи из сумеречной ткани (Duskweave Wristwraps)"}, {415, "Перчатки из сумеречной ткани (Duskweave Gloves)"},
        {425, "Сапоги из сумеречной ткани (Duskweave Boots)"}, {440, "Сумка из ледяной ткани (Frostweave Bag)"},
        {450, "Сумка из ледяной ткани (Frostweave Bag) остается зеленой: для скорости сравните доступные оранжевые эпические рецепты"},
    },
    ["Алхимия"] = {
        {60, "Слабое лечебное зелье; сохраните его для следующего этапа"},
        {110, "Малое лечебное зелье из слабых лечебных зелий и синячника"},
        {140, "Лечебное зелье из магорозы и синячника"},
        {155, "Малое зелье маны; альтернатива — огненное масло или лечебное зелье"},
        {185, "Сильное лечебное зелье"}, {210, "Эликсир ловкости; сравните с зельем маны"},
        {215, "Эликсир мощной защиты"}, {230, "Отличное лечебное зелье"},
        {231, "Философский камень: рецепт продается в Танарисе; сохраните камень для трансмутаций"},
        {265, "Эликсир обнаружения нежити"}, {285, "Отличное зелье маны"},
        {300, "Огромное лечебное зелье"}, {315, "Нестабильное лечебное зелье или эликсир из трав Запределья"},
        {330, "Эликсир целительной силы"}, {335, "Эликсир мудрости дренеев"},
        {340, "Super Healing Potion или продолжайте предыдущий рецепт"},
        {350, "Super Mana Potion: рецепт продается у торговцев в Запределье"},
        {360, "Resurgent Healing Potion"}, {365, "Ледяное зелье маны"},
        {375, "Эликсир силы заклинаний"}, {380, "Масло карликовой рыбы"},
        {385, "Зелье кошмаров"}, {395, "Эликсир могучей силы"},
        {405, "Эликсир могучей ловкости; на 400 можно провести алхимическое исследование Нордскола"},
        {415, "Зелье несокрушимости"}, {425, "Руническое зелье маны"},
        {430, "Трансмутация титана или алхимический камень; для трансмутации нужен камень"},
        {435, "Трансмутация алмаза землеправителя или алмаза небесного сияния"},
        {450, "Доступные рецепты настоев; сравните стоимость трав и требования"},
    },
}

local function skillFor(p)
    if GetNumSkillLines and GetSkillLineInfo then
        for i = 1, GetNumSkillLines() do
            local name, header, _, rank, _, _, maximum = GetSkillLineInfo(i)
            if not header and (name == p[1] or name == p[2]) then return rank or 0, maximum or 0 end
        end
    end
    if GetTradeSkillLine then
        local name, rank, maximum = GetTradeSkillLine()
        if (name == p[1] or name == p[2]) and type(rank) == "number" and type(maximum) == "number" then
            return rank, maximum
        end
    end
end

local function recipesFor(p)
    if not GetTradeSkillLine or not GetNumTradeSkills or not GetTradeSkillInfo then return nil end
    local name = GetTradeSkillLine()
    if name ~= p[1] and name ~= p[2] then return nil end
    local found, allPriced, allReplacementPriced, allVendorKnown, hidden = {}, true, true, true, 0
    for i = 1, GetNumTradeSkills() do
        local recipe, difficulty, available = GetTradeSkillInfo(i)
        if recipe and (difficulty == "optimal" or difficulty == "medium" or difficulty == "easy") and excludedRecipes[p[1]] and excludedRecipes[p[1]][recipe] then
            hidden = hidden + 1
        elseif recipe and (difficulty == "optimal" or difficulty == "medium" or difficulty == "easy") then
            local materials, shopping, reagents, missing, cost, priced, countsKnown = {}, {}, {}, 0, 0, true, true
            local replacementCost, replacementPriced = 0, true
            local numReagents = GetTradeSkillNumReagents and GetTradeSkillNumReagents(i)
            if type(numReagents) ~= "number" or not GetTradeSkillReagentInfo then
                materials[#materials + 1] = "Данные о материалах не загружены"
                priced, countsKnown = false, false
                replacementPriced = false
                numReagents = 0
            end
            for j = 1, numReagents do
                local reagent, _, need, have = GetTradeSkillReagentInfo(i, j)
                if reagent and type(need) == "number" then
                    local id = GetTradeSkillReagentItemLink and itemID(GetTradeSkillReagentItemLink(i, j))
                    local replacement = id and purchaseCost(id, need)
                    if replacement then replacementCost = replacementCost + replacement else replacementPriced = false end
                    if have == nil and GetItemCount then have = GetItemCount(id or reagent) end
                    if type(have) == "number" then
                        reagents[#reagents + 1] = {name = reagent, need = need, have = have, id = id}
                        materials[#materials + 1] = reagent .. " " .. have .. "/" .. need
                        local short = math.max(0, need - have)
                        missing = missing + short
                        if short > 0 then
                            shopping[#shopping + 1] = reagent .. " × " .. short
                            local price = id and purchaseCost(id, short)
                            if price then cost = cost + price else priced = false end
                        end
                    else
                        materials[#materials + 1] = reagent .. " ?/" .. need
                        priced, countsKnown = false, false
                    end
                else
                    materials[#materials + 1] = "Данные о материале не загружены"
                    priced, countsKnown = false, false
                    replacementPriced = false
                end
            end
            if not priced then allPriced = false end
            if not replacementPriced then allReplacementPriced = false end
            local cooldown = GetTradeSkillCooldown and GetTradeSkillCooldown(i) or 0
            local tools
            if GetTradeSkillTools and BuildColoredListString then
                tools = BuildColoredListString(GetTradeSkillTools(i))
            end
            local output = GetTradeSkillItemLink and GetTradeSkillItemLink(i)
            local vendorPrice
            if output and GetItemInfo and GetTradeSkillNumMade then
                local _, _, _, _, _, _, _, _, _, _, sellPrice = GetItemInfo(output)
                local minMade, maxMade = GetTradeSkillNumMade(i)
                if type(sellPrice) == "number" and sellPrice >= 0 and type(minMade) == "number" and minMade > 0 and type(maxMade) == "number" and maxMade >= minMade then
                    vendorPrice = {sellPrice * minMade, sellPrice * maxMade}
                end
            end
            if not vendorPrice then allVendorKnown = false end
            found[#found + 1] = {name = recipe, difficulty = difficulty, available = available, materials = table.concat(materials, ", "), shopping = table.concat(shopping, ", "), reagents = reagents, missing = missing, cost = cost, priced = priced, countsKnown = countsKnown, replacementCost = replacementCost, replacementPriced = replacementPriced, cooldown = cooldown or 0, vendorPrice = vendorPrice, tools = tools}
        end
    end
    local priority = {optimal = 1, medium = 2, easy = 3}
    table.sort(found, function(a, b)
        if (a.cooldown > 0) ~= (b.cooldown > 0) then return a.cooldown <= 0 end
        if A.db and A.db.professionMode == "budget" then
            if allReplacementPriced and allVendorKnown then
                local aNet, bNet = a.replacementCost - a.vendorPrice[1], b.replacementCost - b.vendorPrice[1]
                if aNet ~= bNet then return aNet < bNet end
            end
            if a.priced ~= b.priced then return a.priced end
            if a.priced and a.cost ~= b.cost then return a.cost < b.cost end
            if not a.priced and a.countsKnown ~= b.countsKnown then return a.countsKnown end
            if not a.priced and a.countsKnown and a.missing ~= b.missing then return a.missing < b.missing end
        end
        if priority[a.difficulty] ~= priority[b.difficulty] then return priority[a.difficulty] < priority[b.difficulty] end
        local aReady = type(a.available) == "number" and a.available > 0
        local bReady = type(b.available) == "number" and b.available > 0
        if aReady ~= bReady then return aReady end
        if A.db and A.db.professionMode == "budget" then
            if a.replacementPriced ~= b.replacementPriced then return a.replacementPriced end
            if a.replacementPriced and a.replacementCost ~= b.replacementCost then return a.replacementCost < b.replacementCost end
        end
        return a.name < b.name
    end)
    return found, allPriced, allReplacementPriced and allVendorKnown, hidden
end

local function describe(p)
    local rank, maximum = skillFor(p)
    local lines
    if not rank then
        rank, maximum = 0, 0
        lines = {"Профессия не найдена в списке навыков. Изучите ее у наставника. Если она уже изучена, раскройте раздел профессий в окне навыков и откройте помощника снова.", "Ниже показано начало маршрута.", ""}
    else
        lines = {"Навык: " .. rank .. " / " .. maximum, ""}
    end
    if rank >= 450 and maximum > 450 then
        lines[#lines + 1] = "Стандартный маршрут 3.3.5 заканчивается на 450. На открытом тестировании Sirus Reborn объявлена прокачка до 525 через рецепты Фельярда и оплотов гильдий; доступность зависит от игрового мира и стадии обновления. Проверяйте рецепты и обучение в игре."
        if rank < maximum then
            lines[#lines + 1] = "До текущего предела осталось " .. (maximum - rank) .. " очков. Новые рецепты и их требования проверяйте у наставников и в игре."
            lines[#lines + 1] = "Как попасть на Фельярд: на острове Копий в Ревущем фьорде возьмите у Йорфа Клыка Кракена задание «Старый должок». По цепочке корабль «Безмолвие Видара» доставит вас в порт Гардию. На ОБТ также объявлен бесплатный пропуск в игровом магазине; условия доступа могут измениться."
            if p[3] == "mine" then
                lines[#lines + 1] = "Фельярд: в Лесу Великанов встречаются обсидиановая и элементиевая руда. Проверьте требования к сбору в игре; в гильдейском оплоте могут быть доступны собственные шахты."
            elseif p[3] == "herb" then
                lines[#lines + 1] = "Фельярд: ищите вуаль Азшары, пепельник и другие растения. Проверьте требования к сбору в игре; в гильдейском оплоте могут быть доступны сады травника."
            elseif p[3] == "skin" then
                lines[#lines + 1] = "Фельярд: добывайте новые шкуры и чешую с подходящих существ; проверяйте требуемый навык и цвет сложности в игре."
            elseif p[3] == "fish" then
                lines[#lines + 1] = "Фельярд: ищите новую рыбу для кулинарии; проверяйте условия ловли и обучения в игре."
            elseif not p[3] then
                lines[#lines + 1] = "Откройте окно профессии и раскройте все категории: ниже помощник сравнит доступные изученные рецепты, в том числе выше 450, по выбранному режиму."
                lines[#lines + 1] = "По объявлению Sirus, новые рецепты на Кель'Данасе и Тол'Гароде появляются по мере открытия этапов, а развитие гильдейского оплота открывает дополнительные рецепты. Многие предметы профессий на текущем этапе тестирования еще недоступны."
                lines[#lines + 1] = A.db and A.db.professionMode == "budget" and "Экономно: сначала проверьте состав доступных рецептов и цены реагентов Фельярда; собирайте их по пути и покупайте небольшими партиями." or "Быстро: заранее найдите доступный рецепт, который еще повышает навык, и сравните стоимость полного набора реагентов; закупайте их после проверки требований и цвета рецепта."
            end
            if p[3] then
                if A.db and A.db.professionMode == "budget" then
                    lines[#lines + 1] = "Экономно: совмещайте сбор с заданиями Фельярда; сохраните нужные материалы для своих рецептов, а остальные сравните по цене на аукционе. Проверяйте доступность ресурсов и шанс повышения навыка в игре."
                else
                    lines[#lines + 1] = "Быстро: выбирайте доступные источники, которые еще повышают навык, и собирайте их без длительных переездов; при конкуренции смените участок. Проверяйте требования и цвет сложности в игре."
                end
            end
        end
        lines[#lines + 1] = ""
    end
    if maximum > 0 and rank >= maximum then
        if maximum > 450 then
            lines[#lines + 1] = "Достигнут текущий предел профессии: " .. maximum .. "."
        elseif rank >= 450 then
            lines[#lines + 1] = "Достигнут стандартный предел профессии для 3.3.5. Если на сервере доступно дальнейшее обучение, проверьте его у наставника."
        else
            lines[#lines + 1] = "Достигнут текущий предел. Посетите наставника и проверьте, доступен ли следующий уровень обучения."
        end
        lines[#lines + 1] = "Пока предел не повышен, изготовление и сбор не увеличат навык. Дальнейшие рекомендации и покупки нужны только после обучения следующему разряду, если он доступен."
        lines[#lines + 1] = ""
    elseif (maximum == 75 or maximum == 150 or maximum == 225 or maximum == 300 or maximum == 375) and rank >= maximum - 25 then
        lines[#lines + 1] = "До текущего предела осталось " .. (maximum - rank) .. ". Следующий разряд в WotLK обычно можно изучить заранее: проверьте наставника и требования к уровню персонажа на Sirus."
        lines[#lines + 1] = ""
    end
    if p[3] then
        local route = gatheringRoutes[p[3]]
        if route and rank < 450 then
            local stage = 1
            while route[stage + 1] and rank >= route[stage][1] do stage = stage + 1 end
            lines[#lines + 1] = "Текущий этап: " .. route[stage][2] .. "."
            if rank < route[stage][1] then lines[#lines + 1] = "Ориентир следующего этапа: " .. route[stage][1] .. "." end
            if route[stage + 1] then lines[#lines + 1] = "Затем, примерно с " .. route[stage][1] .. ": " .. route[stage + 1][2] .. "." end
            if p[3] == "mine" then
                lines[#lines + 1] = "Держите горняцкую кирку в сумке и включите поиск минералов на миникарте. В пещерах проверяйте залежи, если справитесь с противниками."
                if rank >= 350 and rank < 400 then
                    lines[#lines + 1] = "В WotLK обычный кобальт доступен с 350, богатый — с 375. В Ревущем фьорде залежей больше, а в Борейской тундре проще перемещаться; при конкуренции попробуйте Седые холмы."
                elseif rank >= 400 and rank < 450 then
                    lines[#lines + 1] = "В WotLK обычный саронит доступен с 400, богатый — с 425, титановая жила — с 450. В Низине Шолазар много залежей; в Грозовой Гряде проверяйте горы и пещеры, если позволяет уровень персонажа."
                end
                if A.db and A.db.professionMode == "budget" then
                    lines[#lines + 1] = "Экономно: добывайте руду сами; сравните цену руды и слитков перед продажей или плавкой."
                else
                    local stage = 1
                    while smeltingRoutes[stage] and rank >= smeltingRoutes[stage][1] do stage = stage + 1 end
                    if smeltingRoutes[stage] then
                        lines[#lines + 1] = "Быстрый путь до навыка " .. smeltingRoutes[stage][1] .. ": " .. smeltingRoutes[stage][2] .. ". Количество указано для всего этапа, а не для оставшегося навыка; это приблизительный ориентир WotLK, проверьте рецепт на Sirus. Покупайте материалы постепенно: желтая или зеленая плавка дает навык не всегда, серая не дает."
                    else
                        lines[#lines + 1] = "Быстро: собирайте залежи по маршруту и используйте транспорт между ними."
                    end
                end
            elseif p[3] == "herb" then
                lines[#lines + 1] = A.db and A.db.professionMode == "budget" and "Экономно: собирайте травы по пути выполнения заданий; используйте их для алхимии или начертания либо продайте." or "Быстро: включите поиск трав и обходите зону по кругу на самом быстром доступном транспорте; меняйте зону при конкуренции."
                if rank >= 350 and rank < 400 then
                    lines[#lines + 1] = "В WotLK золотой клевер собирают с 350 на открытой местности, тигровую лилию — с 375 у рек и озер. В Ревущем фьорде трав больше, в Борейской тундре проще перемещаться."
                elseif rank >= 400 and rank < 425 then
                    lines[#lines + 1] = "Язык аспида доступен с 400 и растет возле деревьев и кустов Низины Шолазар; тигровую лилию ищите вдоль водоемов, золотой клевер — на открытой местности."
                end
                if rank >= 425 and rank < 435 then
                    lines[#lines + 1] = "С 425 можно перейти в Грозовую Гряду или Ледяную Корону за личецветом (Lichbloom); ледошип доступен с 435. Либо продолжайте собирать язык аспида в Низине Шолазар."
                end
            end
            if p[3] == "skin" then
                lines[#lines + 1] = "Сначала заберите добычу, затем снимайте шкуру. Начиная с навыка 100, ориентир для уровня зверя: навык / 5; цвет сложности не гарантирует рост."
                lines[#lines + 1] = A.db and A.db.professionMode == "budget" and "Экономно: совмещайте сбор с заданиями и продавайте ненужную кожу." or "Быстро: выбирайте плотные группы подходящих зверей и используйте транспорт между зонами."
            elseif p[3] == "fish" then
                lines[#lines + 1] = A.db and A.db.professionMode == "budget" and "Экономно: ловите возле наставника без постоянной наживки и используйте улов в кулинарии или продавайте." or "Быстро: ловите в удобном водоеме рядом с наставником, не тратя время на переезды, и вовремя обучайтесь. Наживка уменьшает долю мусора, но сама по себе не ускоряет повышение навыка."
                lines[#lines + 1] = "В WotLK навык можно повышать в любом доступном водоеме до 450; для обучения выше 300 нужен наставник Запределья или Нордскола. На Sirus проверьте правила в игре."
                if maximum == 300 and rank >= 275 then
                    lines[#lines + 1] = "Следующий разряд рыболовства: Juno Dufrain у озера в Зангартопи, Запределье (обе фракции). На Sirus проверьте требования и доступность наставника."
                elseif maximum == 375 and rank >= 350 then
                    lines[#lines + 1] = "Следующий разряд рыболовства: Marcia Chase в Даларане, Нордскол (обе фракции). На Sirus проверьте требования и доступность наставника."
                end
                if rank < 165 then
                    lines[#lines + 1] = "Для кулинарии сохраните Raw Brilliant Smallfish, Raw Longjaw Mud Snapper и Raw Bristle Whisker Catfish. В Штормграде или Громовом Утесе можно ловить их вместе; рецепты проверьте у кулинарных торговцев."
                end
            end
        elseif not route then
            local stage = 1
            while thresholds[stage] and rank >= thresholds[stage] do stage = stage + 1 end
            lines[#lines + 1] = "Текущий этап: " .. gathering[p[3]][stage] .. "."
            if thresholds[stage] then lines[#lines + 1] = "Ориентир следующего этапа: " .. thresholds[stage] .. "." end
        end
        lines[#lines + 1] = "Ищите доступные источники подходящего уровня и обучайтесь у наставника по мере роста навыка. Цвет сложности и требования в игре важнее этих ориентиров."
    else
        local route = craftingRoutes[p[1]]
        if route and rank < 450 then
            local stage = 1
            while route[stage + 1] and rank >= route[stage][1] do stage = stage + 1 end
            lines[#lines + 1] = "Ориентир до " .. route[stage][1] .. ": " .. route[stage][2] .. "."
            if route[stage + 1] then lines[#lines + 1] = "Подготовьтесь к этапу с " .. route[stage][1] .. ": " .. route[stage + 1][2] .. "." end
            lines[#lines + 1] = "Названия и требования уточняйте в игре: на Sirus рецепты могут отличаться; желтые и зеленые рецепты дают навык не всегда."
            lines[#lines + 1] = ""
        end
        if p[1] == "Алхимия" and rank >= 425 and rank < 450 then
            lines[#lines + 1] = "С 425 у наставника доступна трансмутация Earthsiege Diamond: Dark Jade, Huge Citrine и Eternal Fire; нужен философский камень. В WotLK рецепт желтеет на 435, зеленеет на 440 и становится серым на 445. Проверьте состав и цвет на Sirus."
            if rank >= 430 then
                lines[#lines + 1] = "С 430 доступна трансмутация Skyflare Diamond: Bloodstone, Chalcedony и Eternal Air; нужен философский камень. В WotLK она желтеет на 440, зеленеет на 445 и становится серой на 450."
            end
            if rank >= 435 then
                lines[#lines + 1] = "С 435 у наставника доступны обычные настои, например Flask of Endless Rage: 7 Lichbloom, 3 Goldclover, Frost Lotus и Enchanted Vial за создание двух настоев. В WotLK рецепт оранжевый до 450; проверьте состав на Sirus."
            end
            lines[#lines + 1] = A.db and A.db.professionMode == "budget" and "Экономно: сравните цену материалов и продажи алмазов и настоев, учитывая комиссию аукциона; на желтых и зеленых рецептах очки не гарантированы, покупайте материалы частями." or "Быстро: до 435 сравните доступные трансмутации, затем готовьте оранжевые обычные настои до 450; заранее купите реагенты после проверки рецепта и цены."
            lines[#lines + 1] = "Flask of the North персональный и не расходуется при использовании; не рассчитывайте продать его для возврата затрат."
            lines[#lines + 1] = ""
        end
        if p[1] == "Наложение чар" and rank >= 240 and rank < 335 then
            if rank < 300 then
                lines[#lines + 1] = "Заранее подготовьте рунический арканитовый жезл: формулу продает Lorelae Wintersong в Ночной Гавани, Лунная поляна. В WotLK нужны Arcanite Rod, Golden Pearl, 10 Illusion Dust, 4 Greater Eternal Essence и 2 Large Brilliant Shard. Сохраните жезл для дальнейшего зачарования; состав и доступность проверьте на Sirus."
                lines[#lines + 1] = A.db and A.db.professionMode == "budget" and "Экономно: на 265–290 сравните чары для щита Greater Stamina на Dream Dust с дальнейшими чарами на Illusion Dust. Формулу продают Daniel Bartlett в Подгороде и Mythrin'dir в Дарнасе; она персональная и продается в ограниченном количестве." or "Быстро: купите формулы и материалы заранее; если формулы щита нет у торговца, продолжайте доступными рецептами и проверяйте их цвет."
            else
                lines[#lines + 1] = "В WotLK для рунического жезла из оскверненного железа нужны Fel Iron Rod, 4 Greater Eternal Essence и 6 Large Brilliant Shard; сохраните его для следующих чар. Проверьте состав рецепта на Sirus."
                if rank >= 320 then
                    lines[#lines + 1] = A.db and A.db.professionMode == "budget" and "Экономно: на 320–330 сравните стоимость 100 Arcane Dust для чар перчаток Assault со стоимостью 20 Greater Planar Essence для чар нагрудника Major Spirit; на желтых рецептах расход может быть выше." or "Быстро: подготовьте Arcane Dust и сравните доступные оранжевые чары с желтыми; заранее купите формулу чар для щита Major Stamina у Madame Ruby в Шаттрате, если она есть в продаже."
                end
            end
            lines[#lines + 1] = "Источник ориентира: wow-professions.com/wotlk/enchanting-leveling-guide-wotlk-classic"
            lines[#lines + 1] = ""
        end
        if p[1] == "Начертание" and rank < 450 then
            lines[#lines + 1] = "Измельчение расходует по 5 трав одного вида и дает пигменты для чернил. Для символов покупайте пергамент у торговца; регулярно проверяйте новые оранжевые рецепты у наставника."
            lines[#lines + 1] = A.db and A.db.professionMode == "budget" and "Экономно: сравните стоимость трав, пигментов и готовых чернил; редкий пигмент сохраняйте для чернил и рецептов следующих этапов." or "Быстро: заранее купите недостающие чернила или материалы на аукционе и запаситесь пергаментом; выбирайте доступные оранжевые символы."
            if rank >= 350 then
                lines[#lines + 1] = "Для этапа 350–430 в гайде WotLK ориентир — около 90 морских чернил; часть потребуется для свитков и исследования. Ледяной пигмент превращайте в чернила снегопада и сохраняйте для исследования начертания Нордскола с 385. Количество зависит от рецептов и удачи."
            end
            if rank >= 400 and rank < 430 then
                lines[#lines + 1] = "Для каждого рекомендуемого свитка VIII на этапе 400–430 в WotLK нужны 1 морские чернила и 2 прочных пергамента. С 420 свиток ловкости желтый: запасите материалы с запасом и проверьте рецепт на Sirus."
                lines[#lines + 1] = A.db and A.db.professionMode == "budget" and "Экономно: покупайте чернила и пергамент небольшими партиями, сравнивая цену чернил с травами и пигментами; продавайте востребованные свитки." or "Быстро: заранее приготовьте чернила и купите пергамент у торговца; изучайте следующий свиток у наставника по мере роста навыка."
            elseif rank >= 430 and rank < 450 then
                lines[#lines + 1] = "Исследование начертания Нордскола в WotLK имеет восстановление около 20 часов; проверьте время и состав рецепта на Sirus. Желтые и зеленые рецепты могут потребовать больше созданий."
                lines[#lines + 1] = A.db and A.db.professionMode == "budget" and "Экономно: проводите доступное исследование после восстановления и сравнивайте полную стоимость других рецептов с ценой готовых предметов." or "Быстро: пока исследование восстанавливается, сравните доступные оранжевые рецепты и заранее купите недостающие материалы."
            end
            lines[#lines + 1] = ""
        end
        if p[1] == "Портняжное дело" and ((rank >= 300 and rank < 325) or (rank >= 350 and rank < 375) or (rank >= 400 and rank < 405)) then
            if rank < 325 then
                lines[#lines + 1] = "Для стандартного маршрута WotLK на 300–350 понадобится примерно 140 рулонов ткани Пустоты (около 700 единиц ткани). Сделайте их заранее, пока рецепт повышает навык, и сохраните для следующих изделий."
            elseif rank < 375 then
                lines[#lines + 1] = "Для стандартного маршрута WotLK на 350–440 понадобится более 600 рулонов ледяной ткани (около 3000 единиц ткани). Приготовьте их заранее, пока рецепт повышает навык, и сохраняйте для следующих изделий."
            else
                lines[#lines + 1] = "Для стандартного маршрута WotLK до 440 понадобится примерно 120 рулонов зачарованной ледяной ткани: около 240 обычных рулонов и 240 Infinite Dust. Сделайте часть сейчас, пока рецепт повышает навык, и сохраните для сумок."
            end
            lines[#lines + 1] = "Это ориентиры для конкретного маршрута, а не обязательная закупка: расход зависит от выбора рецептов и удачи. Проверьте состав и цвет рецептов на Sirus; покупайте материалы частями. Источник: wow-professions.com/wotlk/tailoring-leveling-guide-wotlk-classic"
            lines[#lines + 1] = ""
        end
        if p[1] == "Инженерное дело" and rank >= 160 and rank < 200 then
            if rank < 175 then
                lines[#lines + 1] = "На 160–175 по маршруту WotLK нужны примерно 15 взрывоопасных овец: сохраните 5, если планируете гоблинскую специализацию. Для них пригодятся сохраненные порох, бронзовые механизмы и каркасы."
            else
                lines[#lines + 1] = "На 175–194 сохраните примерно 60 единиц твердого взрывчатого вещества для следующих рецептов. Если не хватило очков до инструмента на 195, сравните железную гранату и другие доступные рецепты. Для возможной гномской специализации сохраните 6 мифриловых трубок."
            end
            lines[#lines + 1] = "Количество ориентировочное; проверьте требования специализации и цвет рецептов на Sirus."
            lines[#lines + 1] = ""
        end
        if p[1] == "Инженерное дело" and rank >= 300 and rank < 320 then
            lines[#lines + 1] = "На 300–350 по маршруту WotLK сохраните около 40 горстей винтов и 10 обшивок из оскверненного железа, а также 80 единиц стихийного взрывчатого вещества для бомб, гранат и ракет. Одно изготовление вещества дает 4 единицы; остановитесь, достигнув нужного запаса."
            lines[#lines + 1] = "Это ориентир для указанного маршрута: проверьте выход и состав на Sirus, докупайте недостающее по мере необходимости."
            lines[#lines + 1] = ""
        end
        if p[1] == "Инженерное дело" and rank >= 350 and rank < 450 then
            if rank < 375 then
                lines[#lines + 1] = "Сначала делайте кобальтовые винты, затем взрывные пусковые устройства: последние дольше остаются желтыми. Сохраните примерно 50 горстей винтов и 24 устройства для дальнейших рецептов; выход винтов непостоянен."
            elseif rank >= 435 then
                lines[#lines + 1] = "На 435–450 ориентир — около 30 гномских армейских ножей: каждый требует 10 саронитовых слитков, нож для снятия шкур, кирку и кузнечный молот. Инструменты продаются у торговцев; с 445 рецепт зеленый и количество изделий непредсказуемо."
                lines[#lines + 1] = A.db and A.db.professionMode == "budget" and "Экономно: покупайте материалы частями и сравните их стоимость с другими доступными рецептами; если генератор или очки вам нужны, оставьте их на последние очки навыка." or "Быстро: сравните доступные эпические очки и генератор червоточины с зелеными ножами; в WotLK они остаются оранжевыми до 450, но могут потребовать дорогих материалов."
            end
            lines[#lines + 1] = ""
        end
        if p[1] == "Первая помощь" and maximum == 300 and rank >= 275 then
            lines[#lines + 1] = "Следующий разряд первой помощи: Запределье, полуостров Адского Пламени — Aresella в Соколином Дозоре (Орда) или Burko в Храме Телхамата (Альянс). Проверьте требования и доступность на Sirus."
            lines[#lines + 1] = ""
        elseif p[1] == "Первая помощь" and maximum == 375 and rank >= 350 then
            lines[#lines + 1] = "Следующий разряд первой помощи: Нордскол — Olisarra the Kind в Даларане; в Борейской тундре Nurse Applewood (Орда) или Brynna Wilson (Альянс). Проверьте требования и доступность на Sirus."
            lines[#lines + 1] = ""
        end
        if p[1] == "Первая помощь" and rank >= 390 and rank < 450 then
            lines[#lines + 1] = "На 400–450 ориентируйтесь примерно на 160–200 единиц ледяной ткани сверх материала до 400: после 430 рецепт желтый, поэтому точное количество зависит от удачи. Руководство персональное: его нужно добыть самому."
            lines[#lines + 1] = A.db and A.db.professionMode == "budget" and "Экономно: добывайте ткань и руководство одновременно с гуманоидов Зул'Драка; готовые бинты используйте или продавайте." or "Быстро: ищите руководство заранее с 390, а ткань докупите на аукционе; начиная с 400 изучите руководство и делайте плотные бинты."
            lines[#lines + 1] = ""
        end
        if p[1] == "Кулинария" and rank >= 400 and rank < 450 then
            lines[#lines + 1] = "Рецепты продают Derek Odds (Альянс) и Misensi (Орда) в Даларане за 3 кулинарных знака; знаки дают ежедневные задания у Katherine Lee или Awilo Lon'gomba. Северные пряности можно получить за задания, обменять за знак или купить на аукционе."
            lines[#lines + 1] = A.db and A.db.professionMode == "budget" and "Экономно: сравните цены мяса и рыбы до покупки рецепта, добывайте сырье или ловите рыбу сами." or "Быстро: начните ежедневные задания заранее, купите пряности и доступное сырье на аукционе; проверьте цвет изученного рецепта."
            if rank >= 425 then
                lines[#lines + 1] = "После 425 сравните Small Feast и Gigantic Feast с уже изученными блюдами. В WotLK пиры оранжевые на 425–434 и желтые на 435–454; желтый цвет не гарантирует очко за каждое приготовление. На Sirus проверьте цвет в книге профессии."
                lines[#lines + 1] = "На один Small Feast: 2 Rhino Meat, 2 Glacial Salmon, 2 Nettlefish и 1 Northern Spices. На один Gigantic Feast: 2 Chunk o' Mammoth, 2 Deep Sea Monsterbelly, 2 Rockfin Grouper и 1 Northern Spices. Сравните стоимость полного набора до покупки рецепта."
            end
            lines[#lines + 1] = ""
        end
        if p[1] == "Кузнечное дело" and rank >= 390 and rank < 416 then
            lines[#lines + 1] = "Альтернатива на 390–416: Reinforced Cobalt Chestpiece на 390–400 и 405–416, а на 400–405 — Horned Cobalt Helm. Чертеж нагрудника добывается с Venture Co. Excavator в Низине Шолазар; проверьте его доступность на Sirus."
            lines[#lines + 1] = "Для полного отрезка 390–416 ориентир по гайду: рецепты наставника — около 120 Cobalt Bar, 107 Saronite Bar и 22 Crystallized Air; с нагрудником — около 208 Cobalt Bar и 44 Crystallized Water. Для уже начатого этапа понадобится меньше; расход зависит от повышения навыка."
            lines[#lines + 1] = A.db and A.db.professionMode == "budget" and "Экономно: сравните стоимость обоих наборов и чертежа на аукционе; добыча чертежа требует времени. Покупайте материалы частями." or "Быстро: используйте изученные рецепты наставника, если не хотите искать чертеж; если он уже есть, сравните доступность материалов обоих вариантов."
            lines[#lines + 1] = "Источник: wow-professions.com/wotlk/blacksmithing-leveling-guide-wotlk-classic"
            lines[#lines + 1] = ""
        end
        if p[1] == "Кожевничество" and rank >= 420 and rank < 450 then
            lines[#lines + 1] = "Рецепты Overcast и Trollwoven Girdle продает Braeg Stoutbeard в Даларане; рецепт пояса стоит 2 арктических меха. У него же можно обменять 10 тяжелых борейских кож на 1 мех."
            if rank < 440 then
                lines[#lines + 1] = "Для ориентира на 435–440 по гайду нужно около 10 арктических мехов, 5 замерзших сфер и 10 нерубских панцирей или ледяных драконьих чешуй; желтый рецепт может потребовать больше."
            else
                lines[#lines + 1] = "Для ориентира на 440–450: около 100 тяжелых борейских кож, 50 извечных огней, 50 извечных теней и 10 замерзших сфер на Trollwoven Girdle; проверьте рецепт и цены перед покупкой."
            end
            lines[#lines + 1] = A.db and A.db.professionMode == "budget" and "Экономно: сравните цену меха с обменом на кожу, а также материалы пояса и альтернативных рецептов; покупайте частями." or "Быстро: заранее приобретите рецепт и материалы на текущий этап; если ингредиентов не хватает, сравните доступные альтернативы у Braeg."
            lines[#lines + 1] = ""
        end
        if p[1] == "Ювелирное дело" and (rank < 35 or (rank >= 50 and rank < 80) or (rank >= 150 and rank < 180) or (rank >= 225 and rank < 250) or (rank >= 325 and rank < 335)) then
            if rank < 35 then
                lines[#lines + 1] = "Ориентир для маршрута WotLK: до 35 сделайте проволоку и сохраните ее; всего может понадобиться около 55 Delicate Copper Wire для колец на 35–100. Недостающее изготовьте позже."
            elseif rank < 80 then
                lines[#lines + 1] = "Ориентир: до 80 делайте Bronze Setting и сохраняйте; для Gloom Band и Pendant of the Agate Shield далее понадобится около 50 оправ. Точное число зависит от альтернативных колец и подвесок."
            elseif rank < 180 then
                lines[#lines + 1] = "Ориентир: сохраните Mithril Filigree; около 40 штук можно сделать на этом этапе, но для Engraved Truesilver Ring и Aquamarine Pendant of the Warrior может понадобиться около 71. При выборе колец из цитрина расход меньше."
            elseif rank < 250 then
                lines[#lines + 1] = "Ориентир: сохраняйте Thorium Setting; для маршрута через Ruby Pendant, Simple Opal Ring, Diamond Focus Ring и Emerald Lion Ring понадобится около 56. Остановитесь на 250 и изготовьте недостающее позже."
            else
                lines[#lines + 1] = "Ориентир: около 12 Mercurial Adamantite потребуют 48 Adamantite Powder и 12 Primal Earth; сохраните их для примерно 12 Heavy Adamantite Ring на 340–350, добавив 12 Adamantite Bar. Порошок получают при просеивании адамантитовой руды."
            end
            lines[#lines + 1] = "Количество приблизительное и зависит от рецептов и удачи. Проверьте состав и цвет рецептов на Sirus и покупайте материалы частями. Источник: wow-professions.com/wotlk/jewelcrafting-leveling-guide-wotlk-classic"
            lines[#lines + 1] = ""
        end
        if p[1] == "Ювелирное дело" and rank >= 420 and rank < 450 then
            lines[#lines + 1] = "В WotLK ледяная призма изучается у наставника с 425: на каждую нужны по одному Frozen Orb, Chalcedony, Shadow Crystal и Dark Jade. Восстановление — 20 часов; содержимое случайно, поэтому сравните цену реагентов и полученных камней. Проверьте рецепт и восстановление на Sirus."
            lines[#lines + 1] = A.db and A.db.professionMode == "budget" and "Экономно: после 425 делайте призму по мере восстановления и продавайте подходящие камни; до 425 сравните доступные огранки и Dream Signet." or "Быстро: продолжайте огранять метакамни по рецептам наставника; сравните цену камней и возможную продажу результата с Dream Signet и призмой."
            lines[#lines + 1] = ""
        end
        if p[1] == "Ювелирное дело" and rank >= 300 and rank < 320 and A.db and A.db.professionMode == "budget" then
            lines[#lines + 1] = "Экономная альтернатива: сравните цену черного алмаза с камнями Запределья и, если выгодно, ограняйте Prismatic Black Diamond. Рецепт изучается у наставника с навыка 300; в 3.3.5 он желтеет на 310, зеленеет на 315 и становится серым на 320. Проверьте доступность и цвет на Sirus."
            lines[#lines + 1] = ""
        end
        local recipes, allPriced, compareVendor, hidden = recipesFor(p)
        if not recipes then
            lines[#lines + 1] = "Откройте игровое окно этой профессии, чтобы получить рекомендации по изученным рецептам."
        elseif #recipes == 0 and hidden > 0 then
            lines[#lines + 1] = "Все видимые подходящие рецепты исключены. Нажмите «Вернуть рецепты» или проверьте фильтры окна профессии."
        elseif #recipes == 0 then
            lines[#lines + 1] = "Подходящих рецептов не видно. Сбросьте фильтры и раскройте категории рецептов; если они серые, изучите новые у наставника или найдите новые схемы."
            lines[#lines + 1] = "После «Быстрого старта» Sirus навык профессии повышается, но рецепты автоматически не изучаются. Проверьте доступные рецепты у наставника, а также схемы у торговцев, на аукционе и в добыче."
        else
            recommendedRecipe = recipes[1].name
            if hidden > 0 then lines[#lines + 1] = "Исключено видимых рецептов: " .. hidden .. ". Кнопка «Вернуть рецепты» отменяет исключения для этой профессии." end
            lines[#lines + 1] = "Кнопка «Исключить первый» убирает первый рецепт из рекомендаций до возвращения рецептов или выхода из игры."
            if A.db and A.db.professionMode == "budget" then
                if compareVendor then
                    lines[#lines + 1] = "Экономный режим: сначала меньшая стоимость замены всех материалов за одно изготовление за вычетом гарантированной выручки от продажи результата торговцу. Так учитывается ценность имеющихся запасов. Расчет по просмотренным ценам учитывает целые лоты; остатки купленных лотов не вычтены. Шанс повышения навыка не учтен, цены могут устареть."
                elseif allPriced then
                    lines[#lines + 1] = "Экономный режим: сначала меньшая стоимость недостающих материалов за одно изготовление по последним просмотренным ценам торговцев и странице лотов каждого материала, с учетом покупки целых партий. Цены могут устареть; шанс повышения навыка и продажа результата не учтены."
                else
                    lines[#lines + 1] = "Экономный режим: не хватает лотов или цен для всех рецептов. Сначала показаны рецепты с известной стоимостью недостающих материалов, затем остальные: сначала с известным количеством материалов, по числу недостающих предметов. Рецепты без цены могут оказаться дешевле. Просмотрите материалы на аукционе: запоминаются лоты последней просмотренной страницы для каждого материала до выхода из игры; расчет учитывает покупку целых лотов. Лоты без загруженных имен игрока или продавца и собственные лоты не учитываются; дождитесь загрузки и обновите страницу. Цены могут устареть; шанс повышения навыка и продажа результата не учтены."
                end
            else
                lines[#lines + 1] = "Быстрый режим: сначала оранжевые, затем желтые и зеленые рецепты. При одинаковом цвете выше те, на которые уже есть материалы по данным игры."
                lines[#lines + 1] = "Для сравнения показаны расходы на одно изготовление по просмотренным ценам с учетом целых партий и стоимость замены всех материалов, включая имеющиеся. Цены и наличие могли измениться."
            end
            if A.db and A.db.professionMode == "budget" then
                lines[#lines + 1] = "При равной стоимости недостающих материалов, цвете и готовности выше рецепты с известной и меньшей стоимостью замены всех материалов, включая имеющиеся. При учете выручки сначала сравнивается стоимость замены за ее вычетом."
            end
            lines[#lines + 1] = "Расчет также использует последние цены каждого просмотренного торговца на товары без ограничения запаса и дополнительной валюты; учитывается размер партии и сочетание с лотами. Цены и доступность торговцев могут измениться. «Сбросить цены» очищает оба источника."
            lines[#lines + 1] = "Для каждого материала учитывается только последняя просмотренная страница аукциона, а не все страницы. Собственные лоты и лоты без загруженных имен игрока или продавца исключаются; дождитесь загрузки имен и обновите страницу."
            lines[#lines + 1] = "Оранжевый рецепт надежнее желтого или зеленого. Материалы: есть / нужно на одно изготовление. Проверьте также инструменты, место и ограничения рецепта."
            if A.db and A.db.professionMode == "budget" then
                lines[#lines + 1] = "Стоимость замены — цена покупки всех материалов на одно изготовление по просмотренным ценам, включая те, что уже есть. Это помогает сравнить ценность запасов; остатки купленных лотов не вычтены."
                lines[#lines + 1] = "Чтобы убрать устаревшие данные, нажмите «Сбросить цены» и снова просмотрите материалы на аукционе."
            end
            lines[#lines + 1] = "Сравниваются только рецепты, видимые в окне профессии. Сбросьте поиск и фильтры, раскройте все категории, чтобы не пропустить более подходящий рецепт."
            lines[#lines + 1] = "Рецепты на восстановлении показаны после доступных; время обновляется при изменении окна профессии или повторном открытии помощника."
            local colors = {optimal = "оранжевый", medium = "желтый", easy = "зеленый"}
            local displayed = {}
            for i = 1, math.min(3, #recipes) do displayed[#displayed + 1] = recipes[i] end
            if A.db and A.db.professionMode == "budget" then
                local hasOrange = false
                for _, r in ipairs(displayed) do if r.difficulty == "optimal" and r.cooldown <= 0 then hasOrange = true end end
                if not hasOrange then
                    for i = 4, #recipes do
                        if recipes[i].difficulty == "optimal" and recipes[i].cooldown <= 0 then
                            displayed[#displayed + 1] = recipes[i]
                            lines[#lines + 1] = "Для сравнения также показан доступный оранжевый рецепт: он может потребовать меньше изготовлений, чем желтый или зеленый. Точный расход зависит от повышения навыка и цены материалов."
                            break
                        end
                    end
                end
            end
            for i, r in ipairs(displayed) do
                local price = ""
                if r.priced then
                    local copper = math.ceil(r.cost)
                    price = "\nНедостающие материалы: примерно " .. math.floor(copper / 10000) .. " з. " .. math.floor(copper / 100) % 100 .. " с. " .. copper % 100 .. " м."
                else
                    price = "\nСтоимость недостающих материалов неизвестна."
                end
                if r.replacementPriced then
                    local copper = math.ceil(r.replacementCost)
                    price = price .. "\nСтоимость замены всех материалов: примерно " .. math.floor(copper / 10000) .. " з. " .. math.floor(copper / 100) % 100 .. " с. " .. copper % 100 .. " м."
                else
                    price = price .. "\nСтоимость замены всех материалов неизвестна."
                end
                local available = type(r.available) == "number" and ("\nИз имеющихся материалов по данным игры: " .. r.available) or ""
                local cooldown = r.cooldown > 0 and ("\nВосстановление: примерно " .. math.ceil(r.cooldown / 60) .. " мин.") or ""
                local tools = r.tools and r.tools ~= "" and ("\nТребования: " .. r.tools) or ""
                local vendor = ""
                if r.vendorPrice then
                    local function money(copper)
                        return math.floor(copper / 10000) .. " з. " .. math.floor(copper / 100) % 100 .. " с. " .. copper % 100 .. " м."
                    end
                    vendor = "\nПродажа результата торговцу за одно изготовление: " .. money(r.vendorPrice[1])
                    if r.vendorPrice[2] > r.vendorPrice[1] then vendor = vendor .. " – " .. money(r.vendorPrice[2]) end
                    vendor = vendor .. (compareVendor and A.db and A.db.professionMode == "budget" and "; минимальная выручка учтена в сортировке." or "; в сортировке не учтена.")
                    if A.db and A.db.professionMode == "budget" and r.replacementPriced then
                        local net = r.replacementCost - r.vendorPrice[1]
                        vendor = vendor .. "\nЗамена материалов за вычетом минимальной выручки: " .. (net < 0 and "возврат " or "расход ") .. money(math.abs(net)) .. ". Это расчет на одно изготовление по просмотренным ценам; остатки купленных партий не учтены."
                    end
                end
                local shopping = r.shopping ~= "" and ("\nНе хватает на одно изготовление: " .. r.shopping) or ""
                if not r.countsKnown then shopping = shopping .. "\nКоличество некоторых материалов неизвестно; проверьте сумки." end
                if i == 1 and r.countsKnown and rank < maximum and r.cooldown <= 0 then
                    local batch = math.min(5, maximum - rank)
                    if route and rank < 450 then
                        local stage = 1
                        while route[stage + 1] and rank >= route[stage][1] do stage = stage + 1 end
                        if route[stage][1] > rank then batch = math.min(batch, route[stage][1] - rank) end
                    end
                    local needed, sources, lotDetails, batchCost, batchPriced = {}, {}, {}, 0, true
                    for _, reagent in ipairs(r.reagents) do
                        local short = math.max(0, reagent.need * batch - reagent.have)
                        if short > 0 then
                            needed[#needed + 1] = reagent.name .. " × " .. short
                            local cost, auction, merchant, sellers, lots
                            if reagent.id then cost, auction, merchant, sellers, lots = purchaseCost(reagent.id, short, true) end
                            if cost then
                                batchCost = batchCost + cost
                                local parts = {}
                                if auction > 0 then
                                    parts[#parts + 1] = "аукцион × " .. auction
                                    local descriptions = {}
                                    for _, lot in ipairs(lots) do
                                        local copper = lot[2]
                                        descriptions[#descriptions + 1] = lot[1] .. " шт. за " .. math.floor(copper / 10000) .. " з. " .. math.floor(copper / 100) % 100 .. " с. " .. copper % 100 .. " м."
                                    end
                                    table.sort(descriptions)
                                    lotDetails[#lotDetails + 1] = reagent.name .. ": " .. table.concat(descriptions, "; ")
                                end
                                if merchant > 0 then
                                    parts[#parts + 1] = "торговец × " .. merchant
                                    local names = {}
                                    for name, quantity in pairs(sellers) do names[#names + 1] = name .. " × " .. quantity end
                                    table.sort(names)
                                    if #names > 0 then parts[#parts + 1] = "у торговцев: " .. table.concat(names, ", ") end
                                end
                                sources[#sources + 1] = reagent.name .. ": " .. table.concat(parts, ", ")
                            else
                                batchPriced = false
                            end
                        end
                    end
                    shopping = shopping .. "\nНа партию из " .. batch .. (batch < 5 and " изготовления: " or " изготовлений: ") .. (#needed > 0 and ("докупить " .. table.concat(needed, ", ")) or "материалов достаточно") .. "."
                    if #needed > 0 then
                        if batchPriced then
                            local copper = math.ceil(batchCost)
                            shopping = shopping .. " Стоимость по просмотренным ценам: примерно " .. math.floor(copper / 10000) .. " з. " .. math.floor(copper / 100) % 100 .. " с. " .. copper % 100 .. " м."
                            local money = GetMoney and GetMoney()
                            if type(money) == "number" and money < copper then
                                local deficit = copper - money
                                shopping = shopping .. " На покупку не хватает примерно " .. math.floor(deficit / 10000) .. " з. " .. math.floor(deficit / 100) % 100 .. " с. " .. deficit % 100 .. " м."
                            end
                        else
                            shopping = shopping .. " Стоимость неизвестна: проверьте цены и наличие лотов."
                        end
                    end
                    if #sources > 0 then
                        shopping = shopping .. "\nПо просмотренным ценам купить: " .. table.concat(sources, "; ") .. ". Количество включает целые лоты и упаковки; цены и наличие могли измениться."
                    end
                    if #lotDetails > 0 then shopping = shopping .. "\nЛоты аукциона (цена за лот): " .. table.concat(lotDetails, "; ") .. "." end
                    shopping = shopping .. " Партия ограничена ближайшим этапом маршрута и пределом навыка. Изготовления не гарантируют столько же очков навыка; следите за цветом рецепта и уровнем."
                end
                lines[#lines + 1] = "\n" .. i .. ". " .. r.name .. " (" .. colors[r.difficulty] .. ")\n" .. (r.materials ~= "" and r.materials or "Материалы не указаны") .. shopping .. available .. tools .. cooldown .. price .. vendor
            end
            lines[#lines + 1] = "\nКогда рецепты перестанут давать навык, изучите новые у наставника или найдите схемы."
        end
    end
    if showRoute then
        local route = p[3] and gatheringRoutes[p[3]] or craftingRoutes[p[1]]
        if route then
            lines[#lines + 1] = "\nВсе этапы стандартного маршрута 1–450. Это ориентиры, а не гарантия повышения: сравнивайте рецепты, их цвет и цены в игре."
            for i, stage in ipairs(route) do
                local start = i == 1 and 1 or route[i - 1][1]
                lines[#lines + 1] = start .. "–" .. stage[1] .. ": " .. stage[2] .. "."
            end
        end
    end
    lines[#lines + 1] = "\nПодробный гайд 1–450 (английский):\nhttps://www.wow-professions.com/wotlk/" .. guideSlugs[selected] .. "-leveling-guide-wotlk-classic\nПравила Sirus могут отличаться; проверяйте требования в игре."
    if p[1] == "Рыбная ловля" or p[1] == "Кулинария" then
        lines[#lines + 1] = "\nДля одновременной прокачки рыбной ловли и кулинарии (английский):\nhttps://www.wow-professions.com/wotlk/fishing-and-cooking-leveling-guide-wotlk-classic\nСохраняйте улов для подходящих рецептов; проверяйте доступность рыбы и блюд на Sirus."
    end
    if sirusGuides[p[1]] then
        lines[#lines + 1] = "\nГайд игрока Sirus по этой профессии (1–450):\nhttps://forum.sirus.org/resources/" .. sirusGuides[p[1]] .. "\nСравнивайте рецепт и цены с текущими условиями в игре."
    end
    lines[#lines + 1] = "\nРусскоязычные гайды игроков Sirus по профессиям:\nhttps://forum.sirus.org/resources/categories/professii.7/"
    return table.concat(lines, "\n")
end

function A:OpenProfessionGuide()
    if not frame then
        frame = A.UI.Panel("SirusQuestModernProfessionGuide", UIParent)
        frame:SetSize(720, 490) frame:SetPoint("CENTER") frame:SetFrameStrata("DIALOG")
        frame:SetMovable(true) frame:EnableMouse(true) frame:RegisterForDrag("LeftButton")
        frame:SetScript("OnDragStart", function(self) self:StartMoving() end)
        frame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
        local title = A.UI.Text(frame, "GameFontNormalLarge", "Помощник профессий") title:SetPoint("TOPLEFT", 16, -15)
        local close = A.UI.Button(frame, "X", 24, function() frame:Hide() end, 20) close:SetPoint("TOPRIGHT", -10, -10)
        frame.rows = {}
        for i, p in ipairs(professions) do
            local row = A.UI.Button(frame, p[1], 205, function() selected = i redraw(true) end, 25)
            row:SetPoint("TOPLEFT", 16, -48 - (i - 1) * 29)
            frame.rows[i] = row
        end
        frame.fast = A.UI.Button(frame, "Быстро", 100, function() A.db.professionMode = "fast" redraw(true) end, 24)
        frame.fast:SetPoint("TOPLEFT", 240, -46)
        frame.budget = A.UI.Button(frame, "Экономно", 100, function() A.db.professionMode = "budget" redraw(true) end, 24)
        frame.budget:SetPoint("TOPLEFT", 350, -46)
        frame.route = A.UI.Button(frame, "Все этапы", 100, function() showRoute = not showRoute redraw() end, 24)
        frame.route:SetPoint("TOPLEFT", 460, -46)
        local resetPrices = A.UI.Button(frame, "Сбросить цены", 130, function() auctionPrices, merchantPrices = {}, {} redraw() end, 24)
        resetPrices:SetPoint("TOPLEFT", 570, -46)
        local skip = A.UI.Button(frame, "Исключить первый", 155, function()
            if recommendedRecipe then
                local profession = professions[selected][1]
                excludedRecipes[profession] = excludedRecipes[profession] or {}
                excludedRecipes[profession][recommendedRecipe] = true
                redraw()
            end
        end, 24)
        skip:SetPoint("BOTTOMLEFT", 240, 14)
        local restore = A.UI.Button(frame, "Вернуть рецепты", 155, function()
            excludedRecipes[professions[selected][1]] = nil
            redraw()
        end, 24)
        restore:SetPoint("BOTTOMLEFT", 405, 14)
        local scroll = CreateFrame("ScrollFrame", "SirusQuestModernProfessionScroll", frame, "UIPanelScrollFrameTemplate")
        scroll:SetPoint("TOPLEFT", 240, -80) scroll:SetPoint("BOTTOMRIGHT", -36, 48)
        local text = CreateFrame("EditBox", nil, scroll)
        text:SetMultiLine(true) text:SetAutoFocus(false) text:SetFontObject(ChatFontNormal)
        text:SetWidth(420) text:SetHeight(1) text:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
        scroll:SetScrollChild(text) frame.text = text frame.scroll = scroll
        frame:RegisterEvent("TRADE_SKILL_SHOW") frame:RegisterEvent("TRADE_SKILL_UPDATE")
        frame:RegisterEvent("TRADE_SKILL_CLOSE") frame:RegisterEvent("SKILL_LINES_CHANGED") frame:RegisterEvent("BAG_UPDATE")
        frame:RegisterEvent("PLAYER_MONEY")
        frame:SetScript("OnEvent", function() if frame:IsShown() then redraw() end end)
        if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "SirusQuestModernProfessionGuide") end
    end
    if not selected then
        for i, p in ipairs(professions) do
            if skillFor(p) then selected = i break end
        end
        selected = selected or 1
    end
    redraw() frame:Show()
end

redraw = function(resetScroll)
    local p = professions[selected]
    for i, row in ipairs(frame.rows) do row:SetActive(i == selected) end
    frame.fast:SetActive(not A.db or A.db.professionMode ~= "budget")
    frame.budget:SetActive(A.db and A.db.professionMode == "budget")
    frame.route:SetActive(showRoute)
    recommendedRecipe = nil
    local content = p[1] .. "\n\n" .. describe(p)
    if frame.content ~= content then
        frame.content = content
        frame.text:SetText(content)
        frame.text:HighlightText(0, 0)
    end
    if resetScroll then frame.scroll:SetVerticalScroll(0) end
end
