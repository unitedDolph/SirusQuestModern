local A = SirusQuestModern
local frame, rows, page = nil, {}, 1
local records = {}
local uppercase, lowercase = {}, {}
for c in ("АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯ"):gmatch("[\208\209][\128-\191]") do uppercase[#uppercase + 1] = c end
for c in ("абвгдеёжзийклмнопрстуфхцчшщъыьэюя"):gmatch("[\208\209][\128-\191]") do lowercase[#lowercase + 1] = c end
local function fold(value)
    local text = tostring(value or ""):lower()
    return (text:gsub("[\208\209][\128-\191]", function(c)
        for i, upper in ipairs(uppercase) do if c == upper then return lowercase[i] end end
        return c
    end))
end
local function refreshData()
    records = {}
    for id, p in pairs(A.db.learnedSpawns or {}) do
        if type(p) == "table" and p[1] and p[2] and p[3] then
            records[#records + 1] = { label = "NPC " .. tostring(id), map = p[1], p = p, xkey = 2, ykey = 3, owner = A.db.learnedSpawns, key = id }
        end
    end
    for quest, list in pairs(A.db.learnedObjects or {}) do
        for _, p in ipairs(list) do
            records[#records + 1] = { label = (p.name or "Объект") .. " · " .. tostring(quest), map = p.map, p = p, xkey = "x", ykey = "y", owner = list }
        end
    end
    for map, list in pairs(A.db.learnedAvailable or {}) do
        for _, p in ipairs(list) do
            records[#records + 1] = { label = p.title or "Задание", map = map, p = p, xkey = "x", ykey = "y", owner = list }
        end
    end
    local query = frame and frame.search and fold(frame.search:GetText()) or ""
    if query ~= "" then
        for i = #records, 1, -1 do
            if not fold(tostring(records[i].label) .. " " .. tostring(records[i].map or "")):find(query, 1, true) then
                table.remove(records, i)
            end
        end
    end
    table.sort(records, function(a, b) return tostring(a.label) < tostring(b.label) end)
end
local function changed()
    for _, q in ipairs(A.quests or {}) do q.points = nil end
    if A.QueueScan then A:QueueScan() end
    if A.RefreshViews then A:RefreshViews() end
end
local function redraw()
    refreshData()
    page = math.max(1, math.min(page, math.max(1, math.ceil(#records / 8))))
    frame.pageText:SetText(page .. " / " .. math.max(1, math.ceil(#records / 8)) .. "   •   " .. #records)
    for i, row in ipairs(rows) do
        local rec = records[(page - 1) * 8 + i]
        row.record = rec
        if rec then
            row.label:SetText(tostring(rec.label) .. "  [" .. tostring(rec.map or "?") .. "]")
            row.x:SetText(tostring(rec.p[rec.xkey] or ""))
            row.y:SetText(tostring(rec.p[rec.ykey] or ""))
            row:Show()
        else row:Hide() end
    end
end
local function field(parent, x)
    local box = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    box:SetSize(48, 20) box:SetPoint("LEFT", x, 0) box:SetAutoFocus(false) box:SetMaxLetters(6)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    return box
end
function A:OpenLearnedJournal()
    if not frame then
        frame = A.UI.Panel("SirusQuestModernLearnedJournal", UIParent)
        frame:SetSize(620, 425) frame:SetPoint("CENTER") frame:SetFrameStrata("FULLSCREEN_DIALOG") frame:SetFrameLevel(100)
        frame:SetMovable(true) frame:EnableMouse(true) frame:RegisterForDrag("LeftButton")
        frame:SetScript("OnDragStart", function(self) self:StartMoving() end)
        frame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
        local title = A.UI.Text(frame, "GameFontNormalLarge", "Изученные точки") title:SetPoint("TOPLEFT", 16, -15)
        local hint = A.UI.Text(frame, "GameFontHighlightSmall", "Координаты X и Y указаны в процентах. Исправьте их или удалите точку.") hint:SetPoint("TOPLEFT", 16, -40)
        local close = A.UI.Button(frame, "X", 24, function() frame:Hide() end, 20) close:SetPoint("TOPRIGHT", -10, -10)
        local searchLabel = A.UI.Text(frame, "GameFontHighlightSmall", "Поиск:") searchLabel:SetPoint("TOPLEFT", 16, -64)
        frame.search = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
        frame.search:SetSize(220, 20) frame.search:SetPoint("TOPLEFT", 72, -60) frame.search:SetAutoFocus(false)
        frame.search:SetScript("OnTextChanged", function() page = 1 redraw() end)
        frame.search:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
        frame.status = A.UI.Text(frame, "GameFontHighlightSmall", "") frame.status:SetPoint("BOTTOMLEFT", 16, 42)
        for i = 1, 8 do
            local row = CreateFrame("Frame", nil, frame) row:SetSize(588, 31) row:SetPoint("TOPLEFT", 16, -91 - (i - 1) * 34)
            row.label = A.UI.Text(row, "GameFontHighlightSmall", "") row.label:SetPoint("LEFT", 0, 0) row.label:SetWidth(250) row.label:SetJustifyH("LEFT")
            row.x, row.y = field(row, 270), field(row, 330)
            local save = A.UI.Button(row, "Сохранить", 85, function()
                local rec = row.record local x, y = tonumber(row.x:GetText()), tonumber(row.y:GetText())
                if rec and x and y and x >= 0 and x <= 100 and y >= 0 and y <= 100 then
                    rec.p[rec.xkey], rec.p[rec.ykey] = x, y frame.status:SetText("Координаты сохранены.") changed() redraw()
                else
                    frame.status:SetText("Введите координаты от 0 до 100.")
                end
            end, 20) save:SetPoint("LEFT", 390, 0)
            local remove = A.UI.Button(row, "Удалить", 75, function()
                local rec = row.record
                if not rec then return end
                if rec.key then rec.owner[rec.key] = nil else
                    for n, value in ipairs(rec.owner) do if value == rec.p then table.remove(rec.owner, n) break end end
                end
                changed() redraw()
            end, 20) remove:SetPoint("LEFT", 485, 0)
            rows[i] = row
        end
        local prev = A.UI.Button(frame, "<", 32, function() page = page - 1 redraw() end, 22) prev:SetPoint("BOTTOMLEFT", 16, 14)
        frame.pageText = A.UI.Text(frame, "GameFontHighlightSmall", "") frame.pageText:SetPoint("LEFT", prev, "RIGHT", 12, 0)
        local nextBtn = A.UI.Button(frame, ">", 32, function() page = page + 1 redraw() end, 22) nextBtn:SetPoint("BOTTOMRIGHT", -16, 14)
        if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "SirusQuestModernLearnedJournal") end
    end
    redraw() frame:Show()
end
