SirusQuestModern = { db = {}, quests = {}, byID = {} }
local A = SirusQuestModern
function CreateFrame() return { RegisterEvent = function() end, SetScript = function() end } end
function GetNumQuestLogEntries() return 1 end
local complete, progress = nil, "Волки: 0/2"
function GetQuestLogTitle() return "Задание", 10, nil, nil, nil, nil, complete, nil, 42 end
function GetNumQuestLeaderBoards() return 1 end
function GetQuestLogLeaderBoard() return progress, "monster", false end
dofile("QuestMatcher.lua")
A:ScanQuests()
local point = { map = 31, x = 0.4, y = 0.6 }
A.byID[42].remotePOI = point
A:ScanQuests()
assert(A.byID[42].remotePOI == point)
progress = "Волки: 1/2"
A:ScanQuests()
assert(A.byID[42].remotePOI == nil)
A.byID[42].remotePOI = point
complete = 1
A:ScanQuests()
assert(A.byID[42].remotePOI == nil)
print("quest point survives unchanged journal refresh: OK")
