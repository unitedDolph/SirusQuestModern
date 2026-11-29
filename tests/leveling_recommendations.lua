SirusQuestModern = {}
assert(loadfile("QuestDatabase.lua"))()
local A = SirusQuestModern
local level, floor = 10, 0
function UnitLevel() return level end
function GetCurrentMapAreaID() return 1 end
function GetCurrentMapDungeonLevel() return floor end
function GetPlayerMapPosition() return 0.5, 0.5 end
function A:PointDistance(q) return q.distance end
function A:GetAvailableQuests(map)
    if map ~= 1 then return {} end
    return {
        {id=1, title="Far", level=10, minLevel=1, distance=9},
        {id=2, title="Near", level=10, minLevel=1, distance=2},
        {id=3, title="Next", level=11, minLevel=1, distance=1},
        {id=4, title="Daily", level=10, minLevel=1, daily=true},
        {id=5, title="Locked", level=10, minLevel=11},
        {id=6, title="Old", level=6, minLevel=1},
        {id=0, title="Unknown", level=10, minLevel=1},
        {id=9962, title="Ring", level=10, minLevel=1, distance=0},
        {id=12932, title="Amphitheater", level=10, minLevel=1, distance=0},
        {id=7, title="Dungeon", level=10, minLevel=1, distance=0},
    }
end
function GetQuestTagInfo(id) if id == 7 then return 81 end end
local result = A:GetLevelingRecommendations()
assert(#result == 3 and result[1].id == 2 and result[2].id == 1 and result[3].id == 3)
level = 80
assert(#A:GetLevelingRecommendations() == 0)
level, floor = 10, 1
assert(#A:GetLevelingRecommendations() == 0)
floor = 0
function A:GetAvailableQuests(map)
    if map ~= 1 then return {} end
    return {
        {id=11, title="Nearby", level=10, minLevel=1, distance=30, giver="Other", x=0.2, y=0.2},
        {id=12, title="Cluster A", level=10, minLevel=1, distance=350, giver="Giver", x=0.5, y=0.5},
        {id=13, title="Cluster B", level=10, minLevel=1, distance=350, giver="Giver", x=0.5, y=0.5},
        {id=14, title="Different giver", level=10, minLevel=1, distance=400, giver="Other", x=0.5, y=0.5},
    }
end
result = A:GetLevelingRecommendations()
assert(result[1].id == 12 and result[2].id == 13 and result[1].nearby == 1 and result[3].id == 11)
function A:GetAvailableQuests(map)
    if map == 1 then return {{id=20, title="Local", level=8, minLevel=1, distance=100}} end
    if map == 31 then return {{id=21, title="Better", level=10, minLevel=1, x=0.5, y=0.5}} end
    return {}
end
result = A:GetLevelingRecommendations()
assert(result[1].id == 21 and result[1].otherZone and result[1].zoneName == "Элвиннский лес")
assert(result[2].id == 20 and not result[2].otherZone)
print("leveling recommendations: OK")
