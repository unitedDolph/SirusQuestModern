SirusQuestModern = { UI = {} }
function CreateFrame()
    return { RegisterEvent = function() end, SetScript = function() end }
end
assert(loadfile("Navigation.lua"))()
local A = SirusQuestModern
local first, second = {}, {}
local other = { objIndex = 2, distance = 1 }
local far = { objIndex = 1, distance = 40 }
local near = { objIndex = 1, distance = 5 }
A.byID = { [12] = { objectives = { first, second } } }
function A:MapPoints() return { other, far, near } end
function A:PointDistance(p) return p.distance end
local chosen
function A:SetNavigationPoint(id, point) chosen = point end
local i = 1
while true do
    local name = debug.getupvalue(A.FocusQuestObjective, i)
    assert(name, "navigation quest upvalue missing")
    if name == "quest" then debug.setupvalue(A.FocusQuestObjective, i, 12) break end
    i = i + 1
end
assert(A:FocusQuestObjective(12, first) and chosen == near)
chosen = nil
assert(A:FocusQuestObjective(12, second) and chosen == other)
assert(not A:FocusQuestObjective(12, {}))
first.done = true
assert(not A:FocusQuestObjective(12, first))
first.done = false
A.customWaypoint = {}
assert(not A:FocusQuestObjective(12, first) and A.customWaypoint)
print("Objective focus tests passed")
