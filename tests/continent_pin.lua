SirusQuestModern = { UI = {}, db = { navigation = true, filters = {}, targetQuests = {} }, quests = {}, byID = {}, selected = 42 }
local A = SirusQuestModern
local quest = { id = 42 }
A.quests[1], A.byID[42] = quest, quest
A.ContinentMapBounds = { [15] = {15, 0, 100, 0, 100}, [31] = {15, 20, 40, 30, 50} }
function A:GetPoints() return {} end
local pins, resourcePins, searchPins, buttons = {}, {}, {}, {}
local function frame()
    local f = {}
    local noop = function() end
    setmetatable(f, { __index = function(_, key)
        if key == "CreateTexture" or key == "CreateFontString" then return frame end
        if key == "GetFrameLevel" then return function() return 10 end end
        if key == "GetFrameStrata" then return function() return "MEDIUM" end end
        if key == "GetWidth" then return function() return 1000 end end
        if key == "GetHeight" then return function() return 500 end end
        if key == "GetScale" then return function() return 1 end end
        if key == "IsVisible" then return function() return true end end
        if key == "SetPoint" then return function(self, _, _, _, x, y) self.x, self.y = x, y end end
        if key == "SetText" then return function(self, value) self.textValue = value end end
        if key == "GetText" then return function(self) return self.textValue end end
        if key == "SetTexture" then return function(self, texture) self.texture = texture end end
        if key == "SetVertexColor" then return function(self, r, g, b) self.color = {r, g, b} end end
        if key == "SetScript" then return function(self, event, fn) self[event] = fn end end
        if key == "SetFrameStrata" then return function(self, strata) self.strata = strata end end
        if key == "Show" then return function(self) self.shown = true end end
        if key == "Hide" then return function(self) self.shown = false end end
        if key == "GetNormalTexture" or key == "DrawQuestBlob" or key == "UpdateMouseOverTooltip"
            or key == "objGlow" or key == "sqmIcon" or key == "emblemSpear" or key == "emblemArc"
            or key == "mark" or key == "icon" or key == "numberBg" or key == "_sqmAltWayHooked"
            or key == "_sqmHideHooked" then return nil end
        return noop
    end })
    return f
end
function CreateFrame(_, name, parent)
    local f = frame()
    f.parent = parent
    if name and name:match("SirusQuestModernWorldMapPin") then pins[#pins + 1] = f end
    if name and name:match("WorldMapResourcePin") then resourcePins[#resourcePins + 1] = f end
    if name and name:match("WorldMapResourceSearchPin") then searchPins[#searchPins + 1] = f end
    return f
end
function A.UI.Button(parent, label, width, click)
    local b = frame()
    b.click = click
    buttons[label] = b
    return b
end
function A.UI.Panel() return frame() end
function A.UI.Text(_, _, text) local f = frame(); f:SetText(text); return f end
WorldMapFrame, WorldMapDetailFrame = frame(), frame()
WorldMapPOIFrame = frame()
function WorldMapPOIFrame:IsVisible() return false end
local map = 31
function GetCurrentMapAreaID() return map end
function QuestMapUpdateAllQuests() return map == 31 and 1 or 0 end
function QuestPOIUpdateIcons() end
function QuestPOIGetQuestIDByVisibleIndex() return 42 end
function QuestPOIGetIconInfo() return nil, 0.4, 0.6 end
assert(loadfile("ResourceData/Index.lua"))()
assert(loadfile("ResourceData/HerbalismData.lua"))()
assert(loadfile("ResourceData/MiningData.lua"))()
assert(loadfile("ResourceData/FishData.lua"))()
assert(loadfile("ResourceData/GasData.lua"))()
assert(loadfile("ResourceData/TreasureData.lua"))()
assert(A.ResourceHerbDB[30] and A.ResourceMineDB[30] and A.ResourceFishDB and A.ResourceGasDB and A.ResourceTreasureDB)
assert(A.ResourceIcons[201] ~= A.ResourceIcons[202] and A.ResourceIcons[401] ~= A.ResourceIcons[402])
assert(A.ResourceSkill[201] == 1 and A.ResourceSkill[202] == 65 and A.ResourceSkill[403] == 15)
function GetMapInfo() return map == 31 and "Elwynn" or "EasternKingdoms" end
assert(loadfile("WorldMap.lua"))()
A.RefreshMinimapPins = nil
A:RefreshMap()
assert(pins[1] and pins[1].shown and math.abs(pins[1].x - 400) < 0.001 and math.abs(pins[1].y + 300) < 0.001)
assert(pins[1].parent == WorldMapDetailFrame, "pins must not be parented to Sirus's hidden POI frame")
assert(pins[1].strata == "TOOLTIP", "Sirus map pins must appear above the map canvas")
buttons["Травы"].click()
assert(A.db.mapHerbs == true and #resourcePins > 0 and resourcePins[1].shown, "herb filter shows zone data")
assert(resourcePins[1].resourceName and resourcePins[1].resourceX > 0 and resourcePins[1].resourceX < 1, "resource has a name and decoded coordinates")
assert(resourcePins[1].icon.texture:find("ResourceData\\Icons\\Herb\\", 1, true), "herb pin uses its own texture")
assert(resourcePins[1].icon.color[1] == 1 and resourcePins[1].icon.color[2] == 1 and resourcePins[1].icon.color[3] == 1, "resource icons retain their original colors")
local tooltipLines = {}
GameTooltip = { SetOwner = function() end, SetText = function() end, AddLine = function(_, line) tooltipLines[#tooltipLines + 1] = line end, Show = function() end }
resourcePins[1].resourceSkill = 65
resourcePins[1].OnEnter(resourcePins[1])
assert(tooltipLines[1] == "Требуемый навык: 65", "tooltip shows the required profession skill")
buttons["Травы"].click()
assert(not resourcePins[1].shown, "disabling herbs hides pins")
buttons["Задания"].click()
assert(A.db.mapQuests == false and not pins[1].shown, "quest filter hides quest pins")
buttons["Задания"].click()
assert(A.db.mapQuests == true and pins[1].shown, "quest filter restores quest pins")
map = 15
A:RefreshMap()
assert(pins[1].shown and math.abs(pins[1].x - 280) < 0.001 and math.abs(pins[1].y + 210) < 0.001)
print("selected quest pin projects onto continent: OK")

-- Use a small controlled database to verify skill filtering, ranking and projection.
A.ContinentMapBounds[40] = {15, 50, 70, 50, 70}
A.ResourceHerbDB = {
    [30] = { [50005000] = 201, [60006000] = 202, [40004000] = 201 },
    [54] = { [50005000] = 201 },
}
local results = A:FindResourceZones(2, 15, 1)
assert(#results == 2 and results[1].map == 31 and results[1].count == 2 and results[2].count == 1, "rank matching zones by eligible points")
assert(math.abs(results[1].x - 0.29) < 0.001 and math.abs(results[1].y - 0.39) < 0.001, "project average resource location to continent")
results = A:FindResourceZones(2, 15, 1, 202)
assert(#results == 1 and results[1].count == 1, "specific resource ignores skill and excludes others")
assert(#A:FindResourceZones(2, 31, 1) == 0, "do not produce results on zone maps")
print("resource search ranking and skill: OK")

buttons["Поиск ресурсов"].click()
buttons["Найти"].click()
assert(searchPins[1] and searchPins[1].shown and searchPins[1].count == 2, "search button displays ranked results")
buttons["Сбросить"].click()
assert(not searchPins[1].shown, "reset hides search results")
print("resource search controls: OK")
