SirusQuestModern = { UI = {}, db = { navigation = true, filters = {}, targetQuests = {} }, quests = {}, byID = {}, selected = 42 }
local A = SirusQuestModern
local quest = { id = 42 }
A.quests[1], A.byID[42] = quest, quest
A.ContinentMapBounds = { [15] = {15, 0, 100, 0, 100}, [31] = {15, 20, 40, 30, 50} }
function A:GetPoints() return {} end
local pins = {}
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
    return f
end
WorldMapFrame, WorldMapDetailFrame = frame(), frame()
WorldMapPOIFrame = frame()
function WorldMapPOIFrame:IsVisible() return false end
local map = 31
function GetCurrentMapAreaID() return map end
function QuestMapUpdateAllQuests() return map == 31 and 1 or 0 end
function QuestPOIUpdateIcons() end
function QuestPOIGetQuestIDByVisibleIndex() return 42 end
function QuestPOIGetIconInfo() return nil, 0.4, 0.6 end
assert(loadfile("WorldMap.lua"))()
A.RefreshMinimapPins = nil
A:RefreshMap()
assert(pins[1] and pins[1].shown and math.abs(pins[1].x - 400) < 0.001 and math.abs(pins[1].y + 300) < 0.001)
assert(pins[1].parent == WorldMapDetailFrame, "pins must not be parented to Sirus's hidden POI frame")
assert(pins[1].strata == "TOOLTIP", "Sirus map pins must appear above the map canvas")
map = 15
A:RefreshMap()
assert(pins[1].shown and math.abs(pins[1].x - 280) < 0.001 and math.abs(pins[1].y + 210) < 0.001)
print("selected quest pin projects onto continent: OK")
