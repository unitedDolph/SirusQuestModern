local A = SirusQuestModern
local frame, rows, filtered, page, selected = nil, {}, {}, 1, nil

function A:RecordReading(kind, title, body)
    if not self.db or not self.db.recordTexts or type(body) ~= "string" or body:match("^%s*$") or #body > 16000 then return end
    local journal = self.db.readingJournal
    if type(journal) ~= "table" then journal = {} self.db.readingJournal = journal end
    title = type(title) == "string" and title ~= "" and title or kind
    for i = #journal, 1, -1 do
        local entry = journal[i]
        if entry.kind == kind and entry.title == title and entry.body == body then
            table.remove(journal, i)
            break
        end
    end
    table.insert(journal, 1, { kind = kind, title = title, body = body })
    while #journal > 200 do table.remove(journal) end
end

local events = CreateFrame("Frame")
for _, event in ipairs({ "GOSSIP_SHOW", "QUEST_GREETING", "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE", "ITEM_TEXT_READY" }) do events:RegisterEvent(event) end
events:SetScript("OnEvent", function(_, event)
    local title, body, kind
    if event == "GOSSIP_SHOW" then
        kind, title = "Диалог", UnitName and UnitName("npc")
        body = GetGossipText and GetGossipText()
    elseif event == "QUEST_GREETING" then
        kind, title = "Диалог", UnitName and UnitName("questnpc")
        body = GetGreetingText and GetGreetingText()
    elseif event == "ITEM_TEXT_READY" then
        kind, title = "Книга", ItemTextGetItem and ItemTextGetItem()
        body = ItemTextGetText and ItemTextGetText()
        local bookPage = ItemTextGetPage and ItemTextGetPage()
        if type(bookPage) == "number" and bookPage >= 1 then
            title = (type(title) == "string" and title ~= "" and title or kind) .. " — стр. " .. bookPage
        end
    else
        title = GetTitleText and GetTitleText()
        if event == "QUEST_DETAIL" then
            kind, body = "Задание", GetQuestText and GetQuestText()
            local objective = GetObjectiveText and GetObjectiveText()
            if type(objective) == "string" and not objective:match("^%s*$") and objective ~= body then
                body = type(body) == "string" and not body:match("^%s*$") and (body .. "\n\nЦель:\n" .. objective) or objective
            end
        elseif event == "QUEST_PROGRESS" then kind, body = "Ход задания", GetProgressText and GetProgressText()
        else kind, body = "Завершение", GetRewardText and GetRewardText() end
    end
    A:RecordReading(kind, title, body)
end)

local upper, lower = {}, {}
for c in ("АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯ"):gmatch("[\208\209][\128-\191]") do upper[#upper + 1] = c end
for c in ("абвгдеёжзийклмнопрстуфхцчшщъыьэюя"):gmatch("[\208\209][\128-\191]") do lower[#lower + 1] = c end
local function fold(value)
    return (tostring(value or ""):lower():gsub("[\208\209][\128-\191]", function(c)
        for i, letter in ipairs(upper) do if c == letter then return lower[i] end end
        return c
    end))
end

local function redraw()
    filtered = {}
    local query = fold(frame.search:GetText())
    for _, entry in ipairs(A.db.readingJournal or {}) do
        if fold(entry.title .. " " .. entry.body):find(query, 1, true) then filtered[#filtered + 1] = entry end
    end
    page = math.max(1, math.min(page, math.max(1, math.ceil(#filtered / 8))))
    frame.page:SetText(page .. " / " .. math.max(1, math.ceil(#filtered / 8)))
    for i, row in ipairs(rows) do
        row.entry = filtered[(page - 1) * 8 + i]
        if row.entry then row.label:SetText(row.entry.kind .. ": " .. row.entry.title) row:Show() else row:Hide() end
    end
end

function A:OpenReadingJournal()
    if not frame then
        frame = A.UI.Panel("SirusQuestModernReadingJournal", UIParent)
        frame:SetSize(720, 480) frame:SetPoint("CENTER") frame:SetFrameStrata("FULLSCREEN_DIALOG")
        frame:SetMovable(true) frame:EnableMouse(true) frame:RegisterForDrag("LeftButton")
        frame:SetScript("OnDragStart", function(self) self:StartMoving() end)
        frame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
        local title = A.UI.Text(frame, "GameFontNormalLarge", "Библиотека текстов") title:SetPoint("TOPLEFT", 16, -15)
        local close = A.UI.Button(frame, "X", 24, function() frame:Hide() end, 20) close:SetPoint("TOPRIGHT", -10, -10)
        frame.search = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
        frame.search:SetSize(250, 20) frame.search:SetPoint("TOPLEFT", 20, -48) frame.search:SetAutoFocus(false)
        frame.search:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
        frame.search:SetScript("OnTextChanged", function() page = 1 redraw() end)
        local hint = A.UI.Text(frame, "GameFontHighlightSmall", "Поиск по названию и тексту") hint:SetPoint("LEFT", frame.search, "RIGHT", 12, 0)
        local scroll = CreateFrame("ScrollFrame", "SirusQuestModernReadingScroll", frame, "UIPanelScrollFrameTemplate")
        scroll:SetPoint("TOPLEFT", 305, -80) scroll:SetPoint("BOTTOMRIGHT", -36, 52)
        local edit = CreateFrame("EditBox", nil, scroll)
        edit:SetMultiLine(true) edit:SetAutoFocus(false) edit:SetFontObject(ChatFontNormal)
        edit:SetWidth(370) edit:SetHeight(1) edit:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
        scroll:SetScrollChild(edit) frame.text = edit
        for i = 1, 8 do
            local row = A.UI.Button(frame, "", 270, function()
                selected = rows[i].entry
                if selected then frame.text:SetText(selected.title .. "\n\n" .. selected.body) frame.text:HighlightText(0, 0) end
            end, 30)
            row:SetPoint("TOPLEFT", 16, -80 - (i - 1) * 34)
            row.label:SetWidth(256) row.label:SetJustifyH("LEFT")
            rows[i] = row
        end
        local prev = A.UI.Button(frame, "<", 32, function() page = page - 1 redraw() end, 22) prev:SetPoint("BOTTOMLEFT", 16, 15)
        frame.page = A.UI.Text(frame, "GameFontHighlightSmall", "") frame.page:SetPoint("LEFT", prev, "RIGHT", 10, 0)
        local nextButton = A.UI.Button(frame, ">", 32, function() page = page + 1 redraw() end, 22) nextButton:SetPoint("BOTTOMLEFT", 100, 15)
        local remove = A.UI.Button(frame, "Удалить запись", 125, function()
            if not selected then return end
            for i, entry in ipairs(A.db.readingJournal) do if entry == selected then table.remove(A.db.readingJournal, i) break end end
            selected = nil frame.text:SetText("") redraw()
        end, 22) remove:SetPoint("BOTTOMRIGHT", -16, 15)
        local copy = A.UI.Text(frame, "GameFontHighlightSmall", "Выделите текст и нажмите Ctrl+C") copy:SetPoint("BOTTOMLEFT", 305, 20)
        if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "SirusQuestModernReadingJournal") end
    end
    redraw() frame:Show()
end
