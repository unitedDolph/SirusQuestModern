SirusQuestModern = {}
local active, called, count = {}, nil, { 0, 0, 0 }
local function frame(name) return { IsShown = function() return active[name] or false end } end
GossipFrame, QuestFrame = frame("gossip"), frame("quest")
QuestFrameGreetingPanel, QuestFrameDetailPanel = frame("greeting"), frame("detail")
QuestFrameProgressPanel, QuestFrameRewardPanel = frame("progress"), frame("reward")
function GetNumGossipAvailableQuests() return count[1] end
function GetNumGossipActiveQuests() return count[2] end
function GetNumGossipOptions() return count[3] end
function GetNumActiveQuests() return count[1] end
function GetNumAvailableQuests() return count[2] end
local function select(name) return function(i) called = name .. i end end
SelectGossipAvailableQuest, SelectGossipActiveQuest, SelectGossipOption = select("available"), select("active"), select("option")
SelectActiveQuest, SelectAvailableQuest = select("active"), select("available")
function QuestDetailAcceptButton_OnClick() called = "detail" end
function QuestProgressCompleteButton_OnClick() called = "progress" end
function QuestRewardCompleteButton_OnClick() called = "reward" end
function IsQuestCompletable() return active.completable end
function GetNumQuestChoices() return count[1] end
QuestInfoFrame = { itemChoice = 0 }
dofile("DialogueControls.lua")
local A = SirusQuestModern
active.gossip, count[1], count[2], count[3] = true, 1, 1, 1
A:DialogueSelect(2) assert(called == "active1")
called = nil A:DialogueAdvance() assert(called == nil)
count[1], count[2] = 0, 0
A:DialogueAdvance() assert(called == "option1")
active.gossip, active.quest, active.greeting = false, true, true
count[1], count[2] = 1, 1
A:DialogueSelect(2) assert(called == "available1")
active.greeting, active.detail = false, true
A:DialogueAdvance() assert(called == "detail")
active.detail, active.progress, called = false, true, nil
A:DialogueAdvance() assert(called == nil)
active.completable = true A:DialogueAdvance() assert(called == "progress")
active.progress, active.reward, called = false, true, nil
count[1] = 1 A:DialogueAdvance() assert(called == nil)
QuestInfoFrame.itemChoice = 1 A:DialogueAdvance() assert(called == "reward")
QuestFrame.narciSilenced = true
NarciSirus_DialoguePrimary = { Click = function() called = "narci" end }
called = nil A:DialogueAdvance() assert(called == "narci")
QuestFrame.narciSilenced = nil
A.db = { autoQuest = true }
function AcceptQuest() called = "accept" end
function QuestFlagsPVP() return active.pvp end
function QuestGetAutoAccept() return active.auto end
function IsShiftKeyDown() return active.shift end
function CompleteQuest() called = "complete" end
function GetQuestReward(i) called = "reward" .. (i or "none") end
function GetQuestMoneyToGet() return active.cost or 0 end
active.pvp, called = true, nil A:AutoQuestEvent("QUEST_DETAIL") assert(called == nil)
active.pvp = false A:AutoQuestEvent("QUEST_DETAIL") assert(called == "accept")
active.shift, called = true, nil A:AutoQuestEvent("QUEST_DETAIL") assert(called == nil)
active.shift, active.cost = false, 100 A:AutoQuestEvent("QUEST_COMPLETE") assert(called == nil)
active.cost = 0 A:AutoQuestEvent("QUEST_COMPLETE") assert(called == "reward1")
print("dialogue controls: ok")
