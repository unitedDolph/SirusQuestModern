-- Run with Lua 5.1 from the addon directory.
local scripts, sent, now = {}, {}, 100
SirusQuestModern = {db = {shareLearned = true, shareParty = true, shareGuild = true,
    learnedNPCs = {}, learnedSpawns = {}, learnedObjects = {}, learnedAvailable = {}}}
function CreateFrame() return {SetScript = function(_, name, fn) scripts[name] = fn end, RegisterEvent = function() end} end
function GetTime() return now end
function GetNumPartyMembers() return 1 end
function IsInGuild() return true end
function SendAddonMessage(prefix, msg, channel) sent[#sent + 1] = channel end
function UnitName() return "Player" end
dofile("SharedLearned.lua")
local A = SirusQuestModern
A:ShareDiscovery("N", 1, 1, 42, 1, 3, 50, 60)
scripts.OnUpdate(nil, 0.5)
assert(sent[1] == "PARTY")
A.db.shareGuild = false
scripts.OnUpdate(nil, 0.5)
assert(#sent == 1, "disabled channel must discard queued messages")
scripts.OnEvent(nil, nil, "SQM131", "N|1|1|42|1|3|50|60", "GUILD", "Other")
assert(not A.db.learnedSpawns[42], "disabled channel must ignore incoming messages")
scripts.OnEvent(nil, nil, "SQM131", "N|1|1|42|1|3|50|60", "PARTY", "Other")
assert(A.db.learnedSpawns[42] and A.db.learnedSpawns[42][2] == 50)
scripts.OnEvent(nil, nil, "SQM131", "O|2|1|3|0|50|60|First", "PARTY", "Other")
scripts.OnEvent(nil, nil, "SQM131", "O|2|1|3|0|50|60|First", "PARTY", "Other")
scripts.OnEvent(nil, nil, "SQM131", "O|2|2|3|0|50|60|Second", "PARTY", "Other")
assert(#A.db.learnedObjects[2] == 2, "nearby objects of different objectives must be kept")
A.db.shareLearned = false
scripts.OnEvent(nil, nil, "SQM131", "N|1|1|43|1|3|50|60", "PARTY", "Other")
assert(not A.db.learnedSpawns[43], "master switch must disable reception")
print("Shared discovery channel tests passed")
