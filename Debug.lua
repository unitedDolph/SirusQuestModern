local A = SirusQuestModern
local U = A.UI

local debugFrame, debugBody

local function printChat(msg)
    local line = "|cffeed06b[SirusQuestModern]|r " .. tostring(msg)
    if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage(line)
    else
        print(line)
    end
end

function A:GetDiagnosticData()
    local wantedCount = 0
    for _ in pairs(self.wantedByNPC or {}) do
        wantedCount = wantedCount + 1
    end
    local learnedQuestCount, learnedSpawnCount = 0, 0
    if self.db then
        for _ in pairs(self.db.learnedNPCs or {}) do learnedQuestCount = learnedQuestCount + 1 end
        for _ in pairs(self.db.learnedSpawns or {}) do learnedSpawnCount = learnedSpawnCount + 1 end
    end
    local hasTokenAPI = type(C_NamePlate) == "table"
        and type(C_NamePlate.GetNamePlateForUnit) == "function"
        and type(C_NamePlate.GetNamePlates) == "function"
    local newPlatesCVar = GetCVar and GetCVar("nameplateEnableNew") or "n/a"
    local compat = self.GetCompatState and self:GetCompatState() or {}
    return {
        version = self.version or "1.0.0",
        cNamePlate = hasTokenAPI,
        nameplateEnableNew = tostring(newPlatesCVar),
        dbSources = self.GetDatabaseSources and self:GetDatabaseSources() or "Built-in",
        compatAddons = compat.detectedList or "нет",
        autoCompat = compat.auto ~= false,
        activeQuests = #(self.quests or {}),
        selectedQuest = self.selected,
        wantedNPCs = wantedCount,
        activePlates = self.GetActivePlateCount and self:GetActivePlateCount() or 0,
        learnedQuests = learnedQuestCount,
        learnedSpawns = learnedSpawnCount,
        scans = self.scans or 0,
        unresolved = self.hasUnresolvedObjectives and true or false,
    }
end

function A:FormatDiagnosticReport()
    local d = self:GetDiagnosticData()
    local selTitle = d.selectedQuest and self.byID[d.selectedQuest] and self.byID[d.selectedQuest].title or "нет"
    local lines = {
        string.format("Версия аддона: %s", d.version),
        string.format("C_NamePlate API (Sirus): %s (CVar nameplateEnableNew = %s)",
            d.cNamePlate and "ДОСТУПЕН" or "классический режим 3.3.5", d.nameplateEnableNew),
        string.format("Совместимость (%s): %s", d.autoCompat and "АВТО" or "РУЧНАЯ", d.compatAddons),
        string.format("Источники БД квестов: %s", d.dbSources),
        string.format("Активных заданий в журнале: %d (сканирований: %d)", d.activeQuests, d.scans),
        string.format("Выбранное задание: %s (%s)", tostring(d.selectedQuest or "-"), selTitle),
        string.format("Целевых ID мобов в кэше: %d | Подсвечено плашек сейчас: %d", d.wantedNPCs, d.activePlates),
        string.format("Изучено кастомных квестов Sirus: %d | Точек спавна: %d", d.learnedQuests, d.learnedSpawns),
        string.format("Ожидание проверки по тултипу (кастом квесты): %s", d.unresolved and "да" or "нет"),
    }
    return table.concat(lines, "\n")
end

function A:OpenDebug()
    if not debugFrame then
        debugFrame = U.Panel("SirusQuestModernDebug", UIParent)
        debugFrame:SetFrameStrata("DIALOG")
        debugFrame:SetSize(470, 256)
        debugFrame:SetPoint("CENTER", 0, 40)
        debugFrame:EnableMouse(true)
        debugFrame:SetMovable(true)
        debugFrame:SetClampedToScreen(true)
        debugFrame:RegisterForDrag("LeftButton")
        debugFrame:SetScript("OnDragStart", function(self) self:StartMoving() end)
        debugFrame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)

        local title = U.Text(debugFrame, "GameFontNormalLarge", "Диагностика Sirus Quest Modern")
        title:SetPoint("TOPLEFT", 14, -11)
        title:SetTextColor(0.98, 0.87, 0.52)

        local close = U.Button(debugFrame, "X", 24, function() debugFrame:Hide() end, 20)
        close:SetPoint("TOPRIGHT", -10, -10)

        debugBody = U.Text(debugFrame, "GameFontHighlightSmall", "")
        if debugBody.SetJustifyV then debugBody:SetJustifyV("TOP") end
        debugBody:SetPoint("TOPLEFT", 14, -38)
        debugBody:SetWidth(442)
        debugBody:SetHeight(172)

        local refreshBtn = U.Button(debugFrame, "Обновить", 88, function()
            A:PerformScan()
            debugBody:SetText(A:FormatDiagnosticReport())
        end, 21)
        refreshBtn:SetPoint("BOTTOMLEFT", 14, 11)

        local clearBtn = U.Button(debugFrame, "Очистить кэш Sirus", 136, function()
            if A.db then
                A.db.learnedNPCs = {}
                A.db.learnedSpawns = {}
                A.db.learnedObjects = {}
            end
            A:PerformScan()
            debugBody:SetText(A:FormatDiagnosticReport())
        end, 21)
        clearBtn:SetPoint("LEFT", refreshBtn, "RIGHT", 8, 0)

        if type(UISpecialFrames) == "table" then
            table.insert(UISpecialFrames, "SirusQuestModernDebug")
        end
    end
    debugBody:SetText(self:FormatDiagnosticReport())
    debugFrame:Show()
end

function A:HandleSlashCommand(input)
    local raw = type(input) == "string" and input:match("^%s*(.-)%s*$") or ""
    local cmd, rest = raw:match("^(%S+)%s*(.*)$")
    cmd = cmd and cmd:lower() or ""
    if cmd == "" or cmd == "options" or cmd == "settings" or cmd == "config" then
        self:OpenSettings()
    elseif cmd == "way" or cmd == "wp" then
        local rlow = (rest or ""):lower()
        if rlow == "clear" or rlow == "reset" or rlow == "off" then
            if self.ClearCustomWaypoint then self:ClearCustomWaypoint() end
            printChat("Путевая точка очищена.")
            return
        end
        local xStr, yStr, label = (rest or ""):match("^([%d%.]+)[%s,;]+([%d%.]+)%s*(.*)$")
        local xNum, yNum = tonumber(xStr), tonumber(yStr)
        if xNum and yNum and xNum > 0 and xNum <= 100 and yNum > 0 and yNum <= 100 and GetCurrentMapAreaID then
            local mapID = GetCurrentMapAreaID()
            local floor = GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() or 0
            if mapID and mapID > 0 and self.SetCustomWaypoint then
                self:SetCustomWaypoint(mapID, floor, xNum / 100, yNum / 100, (label and label ~= "") and label or nil)
                printChat(string.format("Путевая точка установлена: %.1f, %.1f", xNum, yNum))
            end
        else
            printChat("Использование: /sqm way 53.9 30.8 [название] или /sqm way clear")
        end
    elseif cmd == "map" then
        if self.ToggleMap then self:ToggleMap() end
    elseif cmd == "texts" then
        if self.OpenReadingJournal then self:OpenReadingJournal() end
    elseif cmd == "professions" or cmd == "prof" then
        self:OpenProfessionGuide()
    elseif cmd == "tracker" then
        local compat = self.GetCompatState and self:GetCompatState()
        if compat and compat.suppressOwnTracker then
            self.db.tracker = true
            self.db.forceOwnTracker = true
        elseif self.db.forceOwnTracker then
            self.db.forceOwnTracker = false
        else
            self.db.tracker = not self.db.tracker
        end
        self:RefreshTracker()
        printChat("Трекер SQM: " .. ((self.db.tracker and (self.db.forceOwnTracker or not (compat and compat.suppressOwnTracker))) and "показан" or "режим штатного трекера"))
    elseif cmd == "plates" or cmd == "highlight" then
        self.db.highlight = not self.db.highlight
        self:RefreshPlates()
        printChat("Подсветка nameplates: " .. (self.db.highlight and "включена" or "выключена"))
    elseif cmd == "scan" then
        self:PerformScan()
        printChat("Сканирование завершено. Активных заданий: " .. #self.quests)
    elseif cmd == "clearcache" then
        self.db.learnedNPCs = {}
        self.db.learnedSpawns = {}
        self.db.learnedObjects = {}
        self:PerformScan()
        printChat("Кэш изученных целей Sirus очищен.")
    elseif cmd == "reset" then
        self:ResetSettings()
        printChat("Настройки сброшены по умолчанию.")
    elseif cmd == "debug" or cmd == "status" then
        self:OpenDebug()
        printChat(self:FormatDiagnosticReport():gsub("\n", " | "))
    else
        printChat("Команды: /sqm, /sqm map, /sqm texts, /sqm prof, /sqm way X Y, /sqm tracker, /sqm plates, /sqm scan, /sqm debug, /sqm reset")
    end
end

-- Clickable Chat Coordinates Filter (fast-path exit in < 0.001 ms when message has no 2-digit numbers)
function A:FormatChatCoordinates(msg)
    if type(msg) ~= "string" or not (self.db and self.db.chatWaypoints) then return msg, false end
    if not msg:find("%d%d") or msg:find("|Hsqmway:", 1, true) then return msg, false end
    -- Skip messages containing hyperlinks to avoid corrupting item/quest/spell links
    if msg:find("|H", 1, true) then return msg, false end
    local changed = false
    local out = msg:gsub("(%f[%d]%d%d%.?%d?)%s*[,;]%s*(%d%d%.?%d?%f[^%d%.])", function(xs, ys)
        local x, y = tonumber(xs), tonumber(ys)
        if x and y and x >= 5 and x <= 99.9 and y >= 5 and y <= 99.9 then
            changed = true
            return string.format("|cffeed06b|Hsqmway:%s:%s|h[%s, %s]|h|r", xs, ys, xs, ys)
        end
    end)
    return out, changed
end

if type(ChatFrame_AddMessageEventFilter) == "function" then
    local function chatCoordFilter(_, _, msg, ...)
        local formatted, changed = A:FormatChatCoordinates(msg)
        if changed then return false, formatted, ... end
        return false
    end
    for _, ev in ipairs({
        "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER",
        "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER", "CHAT_MSG_GUILD", "CHAT_MSG_WHISPER", "CHAT_MSG_CHANNEL",
    }) do
        ChatFrame_AddMessageEventFilter(ev, chatCoordFilter)
    end
end

if type(SetItemRef) == "function" and not A._itemRefHooked then
    A._itemRefHooked = true
    local origSetItemRef = SetItemRef
    SetItemRef = function(link, text, button, chatFrame)
        if type(link) == "string" then
            local xs, ys = link:match("^sqmway:([%d%.]+):([%d%.]+)$")
            if xs and ys then
                local x, y = tonumber(xs), tonumber(ys)
                if x and y and GetCurrentMapAreaID and A.SetCustomWaypoint then
                    if SetMapToCurrentZone and (not WorldMapFrame or not WorldMapFrame:IsShown()) then
                        pcall(SetMapToCurrentZone)
                    end
                    local mapID = GetCurrentMapAreaID()
                    local floor = GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() or 0
                    A:SetCustomWaypoint(mapID, floor, x / 100, y / 100, string.format("Координаты чата %.1f, %.1f", x, y))
                    printChat(string.format("Навигатор направлен к точке %.1f, %.1f", x, y))
                end
                return
            end
        end
        return origSetItemRef(link, text, button, chatFrame)
    end
end

SLASH_SIRUSQUESTMODERN1 = "/sqm"
SLASH_SIRUSQUESTMODERN2 = "/sirusquest"
if type(SlashCmdList) == "table" then
    SlashCmdList["SIRUSQUESTMODERN"] = function(msg)
        A:HandleSlashCommand(msg)
    end
end
