local eventHandler
function CreateFrame()
    return { RegisterEvent = function() end, SetScript = function(_, _, fn) eventHandler = fn end }
end
SirusQuestModern = { db = { recordTexts = true, readingJournal = {} } }
dofile("ReadingJournal.lua")
local A = SirusQuestModern
A:RecordReading("Задание", "Название", "Текст")
A:RecordReading("Задание", "Название", "Текст")
assert(#A.db.readingJournal == 1)
A:RecordReading("Задание", "Название", "Другой текст")
assert(#A.db.readingJournal == 2 and A.db.readingJournal[1].body == "Другой текст")
A.db.recordTexts = false
A:RecordReading("Диалог", "NPC", "Не сохранять")
assert(#A.db.readingJournal == 2)
A.db.recordTexts = true
function UnitName() return "NPC" end
function GetGossipText() return "Привет" end
eventHandler(nil, "GOSSIP_SHOW")
assert(A.db.readingJournal[1].body == "Привет")
function ItemTextGetItem() return "Книга" end
function ItemTextGetText() return "Страница" end
function ItemTextGetPage() return 2 end
eventHandler(nil, "ITEM_TEXT_READY")
assert(A.db.readingJournal[1].title == "Книга — стр. 2")
function GetTitleText() return "Поручение" end
function GetQuestText() return "Описание" end
function GetObjectiveText() return "Цель задания" end
eventHandler(nil, "QUEST_DETAIL")
assert(A.db.readingJournal[1].body == "Описание\n\nЦель:\nЦель задания")
for i = 1, 205 do A:RecordReading("Книга", tostring(i), tostring(i)) end
assert(#A.db.readingJournal == 200 and A.db.readingJournal[1].title == "205")
print("reading journal: ok")
