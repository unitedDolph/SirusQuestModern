local A = SirusQuestModern
local U = A.UI

local window, categoryPanel, minimapBtn
local refreshers = {}

local COLOR_PRESETS = {
    { "Изумрудный", 0.19, 0.90, 0.37 },
    { "Золотой",    0.96, 0.78, 0.24 },
    { "Бирюзовый",  0.22, 0.84, 0.94 },
    { "Алый",       0.95, 0.34, 0.32 },
}

local THEME_LIST = {
    { "retail",   "Retail Gold" },
    { "midnight", "Midnight" },
    { "classic",  "Classic" },
}

local function notifyChange(themeChanged)
    if themeChanged and A.ApplyTheme then A:ApplyTheme() end
    A:RefreshViews()
    A:RefreshSettingsUI()
end

local function addSectionHeader(parent, text, x, y, width)
    local w = width or 248
    local fs = U.Text(parent, "GameFontNormal", text)
    fs:SetPoint("TOPLEFT", x, y)
    fs:SetTextColor(0.98, 0.85, 0.48)
    local line = parent:CreateTexture(nil, "ARTWORK")
    line:SetHeight(1)
    line:SetPoint("TOPLEFT", x, y - 16)
    line:SetWidth(w)
    line:SetTexture(0.50, 0.40, 0.20, 0.45)
    return y - 24
end

local function addToggle(parent, label, x, y, getter, setter, width)
    local w = width or 248
    local row = CreateFrame("Button", nil, parent)
    row:SetSize(w, 22)
    row:SetPoint("TOPLEFT", x, y)

    local box = CreateFrame("Frame", nil, row, "SirusQuestModernPanelTemplate")
    box:SetSize(16, 16)
    box:SetPoint("LEFT", 0, 0)
    if box.SetBackdropColor then box:SetBackdropColor(0.08, 0.09, 0.12, 0.95) end
    if box.SetBackdropBorderColor then box:SetBackdropBorderColor(0.52, 0.42, 0.22, 0.88) end

    local mark = box:CreateTexture(nil, "OVERLAY")
    mark:SetPoint("TOPLEFT", 3, -3)
    mark:SetPoint("BOTTOMRIGHT", -3, 3)
    mark:SetTexture(0.28, 0.90, 0.48, 0.95)

    local text = U.Text(row, "GameFontHighlightSmall", label)
    text:SetPoint("LEFT", box, "RIGHT", 8, 0)
    text:SetWidth(w - 26)

    local function sync()
        if getter() then
            mark:Show()
            text:SetTextColor(0.96, 0.94, 0.88)
        else
            mark:Hide()
            text:SetTextColor(0.62, 0.65, 0.72)
        end
    end

    row:SetScript("OnClick", function()
        setter(not getter())
        notifyChange(false)
    end)

    refreshers[#refreshers + 1] = sync
    sync()
    return y - 21
end

local function addStepper(parent, label, x, y, getter, setter, step, minV, maxV, formatter, width)
    local w = width or 248
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(w, 24)
    row:SetPoint("TOPLEFT", x, y)

    local text = U.Text(row, "GameFontHighlightSmall", label)
    text:SetPoint("LEFT", 0, 0)
    text:SetWidth(w - 116)
    text:SetTextColor(0.88, 0.90, 0.94)

    local minus = U.Button(row, "-", 24, function()
        local v = A.Clamp(getter() - step, getter(), minV, maxV)
        setter(v)
        notifyChange(false)
    end, 20)
    minus:SetPoint("RIGHT", -84, 0)

    local valText = U.Text(row, "GameFontNormalSmall", "")
    if valText.SetJustifyH then valText:SetJustifyH("CENTER") end
    valText:SetPoint("RIGHT", -28, 0)
    valText:SetWidth(52)

    local plus = U.Button(row, "+", 24, function()
        local v = A.Clamp(getter() + step, getter(), minV, maxV)
        setter(v)
        notifyChange(false)
    end, 20)
    plus:SetPoint("RIGHT", 0, 0)

    local function sync()
        local v = getter()
        valText:SetText(formatter and formatter(v) or tostring(v))
    end

    refreshers[#refreshers + 1] = sync
    sync()
    return y - 25
end

local function openColorPicker()
    if not ColorPickerFrame then return end
    local r, g, b = unpack(A.db.color)
    ColorPickerFrame.hasOpacity = false
    ColorPickerFrame.previousValues = { r, g, b }
    ColorPickerFrame.func = function()
        local nr, ng, nb = ColorPickerFrame:GetColorRGB()
        A.db.color[1], A.db.color[2], A.db.color[3] = nr, ng, nb
        notifyChange(false)
    end
    ColorPickerFrame.cancelFunc = function(prev)
        if type(prev) == "table" then
            A.db.color[1], A.db.color[2], A.db.color[3] = prev[1], prev[2], prev[3]
            notifyChange(false)
        end
    end
    if ColorPickerFrame.SetColorRGB then
        ColorPickerFrame:SetColorRGB(r, g, b)
    end
    ColorPickerFrame:Hide()
    ColorPickerFrame:Show()
end

local function addColorRow(parent, x, y)
    local colorLabel = U.Text(parent, "GameFontHighlightSmall", "Цвет полоски:")
    colorLabel:SetPoint("TOPLEFT", x, y - 4)
    colorLabel:SetTextColor(0.86, 0.88, 0.92)

    local swatch = CreateFrame("Button", nil, parent, "SirusQuestModernPanelTemplate")
    swatch:SetSize(24, 18)
    swatch:SetPoint("TOPLEFT", x + 88, y - 2)
    local swatchFill = swatch:CreateTexture(nil, "OVERLAY")
    swatchFill:SetPoint("TOPLEFT", 2, -2)
    swatchFill:SetPoint("BOTTOMRIGHT", -2, 2)
    swatchFill:SetTexture("Interface\\Buttons\\WHITE8X8")
    swatch:SetScript("OnClick", openColorPicker)
    refreshers[#refreshers + 1] = function()
        swatchFill:SetVertexColor(unpack(A.db.color))
    end

    local px = x + 118
    for _, preset in ipairs(COLOR_PRESETS) do
        local pb = CreateFrame("Button", nil, parent, "SirusQuestModernPanelTemplate")
        pb:SetSize(28, 18)
        pb:SetPoint("TOPLEFT", px, y - 2)
        local pf = pb:CreateTexture(nil, "OVERLAY")
        pf:SetPoint("TOPLEFT", 2, -2)
        pf:SetPoint("BOTTOMRIGHT", -2, 2)
        pf:SetTexture(preset[2], preset[3], preset[4], 1)
        pb:SetScript("OnClick", function()
            A.db.color[1], A.db.color[2], A.db.color[3] = preset[2], preset[3], preset[4]
            notifyChange(false)
        end)
        px = px + 32
    end
    return y - 28
end

local function addThemeRow(parent, x, y)
    local themeButtons = {}
    local tx = x
    for _, item in ipairs(THEME_LIST) do
        local key, label = item[1], item[2]
        local tb = U.Button(parent, label, 80, function()
            A.db.theme = key
            notifyChange(true)
        end, 20)
        tb:SetPoint("TOPLEFT", tx, y - 2)
        themeButtons[key] = tb
        tx = tx + 84
    end
    refreshers[#refreshers + 1] = function()
        for key, tb in pairs(themeButtons) do
            tb:SetActive(A.db.theme == key)
        end
    end
    return y - 28
end

local function populateLeftControls(parent, x, y, width)
    y = addSectionHeader(parent, "Подсветка мобов и объектов в мире", x, y, width)
    y = addToggle(parent, "Подсвечивать полоски здоровья мобов", x, y,
        function() return A.db.highlight end,
        function(v) A.db.highlight = v end, width)
    y = addToggle(parent, "Свечение снизу и контур объектов (Retail)", x, y,
        function() return A.db.worldGlow end,
        function(v)
            A.db.worldGlow = v
            if A.ApplyWorldGlowSettings then A:ApplyWorldGlowSettings() end
        end, width)
    y = addToggle(parent, "Показывать значок задания над мобом", x, y,
        function() return A.db.icons end,
        function(v) A.db.icons = v end, width)
    y = addToggle(parent, "Показывать остаток необходимых убийств", x, y,
        function() return A.db.showCount end,
        function(v) A.db.showCount = v end, width)
    y = addStepper(parent, "Размер значка", x, y,
        function() return A.db.iconSize end,
        function(v) A.db.iconSize = math.floor(v + 0.5) end,
        2, 12, 28, function(v) return v .. " px" end, width)
    y = addColorRow(parent, x, y)

    y = addSectionHeader(parent, "Трекер и Совместимость с аддонами", x, y - 4, width)
    y = addToggle(parent, "Учитывать другие аддоны", x, y,
        function() return A.db.autoCompat ~= false end,
        function(v) A.db.autoCompat = v end, width)
    y = addToggle(parent, "Всегда показывать трекер аддона", x, y,
        function() return A.db.forceOwnTracker and true or false end,
        function(v) A.db.forceOwnTracker = v end, width)
    y = addToggle(parent, "Показывать панель трекера", x, y,
        function() return A.db.tracker end,
        function(v) A.db.tracker = v end, width)
    y = addToggle(parent, "Показывать рамку и фон трекера", x, y,
        function() return A.db.trackerFrame end,
        function(v) A.db.trackerFrame = v end, width)
    y = addToggle(parent, "Скрывать готовые задания на карте", x, y,
        function() return A.db.hideComplete end,
        function(v) A.db.hideComplete = v end, width)
    y = addToggle(parent, "Прогресс группы по заданиям", x, y,
        function() return A.db.partyProgress end,
        function(v) A.db.partyProgress = v A:QueueScan() end, width)
    y = addToggle(parent, "Подсветка самой выгодной награды", x, y,
        function() return A.db.rewardHighlight end,
        function(v) A.db.rewardHighlight = v if A.UpdateRewardHighlights then A:UpdateRewardHighlights() end end, width)
    y = addToggle(parent, "Уведомлять о прогрессе задания", x, y,
        function() return A.db.questToasts end,
        function(v) A.db.questToasts = v end, width)
    y = addToggle(parent, "Автоматически выбирать следующее задание", x, y,
        function() return A.db.autoNextSolo end,
        function(v) A.db.autoNextSolo = v end, width)
    y = addToggle(parent, "Закрепить позицию и размер панелей", x, y,
        function() return A.db.locked end,
        function(v) A.db.locked = v end, width)
    y = addStepper(parent, "Ширина трекера", x, y,
        function() return A.db.width end,
        function(v) A.db.width = math.floor(v + 0.5) end,
        16, 220, 460, function(v) return math.floor(v + 0.5) end, width)
    y = addStepper(parent, "Высота трекера", x, y,
        function() return A.db.height end,
        function(v) A.db.height = math.floor(v + 0.5) end,
        20, 160, 660, function(v) return math.floor(v + 0.5) end, width)
    return y
end

local function populateRightControls(parent, x, y, width)
    y = addSectionHeader(parent, "Карта, Навигация и Миникарта", x, y, width)
    y = addToggle(parent, "Делиться найденными точками с группой и гильдией", x, y,
        function() return A.db.shareLearned end,
        function(v) A.db.shareLearned = v end, width)
    y = addToggle(parent, "Обмен точками с группой", x, y,
        function() return A.db.shareParty ~= false end,
        function(v) A.db.shareParty = v end, width)
    y = addToggle(parent, "Обмен точками с гильдией", x, y,
        function() return A.db.shareGuild ~= false end,
        function(v) A.db.shareGuild = v end, width)
    y = addToggle(parent, "Точки объектов и целей на миникарте", x, y,
        function() return A.db.minimapPins end,
        function(v) A.db.minimapPins = v end, width)
    y = addToggle(parent, "Показывать панель навигации", x, y,
        function() return A.db.navigation end,
        function(v) A.db.navigation = v end, width)
    y = addToggle(parent, "Путевые точки (Alt+ЛКМ / координаты чата)", x, y,
        function() return A.db.chatWaypoints end,
        function(v) A.db.chatWaypoints = v end, width)
    y = addToggle(parent, "Кнопка квестового предмета у навигатора", x, y,
        function() return A.db.questItemButton end,
        function(v) A.db.questItemButton = v end, width)
    y = addToggle(parent, "Показывать кнопку у миникарты", x, y,
        function() return A.db.minimapButton end,
        function(v) A.db.minimapButton = v end, width)
    y = addToggle(parent, "Автопринятие и сдача (Shift - пауза)", x, y,
        function() return A.db.autoQuest end,
        function(v) A.db.autoQuest = v end, width)
    y = addToggle(parent, "Сохранять тексты заданий, NPC и книг", x, y,
        function() return A.db.recordTexts end,
        function(v) A.db.recordTexts = v end, width)
    local texts = U.Button(parent, "Библиотека текстов", 200, function()
        if A.OpenReadingJournal then A:OpenReadingJournal() end
    end, 22)
    texts:SetPoint("TOPLEFT", x, y)
    y = y - 26
    local professions = U.Button(parent, "Помощник профессий", 200, function()
        if A.OpenProfessionGuide then A:OpenProfessionGuide() end
    end, 22)
    professions:SetPoint("TOPLEFT", x, y)
    y = y - 28
    y = addToggle(parent, "Фильтр карты: Квестовые мобы", x, y,
        function() return A.db.filters.mob end,
        function(v) A.db.filters.mob = v end, width)
    y = addToggle(parent, "Фильтр карты: NPC / Сдача", x, y,
        function() return A.db.filters.npc end,
        function(v) A.db.filters.npc = v end, width)
    y = addToggle(parent, "Фильтр карты: Объекты", x, y,
        function() return A.db.filters.object end,
        function(v) A.db.filters.object = v end, width)
    y = addToggle(parent, "Фильтр карты: Доступные квесты (!)", x, y,
        function() return A.db.filters.available ~= false end,
        function(v) A.db.filters.available = v end, width)

    y = addSectionHeader(parent, "Интерфейс и Стиль Retail", x, y - 4, width)
    y = addStepper(parent, "Размер окон", x, y,
        function() return A.db.scale end,
        function(v) A.db.scale = math.floor(v * 100 + 0.5) / 100 end,
        0.05, 0.70, 1.50, function(v) return string.format("%d%%", math.floor(v * 100 + 0.5)) end, width)
    y = addStepper(parent, "Непрозрачность окон", x, y,
        function() return A.db.alpha end,
        function(v) A.db.alpha = math.floor(v * 100 + 0.5) / 100 end,
        0.05, 0.35, 1.00, function(v) return string.format("%d%%", math.floor(v * 100 + 0.5)) end, width)
    y = addStepper(parent, "Непрозрачность фона трекера", x, y,
        function() return A.db.trackerWindowAlpha end,
        function(v) A.db.trackerWindowAlpha = math.floor(v * 100 + 0.5) / 100 end,
        0.05, 0, 1, function(v) return string.format("%d%%", math.floor(v * 100 + 0.5)) end, width)
    y = addStepper(parent, "Непрозрачность текста трекера", x, y,
        function() return A.db.trackerTextAlpha end,
        function(v) A.db.trackerTextAlpha = math.floor(v * 100 + 0.5) / 100 end,
        0.05, 0.10, 1, function(v) return string.format("%d%%", math.floor(v * 100 + 0.5)) end, width)
    y = addStepper(parent, "Сколько точек показывать", x, y,
        function() return A.db.pinDensity end,
        function(v) A.db.pinDensity = v end,
        25, 25, 100, function(v) return v .. "%" end, width)
    y = addToggle(parent, "Плавные анимации панелей", x, y,
        function() return A.db.animations end,
        function(v) A.db.animations = v end, width)
    y = addThemeRow(parent, x, y)
    return y
end

local function buildSettingsWindow()
    window = U.Panel("SirusQuestModernSettings", UIParent)
    window:Hide()
    window:SetFrameStrata("FULLSCREEN_DIALOG")
    window:SetSize(548, 612)
    window:SetPoint("CENTER")
    window:EnableMouse(true)
    window:SetMovable(true)
    window:SetClampedToScreen(true)
    window:RegisterForDrag("LeftButton")
    window:SetScript("OnDragStart", function(self) self:StartMoving() end)
    window:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)

    local title = U.Text(window, "GameFontNormalLarge", "Sirus Quest Modern - Настройки")
    title:SetPoint("TOPLEFT", 16, -12)
    title:SetTextColor(0.98, 0.87, 0.52)

    local ver = U.Text(window, "GameFontHighlightSmall", "v" .. (A.version or "1.1.0") .. " | Sirus 3.3.5a")
    ver:SetPoint("LEFT", title, "RIGHT", 10, 0)
    ver:SetTextColor(0.62, 0.66, 0.74)

    local close = U.Button(window, "X", 24, function() window:Hide() end, 20)
    close:SetPoint("TOPRIGHT", -10, -10)

    local controlsScroll = CreateFrame("ScrollFrame", nil, window)
    controlsScroll:SetPoint("TOPLEFT", 10, -42)
    controlsScroll:SetPoint("BOTTOMRIGHT", -10, 44)
    local controls = CreateFrame("Frame", nil, controlsScroll)
    controls:SetWidth(528)
    controlsScroll:SetScrollChild(controls)
    local leftEnd = populateLeftControls(controls, 6, -2, 248)
    local rightEnd = populateRightControls(controls, 274, -2, 248)
    controls:SetHeight(math.max(526, -math.min(leftEnd, rightEnd) + 12))
    controlsScroll:EnableMouseWheel(true)
    controlsScroll:SetScript("OnMouseWheel", function(self, delta)
        local limit = math.max(0, controls:GetHeight() - self:GetHeight())
        self:SetVerticalScroll(math.max(0, math.min(limit, self:GetVerticalScroll() - delta * 36)))
    end)

    local resetPos = U.Button(window, "Сбросить позиции", 126, function()
        A.db.x, A.db.y = 32, -210
        A.db.navX, A.db.navY = 0, -68
        A.db.minimapAngle = 225
        notifyChange(false)
    end, 22)
    resetPos:SetPoint("BOTTOMLEFT", 16, 12)

    local diagBtn = U.Button(window, "Мои точки", 104, function()
        if A.OpenLearnedJournal then A:OpenLearnedJournal() end
    end, 22)
    diagBtn:SetPoint("LEFT", resetPos, "RIGHT", 8, 0)

    local mapBtn = U.Button(window, "Открыть карту", 110, function()
        if A.OpenMap then A:OpenMap() end
    end, 22)
    mapBtn:SetPoint("LEFT", diagBtn, "RIGHT", 8, 0)

    local defaultsBtn = U.Button(window, "По умолчанию", 116, function()
        A:ResetSettings()
        A:RefreshSettingsUI()
    end, 22)
    defaultsBtn:SetPoint("BOTTOMRIGHT", -16, 12)

    if type(UISpecialFrames) == "table" then
        table.insert(UISpecialFrames, "SirusQuestModernSettings")
    end
end

function A:RefreshSettingsUI()
    for _, fn in ipairs(refreshers) do fn() end
end

function A:OpenSettings()
    if not self.db then self:LoadSettings() end
    if not window then buildSettingsWindow() end
    self:RefreshSettingsUI()
    window:SetScale(self.db.scale)
    window:Show()
    if U.FadeIn then U.FadeIn(window, 0.98) end
end

function A:ToggleSettings()
    if window and window:IsShown() then
        window:Hide()
    else
        self:OpenSettings()
    end
end

function A:InitSettingsPanel()
    if categoryPanel or not InterfaceOptions_AddCategory or not CreateFrame then return end
    categoryPanel = CreateFrame("Frame", "SirusQuestModernOptionsCategory", UIParent)
    categoryPanel.name = "Sirus Quest Modern"

    local heading = U.Text(categoryPanel, "GameFontNormalLarge", "Sirus Quest Modern")
    heading:SetPoint("TOPLEFT", 14, -12)
    heading:SetTextColor(0.98, 0.87, 0.52)

    local sub = U.Text(categoryPanel, "GameFontDisableSmall", "Прокрутка колесом мыши | /sqm - отдельное окно")
    sub:SetPoint("TOPLEFT", heading, "BOTTOMLEFT", 0, -3)

    local detachBtn = U.Button(categoryPanel, "Отдельное окно", 112, function()
        if InterfaceOptionsFrame and InterfaceOptionsFrame:IsShown() then
            InterfaceOptionsFrame:Hide()
        end
        A:OpenSettings()
    end, 20)
    detachBtn:SetPoint("TOPRIGHT", -36, -12)

    local scroll = CreateFrame("ScrollFrame", nil, categoryPanel)
    scroll:SetPoint("TOPLEFT", 10, -44)
    scroll:SetPoint("BOTTOMRIGHT", -30, 10)

    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(336, 840)
    scroll:SetScrollChild(content)
    scroll:EnableMouseWheel(true)

    local function scrollBy(deltaPx)
        local maxScroll = math.max(0, content:GetHeight() - (scroll:GetHeight() or 340))
        local nextVal = A.Clamp((scroll:GetVerticalScroll() or 0) + deltaPx, 0, 0, maxScroll)
        scroll:SetVerticalScroll(nextVal)
    end

    scroll:SetScript("OnMouseWheel", function(_, steps)
        scrollBy(-steps * 44)
    end)

    local upBtn = U.Button(categoryPanel, "^", 20, function() scrollBy(-80) end, 20)
    upBtn:SetPoint("TOPRIGHT", -8, -44)
    local downBtn = U.Button(categoryPanel, "v", 20, function() scrollBy(80) end, 20)
    downBtn:SetPoint("BOTTOMRIGHT", -8, 10)

    local y = -4
    y = populateLeftControls(content, 4, y, 320)
    y = populateRightControls(content, 4, y - 8, 320)

    local resetBtn = U.Button(content, "Сбросить позиции", 124, function()
        A.db.x, A.db.y = 32, -210
        A.db.navX, A.db.navY = 0, -68
        A.db.minimapAngle = 225
        notifyChange(false)
    end, 21)
    resetBtn:SetPoint("TOPLEFT", 4, y - 8)

    local diagBtn = U.Button(content, "Диагностика", 96, function()
        if A.OpenDebug then A:OpenDebug() end
    end, 21)
    diagBtn:SetPoint("LEFT", resetBtn, "RIGHT", 6, 0)

    local defBtn = U.Button(content, "По умолчанию", 100, function()
        A:ResetSettings()
        A:RefreshSettingsUI()
    end, 21)
    defBtn:SetPoint("LEFT", diagBtn, "RIGHT", 6, 0)

    content:SetHeight(math.abs(y) + 42)

    categoryPanel.refresh = function() A:RefreshSettingsUI() end
    categoryPanel.default = function()
        A:ResetSettings()
        A:RefreshSettingsUI()
    end
    categoryPanel:SetScript("OnShow", function() A:RefreshSettingsUI() end)
    InterfaceOptions_AddCategory(categoryPanel)
end

local function updateMinimapPosition()
    if not minimapBtn or not A.db then return end
    local compat = A.GetCompatState and A:GetCompatState() or {}
    local isSquare = compat.squareMinimap and true or false
    if minimapBtn.roundBorder and minimapBtn.squareBorder then
        if isSquare then
            minimapBtn.roundBorder:Hide()
            minimapBtn.squareBorder:Show()
        else
            minimapBtn.squareBorder:Hide()
            minimapBtn.roundBorder:Show()
        end
    end
    local rad = math.rad(A.db.minimapAngle or 225)
    local cx, cy = math.cos(rad), math.sin(rad)
    minimapBtn:ClearAllPoints()
    if isSquare then
        local halfW = math.max(66, ((Minimap.GetWidth and Minimap:GetWidth() or 140) * 0.5) + 2)
        local halfH = math.max(66, ((Minimap.GetHeight and Minimap:GetHeight() or 140) * 0.5) + 2)
        local maxAxis = math.max(math.abs(cx), math.abs(cy), 0.001)
        minimapBtn:SetPoint("CENTER", Minimap, "CENTER", (cx / maxAxis) * halfW, (cy / maxAxis) * halfH)
    else
        local radius = 80
        minimapBtn:SetPoint("CENTER", Minimap, "CENTER", cx * radius, cy * radius)
    end
end

function A:InitMinimapButton()
    if minimapBtn or not Minimap or not CreateFrame then return end
    minimapBtn = CreateFrame("Button", "SirusQuestModernMinimapButton", Minimap)
    minimapBtn:SetSize(31, 31)
    minimapBtn:SetFrameStrata("MEDIUM")
    minimapBtn:SetFrameLevel(8)
    minimapBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    minimapBtn:RegisterForDrag("LeftButton")
    minimapBtn:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local sqBorder = minimapBtn:CreateTexture(nil, "BACKGROUND")
    sqBorder:SetSize(22, 22)
    sqBorder:SetPoint("CENTER", 0, 1)
    sqBorder:SetTexture(0.68, 0.54, 0.24, 0.92)
    sqBorder:Hide()
    minimapBtn.squareBorder = sqBorder

    local bg = minimapBtn:CreateTexture(nil, "BORDER")
    bg:SetSize(20, 20)
    bg:SetPoint("CENTER", 0, 1)
    bg:SetTexture(0.05, 0.06, 0.09, 0.94)

    local icon = minimapBtn:CreateTexture(nil, "ARTWORK")
    icon:SetSize(16, 16)
    icon:SetPoint("CENTER", 0, 1)
    icon:SetTexture("Interface\\GossipFrame\\AvailableQuestIcon")

    local border = minimapBtn:CreateTexture(nil, "OVERLAY")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT", 0, 0)
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    minimapBtn.roundBorder = border

    local dragging = false
    minimapBtn:SetScript("OnDragStart", function(self)
        dragging = true
        self:SetScript("OnUpdate", function()
            if not GetCursorPosition or not Minimap.GetCenter then return end
            local mx, my = Minimap:GetCenter()
            local cx, cy = GetCursorPosition()
            local scale = Minimap:GetEffectiveScale() or 1
            if mx and my and scale > 0 then
                cx, cy = cx / scale, cy / scale
                local deg = math.deg(math.atan2(cy - my, cx - mx))
                if deg < 0 then deg = deg + 360 end
                A.db.minimapAngle = deg
                updateMinimapPosition()
            end
        end)
    end)
    minimapBtn:SetScript("OnDragStop", function(self)
        self:SetScript("OnUpdate", nil)
        dragging = false
    end)
    minimapBtn:SetScript("OnClick", function(_, button)
        if dragging then return end
        if button == "RightButton" then
            if A.ToggleMap then A:ToggleMap() end
        else
            A:ToggleSettings()
        end
    end)
    minimapBtn:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:ClearLines()
        GameTooltip:AddLine("Sirus Quest Modern", 0.98, 0.86, 0.48)
        GameTooltip:AddLine("ЛКМ: Окно настроек аддона", 0.90, 0.92, 0.96)
        GameTooltip:AddLine("ПКМ: Открыть карту мира", 0.90, 0.92, 0.96)
        GameTooltip:AddLine("Перетаскивание: Переместить по миникарте", 0.65, 0.70, 0.78)
        GameTooltip:Show()
    end)
    minimapBtn:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
    end)

    self:RefreshMinimapButton()
end

function A:RefreshMinimapButton()
    if not minimapBtn then
        if self.db and self.db.minimapButton then self:InitMinimapButton() end
        if not minimapBtn then return end
    end
    if self.db and self.db.minimapButton then
        updateMinimapPosition()
        minimapBtn:Show()
    else
        minimapBtn:Hide()
    end
end
