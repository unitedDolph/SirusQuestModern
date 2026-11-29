local A = SirusQuestModern

A.ZoneNames = {
    [5] = "Дуротар",
    [10] = "Мулгор",
    [12] = "Степи",
    [14] = "Калимдор",
    [15] = "Восточные королевства",
    [16] = "Нагорье Арати",
    [17] = "Внутренние земли",
    [18] = "Бесплодные земли",
    [20] = "Выжженные земли",
    [21] = "Тирисфальские леса",
    [22] = "Серебряный бор",
    [23] = "Западные Чумные земли",
    [24] = "Восточные Чумные земли",
    [25] = "Предгорья Хилсбрада",
    [27] = "Внутренние земли",
    [28] = "Дун Морог",
    [29] = "Тлеющее ущелье",
    [30] = "Пылающие степи",
    [31] = "Элвиннский лес",
    [33] = "Перевал Мёртвого Ветра",
    [35] = "Сумеречный лес",
    [36] = "Лок Модан",
    [37] = "Красногорье",
    [38] = "Тернистая долина",
    [39] = "Болото Печали",
    [40] = "Западный Край",
    [41] = "Болотина",
    [42] = "Тельдрассил",
    [43] = "Тёмные берега",
    [44] = "Ясеневый лес",
    [62] = "Тысяча Игл",
    [82] = "Когтистые горы",
    [102] = "Пустоши",
    [122] = "Фералас",
    [142] = "Пылевые топи",
    [162] = "Танарис",
    [182] = "Азшара",
    [183] = "Осквернённый лес",
    [202] = "Кратер Ун'Горо",
    [242] = "Лунная поляна",
    [262] = "Силитус",
    [282] = "Зимние Ключи",
    [302] = "Штормград",
    [322] = "Оргриммар",
    [342] = "Стальгорн",
    [363] = "Громовой Утёс",
    [382] = "Дарнас",
    [383] = "Подгород",
    [463] = "Леса Вечной Песни",
    [464] = "Призрачные земли",
    [465] = "Остров Лазурной Дымки",
    [466] = "Полуостров Адского Пламени",
    [467] = "Запределье",
    [468] = "Зангартопь",
    [472] = "Экзодар",
    [474] = "Долина Призрачной Луны",
    [476] = "Острогорье",
    [477] = "Остров Кровавой Дымки",
    [478] = "Награнд",
    [479] = "Лес Тероккар",
    [480] = "Пустоверть",
    [481] = "Луносвет",
    [482] = "Шаттрат",
    [486] = "Нордскол",
    [487] = "Борейская тундра",
    [489] = "Драконий Погост",
    [491] = "Седые холмы",
    [492] = "Ревущий фьорд",
    [493] = "Ледяная Корона",
    [494] = "Низина Шолазар",
    [496] = "Грозовая Гряда",
    [497] = "Зул'Драк",
    [500] = "Остров Кель'Данас",
    [502] = "Озеро Ледяных Оков",
    [505] = "Даларан",
    [511] = "Лес Хрустальной Песни",
    [898] = "Затерянный остров",
    [946] = "Тол'Гарод",
    [954] = "Нордерон",
    [962] = "Гилнеас",
    [972] = "Тел'Абим",
}

function A:GetZoneName(mapID)
    return (mapID and self.ZoneNames[mapID]) or ("Локация " .. tostring(mapID or "?"))
end

local transitions = {}

local function addEdge(fromMap, toMap, ux, uy, vx, vy, kind, faction)
    transitions[fromMap] = transitions[fromMap] or {}
    transitions[fromMap][#transitions[fromMap] + 1] = {
        to = toMap,
        ux = ux,
        uy = uy,
        vx = vx,
        vy = vy,
        kind = kind or "road",
        faction = faction,
    }
end

local function link(a, ax, ay, b, bx, by, kind, faction)
    addEdge(a, b, ax, ay, bx, by, kind, faction)
    addEdge(b, a, bx, by, ax, ay, kind, faction)
end

-- Eastern Kingdoms land borders
link(31, 0.31, 0.49, 302, 0.68, 0.84, "road") -- Elwynn <-> Stormwind
link(31, 0.21, 0.80, 40,  0.60, 0.19, "road") -- Elwynn <-> Westfall
link(31, 0.42, 0.90, 35,  0.47, 0.11, "road") -- Elwynn <-> Duskwood
link(31, 0.93, 0.72, 37,  0.07, 0.73, "road") -- Elwynn <-> Redridge
link(40, 0.68, 0.49, 35,  0.07, 0.63, "road") -- Westfall <-> Duskwood
link(35, 0.80, 0.22, 37,  0.15, 0.87, "road") -- Duskwood <-> Redridge
link(35, 0.95, 0.62, 33,  0.14, 0.64, "road") -- Duskwood <-> Deadwind Pass
link(35, 0.44, 0.94, 38,  0.39, 0.04, "road") -- Duskwood <-> Stranglethorn
link(33, 0.71, 0.63, 39,  0.05, 0.54, "road") -- Deadwind <-> Swamp of Sorrows
link(39, 0.34, 0.92, 20,  0.51, 0.06, "road") -- Swamp of Sorrows <-> Blasted Lands
link(37, 0.33, 0.08, 30,  0.76, 0.66, "road") -- Redridge <-> Burning Steppes
link(30, 0.29, 0.31, 29,  0.37, 0.82, "road") -- Burning Steppes <-> Searing Gorge
link(29, 0.85, 0.62, 18,  0.07, 0.62, "road") -- Searing Gorge <-> Badlands
link(29, 0.40, 0.18, 36,  0.18, 0.76, "road") -- Searing Gorge <-> Loch Modan
link(18, 0.47, 0.09, 36,  0.48, 0.86, "road") -- Badlands <-> Loch Modan
link(28, 0.53, 0.34, 342, 0.15, 0.87, "road") -- Dun Morogh <-> Ironforge
link(28, 0.84, 0.51, 36,  0.14, 0.54, "road") -- Dun Morogh <-> Loch Modan
link(28, 0.82, 0.28, 41,  0.17, 0.77, "road") -- Dun Morogh <-> Wetlands (tunnel)
link(36, 0.25, 0.12, 41,  0.50, 0.78, "road") -- Loch Modan <-> Wetlands
link(41, 0.51, 0.07, 16,  0.45, 0.91, "road") -- Wetlands <-> Arathi Highlands
link(16, 0.21, 0.30, 25,  0.86, 0.46, "road") -- Arathi Highlands <-> Hillsbrad
link(16, 0.62, 0.22, 27,  0.49, 0.88, "road") -- Arathi Highlands <-> Hinterlands
link(25, 0.83, 0.28, 27,  0.13, 0.56, "road") -- Hillsbrad <-> Hinterlands
link(25, 0.15, 0.43, 22,  0.67, 0.79, "road") -- Hillsbrad <-> Silverpine
link(25, 0.49, 0.14, 23,  0.34, 0.86, "road") -- Hillsbrad <-> Western Plaguelands
link(22, 0.54, 0.10, 21,  0.45, 0.88, "road") -- Silverpine <-> Tirisfal
link(21, 0.61, 0.73, 383, 0.66, 0.14, "road") -- Tirisfal <-> Undercity
link(21, 0.85, 0.70, 23,  0.25, 0.56, "road") -- Tirisfal <-> Western Plaguelands
link(23, 0.71, 0.53, 24,  0.08, 0.66, "road") -- Western Plaguelands <-> Eastern Plaguelands
link(24, 0.54, 0.15, 464, 0.48, 0.89, "road") -- Eastern Plaguelands <-> Ghostlands
link(464, 0.49, 0.14, 463, 0.48, 0.89, "road") -- Ghostlands <-> Eversong Woods
link(463, 0.56, 0.50, 481, 0.73, 0.83, "road") -- Eversong Woods <-> Silvermoon

-- Kalimdor land borders
link(5,  0.46, 0.12, 322, 0.49, 0.89, "road") -- Durotar <-> Orgrimmar
link(5,  0.35, 0.50, 12,  0.63, 0.24, "road") -- Durotar <-> Barrens
link(12, 0.37, 0.56, 10,  0.69, 0.56, "road") -- Barrens <-> Mulgore
link(10, 0.40, 0.30, 363, 0.54, 0.73, "road") -- Mulgore <-> Thunder Bluff
link(12, 0.55, 0.62, 142, 0.29, 0.48, "road") -- Barrens <-> Dustwallow Marsh
link(12, 0.44, 0.90, 62,  0.32, 0.22, "road") -- Barrens <-> Thousand Needles
link(12, 0.48, 0.06, 44,  0.69, 0.86, "road") -- Barrens <-> Ashenvale
link(12, 0.37, 0.29, 82,  0.79, 0.80, "road") -- Barrens <-> Stonetalon
link(62, 0.75, 0.91, 162, 0.51, 0.22, "road") -- Thousand Needles <-> Tanaris
link(62, 0.09, 0.31, 122, 0.89, 0.41, "road") -- Thousand Needles <-> Feralas
link(162, 0.27, 0.56, 202, 0.81, 0.55, "road") -- Tanaris <-> Un'Goro
link(202, 0.29, 0.78, 262, 0.78, 0.82, "road") -- Un'Goro <-> Silithus
link(122, 0.45, 0.10, 102, 0.43, 0.90, "road") -- Feralas <-> Desolace
link(102, 0.53, 0.09, 82,  0.32, 0.80, "road") -- Desolace <-> Stonetalon
link(82, 0.52, 0.19, 44,  0.31, 0.73, "road") -- Stonetalon <-> Ashenvale
link(44, 0.92, 0.50, 182, 0.14, 0.77, "road") -- Ashenvale <-> Azshara
link(44, 0.55, 0.33, 183, 0.55, 0.90, "road") -- Ashenvale <-> Felwood
link(44, 0.29, 0.16, 43,  0.48, 0.91, "road") -- Ashenvale <-> Darkshore
link(183, 0.65, 0.09, 242, 0.31, 0.68, "road") -- Felwood <-> Moonglade (Timbermaw Hold)
link(242, 0.68, 0.65, 282, 0.28, 0.36, "road") -- Moonglade <-> Winterspring
link(183, 0.65, 0.09, 282, 0.28, 0.36, "road") -- Felwood <-> Winterspring
link(42, 0.36, 0.50, 382, 0.75, 0.50, "road") -- Teldrassil <-> Darnassus
link(465, 0.31, 0.46, 472, 0.74, 0.53, "road") -- Azuremyst <-> Exodar
link(465, 0.42, 0.07, 477, 0.64, 0.92, "road") -- Azuremyst <-> Bloodmyst

-- Outland land borders
link(466, 0.08, 0.51, 468, 0.84, 0.63, "road") -- Hellfire <-> Zangarmarsh
link(466, 0.39, 0.88, 479, 0.57, 0.09, "road") -- Hellfire <-> Terokkar
link(468, 0.43, 0.14, 476, 0.35, 0.75, "road") -- Zangarmarsh <-> Blade's Edge
link(468, 0.21, 0.85, 478, 0.58, 0.17, "road") -- Zangarmarsh <-> Nagrand
link(468, 0.63, 0.89, 479, 0.31, 0.17, "road") -- Zangarmarsh <-> Terokkar
link(476, 0.82, 0.29, 480, 0.22, 0.55, "road") -- Blade's Edge <-> Netherstorm
link(479, 0.25, 0.23, 482, 0.68, 0.42, "road") -- Terokkar <-> Shattrath
link(479, 0.18, 0.51, 478, 0.78, 0.56, "road") -- Terokkar <-> Nagrand
link(479, 0.68, 0.79, 474, 0.23, 0.33, "road") -- Terokkar <-> Shadowmoon

-- Northrend land borders
link(487, 0.91, 0.47, 489, 0.14, 0.56, "road") -- Borean Tundra <-> Dragonblight
link(487, 0.52, 0.08, 494, 0.40, 0.88, "road") -- Borean Tundra <-> Sholazar Basin
link(492, 0.40, 0.10, 491, 0.33, 0.87, "road") -- Howling Fjord <-> Grizzly Hills
link(489, 0.87, 0.46, 491, 0.12, 0.46, "road") -- Dragonblight <-> Grizzly Hills
link(489, 0.60, 0.12, 511, 0.33, 0.80, "road") -- Dragonblight <-> Crystalsong Forest
link(489, 0.30, 0.13, 502, 0.50, 0.85, "road") -- Dragonblight <-> Wintergrasp
link(491, 0.52, 0.12, 497, 0.41, 0.86, "road") -- Grizzly Hills <-> Zul'Drak
link(497, 0.15, 0.64, 511, 0.86, 0.47, "road") -- Zul'Drak <-> Crystalsong Forest
link(511, 0.30, 0.35, 505, 0.49, 0.51, "road") -- Crystalsong <-> Dalaran (flight/portal)
link(511, 0.55, 0.14, 496, 0.36, 0.86, "road") -- Crystalsong <-> Storm Peaks
link(511, 0.12, 0.33, 493, 0.76, 0.78, "road") -- Crystalsong <-> Icecrown
link(502, 0.20, 0.22, 494, 0.80, 0.72, "road") -- Wintergrasp <-> Sholazar Basin
link(502, 0.52, 0.12, 493, 0.42, 0.88, "road") -- Wintergrasp <-> Icecrown

-- Trams, portals, ships & zeppelins
link(302, 0.64, 0.30, 342, 0.76, 0.51, "tram") -- Deeprun Tram: Stormwind <-> Ironforge
link(383, 0.55, 0.11, 481, 0.49, 0.15, "portal", "Horde") -- Translocation Orb: Undercity <-> Silvermoon
link(20,  0.58, 0.55, 466, 0.89, 0.50, "portal") -- Dark Portal: Blasted Lands <-> Hellfire
link(482, 0.49, 0.42, 500, 0.48, 0.36, "portal") -- Shattrath <-> Isle of Quel'Danas

link(38,  0.26, 0.73, 12,  0.64, 0.39, "ship") -- Booty Bay <-> Ratchet
link(302, 0.18, 0.25, 43,  0.32, 0.40, "ship", "Alliance") -- Stormwind <-> Auberdine
link(302, 0.18, 0.55, 487, 0.59, 0.69, "ship", "Alliance") -- Stormwind <-> Valiance Keep
link(41,  0.05, 0.57, 142, 0.71, 0.56, "ship", "Alliance") -- Menethil <-> Theramore
link(41,  0.05, 0.55, 492, 0.61, 0.62, "ship", "Alliance") -- Menethil <-> Valgarde
link(43,  0.33, 0.40, 42,  0.55, 0.90, "ship", "Alliance") -- Auberdine <-> Rut'theran Village
link(43,  0.31, 0.41, 465, 0.20, 0.54, "ship", "Alliance") -- Auberdine <-> Azuremyst Isle

link(5,   0.51, 0.14, 21,  0.61, 0.59, "zeppelin", "Horde") -- Orgrimmar <-> Brill
link(5,   0.51, 0.14, 38,  0.31, 0.29, "zeppelin", "Horde") -- Orgrimmar <-> Grom'gol
link(5,   0.41, 0.18, 487, 0.41, 0.54, "zeppelin", "Horde") -- Orgrimmar <-> Warsong Hold
link(21,  0.61, 0.59, 38,  0.31, 0.29, "zeppelin", "Horde") -- Brill <-> Grom'gol
link(21,  0.59, 0.59, 492, 0.78, 0.28, "zeppelin", "Horde") -- Brill <-> Vengeance Landing

local EDGE_COSTS = {
    road = 1.0,
    tram = 1.2,
    portal = 1.2,
    ship = 1.5,
    zeppelin = 1.5,
}

local function getPlayerFaction()
    if type(UnitFactionGroup) == "function" then
        local faction = UnitFactionGroup("player")
        if faction == "Alliance" or faction == "Horde" then return faction end
    end
    return nil
end

local function resolveContinentZone(continentID, cx, cy)
    local bounds = A.ContinentMapBounds
    local cont = bounds and bounds[continentID]
    if not cont or cont[1] ~= continentID then return nil end
    local wx = cont[2] + cx * (cont[3] - cont[2])
    local wy = cont[4] + cy * (cont[5] - cont[4])
    local bestZone, bestArea, bestX, bestY
    for zone, ext in pairs(bounds) do
        if zone ~= continentID and ext[1] == continentID then
            local zx = (wx - ext[2]) / (ext[3] - ext[2])
            local zy = (wy - ext[4]) / (ext[5] - ext[4])
            if zx >= 0 and zx <= 1 and zy >= 0 and zy <= 1 then
                local area = math.abs((ext[3] - ext[2]) * (ext[5] - ext[4]))
                if not bestArea or area < bestArea then
                    bestZone, bestArea, bestX, bestY = zone, area, zx, zy
                end
            end
        end
    end
    if bestZone then return bestZone, bestX, bestY end
end

function A:UpdatePlayerPosition()
    if not GetCurrentMapAreaID or not GetPlayerMapPosition then return end
    local map = GetCurrentMapAreaID()
    local floor = GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() or 0
    if not map or map < 1 then return end
    local x, y = GetPlayerMapPosition("player")
    if not self.ValidMapPosition or not self:ValidMapPosition(x, y) then return end
    local bounds = self.ContinentMapBounds
    if floor == 0 and bounds and bounds[map] and bounds[map][1] == map then
        local zone, zx, zy = resolveContinentZone(map, x, y)
        if zone then
            self.lastPlayerPos = { map = zone, floor = 0, x = zx, y = zy }
            return
        end
    end
    local mapOpen = (_G.WorldMapFrame and _G.WorldMapFrame.IsVisible and _G.WorldMapFrame:IsVisible())
        or (_G.NarcissusSirus_QuestLog and _G.NarcissusSirus_QuestLog.IsVisible and _G.NarcissusSirus_QuestLog:IsVisible())
    if not mapOpen or (self.lastPlayerPos and self.lastPlayerPos.map == map and self.lastPlayerPos.floor == floor) then
        self.lastPlayerPos = { map = map, floor = floor, x = x, y = y }
    end
end

function A:GetPlayerPosition()
    self:UpdatePlayerPosition()
    return self.lastPlayerPos
end

function A:FindZonePath(fromMap, toMap, faction)
    if not fromMap or not toMap or fromMap == toMap then return {} end
    faction = faction or getPlayerFaction()
    local dist = { [fromMap] = 0 }
    local prev = {}
    local prevEdge = {}
    local visited = {}
    local queue = { fromMap }

    while #queue > 0 do
        local bestIdx, bestCost = 1, dist[queue[1]]
        for i = 2, #queue do
            local d = dist[queue[i]]
            if d < bestCost then
                bestIdx, bestCost = i, d
            end
        end
        local u = table.remove(queue, bestIdx)
        if u == toMap then break end
        if not visited[u] then
            visited[u] = true
            for _, edge in ipairs(transitions[u] or {}) do
                if not edge.faction or not faction or edge.faction == faction then
                    local cost = bestCost + (EDGE_COSTS[edge.kind] or 1.0)
                    if not dist[edge.to] or cost < dist[edge.to] then
                        dist[edge.to] = cost
                        prev[edge.to] = u
                        prevEdge[edge.to] = edge
                        queue[#queue + 1] = edge.to
                    end
                end
            end
        end
    end

    if not prevEdge[toMap] then return nil end
    local path = {}
    local cur = toMap
    while cur ~= fromMap do
        local edge = prevEdge[cur]
        local u = prev[cur]
        table.insert(path, 1, {
            fromMap = u,
            toMap = cur,
            kind = edge.kind,
            ux = edge.ux,
            uy = edge.uy,
            vx = edge.vx,
            vy = edge.vy,
        })
        cur = u
    end
    return path
end

local function computeEdgeExit(fromMap, px, py, toMap, tx, ty)
    local bounds = A.ContinentMapBounds
    local from = bounds and bounds[fromMap]
    local to = bounds and bounds[toMap]
    if not from or not to or from[1] ~= to[1] then return nil end
    local pwx = from[2] + px * (from[3] - from[2])
    local pwy = from[4] + py * (from[5] - from[4])
    local twx = to[2] + tx * (to[3] - to[2])
    local twy = to[4] + ty * (to[5] - to[4])
    local ttx = (twx - from[2]) / (from[3] - from[2])
    local tty = (twy - from[4]) / (from[5] - from[4])
    local dx, dy = ttx - px, tty - py
    local tMax = 1
    if dx > 0.0001 then tMax = math.min(tMax, (0.96 - px) / dx)
    elseif dx < -0.0001 then tMax = math.min(tMax, (0.04 - px) / dx) end
    if dy > 0.0001 then tMax = math.min(tMax, (0.96 - py) / dy)
    elseif dy < -0.0001 then tMax = math.min(tMax, (0.04 - py) / dy) end
    tMax = math.max(0.05, math.min(1, tMax))
    return math.max(0.04, math.min(0.96, px + dx * tMax)),
           math.max(0.04, math.min(0.96, py + dy * tMax))
end

local VIA_LABELS = {
    road = "Переход",
    ship = "Корабль",
    zeppelin = "Дирижабль",
    tram = "Подземный поезд",
    portal = "Портал",
}

function A:GetWaypointRoute()
    local wp = self.customWaypoint
    if not wp then return nil end

    local p = self:GetPlayerPosition()
    local targetNode = {
        kind = "target",
        map = wp.map,
        floor = wp.floor or 0,
        x = wp.x,
        y = wp.y,
        label = wp.label or self:GetZoneName(wp.map),
    }

    if not p then
        return { nodes = { targetNode }, segments = {}, target = wp }
    end

    local playerNode = {
        kind = "player",
        map = p.map,
        floor = p.floor or 0,
        x = p.x,
        y = p.y,
        label = "Вы",
    }

    if p.map == wp.map and (p.floor or 0) == (wp.floor or 0) then
        return {
            nodes = { playerNode, targetNode },
            segments = { { a = playerNode, b = targetNode, crossZone = false, via = "road" } },
            target = wp,
            player = p,
        }
    end

    local path = self:FindZonePath(p.map, wp.map)
    local nodes = { playerNode }
    local segments = {}
    local cur = playerNode

    if path and #path > 0 then
        for i, step in ipairs(path) do
            local toName = self:GetZoneName(step.toMap)
            local fromName = self:GetZoneName(step.fromMap)
            local viaText = VIA_LABELS[step.kind] or "Переход"
            local exitNode = {
                kind = "exit",
                via = step.kind,
                map = step.fromMap,
                floor = 0,
                x = step.ux,
                y = step.uy,
                toMap = step.toMap,
                toName = toName,
                stepIndex = i,
                label = viaText .. " -> " .. toName,
            }
            nodes[#nodes + 1] = exitNode
            segments[#segments + 1] = {
                a = cur,
                b = exitNode,
                crossZone = cur.map ~= exitNode.map,
                via = "road",
            }

            local enterNode = {
                kind = "enter",
                via = step.kind,
                map = step.toMap,
                floor = 0,
                x = step.vx,
                y = step.vy,
                fromMap = step.fromMap,
                fromName = fromName,
                toMap = step.toMap,
                toName = toName,
                stepIndex = i,
                label = "Из: " .. fromName,
            }
            nodes[#nodes + 1] = enterNode
            if step.kind ~= "road" then
                segments[#segments + 1] = {
                    a = exitNode,
                    b = enterNode,
                    crossZone = true,
                    via = step.kind,
                }
            end
            cur = enterNode
        end
        nodes[#nodes + 1] = targetNode
        segments[#segments + 1] = {
            a = cur,
            b = targetNode,
            crossZone = cur.map ~= targetNode.map,
            via = "road",
        }
    else
        local ex, ey = computeEdgeExit(p.map, p.x, p.y, wp.map, wp.x, wp.y)
        if ex and ey then
            local exitNode = {
                kind = "exit",
                via = "road",
                map = p.map,
                floor = p.floor or 0,
                x = ex,
                y = ey,
                toMap = wp.map,
                toName = self:GetZoneName(wp.map),
                stepIndex = 1,
                label = "Направление -> " .. self:GetZoneName(wp.map),
            }
            nodes[#nodes + 1] = exitNode
            segments[#segments + 1] = { a = cur, b = exitNode, crossZone = false, via = "road" }
            nodes[#nodes + 1] = targetNode
            segments[#segments + 1] = { a = exitNode, b = targetNode, crossZone = true, via = "road" }
        else
            nodes[#nodes + 1] = targetNode
        end
    end

    return { nodes = nodes, segments = segments, target = wp, player = p }
end

function A:GetNextRouteHop()
    local route = self:GetWaypointRoute()
    if not route or not route.player then return nil end
    local pm, pf = route.player.map, route.player.floor or 0
    for _, node in ipairs(route.nodes) do
        if (node.kind == "exit" or node.kind == "target") and node.map == pm and (node.floor or 0) == pf then
            return node
        end
    end
    return nil
end
