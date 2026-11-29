SirusQuestModern = {db = {learnedObjects = {}}}
function CreateFrame() return {RegisterEvent = function() end, SetScript = function() end} end
function GetCurrentMapAreaID() return 3 end
function GetPlayerMapPosition() return 0.5, 0.6 end
dofile("QuestMatcher.lua")
local quest = {id = 2}
SirusQuestModern:RecordStaticObject(quest, 1, "First")
SirusQuestModern:RecordStaticObject(quest, 1, "First")
SirusQuestModern:RecordStaticObject(quest, 2, "Second")
assert(#SirusQuestModern.db.learnedObjects[2] == 2, "nearby objects of different objectives must be kept")
print("Learned object tests passed")
