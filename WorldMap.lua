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
        if A.UpdatePlayerPosition then A:UpdatePlayerPosition() end
        return
    end
    if GetPlayerMapPosition then
        local px, py = GetPlayerMapPosition("player")
        if not A:ValidMapPosition(px, py) and not (IsInInstance and select(1, IsInInstance())) then
            zoneResetNeeded = false
            pcall(SetMapToCurrentZone)
        end
        if A.UpdatePlayerPosition then A:UpdatePlayerPosition() end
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
local routeVisuals = {}

local VIA_TITLES = {
    road = "Точка перехода",
    ship = "Корабль",
    zeppelin = "Дирижабль",
    tram = "Подземный поезд",
    portal = "Портал",
}

local function hideRouteOverlay(prefix)
    local vis = routeVisuals[prefix]
    if not vis then return end
    for i = 1, #vis.dots do vis.dots[i]:Hide() end
    for i = 1, #vis.hops do vis.hops[i]:Hide() end
end

local function renderRouteOverlay(prefix, host, detail, coordScale, map, continent, w, h, project)
    local route = A.customWaypoint and A.GetWaypointRoute and A:GetWaypointRoute()
    if not route then
        hideRouteOverlay(prefix)
        return
    end
    local vis = routeVisuals[prefix]
    if not vis then
        vis = { dots = {}, hops = {} }
        routeVisuals[prefix] = vis
    end
    local strata = prefix == "SirusQuestModernWorldMapPin" and "TOOLTIP"
        or (host.GetFrameStrata and host:GetFrameStrata() or "FULLSCREEN")
    local baseLevel = (host.GetFrameLevel and host:GetFrameLevel() or 10)

    local dotIdx = 0
    local function acquireDot()
        dotIdx = dotIdx + 1
        local d = vis.dots[dotIdx]
        if d then return d end
        d = CreateFrame("Frame", nil, host)
        d:SetFrameStrata(strata)
        d:SetFrameLevel(baseLevel + 11)
        d:SetSize(6, 6)
        d.bg = d:CreateTexture(nil, "BACKGROUND")
        d.bg:SetAllPoints()
        d.bg:SetTexture("Interface\\Buttons\\WHITE8X8")
        d.bg:SetVertexColor(0.04, 0.06, 0.10, 0.85)
        d.core = d:CreateTexture(nil, "ARTWORK")
        d.core:SetPoint("TOPLEFT", 1, -1)
        d.core:SetPoint("BOTTOMRIGHT", -1, 1)
        d.core:SetTexture("Interface\\Buttons\\WHITE8X8")
        vis.dots[dotIdx] = d
        return d
    end

    for _, seg in ipairs(route.segments or {}) do
        if not seg.crossZone or continent then
            local ax, ay = project(seg.a)
            local bx, by = project(seg.b)
            if ax and bx then
                local dx = (bx - ax) * w * coordScale
                local dy = (by - ay) * h * coordScale
                local pixDist = math.sqrt(dx * dx + dy * dy)
                if pixDist >= 18 then
                    local stepPx = 14
                    local count = math.min(48, math.floor(pixDist / stepPx))
                    local isTransport = seg.crossZone and seg.via ~= "road"
                    for i = 1, count - 1 do
                        local t = i / count
                        local px = ax + (bx - ax) * t
                        local py = ay + (by - ay) * t
                        local d = acquireDot()
                        if isTransport then
                            d.core:SetVertexColor(1.00, 0.78, 0.25, 0.92)
                        else
                            d.core:SetVertexColor(0.22, 0.94, 0.82, 0.95)
                        end
                        d:ClearAllPoints()
                        d:SetPoint("CENTER", detail, "TOPLEFT", px * w * coordScale, -py * h * coordScale)
                        d:Show()
                    end
                end
            end
        end
    end
    for i = dotIdx + 1, #vis.dots do vis.dots[i]:Hide() end

    local hopIdx = 0
    local function acquireHop()
        hopIdx = hopIdx + 1
        local b = vis.hops[hopIdx]
        if b then return b end
        b = CreateFrame("Button", prefix .. "RouteHop" .. hopIdx, host)
        b:SetFrameStrata(strata)
        b:SetFrameLevel(baseLevel + 13)
        b:SetSize(18, 18)
        b.ring = b:CreateTexture(nil, "BACKGROUND")
        b.ring:SetAllPoints()
        b.ring:SetTexture("Interface\\Buttons\\WHITE8X8")
        b.ring:SetVertexColor(0.04, 0.08, 0.14, 0.96)
        b.core = b:CreateTexture(nil, "ARTWORK")
        b.core:SetPoint("TOPLEFT", 2, -2)
        b.core:SetPoint("BOTTOMRIGHT", -2, 2)
        b.core:SetTexture("Interface\\Buttons\\WHITE8X8")
        b.num = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        b.num:SetPoint("CENTER", 0, 0)
        b:SetScript("OnClick", function(self)
            if self.targetMap and SetMapByID then
                SetMapByID(self.targetMap)
                if A.RefreshMap then A:RefreshMap() end
            end
        end)
        b:SetScript("OnEnter", function(self)
            if not GameTooltip or not self.node then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:ClearLines()
            GameTooltip:SetText(VIA_TITLES[self.node.via] or "Точка перехода", 0.28, 0.94, 0.86)
            if self.node.kind == "enter" then
                GameTooltip:AddLine("Вход из: " .. (self.node.fromName or ""), 0.92, 0.95, 1.0, true)
            else
                GameTooltip:AddLine("Направление: " .. (self.node.toName or ""), 0.92, 0.95, 1.0, true)
            end
            GameTooltip:AddLine(string.format("%.1f, %.1f | ЛКМ: открыть локацию", self.node.x * 100, self.node.y * 100), 0.58, 0.88, 0.96)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function()
            if GameTooltip then GameTooltip:Hide() end
        end)
        vis.hops[hopIdx] = b
        return b
    end

    for _, node in ipairs(route.nodes or {}) do
        local showNode = node.kind == "exit" or (node.kind == "enter" and node.map == map and node.via ~= "road")
        if showNode then
            local hx, hy = project(node)
            if hx then
                local b = acquireHop()
                b.node = node
                b.targetMap = (node.kind == "enter") and node.fromMap or node.toMap
                if node.via == "road" then
                    b.core:SetVertexColor(0.16, 0.78, 0.72, 0.96)
                else
                    b.core:SetVertexColor(0.95, 0.68, 0.20, 0.96)
                end
                b.num:SetText(tostring(node.stepIndex or ">"))
                b:ClearAllPoints()
                b:SetPoint("CENTER", detail, "TOPLEFT", hx * w * coordScale, -hy * h * coordScale)
                b:Show()
            end
        end
    end
    for i = hopIdx + 1, #vis.hops do vis.hops[i]:Hide() end
end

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
        hideRouteOverlay(prefix)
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
                GameTooltip:AddLine(string.format("%.1f, %.1f | ЛКМ: проложить маршрут и навигатор", self.point.x * 100, self.point.y * 100), 0.42, 0.94, 0.58)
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
        if A.db.mapQuests ~= false and (q.id == A.selected or (solo and q.id == solo) or (not solo and not (A.db.hideComplete and q.complete))) then
            questPoints[q.id] = A:MapPoints(q.id)
        end
    end

    -- MapPoints also uses the probe, so prepare its results before drawing areas here.
    local probe, probedQuests = ensureProbeBlob(), {}
    if probe and A.db.mapQuests ~= false then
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
    if A.db.mapQuests ~= false and not solo and A.db.filters and A.db.filters.available ~= false and not compat.skipGenericMapPins and A.GetAvailableQuests then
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
    renderRouteOverlay(prefix, host, detail, coordScale, map, continent, w, h, project)
end

local stockSoloResetBtn

local function applyStockWorldMapSoloCanvasFilter()
    if not stockVisible() then
        if stockSoloResetBtn then stockSoloResetBtn:Hide() end
        return
    end
    local solo = A.db and A.db.soloQuest
    if (solo and A.byID[solo]) or A.db.mapQuests == false then
        -- Hide other quests' blobs & map-canvas POI pins ONLY on the map canvas (keeping right-side quest list 100% full!)
        if _G.WorldMapBlobFrame and _G.WorldMapBlobFrame.DrawQuestBlob then
            for _, q in ipairs(A.quests or {}) do
                if A.db.mapQuests == false or q.id ~= solo then
                    pcall(_G.WorldMapBlobFrame.DrawQuestBlob, _G.WorldMapBlobFrame, q.id, false)
                end
            end
        end
        for bType = 1, 4 do
            for bIdx = 1, 25 do
                local mapPoi = _G["poiWorldMapPOIFrame" .. bType .. "_" .. bIdx]
                if mapPoi and mapPoi.IsShown and mapPoi:IsShown() then
                    local qid = tonumber(mapPoi.questId) or (mapPoi.quest and tonumber(mapPoi.quest.questId))
                    if qid and (A.db.mapQuests == false or qid ~= solo) then
                        mapPoi:Hide()
                    end
                end
            end
        end
        local swapMapPoi = _G["poiWorldMapPOIFrame_Swap"]
        if swapMapPoi and swapMapPoi.IsShown and swapMapPoi:IsShown() then
            local sqid = tonumber(swapMapPoi.questId) or (swapMapPoi.quest and tonumber(swapMapPoi.quest.questId))
            if sqid and (A.db.mapQuests == false or sqid ~= solo) then swapMapPoi:Hide() end
        end
        if solo and A.byID[solo] and _G.WorldMapDetailFrame then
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
        elseif stockSoloResetBtn then
            stockSoloResetBtn:Hide()
        end
    else
        if stockSoloResetBtn then stockSoloResetBtn:Hide() end
    end
end

local resourceTypes = {
    { key = "mapQuests", label = "Задания", width = 75 },
    { key = "mapHerbs", label = "Травы", width = 62, data = function() return A.ResourceHerbDB end, icon = "Interface\\Icons\\INV_Misc_Flower_02" },
    { key = "mapOre", label = "Руда", width = 55, data = function() return A.ResourceMineDB end, icon = "Interface\\Icons\\INV_Ore_Copper_01" },
    { key = "mapFish", label = "Рыба", width = 55, data = function() return A.ResourceFishDB end, icon = "Interface\\Icons\\INV_Misc_Fish_02" },
    { key = "mapGas", label = "Газ", width = 48, data = function() return A.ResourceGasDB end, icon = "Interface\\Icons\\Spell_Nature_Cyclone" },
    { key = "mapTreasure", label = "Сундуки", width = 70, data = function() return A.ResourceTreasureDB end, icon = "Interface\\Icons\\INV_Box_01" },
}
local resourceViews = {}

-- GatherMate zone IDs mapped to the corresponding outdoor map areas.
local resourceArea = {
 [1]=17,[5]=12,[8]=202,[9]=30,[10]=41,[11]=282,[12]=142,[13]=43,[14]=36,
 [15]=476,[16]=5,[17]=262,[19]=44,[21]=478,[22]=479,[25]=162,[27]=39,
 [28]=24,[29]=20,[30]=31,[31]=33,[32]=28,[34]=183,[35]=22,[37]=27,
 [38]=82,[39]=10,[40]=466,[42]=62,[43]=38,[44]=18,[45]=42,[46]=242,
 [47]=474,[48]=21,[49]=182,[50]=37,[52]=23,[53]=16,[54]=40,[55]=35,
 [56]=480,[58]=468,[59]=102,[61]=29,[63]=122,[64]=25,[67]=487,[68]=489,
 [69]=491,[70]=492,[71]=493,[72]=494,[73]=496,[74]=497,[77]=511,[78]=502,[143]=542,
}
local searchState = { category = 2, page = 1 }

-- Counts known spawn locations, not the number of nodes currently present in the world.
function A:FindResourceZones(categoryIndex, continent, skill, selectedNode)
    local category = resourceTypes[categoryIndex]
    local db = category and category.data and category.data()
    local continentBounds = self.ContinentMapBounds and self.ContinentMapBounds[continent]
    if not db or not continentBounds or continentBounds[1] ~= continent then return {} end
    local results = {}
    for zone, nodes in pairs(db) do
        local map = resourceArea[zone]
        local bounds = map and self.ContinentMapBounds[map]
        if bounds and bounds[1] == continent then
            local count, sx, sy = 0, 0, 0
            for packed, node in pairs(nodes) do
                local required = self.ResourceSkill[node]
                if (selectedNode and node == selectedNode) or (not selectedNode and required and required <= skill) then
                    local x, y = math.floor(packed / 10000) / 10000, (packed % 10000) / 10000
                    if x > 0 and x < 1 and y > 0 and y < 1 then
                        count, sx, sy = count + 1, sx + x, sy + y
                    end
                end
            end
            if count > 0 then
                local x, y = sx / count, sy / count
                local worldX = bounds[2] + (bounds[3] - bounds[2]) * x
                local worldY = bounds[4] + (bounds[5] - bounds[4]) * y
                results[#results + 1] = { map = map, count = count,
                    x = (worldX - continentBounds[2]) / (continentBounds[3] - continentBounds[2]),
                    y = (worldY - continentBounds[4]) / (continentBounds[5] - continentBounds[4]) }
            end
        end
    end
    table.sort(results, function(a, b) if a.count == b.count then return a.map < b.map end return a.count > b.count end)
    return results
end

local function resourceOptions(categoryIndex)
    local seen, options = {}, {}
    local category = resourceTypes[categoryIndex]
    local db = category.data and category.data() or {}
    for _, nodes in pairs(db) do
        for _, node in pairs(nodes) do
            if not seen[node] then
                seen[node] = true
                options[#options + 1] = { id = node, name = A.ResourceNames[node] or (category.label .. " " .. node) }
            end
        end
    end
    table.sort(options, function(a, b) return a.name < b.name end)
    return options
end

local function createResourceSearch(view, host, detail)
    local panel = U.Panel(nil, host)
    panel:SetSize(300, 310)
    panel:SetPoint("TOPLEFT", detail, "TOPLEFT", 8, -55)
    panel:SetFrameStrata("TOOLTIP")
    panel:SetFrameLevel((host.GetFrameLevel and host:GetFrameLevel() or 10) + 60)
    panel:EnableMouse(true)
    panel:Hide()
    view.searchPanel = panel
    local title = U.Text(panel, "GameFontNormal", "Поиск ресурсов на континенте")
    title:SetPoint("TOPLEFT", 10, -10)
    local categoryButton, selectedText, pageText
    local rows = {}
    local skill = CreateFrame("EditBox", nil, panel, "InputBoxTemplate")
    skill:SetSize(55, 20)
    skill:SetPoint("TOPLEFT", 104, -64)
    skill:SetAutoFocus(false)
    skill:SetNumeric(true)
    skill:SetMaxLetters(3)
    skill:SetText("1")
    local skillLabel = U.Text(panel, "GameFontHighlightSmall", "Навык (1–450):")
    skillLabel:SetPoint("TOPLEFT", 10, -68)
    selectedText = U.Text(panel, "GameFontHighlightSmall", "")
    selectedText:SetPoint("TOPLEFT", 10, -91)
    selectedText:SetWidth(275)
    local status = U.Text(panel, "GameFontHighlightSmall", "")
    status:SetPoint("BOTTOMLEFT", 10, 12)
    status:SetWidth(280)
    status:SetJustifyH("LEFT")
    local function refreshList()
        local options = resourceOptions(searchState.category)
        local maxPage = math.max(1, math.ceil(#options / 6))
        searchState.page = math.max(1, math.min(searchState.page, maxPage))
        categoryButton:SetText("Категория: " .. resourceTypes[searchState.category].label)
        selectedText:SetText(searchState.node and ("Выбрано: " .. (A.ResourceNames[searchState.node] or searchState.node)) or "Выбрано: все доступные по навыку")
        pageText:SetText(searchState.page .. " / " .. maxPage)
        for i = 1, 6 do
            local option = options[(searchState.page - 1) * 6 + i]
            rows[i].node = option and option.id
            if option then rows[i]:SetText(option.name); rows[i]:Show() else rows[i]:Hide() end
        end
    end
    categoryButton = U.Button(panel, "", 150, function()
        searchState.category = searchState.category % #resourceTypes + 1
        if searchState.category == 1 then searchState.category = 2 end
        searchState.node, searchState.page = nil, 1
        refreshList()
    end, 20)
    categoryButton:SetPoint("TOPLEFT", 10, -35)
    for i = 1, 6 do
        local row = U.Button(panel, "", 280, function(self)
            searchState.node = self.node
            refreshList()
        end, 18)
        row:SetPoint("TOPLEFT", 10, -110 - (i - 1) * 19)
        rows[i] = row
    end
    local prev = U.Button(panel, "<", 32, function() searchState.page = searchState.page - 1; refreshList() end, 19)
    prev:SetPoint("TOPLEFT", 10, -226)
    local nextPage = U.Button(panel, ">", 32, function() searchState.page = searchState.page + 1; refreshList() end, 19)
    nextPage:SetPoint("TOPLEFT", 100, -226)
    pageText = U.Text(panel, "GameFontHighlightSmall", "")
    pageText:SetPoint("TOPLEFT", 51, -230)
    local all = U.Button(panel, "По навыку", 95, function() searchState.node = nil; refreshList() end, 19)
    all:SetPoint("TOPRIGHT", -10, -226)
    local find = U.Button(panel, "Найти", 85, function()
        local level = tonumber(skill:GetText())
        if not searchState.node and (not level or level < 1 or level > 450) then
            status:SetText("Укажите навык от 1 до 450."); return
        end
        if not searchState.node and searchState.category > 3 then
            status:SetText("Для этой категории выберите конкретный ресурс."); return
        end
        searchState.query = { category = searchState.category, skill = level or 1, node = searchState.node }
        skill:ClearFocus()
        A:RefreshMap()
    end, 20)
    find:SetPoint("TOPLEFT", 10, -250)
    local clear = U.Button(panel, "Сбросить", 85, function()
        searchState.query = nil
        status:SetText("")
        A:RefreshMap()
    end, 20)
    clear:SetPoint("TOPLEFT", 104, -250)
    view.searchStatus = status
    refreshList()
end

local function updateResourceMap(host, detail, prefix)
    local view = resourceViews[prefix]
    if not view then
        view = { buttons = {}, pins = {} }
        resourceViews[prefix] = view
        local offset = 8
        for _, category in ipairs(resourceTypes) do
            local button = U.Button(host, category.label, category.width, function()
                local enabled = category.key == "mapQuests" and A.db[category.key] ~= false or A.db[category.key] == true
                A.db[category.key] = not enabled
                if category.key == "mapQuests" and WorldMapFrame_Update then pcall(WorldMapFrame_Update) end
                A:RefreshMap()
            end, 20)
            button:SetFrameStrata("TOOLTIP")
            button:SetFrameLevel((host.GetFrameLevel and host:GetFrameLevel() or 10) + 30)
            button:SetPoint("TOPLEFT", detail, "TOPLEFT", offset, -30)
            offset = offset + category.width + 3
            view.buttons[#view.buttons + 1] = button
        end
        local search = U.Button(host, "Поиск ресурсов", 110, function()
            if not view.searchPanel then createResourceSearch(view, host, detail) end
            if view.searchOpen then view.searchPanel:Hide(); view.searchOpen = false
            else view.searchPanel:Show(); view.searchOpen = true end
        end, 20)
        search:SetPoint("TOPLEFT", detail, "TOPLEFT", offset, -30)
        search:SetFrameStrata("TOOLTIP")
        search:SetFrameLevel((host.GetFrameLevel and host:GetFrameLevel() or 10) + 30)
    end
    for i, category in ipairs(resourceTypes) do
        local enabled = category.key == "mapQuests" and A.db[category.key] ~= false or A.db[category.key] == true
        view.buttons[i]:SetActive(enabled)
        view.buttons[i]:Show()
    end
    local count = 0
    local map = GetCurrentMapAreaID and GetCurrentMapAreaID()
    local zone = GetMapInfo and A.ResourceZones[GetMapInfo()]
    local w, h = detail:GetWidth(), detail:GetHeight()
    if zone and map and floorNumber() == 0 and w and h and w > 0 and h > 0 then
        for _, category in ipairs(resourceTypes) do
            local db = category.data and category.data()
            if db and A.db[category.key] == true and db[zone] then
                for packed, node in pairs(db[zone]) do
                    local x, y = math.floor(packed / 10000) / 10000, (packed % 10000) / 10000
                    if x > 0 and x < 1 and y > 0 and y < 1 then
                        count = count + 1
                        local pin = view.pins[count]
                        if not pin then
                            pin = CreateFrame("Button", prefix .. "ResourcePin" .. count, host)
                            pin:SetFrameStrata("TOOLTIP")
                            pin:SetFrameLevel((host.GetFrameLevel and host:GetFrameLevel() or 10) + 14)
                            pin:SetSize(12, 12)
                            pin.icon = pin:CreateTexture(nil, "ARTWORK")
                            pin.icon:SetAllPoints()
                            pin:SetScript("OnEnter", function(self)
                                if not GameTooltip then return end
                                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                                GameTooltip:SetText(self.resourceName, 1, 0.85, 0.35)
                                if self.resourceSkill then
                                    GameTooltip:AddLine("Требуемый навык: " .. self.resourceSkill, 1, 1, 1)
                                end
                                GameTooltip:AddLine(string.format("%.1f, %.1f | ЛКМ: проложить маршрут", self.resourceX * 100, self.resourceY * 100), 0.65, 0.9, 1, true)
                                GameTooltip:AddLine("База 3.3.5: расположение на Sirus может отличаться", 0.7, 0.7, 0.7, true)
                                GameTooltip:Show()
                            end)
                            pin:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
                            pin:SetScript("OnClick", function(self)
                                if A.SetCustomWaypoint then A:SetCustomWaypoint(self.map, 0, self.resourceX, self.resourceY, self.resourceName, true) end
                            end)
                            view.pins[count] = pin
                        end
                        pin.map, pin.resourceX, pin.resourceY = map, x, y
                        pin.resourceName = A.ResourceNames[node] or category.label
                        pin.resourceSkill = A.ResourceSkill[node]
                        pin.icon:SetTexture(A.ResourceIcons[node] or category.icon)
                        pin.icon:SetVertexColor(1, 1, 1)
                        pin:ClearAllPoints()
                        pin:SetPoint("CENTER", detail, "TOPLEFT", x * w, -y * h)
                        pin:Show()
                    end
                end
            end
        end
    end
    for i = count + 1, #view.pins do view.pins[i]:Hide() end
    view.searchPins = view.searchPins or {}
    local query = searchState.query
    local results = {}
    if query and map then
        query.results = query.results or {}
        if not query.results[map] then
            query.results[map] = A:FindResourceZones(query.category, map, query.skill, query.node)
        end
        results = query.results[map]
    end
    if view.searchStatus and query then
        local bounds = A.ContinentMapBounds and A.ContinentMapBounds[map]
        if not bounds or bounds[1] ~= map then
            view.searchStatus:SetText("Откройте карту континента.")
        elseif #results == 0 then
            view.searchStatus:SetText("Подходящих точек на этом континенте нет.")
        else
            view.searchStatus:SetText("Локаций: " .. #results .. ". Число — известные точки базы.")
        end
    end
    for i, result in ipairs(results) do
        local pin = view.searchPins[i]
        if not pin then
            pin = CreateFrame("Button", prefix .. "ResourceSearchPin" .. i, host)
            pin:SetSize(30, 22)
            pin:SetFrameStrata("TOOLTIP")
            pin:SetFrameLevel((host.GetFrameLevel and host:GetFrameLevel() or 10) + 20)
            pin.icon = pin:CreateTexture(nil, "BACKGROUND")
            pin.icon:SetAllPoints()
            pin.icon:SetTexture("Interface\\Buttons\\WHITE8X8")
            pin.text = pin:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            pin.text:SetPoint("CENTER")
            pin:SetScript("OnEnter", function(self)
                if not GameTooltip then return end
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetText("Известных точек: " .. self.count, 1, 1, 1)
                GameTooltip:AddLine("Чем больше число, тем больше точек в базе.", 0.8, 0.8, 0.8, true)
                GameTooltip:AddLine("База 3.3.5: на Sirus расположение может отличаться.", 0.7, 0.7, 0.7, true)
                GameTooltip:Show()
            end)
            pin:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
            view.searchPins[i] = pin
        end
        pin.icon:SetVertexColor(0.35, 0.27, 0.08, 0.9)
        pin.text:SetText(result.count)
        pin.count = result.count
        pin:ClearAllPoints()
        pin:SetPoint("CENTER", detail, "TOPLEFT", result.x * w, -result.y * h)
        pin:Show()
    end
    for i = #results + 1, #view.searchPins do view.searchPins[i]:Hide() end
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
        updateResourceMap(host, detail, "SirusQuestModernWorldMap")
    else
        for i = 1, #stockMapPins do stockMapPins[i]:Hide() end
        hideRouteOverlay("SirusQuestModernWorldMapPin")
    end

    local narciCanvas = _G.NarcissusSirus_QuestMapCanvas
    if narciCanvas then
        bindAltWaypointClick(narciCanvas, narciCanvas)
    end
    if A.db and narciMapCanvasVisible() and narciCanvas then
        populateOverlayPinPool(narciMapPins, "SirusQuestModernNarciMapPin", narciCanvas.overlayFrame or narciCanvas, narciCanvas, 1)
        updateResourceMap(narciCanvas.overlayFrame or narciCanvas, narciCanvas, "SirusQuestModernNarciMap")
    else
        for i = 1, #narciMapPins do narciMapPins[i]:Hide() end
        hideRouteOverlay("SirusQuestModernNarciMapPin")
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
        local hop = self.GetNextRouteHop and self:GetNextRouteHop()
        if hop and hop.kind == "exit" and hop.map ~= self.customWaypoint.map then
            minimapEntries[#minimapEntries + 1] = {
                questID = self.selected,
                point = {
                    map = hop.map,
                    floor = hop.floor or 0,
                    x = hop.x,
                    y = hop.y,
                    kind = "waypoint",
                    label = hop.label,
                },
                primary = true,
                clampToEdge = true,
            }
        end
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
