local A = SirusQuestModern
local U = { panels = {}, buttons = {} }
A.UI = U

local THEMES = {
    retail = {
        bg = { 0.045, 0.052, 0.070, 0.94 },
        border = { 0.46, 0.37, 0.19, 0.88 },
        accent = { 0.93, 0.76, 0.34, 0.95 },
        btnBg = { 0.10, 0.11, 0.15, 0.92 },
        btnHover = { 0.20, 0.17, 0.10, 0.96 },
        btnBorder = { 0.52, 0.42, 0.22, 0.85 },
    },
    midnight = {
        bg = { 0.035, 0.050, 0.090, 0.94 },
        border = { 0.24, 0.42, 0.68, 0.88 },
        accent = { 0.42, 0.74, 1.00, 0.95 },
        btnBg = { 0.08, 0.12, 0.20, 0.92 },
        btnHover = { 0.14, 0.22, 0.36, 0.96 },
        btnBorder = { 0.30, 0.52, 0.82, 0.85 },
    },
    classic = {
        bg = { 0.075, 0.058, 0.042, 0.95 },
        border = { 0.56, 0.43, 0.22, 0.90 },
        accent = { 1.00, 0.82, 0.32, 0.95 },
        btnBg = { 0.15, 0.11, 0.08, 0.92 },
        btnHover = { 0.26, 0.19, 0.11, 0.96 },
        btnBorder = { 0.62, 0.48, 0.25, 0.88 },
    },
}

function U.GetTheme()
    local key = A.db and A.db.theme or "retail"
    return THEMES[key] or THEMES.retail
end

local function stylePanel(f, t)
    if f.SetBackdropColor then f:SetBackdropColor(unpack(t.bg)) end
    if f.SetBackdropBorderColor then f:SetBackdropBorderColor(unpack(t.border)) end
    if f.accentLine then
        f.accentLine:SetTexture(t.accent[1], t.accent[2], t.accent[3], t.accent[4] * 0.75)
    end
end

local function styleButton(b, t)
    local active = b.isActive
    if b.SetBackdropColor then
        if not b.isEnabled then
            b:SetBackdropColor(0.07, 0.07, 0.08, 0.65)
        elseif active then
            b:SetBackdropColor(t.btnHover[1], t.btnHover[2], t.btnHover[3], 0.98)
        else
            b:SetBackdropColor(unpack(t.btnBg))
        end
    end
    if b.SetBackdropBorderColor then
        if not b.isEnabled then
            b:SetBackdropBorderColor(0.22, 0.22, 0.25, 0.55)
        elseif active then
            b:SetBackdropBorderColor(unpack(t.accent))
        else
            b:SetBackdropBorderColor(unpack(t.btnBorder))
        end
    end
    if b.label then
        if not b.isEnabled then
            b.label:SetTextColor(0.48, 0.48, 0.52)
        elseif active then
            b.label:SetTextColor(1, 0.93, 0.68)
        else
            b.label:SetTextColor(0.95, 0.84, 0.54)
        end
    end
end

function A:ApplyTheme()
    local t = U.GetTheme()
    for _, f in ipairs(U.panels) do stylePanel(f, t) end
    for _, b in ipairs(U.buttons) do styleButton(b, t) end
end

function U.Panel(name, parent)
    local f = CreateFrame("Frame", name, parent, "SirusQuestModernPanelTemplate")
    local line = f:CreateTexture(nil, "OVERLAY")
    line:SetHeight(1)
    line:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
    line:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -1)
    f.accentLine = line
    stylePanel(f, U.GetTheme())
    U.panels[#U.panels + 1] = f
    return f
end

function U.Text(parent, font, text)
    local fs = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
    if fs.SetJustifyH then fs:SetJustifyH("LEFT") end
    fs:SetText(text or "")
    return fs
end

function U.Button(parent, label, width, click, height)
    local b = CreateFrame("Button", nil, parent, "SirusQuestModernButtonTemplate")
    b:SetSize(width, height or 22)
    b.isEnabled = true
    local fs = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    if fs.SetJustifyH then fs:SetJustifyH("CENTER") end
    fs:SetPoint("CENTER", 0, 0)
    fs:SetText(label or "")
    b.label = fs
    styleButton(b, U.GetTheme())

    function b:SetText(txt) fs:SetText(txt or "") end
    function b:GetText() return fs:GetText() end
    function b:SetActive(flag)
        self.isActive = flag and true or false
        styleButton(self, U.GetTheme())
    end
    local origEnable, origDisable = b.Enable, b.Disable
    function b:Enable()
        self.isEnabled = true
        if origEnable then origEnable(self) end
        styleButton(self, U.GetTheme())
    end
    function b:Disable()
        self.isEnabled = false
        if origDisable then origDisable(self) end
        styleButton(self, U.GetTheme())
    end

    b:SetScript("OnEnter", function(self)
        if not self.isEnabled then return end
        local t = U.GetTheme()
        if self.SetBackdropColor then self:SetBackdropColor(unpack(t.btnHover)) end
        if self.SetBackdropBorderColor then self:SetBackdropBorderColor(unpack(t.accent)) end
        fs:SetTextColor(1, 0.96, 0.80)
    end)
    b:SetScript("OnLeave", function(self)
        styleButton(self, U.GetTheme())
    end)
    b:SetScript("OnClick", function(self, mouse)
        if self.isEnabled and click then click(self, mouse) end
    end)
    U.buttons[#U.buttons + 1] = b
    return b
end

function U.ProgressBar(parent, width, height)
    local bar = CreateFrame("Frame", nil, parent)
    bar:SetSize(width or 140, height or 5)
    local bg = bar:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetTexture(0.10, 0.12, 0.16, 0.90)
    local fill = bar:CreateTexture(nil, "ARTWORK")
    fill:SetPoint("TOPLEFT", 0, 0)
    fill:SetPoint("BOTTOMLEFT", 0, 0)
    fill:SetWidth(1)
    bar.bg, bar.fill = bg, fill
    function bar:SetProgress(cur, total, complete)
        local w = self:GetWidth()
        if not w or w <= 0 then w = width or 140 end
        local ratio = (total and total > 0) and math.max(0, math.min(1, (cur or 0) / total)) or (complete and 1 or 0)
        if ratio <= 0 then
            fill:Hide()
        else
            fill:SetWidth(math.max(2, w * ratio))
            if complete or ratio >= 1 then
                fill:SetTexture(0.30, 0.86, 0.46, 0.95)
            else
                local t = U.GetTheme()
                fill:SetTexture(t.accent[1], t.accent[2], t.accent[3], 0.92)
            end
            fill:Show()
        end
    end
    return bar
end

function U.FadeIn(frame, targetAlpha)
    local goal = targetAlpha or 1
    if not frame or not (A.db and A.db.animations) then
        if frame and frame.SetAlpha then frame:SetAlpha(goal) end
        return
    end
    frame:SetAlpha(math.min(goal, 0.25))
    local elapsed = 0
    frame:SetScript("OnUpdate", function(self, dt)
        elapsed = elapsed + (dt or 0.016)
        local p = math.min(1, elapsed / 0.14)
        self:SetAlpha(goal * (0.25 + 0.75 * p))
        if p >= 1 then
            self:SetAlpha(goal)
            self:SetScript("OnUpdate", nil)
        end
    end)
end

-- Retail Quest Progress / Completion Toast Banner (event-driven, 0 idle CPU)
local toastFrame
function A:ShowQuestToast(titleText, subText, isQuestComplete, questID)
    if not self.db or not self.db.questToasts then return end
    if self.GetCompatState and self:GetCompatState().skipToasts then return end
    if not toastFrame then
        toastFrame = U.Panel("SirusQuestModernToast", UIParent)
        toastFrame:SetFrameStrata("HIGH")
        toastFrame:SetSize(336, 52)
        toastFrame:SetPoint("TOP", UIParent, "TOP", 0, -126)
        toastFrame:EnableMouse(true)
        toastFrame.icon = toastFrame:CreateTexture(nil, "ARTWORK")
        toastFrame.icon:SetSize(24, 24)
        toastFrame.icon:SetPoint("LEFT", 12, 0)
        toastFrame.header = U.Text(toastFrame, "GameFontNormal", "")
        toastFrame.header:SetPoint("TOPLEFT", 44, -8)
        toastFrame.header:SetWidth(280)
        toastFrame.sub = U.Text(toastFrame, "GameFontHighlightSmall", "")
        toastFrame.sub:SetPoint("TOPLEFT", 44, -26)
        toastFrame.sub:SetWidth(280)
        toastFrame:SetScript("OnMouseUp", function(self)
            if self.questID and A.byID[self.questID] then
                A:SelectQuest(self.questID)
            end
            self:Hide()
            self:SetScript("OnUpdate", nil)
        end)
    end
    toastFrame.questID = questID
    toastFrame.icon:SetTexture(isQuestComplete and "Interface\\GossipFrame\\ActiveQuestIcon" or "Interface\\GossipFrame\\AvailableQuestIcon")
    toastFrame.header:SetText(titleText or "Задание")
    toastFrame.header:SetTextColor(isQuestComplete and 0.42 or 0.98, isQuestComplete and 0.96 or 0.86, isQuestComplete and 0.56 or 0.46)
    toastFrame.sub:SetText(subText or "")
    toastFrame.sub:SetTextColor(0.86, 0.90, 0.96)
    if PlaySound then
        pcall(PlaySound, isQuestComplete and "igQuestListComplete" or "MapPing")
    end
    local elapsed = 0
    toastFrame:SetAlpha(0.1)
    toastFrame:Show()
    toastFrame:SetScript("OnUpdate", function(self, dt)
        elapsed = elapsed + (dt or 0.016)
        if elapsed < 0.18 then
            self:SetAlpha(elapsed / 0.18)
        elseif elapsed < 2.80 then
            self:SetAlpha(0.96)
        elseif elapsed < 3.25 then
            self:SetAlpha(math.max(0, 0.96 * (1 - (elapsed - 2.80) / 0.45)))
        else
            self:Hide()
            self:SetScript("OnUpdate", nil)
        end
    end)
end

-- Quest Reward Best-Sell-Price & Item-Level Upgrade Highlighter
local EQUIP_SLOTS = {
    INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 },
    INVTYPE_BODY = { 4 }, INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 },
    INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 }, INVTYPE_FEET = { 8 },
    INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 }, INVTYPE_FINGER = { 11, 12 },
    INVTYPE_TRINKET = { 13, 14 }, INVTYPE_CLOAK = { 15 },
    INVTYPE_WEAPON = { 16, 17 }, INVTYPE_SHIELD = { 17 }, INVTYPE_2HWEAPON = { 16 },
    INVTYPE_WEAPONMAINHAND = { 16 }, INVTYPE_WEAPONOFFHAND = { 17 }, INVTYPE_HOLDABLE = { 17 },
    INVTYPE_RANGED = { 18 }, INVTYPE_THROWN = { 18 }, INVTYPE_RANGEDRIGHT = { 18 }, INVTYPE_RELIC = { 18 },
}

local rewardBadges = {}
local function getRewardBadge(btn, isNarciTile)
    local b = rewardBadges[btn]
    if not b then
        b = CreateFrame("Frame", nil, btn)
        b:SetFrameLevel((btn.GetFrameLevel and btn:GetFrameLevel() or 2) + 4)
        b:SetAllPoints(btn)
        b.border = b:CreateTexture(nil, "OVERLAY")
        b.border:SetPoint("TOPLEFT", -1, 1)
        b.border:SetPoint("BOTTOMRIGHT", 1, -1)
        b.border:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
        if b.border.SetBlendMode then b.border:SetBlendMode("ADD") end
        b.tag = U.Text(b, "GameFontNormalSmall", "")
        rewardBadges[btn] = b
    end
    b.tag:ClearAllPoints()
    if isNarciTile then
        b.border:Hide()
        b.tag:SetPoint("TOPRIGHT", btn, "TOPRIGHT", -6, -3)
    else
        b.border:Show()
        -- Avoid overlapping Pawn's top-left upgrade arrow if Pawn is installed
        b.tag:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -4, 3)
    end
    return b
end

local function getEquippedMinIlvl(equipLoc)
    local slots = equipLoc and EQUIP_SLOTS[equipLoc]
    if not slots or not GetInventoryItemLink or not GetItemInfo then return nil end
    local minLvl
    for _, slot in ipairs(slots) do
        local link = GetInventoryItemLink("player", slot)
        if not link then return 0 end
        local _, _, _, ilvl = GetItemInfo(link)
        if type(ilvl) == "number" then
            if not minLvl or ilvl < minLvl then minLvl = ilvl end
        end
    end
    return minLvl
end

local bestRewardButton
function A:UpdateRewardHighlights()
    if bestRewardButton then bestRewardButton:Hide() end
    for _, badge in pairs(rewardBadges) do
        badge:Hide()
    end
    if not self.db or not self.db.rewardHighlight or not GetItemInfo then return end
    local inLog = QuestInfoFrame and QuestInfoFrame.questLog
    local numChoices = 0
    if inLog then
        if GetNumQuestLogChoices then numChoices = GetNumQuestLogChoices() or 0 end
    else
        if GetNumQuestChoices then numChoices = GetNumQuestChoices() or 0 end
    end
    if numChoices < 2 then return end

    local bestSellIdx, bestSellVal = nil, 0
    local bestUpgIdx, bestUpgDelta = nil, 0

    for i = 1, numChoices do
        local link, count, isUsable
        if inLog then
            if GetQuestLogItemLink then link = GetQuestLogItemLink("choice", i) end
            if GetQuestLogChoiceInfo then _, _, count, _, isUsable = GetQuestLogChoiceInfo(i) end
        else
            if GetQuestItemLink then link = GetQuestItemLink("choice", i) end
            if GetQuestItemInfo then _, _, count, _, isUsable = GetQuestItemInfo("choice", i) end
        end
        if link then
            local _, _, _, ilvl, _, _, _, _, equipLoc, _, sellPrice = GetItemInfo(link)
            local totalSell = (tonumber(sellPrice) or 0) * math.max(1, tonumber(count) or 1)
            if totalSell > bestSellVal then
                bestSellVal = totalSell
                bestSellIdx = i
            end
            if isUsable ~= false and type(ilvl) == "number" and equipLoc and EQUIP_SLOTS[equipLoc] then
                local eqLvl = getEquippedMinIlvl(equipLoc)
                if eqLvl and (ilvl - eqLvl) > bestUpgDelta then
                    bestUpgDelta = ilvl - eqLvl
                    bestUpgIdx = i
                end
            end
        end
    end

    local narciPanel = _G["NarciSirus_DialoguePanel"]
    local useNarciTiles = narciPanel and narciPanel.IsShown and narciPanel:IsShown()
        and narciPanel.scroll and narciPanel.scroll.GetScrollChild
    local narciChoiceTiles
    if useNarciTiles then
        local child = narciPanel.scroll:GetScrollChild()
        if child and child.GetChildren then
            narciChoiceTiles = {}
            for _, region in ipairs({ child:GetChildren() }) do
                if region and region.IsShown and region:IsShown() and region.kind == "choice" and type(region.index) == "number" then
                    narciChoiceTiles[region.index] = region
                end
            end
        end
    end

    local function resolveChoiceTarget(index)
        if narciChoiceTiles and narciChoiceTiles[index] then
            return narciChoiceTiles[index], true
        end
        local btn = _G["QuestInfoItem" .. index]
        if btn and btn:IsShown() then
            return btn, false
        end
        return nil, false
    end

    local hasPawn = self.GetCompatState and self:GetCompatState().pawn

    if bestSellIdx and bestSellVal > 0 then
        local btn, isTile = resolveChoiceTarget(bestSellIdx)
        if btn then
            if not inLog then
                if not bestRewardButton then
                    bestRewardButton = U.Button(btn, "Выбрать", 70, function(self)
                        local target = self.choiceTarget
                        if target and target.Click then target:Click() end
                    end, 20)
                end
                bestRewardButton:SetParent(btn)
                bestRewardButton:ClearAllPoints()
                bestRewardButton:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", 0, 0)
                bestRewardButton.choiceTarget = btn
                bestRewardButton:Show()
            end
            local badge = getRewardBadge(btn, isTile)
            local gold = math.floor(bestSellVal / 10000)
            local silver = math.floor((bestSellVal % 10000) / 100)
            local priceTxt = gold > 0 and (gold .. "з") or (silver > 0 and (silver .. "с") or "")
            if not isTile then badge.border:SetVertexColor(1.0, 0.82, 0.20, 0.55) end
            badge.tag:SetTextColor(1.0, 0.88, 0.32)
            badge.tag:SetText("|TInterface\\MoneyFrame\\UI-GoldIcon:11:11:0:0|t " .. priceTxt)
            badge:Show()
        end
    end

    -- Skip duplicate upgrade badge if Pawn is already advising gear upgrades
    if bestUpgIdx and bestUpgDelta > 0 and not (hasPawn and self.db.autoCompat ~= false) then
        local btn, isTile = resolveChoiceTarget(bestUpgIdx)
        if btn then
            local badge = getRewardBadge(btn, isTile)
            if not isTile then badge.border:SetVertexColor(0.25, 0.96, 0.48, 0.65) end
            badge.tag:SetTextColor(0.38, 0.98, 0.56)
            badge.tag:SetText("+" .. bestUpgDelta .. " ур.")
            badge:Show()
        end
    end
end

local rewardDriver = CreateFrame("Frame")
rewardDriver:RegisterEvent("QUEST_COMPLETE")
rewardDriver:RegisterEvent("QUEST_ITEM_UPDATE")
rewardDriver:RegisterEvent("PLAYER_ENTERING_WORLD")
rewardDriver:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_ENTERING_WORLD" then
        if not A._rewardHooked and type(QuestInfo_ShowRewards) == "function" then
            A._rewardHooked = true
            local origRewards = QuestInfo_ShowRewards
            QuestInfo_ShowRewards = function(...)
                local res = origRewards(...)
                A:UpdateRewardHighlights()
                return res
            end
        end
        return
    end
    A:UpdateRewardHighlights()
end)
