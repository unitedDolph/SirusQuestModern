local A = SirusQuestModern
local U = A.UI
local WIDTH, HEIGHT = 1002, 668
local VIEW_W, VIEW_H = 842, 488
local PIN_ICON_PATH = "Interface\\AddOns\\SirusQuestModern\\PinIcon"
local AVAIL_ICON_PATH = "Interface\\GossipFrame\\AvailableQuestIcon"
local view, scroll, canvas, blob, probeBlob, caption, note, zoomLabel, player, playerArrow
local sideScroll, sideContent, sideSoloBtn, tabActiveBtn, tabAvailBtn, lvlFilterBtn
local sideMode = "active"
local tiles, pins, halos, sideRows, filterButtons, minimapPins, native = {}, {}, {}, {}, {}, {}, {}
local zoom, drawn, drag, ownContext = 1
local oldMap, oldFloor, oldContinent, lastMap, lastFloor, lastSelection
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
    -- Bright golden outer glow halo while static quest object has not yet been picked up
    if A.db and A.db.worldGlow ~= false then
        if not pin.objGlow then
            pin.objGlow = pin:CreateTexture(nil, "BACKGROUND")
            pin.objGlow:SetTexture("Interface\\WorldMap\\QuestPoiGlow")
            if pin.objGlow.SetBlendMode then
                pin.objGlow:SetBlendMode("ADD")
            end
        end
        local glowSz = math.floor(sz * 1.9 + 0.5)
        pin.objGlow:SetSize(glowSz, glowSz)
        pin.objGlow:ClearAllPoints()
        pin.objGlow:SetPoint("CENTER", pin, "CENTER", 0, 0)
        pin.objGlow:SetVertexColor(1.00, 0.86, 0.24, 0.88 * (alpha or 1))
        pin.objGlow:Show()
    elseif pin.objGlow then
        pin.objGlow:Hide()
    end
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

local function isKillObjectiveText(text)
    if type(text) ~= "string" then return false end
    local l = text:lower()
    if l:find("slain", 1, true) or l:find("killed", 1, true) then return true end
    if text:find("убит", 1, true) or text:find("Убит", 1, true)
        or text:find("уничтож", 1, true) or text:find("Уничтож", 1, true) then
        return true
    end
    return false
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

-- Extracts static object / sub-objective locations inside a server QuestPOI area blob
-- using C++ QuestPOIFrame:UpdateMouseOverTooltip(nx, ny) + GetQuestPOILeaderBoard.
local function extractBlobSubPoints(quest, map, floor)
    if not quest or quest.complete or quest.failed or not map or map <= 0 then return {} end
    quest.blobSubPoints = quest.blobSubPoints or {}
    local doneMask = 0
    for i, obj in ipairs(quest.objectives or {}) do
        if obj.done then doneMask = doneMask + (2 ^ (i - 1)) end
    end
    local cacheKey = string.format("%d:%d:%d", map, floor or 0, doneMask)
    if quest.blobSubPoints[cacheKey] then return quest.blobSubPoints[cacheKey] end

    local results = {}
    quest.blobSubPoints[cacheKey] = results

    local probe = ensureProbeBlob()
    if not probe then return results end

    local okDraw = pcall(probe.DrawQuestBlob, probe, quest.id, true)
    if not okDraw then return results end

    local GRID = 32
    local grid = {}
    local hitAny = false

    for gy = 1, GRID do
        local ny = 0.02 + (gy - 0.5) / GRID * 0.96
        for gx = 1, GRID do
            local nx = 0.02 + (gx - 0.5) / GRID * 0.96
            local okHit, logIdx, numTips = pcall(probe.UpdateMouseOverTooltip, probe, nx, ny)
            if okHit and logIdx and numTips and numTips > 0 then
                local poiTag = 1
                local objLabel = nil
                local objDone = false
                if probe.GetTooltipIndex and GetQuestPOILeaderBoard then
                    local poiIdx = probe:GetTooltipIndex(1)
                    if poiIdx then
                        poiTag = poiIdx
                        local txt, _, fin = GetQuestPOILeaderBoard(poiIdx, logIdx)
                        objLabel = txt
                        objDone = (fin == 1 or fin == true)
                    end
                end
                if not objDone then
                    grid[(gy - 1) * GRID + gx] = { gx = gx, gy = gy, nx = nx, ny = ny, tag = poiTag, label = objLabel }
                    hitAny = true
                end
            end
        end
    end

    if not hitAny then
        pcall(probe.DrawQuestBlob, probe, quest.id, false)
        return results
    end

    -- 8-connected component flood fill per objective tag to separate distinct static spots inside the area
    local visited = {}
    local components = {}
    for key, cell in pairs(grid) do
        if not visited[key] then
            visited[key] = true
            local queue = { cell }
            local qHead = 1
            local sumX, sumY, count = 0, 0, 0
            local minX, maxX, minY, maxY = 1, 0, 1, 0
            local tag = cell.tag
            while qHead <= #queue do
                local cur = queue[qHead]
                qHead = qHead + 1
                sumX = sumX + cur.nx
                sumY = sumY + cur.ny
                count = count + 1
                if cur.nx < minX then minX = cur.nx end
                if cur.nx > maxX then maxX = cur.nx end
                if cur.ny < minY then minY = cur.ny end
                if cur.ny > maxY then maxY = cur.ny end
                for dy = -1, 1 do
                    for dx = -1, 1 do
                        if dx ~= 0 or dy ~= 0 then
                            local ngx, ngy = cur.gx + dx, cur.gy + dy
                            if ngx >= 1 and ngx <= GRID and ngy >= 1 and ngy <= GRID then
                                local nKey = (ngy - 1) * GRID + ngx
                                local nCell = grid[nKey]
                                if nCell and not visited[nKey] and nCell.tag == tag then
                                    visited[nKey] = true
                                    queue[#queue + 1] = nCell
                                end
                            end
                        end
                    end
                end
            end
            components[#components + 1] = {
                cx = sumX / count,
                cy = sumY / count,
                spread = math.max(maxX - minX, maxY - minY),
                label = cell.label,
                tag = tag,
            }
        end
    end

    -- Local 5x5 refinement around each component centroid for pinpoint accuracy
    local size = (floor == 0) and A.MapSizes and A.MapSizes[map]
    for _, comp in ipairs(components) do
        local rSumX, rSumY, rCount = 0, 0, 0
        for ry = -2, 2 do
            for rx = -2, 2 do
                local tx = math.max(0.005, math.min(0.995, comp.cx + rx * 0.006))
                local ty = math.max(0.005, math.min(0.995, comp.cy + ry * 0.006))
                local okH, lIdx, nTips = pcall(probe.UpdateMouseOverTooltip, probe, tx, ty)
                if okH and lIdx and nTips and nTips > 0 then
                    rSumX = rSumX + tx
                    rSumY = rSumY + ty
                    rCount = rCount + 1
                end
            end
        end
        local fx = rCount > 0 and (rSumX / rCount) or comp.cx
        local fy = rCount > 0 and (rSumY / rCount) or comp.cy
        local textLabel = comp.label or (quest.objectives[comp.tag] and quest.objectives[comp.tag].text) or quest.title
        local isObj = not isKillObjectiveText(textLabel)
        -- Always pinpoint static/non-kill objects inside area blobs, even when the server area blob is huge
        if isObj or #components > 1 or comp.spread <= 0.14 then
            results[#results + 1] = {
                map = map,
                floor = floor or 0,
                x = fx,
                y = fy,
                kind = isObj and "object" or "mob",
                static = isObj,
                label = textLabel,
                widthYards = size and size[1],
                heightYards = size and size[2],
            }
        end
    end

    pcall(probe.DrawQuestBlob, probe, quest.id, false)
    return results
end

local zoneResetNeeded = true

local function stockVisible()
    return WorldMapFrame and WorldMapFrame.IsVisible and WorldMapFrame:IsVisible() and true or false
end

local function narciMapCanvasVisible()
    local nf = _G.NarcissusSirus_QuestLog
    local nc = _G.NarcissusSirus_QuestMapCanvas
    return nf and nf.IsVisible and nf:IsVisible() and nc and nc.IsVisible and nc:IsVisible() and true or false
end

local function ensureLivePlayerZone()
    if stockVisible() or (view and view:IsShown()) or narciMapCanvasVisible() then return end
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
        if A.byID[id] and index and index > 0 then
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
end

local function isSpotAlreadyLooted(questID, pt)
    if not pt or pt.kind ~= "object" then return false end
    local spots = A.lootedObjectSpots and A.lootedObjectSpots[questID]
    if not spots then return false end
    for _, s in ipairs(spots) do
        if s.map == pt.map and (s.floor or 0) == (pt.floor or 0)
            and math.abs(s.x - pt.x) <= 0.016 and math.abs(s.y - pt.y) <= 0.016 then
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
                self:ValidMapPosition(p.x, p.y) and not isSpotAlreadyLooted(id, p) then
            points[#points + 1] = p
            if nat and p.map == nat.map and (p.floor or 0) == (nat.floor or 0) then
                hasExactOnNativeMap = true
            end
        end
    end
    if nat and nat.kind == "area" and not quest.complete then
        local subPts = extractBlobSubPoints(quest, nat.map, nat.floor or 0)
        for _, sp in ipairs(subPts) do
            if not isSpotAlreadyLooted(id, sp) then
                local dup = false
                for _, ep in ipairs(points) do
                    if ep.map == sp.map and (ep.floor or 0) == (sp.floor or 0)
                        and math.abs(ep.x - sp.x) < 0.015 and math.abs(ep.y - sp.y) < 0.015 then
                        dup = true
                        break
                    end
                end
                if not dup then
                    points[#points + 1] = sp
                    hasExactOnNativeMap = true
                end
            end
        end
    end
    if nat then
        nat.isFallbackArea = (nat.kind == "area" and hasExactOnNativeMap) or false
        points[#points + 1] = nat
    elseif #points == 0 then
        -- Fallback for quests whose POI is in another zone or wasn't read yet
        if quest.remotePOI == nil then
            quest.remotePOI = false
            if not stockVisible() and not (view and view:IsShown())
                and GetQuestWorldMapAreaID and SetMapByID and QuestMapUpdateAllQuests and QuestPOIUpdateIcons and QuestPOIGetIconInfo then
                local qMap, qFloor = GetQuestWorldMapAreaID(id)
                if qMap and qMap > 0 then
                    local prevMap = GetCurrentMapAreaID and GetCurrentMapAreaID()
                    local prevFloor = floorNumber()
                    pcall(SetMapByID, qMap)
                    if qFloor and qFloor > 0 and SetDungeonMapLevel then pcall(SetDungeonMapLevel, qFloor) end
                    pcall(QuestMapUpdateAllQuests)
                    pcall(QuestPOIUpdateIcons)
                    local _, rx, ry = QuestPOIGetIconInfo(id)
                    local realAreaID = GetCurrentMapAreaID and GetCurrentMapAreaID() or (qMap + 1)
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
                        pcall(SetMapByID, prevMap - 1)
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

local function at(region, x, y)
    region:ClearAllPoints()
    region:SetPoint("CENTER", canvas, "TOPLEFT", x * canvas:GetWidth(), -y * canvas:GetHeight())
end

local function texSize(size)
    local n = 16
    while n < size do n = n * 2 end
    return n
end

local function terrain()
    local file = GetMapInfo()
    if not file then file = GetCurrentMapContinent() == WORLDMAP_COSMIC_ID and "Cosmic" or "World" end
    local floor = floorNumber()
    if DungeonUsesTerrainMap and DungeonUsesTerrainMap() then floor = floor - 1 end
    local base = "Interface\\WorldMap\\" .. file .. "\\" .. file
    if floor > 0 then base = base .. floor .. "_" end
    local n, scale = 0, canvas:GetWidth() / WIDTH
    local function tile(path, x, y, w, h, sourceW, sourceH, layer)
        if x >= WIDTH or y >= HEIGHT then return end
        w, h = math.min(w, WIDTH - x), math.min(h, HEIGHT - y)
        n = n + 1
        local t = tiles[n]
        if not t then t = canvas:CreateTexture(nil, layer) tiles[n] = t end
        t:SetDrawLayer(layer)
        t:SetTexture(path)
        t:SetTexCoord(0, w / sourceW, 0, h / sourceH)
        t:SetSize(w * scale, h * scale)
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", x * scale, -y * scale)
        t:Show()
    end
    for i = 0, 11 do
        tile(base .. (i + 1), (i % 4) * 256, math.floor(i / 4) * 256,
            256, 256, 256, 256, "BACKGROUND")
    end
    for i = 1, (GetNumMapOverlays and GetNumMapOverlays() or 0) do
        local path, width, height, x, y = GetMapOverlayInfo(i)
        if path and path ~= "" and width and height and x and y then
            local wide = math.ceil(width / 256)
            for row = 0, math.ceil(height / 256) - 1 do
                for col = 0, wide - 1 do
                    local w, h = math.min(256, width - col * 256), math.min(256, height - row * 256)
                    tile(path .. (1 + row * wide + col), x + col * 256, y + row * 256,
                        w, h, texSize(w), texSize(h), "ARTWORK")
                end
            end
        end
    end
    for i = n + 1, #tiles do tiles[i]:Hide() end
end

local function getHalo(index)
    local h = halos[index]
    if not h then
        h = canvas:CreateTexture(nil, "BORDER")
        h:SetTexture("Interface\\Buttons\\WHITE8X8")
        halos[index] = h
    end
    return h
end

local function newPin()
    local p = CreateFrame("Button", nil, canvas)
    p:SetNormalTexture("Interface\\Buttons\\WHITE8X8")
    p.mark = p:CreateTexture(nil, "OVERLAY")
    p.mark:SetPoint("TOPLEFT", 2, -2)
    p.mark:SetPoint("BOTTOMRIGHT", -2, 2)
    p.availTex = p:CreateTexture(nil, "OVERLAY")
    p.availTex:SetAllPoints()
    p.availTex:Hide()
    p:SetScript("OnClick", function(self)
        if self.point and self.point.kind == "available" then
            A:SetCustomWaypoint(self.point.map, self.point.floor or 0, self.point.x, self.point.y, self.point.label, true)
            return
        end
        A:SelectQuest(self.id)
        A:SetNavigationPoint(self.id, self.point)
    end)
    p:SetScript("OnEnter", function(self)
        if not GameTooltip or not self.point then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:ClearLines()
        if self.point.kind == "available" then
            local lvl = self.point.level and ("[" .. self.point.level .. (self.point.daily and "*" or "") .. "] ") or ""
            GameTooltip:SetText(lvl .. (self.point.title or "Доступное задание"), 1, 0.88, 0.32)
            GameTooltip:AddLine("Выдаёт: " .. (self.point.giver or "Квестодатель"), 0.90, 0.94, 0.98, true)
            GameTooltip:AddLine(string.format("Координаты: %.1f, %.1f", self.point.x * 100, self.point.y * 100), 0.65, 0.78, 0.92)
            GameTooltip:AddLine("ЛКМ: Направить стрелку-навигатор к квестодателю", 0.42, 0.94, 0.58)
            GameTooltip:Show()
            return
        end
        local q = A.byID[self.id]
        GameTooltip:SetText(q and q.title or "Задание", 1, 0.90, 0.55)
        GameTooltip:AddLine(self.point.label or labels[self.point.kind], 0.88, 0.90, 0.94, true)
        GameTooltip:AddLine(string.format("%s  (%.1f, %.1f)", labels[self.point.kind] or "", self.point.x * 100, self.point.y * 100), 0.65, 0.72, 0.82)
        GameTooltip:AddLine("ЛКМ: выбрать задание и направить навигатор", 0.45, 0.88, 0.55)
        GameTooltip:Show()
    end)
    p:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    return p
end

local function drawPins()
    local map, floor, index, haloCount = GetCurrentMapAreaID(), floorNumber(), 0, 0
    if blob and drawn then blob:DrawQuestBlob(drawn, false) drawn = nil end
    local poi = native[A.selected]
    if blob and poi and poi.kind == "area" and A.db.filters.area then
        drawn = A.selected
        blob:DrawQuestBlob(drawn, true)
    end

    local solo = A.db and A.db.soloQuest
    for _, quest in ipairs(A.quests) do
        if not solo or quest.id == solo then
        local selected = quest.id == A.selected
        local qPoints = A:MapPoints(quest.id)
        -- Draw colored execution area highlight around active quest objectives on this map
        if A.db.filters.area and not quest.complete then
            local minX, maxX, minY, maxY, count = 1, 0, 1, 0, 0
            for _, pt in ipairs(qPoints) do
                if pt.map == map and (pt.floor or 0) == floor then
                    minX, maxX = math.min(minX, pt.x), math.max(maxX, pt.x)
                    minY, maxY = math.min(minY, pt.y), math.max(maxY, pt.y)
                    count = count + 1
                end
            end
            if count > 0 and not (selected and drawn) then
                haloCount = haloCount + 1
                local h = getHalo(haloCount)
                local cx, cy = (minX + maxX) * 0.5, (minY + maxY) * 0.5
                local spanW = math.max(0.055, (maxX - minX) + 0.045) * canvas:GetWidth()
                local spanH = math.max(0.055, (maxY - minY) + 0.045) * canvas:GetHeight()
                h:SetSize(spanW, spanH)
                if selected then
                    h:SetTexture(0.98, 0.80, 0.24, 0.16)
                else
                    h:SetTexture(0.24, 0.68, 0.95, 0.08)
                end
                at(h, cx, cy)
                h:Show()
            end
        end

        for _, point in ipairs(qPoints) do
            if point.map == map and (point.floor or 0) == floor and not point.isFallbackArea and A.db.filters[point.kind] then
                index = index + 1
                local p = pins[index] or newPin()
                pins[index], p.id, p.point = p, quest.id, point
                p.availTex:Hide()
                if point.kind == "object" then
                    styleObjectAddonIcon(p, selected and 20 or 16, 1)
                else
                    clearCustomPinArt(p)
                    local c = colors[point.kind]
                    p.mark:SetTexture(c[1], c[2], c[3], 1)
                    p.mark:Show()
                    if selected then
                        p:GetNormalTexture():SetVertexColor(1, 0.90, 0.45)
                    else
                        p:GetNormalTexture():SetVertexColor(0.08, 0.08, 0.10)
                    end
                    local sz = selected and 14 or 10
                    p:SetSize(sz, sz)
                end
                p:SetFrameLevel(canvas:GetFrameLevel() + (point.kind == "object" and 7 or (selected and 6 or 4)))
                at(p, point.x, point.y)
                p:Show()
            end
        end
        end
    end

    -- Questie-style Available Quests (!) markers on the addon map
    if not solo and A.db and A.db.filters.available ~= false and A.GetAvailableQuests then
        for _, aq in ipairs(A:GetAvailableQuests(map, floor)) do
            index = index + 1
            local p = pins[index] or newPin()
            pins[index], p.id, p.point = p, aq.id, aq
            clearCustomPinArt(p)
            p.mark:Hide()
            if p:GetNormalTexture() then p:GetNormalTexture():SetAlpha(0) end
            p.availTex:SetTexture(AVAIL_ICON_PATH)
            if aq.daily then
                p.availTex:SetVertexColor(0.35, 0.88, 1.00, 1)
            else
                p.availTex:SetVertexColor(1, 1, 1, 1)
            end
            p.availTex:Show()
            p:SetSize(16, 16)
            p:SetFrameLevel(canvas:GetFrameLevel() + 5)
            at(p, aq.x, aq.y)
            p:Show()
        end
    end

    if A.customWaypoint and A.customWaypoint.map == map and (A.customWaypoint.floor or 0) == floor then
        index = index + 1
        local p = pins[index] or newPin()
        pins[index], p.id, p.point = p, A.selected, A.customWaypoint
        clearCustomPinArt(p)
        p.availTex:Hide()
        local c = colors.waypoint
        p.mark:SetTexture(c[1], c[2], c[3], 1)
        p.mark:Show()
        p:GetNormalTexture():SetVertexColor(1, 0.95, 0.55)
        p:SetSize(16, 16)
        p:SetFrameLevel(canvas:GetFrameLevel() + 8)
        at(p, A.customWaypoint.x, A.customWaypoint.y)
        p:Show()
    end
    for i = haloCount + 1, #halos do halos[i]:Hide() end
    for i = index + 1, #pins do pins[i]:Hide() end
    note:SetText(index == 0 and "На карте нет видимых маркеров" or
        (A.selected and A.byID[A.selected] and ("Выбрано: " .. A.byID[A.selected].title) or "Выберите квест в списке справа"))
end

local function refreshSidebar()
    if not sideContent then return end
    local map, floor = GetCurrentMapAreaID(), floorNumber()
    local availList = (A.GetAvailableQuests and A:GetAvailableQuests(map, floor)) or {}
    local activeCount = 0
    for _, q in ipairs(A.quests or {}) do
        if not (A.db.hideComplete and q.complete) then activeCount = activeCount + 1 end
    end

    if tabActiveBtn then
        tabActiveBtn:SetText("Активные (" .. activeCount .. ")")
        tabActiveBtn:SetActive(sideMode == "active")
    end
    if tabAvailBtn then
        tabAvailBtn:SetText("Доступные (" .. #availList .. ")")
        tabAvailBtn:SetActive(sideMode == "available")
    end

    local hasSubBar = false
    if sideSoloBtn then
        if sideMode == "active" and A.db and A.db.soloQuest and A.byID[A.db.soloQuest] then
            sideSoloBtn:Show()
            hasSubBar = true
        else
            sideSoloBtn:Hide()
        end
    end
    if lvlFilterBtn then
        if sideMode == "available" then
            lvlFilterBtn:SetText(A.db.showAllAvailableLevels and "Все уровни: ВКЛ" or "Все уровни: ВЫКЛ")
            lvlFilterBtn:SetActive(A.db.showAllAvailableLevels and true or false)
            lvlFilterBtn:Show()
            hasSubBar = true
        else
            lvlFilterBtn:Hide()
        end
    end
    if sideScroll then
        sideScroll:ClearAllPoints()
        sideScroll:SetPoint("TOPLEFT", 4, hasSubBar and -48 or -28)
        sideScroll:SetPoint("BOTTOMRIGHT", -4, 4)
    end

    local w = sideScroll:GetWidth() - 6
    sideContent:SetWidth(w)
    local y = 0
    local used = 0

    local function acquireSideRow(idx)
        local r = sideRows[idx]
        if r then return r end
        r = CreateFrame("Button", nil, sideContent)
        r:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
        r.bg = r:CreateTexture(nil, "BACKGROUND")
        r.bg:SetAllPoints()
        r.bg:SetTexture(0.36, 0.28, 0.11, 0.48)
        r.bar = r:CreateTexture(nil, "OVERLAY")
        r.bar:SetWidth(2)
        r.bar:SetPoint("TOPLEFT", 0, -1)
        r.bar:SetPoint("BOTTOMLEFT", 0, 1)
        r.bar:SetTexture(0.96, 0.80, 0.34, 0.95)

        local nb = CreateFrame("Button", nil, r, "SirusQuestModernButtonTemplate")
        nb:SetSize(22, 16)
        nb:SetPoint("TOPLEFT", 4, -4)
        nb.label = nb:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        if nb.label.SetJustifyH then nb.label:SetJustifyH("CENTER") end
        nb.label:SetPoint("CENTER", 0, 0)
        nb:SetScript("OnClick", function(self)
            local parent = self:GetParent()
            if parent.availQuest then
                local aq = parent.availQuest
                A:SetCustomWaypoint(aq.map, aq.floor or 0, aq.x, aq.y, aq.label, true)
                return
            end
            local qid = parent.questID
            if qid and A.ToggleSoloMinimap then A:ToggleSoloMinimap(qid) end
        end)
        r.numBtn = nb

        r.title = U.Text(r, "GameFontNormalSmall")
        r.sub = U.Text(r, "GameFontHighlightSmall")
        r:SetScript("OnClick", function(self)
            if self.availQuest then
                local aq = self.availQuest
                A:SetCustomWaypoint(aq.map, aq.floor or 0, aq.x, aq.y, aq.label, true)
                return
            end
            A.db.navigation = true
            A.customWaypoint = nil
            A:SelectQuest(self.questID)
        end)
        sideRows[idx] = r
        return r
    end

    if sideMode == "available" then
        for _, aq in ipairs(availList) do
            used = used + 1
            local r = acquireSideRow(used)
            r.questID = aq.id
            r.availQuest = aq
            local isTarget = A.customWaypoint and math.abs(A.customWaypoint.x - aq.x) < 0.002 and math.abs(A.customWaypoint.y - aq.y) < 0.002
            r.numBtn.label:SetText("!")
            if r.numBtn.SetBackdropColor then
                if aq.daily then
                    r.numBtn:SetBackdropColor(0.08, 0.24, 0.36, 0.96)
                    r.numBtn:SetBackdropBorderColor(0.32, 0.86, 1.00, 0.95)
                    r.numBtn.label:SetTextColor(0.45, 0.92, 1.00)
                else
                    r.numBtn:SetBackdropColor(0.28, 0.22, 0.08, 0.96)
                    r.numBtn:SetBackdropBorderColor(0.96, 0.80, 0.30, 0.95)
                    r.numBtn.label:SetTextColor(1.00, 0.88, 0.32)
                end
            end

            r.title:ClearAllPoints()
            r.title:SetPoint("TOPLEFT", 30, -4)
            r.title:SetWidth(w - 34)
            local lvlPrefix = aq.level and ("[" .. aq.level .. (aq.daily and "*" or "") .. "] ") or ""
            r.title:SetText(lvlPrefix .. aq.title)
            local dc = GetQuestDifficultyColor and aq.level and GetQuestDifficultyColor(aq.level)
            if dc then
                r.title:SetTextColor(dc.r, dc.g, dc.b)
            else
                r.title:SetTextColor(1.00, 0.88, 0.42)
            end

            r.sub:ClearAllPoints()
            r.sub:SetPoint("TOPLEFT", 6, -21)
            r.sub:SetWidth(w - 10)
            r.sub:SetText(string.format("%s (%.1f, %.1f)", aq.giver or "NPC", aq.x * 100, aq.y * 100))
            r.sub:SetTextColor(0.68, 0.76, 0.86)

            local h = math.max(36, (r.title.GetStringHeight and r.title:GetStringHeight() or 12) + (r.sub.GetStringHeight and r.sub:GetStringHeight() or 11) + 12)
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", 0, -y)
            r:SetSize(w, h)
            if isTarget then r.bg:Show() r.bar:Show() else r.bg:Hide() r.bar:Hide() end
            r:Show()
            y = y + h + 2
        end
        if used == 0 then
            used = 1
            local r = acquireSideRow(1)
            r.questID, r.availQuest = nil, nil
            r.numBtn.label:SetText("-")
            r.title:ClearAllPoints()
            r.title:SetPoint("TOPLEFT", 30, -4)
            r.title:SetWidth(w - 34)
            r.title:SetText("Нет доступных квестов")
            r.title:SetTextColor(0.70, 0.74, 0.80)
            r.sub:ClearAllPoints()
            r.sub:SetPoint("TOPLEFT", 6, -21)
            r.sub:SetWidth(w - 10)
            r.sub:SetText("Включите 'Все уровни' выше")
            r.sub:SetTextColor(0.56, 0.60, 0.68)
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", 0, 0)
            r:SetSize(w, 38)
            r.bg:Hide()
            r.bar:Hide()
            r:Show()
            y = 40
        end
    else
        for _, q in ipairs(A.quests) do
            if not (A.db.hideComplete and q.complete) then
                used = used + 1
                local r = acquireSideRow(used)
                r.questID = q.id
                r.availQuest = nil
                local isSolo = A.db and A.db.soloQuest == q.id
                r.numBtn.label:SetText(q.complete and "?" or tostring(q.poiNum or q.num or ""))
                if r.numBtn.SetBackdropColor then
                    if isSolo then
                        r.numBtn:SetBackdropColor(0.14, 0.46, 0.28, 0.98)
                        r.numBtn:SetBackdropBorderColor(0.38, 0.98, 0.58, 1)
                        r.numBtn.label:SetTextColor(1, 0.98, 0.80)
                    else
                        r.numBtn:SetBackdropColor(0.10, 0.11, 0.15, 0.92)
                        r.numBtn:SetBackdropBorderColor(0.50, 0.40, 0.22, 0.82)
                        r.numBtn.label:SetTextColor(0.94, 0.82, 0.48)
                    end
                end

                r.title:ClearAllPoints()
                r.title:SetPoint("TOPLEFT", 30, -4)
                r.title:SetWidth(w - 34)
                r.title:SetText(q.title)
                if q.complete then
                    r.title:SetTextColor(0.42, 0.90, 0.54)
                elseif q.id == A.selected then
                    r.title:SetTextColor(1, 0.93, 0.65)
                else
                    r.title:SetTextColor(0.92, 0.89, 0.80)
                end

                local subText = q.complete and "[Готово] К сдаче" or (q.objectives[1] and q.objectives[1].text or q.zone or "")
                r.sub:ClearAllPoints()
                r.sub:SetPoint("TOPLEFT", 6, -21)
                r.sub:SetWidth(w - 10)
                r.sub:SetText(subText)
                r.sub:SetTextColor(0.68, 0.72, 0.79)

                local h = math.max(36, (r.title.GetStringHeight and r.title:GetStringHeight() or 12) + (r.sub.GetStringHeight and r.sub:GetStringHeight() or 11) + 12)
                r:ClearAllPoints()
                r:SetPoint("TOPLEFT", 0, -y)
                r:SetSize(w, h)
                if q.id == A.selected then r.bg:Show() r.bar:Show() else r.bg:Hide() r.bar:Hide() end
                r:Show()
                y = y + h + 2
            end
        end
    end
    for i = used + 1, #sideRows do sideRows[i]:Hide() end
    sideContent:SetHeight(math.max(1, y))
end

local function refreshFilterButtons()
    for kind, btn in pairs(filterButtons) do
        btn:SetActive(A.db and A.db.filters[kind])
    end
    if zoomLabel then
        zoomLabel:SetText(string.format("%.1fx", zoom))
    end
end

local function paint()
    canvas:SetSize(scroll:GetWidth() * zoom, scroll:GetHeight() * zoom)
    terrain()
    drawPins()
    refreshSidebar()
    refreshFilterButtons()
    local id = GetCurrentMapZone and GetCurrentMapZone()
    local continent = GetCurrentMapContinent and GetCurrentMapContinent()
    local name
    if id and id > 0 and continent and continent > 0 and GetMapZones then
        name = select(id, GetMapZones(continent))
    end
    caption:SetText(name or GetMapInfo() or "Карта мира")
end

local function pan(x, y)
    scroll:SetHorizontalScroll(math.max(0, math.min(canvas:GetWidth() - scroll:GetWidth(), x)))
    scroll:SetVerticalScroll(math.max(0, math.min(canvas:GetHeight() - scroll:GetHeight(), y)))
end

local function changeZoom(step, cursor)
    local nextZoom = math.max(1, math.min(4, zoom + step * 0.5))
    if nextZoom == zoom then return end
    local x, y = scroll:GetWidth() / 2, scroll:GetHeight() / 2
    if cursor and GetCursorPosition then
        local cx, cy = GetCursorPosition()
        local es = scroll:GetEffectiveScale()
        if es and es > 0 and scroll:GetLeft() and scroll:GetTop() then
            x, y = cx / es - scroll:GetLeft(), scroll:GetTop() - cy / es
        end
    end
    local ratio = nextZoom / zoom
    zoom = nextZoom
    paint()
    pan((scroll:GetHorizontalScroll() + x) * ratio - x, (scroll:GetVerticalScroll() + y) * ratio - y)
end

local function showQuestZone()
    if not A.selected or stockVisible() then return end
    local id, level
    if GetQuestWorldMapAreaID then id, level = GetQuestWorldMapAreaID(A.selected) end
    if not id or id <= 0 then
        local p = A:MapPoints(A.selected)[1]
        if p then id, level = p.map - 1, p.floor end
    end
    if id and id > 0 and SetMapByID then
        ownContext = true
        if GetCurrentMapAreaID() ~= id + 1 then SetMapByID(id) end
        if level and level > 0 and level ~= floorNumber() and SetDungeonMapLevel then SetDungeonMapLevel(level) end
    end
end

local function updatePlayer()
    if not player or not GetPlayerMapPosition then return end
    local x, y = GetPlayerMapPosition("player")
    if A:ValidMapPosition(x, y) then
        if playerArrow and GetPlayerFacing then
            playerArrow:SetAngle(-(GetPlayerFacing() or 0))
        end
        at(player, x, y)
        player:Show()
    else
        player:Hide()
    end
end

local function createView()
    view = U.Panel("SirusQuestModernMap", UIParent)
    view:Hide()
    view:SetFrameStrata("DIALOG")
    view:SetSize(VIEW_W, VIEW_H)
    view:SetPoint("CENTER")
    view:EnableMouse(true)
    view:SetMovable(true)
    view:SetClampedToScreen(true)
    view:RegisterForDrag("LeftButton")
    view:SetScript("OnDragStart", function(self) self:StartMoving() end)
    view:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)

    caption = U.Text(view, "GameFontNormalLarge")
    caption:SetPoint("TOPLEFT", 14, -9)
    caption:SetWidth(270)
    caption:SetHeight(20)
    caption:SetTextColor(0.98, 0.87, 0.54)

    note = U.Text(view, "GameFontHighlightSmall")
    note:SetPoint("BOTTOMLEFT", 14, 9)
    note:SetWidth(290)
    note:SetHeight(16)
    note:SetTextColor(0.76, 0.80, 0.86)

    local function topBtn(label, width, x, callback)
        local b = U.Button(view, label, width, callback, 20)
        b:SetPoint("TOPRIGHT", x, -8)
        return b
    end
    topBtn("X", 24, -8, function() view:Hide() end)
    topBtn("Опции", 50, -35, function()
        if A.ToggleSettings then A:ToggleSettings() elseif A.OpenSettings then A:OpenSettings() end
    end)
    topBtn("+", 24, -88, function() changeZoom(1) end)
    zoomLabel = U.Text(view, "GameFontHighlightSmall", "1.0x")
    zoomLabel:SetPoint("TOPRIGHT", -116, -12)
    topBtn("-", 24, -148, function() changeZoom(-1) end)
    topBtn("К цели", 60, -175, function()
        showQuestZone()
        A:RefreshMap()
    end)
    topBtn("Игрок", 54, -238, function()
        if not stockVisible() and SetMapToCurrentZone then
            ownContext = true
            SetMapToCurrentZone()
            A:RefreshMap()
        end
    end)

    -- Bottom filter bar (including Questie-style Available Quests filter)
    local filterDefs = {
        { "area", "Области", 58 },
        { "mob", "Мобы", 48 },
        { "npc", "NPC", 42 },
        { "object", "Объекты", 60 },
        { "available", "! Квесты", 66 },
    }
    local fx = -116
    for i = #filterDefs, 1, -1 do
        local def = filterDefs[i]
        local kind = def[1]
        local fb = U.Button(view, def[2], def[3], function()
            A.db.filters[kind] = not A.db.filters[kind]
            A:RefreshMap()
        end, 19)
        fb:SetPoint("BOTTOMRIGHT", fx, 7)
        filterButtons[kind] = fb
        fx = fx - def[3] - 4
    end

    -- Alpha quick controls
    local alphaMinus = U.Button(view, "Прозр -", 50, function()
        A.db.mapAlpha = A.Clamp((A.db.mapAlpha or 0.96) - 0.10, 0.96, 0.40, 1)
        view:SetAlpha(A.db.mapAlpha)
    end, 19)
    alphaMinus:SetPoint("BOTTOMRIGHT", -62, 7)
    local alphaPlus = U.Button(view, "Прозр +", 50, function()
        A.db.mapAlpha = A.Clamp((A.db.mapAlpha or 0.96) + 0.10, 0.96, 0.40, 1)
        view:SetAlpha(A.db.mapAlpha)
    end, 19)
    alphaPlus:SetPoint("BOTTOMRIGHT", -8, 7)

    scroll = CreateFrame("ScrollFrame", nil, view)
    scroll:SetSize(600, 400)
    scroll:SetPoint("TOPLEFT", 12, -34)
    canvas = CreateFrame("Frame", nil, scroll)
    canvas:SetSize(600, 400)
    scroll:SetScrollChild(canvas)
    scroll:EnableMouse(true)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(_, d) changeZoom(d, true) end)
    scroll:SetScript("OnMouseDown", function(_, buttonName)
        if buttonName == "RightButton" then
            if not stockVisible() and ZoomOut then
                ownContext = true
                ZoomOut()
                A:RefreshMap()
            end
            return
        end
        if buttonName ~= "LeftButton" or not GetCursorPosition then return end
        if IsAltKeyDown and IsAltKeyDown() and A.db and A.db.chatWaypoints and A.SetCustomWaypoint then
            local cx, cy = GetCursorPosition()
            local es = scroll:GetEffectiveScale() or 1
            if es > 0 and scroll:GetLeft() and scroll:GetTop() and canvas:GetWidth() > 0 and canvas:GetHeight() > 0 then
                local lx = (cx / es - scroll:GetLeft()) + scroll:GetHorizontalScroll()
                local ly = (scroll:GetTop() - cy / es) + scroll:GetVerticalScroll()
                local mx, my = lx / canvas:GetWidth(), ly / canvas:GetHeight()
                if A:ValidMapPosition(mx, my) then
                    A:SetCustomWaypoint(GetCurrentMapAreaID(), floorNumber(), mx, my,
                        string.format("Точка %.1f, %.1f", mx * 100, my * 100))
                    return
                end
            end
        end
        local x, y = GetCursorPosition()
        drag = { x, y, scroll:GetHorizontalScroll(), scroll:GetVerticalScroll() }
    end)
    scroll:SetScript("OnMouseUp", function() drag = nil end)

    -- Retail & Questie Quest Sidebar on the right side of the map (Active | Available tabs)
    local sidePanel = CreateFrame("Frame", nil, view, "SirusQuestModernPanelTemplate")
    sidePanel:SetPoint("TOPLEFT", scroll, "TOPRIGHT", 8, 0)
    sidePanel:SetPoint("BOTTOMRIGHT", view, "BOTTOMRIGHT", -10, 32)
    if sidePanel.SetBackdropColor then sidePanel:SetBackdropColor(0.03, 0.035, 0.05, 0.85) end
    if sidePanel.SetBackdropBorderColor then sidePanel:SetBackdropBorderColor(0.38, 0.30, 0.16, 0.70) end

    tabActiveBtn = U.Button(sidePanel, "Активные", 98, function()
        sideMode = "active"
        refreshSidebar()
    end, 19)
    tabActiveBtn:SetPoint("TOPLEFT", 5, -5)

    tabAvailBtn = U.Button(sidePanel, "Доступные", 98, function()
        sideMode = "available"
        refreshSidebar()
    end, 19)
    tabAvailBtn:SetPoint("TOPRIGHT", -5, -5)

    sideSoloBtn = U.Button(sidePanel, "Миникарта: Показать все", 198, function()
        if A.ClearSoloMinimap then A:ClearSoloMinimap() end
    end, 17)
    sideSoloBtn:SetPoint("TOPLEFT", 6, -27)
    sideSoloBtn:SetActive(true)
    sideSoloBtn:Hide()

    lvlFilterBtn = U.Button(sidePanel, "Все уровни: ВЫКЛ", 198, function()
        A.db.showAllAvailableLevels = not A.db.showAllAvailableLevels
        A:RefreshMap()
    end, 17)
    lvlFilterBtn:SetPoint("TOPLEFT", 6, -27)
    lvlFilterBtn:Hide()

    sideScroll = CreateFrame("ScrollFrame", nil, sidePanel)
    sideScroll:SetPoint("TOPLEFT", 4, -28)
    sideScroll:SetPoint("BOTTOMRIGHT", -4, 4)
    sideContent = CreateFrame("Frame", nil, sideScroll)
    sideContent:SetSize(1, 1)
    sideScroll:SetScrollChild(sideContent)
    sideScroll:EnableMouseWheel(true)
    sideScroll:SetScript("OnMouseWheel", function(f, steps)
        local limit = math.max(0, sideContent:GetHeight() - f:GetHeight())
        f:SetVerticalScroll(math.max(0, math.min(limit, f:GetVerticalScroll() - steps * 32)))
    end)

    local ok, b = pcall(CreateFrame, "QuestPOIFrame", nil, canvas)
    if ok and b and b.DrawQuestBlob and WorldMapBlobFrame_OnLoad then
        blob = b
        blob:SetAllPoints(canvas)
        blob:EnableMouse(false)
        local region = blob:CreateTexture(nil, "ARTWORK")
        region:SetAllPoints(blob)
        WorldMapBlobFrame_OnLoad(blob)
    end

    local marker = CreateFrame("Frame", nil, canvas)
    marker:SetSize(18, 18)
    marker:SetFrameLevel(canvas:GetFrameLevel() + 9)
    player = marker
    if U.CreateVectorArrow then
        playerArrow = U.CreateVectorArrow(marker, 18, 0.55)
        playerArrow:SetPoint("CENTER")
        playerArrow:SetColor(0.35, 0.96, 0.62, 1)
    end

    local elapsed = 0
    view:SetScript("OnUpdate", function(_, dt)
        if drag and GetCursorPosition then
            local cx, cy = GetCursorPosition()
            local s = scroll:GetEffectiveScale()
            if s and s > 0 then
                pan(drag[3] + (drag[1] - cx) / s, drag[4] + (cy - drag[2]) / s)
            end
        end
        elapsed = elapsed + (dt or 0)
        if elapsed >= 0.2 then
            elapsed = 0
            updatePlayer()
        end
    end)
    view:SetScript("OnHide", function()
        drag = nil
        if ownContext and not stockVisible() then
            if oldMap and oldMap > 0 and SetMapByID then
                SetMapByID(oldMap - 1)
                if oldFloor and oldFloor > 0 and SetDungeonMapLevel then SetDungeonMapLevel(oldFloor) end
            elseif oldContinent and SetMapZoom then
                SetMapZoom(oldContinent)
            elseif SetMapToCurrentZone then
                SetMapToCurrentZone()
            end
        end
        ownContext = nil
    end)
    if type(UISpecialFrames) == "table" then
        table.insert(UISpecialFrames, "SirusQuestModernMap")
    end
end

function A:OpenMap()
    if not self.db or not self.db.map then return end
    if not view then createView() end
    if not view:IsShown() then
        oldMap, oldFloor, oldContinent = GetCurrentMapAreaID(), floorNumber(), GetCurrentMapContinent and GetCurrentMapContinent()
        if not stockVisible() then
            ownContext = true
            if SetMapToCurrentZone then SetMapToCurrentZone() end
            showQuestZone()
        end
        zoom, lastSelection = 1, self.selected
        view:Show()
        pan(0, 0)
    end
    self:RefreshMap()
    if self.RefreshNavigation then self:RefreshNavigation() end
end

function A:ToggleMap()
    if view and view:IsShown() then
        view:Hide()
    else
        self:OpenMap()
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

    local function acquirePin(idx)
        local p = pool[idx]
        if p then return p end
        p = CreateFrame("Button", prefix .. idx, host)
        p:SetFrameStrata(host.GetFrameStrata and host:GetFrameStrata() or "FULLSCREEN")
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
                GameTooltip:AddLine(string.format("%.1f, %.1f | ЛКМ: стрелка-навигатор", self.point.x * 100, self.point.y * 100), 0.42, 0.94, 0.58)
                GameTooltip:Show()
                return
            end
            local q = self.questID and A.byID[self.questID]
            GameTooltip:AddLine(q and q.title or "Точка задания", 0.98, 0.88, 0.48)
            GameTooltip:AddLine(self.point.label or labels[self.point.kind] or "", 0.90, 0.94, 0.98, true)
            GameTooltip:AddLine(string.format("%.1f, %.1f", self.point.x * 100, self.point.y * 100), 0.55, 0.88, 0.96)
            GameTooltip:Show()
        end)
        p:SetScript("OnLeave", function()
            if GameTooltip then GameTooltip:Hide() end
        end)
        pool[idx] = p
        return p
    end

    local shown = 0
    local solo = A.db.soloQuest
    for _, q in ipairs(A.quests or {}) do
        if (solo and q.id == solo) or (not solo and not (A.db.hideComplete and q.complete)) then
            for _, pt in ipairs(A:MapPoints(q.id)) do
                if pt.map == map and (pt.floor or 0) == floor and pt.kind == "object"
                    and (not compat.skipGenericMapPins or pt.static or pt.learned) then
                    shown = shown + 1
                    local pin = acquirePin(shown)
                    pin.questID = q.id
                    pin.point = pt
                    pin.availTex:Hide()
                    local sz = (q.id == A.selected) and 20 or 16
                    styleObjectAddonIcon(pin, sz, 1)
                    pin:ClearAllPoints()
                    pin:SetPoint("CENTER", detail, "TOPLEFT", pt.x * w * coordScale, -pt.y * h * coordScale)
                    pin:Show()
                end
            end
        end
    end
    if not solo and A.db.filters and A.db.filters.available ~= false and not compat.skipGenericMapPins and A.GetAvailableQuests then
        for _, aq in ipairs(A:GetAvailableQuests(map, floor)) do
            shown = shown + 1
            local pin = acquirePin(shown)
            pin.questID = aq.id
            pin.point = aq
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
            pin:SetPoint("CENTER", detail, "TOPLEFT", aq.x * w * coordScale, -aq.y * h * coordScale)
            pin:Show()
        end
    end
    if A.customWaypoint and A.customWaypoint.map == map and (A.customWaypoint.floor or 0) == floor then
        shown = shown + 1
        local pin = acquirePin(shown)
        pin.questID = A.selected
        pin.point = A.customWaypoint
        clearCustomPinArt(pin)
        pin.availTex:Hide()
        pin:SetSize(16, 16)
        pin.ring:SetVertexColor(1.00, 0.95, 0.55, 1.00)
        pin.core:SetVertexColor(0.68, 0.42, 1.00, 1.00)
        pin.ring:Show()
        pin.core:Show()
        pin:ClearAllPoints()
        pin:SetPoint("CENTER", detail, "TOPLEFT", A.customWaypoint.x * w * coordScale, -A.customWaypoint.y * h * coordScale)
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
    local host = _G.WorldMapPOIFrame or detail
    if A.db and A.db.minimapPins and stockVisible() and host and detail then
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
    if A.db and A.db.minimapPins and narciMapCanvasVisible() and narciCanvas then
        populateOverlayPinPool(narciMapPins, "SirusQuestModernNarciMapPin", narciCanvas.overlayFrame or narciCanvas, narciCanvas, 1)
    else
        for i = 1, #narciMapPins do narciMapPins[i]:Hide() end
    end
end

function A:RefreshMap()
    if not self.db then return end
    local compat = self.GetCompatState and self:GetCompatState() or {}
    if view and view:IsShown() and (not self.db.map or (compat.auto and (stockVisible() or narciMapCanvasVisible()))) then
        view:Hide()
    end
    if view and view:IsShown() and self.selected ~= lastSelection then
        lastSelection = self.selected
        showQuestZone()
    end
    if self.db.navigation or self.db.minimapPins or stockVisible() or narciMapCanvasVisible() or (view and view:IsShown()) then
        readNative()
    else
        native = {}
    end
    if self.RefreshMinimapPins then self:RefreshMinimapPins() end
    updateStockWorldMapPins()
    if not view or not view:IsShown() then return end
    local id, floor = GetCurrentMapAreaID(), floorNumber()
    if lastMap ~= id or lastFloor ~= floor then zoom = 1 pan(0, 0) end
    lastMap, lastFloor = id, floor
    local maxW = UIParent and UIParent.GetWidth and (UIParent:GetWidth() / (VIEW_W + 16)) or 1
    local maxH = UIParent and UIParent.GetHeight and (UIParent:GetHeight() / (VIEW_H + 16)) or 1
    view:SetScale(math.min(self.db.scale, maxW, maxH))
    view:SetAlpha(self.db.mapAlpha or self.db.alpha)
    paint()
    updatePlayer()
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

                if pt.kind == "npc" then
                    clearCustomPinArt(pin)
                    pin:SetSize(16, 16)
                    pin.ring:Hide()
                    pin.core:Hide()
                    pin.icon:SetTexture("Interface\\GossipFrame\\ActiveQuestIcon")
                    pin.icon:Show()
                elseif pt.kind == "object" then
                    local sz = entry.primary and 16 or 13
                    styleObjectAddonIcon(pin, sz, clamped and 0.80 or 1.0)
                else
                    clearCustomPinArt(pin)
                    local c = colors[pt.kind] or colors.area
                    pin:SetSize(entry.primary and 11 or 9, entry.primary and 11 or 9)
                    pin.icon:Hide()
                    pin.ring:SetVertexColor(0.08, 0.08, 0.10, clamped and 0.65 or 0.90)
                    pin.core:SetVertexColor(c[1], c[2], c[3], clamped and 0.70 or 0.95)
                    pin.ring:Show()
                    pin.core:Show()
                end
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
            for _, pt in ipairs(pts) do
                local allowPin = true
                if compat.skipGenericMapPins and not (pt.static or pt.learned) then
                    allowPin = false
                end
                -- Always show exact static object pins inside areas; skip vague fallback area center when exact pins exist
                if allowPin and not pt.isFallbackArea and (isPrimary or pt.kind == "object" or pt.kind == "npc") then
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
