local A = SirusQuestModern

BINDING_HEADER_SIRUSQUESTMODERN = "Sirus Quest Modern"
BINDING_NAME_SQM_DIALOGUE_ADVANCE = "Продолжить диалог или задание"
for i = 1, 9 do _G["BINDING_NAME_SQM_DIALOGUE_CHOICE" .. i] = "Выбрать вариант диалога " .. i end

local function shown(frame)
    return frame and frame.IsShown and frame:IsShown()
end

function A:AutoQuestEvent(event)
    if not self.db or not self.db.autoQuest or (IsShiftKeyDown and IsShiftKeyDown()) then return end
    if event == "QUEST_DETAIL" and AcceptQuest then
        if not (QuestGetAutoAccept and QuestGetAutoAccept()) and not (QuestFlagsPVP and QuestFlagsPVP()) then AcceptQuest() end
    elseif event == "QUEST_PROGRESS" and IsQuestCompletable and IsQuestCompletable() and CompleteQuest then
        CompleteQuest()
    elseif event == "QUEST_COMPLETE" and GetNumQuestChoices and GetQuestReward then
        local choices, cost = GetNumQuestChoices() or 0, GetQuestMoneyToGet and GetQuestMoneyToGet() or 0
        if choices <= 1 and cost <= 0 then GetQuestReward(choices == 1 and 1 or nil) end
    end
end

local function options()
    if shown(GossipFrame) then
        return { { GetNumGossipAvailableQuests(), SelectGossipAvailableQuest },
            { GetNumGossipActiveQuests(), SelectGossipActiveQuest },
            { GetNumGossipOptions(), SelectGossipOption } }
    elseif shown(QuestFrame) and shown(QuestFrameGreetingPanel) then
        return { { GetNumActiveQuests(), SelectActiveQuest }, { GetNumAvailableQuests(), SelectAvailableQuest } }
    end
end

function A:DialogueSelect(index)
    local groups = options()
    if not groups or type(index) ~= "number" or index < 1 or index ~= math.floor(index) then return end
    for _, group in ipairs(groups) do
        local count = group[1] or 0
        if index <= count then
            if type(group[2]) == "function" then group[2](index) end
            return
        end
        index = index - count
    end
end

function A:DialogueAdvance()
    if shown(QuestFrame) then
        if QuestFrame.narciSilenced and (shown(QuestFrameDetailPanel) or shown(QuestFrameProgressPanel) or shown(QuestFrameRewardPanel))
            and NarciSirus_DialoguePrimary and NarciSirus_DialoguePrimary.Click then
            NarciSirus_DialoguePrimary:Click()
            return
        end
        if shown(QuestFrameDetailPanel) and QuestDetailAcceptButton_OnClick then
            QuestDetailAcceptButton_OnClick()
            return
        elseif shown(QuestFrameProgressPanel) and IsQuestCompletable and IsQuestCompletable() and QuestProgressCompleteButton_OnClick then
            QuestProgressCompleteButton_OnClick()
            return
        elseif shown(QuestFrameRewardPanel) and QuestRewardCompleteButton_OnClick and QuestInfoFrame
            and ((GetNumQuestChoices() or 0) == 0 or (QuestInfoFrame.itemChoice or 0) > 0) then
            QuestRewardCompleteButton_OnClick()
            return
        end
    end
    local groups = options()
    if not groups then return end
    local total = 0
    for _, group in ipairs(groups) do total = total + (group[1] or 0) end
    if total == 1 then self:DialogueSelect(1) end
end
