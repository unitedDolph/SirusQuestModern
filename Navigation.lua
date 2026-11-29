local A, U = SirusQuestModern, SirusQuestModern.UI
local panel, arrowWidget, title, status, counter, clearWayBtn, itemBtn
local quest, points, current = nil, {}, 0
local pendingItemUpdate = false

-- 2D Vector Compass Arrow built from guaranteed WHITE8X8 quads (0 external/missing BLP risk, works on /reload)
local ARROW_SHAPE = {
    { 10.5,  0.0, 3.6 },
    {  7.8, -2.0, 4.0 }, {  7.8,  0.0, 4.2 }, {  7.8,  2.0, 4.0 },
    {  5.0, -4.2, 4.0 }, {  5.0,  0.0, 4.2 }, {  5.0,  4.2, 4.0 },
    {  2.2, -6.4, 3.8 }, {  2.2,  0.0, 4.0 }, {  2.2,  6.4, 3.8 },
    { -1.2,  0.0, 4.0 },
    { -4.6,  0.0, 4.0 },
    { -8.0,  0.0, 3.8 },
}

function U.CreateVectorArrow(parent, dialSize, scaleFactor)
    local sf = scaleFactor or 1
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(dialSize or 30, dialSize or 30)

    local ring = holder:CreateTexture(nil, "BACKGROUND")
    ring:SetAllPoints()
    ring:SetTexture("Interface\\Buttons\\WHITE8X8")
    ring:SetVertexColor(0.42, 0.34, 0.16, 0.55)

    local bg = holder:CreateTexture(nil, "BORDER")
    bg:SetPoint("TOPLEFT", 1, -1)
    bg:SetPoint("BOTTOMRIGHT", -1, 1)
    bg:SetTexture("Interface\\Buttons\\WHITE8X8")
    bg:SetVertexColor(0.04, 0.05, 0.08, 0.92)

    local shadows, fills = {}, {}
    for i, node in ipairs(ARROW_SHAPE) do
        local sz = node[3] * sf
        local sh = holder:CreateTexture(nil, "ARTWORK")
        sh:SetTexture("Interface\\Buttons\\WHITE8X8")
        sh:SetSize(sz + 2, sz + 2)
        sh:SetVertexColor(0.02, 0.03, 0.05, 0.95)
        shadows[i] = sh

        local fl = holder:CreateTexture(nil, "OVERLAY")
        fl:SetTexture("Interface\\Buttons\\WHITE8X8")
        fl:SetSize(sz, sz)
        fl:SetVertexColor(0.98, 0.84, 0.32, 1)
        fills[i] = fl
    end

    holder.visibleArrow = false

    function holder:SetAngle(angle)
        local fx, fy = math.sin(angle), math.cos(angle)
        local rx, ry = math.cos(angle), -math.sin(angle)
        for i, node in ipairs(ARROW_SHAPE) do
            local along, across = node[1] * sf, node[2] * sf
            local px = along * fx + across * rx
            local py = along * fy + across * ry
            shadows[i]:ClearAllPoints()
            shadows[i]:SetPoint("CENTER", self, "CENTER", px, py)
            shadows[i]:Show()
            fills[i]:ClearAllPoints()
            fills[i]:SetPoint("CENTER", self, "CENTER", px, py)
            fills[i]:Show()
        end
        self.visibleArrow = true
    end

    function holder:SetColor(r, g, b, a)
        for i = 1, #fills do
            fills[i]:SetVertexColor(r, g, b, a or 1)
        end
    end

    function holder:HideArrowGlyph()
        for i = 1, #fills do
            shadows[i]:Hide()
            fills[i]:Hide()
        end
        self.visibleArrow = false
    end

    holder:SetAngle(0)
    return holder
end

local function same(a, b)
    return a and b and a.map == b.map and (a.floor or 0) == (b.floor or 0)
        and a.x == b.x and a.y == b.y and a.kind == b.kind
end

local function resolveZoneSize(mapID, floor)
    if floor ~= 0 then return nil end
    if A.MapSizes and mapID and A.MapSizes[mapID] then
        return A.MapSizes[mapID]
    end
    local tex = GetMapInfo and GetMapInfo()
    if tex and A.MapExtentsByTexture and A.MapExtentsByTexture[tex] then
        return A.MapExtentsByTexture[tex]
    end
    return nil
end

-- Distances are comparable only on the player's current map and floor.
function A:PointDistance(p)
    if not p or not GetCurrentMapAreaID or not GetPlayerMapPosition then return nil end
    if self.EnsureLivePlayerZone then self:EnsureLivePlayerZone() end
    local map = GetCurrentMapAreaID()
    local floor = GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() or 0
    if map ~= p.map or floor ~= (p.floor or 0) then return nil end
    if floor > 0 and (not GetPlayerDungeonMapLevel or GetPlayerDungeonMapLevel() ~= floor) then return nil end
    local x, y = GetPlayerMapPosition("player")
    if not self:ValidMapPosition(x, y) then return nil end
    local size = resolveZoneSize(map, floor)
    local w, h = size and size[1] or 1002, size and size[2] or 668
    return math.sqrt(((p.x - x) * w)^2 + ((p.y - y) * h)^2)
end

function A:QuestDistance(id)
    local best
    for _, p in ipairs(self:MapPoints(id)) do
        local d = self:PointDistance(p)
        if d and (not best or d < best) then best = d end
    end
    return best
end

local function update()
    if panel then
        local mapOpen = (_G.WorldMapFrame and _G.WorldMapFrame.IsVisible and _G.WorldMapFrame:IsVisible())
            or (_G.SirusQuestModernMap and _G.SirusQuestModernMap.IsVisible and _G.SirusQuestModernMap:IsVisible())
            or (_G.NarcissusSirus_QuestLog and _G.NarcissusSirus_QuestLog.IsVisible and _G.NarcissusSirus_QuestLog:IsVisible())
        local targetStrata = mapOpen and "FULLSCREEN_DIALOG" or "HIGH"
        if panel.GetFrameStrata and panel:GetFrameStrata() ~= targetStrata then
            panel:SetFrameStrata(targetStrata)
        end
    end

    if A.EnsureLivePlayerZone then A:EnsureLivePlayerZone() end
    if A.UpdatePlayerPosition then A:UpdatePlayerPosition() end

    local p = points[current]
    if not p then
        arrowWidget:HideArrowGlyph()
        status:SetTextColor(0.65, 0.68, 0.74)
        status:SetText("Координаты цели неизвестны")
        return
    end
    local floor = GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() or 0
    local mapID = GetCurrentMapAreaID and GetCurrentMapAreaID()
    local hopLabel
    if p.kind == "waypoint" and (mapID ~= p.map or floor ~= (p.floor or 0)) and A.GetNextRouteHop then
        local hop = A:GetNextRouteHop()
        if hop and hop.kind == "exit" and hop.map == mapID and (hop.floor or 0) == floor then
            hopLabel = hop.label
            p = hop
        end
    end
    if mapID ~= p.map or floor ~= (p.floor or 0) then
        local from = floor == 0 and A.ContinentMapBounds and A.ContinentMapBounds[mapID]
        local to = (p.floor or 0) == 0 and A.ContinentMapBounds and A.ContinentMapBounds[p.map]
        local x, y = GetPlayerMapPosition("player")
        if from and to and from[1] == to[1] and A:ValidMapPosition(x, y) then
            local dx = ((to[2] + p.x * (to[3] - to[2])) - (from[2] + x * (from[3] - from[2]))) * (from[3] < from[2] and -1 or 1)
            local dy = ((to[4] + p.y * (to[5] - to[4])) - (from[4] + y * (from[5] - from[4]))) * (from[5] < from[4] and -1 or 1)
            arrowWidget:SetColor(0.75, 0.68, 0.42, 1)
            arrowWidget:SetAngle(math.atan2(dx, -dy) + (GetPlayerFacing and GetPlayerFacing() or 0))
            status:SetTextColor(0.86, 0.75, 0.48)
            status:SetText(string.format("Другая зона: %d ярд. по прямой", math.floor(math.sqrt(dx * dx + dy * dy) + 0.5)))
            return
        end
        arrowWidget:HideArrowGlyph()
        status:SetTextColor(0.86, 0.75, 0.48)
        status:SetText("Другая зона — ПКМ: открыть карту")
        return
    end
    if floor > 0 and (not GetPlayerDungeonMapLevel or GetPlayerDungeonMapLevel() ~= floor) then
        arrowWidget:HideArrowGlyph()
        status:SetTextColor(0.86, 0.75, 0.48)
        status:SetText("Этаж игрока не подтверждён")
        return
    end
    local x, y = GetPlayerMapPosition("player")
    if not A:ValidMapPosition(x, y) then
        arrowWidget:HideArrowGlyph()
        status:SetTextColor(0.65, 0.68, 0.74)
        status:SetText("Позиция игрока недоступна")
        return
    end
    local size = resolveZoneSize(mapID, floor)
    local w, h
    if size then
        w, h = size[1], size[2]
    elseif floor == 0 and type(p.widthYards) == "number" and p.widthYards > 0
            and type(p.heightYards) == "number" and p.heightYards > 0 then
        w, h = p.widthYards, p.heightYards
    end
    local dx, dy = (p.x - x) * (w or 1002), (p.y - y) * (h or 668)
    local dist = math.sqrt(dx * dx + dy * dy)
    if dist == 0 or (w and dist <= 6) then
        if p.kind == "waypoint" and A.customWaypoint == p then
            A.customWaypoint = nil
            if A.ShowQuestToast then A:ShowQuestToast("Путевая точка", "Вы прибыли в указанную точку!", true) end
            if A.RefreshMap then A:RefreshMap() end
            if A.RefreshMinimapPins then A:RefreshMinimapPins() end
            A:RefreshNavigation()
            return
        end
        arrowWidget:SetColor(0.32, 0.96, 0.56, 1)
        arrowWidget:SetAngle(0)
        status:SetTextColor(0.38, 0.94, 0.54)
        status:SetText(hopLabel and (hopLabel .. " — пройдите далее") or "Вы у цели задания!")
        return
    end
    if w then
        local yds = math.floor(dist + 0.5)
        if hopLabel then
            arrowWidget:SetColor(0.22, 0.94, 0.82, 1)
            status:SetTextColor(0.50, 0.96, 0.88)
            status:SetText(string.format("%s (%d ярд.)", hopLabel, yds))
        elseif p.kind == "waypoint" then
            arrowWidget:SetColor(0.82, 0.56, 1.00, 1)
            status:SetTextColor(0.88, 0.74, 1.00)
        elseif yds < 35 then
            arrowWidget:SetColor(0.30, 0.96, 0.56, 1)
            status:SetTextColor(0.42, 0.94, 0.56)
        elseif yds < 140 then
            arrowWidget:SetColor(1.00, 0.84, 0.30, 1)
            status:SetTextColor(0.98, 0.86, 0.46)
        else
            arrowWidget:SetColor(0.36, 0.90, 0.98, 1)
            status:SetTextColor(0.84, 0.88, 0.94)
        end
        status:SetText(string.format("%s%d ярд. | %.1f, %.1f", p.isFallbackArea and "~" or "", yds, p.x * 100, p.y * 100))
    else
        arrowWidget:SetColor(1.00, 0.84, 0.30, 1)
        status:SetTextColor(0.84, 0.88, 0.94)
        status:SetText(string.format("Примерная точка (%.1f, %.1f)", p.x * 100, p.y * 100))
    end
    local facing = GetPlayerFacing and GetPlayerFacing() or 0
    arrowWidget:SetAngle(math.atan2(dx, -dy) + facing)
end

local function createPanel()
    panel = U.Panel("SirusQuestModernNavigation", UIParent)
    panel:SetFrameStrata("HIGH")
    panel:SetSize(288, 56)
    panel:SetClampedToScreen(true)
    panel:SetMovable(true)
    panel:EnableMouse(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", function(self)
        if not A.db.locked then self:StartMoving() end
    end)
    panel:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        if self:GetCenter() and UIParent and UIParent.GetWidth then
            local cx, top = self:GetCenter(), self:GetTop()
            local scale = self:GetScale() or 1
            A.db.navX = cx - (UIParent:GetWidth() / scale) * 0.5
            A.db.navY = top - (UIParent:GetHeight() / scale)
        end
    end)
    panel:SetScript("OnMouseUp", function(_, btn)
        if btn == "RightButton" then
            if A.OpenMap then
                A:OpenMap()
                if A.customWaypoint and SetMapByID then
                    SetMapByID(A.customWaypoint.map)
                    if A.RefreshMap then A:RefreshMap() end
                elseif A.ShowSelectedQuestZone then A:ShowSelectedQuestZone() end
            elseif A.ToggleSettings then
                A:ToggleSettings()
            end
        end
    end)

    arrowWidget = U.CreateVectorArrow(panel, 30, 1.0)
    arrowWidget:SetPoint("LEFT", 8, 0)

    title = U.Text(panel, "GameFontNormal")
    title:SetPoint("TOPLEFT", 44, -9)
    title:SetSize(180, 16)
    title:SetTextColor(0.98, 0.88, 0.55)

    status = U.Text(panel, "GameFontHighlightSmall")
    status:SetPoint("BOTTOMLEFT", 44, 8)
    status:SetSize(184, 14)

    for i, label in ipairs({"<", ">"}) do
        local step = i == 1 and -1 or 1
        local b = U.Button(panel, label, 22, function() A:NextPoint(step) end, 19)
        b:SetPoint("TOPRIGHT", -31 + (i - 1) * 24, -7)
    end
    clearWayBtn = U.Button(panel, "X", 20, function()
        A:ClearCustomWaypoint()
    end, 19)
    clearWayBtn:SetPoint("TOPRIGHT", -55, -7)
    clearWayBtn:Hide()
    counter = U.Text(panel, "GameFontHighlightSmall")
    counter:SetPoint("BOTTOMRIGHT", -9, 9)
    counter:SetTextColor(0.72, 0.76, 0.84)

    local elapsed = 0
    panel:SetScript("OnUpdate", function(_, dt)
        elapsed = elapsed + (dt or 0)
        if elapsed >= 0.06 then
            elapsed = 0
            update()
        end
    end)
end

local function showTarget()
    local p = points[current]
    local q = A.byID[quest]
    title:SetText((p and p.label) or (q and q.title) or "Цель задания")
    counter:SetText(#points > 0 and (current .. "/" .. #points) or "")
    update()
end

local function hasVisibleNativeItemButton()
    if _G.ObjectiveTrackerFrame and _G.ObjectiveTrackerFrame.IsVisible and _G.ObjectiveTrackerFrame:IsVisible()
        and type(_G.QuestObjectiveTracker) == "table"
        and type(_G.QuestObjectiveTracker.usedRightEdgeFrames) == "table" then
        for _, f in pairs(_G.QuestObjectiveTracker.usedRightEdgeFrames) do
            if f and f.IsVisible and f:IsVisible() then return true end
        end
    end
    if _G.WatchFrame and _G.WatchFrame.IsVisible and _G.WatchFrame:IsVisible() then
        for i = 1, 10 do
            local wfItem = _G["WatchFrameItem" .. i]
            if wfItem and wfItem.IsVisible and wfItem:IsVisible() then return true end
        end
    end
    return false
end

local function updateQuestItemButton()
    if InCombatLockdown and InCombatLockdown() then
        pendingItemUpdate = true
        return
    end
    pendingItemUpdate = false
    local compat = A.GetCompatState and A:GetCompatState() or {}
    if not A.db or not A.db.questItemButton or not panel or not panel:IsShown()
        or (compat.auto and hasVisibleNativeItemButton()) then
        if itemBtn then itemBtn:Hide() end
        return
    end
    local q = A.selected and A.byID[A.selected]
    if not (q and q.itemLink and q.itemIcon and not q.complete) then
        for _, cand in ipairs(A.quests or {}) do
            if cand.itemLink and cand.itemIcon and not cand.complete then
                q = cand
                break
            end
        end
    end
    if not (q and q.itemLink and q.itemIcon and not q.complete) then
        if itemBtn then itemBtn:Hide() end
        return
    end
    if not itemBtn then
        local ok, btn = pcall(CreateFrame, "Button", "SirusQuestModernQuestItemButton", UIParent, "SecureActionButtonTemplate")
        if not ok or not btn then return end
        itemBtn = btn
        itemBtn:SetSize(38, 38)
        itemBtn:RegisterForClicks("AnyUp")
        local bg = itemBtn:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetTexture(0.05, 0.06, 0.09, 0.95)
        local border = itemBtn:CreateTexture(nil, "OVERLAY")
        border:SetPoint("TOPLEFT", -1, 1)
        border:SetPoint("BOTTOMRIGHT", 1, -1)
        border:SetTexture("Interface\\Buttons\\UI-Quickslot2")
        itemBtn.icon = itemBtn:CreateTexture(nil, "ARTWORK")
        itemBtn.icon:SetPoint("TOPLEFT", 3, -3)
        itemBtn.icon:SetPoint("BOTTOMRIGHT", -3, 3)
        itemBtn.charges = U.Text(itemBtn, "GameFontNormalSmall", "")
        itemBtn.charges:SetPoint("BOTTOMRIGHT", -2, 2)
        itemBtn:SetScript("OnEnter", function(self)
            if not GameTooltip then return end
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            GameTooltip:ClearLines()
            GameTooltip:AddLine("Предмет задания", 0.98, 0.86, 0.48)
            if self.questTitle then GameTooltip:AddLine(self.questTitle, 0.85, 0.90, 0.96) end
            GameTooltip:AddLine("ЛКМ: Использовать квестовый предмет", 0.45, 0.92, 0.58)
            GameTooltip:Show()
        end)
        itemBtn:SetScript("OnLeave", function()
            if GameTooltip then GameTooltip:Hide() end
        end)
    end
    local itemName = q.itemLink:match("%[(.-)%]") or q.itemLink
    if itemBtn.SetAttribute then
        itemBtn:SetAttribute("type", "item")
        itemBtn:SetAttribute("item", itemName)
    end
    itemBtn.questTitle = q.title
    itemBtn.icon:SetTexture(q.itemIcon)
    itemBtn.charges:SetText((q.itemCharges and q.itemCharges > 1) and tostring(q.itemCharges) or "")
    itemBtn:SetScale(A.db.scale)
    itemBtn:ClearAllPoints()
    itemBtn:SetPoint("RIGHT", panel, "LEFT", -6, 0)
    itemBtn:Show()
end

local combatWatcher = CreateFrame("Frame")
combatWatcher:RegisterEvent("PLAYER_REGEN_ENABLED")
combatWatcher:SetScript("OnEvent", function()
    if pendingItemUpdate then updateQuestItemButton() end
end)

function A:SetCustomWaypoint(mapID, floor, xNorm, yNorm, label, isAvailableQuest)
    if not mapID or mapID <= 0 or not self:ValidMapPosition(xNorm, yNorm) then return false end
    local size = (not floor or floor == 0) and self.MapSizes and self.MapSizes[mapID]
    if self.db then self.db.navigation = true end
    self.customWaypoint = {
        map = mapID,
        floor = floor or 0,
        x = xNorm,
        y = yNorm,
        kind = "waypoint",
        isAvailableQuest = isAvailableQuest and true or false,
        label = label or string.format("Точка %.1f, %.1f", xNorm * 100, yNorm * 100),
        widthYards = size and size[1],
        heightYards = size and size[2],
    }
    if self.RefreshMap then self:RefreshMap() end
    if self.RefreshMinimapPins then self:RefreshMinimapPins() end
    self:RefreshNavigation()
    return true
end

function A:IsArrowVisible()
    return panel and panel:IsShown() and arrowWidget and arrowWidget.visibleArrow and true or false
end

function A:ClearCustomWaypoint()
    if not self.customWaypoint then return end
    self.customWaypoint = nil
    if self.RefreshMap then self:RefreshMap() end
    if self.RefreshMinimapPins then self:RefreshMinimapPins() end
    self:RefreshNavigation()
end

function A:RefreshNavigation()
    local compat = self.GetCompatState and self:GetCompatState() or {}
    local hasQuest = self.selected and self.byID[self.selected] ~= nil
    local skip = compat.skipArrow and not self.forceShowArrow
    if not self.db or not self.db.navigation or skip or (not hasQuest and not self.customWaypoint) then
        if panel then panel:Hide() end
        if itemBtn and not (InCombatLockdown and InCombatLockdown()) then itemBtn:Hide() end
        quest, points, current = nil, {}, 0
        return
    end
    if not panel then createPanel() end
    if self.customWaypoint then
        quest = self.selected
        points = { self.customWaypoint }
        current = 1
        if clearWayBtn then clearWayBtn:Show() end
    else
        if clearWayBtn then clearWayBtn:Hide() end
        quest, points = self.selected, self:MapPoints(self.selected)
        current = #points > 0 and 1 or 0
        local best, bestFallback
        for i, p in ipairs(points) do
            local d = self:PointDistance(p)
            local fallback = p.isFallbackArea and 1 or 0
            if d and (not best or fallback < bestFallback or (fallback == bestFallback and d < best)) then
                current, best, bestFallback = i, d, fallback
            end
        end
    end
    panel:SetScale(self.db.scale)
    panel:SetAlpha(self.db.alpha)
    panel:ClearAllPoints()
    panel:SetPoint("TOP", UIParent, "TOP", self.db.navX or 0, self.db.navY or -62)
    panel:Show()
    showTarget()
    updateQuestItemButton()
end

function A:SetNavigationPoint(id, point)
    if id ~= quest then return end
    for i, p in ipairs(points) do
        if same(point, p) then
            current = i
            showTarget()
            return
        end
    end
end

function A:FocusQuestObjective(id, objective)
    local q = self.byID and self.byID[id]
    if quest ~= id or self.customWaypoint or not q or not objective or objective.done then return false end
    local index
    for i, obj in ipairs(q.objectives or {}) do
        if obj == objective then index = i break end
    end
    if not index then return false end
    local best, distance
    for _, point in ipairs(self:MapPoints(id)) do
        if point.objIndex == index then
            local d = self:PointDistance(point)
            if not best or (d and (not distance or d < distance)) then
                best, distance = point, d
            end
        end
    end
    if not best then return false end
    self:SetNavigationPoint(id, best)
    return true
end

function A:NextPoint(delta)
    if #points == 0 or not panel or not panel:IsShown() then return end
    current = 1 + ((current - 1 + delta) % #points)
    showTarget()
end
