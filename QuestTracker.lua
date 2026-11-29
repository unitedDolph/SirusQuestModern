local A = SirusQuestModern
local U = A.UI
local panel, scroll, content, counter, soloBtn, nativeSoloBadge, grip, minimized, headerBg, divider
local nativeTrackerSuppressed = false
local rows, used = {}, 0
local CHECK_ICON = "|TInterface\\Buttons\\UI-CheckBox-Check:13:13:0:-1|t "

local function onRow(button, mouse)
    if button.recommendation then
        local q = button.recommendation
        if A.SetCustomWaypoint then A:SetCustomWaypoint(q.map, 0, q.x, q.y, q.label, true) end
        if q.otherZone and A.OpenMap then
            A:OpenMap()
            if SetMapByID then SetMapByID(q.map) end
            if A.RefreshMap then A:RefreshMap() end
        end
    elseif button.zone then
        A.db.collapsed[button.zone] = not A.db.collapsed[button.zone] or nil
        A:RefreshTracker()
    elseif button.quest then
        local q = A.byID[button.quest]
        if IsModifiedClick and IsModifiedClick("CHATLINK") and ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow() and q and q.logIndex and GetQuestLink then
            local link = GetQuestLink(q.logIndex)
            if link and ChatEdit_InsertLink then
                ChatEdit_InsertLink(link)
                return
            end
        end
        if IsControlKeyDown and IsControlKeyDown() and q and q.logIndex then
            if QuestLog_OpenToQuest then
                pcall(QuestLog_OpenToQuest, q.logIndex)
            elseif SelectQuestLogEntry and QuestLogFrame and ShowUIPanel then
                SelectQuestLogEntry(q.logIndex)
                ShowUIPanel(QuestLogFrame)
            end
            return
        end
        if IsAltKeyDown and IsAltKeyDown() and q and q.logIndex and QuestLogPushQuest then
            pcall(QuestLogPushQuest, q.logIndex)
            return
        end
        if mouse == "MiddleButton" then
            A.db.targetQuests[button.quest] = not A.db.targetQuests[button.quest] or nil
            A:RefreshTracker()
            if A.RefreshMap then A:RefreshMap() end
            return
        end
        local questID, objective = button.quest, button.objective
        A:SelectQuest(questID)
        if mouse == "LeftButton" and objective and A.FocusQuestObjective then
            A:FocusQuestObjective(questID, objective)
        end
        if mouse == "RightButton" then
            if A.ShowSelectedQuestZone then A:ShowSelectedQuestZone() else A:OpenMap() end
        end
    end
end

local function styleNumBadge(btn, isSolo, isSelected, isComplete)
    if not btn.SetBackdropColor then return end
    if isSolo then
        btn:SetBackdropColor(0.14, 0.46, 0.28, 0.98)
        btn:SetBackdropBorderColor(0.38, 0.98, 0.58, 1)
        btn.label:SetTextColor(1, 0.98, 0.80)
    elseif isComplete then
        btn:SetBackdropColor(0.14, 0.30, 0.18, 0.94)
        btn:SetBackdropBorderColor(0.36, 0.82, 0.48, 0.92)
        btn.label:SetTextColor(0.55, 0.96, 0.65)
    elseif isSelected then
        btn:SetBackdropColor(0.30, 0.23, 0.09, 0.96)
        btn:SetBackdropBorderColor(0.98, 0.82, 0.34, 0.98)
        btn.label:SetTextColor(1, 0.92, 0.56)
    else
        btn:SetBackdropColor(0.10, 0.11, 0.15, 0.92)
        btn:SetBackdropBorderColor(0.50, 0.40, 0.22, 0.82)
        btn.label:SetTextColor(0.94, 0.82, 0.48)
    end
end

local function row()
    used = used + 1
    local b = rows[used]
    if not b then
        b = CreateFrame("Button", nil, content)
        b:RegisterForClicks("LeftButtonUp", "RightButtonUp", "MiddleButtonUp")
        b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
        b:SetScript("OnClick", onRow)
        b:SetScript("OnEnter", function(self)
            if self.recommendation and GameTooltip then
                local q = self.recommendation
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:ClearLines()
                GameTooltip:AddLine(q.title, 0.98, 0.88, 0.48)
                if q.otherZone then GameTooltip:AddLine(q.zoneName, 0.70, 0.85, 1, true) end
                GameTooltip:AddLine(q.giver .. string.format(" (%.1f, %.1f)", q.x * 100, q.y * 100), 0.88, 0.90, 0.94, true)
                GameTooltip:AddLine("По уровню и близости. Условия у NPC могут отличаться.", 0.70, 0.75, 0.82, true)
                GameTooltip:AddLine("Сложность неизвестна: возможность пройти в одиночку не подтверждена.", 0.95, 0.75, 0.35, true)
                GameTooltip:AddLine("Нажмите, чтобы проложить путь к квестодателю.", 0.58, 0.82, 0.65, true)
                GameTooltip:Show()
                return
            end
            if not GameTooltip or not self.quest then return end
            local q = A.byID[self.quest]
            if not q then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:ClearLines()
            GameTooltip:AddLine(q.title, 0.98, 0.88, 0.48)
            if q.zone then GameTooltip:AddLine(q.zone, 0.68, 0.72, 0.80) end
            for _, obj in ipairs(q.objectives or {}) do
                local cr, cg, cb = 0.88, 0.90, 0.94
                if obj.done then cr, cg, cb = 0.42, 0.92, 0.56 end
                GameTooltip:AddLine("- " .. (obj.text or ""), cr, cg, cb, true)
            end
            if A.db and A.db.partyProgress and q.partyNames and #q.partyNames > 0 then
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine("В группе на задании: " .. table.concat(q.partyNames, ", "), 0.45, 0.84, 1.00, true)
            end
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("ЛКМ: выбрать | ПКМ: карта | Средняя кнопка: в Таргет / убрать | Ctrl: журнал | Alt: группе", 0.58, 0.64, 0.72, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function()
            if GameTooltip then GameTooltip:Hide() end
        end)
        b.bg = b:CreateTexture(nil, "BACKGROUND")
        b.bg:SetAllPoints()
        b.bg:SetTexture(0.32, 0.25, 0.11, 0.42)
        b.selBar = b:CreateTexture(nil, "OVERLAY")
        b.selBar:SetWidth(2)
        b.selBar:SetPoint("TOPLEFT", 1, -1)
        b.selBar:SetPoint("BOTTOMLEFT", 1, 1)
        b.selBar:SetTexture(0.96, 0.80, 0.35, 0.95)

        local nb = CreateFrame("Button", nil, b, "SirusQuestModernButtonTemplate")
        nb:SetSize(22, 16)
        nb:SetPoint("TOPLEFT", 6, -2)
        nb.label = nb:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        if nb.label.SetJustifyH then nb.label:SetJustifyH("CENTER") end
        nb.label:SetPoint("CENTER", 0, 0)
        nb:SetScript("OnClick", function(self)
            local qid = self:GetParent().quest
            if qid and A.ToggleSoloMinimap then
                A:ToggleSoloMinimap(qid)
            end
        end)
        nb:SetScript("OnEnter", function(self)
            if not GameTooltip then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:ClearLines()
            local qid = self:GetParent().quest
            local isSolo = A.db and A.db.soloQuest == qid
            GameTooltip:AddLine(isSolo and "Показан ТОЛЬКО этот квест на миникарте" or "Фильтр миникарты по номеру", 0.98, 0.86, 0.48)
            GameTooltip:AddLine(isSolo and "ЛКМ: Вернуть все задания на миникарту" or "ЛКМ: Показать на миникарте только это задание", 0.88, 0.92, 0.96)
            GameTooltip:Show()
        end)
        nb:SetScript("OnLeave", function()
            if GameTooltip then GameTooltip:Hide() end
        end)
        b.numBtn = nb

        b.text = U.Text(b, "GameFontHighlightSmall")
        if b.text.SetJustifyV then b.text:SetJustifyV("TOP") end
        b.pbar = U.ProgressBar(b, 120, 4)
        rows[used] = b
    end
    b:Show()
    return b
end

local function line(y, text, kind, id, zone, complete, obj)
    local b = row()
    b.quest, b.zone, b.objective, b.recommendation = id, zone, kind == "objective" and obj or nil, kind == "recommendation" and obj or nil
    local indent = kind == "quest" and 32 or (kind == "objective" and 24 or 8)
    b.text:SetFontObject(kind == "objective" and GameFontHighlightSmall or GameFontNormal)
    if zone then
        b.text:SetTextColor(0.96, 0.80, 0.42)
    elseif complete then
        b.text:SetTextColor(0.42, 0.90, 0.54)
    elseif kind == "objective" then
        b.text:SetTextColor(0.80, 0.83, 0.88)
    else
        b.text:SetTextColor(1, 0.95, 0.84)
    end
    local w = math.max(80, content:GetWidth() - indent - 8)
    b.text:ClearAllPoints()
    b.text:SetPoint("TOPLEFT", indent, -3)
    b.text:SetWidth(w)
    b.text:SetText(text)
    local textH = b.text.GetStringHeight and b.text:GetStringHeight() or 12
    local showBar = kind == "objective" and obj and obj.total and obj.total > 1 and not obj.done
    local extraH = showBar and 8 or 0
    local height = math.max(kind == "quest" and 20 or 17, textH + (zone and 9 or 6) + extraH)
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", 0, -y)
    b:SetSize(content:GetWidth(), height)

    if kind == "quest" and id and A.byID[id] then
        local q = A.byID[id]
        local isSolo = A.db and A.db.soloQuest == id
        b.numBtn.label:SetText(tostring(q.poiNum or q.num or "?"))
        styleNumBadge(b.numBtn, isSolo, id == A.selected, q.complete)
        b.numBtn:Show()
    else
        b.numBtn:Hide()
    end
    if showBar then
        b.pbar:ClearAllPoints()
        b.pbar:SetPoint("BOTTOMLEFT", indent, 2)
        b.pbar:SetWidth(math.min(165, w - 8))
        b.pbar:SetProgress(obj.cur or 0, obj.total, obj.done)
        b.pbar:Show()
    else
        b.pbar:Hide()
    end
    local selected = id and id == A.selected and kind == "quest"
    if selected then
        b.bg:Show()
        b.selBar:Show()
    else
        b.bg:Hide()
        b.selBar:Hide()
    end
    return y + height
end

local function makePanel()
    panel = U.Panel("SirusQuestModernTracker", UIParent)
    panel:SetMovable(true)
    panel:SetResizable(true)
    if panel.SetMinResize then panel:SetMinResize(220, 160) end
    if panel.SetMaxResize then panel:SetMaxResize(460, 660) end
    panel:SetClampedToScreen(true)
    panel:EnableMouse(true)

    local header = CreateFrame("Frame", nil, panel)
    header:SetPoint("TOPLEFT", 1, -1)
    header:SetPoint("TOPRIGHT", -1, -1)
    header:SetHeight(34)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function()
        if not A.db.locked then panel:StartMoving() end
    end)
    header:SetScript("OnDragStop", function()
        panel:StopMovingOrSizing()
        if panel:GetLeft() and panel:GetTop() then
            A.db.x = panel:GetLeft()
            A.db.y = panel:GetTop() - UIParent:GetHeight() / panel:GetScale()
        end
    end)

    headerBg = header:CreateTexture(nil, "BACKGROUND")
    headerBg:SetAllPoints()
    headerBg:SetTexture(0.11, 0.09, 0.05, 0.45)

    divider = header:CreateTexture(nil, "ARTWORK")
    divider:SetHeight(1)
    divider:SetPoint("BOTTOMLEFT", 6, 0)
    divider:SetPoint("BOTTOMRIGHT", -6, 0)
    divider:SetTexture(0.55, 0.44, 0.22, 0.45)

    local icon = header:CreateTexture(nil, "OVERLAY")
    icon:SetSize(14, 14)
    icon:SetPoint("LEFT", 9, 0)
    icon:SetTexture("Interface\\GossipFrame\\AvailableQuestIcon")

    local title = U.Text(header, "GameFontNormal", "Задания")
    title:SetPoint("LEFT", icon, "RIGHT", 5, 0)
    title:SetTextColor(0.98, 0.86, 0.52)

    counter = U.Text(header, "GameFontHighlightSmall")
    counter:SetPoint("LEFT", title, "RIGHT", 6, 0)
    counter:SetTextColor(0.72, 0.75, 0.82)

    local minBtn = U.Button(header, "-", 22, function(self)
        minimized = not minimized
        self:SetText(minimized and "+" or "-")
        A:RefreshTracker()
    end, 20)
    minBtn:SetPoint("RIGHT", -6, 0)

    local settings = U.Button(header, "Опции", 48, function()
        if A.ToggleSettings then A:ToggleSettings() elseif A.OpenSettings then A:OpenSettings() end
    end, 20)
    settings:SetPoint("RIGHT", minBtn, "LEFT", -3, 0)

    local recommendations = U.Button(header, "Совет", 46, function()
        A.db.collapsed["Рекомендации"] = not A.db.collapsed["Рекомендации"] or nil
        A:RefreshTracker()
    end, 20)
    recommendations:SetPoint("RIGHT", settings, "LEFT", -3, 0)

    soloBtn = U.Button(header, "Все", 34, function()
        if A.ClearSoloMinimap then A:ClearSoloMinimap() end
    end, 20)
    soloBtn:SetPoint("RIGHT", recommendations, "LEFT", -3, 0)
    soloBtn:SetActive(true)
    soloBtn:Hide()

    scroll = CreateFrame("ScrollFrame", nil, panel)
    scroll:SetPoint("TOPLEFT", 4, -36)
    scroll:SetPoint("BOTTOMRIGHT", -4, 8)
    content = CreateFrame("Frame", nil, scroll)
    content:SetSize(1, 1)
    scroll:SetScrollChild(content)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(f, steps)
        local limit = math.max(0, content:GetHeight() - f:GetHeight())
        f:SetVerticalScroll(math.max(0, math.min(limit, f:GetVerticalScroll() - steps * 38)))
    end)

    grip = CreateFrame("Button", nil, panel)
    grip:SetSize(12, 12)
    grip:SetPoint("BOTTOMRIGHT", -2, 2)
    local gripTex = grip:CreateTexture(nil, "OVERLAY")
    gripTex:SetAllPoints()
    gripTex:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetScript("OnMouseDown", function(_, btn)
        if btn == "LeftButton" and not A.db.locked then
            panel:StartSizing("BOTTOMRIGHT")
        end
    end)
    grip:SetScript("OnMouseUp", function()
        panel:StopMovingOrSizing()
        A.db.width = A.Clamp(panel:GetWidth(), 304, 220, 460)
        A.db.height = A.Clamp(panel:GetHeight(), 360, 160, 660)
        A:RefreshTracker()
    end)
end

local function updateNativeSoloBadge()
    local otf = _G.ObjectiveTrackerFrame or _G.WatchFrame
    local showBadge = A.db and A.db.soloQuest and A.byID[A.db.soloQuest]
        and otf and otf.IsVisible and otf:IsVisible()
        and (not panel or not panel:IsShown())
    if not showBadge then
        if nativeSoloBadge then nativeSoloBadge:Hide() end
        return
    end
    if not nativeSoloBadge then
        nativeSoloBadge = U.Button(UIParent, "Миникарта: 1 [Все]", 126, function()
            if A.ClearSoloMinimap then A:ClearSoloMinimap() end
        end, 19)
        nativeSoloBadge:SetFrameStrata("MEDIUM")
        nativeSoloBadge:SetActive(true)
    end
    local anchor = otf.Header or otf
    nativeSoloBadge:ClearAllPoints()
    nativeSoloBadge:SetPoint("RIGHT", anchor, "LEFT", -8, 0)
    nativeSoloBadge:SetScale(A.db.scale or 1)
    nativeSoloBadge:Show()
end

local function syncNativeTrackerVisibility(hideNative)
    local otf = _G.ObjectiveTrackerFrame
    if not otf or (InCombatLockdown and InCombatLockdown()) then return end
    if hideNative then
        if otf:IsShown() then
            nativeTrackerSuppressed = true
            otf:Hide()
        end
    elseif nativeTrackerSuppressed then
        nativeTrackerSuppressed = false
        otf:Show()
    end
end

local function setTextAlpha(frame, alpha)
    for _, region in ipairs({frame:GetRegions()}) do
        if region:GetObjectType() == "FontString" then region:SetAlpha(alpha) end
    end
    for _, child in ipairs({frame:GetChildren()}) do setTextAlpha(child, alpha) end
end

function A:RefreshTracker()
    if not self.db or not self.db.tracker then
        syncNativeTrackerVisibility(false)
        if panel then panel:Hide() end
        updateNativeSoloBadge()
        return
    end
    local compat = self.GetCompatState and self:GetCompatState()
    if compat and compat.suppressOwnTracker then
        syncNativeTrackerVisibility(false)
        if panel then panel:Hide() end
        updateNativeSoloBadge()
        return
    end
    syncNativeTrackerVisibility(compat and compat.hideNativeTracker)
    if nativeSoloBadge then nativeSoloBadge:Hide() end
    local firstShow = not panel
    if not panel then makePanel() end
    local wasHidden = not panel:IsShown()
    panel:SetScale(self.db.scale)
    panel:ClearAllPoints()
    panel:SetPoint("TOPLEFT", UIParent, "TOPLEFT", self.db.x, self.db.y)
    panel:SetSize(self.db.width, minimized and 36 or self.db.height)
    panel:Show()
    panel:SetAlpha(1)
    local theme = U.GetTheme()
    local frameAlpha = self.db.trackerFrame and 1 or 0
    local bg, border = theme.bg, theme.border
    panel:SetBackdropColor(bg[1], bg[2], bg[3], bg[4] * self.db.trackerWindowAlpha * frameAlpha)
    panel:SetBackdropBorderColor(border[1], border[2], border[3], border[4] * frameAlpha)
    panel.accentLine:SetAlpha(frameAlpha)
    headerBg:SetAlpha(self.db.trackerWindowAlpha * frameAlpha)
    divider:SetAlpha(frameAlpha)
    if grip then
        if self.db.locked or minimized then grip:Hide() else grip:Show() end
    end
    if soloBtn then
        if self.db.soloQuest and self.byID[self.db.soloQuest] then
            soloBtn:Show()
        else
            soloBtn:Hide()
        end
    end
    if minimized then
        scroll:Hide()
        counter:SetText("(" .. #self.quests .. ")")
        setTextAlpha(panel, self.db.trackerTextAlpha)
        return
    end
    scroll:Show()
    content:SetWidth(self.db.width - 8)
    local groups, order, visible = { ["Таргет"] = {}, ["Активные"] = {} }, { "Таргет", "Активные" }, 0
    local distances = {}
    for _, q in ipairs(self.quests) do
        local group = self.db.targetQuests[q.id] and "Таргет" or "Активные"
        table.insert(groups[group], q)
        distances[q.id] = self.QuestDistance and self:QuestDistance(q.id) or nil
        visible = visible + 1
    end
    for _, group in pairs(groups) do
        table.sort(group, function(a, b)
            local da, db = distances[a.id], distances[b.id]
            if da and db and da ~= db then return da < db end
            if da and not db then return true end
            if db and not da then return false end
            return (a.title or "") < (b.title or "")
        end)
    end
    used = 0
    local y = 0
    counter:SetText(visible .. "/25")
    local folded = self.db.collapsed["Рекомендации"]
    y = line(y, (folded and "[+] " or "[-] ") .. "Рекомендации", "zone", nil, "Рекомендации")
    if not folded then
        local recommendations = self.GetLevelingRecommendations and self:GetLevelingRecommendations() or {}
        if #recommendations == 0 then
            y = line(y, "Нет подходящих известных заданий.", "objective")
        else
            for _, q in ipairs(recommendations) do
                y = line(y, "! [" .. q.level .. "] " .. q.title, "recommendation", nil, nil, false, q)
                local reason = q.otherZone and ("Другая зона: " .. q.zoneName) or (q.nearby > 0 and "Есть другие задания у NPC" or "По уровню и близости")
                y = line(y, reason .. " · сложность неизвестна", "objective")
            end
        end
        y = y + 4
    end
    for _, zone in ipairs(order) do
        local folded = self.db.collapsed[zone]
        local quests = groups[zone]
        y = line(y, (folded and "[+] " or "[-] ") .. zone .. " (" .. #quests .. ")", "zone", nil, zone)
        if not folded then
            for _, q in ipairs(quests) do
                local prefix = (q.level and q.level > 0) and ("[" .. q.level .. (q.daily and "*" or "") .. "] ") or ""
                local partyBadge = (self.db.partyProgress and q.partyCount and q.partyCount > 0) and (" [Гр:" .. q.partyCount .. "]") or ""
                local suffix = q.failed and " - Провалено" or (q.complete and " - Готово" or "")
                y = line(y, prefix .. q.title .. partyBadge .. suffix, "quest", q.id, nil, q.complete)
                if q.complete and #q.objectives > 0 then
                    y = line(y, CHECK_ICON .. "Готово к сдаче", "objective", q.id, nil, true)
                else
                    for _, obj in ipairs(q.objectives) do
                        y = line(y, (obj.done and CHECK_ICON or "- ") .. (obj.text or ""), "objective", q.id, nil, obj.done, obj)
                    end
                end
            end
        end
        y = y + 4
    end
    if visible == 0 then
        y = line(y, "В журнале пока нет активных заданий.", "objective")
    end
    for i = used + 1, #rows do rows[i]:Hide() end
    content:SetHeight(math.max(1, y))
    setTextAlpha(panel, self.db.trackerTextAlpha)
    scroll:SetVerticalScroll(math.min(scroll:GetVerticalScroll(), math.max(0, y - scroll:GetHeight())))
end
