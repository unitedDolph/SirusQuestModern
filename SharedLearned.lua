-- Compact, validated discoveries; received messages are never retransmitted.
local A = SirusQuestModern
local prefix, queue, recently = "SQM131", {}, {}
local driver = CreateFrame("Frame")
local function channelEnabled(channel)
    return A.db and A.db.shareLearned and
        ((channel == "PARTY" and A.db.shareParty ~= false) or (channel == "GUILD" and A.db.shareGuild ~= false))
end
if RegisterAddonMessagePrefix then pcall(RegisterAddonMessagePrefix, prefix) end
local function clean(s) return tostring(s or ""):gsub("[|\r\n]", " "):sub(1, 60) end
function A:ShareDiscovery(...)
    if not (self.db and self.db.shareLearned and SendAddonMessage) then return end
    local parts = {...}
    for i = 1, #parts do parts[i] = clean(parts[i]) end
    local msg = table.concat(parts, "|")
    if #msg > 240 then return end
    local now = GetTime and GetTime() or 0
    if recently[msg] and now - recently[msg] < 300 then return end
    recently[msg] = now
    if channelEnabled("PARTY") and GetNumPartyMembers and GetNumPartyMembers() > 0 then queue[#queue + 1] = {msg, "PARTY"} end
    if channelEnabled("GUILD") and IsInGuild and IsInGuild() then queue[#queue + 1] = {msg, "GUILD"} end
    while #queue > 50 do table.remove(queue, 1) end
end
local tick = 0
driver:SetScript("OnUpdate", function(_, dt)
    tick = tick + (dt or 0)
    if tick < 0.5 or #queue == 0 then return end
    tick = 0
    local item = table.remove(queue, 1)
    if channelEnabled(item[2]) and SendAddonMessage then pcall(SendAddonMessage, prefix, item[1], item[2]) end
end)
driver:RegisterEvent("CHAT_MSG_ADDON")
driver:SetScript("OnEvent", function(_, _, pre, message, channel, sender)
    if pre ~= prefix or not channelEnabled(channel) or type(message) ~= "string" or #message > 240 then return end
    if UnitName and sender == UnitName("player") then return end
    local v = {}
    for part in (message .. "|"):gmatch("(.-)|") do v[#v + 1] = part end
    local kind = v[1]
    local function number(i, low, high)
        local n = tonumber(v[i])
        if n and n == n and n >= low and n <= high then return n end
    end
    if kind == "N" then
        local q, obj, npc, kill, map, x, y = number(2,1,10000000), number(3,1,50), number(4,1,10000000), number(5,0,1), number(6,1,10000), number(7,0,100), number(8,0,100)
        if not (q and obj and npc and kill and map and x and y) then return end
        A.db.learnedNPCs[q] = A.db.learnedNPCs[q] or {}
        A.db.learnedNPCs[q][obj] = A.db.learnedNPCs[q][obj] or {}
        A.db.learnedNPCs[q][obj][npc] = kill == 1
        A.db.learnedSpawns[npc] = A.db.learnedSpawns[npc] or {map, x, y}
    elseif kind == "O" then
        local q, obj, map, floor, x, y = number(2,1,10000000), number(3,1,50), number(4,1,10000), number(5,0,20), number(6,0,100), number(7,0,100)
        if not (q and obj and map and floor and x and y) then return end
        local list = A.db.learnedObjects[q] or {}
        A.db.learnedObjects[q] = list
        for _, e in ipairs(list) do if e.objIndex == obj and e.map == map and (e.floor or 0) == floor and math.abs(e.x-x) < 1.2 and math.abs(e.y-y) < 1.2 then return end end
        if #list >= 500 then return end
        list[#list+1] = {map=map, floor=floor, x=x, y=y, objIndex=obj, name=clean(v[8])}
    elseif kind == "A" then
        local id, map, x, y, level = number(2,1,10000000), number(3,1,10000), number(4,0,100), number(5,0,100), number(6,1,255)
        if not (id and map and x and y and level and v[7] and v[7] ~= "") then return end
        local list = A.db.learnedAvailable[map] or {}
        A.db.learnedAvailable[map] = list
        for _, e in ipairs(list) do if e.id == id then return end end
        if #list >= 500 then return end
        list[#list+1] = {id=id, x=x, y=y, level=level, title=clean(v[7]), giver=clean(v[8]), daily=v[9] == "1"}
    else return end
    if A.QueueScan then A:QueueScan() end
end)
