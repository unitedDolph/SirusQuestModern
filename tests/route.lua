SirusQuestModern = {
    UI = {},
    db = { navigation = true, filters = { available = true }, targetQuests = {} },
    quests = {},
    byID = {},
}
local A = SirusQuestModern

function A:ValidMapPosition(x, y)
    return type(x) == "number" and type(y) == "number" and x > 0 and x < 1 and y > 0 and y < 1
end

A.ContinentMapBounds = {
    [15] = { 15, 18171.971, -22569.211, 11176.344, -15973.344 },
    [31] = { 15, 1535.417, -1935.417, -7939.583, -10254.166 },
    [35] = { 15, 833.333, -1866.667, -9716.666, -11516.666 },
    [38] = { 15, 2220.833, -4160.417, -11168.750, -15422.916 },
    [302] = { 15, 1722.917, -14.583, -7995.833, -9154.166 },
    [980] = { 15, 2133.200, -3199.800, 6218.278, 2666.500 },
}
A.MapSizes = {
    [31] = { 3470.83, 2314.58 },
    [35] = { 2700, 1800 },
    [38] = { 6381.25, 4254.17 },
}
function A:GetPoints() return {} end
function A:GetAvailableQuests() return {} end

local currentMap = 31
local playerX, playerY = 0.35, 0.50
local faction = "Alliance"
local mapOpen = false

function GetCurrentMapAreaID() return currentMap end
function GetCurrentMapDungeonLevel() return 0 end
function GetPlayerMapPosition() return playerX, playerY end
function UnitFactionGroup() return faction end
function SetMapByID(id) currentMap = id end
function SetMapToCurrentZone() end

local hops, pins = {}, {}
local function makeFrame(name)
    local f = { scripts = {}, shown = false }
    local noop = function() end
    setmetatable(f, {
        __index = function(_, key)
            if key == "CreateTexture" or key == "CreateFontString" then return function() return makeFrame() end end
            if key == "GetFrameLevel" then return function() return 10 end end
            if key == "GetFrameStrata" then return function() return "MEDIUM" end end
            if key == "GetWidth" then return function() return 1000 end end
            if key == "GetHeight" then return function() return 500 end end
            if key == "GetScale" then return function() return 1 end end
            if key == "IsVisible" then return function() return mapOpen end end
            if key == "SetPoint" then return function(self, _, _, _, x, y) self.x, self.y = x, y end end
            if key == "SetScript" then return function(self, ev, fn) self.scripts[ev] = fn end end
            if key == "Show" then return function(self) self.shown = true end end
            if key == "Hide" then return function(self) self.shown = false end end
            if key == "SetText" then return function(self, txt) self.text = txt end end
            if key == "GetNormalTexture" or key == "DrawQuestBlob" or key == "UpdateMouseOverTooltip"
                or key == "objGlow" or key == "sqmIcon" or key == "emblemSpear" or key == "emblemArc"
                or key == "mark" or key == "icon" or key == "numberBg" or key == "_sqmAltWayHooked"
                or key == "_sqmHideHooked" then return nil end
            return noop
        end
    })
    return f
end

function CreateFrame(_, name, parent)
    local f = makeFrame(name)
    f.parent = parent
    if name and name:match("RouteHop") then hops[#hops + 1] = f
    elseif name and name:match("WorldMapPin") then pins[#pins + 1] = f end
    return f
end

function A.UI.Button(parent, label, width, click) return makeFrame() end

WorldMapFrame = makeFrame("WorldMapFrame")
WorldMapDetailFrame = makeFrame("WorldMapDetailFrame")
WorldMapPOIFrame = makeFrame("WorldMapPOIFrame")
function WorldMapPOIFrame:IsVisible() return false end

assert(loadfile("Route.lua"))()
assert(loadfile("WorldMap.lua"))()
A.RefreshMinimapPins = nil
A.RefreshNavigation = function() end

-- 1. Cache player position in Elwynn (31)
A:UpdatePlayerPosition()
assert(A.lastPlayerPos and A.lastPlayerPos.map == 31)

-- 2. Multi-hop route: Elwynn (31) -> Duskwood (35) -> Stranglethorn (38)
A.customWaypoint = { map = 38, floor = 0, x = 0.27, y = 0.77, kind = "waypoint", isAvailableQuest = true, label = "Доступный квест" }
local route = A:GetWaypointRoute()
assert(route and #route.nodes >= 5, "expected multi-hop nodes")
local hop = A:GetNextRouteHop()
assert(hop and hop.kind == "exit" and hop.map == 31 and hop.toMap == 35, "next hop from Elwynn should exit to Duskwood")

-- 3. WorldMap renders dots and clickable hop button on current zone (31) and continent (15)
mapOpen = true
A:RefreshMap()
assert(hops[1] and hops[1].shown and hops[1].targetMap == 35, "hop pin should be shown on Elwynn map")
hops[1].scripts.OnClick(hops[1])
assert(currentMap == 35, "clicking hop pin should switch map to Duskwood")
assert(hops[1] and hops[1].shown and hops[1].targetMap == 38, "Duskwood map should show hop to Stranglethorn")

-- 4. Faction-aware cross-continent routing to Borean Tundra (487)
faction = "Alliance"
local alliancePath = A:FindZonePath(31, 487)
assert(alliancePath and alliancePath[1].toMap == 302 and alliancePath[2].toMap == 487 and alliancePath[2].kind == "ship")

faction = "Horde"
local hordePath = A:FindZonePath(5, 487)
assert(hordePath and #hordePath == 1 and hordePath[1].toMap == 487 and hordePath[1].kind == "zeppelin")

-- 5. Same-zone route
currentMap = 31
mapOpen = false
A.lastPlayerPos = nil
A:UpdatePlayerPosition()
A.customWaypoint = { map = 31, floor = 0, x = 0.75, y = 0.60, kind = "waypoint", isAvailableQuest = true, label = "Квест в Элвинне" }
local sameRoute = A:GetWaypointRoute()
assert(#sameRoute.segments == 1 and not sameRoute.segments[1].crossZone)

-- 6. Fallback edge exit for unmapped zone on same continent (980)
A.lastPlayerPos = { map = 31, floor = 0, x = 0.5, y = 0.5 }
A.customWaypoint = { map = 980, floor = 0, x = 0.5, y = 0.5, kind = "waypoint", isAvailableQuest = true, label = "Далекий квест" }
local fbHop = A:GetNextRouteHop()
assert(fbHop and fbHop.kind == "exit" and fbHop.map == 31 and fbHop.toMap == 980)

print("route and entry point tests: OK")
