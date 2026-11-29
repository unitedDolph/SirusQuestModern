local A = SirusQuestModern
local driver = CreateFrame("Frame")
local api = C_NamePlate
local tokenAPI = api and api.GetNamePlateForUnit and api.GetNamePlates
local markers, active, pending = {}, {}, {}
local wipe = wipe or table.wipe
local elapsedLegacy = 0

local function modern()
    return tokenAPI and GetCVar("nameplateEnableNew") ~= "0"
end

local function enabled()
    return A.db and A.db.highlight and next(A.quests) ~= nil
end

local function isUnitDead(unit)
    if UnitIsDeadOrGhost and UnitIsDeadOrGhost(unit) then return true end
    if UnitIsDead and UnitIsDead(unit) then return true end
    if UnitHealth then
        local hp = tonumber(UnitHealth(unit))
        if hp ~= nil and hp <= 0 then return true end
    end
    return false
end

local function remaining(unit)
    local guid = UnitGUID(unit)
    if not guid or #guid ~= 18 or not guid:match("^0[xX]%x+$") then return end
    local kind = tonumber(guid:sub(5, 5), 16) % 8
    if kind ~= 3 and kind ~= 5 then return end
    if isUnitDead(unit) then return end
    local id = tonumber(guid:sub(6, 12), 16)
    local amount = A:MatchNPC(id, UnitName(unit), unit)
    local single = false
    for _, entry in ipairs((A.npcQuests and A.npcQuests[id]) or {}) do
        if entry.objective and entry.objective.total == 1 and not entry.objective.done then single = true break end
    end
    return amount, single
end

local function clear(key)
    local marker = active[key]
    if not marker then return end
    if marker.fill then marker.fill:Hide() end
    if marker.underGlow then marker.underGlow:Hide() end
    if marker.glow then marker.glow:Hide() end
    marker.icon:Hide()
    marker.count:Hide()
    marker.key, active[key] = nil, nil
end

local function hasExternalPlateQuestIcon(base)
    if not (A.db and A.db.autoCompat ~= false) then return false end
    if A.GetCompatState and A:GetCompatState().skipPlateIcons then return true end
    if not base then return false end
    local uf = base.UnitFrame or base.unitFrame
    if uf and uf.QuestIcons and uf.QuestIcons.IsShown and uf.QuestIcons:IsShown() then
        return true
    end
    if base.questIcon and base.questIcon.IsShown and base.questIcon:IsShown() then
        return true
    end
    return false
end

local function show(key, host, texture, amount, base, single)
    if not host or not amount then return clear(key) end
    local marker = markers[host]
    if active[key] ~= marker then clear(key) end
    if not marker then
        marker = {}
        marker.icon = host:CreateTexture(nil, "OVERLAY")
        marker.icon:SetPoint("BOTTOMLEFT", host, "TOPRIGHT", 2, 1)
        marker.icon:SetTexture("Interface\\GossipFrame\\AvailableQuestIcon")
        marker.count = host:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        marker.count:SetTextColor(1, 0.96, 0.78)
        if marker.count.SetShadowOffset then
            marker.count:SetShadowOffset(1, -1)
            marker.count:SetShadowColor(0, 0, 0, 0.95)
        end
        markers[host] = marker
    end
    local iconSize = (A.db and A.db.iconSize) or 16
    marker.icon:SetWidth(iconSize)
    marker.icon:SetHeight(iconSize)
    if marker.key and marker.key ~= key then clear(marker.key) end
    marker.key, active[key] = key, marker

    -- Avoid overlapping NarciUI's right-side HP% / level labels when NarciUI places text outside the bar
    local narciPlate = base and base.narci
    if narciPlate and (narciPlate.hpAt == "outside" or (narciPlate.level and narciPlate.level.IsShown and narciPlate.level:IsShown() and not narciPlate.levelBox:IsShown() and narciPlate.hpAt ~= "header")) then
        marker.icon:ClearAllPoints()
        marker.icon:SetPoint("BOTTOMLEFT", host, "TOPRIGHT", 3, 4)
    elseif narciPlate then
        marker.icon:ClearAllPoints()
        marker.icon:SetPoint("LEFT", host, "RIGHT", 4, 0)
    end

    if texture then
        if not marker.fill then
            -- OVERLAY ensures visibility above StatusBarTexture (which renders on ARTWORK in 3.3.5a).
            marker.fill = host:CreateTexture(nil, "OVERLAY")
            marker.fill:SetTexture("Interface\\TargetingFrame\\UI-StatusBar")
        end
        if marker.texture ~= texture then
            marker.fill:ClearAllPoints()
            marker.fill:SetAllPoints(texture)
            marker.texture = texture
        end
        marker.fill:SetVertexColor(unpack(A.db.color))
        marker.fill:Show()
        if A.db.worldGlow then
            if not marker.underGlow then
                marker.underGlow = host:CreateTexture(nil, "BACKGROUND")
                marker.underGlow:SetTexture("Interface\\WorldMap\\QuestPoiGlow")
                if marker.underGlow.SetBlendMode then
                    marker.underGlow:SetBlendMode("ADD")
                end
                marker.underGlow:SetHeight(4)
                marker.underGlow:SetPoint("TOPLEFT", host, "BOTTOMLEFT", -2, 1)
                marker.underGlow:SetPoint("TOPRIGHT", host, "BOTTOMRIGHT", 2, 1)
            end
            marker.underGlow:SetVertexColor(A.db.color[1], A.db.color[2], A.db.color[3], 0.22)
            marker.underGlow:Show()
        elseif marker.underGlow then
            marker.underGlow:Hide()
        end
    else
        if marker.fill then marker.fill:Hide() end
        if marker.underGlow then marker.underGlow:Hide() end
    end
    local showIcon = A.db.icons and not hasExternalPlateQuestIcon(base)
    if showIcon then marker.icon:Show() else marker.icon:Hide() end
    local showCount = A.db.showCount ~= false
    if showCount and type(amount) == "number" and amount > 0 then
        marker.count:ClearAllPoints()
        if showIcon then
            marker.count:SetPoint("LEFT", marker.icon, "RIGHT", 2, 0)
        else
            marker.count:SetPoint("BOTTOMLEFT", host, "TOPRIGHT", 2, 1)
        end
        marker.count:SetText(single and "★" or amount)
        marker.count:Show()
    else
        marker.count:Hide()
    end
end

local function findHealthBar(base, unit)
    if base.narci and base.narci.unit == unit then
        local bar = base.narci.health
        if bar and not bar:IsVisible() then return nil, true end
        return bar
    end
    -- Native Sirus Custom_NamePlates & ElvUI-Sirus UnitFrame layouts
    local uf = base.UnitFrame or base.unitFrame
    if uf then
        local bar = uf.healthBar or uf.Health
        if bar and bar:IsVisible() and bar.GetStatusBarTexture then
            return bar
        end
    end
    -- KuiNameplates / TidyPlates / NeatPlates skins
    if base.kui and base.kui.HealthBar and base.kui.HealthBar:IsVisible() then
        return base.kui.HealthBar
    end
    local tp = base.TPFrame or base.extended
    if tp then
        local bar = tp.healthbar or (tp.visual and tp.visual.healthbar)
        if bar and bar:IsVisible() and bar.GetStatusBarTexture then
            return bar
        end
    end
    return nil
end

local function updateUnit(unit)
    local base = api.GetNamePlateForUnit(unit)
    if not base or base.namePlateUnitToken ~= unit or not base:IsVisible() then return clear(unit) end
    local amount, single = remaining(unit)
    if not amount then return clear(unit) end
    local bar, abort = findHealthBar(base, unit)
    if abort then return clear(unit) end
    show(unit, bar or base, bar and bar:GetStatusBarTexture(), amount, base, single)
end

-- On classic 3.3.5 mode without C_NamePlate tokens, an anonymous plate has no unit token.
-- Only bind when native mouseover highlight or raid target mark proves identity unambiguously.
local function scanLegacy()
    local hover, hoverSingle = remaining("mouseover")
    local raid = GetRaidTargetIndex("target")
    local target, targetSingle
    if raid then target, targetSingle = remaining("target") end
    local hoverBar, targetBar, hoverMatches, targetMatches = nil, nil, 0, 0
    if hover or target then
        local hoverName = hover and UnitName("mouseover")
        local targetName = target and UnitName("target")
        local children = {WorldFrame:GetChildren()}
        for i = 1, #children do
            local plate = children[i]
            if plate:IsVisible() then
                local _, border, _, _, _, glow, name, _, _, icon = plate:GetRegions()
                if border and border.GetTexture and border:GetTexture() == "Interface\\Tooltips\\Nameplate-Border"
                    and name and name.GetText then
                    local bar = plate:GetChildren()
                    if bar and bar.GetStatusBarTexture and bar:IsVisible() then
                        local label = name:GetText()
                        if hover and label == hoverName and glow and glow:IsShown() then
                            hoverBar, hoverMatches = bar, hoverMatches + 1
                        end
                        if target and label == targetName and icon and icon:IsShown() and icon.GetTexCoord then
                            local x, y = icon:GetTexCoord()
                            if x == ((raid - 1) % 4) / 4 and y == math.floor((raid - 1) / 4) / 4 then
                                targetBar, targetMatches = bar, targetMatches + 1
                            end
                        end
                    end
                end
            end
        end
    end
    if hoverMatches ~= 1 then hoverBar = nil end
    if targetMatches ~= 1 or targetBar == hoverBar then targetBar = nil end
    show("target", targetBar, targetBar and targetBar:GetStatusBarTexture(), target, nil, targetSingle)
    show("mouseover", hoverBar, hoverBar and hoverBar:GetStatusBarTexture(), hover, nil, hoverSingle)
end

local function tick(frame, elapsed)
    if not enabled() then frame:SetScript("OnUpdate", nil) return end
    if modern() then
        frame:SetScript("OnUpdate", nil)
        for unit in pairs(pending) do
            pending[unit] = nil
            updateUnit(unit)
        end
    else
        elapsedLegacy = elapsedLegacy + elapsed
        if elapsedLegacy >= 0.20 then
            elapsedLegacy = 0
            scanLegacy()
        end
    end
end

function A:GetActivePlateCount()
    local n = 0
    for _ in pairs(active) do n = n + 1 end
    return n
end

function A:RefreshPlates()
    driver:SetScript("OnUpdate", nil)
    wipe(pending)
    if not enabled() then
        for key in pairs(active) do clear(key) end
    elseif modern() then
        local seen = {}
        for _, base in pairs(api.GetNamePlates() or {}) do
            local unit = base.namePlateUnitToken
            if unit then
                seen[unit] = true
                updateUnit(unit)
            end
        end
        for key in pairs(active) do
            if not seen[key] then clear(key) end
        end
    else
        for key in pairs(active) do
            if key ~= "mouseover" and key ~= "target" then clear(key) end
        end
        scanLegacy()
        elapsedLegacy = 0
        driver:SetScript("OnUpdate", tick)
    end
end

if tokenAPI then
    driver:RegisterEvent("NAME_PLATE_UNIT_ADDED")
    driver:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
    driver:RegisterEvent("UNIT_HEALTH")
    driver:RegisterEvent("UNIT_FACTION")
end
driver:RegisterEvent("CVAR_UPDATE")
driver:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
driver:RegisterEvent("PLAYER_TARGET_CHANGED")
driver:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
driver:SetScript("OnEvent", function(_, event, arg1, subEvent, _, _, _, dstGUID)
    local unit = arg1
    if event == "COMBAT_LOG_EVENT_UNFILTERED" then
        if (subEvent == "UNIT_DIED" or subEvent == "PARTY_KILL" or subEvent == "INSTAKILL") and dstGUID then
            if modern() then
                for key in pairs(active) do
                    if UnitGUID(key) == dstGUID then clear(key) end
                end
            else
                if active.target and UnitGUID("target") == dstGUID then clear("target") end
                if active.mouseover and UnitGUID("mouseover") == dstGUID then clear("mouseover") end
            end
        end
        return
    elseif event == "NAME_PLATE_UNIT_REMOVED" then
        pending[unit] = nil
        clear(unit)
    elseif event == "CVAR_UPDATE" then
        if unit and unit:lower() == "nameplateenablenew" then A:RefreshPlates() end
    elseif enabled() then
        if modern() then
            if event == "NAME_PLATE_UNIT_ADDED" or event == "UNIT_FACTION" then
                -- Defer 1 frame so FrameXML and third-party skins finish attaching health bars.
                if unit then
                    pending[unit] = true
                    driver:SetScript("OnUpdate", tick)
                end
            elseif event == "UNIT_HEALTH" and unit then
                if active[unit] and isUnitDead(unit) then
                    clear(unit)
                elseif not active[unit] and not isUnitDead(unit) then
                    pending[unit] = true
                    driver:SetScript("OnUpdate", tick)
                end
            end
        elseif event == "UPDATE_MOUSEOVER_UNIT" or event == "PLAYER_TARGET_CHANGED" then
            scanLegacy()
        end
    end
end)
