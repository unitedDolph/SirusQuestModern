local A = SirusQuestModern
local U = A.UI
local PIN_ICON_PATH = "Interface\\AddOns\\SirusQuestModern\\PinIcon"
local AVAIL_ICON_PATH = "Interface\\GossipFrame\\AvailableQuestIcon"
local probeBlob, zoneResetNeeded
local minimapPins, native = {}, {}
local OUTDOOR_MINIMAP_RADIUS = { [0] = 116.67, [1] = 100.0, [2] = 83.33, [3] = 66.67, [4] = 50.0, [5] = 33.33 }
local INDOOR_MINIMAP_RADIUS = { [0] = 150.0, [1] = 120.0, [2] = 90.0, [3] = 60.0, [4] = 40.0, [5] = 25.0 }
local colors = {
    mob = { 0.96, 0.36, 0.28 },
    npc = { 0.30, 0.92, 0.52 },
    object = { 0.96, 0.80, 0.32 },
    area = { 1.00, 0.84, 0.30 },
    waypoint = { 0.78, 0.48, 1.00 },
    available = { 1.00, 0.84, 0.18 },
}
local labels = {
    mob = "Противник",
    npc = "Сдача / NPC",
    object = "Предмет / объект задания",
    area = "Область задания",
    waypoint = "Путевая точка",
    available = "Доступное задание",
}

-- Applies the minimalist SirusQuestModern addon icon (PinIcon.tga) to object pins,
-- with an identical obsidian+gold+'!'+emerald-arc fallback before client restart indexes PinIcon.tga
local function styleObjectAddonIcon(pin, sz, alpha)
    pin:SetSize(sz, sz)
    if pin.objGlow then pin.objGlow:Hide() end
    if not pin.sqmIcon then
        pin.sqmIcon = pin:CreateTexture(nil, "OVERLAY")
        pin.sqmIcon:SetAllPoints()
    end
    local loaded = pin.sqmIcon:SetTexture(PIN_ICON_PATH)
    if loaded then
        if pin.ring then pin.ring:Hide() end
        if pin.core then pin.core:Hide() end
        if pin.mark then pin.mark:Hide() end
        if pin.icon then pin.icon:Hide() end
        if pin.GetNormalTexture and pin:GetNormalTexture() then pin:GetNormalTexture():SetAlpha(0) end
        if pin.emblemSpear then pin.emblemSpear:Hide() end
        if pin.emblemArc then pin.emblemArc:Hide() end
        pin.sqmIcon:SetVertexColor(1, 1, 1, alpha or 1)
        pin.sqmIcon:Show()
    else
        pin.sqmIcon:Hide()
        if pin.icon then pin.icon:Hide() end
        if pin.ring then
            pin.ring:SetVertexColor(0.86, 0.68, 0.28, alpha or 0.98)
            pin.ring:Show()
        end
        if pin.core then
            pin.core:SetVertexColor(0.06, 0.08, 0.12, alpha or 0.96)
            pin.core:Show()
        end
        if pin.mark then
            pin.mark:SetTexture(0.06, 0.08, 0.12, alpha or 0.96)
            pin.mark:Show()
        end
        if pin.GetNormalTexture and pin:GetNormalTexture() then
            pin:GetNormalTexture():SetAlpha(1)
            pin:GetNormalTexture():SetVertexColor(0.86, 0.68, 0.28)
        end
        if not pin.emblemSpear then
            pin.emblemSpear = pin:CreateTexture(nil, "OVERLAY")
            pin.emblemSpear:SetTexture("Interface\\Buttons\\WHITE8X8")
            pin.emblemArc = pin:CreateTexture(nil, "OVERLAY")
            pin.emblemArc:SetTexture("Interface\\Buttons\\WHITE8X8")
        end
        pin.emblemSpear:SetSize(math.max(2, math.floor(sz * 0.20)), math.max(5, math.floor(sz * 0.46)))
        pin.emblemSpear:ClearAllPoints()
        pin.emblemSpear:SetPoint("CENTER", pin, "CENTER", 0, 1.5)
        pin.emblemSpear:SetVertexColor(1.00, 0.84, 0.30, alpha or 1)
        pin.emblemSpear:Show()

        pin.emblemArc:SetSize(math.max(6, math.floor(sz * 0.56)), 2)
        pin.emblemArc:ClearAllPoints()
        pin.emblemArc:SetPoint("BOTTOM", pin, "BOTTOM", 0, 2)
        pin.emblemArc:SetVertexColor(0.16, 0.92, 0.68, alpha or 1)
        pin.emblemArc:Show()
    end
end

local function clearCustomPinArt(pin)
    if pin.objGlow then pin.objGlow:Hide() end
    if pin.sqmIcon then pin.sqmIcon:Hide() end
    if pin.emblemSpear then pin.emblemSpear:Hide() end
    if pin.emblemArc then pin.emblemArc:Hide() end
    if pin.GetNormalTexture and pin:GetNormalTexture() then pin:GetNormalTexture():SetAlpha(1) end
end

local function floorNumber()
    return GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() or 0
end

function A:ValidMapPosition(x, y)
    return type(x) == "number" and type(y) == "number" and
        x >= 0 and x <= 1 and y >= 0 and y <= 1 and (x ~= 0 or y ~= 0)
end

local function ensureProbeBlob()
    if probeBlob ~= nil then return probeBlob end
    if not CreateFrame then probeBlob = false return false end
    local ok, b = pcall(CreateFrame, "QuestPOIFrame", nil, UIParent)
    if ok and b and type(b.DrawQuestBlob) == "function" and type(b.UpdateMouseOverTooltip) == "function" then
        b:SetSize(1000, 1000)
        b:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
        b:SetAlpha(0)
        b:EnableMouse(false)
        if b.SetFillAlpha then b:SetFillAlpha(0) end
        if b.SetBorderAlpha then b:SetBorderAlpha(0) end
        probeBlob = b
    else
        probeBlob = false
    end
    return probeBlob
end

local function stockVisible()
    return WorldMapFrame and WorldMapFrame.IsVisible and WorldMapFrame:IsVisible() and true or false
end

local function narciMapCanvasVisible()
    local nf = _G.NarcissusSirus_QuestLog
    local nc = _G.NarcissusSirus_QuestMapCanvas
    return nf and nf.IsVisible and nf:IsVisible() and nc and nc.IsVisible and nc:IsVisible() and true or false
end

local function ensureLivePlayerZone()
    if stockVisible() or narciMapCanvasVisible() then return end
    if not SetMapToCurrentZone then return end
    if zoneResetNeeded then
        zoneResetNeeded = false
        pcall(SetMapToCurrentZone)
        return
    end
    if GetPlayerMapPosition then
        local px, py = GetPlayerMapPosition("player")
        if not A:ValidMapPosition(px, py) and not (IsInInstance and select(1, IsInInstance())) then
            zoneResetNeeded = false
            pcall(SetMapToCurrentZone)
        end
    end
end

function A:EnsureLivePlayerZone()
    ensureLivePlayerZone()
end

local function readNative()
    ensureLivePlayerZone()
    if SetCVar and GetCVar and GetCVar("questPOI") == "0" then
        pcall(SetCVar, "questPOI", "1")
    end
    native = {}
    for _, q in ipairs(A.quests or {}) do q.poiNum = nil end
    if not (QuestMapUpdateAllQuests and QuestPOIUpdateIcons and
            QuestPOIGetQuestIDByVisibleIndex and QuestPOIGetIconInfo) then return end
    local map, floor = GetCurrentMapAreaID(), floorNumber()
    if not map or map < 1 then return end
    local count = QuestMapUpdateAllQuests() or 0
    QuestPOIUpdateIcons()
    local numericIdx = 0
    for i = 1, count do
        local id, index = QuestPOIGetQuestIDByVisibleIndex(i)
        if A.byID[id] then
            if not A.byID[id].complete then
                numericIdx = numericIdx + 1
                A.byID[id].poiNum = numericIdx
            end
            local _, x, y = QuestPOIGetIconInfo(id)
            if A:ValidMapPosition(x, y) then
                local complete = A.byID[id].complete
                local size = floor == 0 and A.MapSizes and A.MapSizes[map]
                native[id] = {
                    map = map,
                    floor = floor,
                    x = x,
                    y = y,
                    kind = complete and "npc" or "area",
                    label = complete and "Сдача задания" or "Область выполнения",
                    poi = true,
                    widthYards = size and size[1],
                    heightYards = size and size[2],
                }
            end
        end
    end
    -- Completed quests are not always included in the visible-index list.
    -- Ask the native map for their icon directly after refreshing its POIs.
    for _, quest in ipairs(A.quests or {}) do
        if quest.complete and not native[quest.id] then
            local _, x, y = QuestPOIGetIconInfo(quest.id)
            if A:ValidMapPosition(x, y) then
                native[quest.id] = { map = map, floor = floor, x = x, y = y,
                    kind = "npc", label = "Сдача задания", poi = true }
            end
        end
    end
    -- Keep the zone coordinates when the client stops reporting them on the continent map.
    local bounds = A.ContinentMapBounds and A.ContinentMapBounds[map]
    if not bounds or bounds[1] ~= map then
        for id, point in pairs(native) do
            A.byID[id].remotePOI = point
        end
    end
end

local function isSpotAlreadyLooted(questID, pt)
    if not pt or (pt.kind ~= "object" and pt.kind ~= "mob") then return false end
    local spots = A.lootedObjectSpots and A.lootedObjectSpots[questID]
    if not spots then return false end
    for _, s in ipairs(spots) do
        if s.map == pt.map and (s.floor or 0) == (pt.floor or 0)
            and s.kind == pt.kind and s.objIndex == pt.objIndex
            and math.abs(s.x - pt.x) < 0.00001 and math.abs(s.y - pt.y) < 0.00001 then
            return true
        end
    end
    return false
end

function A:MapPoints(id)
    local points = {}
    local quest = id and self.byID[id]
    if not quest then return points end
    local hasExactOnNativeMap = false
    local nat = native[id]
    for _, p in ipairs(self:GetPoints(id) or {}) do
        if type(p.map) == "number" and p.map > 0 and colors[p.kind] and
                self:ValidMapPosition(p.x, p.y) then
            if nat and p.map == nat.map and (p.floor or 0) == (nat.floor or 0) then
                hasExactOnNativeMap = true
            end
            if quest.complete or not isSpotAlreadyLooted(id, p) then points[#points + 1] = p end
        end
    end
    if nat then
        nat.isFallbackArea = (nat.kind == "area" and hasExactOnNativeMap) or false
        points[#points + 1] = nat
    else
        -- Fallback for quests whose POI is in another zone or wasn't read yet
        if #points == 0 and quest.remotePOI == nil then
            if not stockVisible() and not narciMapCanvasVisible()
                and GetQuestWorldMapAreaID and SetMapByID and QuestMapUpdateAllQuests and QuestPOIUpdateIcons and QuestPOIGetIconInfo then
                quest.remotePOI = false
                local qMap, qFloor = GetQuestWorldMapAreaID(id)
                if qMap and qMap > 0 then
                    local prevMap = GetCurrentMapAreaID and GetCurrentMapAreaID()
                    local prevFloor = floorNumber()
                    pcall(SetMapByID, qMap)
                    if qFloor and qFloor > 0 and SetDungeonMapLevel then pcall(SetDungeonMapLevel, qFloor) end
                    pcall(QuestMapUpdateAllQuests)
                    pcall(QuestPOIUpdateIcons)
                    local _, rx, ry = QuestPOIGetIconInfo(id)
                    local realAreaID = GetCurrentMapAreaID and GetCurrentMapAreaID() or qMap
                    if self:ValidMapPosition(rx, ry) then
                        local rSize = (not qFloor or qFloor == 0) and self.MapSizes and self.MapSizes[realAreaID]
                        quest.remotePOI = {
                            map = realAreaID,
                            floor = qFloor or 0,
                            x = rx,
                            y = ry,
                            kind = quest.complete and "npc" or "area",
                            label = quest.complete and "Сдача задания" or "Область выполнения",
                            poi = true,
                            widthYards = rSize and rSize[1],
                            heightYards = rSize and rSize[2],
                        }
                    end
                    if prevMap and prevMap > 0 then
                        pcall(SetMapByID, prevMap)
                        if prevFloor and prevFloor > 0 and SetDungeonMapLevel then pcall(SetDungeonMapLevel, prevFloor) end
                    elseif SetMapToCurrentZone then
                        pcall(SetMapToCurrentZone)
                    end
                end
            end
        end
        if type(quest.remotePOI) == "table" then
            points[#points + 1] = quest.remotePOI
        end
    end
    return points
end

local function numberPin(pin, quest, kind, size)
    clearCustomPinArt(pin)
    if pin.mark then pin.mark:Hide() end
    if pin.icon then pin.icon:Hide() end
    if pin.availTex then pin.availTex:Hide() end
    if pin.ring then pin.ring:Hide() end
    if pin.core then pin.core:Hide() end
    if pin.GetNormalTexture and pin:GetNormalTexture() then pin:GetNormalTexture():SetAlpha(0) end
    if not pin.numberBg then
        pin.numberBg = pin:CreateTexture(nil, "ARTWORK")
        pin.numberBg:SetAllPoints()
        pin.numberBg:SetTexture("Interface\\AddOns\\SirusQuestModern\\NumberPin")
        pin.number = pin:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        pin.number:SetPoint("CENTER", 0, 0)
        pin.number:SetTextColor(1, 1, 1)
    end
    pin.numberBg:SetVertexColor(1, 0.86, 0.48, 1)
    pin.number:SetText(kind == "waypoint" and "+" or (quest and tostring(quest.poiNum or quest.num or "?") or "?"))
    pin:SetSize(size, size)
    pin.numberBg:Show()
    pin.number:Show()
end

local function hideNumber(pin)
    if pin.numberBg then pin.numberBg:Hide() pin.number:Hide() end
end

function A:OpenMap()
    if not stockVisible() then
        if type(ToggleWorldMap) == "function" then ToggleWorldMap()
        elseif WorldMapFrame and ShowUIPanel then ShowUIPanel(WorldMapFrame) end
    end
    self:RefreshMap()
end

function A:ToggleMap()
    if type(ToggleWorldMap) == "function" then ToggleWorldMap()
    elseif WorldMapFrame then
        if stockVisible() and HideUIPanel then HideUIPanel(WorldMapFrame)
        elseif ShowUIPanel then ShowUIPanel(WorldMapFrame) end
    end
end

function A:ShowSelectedQuestZone()
    self:OpenMap()
    local id, level
    if self.selected and GetQuestWorldMapAreaID then id, level = GetQuestWorldMapAreaID(self.selected) end
    if (not id or id <= 0) and self.selected then
        local point = self:MapPoints(self.selected)[1]
        if point then id, level = point.map, point.floor end
    end
    if id and id > 0 and SetMapByID then
        SetMapByID(id)
        if level and level > 0 and SetDungeonMapLevel then SetDungeonMapLevel(level) end
        self:RefreshMap()
    end
end

local stockMapPins = {}
local narciMapPins = {}

local function bindAltWaypointClick(clickTarget, coordFrame)
    if not clickTarget or clickTarget._sqmAltWayHooked or not clickTarget.HookScript then return end
    clickTarget._sqmAltWayHooked = true
    clickTarget:HookScript("OnMouseUp", function(_, btn)
        if btn ~= "LeftButton" or not (A.db and A.db.chatWaypoints) then return end
        if not (IsAltKeyDown and IsAltKeyDown()) then return end
        if not (GetCursorPosition and coordFrame and coordFrame.GetLeft and coordFrame.GetTop) then return end
        local left, top = coordFrame:GetLeft(), coordFrame:GetTop()
        local w, h = coordFrame:GetWidth() or 0, coordFrame:GetHeight() or 0
        local scale = (coordFrame.GetEffectiveScale and coordFrame:GetEffectiveScale()) or 1
        if not left or not top or w <= 0 or h <= 0 or scale <= 0 then return end
        local cx, cy = GetCursorPosition()
        local nx = (cx / scale - left) / w
        local ny = (top - cy / scale) / h
        local map = GetCurrentMapAreaID and GetCurrentMapAreaID()
        if map and map > 0 and A:ValidMapPosition(nx, ny) and A.SetCustomWaypoint then
            A:SetCustomWaypoint(map, floorNumber(), nx, ny)
        end
    end)
end

local function populateOverlayPinPool(pool, prefix, host, detail, coordScale)
    local compat = A.GetCompatState and A:GetCompatState() or {}
    local map = GetCurrentMapAreaID and GetCurrentMapAreaID()
    local floor = floorNumber()
    local w = detail.GetWidth and detail:GetWidth() or 1002
    local h = detail.GetHeight and detail:GetHeight() or 668
    if not map or map < 1 or w <= 0 or h <= 0 then
        for i = 1, #pool do pool[i]:Hide() end
        return
    end

    local bounds = A.ContinentMapBounds
    local continent = floor == 0 and bounds and bounds[map]
    if not (continent and continent[1] == map) then continent = nil end
    local function project(point)
        if point.map == map and (point.floor or 0) == floor then return point.x, point.y end
        if not continent or (point.floor or 0) ~= 0 then return end
        local source = bounds[point.map]
        if not source or source[1] ~= map then return end
        local x = (source[2] + point.x * (source[3] - source[2]) - continent[2]) / (continent[3] - continent[2])
        local y = (source[4] + point.y * (source[5] - source[4]) - continent[4]) / (continent[5] - continent[4])
        if x > 0 and x < 1 and y > 0 and y < 1 then return x, y end
    end

    -- Keep Blizzard's clickable quest markers clear of our additional markers.
    local function overlapsNative(point, pinSize)
        local half = pinSize / 2
        for id, poi in pairs(native) do
            if (not A.db.soloQuest or id == A.db.soloQuest) and poi.map == map and (poi.floor or 0) == floor
                and math.abs(point.x - poi.x) * w * coordScale < half + 10
                and math.abs(point.y - poi.y) * h * coordScale < half + 10 then
                return true
            end
        end
        return false
    end

    local function acquirePin(idx)
        local p = pool[idx]
        if p then return p end
        p = CreateFrame("Button", prefix .. idx, host)
        -- Sirus can draw the map itself above the detail frame's DIALOG strata.
        -- Keep stock map markers above that canvas; ordinary tooltips use a higher level.
        p:SetFrameStrata(prefix == "SirusQuestModernWorldMapPin" and "TOOLTIP"
            or (host.GetFrameStrata and host:GetFrameStrata() or "FULLSCREEN"))
        p:SetFrameLevel((host.GetFrameLevel and host:GetFrameLevel() or 10) + 12)
        p:SetSize(14, 14)
        p.ring = p:CreateTexture(nil, "BACKGROUND")
        p.ring:SetPoint("TOPLEFT", -2, 2)
        p.ring:SetPoint("BOTTOMRIGHT", 2, -2)
        p.ring:SetTexture("Interface\\Buttons\\WHITE8X8")
        p.core = p:CreateTexture(nil, "ARTWORK")
        p.core:SetPoint("TOPLEFT", 2, -2)
        p.core:SetPoint("BOTTOMRIGHT", -2, 2)
        p.core:SetTexture("Interface\\Buttons\\WHITE8X8")
        p.availTex = p:CreateTexture(nil, "OVERLAY")
        p.availTex:SetAllPoints()
        p.availTex:Hide()
        p:SetScript("OnClick", function(self)
            if self.point and self.point.kind == "available" then
                A:SetCustomWaypoint(self.point.map, self.point.floor or 0, self.point.x, self.point.y, self.point.label, true)
                return
            end
            if self.questID then A:SelectQuest(self.questID) end
            if self.questID and self.point and A.SetNavigationPoint then
                A:SetNavigationPoint(self.questID, self.point)
            end
        end)
        p:SetScript("OnEnter", function(self)
            if not GameTooltip or not self.point then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:ClearLines()
            if self.point.kind == "available" then
                local lvl = self.point.level and ("[" .. self.point.level .. (self.point.daily and "*" or "") .. "] ") or ""
                GameTooltip:SetText(lvl .. (self.point.title or "Доступное задание"), 1, 0.88, 0.32)
                GameTooltip:AddLine("Выдаёт: " .. (self.point.giver or "Квестодатель"), 0.90, 0.94, 0.98, true)
                if self.point.source == "learned" then
                    GameTooltip:AddLine("Ранее обнаружено игроком; доступность могла измениться", 0.68, 0.72, 0.80, true)
                else
                    GameTooltip:AddLine("Данные базы; доступность на Sirus не подтверждена", 0.68, 0.72, 0.80, true)
                end
                GameTooltip:AddLine(string.format("%.1f, %.1f | ЛКМ: стрелка-навигатор", self.point.x * 100, self.point.y * 100), 0.42, 0.94, 0.58)
                GameTooltip:Show()
                return
            end
            local q = self.questID and A.byID[self.questID]
            GameTooltip:AddLine(q and q.title or "Точка задания", 0.98, 0.88, 0.48)
            GameTooltip:AddLine(self.point.label or labels[self.point.kind] or "", 0.90, 0.94, 0.98, true)
            if self.point.learned then
                GameTooltip:AddLine("Источник: изученная точка", 0.68, 0.72, 0.80)
            elseif self.point.static then
                GameTooltip:AddLine("Источник: база координат", 0.68, 0.72, 0.80)
            elseif self.point.poi then
                GameTooltip:AddLine("Источник: карта клиента", 0.68, 0.72, 0.80)
            end
            GameTooltip:AddLine(string.format("%.1f, %.1f", self.point.x * 100, self.point.y * 100), 0.55, 0.88, 0.96)
            GameTooltip:AddLine("ЛКМ: выбрать и проложить маршрут", 0.58, 0.64, 0.72, true)
            GameTooltip:Show()
        end)
        p:SetScript("OnLeave", function()
            if GameTooltip then GameTooltip:Hide() end
        end)
        pool[idx] = p
        return p
    end

    local solo = A.db.soloQuest
    local questPoints = {}
    for _, q in ipairs(A.quests or {}) do
        if q.id == A.selected or (solo and q.id == solo) or (not solo and not (A.db.hideComplete and q.complete)) then
            questPoints[q.id] = A:MapPoints(q.id)
        end
    end

    -- MapPoints also uses the probe, so prepare its results before drawing areas here.
    local probe, probedQuests = ensureProbeBlob(), {}
    if probe then
        for id, poi in pairs(native) do
            if poi.kind == "area" and poi.map == map and (poi.floor or 0) == floor
                and (not solo or id == solo) then
                if pcall(probe.DrawQuestBlob, probe, id, true) then
                    probedQuests[#probedQuests + 1] = id
                end
            end
        end
    end

    local function insideNativeArea(point)
        if not probe or #probedQuests == 0 then return false end
        local ok, logIndex, count = pcall(probe.UpdateMouseOverTooltip, probe, point.x, point.y)
        return ok and logIndex and count and count > 0
    end

    local shown = 0
    for _, q in ipairs(A.quests or {}) do
        if questPoints[q.id] then
            for _, pt in ipairs(questPoints[q.id]) do
                local x, y = project(pt)
                local displayed = x and {x = x, y = y}
                local selected = q.id == A.selected
                if displayed and ((selected and (pt.kind == "area" or pt.kind == "object" or pt.kind == "mob" or pt.kind == "npc"))
                    or (not pt.isFallbackArea and (pt.kind == "object" or pt.kind == "mob" or pt.kind == "npc")
                    and A.db.filters[pt.kind] and (not compat.skipGenericMapPins or pt.static or pt.learned or pt.kind == "npc")
                    and not overlapsNative(displayed, 15) and (pt.map ~= map or not insideNativeArea(pt)))) then
                    shown = shown + 1
                    local pin = acquirePin(shown)
                    pin.questID = q.id
                    pin.point = pt
                    pin.availTex:Hide()
                    if q.complete and pt.kind == "npc" then
                        hideNumber(pin)
                        clearCustomPinArt(pin)
                        pin.ring:Hide()
                        pin.core:Hide()
                        pin.availTex:SetTexture("Interface\\GossipFrame\\ActiveQuestIcon")
                        pin.availTex:SetVertexColor(1, 1, 1, 1)
                        pin.availTex:Show()
                        pin:SetSize(16, 16)
                    else
                        numberPin(pin, q, pt.kind, q.id == A.selected and 15 or 13)
                    end
                    pin:SetAlpha((selected or A.db.targetQuests[q.id]) and 1 or 0.55)
                    pin:ClearAllPoints()
                    pin:SetPoint("CENTER", detail, "TOPLEFT", x * w * coordScale, -y * h * coordScale)
                    pin:Show()
                end
            end
        end
    end
    if probe then
        for _, id in ipairs(probedQuests) do pcall(probe.DrawQuestBlob, probe, id, false) end
    end
    if not solo and A.db.filters and A.db.filters.available ~= false and not compat.skipGenericMapPins and A.GetAvailableQuests then
        local available = {}
        for _, aq in ipairs(A:GetAvailableQuests(map, floor)) do available[#available + 1] = aq end
        if continent then
            for zone, extent in pairs(bounds) do
                if zone ~= map and extent[1] == map then
                    for _, aq in ipairs(A:GetAvailableQuests(zone, 0)) do available[#available + 1] = aq end
                end
            end
        end
        for _, aq in ipairs(available) do
            local x, y = project(aq)
            if x and not overlapsNative({x = x, y = y}, 16) then
            shown = shown + 1
            local pin = acquirePin(shown)
            pin.questID = aq.id
            pin.point = aq
            pin:SetAlpha(1)
            hideNumber(pin)
            clearCustomPinArt(pin)
            pin.ring:Hide()
            pin.core:Hide()
            pin.availTex:SetTexture(AVAIL_ICON_PATH)
            if aq.daily then
                pin.availTex:SetVertexColor(0.35, 0.88, 1.00, 1)
            else
                pin.availTex:SetVertexColor(1, 1, 1, 1)
            end
            pin.availTex:Show()
            pin:SetSize(16, 16)
            pin:ClearAllPoints()
            pin:SetPoint("CENTER", detail, "TOPLEFT", x * w * coordScale, -y * h * coordScale)
            pin:Show()
            end
        end
    end
    local waypointX, waypointY
    if A.customWaypoint then waypointX, waypointY = project(A.customWaypoint) end
    if waypointX then
        shown = shown + 1
        local pin = acquirePin(shown)
        pin.questID = A.selected
        pin.point = A.customWaypoint
        pin:SetAlpha(1)
        numberPin(pin, nil, "waypoint", 16)
        pin:ClearAllPoints()
        pin:SetPoint("CENTER", detail, "TOPLEFT", waypointX * w * coordScale, -waypointY * h * coordScale)
        pin:Show()
    end
    for i = shown + 1, #pool do pool[i]:Hide() end
end

local stockSoloResetBtn

local function applyStockWorldMapSoloCanvasFilter()
    if not stockVisible() then
        if stockSoloResetBtn then stockSoloResetBtn:Hide() end
        return
    end
    local solo = A.db and A.db.soloQuest
    if solo and A.byID[solo] then
        -- Hide other quests' blobs & map-canvas POI pins ONLY on the map canvas (keeping right-side quest list 100% full!)
        if _G.WorldMapBlobFrame and _G.WorldMapBlobFrame.DrawQuestBlob then
            for _, q in ipairs(A.quests or {}) do
                if q.id ~= solo then
                    pcall(_G.WorldMapBlobFrame.DrawQuestBlob, _G.WorldMapBlobFrame, q.id, false)
                end
            end
        end
        for bType = 1, 4 do
            for bIdx = 1, 25 do
                local mapPoi = _G["poiWorldMapPOIFrame" .. bType .. "_" .. bIdx]
                if mapPoi and mapPoi.IsShown and mapPoi:IsShown() then
                    local qid = tonumber(mapPoi.questId) or (mapPoi.quest and tonumber(mapPoi.quest.questId))
                    if qid and qid ~= solo then
                        mapPoi:Hide()
                    end
                end
            end
        end
        local swapMapPoi = _G["poiWorldMapPOIFrame_Swap"]
        if swapMapPoi and swapMapPoi.IsShown and swapMapPoi:IsShown() then
            local sqid = tonumber(swapMapPoi.questId) or (swapMapPoi.quest and tonumber(swapMapPoi.quest.questId))
            if sqid and sqid ~= solo then swapMapPoi:Hide() end
        end
        if _G.WorldMapDetailFrame then
            if not stockSoloResetBtn then
                stockSoloResetBtn = U.Button(_G.WorldMapPOIFrame or _G.WorldMapDetailFrame, "Соло-режим: Показать все квесты", 210, function()
                    if A.ClearSoloMinimap then A:ClearSoloMinimap(false) end
                end, 22)
                stockSoloResetBtn:SetFrameStrata("FULLSCREEN_DIALOG")
                stockSoloResetBtn:SetActive(true)
            end
            stockSoloResetBtn:ClearAllPoints()
            stockSoloResetBtn:SetPoint("TOP", _G.WorldMapDetailFrame, "TOP", 0, -8)
            stockSoloResetBtn:Show()
        end
    else
        if stockSoloResetBtn then stockSoloResetBtn:Hide() end
    end
end

local function updateStockWorldMapPins()
    if _G.WorldMapFrame and not _G.WorldMapFrame._sqmHideHooked and _G.WorldMapFrame.HookScript then
        _G.WorldMapFrame._sqmHideHooked = true
        _G.WorldMapFrame:HookScript("OnHide", function()
            zoneResetNeeded = true
            if A.RefreshMap then A:RefreshMap() end
            if A.RefreshNavigation then A:RefreshNavigation() end
        end)
    end
    if _G.WorldMapDetailFrame then
        bindAltWaypointClick(_G.WorldMapButton or _G.WorldMapDetailFrame, _G.WorldMapDetailFrame)
    end
    applyStockWorldMapSoloCanvasFilter()
    local detail = _G.WorldMapDetailFrame
    -- Some Sirus clients keep WorldMapPOIFrame hidden even while the map is open.
    -- Parent our pins to the visible map canvas so they remain visible there.
    local host = detail
    if A.db and stockVisible() and host and detail then
        -- Match WorldMapFrame_DisplayQuestPOI scale factor when WorldMapPOIFrame (1.0) hosts pins over scaled WorldMapDetailFrame
        local dScale = (host ~= detail and detail.GetScale and detail:GetScale()) or 1
        populateOverlayPinPool(stockMapPins, "SirusQuestModernWorldMapPin", host, detail, dScale)
    else
        for i = 1, #stockMapPins do stockMapPins[i]:Hide() end
    end

    local narciCanvas = _G.NarcissusSirus_QuestMapCanvas
    if narciCanvas then
        bindAltWaypointClick(narciCanvas, narciCanvas)
    end
    if A.db and narciMapCanvasVisible() and narciCanvas then
        populateOverlayPinPool(narciMapPins, "SirusQuestModernNarciMapPin", narciCanvas.overlayFrame or narciCanvas, narciCanvas, 1)
    else
        for i = 1, #narciMapPins do narciMapPins[i]:Hide() end
    end
end

function A:RefreshMap()
    if not self.db then return end
    if self.db.navigation or self.db.minimapPins or stockVisible() or narciMapCanvasVisible() then
        readNative()
    else
        native = {}
    end
    if self.RefreshMinimapPins then self:RefreshMinimapPins() end
    updateStockWorldMapPins()
end

local minimapEntries = {}
local minimapDriver = CreateFrame("Frame")
local minimapElapsed = 0

local function createMinimapPin(idx)
    -- Named with "Pin" so NarciUI / MBB / SexyMap button-bag scanners never hijack quest pins
    local p = CreateFrame("Button", "SirusQuestModernMinimapPin" .. idx, Minimap)
    p:SetFrameStrata("MEDIUM")
    p:SetFrameLevel((Minimap.GetFrameLevel and Minimap:GetFrameLevel() or 2) + 7)
    p:SetSize(14, 14)

    p.ring = p:CreateTexture(nil, "BACKGROUND")
    p.ring:SetPoint("TOPLEFT", -2, 2)
    p.ring:SetPoint("BOTTOMRIGHT", 2, -2)
    p.ring:SetTexture("Interface\\Buttons\\WHITE8X8")

    p.core = p:CreateTexture(nil, "ARTWORK")
    p.core:SetPoint("TOPLEFT", 2, -2)
    p.core:SetPoint("BOTTOMRIGHT", -2, 2)
    p.core:SetTexture("Interface\\Buttons\\WHITE8X8")

    p.icon = p:CreateTexture(nil, "OVERLAY")
    p.icon:SetAllPoints()

    p:SetScript("OnClick", function(self)
        if self.questID then
            A:SelectQuest(self.questID)
            if self.point and A.SetNavigationPoint then
                A:SetNavigationPoint(self.questID, self.point)
            end
        end
    end)
    p:SetScript("OnEnter", function(self)
        if not GameTooltip or not self.point then return end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:ClearLines()
        local q = self.questID and A.byID[self.questID]
        GameTooltip:AddLine(q and q.title or "Цель задания", 0.98, 0.88, 0.48)
        GameTooltip:AddLine(self.point.label or labels[self.point.kind] or "", 0.90, 0.94, 0.98, true)
        if self.distYards then
            GameTooltip:AddLine(string.format("%s | %d ярд. (%.1f, %.1f)",
                labels[self.point.kind] or "", self.distYards, self.point.x * 100, self.point.y * 100), 0.55, 0.88, 0.96)
        end
        GameTooltip:Show()
    end)
    p:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
    end)
    minimapPins[idx] = p
    return p
end

local function getMinimapRadiusYards()
    local z = (Minimap and Minimap.GetZoom and Minimap:GetZoom()) or 0
    local indoors = IsIndoors and IsIndoors()
    local tbl = indoors and INDOOR_MINIMAP_RADIUS or OUTDOOR_MINIMAP_RADIUS
    return tbl[z] or 100
end

local function updateMinimapPinPositions()
    if not Minimap or not Minimap:IsVisible() or #minimapEntries == 0 then
        for i = 1, #minimapPins do minimapPins[i]:Hide() end
        return
    end
    local map = GetCurrentMapAreaID and GetCurrentMapAreaID()
    local floor = floorNumber()
    if not map or not GetPlayerMapPosition then
        for i = 1, #minimapPins do minimapPins[i]:Hide() end
        return
    end
    local px, py = GetPlayerMapPosition("player")
    if not A:ValidMapPosition(px, py) then
        for i = 1, #minimapPins do minimapPins[i]:Hide() end
        return
    end
    local size = (floor == 0 and A.MapSizes and A.MapSizes[map])
        or (floor == 0 and GetMapInfo and A.MapExtentsByTexture and A.MapExtentsByTexture[GetMapInfo()])
    if not size then
        for i = 1, #minimapPins do minimapPins[i]:Hide() end
        return
    end

    local compat = A.GetCompatState and A:GetCompatState() or {}
    local isSquare = compat.squareMinimap and true or false
    local radiusYards = getMinimapRadiusYards()
    local halfW = math.max(56, (Minimap:GetWidth() or 140) * 0.5 - 7)
    local halfH = math.max(56, (Minimap:GetHeight() or 140) * 0.5 - 7)
    local rotateMap = GetCVar and GetCVar("rotateMinimap") == "1"
    local facing = rotateMap and GetPlayerFacing and GetPlayerFacing() or 0
    local cosF, sinF = math.cos(facing), math.sin(facing)

    local shown = 0
    for _, entry in ipairs(minimapEntries) do
        local pt = entry.point
        if pt.map == map and (pt.floor or 0) == floor then
            local dx = (pt.x - px) * size[1]
            local dy = (pt.y - py) * size[2]
            local distYards = math.sqrt(dx * dx + dy * dy)
            local ux, uy = dx, -dy
            if rotateMap then
                ux, uy = ux * cosF + uy * sinF, -ux * sinF + uy * cosF
            end
            local nx, ny = ux / radiusYards, uy / radiusYards
            local clamped = false
            if isSquare then
                local maxAxis = math.max(math.abs(nx), math.abs(ny))
                if maxAxis > 1 then
                    if entry.clampToEdge then
                        nx, ny = nx / maxAxis, ny / maxAxis
                        clamped = true
                    else
                        nx = nil
                    end
                end
            else
                local normDist = math.sqrt(nx * nx + ny * ny)
                if normDist > 1 then
                    if entry.clampToEdge then
                        nx, ny = nx / normDist, ny / normDist
                        clamped = true
                    else
                        nx = nil
                    end
                end
            end
            if nx then
                shown = shown + 1
                local pin = minimapPins[shown] or createMinimapPin(shown)
                pin.questID = entry.questID
                pin.point = pt
                pin.distYards = math.floor(distYards + 0.5)

                numberPin(pin, entry.questID and A.byID[entry.questID], pt.kind, entry.primary and 14 or 12)
                pin:SetAlpha(clamped and 0.76 or 1.0)
                pin:ClearAllPoints()
                pin:SetPoint("CENTER", Minimap, "CENTER", nx * halfW, ny * halfH)
                pin:Show()
            end
        end
    end
    for i = shown + 1, #minimapPins do minimapPins[i]:Hide() end
end

function A:RefreshMinimapPins()
    minimapEntries = {}
    if not self.db or not self.db.minimapPins or not Minimap then
        for i = 1, #minimapPins do minimapPins[i]:Hide() end
        minimapDriver:SetScript("OnUpdate", nil)
        return
    end
    local compat = self.GetCompatState and self:GetCompatState() or {}
    local solo = self.db.soloQuest
    if self.customWaypoint then
        minimapEntries[#minimapEntries + 1] = {
            questID = self.selected,
            point = self.customWaypoint,
            primary = true,
            clampToEdge = true,
        }
    end
    for _, q in ipairs(self.quests or {}) do
        if (solo and q.id == solo) or (not solo and not (self.db.hideComplete and q.complete)) then
            local isPrimary = (solo and q.id == solo) or (q.id == self.selected)
            local pts = self:MapPoints(q.id)
            for pointIndex, pt in ipairs(pts) do
                local allowPin = pt.kind == "mob" or pt.kind == "object" or isPrimary or pointIndex == 1 or ((pointIndex * 37) % 100) < (self.db.pinDensity or 100)
                if compat.skipGenericMapPins and not (pt.static or pt.learned) then
                    allowPin = false
                end
                -- Always show exact static object pins inside areas; skip vague fallback area center when exact pins exist
                if allowPin and not pt.isFallbackArea and (isPrimary or pt.kind == "object" or pt.kind == "mob" or pt.kind == "npc") then
                    if pt.kind ~= "area" or isPrimary then
                        minimapEntries[#minimapEntries + 1] = {
                            questID = q.id,
                            point = pt,
                            primary = isPrimary,
                            clampToEdge = isPrimary and (pt.kind == "object" or pt.kind == "npc" or #pts == 1),
                        }
                    end
                end
            end
        end
    end
    if #minimapEntries > 0 then
        updateMinimapPinPositions()
        minimapElapsed = 0
        minimapDriver:SetScript("OnUpdate", function(_, dt)
            minimapElapsed = minimapElapsed + (dt or 0)
            if minimapElapsed >= 0.10 then
                minimapElapsed = 0
                updateMinimapPinPositions()
            end
        end)
    else
        for i = 1, #minimapPins do minimapPins[i]:Hide() end
        minimapDriver:SetScript("OnUpdate", nil)
    end
end

function A:GetMinimapPinCount()
    local n = 0
    for i = 1, #minimapPins do
        if minimapPins[i]:IsShown() then n = n + 1 end
    end
    return n
end

local events = CreateFrame("Frame")
for _, e in ipairs({"WORLD_MAP_UPDATE", "QUEST_POI_UPDATE", "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED", "PLAYER_ENTERING_WORLD", "MINIMAP_UPDATE_ZOOM"}) do
    events:RegisterEvent(e)
end
events:SetScript("OnEvent", function(self, event)
    if event == "ZONE_CHANGED_NEW_AREA" or event == "ZONE_CHANGED" or event == "PLAYER_ENTERING_WORLD" then
        zoneResetNeeded = true
    end
    if event == "MINIMAP_UPDATE_ZOOM" then
        updateMinimapPinPositions()
        return
    end
    if not A.db then return end
    self:SetScript("OnUpdate", function(frame)
        frame:SetScript("OnUpdate", nil)
        A:RefreshMap()
        if A.RefreshNavigation then A:RefreshNavigation() end
    end)
end)
