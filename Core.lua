local A = {
    version = "1.4.0",
    quests = {},
    byID = {},
    byTitle = {},
    wantedByNPC = {},
    npcQuests = {},
    tooltipChecked = {},
    completedQuests = {},
    lootedObjectSpots = {},
    scans = 0,
    questStateRev = 0,
}
SirusQuestModern = A

local flags = {
    highlight = true,
    icons = true,
    showCount = true,
    plateGlow = true,
    worldGlow = true,
    autoCompat = true,
    forceOwnTracker = false,
    tracker = true,
    trackerFrame = true,
    hideComplete = false,
    navigation = true,
    locked = false,
    animations = true,
    autoSelect = true,
    minimapButton = true,
    minimapPins = true,
    hookNativeTrackerNumbers = true,
    questItemButton = true,
    rewardHighlight = true,
    questToasts = true,
    autoNextSolo = true,
    partyProgress = true,
    chatWaypoints = true,
    showAllAvailableLevels = false,
    autoQuest = false,
    recordTexts = true,
    replaceMap = false,
    shareLearned = true,
    shareParty = true,
    shareGuild = true,
}

local function clamp(value, default, low, high)
    if type(value) ~= "number" or value ~= value then return default end
    return math.max(low, math.min(value, high))
end

A.Clamp = clamp

function A:ResetSettings()
    local old = self.db or {}
    SirusQuestModernDB = nil
    self:LoadSettings()
    for _, key in ipairs({ "learnedNPCs", "learnedSpawns", "learnedObjects", "learnedAvailable", "readingJournal" }) do
        if type(old[key]) == "table" then self.db[key] = old[key] end
    end
    if self.ApplyTheme then self:ApplyTheme() end
    self:ApplyWorldGlowSettings()
    self:RefreshViews()
end

function A:ApplyWorldGlowSettings()
    if not self.db or not GetCVar or not SetCVar then return end
    if self.db.worldGlow then
        -- Enable bright Sirus 3D outline ("1") on static quest world objects/items until picked up,
        -- paired with high-resolution crisp shader ("2") and subtle ground ring ("1").
        -- Automatically turn off OutlineQuestBoss when all quests in the log are already complete.
        local hasIncompleteQuest = (self.scans == 0)
        if not hasIncompleteQuest then
            for _, q in ipairs(self.quests or {}) do
                if not q.complete and not q.failed then
                    hasIncompleteQuest = true
                    break
                end
            end
        end
        local wantOutlineBoss = hasIncompleteQuest and "1" or "0"
        if GetCVar("ObjectSelectionCircle") ~= "1" then
            pcall(SetCVar, "ObjectSelectionCircle", "1")
        end
        if GetCVar("ObjectSelectionCircleQuestBoss") ~= "1" then
            pcall(SetCVar, "ObjectSelectionCircleQuestBoss", "1")
        end
        if GetCVar("OutlineQuestBoss") ~= wantOutlineBoss then
            pcall(SetCVar, "OutlineQuestBoss", wantOutlineBoss)
        end
        if GetCVar("OutlineQuality") ~= "2" then
            pcall(SetCVar, "OutlineQuality", "2")
        end
        if GetCVar("OutlineMouseover") ~= "1" then
            pcall(SetCVar, "OutlineMouseover", "1")
        end
    else
        if GetCVar("ObjectSelectionCircleQuestBoss") == "1" then
            pcall(SetCVar, "ObjectSelectionCircleQuestBoss", "0")
        end
        if GetCVar("OutlineQuestBoss") == "1" then
            pcall(SetCVar, "OutlineQuestBoss", "0")
        end
        if GetCVar("OutlineMouseover") == "1" then
            pcall(SetCVar, "OutlineMouseover", "0")
        end
    end
end

-- Suppress mouseover 3D outline on dead corpses while keeping subtle thin outline on world objects/living targets
local mouseoverOutlineGuard = CreateFrame("Frame")
mouseoverOutlineGuard:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
mouseoverOutlineGuard:SetScript("OnEvent", function()
    if not (A.db and A.db.worldGlow and GetCVar and SetCVar) then return end
    if UnitExists and UnitExists("mouseover") then
        local dead = (UnitIsDeadOrGhost and UnitIsDeadOrGhost("mouseover"))
            or (UnitIsDead and UnitIsDead("mouseover"))
            or (UnitHealth and (tonumber(UnitHealth("mouseover")) or 1) <= 0)
        local want = dead and "0" or "1"
        if GetCVar("OutlineMouseover") ~= want then
            pcall(SetCVar, "OutlineMouseover", want)
        end
    elseif GetCVar("OutlineMouseover") ~= "1" then
        pcall(SetCVar, "OutlineMouseover", "1")
    end
end)

function A:LoadSettings()
    local db = type(SirusQuestModernDB) == "table" and SirusQuestModernDB or {}
    for key, value in pairs(flags) do
        if type(db[key]) ~= "boolean" then db[key] = value end
    end
    db.scale = clamp(db.scale, 1, 0.7, 1.5)
    db.alpha = clamp(db.alpha, 0.94, 0.35, 1)
    db.trackerWindowAlpha = clamp(db.trackerWindowAlpha, db.alpha, 0, 1)
    db.trackerTextAlpha = clamp(db.trackerTextAlpha, db.alpha, 0.1, 1)
    db.iconSize = math.floor(clamp(db.iconSize, 16, 12, 28) + 0.5)
    db.width = clamp(db.width, 304, 220, 460)
    db.height = clamp(db.height, 360, 160, 660)
    db.x = clamp(db.x, 32, -4000, 4000)
    db.y = clamp(db.y, -210, -4000, 4000)
    db.navX = clamp(db.navX, 0, -4000, 4000)
    db.navY = clamp(db.navY, -68, -4000, 4000)
    db.minimapAngle = clamp(db.minimapAngle, 225, 0, 360)
    if db.theme ~= "retail" and db.theme ~= "midnight" and db.theme ~= "classic" then
        db.theme = "retail"
    end
    if type(db.color) ~= "table" then db.color = {} end
    for i, value in ipairs({ 0.19, 0.90, 0.37 }) do
        db.color[i] = clamp(db.color[i], value, 0, 1)
    end
    if type(db.filters) ~= "table" then db.filters = {} end
    for _, kind in ipairs({ "mob", "npc", "object", "area", "available" }) do
        if type(db.filters[kind]) ~= "boolean" then db.filters[kind] = true end
    end
    if type(db.collapsed) ~= "table" then db.collapsed = {} end
    if type(db.targetQuests) ~= "table" then db.targetQuests = {} end
    db.pinDensity = clamp(db.pinDensity, 100, 25, 100)
    if type(db.learnedNPCs) ~= "table" then db.learnedNPCs = {} end
    if type(db.learnedSpawns) ~= "table" then db.learnedSpawns = {} end
    if type(db.learnedObjects) ~= "table" then db.learnedObjects = {} end
    if type(db.learnedAvailable) ~= "table" then db.learnedAvailable = {} end
    if type(db.readingJournal) ~= "table" then db.readingJournal = {} end
    if type(db.savedWatches) ~= "table" then db.savedWatches = {} end
    if type(db.manualUnwatch) ~= "table" then db.manualUnwatch = {} end
    if type(db.soloQuest) ~= "number" or db.soloQuest <= 0 then db.soloQuest = nil end
    -- Restore any quests that were hidden from quest lists by pre-1.3.1 solo watch removal
    if not db.watchRestoreV131 then
        db.watchRestoreV131 = true
        db.soloQuest = nil
        db.savedWatches = {}
        db.manualUnwatch = {}
    end
    self.db, SirusQuestModernDB = db, db
end

function A:IsQuestCompletedOrActive(questID)
    if not questID or questID <= 0 then return true end
    if self.byID and self.byID[questID] then return true end
    if self.completedQuests and self.completedQuests[questID] then return true end
    if type(_G.IsQuestCompleted) == "function" then
        local ok, done = pcall(_G.IsQuestCompleted, questID)
        if ok and done and done ~= 0 then return true end
    end
    return false
end

function A:RefreshCompletedQuestsCache()
    if type(GetQuestsCompleted) == "function" then
        self.completedQuests = self.completedQuests or {}
        pcall(GetQuestsCompleted, self.completedQuests)
    end
end

local function isAddonActive(name)
    if not IsAddOnLoaded then return false end
    local ok, loaded = pcall(IsAddOnLoaded, name)
    return ok and (loaded == 1 or loaded == true) or false
end

local function frameVisible(frame)
    return frame and type(frame.IsVisible) == "function" and frame:IsVisible() and true or false
end

-- Detects installed/visible third-party addons and native Sirus UI components so SQM never overlaps
-- existing UI and only injects missing quest effects.
function A:GetCompatState()
    local auto = not self.db or self.db.autoCompat ~= false
    local narci = isAddonActive("NarciUI") or type(_G.NarcissusSirusDB) == "table"
    local questie = isAddonActive("Questie") or isAddonActive("Questie-335") or isAddonActive("Questie-Sirus") or type(_G.Questie) == "table"
    local pfquest = isAddonActive("pfQuest") or isAddonActive("pfQuest-sirus") or type(_G.pfDB) == "table"
    local elvui = isAddonActive("ElvUI") or type(_G.ElvUI) == "table"
    local tomtom = isAddonActive("TomTom") or type(_G.TomTom) == "table"
    local carbonite = isAddonActive("Carbonite") or type(_G.Nx) == "table"
    local mapster = isAddonActive("Mapster")
    local pawn = isAddonActive("Pawn") or type(_G.PawnGetItemData) == "function"

    local nativeTrackerShowingQuests = false
    if frameVisible(_G.ObjectiveTrackerFrame) then
        local collapsed = _G.ObjectiveTrackerFrame.IsCollapsed and _G.ObjectiveTrackerFrame:IsCollapsed()
        if not collapsed then
            if type(GetNumQuestWatches) == "function" then
                local nw = tonumber(GetNumQuestWatches()) or 0
                local visEmpty = type(_G.VISIBLE_WATCHES) == "table" and #_G.VISIBLE_WATCHES == 0
                local hasLogQuests = self.quests and #self.quests > 0
                -- Only treat ObjectiveTrackerFrame as replacing our tracker when it actually displays active quests
                -- (or when the player truly has 0 quests in the log).
                nativeTrackerShowingQuests = (nw > 0 and not visEmpty) or not hasLogQuests
            else
                nativeTrackerShowingQuests = true
            end
        end
    elseif frameVisible(_G.WatchFrame) then
        local nw = type(GetNumQuestWatches) == "function" and (tonumber(GetNumQuestWatches()) or 0) or 1
        nativeTrackerShowingQuests = nw > 0 or not (self.quests and #self.quests > 0)
    end

    local extTracker = frameVisible(_G.Questie_BaseFrame)
        or frameVisible(_G.MonkeyQuestFrame)
        or frameVisible(_G.KalielsTrackerFrame)
        or (carbonite and frameVisible(_G.NxQuest))
        or nativeTrackerShowingQuests

    local questiePlateIcons = questie and type(_G.Questie) == "table"
        and _G.Questie.db and _G.Questie.db.profile and _G.Questie.db.profile.nameplateEnabled == true

    local questieMapPins = (questie and type(_G.Questie) == "table"
        and _G.Questie.db and _G.Questie.db.profile and _G.Questie.db.profile.enableObjectives ~= false)
        or (pfquest and type(_G.pfQuest_config) == "table" and _G.pfQuest_config["minimapnodes"] ~= "0")

    local squareMinimap = (type(_G.GetMinimapShape) == "function" and _G.GetMinimapShape() == "SQUARE")
        or (narci and type(_G.NarcissusSirusDB) == "table"
            and type(_G.NarcissusSirusDB.minimap) == "table"
            and _G.NarcissusSirusDB.minimap.enabled ~= false
            and _G.NarcissusSirusDB.minimap.square ~= false)
        or (elvui and _G.Minimap and _G.Minimap.backdrop ~= nil)

    local narciBanners = narci and type(_G.NarcissusSirusDB) == "table"
        and type(_G.NarcissusSirusDB.quests) == "table"
        and _G.NarcissusSirusDB.quests.banners == true
        and _G.NarcissusSirusDB.quests.ownBanners == true

    local extArrow = frameVisible(_G.TomTomCrazyArrow)

    local detected = {}
    if narci then detected[#detected + 1] = "NarciUI" end
    if questie then detected[#detected + 1] = "Questie" end
    if pfquest then detected[#detected + 1] = "pfQuest" end
    if elvui then detected[#detected + 1] = "ElvUI" end
    if tomtom then detected[#detected + 1] = "TomTom" end
    if carbonite then detected[#detected + 1] = "Carbonite" end
    if mapster then detected[#detected + 1] = "Mapster" end
    if pawn then detected[#detected + 1] = "Pawn" end

    local hasCompletedQuest = false
    for _, quest in ipairs(self.quests or {}) do
        if quest.complete and not quest.failed then
            hasCompletedQuest = true
            break
        end
    end

    return {
        auto = auto,
        narci = narci,
        questie = questie,
        pfquest = pfquest,
        elvui = elvui,
        tomtom = tomtom,
        pawn = pawn,
        squareMinimap = squareMinimap,
        suppressOwnTracker = auto and not (self.db and self.db.forceOwnTracker) and extTracker and not hasCompletedQuest,
        hideNativeTracker = self.db and self.db.tracker and self.db.forceOwnTracker and true or false,
        skipPlateIcons = auto and questiePlateIcons,
        skipGenericMapPins = auto and questieMapPins,
        skipToasts = auto and narciBanners,
        skipArrow = auto and extArrow and not self.customWaypoint,
        detectedList = #detected > 0 and table.concat(detected, ", ") or "нет сторонних (чистый клиент)",
    }
end

local function refreshNativeTracker()
    if QuestObjectiveTracker and type(QuestObjectiveTracker.MarkDirty) == "function" then
        pcall(QuestObjectiveTracker.MarkDirty, QuestObjectiveTracker)
    end
    if type(WatchFrame_Update) == "function" then
        pcall(WatchFrame_Update)
    end
    if QuestLogFrame and QuestLogFrame.IsShown and QuestLogFrame:IsShown() and type(QuestLog_Update) == "function" then
        pcall(QuestLog_Update)
    end
end

local function liveLogIndex(quest)
    if not quest then return nil end
    local idx = (A.GetQuestLogIndex and A:GetQuestLogIndex(quest.id)) or quest.logIndex
    if idx and idx > 0 then quest.logIndex = idx end
    return idx
end

function A:EnsureQuestsWatched()
    if not self.db or self._updatingWatches then return end
    if not (IsQuestWatched and AddQuestWatch) then return end
    self._updatingWatches = true
    if SetCVar and GetCVar then
        if GetCVar("questPOI") == "0" then pcall(SetCVar, "questPOI", "1") end
        if GetCVar("autoQuestWatch") == "0" then pcall(SetCVar, "autoQuestWatch", "1") end
    end
    local maxWatches = tonumber(_G.MAX_WATCHABLE_QUESTS) or 25
    local curWatches = GetNumQuestWatches and (tonumber(GetNumQuestWatches()) or 0) or 0
    local changed = false
    local manual = self.db.manualUnwatch or {}
    for _, q in ipairs(self.quests or {}) do
        if curWatches >= maxWatches then break end
        if not q.failed and not manual[q.id] then
            local idx = liveLogIndex(q)
            if idx and idx > 0 and not IsQuestWatched(idx) then
                local ok = pcall(AddQuestWatch, idx)
                if ok then
                    curWatches = curWatches + 1
                    changed = true
                end
            end
        end
    end
    if changed then
        refreshNativeTracker()
    end
    self._updatingWatches = false
end

-- Solo mode NEVER removes other quests from QuestWatch so 100% of quests stay in ObjectiveTrackerFrame
-- and WorldMapFrame's right-side quest list; solo filtering applies strictly to map/minimap pins & blobs.
function A:ApplyMinimapWatchState()
    if not self.db or self._updatingWatches then return end
    self:EnsureQuestsWatched()
end

function A:ClearSoloMinimap(silent)
    if not self.db or not self.db.soloQuest then return end
    self.db.soloQuest = nil
    self.db.savedWatches = {}
    self:EnsureQuestsWatched()
    if _G.WorldMapFrame and _G.WorldMapFrame.IsShown and _G.WorldMapFrame:IsShown()
        and type(_G.WorldMapFrame_UpdateQuests) == "function" then
        pcall(_G.WorldMapFrame_UpdateQuests)
    end
    if not silent then self:RefreshViews() end
end

function A:ToggleSoloMinimap(questID)
    if not self.db or not questID then return end
    -- Guard against OnClick + OnMouseUp firing on the exact same physical click (dt < 0.08s)
    local now = type(GetTime) == "function" and tonumber(GetTime()) or nil
    if now and self._lastSoloToggleTime and (now - self._lastSoloToggleTime) >= 0
        and (now - self._lastSoloToggleTime) < 0.08 and self._lastSoloToggleID == questID then
        return
    end
    if not self.byID[questID] and self.ScanQuests then self:ScanQuests() end
    if not self.byID[questID] then return end
    self._lastSoloToggleTime = now
    self._lastSoloToggleID = questID
    -- Clicking a quest number always activates the Navigation Arrow onto this quest
    self.db.navigation = true
    self.forceShowArrow = true
    self.customWaypoint = nil
    self.selected = questID
    if self.db.soloQuest == questID then
        self:ClearSoloMinimap(false)
        return
    end
    self.db.soloQuest = questID
    self:EnsureQuestsWatched()
    self:RefreshViews()
end

function A:RefreshViews()
    if self.InstallUniversalBridges then self:InstallUniversalBridges() end
    if self.RefreshTracker then self:RefreshTracker() end
    if self.RefreshPlates then self:RefreshPlates() end
    if self.RefreshMap then self:RefreshMap() end
    if self.RefreshMinimapPins then self:RefreshMinimapPins() end
    if self.RefreshNavigation then self:RefreshNavigation() end
    if self.RefreshMinimapButton then self:RefreshMinimapButton() end
end

function A:SelectQuest(id)
    if id and not self.byID[id] and self.ScanQuests then
        self:ScanQuests()
    end
    if id and not self.byID[id] then return end
    if self.selected == id then return end
    self.selected = id
    self:RefreshViews()
end

local prevSnap = {}

function A:PerformScan()
    local hadPriorScan = self.scans > 0
    if hadPriorScan then
        for k in pairs(prevSnap) do prevSnap[k] = nil end
        for _, q in ipairs(self.quests) do
            local doneMap, curMap = {}, {}
            for j, obj in ipairs(q.objectives) do
                doneMap[j] = obj.done and true or false
                curMap[j] = tonumber(obj.cur) or 0
            end
            prevSnap[q.id] = { complete = q.complete, zone = q.zone, doneMap = doneMap, curMap = curMap, points = self.MapPoints and self:MapPoints(q.id) or {} }
        end
    end

    if self.ScanQuests then self:ScanQuests() end
    self.scans = self.scans + 1

    -- Hide only the nearest known spawn for the objective whose counter changed.
    if hadPriorScan then
        for _, q in ipairs(self.quests) do
            local prev = prevSnap[q.id]
            if q.complete or q.failed then
                self.lootedObjectSpots[q.id] = nil
            elseif prev and GetCurrentMapAreaID and GetPlayerMapPosition then
                local progressed = {}
                for j, obj in ipairs(q.objectives) do
                    if (tonumber(obj.cur) or 0) > (prev.curMap[j] or 0) or (obj.done and not prev.doneMap[j]) then
                        progressed[j] = true
                    end
                end
                if next(progressed) then
                    if self.EnsureLivePlayerZone then self:EnsureLivePlayerZone() end
                    local map = GetCurrentMapAreaID()
                    local floor = GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() or 0
                    local x, y = GetPlayerMapPosition("player")
                    if map and map > 0 and type(x) == "number" and type(y) == "number" and (x ~= 0 or y ~= 0) then
                        for objIndex in pairs(progressed) do
                            local nearest, best = nil, 0.016 * 0.016
                            for _, pt in ipairs(prev.points) do
                                if (pt.kind == "mob" or pt.kind == "object") and pt.objIndex == objIndex
                                    and pt.map == map and (pt.floor or 0) == floor then
                                    local dx, dy = pt.x - x, pt.y - y
                                    local distance = dx * dx + dy * dy
                                    if distance < best then nearest, best = pt, distance end
                                end
                            end
                            if nearest then
                                local list = self.lootedObjectSpots[q.id] or {}
                                self.lootedObjectSpots[q.id] = list
                                list[#list + 1] = { map = map, floor = floor, x = nearest.x, y = nearest.y,
                                    kind = nearest.kind, objIndex = objIndex, expires = (GetTime and GetTime() or 0) + 150 }
                            end
                        end
                    end
                end
            end
        end
        for qid in pairs(self.lootedObjectSpots) do
            if not self.byID[qid] then self.lootedObjectSpots[qid] = nil end
        end
    end
    self:ApplyWorldGlowSettings()

    if hadPriorScan and self.db and self.db.questToasts and self.ShowQuestToast then
        for _, q in ipairs(self.quests) do
            local prev = prevSnap[q.id]
            if prev and not q.failed then
                if q.complete and not prev.complete then
                    self:ShowQuestToast(q.title, "Задание выполнено - готово к сдаче!", true, q.id)
                    break
                else
                    local notified = false
                    for j, obj in ipairs(q.objectives) do
                        if obj.done and not prev.doneMap[j] then
                            self:ShowQuestToast(q.title, obj.text or "Цель выполнена", false, q.id)
                            notified = true
                            break
                        end
                    end
                    if notified then break end
                end
            end
        end
    end

    if self.db and self.db.soloQuest then
        local soloID = self.db.soloQuest
        if not self.byID[soloID] then
            local prevZone = prevSnap[soloID] and prevSnap[soloID].zone
            local nextQuest = nil
            if self.db.autoNextSolo and prevZone then
                for _, q in ipairs(self.quests) do
                    if not q.complete and not q.failed and q.zone == prevZone then
                        nextQuest = q
                        break
                    end
                end
            end
            if nextQuest then
                self.db.soloQuest = nextQuest.id
                self.selected = nextQuest.id
                self:ApplyMinimapWatchState()
                if self.db.questToasts and self.ShowQuestToast then
                    self:ShowQuestToast(nextQuest.title, "Автопереход фокуса миникарты", false, nextQuest.id)
                end
            else
                self:ClearSoloMinimap(true)
            end
        else
            self.selected = soloID
            self:ApplyMinimapWatchState()
        end
    else
        self:EnsureQuestsWatched()
    end
    if self.selected and not self.byID[self.selected] then
        self.selected = nil
    end
    if not self.selected and self.db and self.db.autoSelect and #self.quests > 0 then
        for _, q in ipairs(self.quests) do
            if not q.complete and not q.failed then
                self.selected = q.id
                break
            end
        end
        if not self.selected then self.selected = self.quests[1].id end
    end
    self:RefreshViews()
end

local events = CreateFrame("Frame")
local delay
local function update(frame, elapsed)
    delay = delay - elapsed
    if delay > 0 then return end
    frame:SetScript("OnUpdate", nil)
    delay = nil
    A:PerformScan()
end

function A:QueueScan()
    if self.db and not delay then
        delay = 0.10
        events:SetScript("OnUpdate", update)
    end
end

-- Self-terminating login warmup timer so delayed server QuestLog packets are always picked up
local warmupFrame = CreateFrame("Frame")
local warmupElapsed, warmupStage = 0, 0
local function startWarmupScans()
    warmupElapsed, warmupStage = 0, 1
    warmupFrame:SetScript("OnUpdate", function(f, dt)
        warmupElapsed = warmupElapsed + (dt or 0.05)
        if warmupStage == 1 and warmupElapsed >= 0.65 then
            warmupStage = 2
            A:PerformScan()
        elseif warmupStage == 2 and warmupElapsed >= 2.20 then
            f:SetScript("OnUpdate", nil)
            warmupStage = 0
            A:PerformScan()
        end
    end)
end

local watchHooksInstalled = false
local nativePOIHooked = false
local poiDisplayHooked = false
local trackerHeaderHooked = false
local questLogHooked = false
local worldMapRowClickHooked = false

local function recordNpcAvailableQuest(questID, title, level, isDaily)
    if not A.db or not title or title == "" then return end
    if A.EnsureLivePlayerZone then A:EnsureLivePlayerZone() end
    if not (GetCurrentMapAreaID and GetPlayerMapPosition) then return end
    local map = GetCurrentMapAreaID()
    local floor = GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() or 0
    if not map or map <= 0 or floor ~= 0 then return end
    local x, y = GetPlayerMapPosition("player")
    if type(x) ~= "number" or type(y) ~= "number" or (x == 0 and y == 0) then return end
    local giver = (UnitName and (UnitName("npc") or UnitName("target"))) or "Квестодатель"
    local qid = tonumber(questID) or 0
    isDaily = isDaily and isDaily ~= 0
    if qid > 0 and A.ShareDiscovery then A:ShareDiscovery("A", qid, map, math.floor(x * 1000 + 0.5) / 10, math.floor(y * 1000 + 0.5) / 10, tonumber(level) or 1, title, giver, isDaily and 1 or 0) end
    A.db.learnedAvailable = A.db.learnedAvailable or {}
    local zoneList = A.db.learnedAvailable[map]
    if not zoneList then
        zoneList = {}
        A.db.learnedAvailable[map] = zoneList
    end
    for _, existing in ipairs(zoneList) do
        if (qid > 0 and existing.id == qid) or existing.title == title then
            if qid > 0 then existing.id = qid end
            existing.x = math.floor(x * 1000 + 0.5) / 10
            existing.y = math.floor(y * 1000 + 0.5) / 10
            existing.giver = giver
            existing.level = tonumber(level) or existing.level or 1
            existing.daily = isDaily and true or existing.daily
            return
        end
    end
    zoneList[#zoneList + 1] = {
        id = qid,
        title = title,
        level = tonumber(level) or (UnitLevel and UnitLevel("player")) or 1,
        x = math.floor(x * 1000 + 0.5) / 10,
        y = math.floor(y * 1000 + 0.5) / 10,
        giver = giver,
        daily = isDaily and true or false,
    }
end

local function resolveQuestIDFromLogIndex(questIndex)
    if type(questIndex) ~= "number" or questIndex <= 0 or not GetQuestLogTitle then return nil end
    local _, _, _, _, isHeader, _, _, _, qid = GetQuestLogTitle(questIndex)
    if isHeader and isHeader ~= 0 then return nil end
    qid = tonumber(qid)
    if (not qid or qid <= 0) and GetQuestLink then
        local link = GetQuestLink(questIndex)
        if type(link) == "string" then qid = tonumber(link:match("Hquest:(%d+)")) end
    end
    return (qid and qid > 0) and qid or nil
end

local poiSelectHooked = false

local function bindTrackerPOIButton(btn)
    if not btn or not btn.SetScript then return end
    if btn._sqmClickFn and btn.GetScript and btn:GetScript("OnClick") == btn._sqmClickFn then
        return
    end
    local prevClick = btn.GetScript and btn:GetScript("OnClick")
    local wrapper
    wrapper = function(self, mouseBtn)
        local qid = tonumber(self.questId) or tonumber(self._sqmQuestId)
        if (not qid or qid <= 0) and self.quest and self.quest.questId then
            qid = tonumber(self.quest.questId)
        end
        if (not qid or qid <= 0) and self.GetParent and self:GetParent() then
            qid = tonumber(self:GetParent().questId) or tonumber(self:GetParent().id)
        end
        -- Selected yellow number uses poi<Parent>_Swap which always represents the currently selected/solo quest
        if (not qid or qid <= 0) and self._name and tostring(self._name):find("_Swap", 1, true) then
            qid = (A.db and A.db.soloQuest) or A.selected
        elseif (not qid or qid <= 0) and self.GetName and self:GetName() and tostring(self:GetName()):find("_Swap", 1, true) then
            qid = (A.db and A.db.soloQuest) or A.selected
        end
        if A.db and A.db.hookNativeTrackerNumbers and qid and qid > 0
            and not (IsShiftKeyDown and IsShiftKeyDown()) and mouseBtn ~= "RightButton" then
            if PlaySound then pcall(PlaySound, "igMainMenuOptionCheckBoxOn") end
            A:ToggleSoloMinimap(qid)
            return
        end
        if prevClick and prevClick ~= wrapper then return prevClick(self, mouseBtn) end
        if type(_G.QuestObjectiveTrackerPOI_OnClick) == "function" then
            return _G.QuestObjectiveTrackerPOI_OnClick(self, mouseBtn)
        end
    end
    btn._sqmClickFn = wrapper
    btn:SetScript("OnClick", wrapper)
end

local function hookNarciQuestLogRows()
    local nFrame = _G.NarcissusSirus_QuestLog
    if not nFrame then return end
    if not nFrame._sqmShowHooked and nFrame.HookScript then
        nFrame._sqmShowHooked = true
        nFrame:HookScript("OnShow", function()
            A:QueueScan()
        end)
    end
    local listChild = nFrame.listChild
    if listChild and listChild.GetChildren then
        for _, child in ipairs({ listChild:GetChildren() }) do
            if child and not child._sqmRowHooked and child.HookScript then
                child._sqmRowHooked = true
                child:HookScript("OnClick", function(row)
                    if row and row.questID and row.questID > 0 then
                        A:SelectQuest(row.questID)
                    end
                end)
            end
        end
    end
end

function A:InstallUniversalBridges()
    if not watchHooksInstalled and type(hooksecurefunc) == "function" then
        watchHooksInstalled = true
        if type(RemoveQuestWatch) == "function" then
            hooksecurefunc("RemoveQuestWatch", function(questIndex)
                if A._updatingWatches or not A.db then return end
                local qid = resolveQuestIDFromLogIndex(questIndex)
                if qid then
                    A.db.manualUnwatch = A.db.manualUnwatch or {}
                    A.db.manualUnwatch[qid] = true
                end
            end)
        end
        if type(AddQuestWatch) == "function" then
            hooksecurefunc("AddQuestWatch", function(questIndex)
                if A._updatingWatches or not A.db or not A.db.manualUnwatch then return end
                local qid = resolveQuestIDFromLogIndex(questIndex)
                if qid then A.db.manualUnwatch[qid] = nil end
            end)
        end
    end

    if not nativePOIHooked and type(QuestObjectiveTrackerPOI_OnClick) == "function" then
        nativePOIHooked = true
        local origClick = QuestObjectiveTrackerPOI_OnClick
        QuestObjectiveTrackerPOI_OnClick = function(self, button)
            if A.db and A.db.hookNativeTrackerNumbers and self and self.questId
                and not (IsShiftKeyDown and IsShiftKeyDown()) and button ~= "RightButton" then
                if PlaySound then pcall(PlaySound, "igMainMenuOptionCheckBoxOn") end
                A:ToggleSoloMinimap(self.questId)
                return
            end
            return origClick(self, button)
        end
    end

    -- Also bind already-created POI buttons (including _Swap selected-quest badges!) and future POI buttons
    for _, parentName in ipairs({ "QuestObjectiveTrackerContentsFrame", "WatchFrameLines", "WorldMapQuestScrollChildFrame" }) do
        local swapBtn = _G["poi" .. parentName .. "_Swap"]
        if swapBtn then bindTrackerPOIButton(swapBtn) end
        for bType = 1, 4 do
            for bIdx = 1, 25 do
                local existing = _G["poi" .. parentName .. bType .. "_" .. bIdx]
                if existing then bindTrackerPOIButton(existing) end
            end
        end
    end
    if not poiDisplayHooked and type(hooksecurefunc) == "function" and type(_G.QuestPOI_DisplayButton) == "function" then
        poiDisplayHooked = true
        hooksecurefunc("QuestPOI_DisplayButton", function(parentName, buttonType, buttonIndex)
            if parentName == "QuestObjectiveTrackerContentsFrame"
                or parentName == "WatchFrameLines"
                or parentName == "WorldMapQuestScrollChildFrame" then
                local btn = _G["poi" .. tostring(parentName) .. tostring(buttonType) .. "_" .. tostring(buttonIndex)]
                if btn then bindTrackerPOIButton(btn) end
                local swapBtn = _G["poi" .. tostring(parentName) .. "_Swap"]
                if swapBtn then bindTrackerPOIButton(swapBtn) end
            end
        end)
    end
    if not poiSelectHooked and type(hooksecurefunc) == "function" and type(_G.QuestPOI_SelectButton) == "function" then
        poiSelectHooked = true
        hooksecurefunc("QuestPOI_SelectButton", function(poiButton)
            local qid = poiButton and (tonumber(poiButton.questId) or (poiButton.quest and tonumber(poiButton.quest.questId)))
            for _, parentName in ipairs({ "QuestObjectiveTrackerContentsFrame", "WatchFrameLines", "WorldMapQuestScrollChildFrame" }) do
                local swapBtn = _G["poi" .. parentName .. "_Swap"]
                if swapBtn then
                    if qid and qid > 0 then swapBtn._sqmQuestId = qid end
                    bindTrackerPOIButton(swapBtn)
                end
            end
        end)
    end

    -- Bridge Sirus native ObjectiveTrackerFrame block header clicks -> A:SelectQuest
    if not trackerHeaderHooked and type(hooksecurefunc) == "function"
        and type(_G.QuestObjectiveTracker) == "table"
        and type(_G.QuestObjectiveTracker.OnBlockHeaderClick) == "function" then
        trackerHeaderHooked = true
        hooksecurefunc(_G.QuestObjectiveTracker, "OnBlockHeaderClick", function(_, block)
            local qid = block and tonumber(block.id)
            if (not qid or qid <= 0) and block and block.index and GetQuestIndexForWatch then
                qid = resolveQuestIDFromLogIndex(GetQuestIndexForWatch(block.index))
            end
            if qid and qid > 0 then A:SelectQuest(qid) end
        end)
    end

    -- Bridge stock QuestLogFrame selection -> A:SelectQuest
    if not questLogHooked and type(hooksecurefunc) == "function" and type(_G.QuestLog_SetSelection) == "function" then
        questLogHooked = true
        hooksecurefunc("QuestLog_SetSelection", function(questIndex)
            local qid = resolveQuestIDFromLogIndex(questIndex)
            if qid then A:SelectQuest(qid) end
        end)
    end

    -- Handle actual quest-row clicks; SelectQuestFrame is also called by the
    -- client while rebuilding the map and would replace the user's selection.
    if not worldMapRowClickHooked and type(hooksecurefunc) == "function" and type(_G.WorldMapQuestFrame_OnMouseUp) == "function" then
        worldMapRowClickHooked = true
        hooksecurefunc("WorldMapQuestFrame_OnMouseUp", function(questFrame, button)
            if button == "RightButton" then return end
            local qid = questFrame and tonumber(questFrame.questId)
            if not qid or qid <= 0 then return end
            local swap = _G["poiWorldMapQuestScrollChildFrame_Swap"]
            local overBadge = (questFrame.ownPOI and questFrame.ownPOI.IsMouseOver and questFrame.ownPOI:IsMouseOver())
                or (swap and swap.IsShown and swap:IsShown() and swap.IsMouseOver and swap:IsMouseOver())
            if not overBadge and GetCursorPosition and questFrame.GetLeft and questFrame.GetEffectiveScale then
                local cx = GetCursorPosition()
                local scale = questFrame:GetEffectiveScale() or 1
                local left = questFrame:GetLeft()
                if cx and left and scale > 0 then
                    local relX = (cx / scale) - left
                    if relX >= -4 and relX <= 34 then
                        overBadge = true
                    end
                end
            end
            if overBadge and not (IsShiftKeyDown and IsShiftKeyDown()) then
                A:ToggleSoloMinimap(qid)
            else
                A.db.navigation = true
                A.customWaypoint = nil
                A:SelectQuest(qid)
            end
        end)
    end

    hookNarciQuestLogRows()
end

events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("QUEST_QUERY_COMPLETE")
events:RegisterEvent("QUEST_ACCEPTED")
events:RegisterEvent("QUEST_LOG_UPDATE")
events:RegisterEvent("QUEST_WATCH_UPDATE")
events:RegisterEvent("UNIT_QUEST_LOG_CHANGED")
events:RegisterEvent("PLAYER_LEVEL_UP")
events:RegisterEvent("ZONE_CHANGED_NEW_AREA")
events:RegisterEvent("PARTY_MEMBERS_CHANGED")
events:RegisterEvent("GOSSIP_SHOW")
events:RegisterEvent("QUEST_GREETING")
events:RegisterEvent("QUEST_DETAIL")
events:RegisterEvent("QUEST_PROGRESS")
events:RegisterEvent("QUEST_COMPLETE")

events:SetScript("OnEvent", function(_, event, arg)
    if event == "ADDON_LOADED" then
        if arg ~= "SirusQuestModern" then return end
        A:LoadSettings()
        if A.ApplyTheme then A:ApplyTheme() end
        if A.InitSettingsPanel then A:InitSettingsPanel() end
        if A.InitMinimapButton then A:InitMinimapButton() end
        A:InstallUniversalBridges()
    elseif event == "PLAYER_LOGIN" then
        A:InstallUniversalBridges()
        if type(QueryQuestsCompleted) == "function" then pcall(QueryQuestsCompleted) end
        startWarmupScans()
    elseif event == "PLAYER_ENTERING_WORLD" then
        A:InstallUniversalBridges()
        A:ApplyWorldGlowSettings()
        A:RefreshCompletedQuestsCache()
        startWarmupScans()
    elseif event == "QUEST_QUERY_COMPLETE" then
        A:RefreshCompletedQuestsCache()
        if A.RefreshMap then A:RefreshMap() end
        if A.RefreshTracker then A:RefreshTracker() end
        return
    elseif event == "QUEST_ACCEPTED" then
        -- Clear quest-giver waypoint if player just picked up a quest
        if A.customWaypoint and A.customWaypoint.isAvailableQuest and A.ClearCustomWaypoint then
            A:ClearCustomWaypoint()
        end
    elseif event == "GOSSIP_SHOW" then
        if type(GetGossipAvailableQuests) == "function" then
            local data = { GetGossipAvailableQuests() }
            -- 3.3.5a signature: title1, level1, isTrivial1, isDaily1, isRepeatable1, ... (5 fields per quest)
            local stride = 5
            for i = 1, #data, stride do
                if type(data[i]) == "string" then
                    recordNpcAvailableQuest(nil, data[i], data[i + 1], data[i + 3])
                end
            end
        end
        return
    elseif event == "QUEST_GREETING" then
        if type(GetNumAvailableQuests) == "function" and type(GetAvailableTitle) == "function" then
            for i = 1, (GetNumAvailableQuests() or 0) do
                local t = GetAvailableTitle(i)
                local lvl = GetAvailableLevel and GetAvailableLevel(i) or nil
                recordNpcAvailableQuest(nil, t, lvl, false)
            end
        end
        return
    elseif event == "UNIT_QUEST_LOG_CHANGED" and arg ~= "player" then
        return
    elseif event == "QUEST_WATCH_UPDATE" and A._updatingWatches then
        return
    elseif event == "QUEST_DETAIL" or event == "QUEST_PROGRESS" or event == "QUEST_COMPLETE" then
        if event == "QUEST_DETAIL" and GetTitleText then
            local qid = GetQuestID and GetQuestID() or nil
            recordNpcAvailableQuest(qid, GetTitleText(), nil, QuestIsDaily and QuestIsDaily())
        end
        if A.AutoQuestEvent then A:AutoQuestEvent(event) end
        return
    end
    A:QueueScan()
end)

-- Restore cleared spawn markers after their estimated respawn time.
local respawnTimer = CreateFrame("Frame")
local respawnElapsed = 0
respawnTimer:SetScript("OnUpdate", function(_, dt)
    respawnElapsed = respawnElapsed + (dt or 0)
    if respawnElapsed < 1 then return end
    respawnElapsed = 0
    local now, changed = GetTime and GetTime() or 0, false
    for id, spots in pairs(A.lootedObjectSpots) do
        for i = #spots, 1, -1 do
            if spots[i].expires and spots[i].expires <= now then
                table.remove(spots, i)
                changed = true
            end
        end
        if #spots == 0 then A.lootedObjectSpots[id] = nil end
    end
    if changed then A:RefreshViews() end
end)
