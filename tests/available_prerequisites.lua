SirusQuestModern = {db = {}}
local quests = {
    [900001] = {preQuestSingle = {101, 102}},
    [900002] = {preQuestGroup = {101, 102}},
    [900003] = {preQuestSingle = {103}},
}
local db = {QuestPointers = {[900001] = true, [900002] = true, [900003] = true}}
function db.QueryQuestSingle(id, field)
    if field == "startedBy" then return {{id}} end
    if field == "name" then return "Quest " .. id end
    if field == "questLevel" or field == "requiredLevel" then return 10 end
    return quests[id][field]
end
function db.QueryNPCSingle(id, field)
    if field == "spawns" then return {[123456] = {{50, 50}}} end
    return "NPC"
end
QuestieLoader = {ImportModule = function(_, name) if name == "QuestieDB" then return db end end}
function UnitLevel() return 10 end
local done = {[102] = true}
function IsQuestCompleted(id) return done[id] or false end
assert(loadfile("QuestDatabase.lua"))()
local A = SirusQuestModern
A.AreaToMapID[123456] = 99999
A:PrepareQuestDatabase()
A.db.learnedAvailable = {[99999] = {{id = 900002, level = 10, x = 50, y = 50, title = "Learned quest", giver = "NPC"}}}
local function available()
    local ids = {}
    for _, quest in ipairs(A:GetAvailableQuests(99999, 0)) do ids[quest.id] = true end
    return ids
end
local ids = available()
assert(ids[900001] and not ids[900002] and not ids[900003], "alternative and group prerequisites")
done[101] = true
ids = available()
assert(ids[900001] and ids[900002] and not ids[900003], "all group prerequisites complete")
IsQuestCompleted = nil
ids = available()
assert(ids[900003], "unknown completion state must not be treated as incomplete")
print("available quest prerequisites: OK")
