SirusQuestModern = { UI = {}, db = { navigation = true }, quests = {}, byID = {} }
local A = SirusQuestModern
local quest = { id = 42 }
A.quests[1], A.byID[42] = quest, quest
A.ContinentMapBounds = { [31] = {15}, [15] = {15} }
function A:GetPoints() return {} end
function CreateFrame()
    return { RegisterEvent = function() end, SetScript = function() end }
end
local map = 31
function GetCurrentMapAreaID() return map end
function QuestMapUpdateAllQuests() return map == 31 and 1 or 0 end
function QuestPOIUpdateIcons() end
function QuestPOIGetQuestIDByVisibleIndex() return 42 end
function QuestPOIGetIconInfo() return nil, 0.4, 0.6 end
assert(loadfile("WorldMap.lua"))()
A.RefreshMinimapPins = nil
A:RefreshMap()
assert(A:MapPoints(42)[1].map == 31)
map = 15
A:RefreshMap()
local point = A:MapPoints(42)[1]
assert(point and point.map == 31 and point.x == 0.4 and point.y == 0.6)
function A:GetPoints() return { { map = 32, x = 0.2, y = 0.3, kind = "mob" } } end
local points = A:MapPoints(42)
assert(#points == 2 and points[2].map == 31 and points[2].x == 0.4)
A.selected = 42
function GetQuestWorldMapAreaID() return 0 end
function SetMapByID(id) map = id end
A:ShowSelectedQuestZone()
assert(map == 32)
print("native quest point survives zoom: OK")
