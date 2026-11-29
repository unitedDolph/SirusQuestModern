local A = SirusQuestModern

local scanner
local scannerPrefix = "SirusQuestModernScannerTooltipTextLeft"

local function wipeTable(t)
    if wipe then return wipe(t) end
    for k in pairs(t) do t[k] = nil end
    return t
end

local function stripColor(text)
    if type(text) ~= "string" then return "" end
    text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    return text:match("^%s*(.-)%s*$") or ""
end

local function parseProgress(text, finished)
    local clean = stripColor(text)
    local a, b = clean:match("(%d+)%s*/%s*(%d+)%s*$")
    if not a then
        a, b = clean:match("^%s*(%d+)%s*/%s*(%d+)")
    end
    if not a then
        a, b = clean:match("(%d+)%s*/%s*(%d+)")
    end
    local cur = a and tonumber(a) or nil
    local total = b and tonumber(b) or nil
    local done = (finished == 1 or finished == true) or (cur ~= nil and total ~= nil and total > 0 and cur >= total)
    local remaining
    if not done and cur ~= nil and total ~= nil and total > cur then
        remaining = total - cur
    end
    local label = clean:gsub("%s*:?%s*%d+%s*/%s*%d+%s*$", ""):gsub("^%s*%d+%s*/%s*%d+%s*:?%s*", "")
    return cur, total, done, remaining, label
end

local function looksLikeKillText(text)
    if type(text) ~= "string" then return false end
    local lower = text:lower()
    if lower:find("slain", 1, true) or lower:find("killed", 1, true) then
        return true
    end
    -- UTF-8 Russian stems: "убит" (убито/убита/убиты), "уничтож"
    if text:find("убит", 1, true) or text:find("Убит", 1, true)
        or text:find("уничтож", 1, true) or text:find("Уничтож", 1, true) then
        return true
    end
    return false
end

local function addWanted(wanted, npcQuests, npcID, quest, obj)
    if type(npcID) ~= "number" or npcID <= 0 or obj.done then return end
    local value = (obj.countKills and type(obj.remaining) == "number" and obj.remaining > 0) and obj.remaining or true
    local prev = wanted[npcID]
    if type(value) == "number" then
        if type(prev) == "number" then
            if value > prev then wanted[npcID] = value end
        else
            wanted[npcID] = value
        end
    elseif prev == nil then
        wanted[npcID] = true
    end
    if npcQuests then
        local list = npcQuests[npcID]
        if not list then
            list = {}
            npcQuests[npcID] = list
        end
        list[#list + 1] = { quest = quest, objective = obj }
    end
end

function A:RebuildWantedCache()
    local wanted = wipeTable(self.wantedByNPC or {})
    local npcQuests = wipeTable(self.npcQuests or {})
    local unresolved = false
    for _, quest in ipairs(self.quests or {}) do
        if not quest.complete and not quest.failed then
            for _, obj in ipairs(quest.objectives) do
                if not obj.done then
                    if type(obj.npcs) == "table" and #obj.npcs > 0 then
                        for _, npcID in ipairs(obj.npcs) do
                            addWanted(wanted, npcQuests, npcID, quest, obj)
                        end
                    elseif not (type(obj.objects) == "table" and #obj.objects > 0) then
                        unresolved = true
                    end
                end
            end
        end
    end
    self.wantedByNPC = wanted
    self.npcQuests = npcQuests
    self.hasUnresolvedObjectives = unresolved
end

local function readLeaderboards(logIndex)
    local objectives = {}
    if not GetNumQuestLeaderBoards or not GetQuestLogLeaderBoard then
        return objectives
    end
    local count = GetNumQuestLeaderBoards(logIndex)
    local usedSelection = false
    if count == nil and SelectQuestLogEntry then
        SelectQuestLogEntry(logIndex)
        usedSelection = true
        count = GetNumQuestLeaderBoards()
    end
    count = tonumber(count) or 0
    for j = 1, count do
        local text, kind, finished
        if usedSelection then
            text, kind, finished = GetQuestLogLeaderBoard(j)
        else
            text, kind, finished = GetQuestLogLeaderBoard(j, logIndex)
            if text == nil and SelectQuestLogEntry then
                SelectQuestLogEntry(logIndex)
                usedSelection = true
                text, kind, finished = GetQuestLogLeaderBoard(j)
            end
        end
        local cur, total, done, remaining, subject = parseProgress(text or "", finished)
        objectives[#objectives + 1] = {
            index = j,
            text = stripColor(text or ""),
            kind = kind or "monster",
            cur = cur,
            total = total,
            done = done,
            remaining = remaining,
            subject = subject,
        }
    end
    return objectives, usedSelection
end

function A:ApplyLearnedObjectives(quest)
    local learned = self.db and self.db.learnedNPCs and self.db.learnedNPCs[quest.id]
    if type(learned) ~= "table" then return end
    for idx, map in pairs(learned) do
        local obj = quest.objectives[idx]
        if obj and type(map) == "table" then
            local list = obj.npcs or {}
            local seen = {}
            for _, existing in ipairs(list) do seen[existing] = true end
            for npcID, isKill in pairs(map) do
                if type(npcID) == "number" and npcID > 0 and not seen[npcID] then
                    list[#list + 1] = npcID
                    seen[npcID] = true
                    if isKill == true and obj.countKills == nil then
                        obj.countKills = true
                    end
                end
            end
            if #list > 0 then obj.npcs = list end
        end
    end
end

function A:GetQuestLogIndex(questID)
    if not questID or questID <= 0 then return nil end
    if type(_G.GetQuestLogIndexByID) == "function" then
        local ok, idx = pcall(_G.GetQuestLogIndexByID, questID)
        if ok and type(idx) == "number" and idx > 0 then return idx end
    end
    if not GetNumQuestLogEntries or not GetQuestLogTitle then return nil end
    local total = tonumber(GetNumQuestLogEntries()) or 0
    for i = 1, total do
        local _, _, _, _, isHeader, _, _, _, qid = GetQuestLogTitle(i)
        if not (isHeader and isHeader ~= 0) and tonumber(qid) == questID then
            return i
        end
    end
    local q = self.byID and self.byID[questID]
    return q and q.logIndex or nil
end

function A:ScanQuests()
    if self.PrepareQuestDatabase then self:PrepareQuestDatabase() end
    local previous = {}
    for id, quest in pairs(self.byID or {}) do previous[id] = quest end
    local quests = wipeTable(self.quests or {})
    local byID = wipeTable(self.byID or {})
    local byTitle = wipeTable(self.byTitle or {})
    self.quests, self.byID, self.byTitle = quests, byID, byTitle

    if not GetNumQuestLogEntries or not GetQuestLogTitle then
        self.questStateRev = (self.questStateRev or 0) + 1
        wipeTable(self.tooltipChecked or {})
        self:RebuildWantedCache()
        return
    end

    -- Collapsed headers hide quests from the log API, including completed quests.
    if type(ExpandQuestHeader) == "function" then
        local initialEntries = tonumber(GetNumQuestLogEntries()) or 0
        local hadCollapsed = false
        for idx = initialEntries, 1, -1 do
            local _, _, _, _, isHeader, isCollapsed = GetQuestLogTitle(idx)
            if (isHeader and isHeader ~= 0) and (isCollapsed and isCollapsed ~= 0) then
                hadCollapsed = true
                pcall(ExpandQuestHeader, idx)
            end
        end
        if hadCollapsed then
            pcall(ExpandQuestHeader, 0)
        end
    end

    local savedSelection = GetQuestLogSelection and GetQuestLogSelection() or nil
    local touchedSelection = false
    local numEntries = tonumber(GetNumQuestLogEntries()) or 0
    local currentZone = "Задания"

    local function ingestLogEntry(i, zoneHint)
        local title, level, questTag, _, isHeader, _, isComplete, isDaily, questID = GetQuestLogTitle(i)
        if isHeader and isHeader ~= 0 then
            if type(title) == "string" and title ~= "" then
                currentZone = stripColor(title)
            end
            return
        end
        if type(title) ~= "string" or title == "" then return end
        questID = tonumber(questID)
        if (not questID or questID <= 0) and GetQuestLink then
            local link = GetQuestLink(i)
            if type(link) == "string" then
                questID = tonumber(link:match("Hquest:(%d+)"))
            end
        end
        if (not questID or questID <= 0) and SelectQuestLogEntry and GetQuestID then
            SelectQuestLogEntry(i)
            touchedSelection = true
            local selID = tonumber(GetQuestID())
            if selID and selID > 0 then questID = selID end
        end
        if not questID or questID <= 0 or byID[questID] then return end
        for _, entries in pairs((self.db and self.db.learnedAvailable) or {}) do
            for _, entry in ipairs(entries) do
                if entry.title == title and (not entry.id or entry.id == 0) then
                    entry.id = questID
                end
            end
        end

        local objectives, usedSel = readLeaderboards(i)
        if usedSel then touchedSelection = true end
        local reqMoney = GetQuestLogRequiredMoney and (tonumber(GetQuestLogRequiredMoney(i)) or 0) or 0
        local curMoney = GetMoney and (tonumber(GetMoney()) or 0) or 0
        local failed = isComplete == -1
        local complete = (isComplete == 1 or isComplete == true) and not failed
        if not complete and not failed then
            if #objectives > 0 then
                local allDone = true
                for _, obj in ipairs(objectives) do
                    if not obj.done then
                        allDone = false
                        break
                    end
                end
                if allDone and isComplete ~= nil then
                    complete = true
                end
            elseif reqMoney > 0 and curMoney >= reqMoney then
                complete = true
            end
        end
        if #objectives == 0 and not complete and not failed then
            local fallbackText = GetQuestLogCompletionText and GetQuestLogCompletionText(i)
            if (not fallbackText or fallbackText == "") and SelectQuestLogEntry and GetQuestLogQuestText then
                SelectQuestLogEntry(i)
                touchedSelection = true
                local _, summary = GetQuestLogQuestText()
                fallbackText = summary
            end
            fallbackText = stripColor(fallbackText or "")
            if fallbackText ~= "" then
                objectives[1] = {
                    index = 1,
                    text = fallbackText,
                    kind = "event",
                    done = false,
                    subject = fallbackText,
                }
            end
        end

        local cleanTitle = stripColor(title)
        local itemLink, itemIcon, itemCharges
        if GetQuestLogSpecialItemInfo then
            itemLink, itemIcon, itemCharges = GetQuestLogSpecialItemInfo(i)
        end
        local partyCount, partyNames = 0, nil
        if self.db and self.db.partyProgress and GetNumPartyMembers and IsUnitOnQuest then
            local numParty = tonumber(GetNumPartyMembers()) or 0
            if numParty > 0 then
                for pIdx = 1, numParty do
                    local pUnit = "party" .. pIdx
                    if IsUnitOnQuest(i, pUnit) then
                        partyCount = partyCount + 1
                        partyNames = partyNames or {}
                        partyNames[#partyNames + 1] = (UnitName and UnitName(pUnit)) or pUnit
                    end
                end
            end
        end
        local quest = {
            id = questID,
            num = #quests + 1,
            logIndex = i,
            title = cleanTitle,
            level = tonumber(level) or 0,
            tag = questTag,
            daily = isDaily == 1 or isDaily == true,
            zone = zoneHint or currentZone,
            complete = complete,
            failed = failed,
            objectives = objectives,
            itemLink = itemLink,
            itemIcon = itemIcon,
            itemCharges = itemCharges,
            partyCount = partyCount,
            partyNames = partyNames,
        }
        local old = previous[questID]
        if old and old.complete == complete and old.failed == failed and #old.objectives == #objectives then
            local unchanged = true
            for n, obj in ipairs(objectives) do
                if old.objectives[n].text ~= obj.text or old.objectives[n].done ~= obj.done then
                    unchanged = false
                    break
                end
            end
            if unchanged and type(old.remotePOI) == "table" then quest.remotePOI = old.remotePOI end
        end
        if self.ResolveObjectives then self:ResolveObjectives(quest) end
        self:ApplyLearnedObjectives(quest)
        quests[#quests + 1] = quest
        byID[questID] = quest
        if not byTitle[cleanTitle] then byTitle[cleanTitle] = {} end
        table.insert(byTitle[cleanTitle], quest)
    end

    for i = 1, numEntries do
        ingestLogEntry(i, nil)
    end

    -- Also ingest any watched quests (e.g. if QuestLogFrame is open with a collapsed zone header)
    if GetNumQuestWatches and GetQuestIndexForWatch then
        local numW = tonumber(GetNumQuestWatches()) or 0
        for w = 1, numW do
            local wIdx = GetQuestIndexForWatch(w)
            if type(wIdx) == "number" and wIdx > 0 then
                ingestLogEntry(wIdx, currentZone)
            end
        end
    end

    -- Fallback bridge with NarciUI's NS.QuestData if installed and holding quests under collapsed headers
    if #quests == 0 and type(_G.NarcissusSirus_QuestLog) == "table" and _G.GetQuestLogIndexByID then
        for i = 1, 25 do
            local wIdx = GetQuestIndexForWatch and GetQuestIndexForWatch(i)
            if wIdx and wIdx > 0 then ingestLogEntry(wIdx, "Задания") end
        end
    end

    if touchedSelection and savedSelection and SelectQuestLogEntry then
        SelectQuestLogEntry(savedSelection)
    end

    self.questStateRev = (self.questStateRev or 0) + 1
    self.tooltipChecked = wipeTable(self.tooltipChecked or {})
    self:RebuildWantedCache()
end

local function ensureScanner()
    if scanner ~= nil then return scanner end
    if not CreateFrame or not WorldFrame then
        scanner = false
        return false
    end
    local ok, tip = pcall(CreateFrame, "GameTooltip", "SirusQuestModernScannerTooltip", UIParent, "GameTooltipTemplate")
    if ok and tip and type(tip.SetOwner) == "function" and type(tip.SetUnit) == "function" and type(tip.NumLines) == "function" then
        tip:SetOwner(WorldFrame, "ANCHOR_NONE")
        scanner = tip
    else
        scanner = false
    end
    return scanner
end

local function matchTooltipLineToObjective(line, obj)
    if obj.done then return false end
    local stripped = stripColor(line):gsub("^%s*[%-%*]+%s*", "")
    if stripped == "" then return false end
    if stripped == obj.text then return true end
    local cur, total, done, _, subject = parseProgress(stripped, false)
    if done then return false end
    if obj.subject and obj.subject ~= "" and subject == obj.subject then
        return true
    end
    if obj.text ~= "" and stripped:find(obj.text, 1, true) then
        return true
    end
    if cur and total and total == obj.total and obj.subject and obj.subject ~= "" and stripped:find(obj.subject, 1, true) then
        return true
    end
    return false
end

function A:RecordObservedSpawn(npcID, quest)
    if not self.db or not GetCurrentMapAreaID or not GetPlayerMapPosition then return end
    local floor = GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() or 0
    if floor ~= 0 then return end
    local map = GetCurrentMapAreaID()
    if not map or map <= 0 then return end
    local x, y = GetPlayerMapPosition("player")
    if self.ValidMapPosition and not self:ValidMapPosition(x, y) then return end
    if type(x) ~= "number" or type(y) ~= "number" or (x == 0 and y == 0) then return end
    self.db.learnedSpawns[npcID] = { map, math.floor(x * 1000 + 0.5) / 10, math.floor(y * 1000 + 0.5) / 10 }
    if quest then quest.points = nil end
end

function A:InspectUnitQuestTooltip(unit, npcID)
    local tip = ensureScanner()
    if not tip then return nil end
    tip:SetOwner(WorldFrame, "ANCHOR_NONE")
    tip:ClearLines()
    local ok = pcall(tip.SetUnit, tip, unit)
    if not ok then return nil end
    local count = tonumber(tip:NumLines()) or 0
    if count < 2 then return nil end

    local activeCandidates = nil
    local matchedAny = false

    for i = 2, count do
        local region = _G[scannerPrefix .. i]
        local raw = region and region.GetText and region:GetText()
        local line = stripColor(raw)
        if line ~= "" then
            local byTitle = self.byTitle and self.byTitle[line]
            if byTitle then
                activeCandidates = byTitle
            elseif activeCandidates then
                for _, quest in ipairs(activeCandidates) do
                    if not quest.complete and not quest.failed then
                        for _, obj in ipairs(quest.objectives) do
                            if matchTooltipLineToObjective(line, obj) then
                                local isKill = obj.kind == "monster" and looksLikeKillText(obj.text)
                                obj.npcs = obj.npcs or {}
                                local exists = false
                                for _, id in ipairs(obj.npcs) do
                                    if id == npcID then exists = true break end
                                end
                                if not exists then
                                    obj.npcs[#obj.npcs + 1] = npcID
                                end
                                if isKill and obj.countKills == nil then
                                    obj.countKills = true
                                end
                                if self.db then
                                    self.db.learnedNPCs[quest.id] = self.db.learnedNPCs[quest.id] or {}
                                    self.db.learnedNPCs[quest.id][obj.index] = self.db.learnedNPCs[quest.id][obj.index] or {}
                                    self.db.learnedNPCs[quest.id][obj.index][npcID] = isKill and true or false
                                end
                                self:RecordObservedSpawn(npcID, quest)
                                local spawn = self.db and self.db.learnedSpawns[npcID]
                                if spawn and self.ShareDiscovery then self:ShareDiscovery("N", quest.id, obj.index, npcID, isKill and 1 or 0, spawn[1], spawn[2], spawn[3]) end
                                matchedAny = true
                            end
                        end
                    end
                end
            end
        end
    end

    if matchedAny then
        self:RebuildWantedCache()
        return self.wantedByNPC[npcID]
    end
    return nil
end

function A:RecordStaticObject(quest, objIndex, objectName)
    if not self.db or not quest or not GetCurrentMapAreaID or not GetPlayerMapPosition then return end
    local map = GetCurrentMapAreaID()
    if not map or map <= 0 then return end
    local floor = GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() or 0
    local x, y = GetPlayerMapPosition("player")
    if type(x) ~= "number" or type(y) ~= "number" or (x == 0 and y == 0) then return end
    if self.ValidMapPosition and not self:ValidMapPosition(x, y) then return end
    local px, py = math.floor(x * 1000 + 0.5) / 10, math.floor(y * 1000 + 0.5) / 10
    self.db.learnedObjects = self.db.learnedObjects or {}
    local list = self.db.learnedObjects[quest.id]
    if not list then
        list = {}
        self.db.learnedObjects[quest.id] = list
    end
    for _, existing in ipairs(list) do
        if existing.objIndex == objIndex and existing.map == map and (existing.floor or 0) == floor
            and math.abs(existing.x - px) < 1.2 and math.abs(existing.y - py) < 1.2 then
            return
        end
    end
    list[#list + 1] = {
        map = map,
        floor = floor,
        x = px,
        y = py,
        objIndex = objIndex,
        name = objectName,
    }
    if self.ShareDiscovery then self:ShareDiscovery("O", quest.id, objIndex, map, floor, px, py, objectName or "") end
    quest.points = nil
    if self.RefreshMap then self:RefreshMap() end
    if self.RefreshMinimapPins then self:RefreshMinimapPins() end
    if self.RefreshNavigation then self:RefreshNavigation() end
end

local function matchObjectNameToQuest(name, line2, line3)
    if not name or name == "" then return nil, nil end
    local cleanName = stripColor(name)
    if cleanName == "" then return nil, nil end
    local lowerName = cleanName:lower()
    for _, quest in ipairs(A.quests or {}) do
        if not quest.complete and not quest.failed then
            local titleMatch = (line2 and stripColor(line2) == quest.title) or (line3 and stripColor(line3) == quest.title)
            for _, obj in ipairs(quest.objectives) do
                if not obj.done and not looksLikeKillText(obj.text) then
                    if titleMatch and ((line2 and matchTooltipLineToObjective(line2, obj)) or (line3 and matchTooltipLineToObjective(line3, obj))) then
                        return quest, obj.index
                    end
                    local subj = obj.subject and obj.subject:lower() or ""
                    if subj ~= "" and #cleanName >= 4 and (subj:find(lowerName, 1, true) or lowerName:find(subj, 1, true)) then
                        return quest, obj.index
                    end
                end
            end
        end
    end
    return nil, nil
end

local objWatcher = CreateFrame("Frame")
objWatcher:RegisterEvent("UNIT_SPELLCAST_SENT")
objWatcher:SetScript("OnEvent", function(_, event, unit, _, _, targetName)
    if event == "UNIT_SPELLCAST_SENT" and unit == "player" and type(targetName) == "string" and targetName ~= "" then
        if UnitName and (UnitName("target") == targetName or UnitName("mouseover") == targetName) then
            return
        end
        local quest, objIdx = matchObjectNameToQuest(targetName)
        if quest then
            A:RecordStaticObject(quest, objIdx, stripColor(targetName))
        end
    end
end)

if GameTooltip and GameTooltip.HookScript then
    GameTooltip:HookScript("OnShow", function(tip)
        if not A.db or not A.quests or #A.quests == 0 then return end
        if tip.GetUnit and tip:GetUnit() then return end
        local l1 = _G["GameTooltipTextLeft1"] and _G["GameTooltipTextLeft1"]:GetText()
        if not l1 or l1 == "" then return end
        local l2 = _G["GameTooltipTextLeft2"] and _G["GameTooltipTextLeft2"]:GetText()
        local l3 = _G["GameTooltipTextLeft3"] and _G["GameTooltipTextLeft3"]:GetText()
        local quest, objIdx = matchObjectNameToQuest(l1, l2, l3)
        if quest then
            A:RecordStaticObject(quest, objIdx, stripColor(l1))
        end
    end)
end

function A:MatchNPC(npcID, name, unit)
    if type(npcID) ~= "number" or npcID <= 0 or not name then return nil end
    local hit = self.wantedByNPC and self.wantedByNPC[npcID]
    if hit ~= nil then
        if unit and self.db and not self.db.learnedSpawns[npcID] then
            self:RecordObservedSpawn(npcID, self.npcQuests[npcID] and self.npcQuests[npcID][1] and self.npcQuests[npcID][1].quest)
        end
        return hit
    end
    if unit and self.hasUnresolvedObjectives then
        self.tooltipChecked = self.tooltipChecked or {}
        if not self.tooltipChecked[npcID] then
            self.tooltipChecked[npcID] = true
            return self:InspectUnitQuestTooltip(unit, npcID)
        end
    end
    return nil
end
