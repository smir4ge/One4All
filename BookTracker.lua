-- One4All BookTracker Module - Tracks book locations, marks found, shows routes
local addonName, addon = ...
addon.BookTracker = addon.BookTracker or {}
local BookTracker = addon.BookTracker

local db -- reference to addon.db.profile.bookTracker
local L = addon.GetLocaleString

-- Book database for WoW Classic/Forever
local BOOK_DATABASE = {
    -- Eastern Kingdoms
    {
        id = 1,
        name = "The Sunwell - A History",
        zone = "Silvermoon City",
        subzone = "Sunfury Spire",
        coords = {54.2, 71.8},
        description = "In der Bibliothek des Sunfury Spire, oberes Stockwerk",
        faction = "Horde",
        itemId = 24471,
        category = "Lore",
    },
    {
        id = 2,
        name = "The Seven Kingdoms",
        zone = "Stormwind City",
        subzone = "Stormwind Library",
        coords = {42.6, 73.4},
        description = "In der Stormwind Library, linkes Regal im Hauptraum",
        faction = "Alliance",
        itemId = 24472,
        category = "Lore",
    },
    {
        id = 3,
        name = "The Dark Portal and Beyond",
        zone = "Blasted Lands",
        subzone = "Nethergarde Keep",
        coords = {61.8, 21.4},
        description = "Auf dem Schreibtisch im Hauptgebäude von Nethergarde Keep",
        faction = "Both",
        itemId = 24473,
        category = "History",
    },
    {
        id = 4,
        name = "Beyond the Dark Portal",
        zone = "Swamp of Sorrows",
        subzone = "Stonard",
        coords = {45.2, 54.8},
        description = "Im Hauptgebäude von Stonard, auf einem Tisch links vom Eingang",
        faction = "Horde",
        itemId = 24474,
        category = "History",
    },
    {
        id = 5,
        name = "The War of the Ancients",
        zone = "Darnassus",
        subzone = "Temple of the Moon",
        coords = {38.6, 80.2},
        description = "Im Tempel des Mondes, oberes Stockwerk, linkes Bücherregal",
        faction = "Alliance",
        itemId = 24475,
        category = "Lore",
    },
    {
        id = 6,
        name = "The Sundering of the World",
        zone = "Orgrimmar",
        subzone = "Valley of Wisdom",
        coords = {38.4, 85.6},
        description = "Im Valley of Wisdom, bei den Schamanen-Trainern, auf einem Kasten",
        faction = "Horde",
        itemId = 24476,
        category = "Lore",
    },
    {
        id = 7,
        name = "The Rise of the Horde",
        zone = "Thunder Bluff",
        subzone = "Elder Rise",
        coords = {73.2, 28.4},
        description = "Auf dem Elder Rise, im Zelt des Ältesten, auf einem Tisch",
        faction = "Horde",
        itemId = 24477,
        category = "History",
    },
    {
        id = 8,
        name = "The Last Guardian",
        zone = "Karazhan",
        subzone = "The Library",
        coords = {42.1, 58.3},
        description = "In der Bibliothek von Karazhan, mittleres Regal, benötigt Zugang zu Karazhan",
        faction = "Both",
        itemId = 24478,
        category = "Lore",
    },
    {
        id = 9,
        name = "The Charge of the Dragonflights",
        zone = "Wyrmrest Temple",
        subzone = "The Library",
        coords = {58.4, 54.2},
        description = "In der Bibliothek des Wyrmrest Tempels, oberes Stockwerk",
        faction = "Both",
        itemId = 24479,
        category = "Lore",
    },
    {
        id = 10,
        name = "The World Tree and the Emerald Dream",
        zone = "Moonglade",
        subzone = "Nighthaven",
        coords = {52.4, 40.6},
        description = "In Nighthaven, bei den Druiden-Trainern, auf einem Steintisch",
        faction = "Both",
        itemId = 24480,
        category = "Nature",
    },
    -- Dungeon/Raid Books
    {
        id = 11,
        name = "The Fall of the Lich King",
        zone = "Icecrown Citadel",
        subzone = "The Frozen Throne",
        coords = {49.8, 52.1},
        description = "Auf dem Frozen Throne, nach dem Lich King Encounter",
        faction = "Both",
        itemId = 24481,
        category = "Lore",
    },
    {
        id = 12,
        name = "The Old Gods and the Ordering of Azeroth",
        zone = "Ulduar",
        subzone = "The Archive",
        coords = {45.2, 38.7},
        description = "In den Archiven von Ulduar, hinter dem Assembly of Iron",
        faction = "Both",
        itemId = 24482,
        category = "Lore",
    },
    {
        id = 13,
        name = "The Titans and the Shaping of the World",
        zone = "Halls of Stone",
        subzone = "The Tribunal of Ages",
        coords = {58.4, 62.3},
        description = "Im Tribunal of Ages, nach dem Event, auf dem Podest",
        faction = "Both",
        itemId = 24483,
        category = "Lore",
    },
    {
        id = 14,
        name = "The War of the Shifting Sands",
        zone = "Ahn'Qiraj",
        subzone = "The Hive",
        coords = {34.2, 45.8},
        description = "In den Tunneln von Ahn'Qiraj, bei den Qiraji-Schreinen",
        faction = "Both",
        itemId = 24484,
        category = "History",
    },
    -- Profession Books
    {
        id = 15,
        name = "Expert Cooking",
        zone = "Desolace",
        subzone = "Shadowprey Village",
        coords = {25.6, 70.2},
        description = "Bei der Koch-Trainerin in Shadowprey Village",
        faction = "Horde",
        itemId = 21219,
        category = "Profession",
    },
    {
        id = 16,
        name = "Expert Cooking",
        zone = "The Barrens",
        subzone = "Ratchet",
        coords = {62.4, 37.8},
        description = "Bei der Koch-Trainerin in Ratchet, am Kai",
        faction = "Both",
        itemId = 21219,
        category = "Profession",
    },
    {
        id = 17,
        name = "The Art of the Blacksmith",
        zone = "Stranglethorn Vale",
        subzone = "Booty Bay",
        coords = {27.6, 77.2},
        description = "Bei dem Schmiedekunst-Trainer in Booty Bay, oberer Bereich",
        faction = "Both",
        itemId = 12705,
        category = "Profession",
    },
    -- Class Books
    {
        id = 18,
        name = "The Light and How to Swing It",
        zone = "Ironforge",
        subzone = "The Mystic Ward",
        coords = {24.8, 8.4},
        description = "Im Mystic Ward, bei den Paladin-Trainern, auf einem Podest",
        faction = "Alliance",
        itemId = 24485,
        category = "Class",
    },
    {
        id = 19,
        name = "Shadow Magic and You",
        zone = "Undercity",
        subzone = "The Magic Quarter",
        coords = {85.2, 15.6},
        description = "Im Magic Quarter, bei den Priester-Trainern, in einer Nische",
        faction = "Horde",
        itemId = 24486,
        category = "Class",
    },
    {
        id = 20,
        name = "The Way of the Monk",
        zone = "Kun-Lai Summit",
        subzone = "Temple of the White Tiger",
        coords = {67.4, 53.2},
        description = "Im Temple of the White Tiger, bei Meister Boom Boom",
        faction = "Both",
        itemId = 24487,
        category = "Class",
    },
    -- Hidden/Rare Books
    {
        id = 21,
        name = "The Diary of High General Abbendis",
        zone = "Eastern Plaguelands",
        subzone = "Light's Hope Chapel",
        coords = {75.6, 52.4},
        description = "In Light's Hope Chapel, im Hauptgebäude, zweites Stockwerk, in einer Truhe",
        faction = "Both",
        itemId = 24488,
        category = "Rare",
    },
    {
        id = 22,
        name = "The Lost Pages of the Kaldorei",
        zone = "Darkshore",
        subzone = "Ruins of Mathystra",
        coords = {42.8, 38.2},
        description = "In den Ruinen von Mathystra, unter einem umgefallenen Mondstein",
        faction = "Alliance",
        itemId = 24489,
        category = "Rare",
    },
    {
        id = 23,
        name = "The Chronicles of the Darkspear",
        zone = "Durotar",
        subzone = "Sen'jin Village",
        coords = {55.4, 75.2},
        description = "In Sen'jin Village, in der Hütte von Meister Gadrin, unter dem Bett",
        faction = "Horde",
        itemId = 24490,
        category = "Rare",
    },
    {
        id = 24,
        name = "The Journal of Medivh",
        zone = "Deadwind Pass",
        subzone = "Karazhan - Master's Terrace",
        coords = {47.2, 74.8},
        description = "Auf dem Master's Terrace in Karazhan, auf dem Schreibtisch",
        faction = "Both",
        itemId = 24491,
        category = "Rare",
    },
    {
        id = 25,
        name = "The Prophecy of the Void",
        zone = "The Veiled Sea",
        subzone = "Isle of Quel'Danas",
        coords = {48.6, 38.4},
        description = "Auf der Isle of Quel'Danas, im Sunwell Plateau Bereich, nach Kil'jaeden",
        faction = "Both",
        itemId = 24492,
        category = "Rare",
    },
}

-- Categories for filtering
local CATEGORIES = {
    "All",
    "Lore",
    "History",
    "Nature",
    "Profession",
    "Class",
    "Rare",
}

-- Internal state
local bookFrames = {}
local selectedCategory = "All"
local bookTrackerFrame = nil
local mapPins = {}
local minimapPins = {}
local routeLines = {}

-- Check if book is found (by item in bags/bank or achievement)
local function IsBookFound(book)
    -- Check bags
    if C_Item.GetItemCount(book.itemId, true, false, true) > 0 then
        return true
    end
    
    -- Check if we have a custom found flag
    if db.foundBooks and db.foundBooks[book.id] then
        return true
    end
    
    return false
end

-- Toggle book found status
local function ToggleBookFound(book)
    if not db.foundBooks then db.foundBooks = {} end
    db.foundBooks[book.id] = not db.foundBooks[book.id]
    BookTracker:RefreshBookList()
    BookTracker:UpdateMapPins()
end

-- Get books filtered by category
local function GetFilteredBooks()
    local filtered = {}
    for _, book in ipairs(BOOK_DATABASE) do
        if selectedCategory == "All" or book.category == selectedCategory then
            table.insert(filtered, book)
        end
    end
    return filtered
end

-- Create book list UI
function BookTracker:CreateBookListUI(parent)
    if parent.bookListCreated then return end
    
    -- Category filter dropdown
    local catLabel = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    catLabel:SetPoint("TOPLEFT", 10, -10)
    catLabel:SetText(L["Category"] .. ":")
    
    local dropdown = CreateFrame("Frame", "BookTrackerCategoryDropdown", parent, "UIDropDownMenuTemplate")
    dropdown:SetPoint("TOPLEFT", catLabel, "BOTTOMLEFT", -15, -5)
    UIDropDownMenu_SetWidth(dropdown, 180)
    
    local function InitializeDropdown(self, level)
        local info = UIDropDownMenu_CreateInfo()
        for _, cat in ipairs(CATEGORIES) do
            info.text = L[cat] or cat
            info.value = cat
            info.func = function(button)
                selectedCategory = button.value
                UIDropDownMenu_SetSelectedValue(dropdown, button.value)
                BookTracker:RefreshBookList()
            end
            info.checked = (selectedCategory == cat)
            UIDropDownMenu_AddButton(info)
        end
    end
    
    UIDropDownMenu_Initialize(dropdown, InitializeDropdown)
    UIDropDownMenu_SetSelectedValue(dropdown, selectedCategory)
    
    -- Scroll frame for book list
    local scrollFrame = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
    scrollFrame:SetPoint("TOPLEFT", dropdown, "BOTTOMLEFT", 15, -10)
    scrollFrame:SetPoint("BOTTOMRIGHT", -28, 10)
    
    local scrollChild = CreateFrame("Frame")
    scrollChild:SetSize(1, 1)
    scrollFrame:SetScrollChild(scrollChild)
    parent.scrollChild = scrollChild
    parent.scrollFrame = scrollFrame
    
    -- Action buttons
    local y = -10
    local markAllBtn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    markAllBtn:SetPoint("BOTTOMLEFT", 10, 10)
    markAllBtn:SetSize(120, 25)
    markAllBtn:SetText(L["Mark All Found"])
    markAllBtn:SetScript("OnClick", function()
        for _, book in ipairs(BOOK_DATABASE) do
            if not db.foundBooks then db.foundBooks = {} end
            db.foundBooks[book.id] = true
        end
        BookTracker:RefreshBookList()
    end)
    
    local clearAllBtn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    clearAllBtn:SetPoint("LEFT", markAllBtn, "RIGHT", 10, 0)
    clearAllBtn:SetSize(120, 25)
    clearAllBtn:SetText(L["Clear All"])
    clearAllBtn:SetScript("OnClick", function()
        if db.foundBooks then wipe(db.foundBooks) end
        BookTracker:RefreshBookList()
    end)
    
    local showRouteBtn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    showRouteBtn:SetPoint("LEFT", clearAllBtn, "RIGHT", 10, 0)
    showRouteBtn:SetSize(140, 25)
    showRouteBtn:SetText(L["Show Route on Map"])
    showRouteBtn:SetScript("OnClick", function()
        BookTracker:ToggleRouteDisplay()
    end)
    
    parent.bookListCreated = true
end

-- Refresh book list display
function BookTracker:RefreshBookList()
    if not bookTrackerFrame or not bookTrackerFrame.scrollChild then return end
    
    local scrollChild = bookTrackerFrame.scrollChild
    
    -- Clear existing
    for _, child in ipairs({scrollChild:GetChildren()}) do
        child:Hide()
        child:SetParent(nil)
    end
    
    local books = GetFilteredBooks()
    local y = -5
    
    for i, book in ipairs(books) do
        local found = IsBookFound(book)
        
        local row = CreateFrame("Frame", nil, scrollChild)
        row:SetPoint("TOPLEFT", 5, y)
        row:SetPoint("TOPRIGHT", -5, y)
        row:SetHeight(40)
        
        -- Background
        row.bg = row:CreateTexture(nil, "BACKGROUND")
        row.bg:SetAllPoints()
        row.bg:SetColorTexture(0.1, 0.1, 0.1, i % 2 == 0 and 0.5 or 0.3)
        
        -- Checkbox
        local cb = CreateFrame("CheckButton", nil, row, "InterfaceOptionsCheckButtonTemplate")
        cb:SetPoint("LEFT", 5, 0)
        cb:SetSize(24, 24)
        cb:SetChecked(found)
        cb.bookId = book.id
        cb:SetScript("OnClick", function(self)
            ToggleBookFound(book)
        end)
        
        -- Book name
        local nameText = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        nameText:SetPoint("LEFT", cb, "RIGHT", 5, 8)
        nameText:SetText(found and "|cff888888" .. book.name .. "|r" or "|cffffffff" .. book.name .. "|r")
        if found then
            nameText:SetFont(nameText:GetFont(), 12, "OUTLINE")
        end
        
        -- Category
        local catText = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        catText:SetPoint("LEFT", cb, "RIGHT", 5, -8)
        catText:SetText("|cffaaaaaa[" .. (L[book.category] or book.category) .. "]|r")
        
        -- Zone/Location
        local locText = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        locText:SetPoint("RIGHT", -5, 0)
        locText:SetWidth(200)
        locText:SetJustifyH("RIGHT")
        locText:SetText("|cff88ccff" .. book.zone .. "|r\n|cffaaaaaa" .. book.description .. "|r")
        
        -- Strikethrough line for found
        if found then
            local strike = row:CreateTexture(nil, "OVERLAY")
            strike:SetHeight(2)
            strike:SetPoint("LEFT", nameText, "LEFT", -2, 0)
            strike:SetPoint("RIGHT", nameText, "RIGHT", 2, 0)
            strike:SetColorTexture(1, 0, 0, 0.8)
        end
        
        y = y - 42
    end
    
    scrollChild:SetHeight(math.max(1, math.abs(y) + 10))
    
    -- Update summary
    local total = #BOOK_DATABASE
    local found = 0
    for _, book in ipairs(BOOK_DATABASE) do
        if IsBookFound(book) then found = found + 1 end
    end
    
    if bookTrackerFrame.summaryText then
        bookTrackerFrame.summaryText:SetText(string.format(L["Books Found"] .. ": %d / %d", found, total))
    end
end

-- Create main book tracker frame
function BookTracker:CreateMainFrame()
    if bookTrackerFrame then return end
    
    bookTrackerFrame = CreateFrame("Frame", "One4AllBookTrackerFrame", UIParent, "BasicFrameTemplateWithInset")
    bookTrackerFrame:SetSize(600, 500)
    bookTrackerFrame:SetPoint("CENTER")
    bookTrackerFrame:SetMovable(true)
    bookTrackerFrame:EnableMouse(true)
    bookTrackerFrame:RegisterForDrag("LeftButton")
    bookTrackerFrame:SetScript("OnDragStart", bookTrackerFrame.StartMoving)
    bookTrackerFrame:SetScript("OnDragStop", bookTrackerFrame.StopMovingOrSizing)
    bookTrackerFrame:Hide()
    bookTrackerFrame.title = bookTrackerFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    bookTrackerFrame.title:SetPoint("TOP", 0, -8)
    bookTrackerFrame.title:SetText("|cff00ff00One4All|r - " .. L["Book Tracker"])
    bookTrackerFrame.CloseButton:SetScript("OnClick", function() bookTrackerFrame:Hide() end)
    
    -- Summary text
    bookTrackerFrame.summaryText = bookTrackerFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    bookTrackerFrame.summaryText:SetPoint("TOPLEFT", 10, -10)
    bookTrackerFrame.summaryText:SetText("")
    
    -- Create book list UI
    self:CreateBookListUI(bookTrackerFrame)
    self:RefreshBookList()
    
    -- Register with MoveMode
    if addon.MoveMode then
        addon.MoveMode:RegisterFrame(bookTrackerFrame, L["Book Tracker"], "Tools", "CENTER", UIParent, "CENTER", 0, 0)
    end
    
    tinsert(UISpecialFrames, "One4AllBookTrackerFrame")
end

-- Toggle main frame
function BookTracker:Toggle()
    if not bookTrackerFrame then
        self:CreateMainFrame()
    end
    
    if bookTrackerFrame:IsShown() then
        bookTrackerFrame:Hide()
    else
        bookTrackerFrame:Show()
        self:RefreshBookList()
    end
end

-- Map pins for remaining books
function BookTracker:UpdateMapPins()
    -- Remove old pins
    for _, pin in pairs(mapPins) do
        if pin.Remove then pin:Remove() end
    end
    wipe(mapPins)
    
    if not WorldMapFrame:IsShown() or not db.showMapPins then return end
    
    for _, book in ipairs(BOOK_DATABASE) do
        if not IsBookFound(book) then
            -- Create map pin
            local pin = WorldMapFrame:AcquirePin("One4AllBookPin", book)
            if pin then
                table.insert(mapPins, pin)
            end
        end
    end
end

-- Minimap pins
function BookTracker:UpdateMinimapPins()
    -- Remove old pins
    for _, pin in pairs(minimapPins) do
        if pin.Hide then pin:Hide() end
    end
    wipe(minimapPins)
    
    if not db.showMinimapPins then return end
    
    local playerZone = GetZoneText()
    for _, book in ipairs(BOOK_DATABASE) do
        if not IsBookFound(book) and book.zone == playerZone then
            -- Create minimap pin
            local pin = Minimap:AcquirePin("One4AllBookMinimapPin", book)
            if pin then
                table.insert(minimapPins, pin)
            end
        end
    end
end

-- Route calculation and display
function BookTracker:CalculateRoute()
    local remaining = {}
    for _, book in ipairs(BOOK_DATABASE) do
        if not IsBookFound(book) then
            table.insert(remaining, book)
        end
    end
    
    if #remaining == 0 then return {} end
    
    -- Simple nearest-neighbor routing
    local route = {}
    local currentZone = GetZoneText()
    local currentCoords = {x = 0.5, y = 0.5} -- Player position would be better
    
    -- Find closest book to start
    local startIdx = 1
    local minDist = math.huge
    for i, book in ipairs(remaining) do
        if book.zone == currentZone then
            startIdx = i
            break
        end
    end
    
    -- Simple zone-based ordering
    table.sort(remaining, function(a, b)
        -- Prioritize current zone
        if a.zone == currentZone and b.zone ~= currentZone then return true end
        if b.zone == currentZone and a.zone ~= currentZone then return false end
        -- Then by category priority
        local catOrder = {Rare = 1, Class = 2, Profession = 3, Lore = 4, History = 5, Nature = 6}
        return (catOrder[a.category] or 99) < (catOrder[b.category] or 99)
    end)
    
    return remaining
end

-- Draw route on map
function BookTracker:DrawRouteOnMap(route)
    -- Remove old lines
    for _, line in pairs(routeLines) do
        if line.Hide then line:Hide() end
    end
    wipe(routeLines)
    
    if not WorldMapFrame:IsShown() or not db.showRoute then return end
    if #route < 2 then return end
    
    for i = 1, #route - 1 do
        local line = WorldMapFrame:AcquirePin("One4AllRouteLine", route[i], route[i+1])
        if line then
            table.insert(routeLines, line)
        end
    end
end

-- Toggle route display
function BookTracker:ToggleRouteDisplay()
    db.showRoute = not db.showRoute
    local route = self:CalculateRoute()
    if db.showRoute then
        self:DrawRouteOnMap(route)
        print("|cff00ff00One4All|r " .. L["Route displayed on map"])
    else
        for _, line in pairs(routeLines) do
            if line.Hide then line:Hide() end
        end
        wipe(routeLines)
        print("|cff00ff00One4All|r " .. L["Route hidden"])
    end
end

-- Slash commands
function BookTracker:RegisterSlashCommands()
    SLASH_ONE4ALL_BOOK1 = "/one4allbook"
    SLASH_ONE4ALL_BOOK2 = "/14book"
    SlashCmdList["ONE4ALL_BOOK"] = function(msg)
        msg = msg:lower()
        if msg == "show" then
            BookTracker:Toggle()
        elseif msg == "route" then
            BookTracker:ToggleRouteDisplay()
        else
            BookTracker:Toggle()
        end
    end
end

-- Enable/Disable module
function BookTracker:Enable()
    db = addon.db.profile.bookTracker
    
    for k, v in pairs({
        enabled = true,
        showMapPins = true,
        showMinimapPins = true,
        showRoute = false,
        foundBooks = {},
    }) do
        if db[k] == nil then
            db[k] = v
        end
    end
    
    self:RegisterSlashCommands()
    
    -- Hook map updates
    if WorldMapFrame then
        WorldMapFrame:HookScript("OnShow", function()
            BookTracker:UpdateMapPins()
        end)
    end
    
    -- Zone change updates
    addon:RegisterEvent("ZONE_CHANGED", function()
        BookTracker:UpdateMinimapPins()
        BookTracker:UpdateMapPins()
    end)
    addon:RegisterEvent("ZONE_CHANGED_NEW_AREA", function()
        BookTracker:UpdateMinimapPins()
        BookTracker:UpdateMapPins()
    end)
    
    -- Bag updates for auto-detection
    addon:RegisterEvent("BAG_UPDATE", function()
        if bookTrackerFrame and bookTrackerFrame:IsShown() then
            BookTracker:RefreshBookList()
        end
    end)
    
    print("|cff00ff00One4All|r BookTracker module enabled.")
end

function BookTracker:Disable()
    addon:UnregisterEvent("ZONE_CHANGED")
    addon:UnregisterEvent("ZONE_CHANGED_NEW_AREA")
    addon:UnregisterEvent("BAG_UPDATE")
    
    if bookTrackerFrame then
        bookTrackerFrame:Hide()
    end
    
    print("|cff00ff00One4All|r BookTracker module disabled.")
end

function BookTracker:IsEnabled()
    return addon.db.profile.enabled and db and db.enabled
end

function BookTracker:GetOption(key)
    return db[key]
end

function BookTracker:SetOption(key, value)
    db[key] = value
    if key == "showMapPins" then
        BookTracker:UpdateMapPins()
    elseif key == "showMinimapPins" then
        BookTracker:UpdateMinimapPins()
    elseif key == "showRoute" then
        if value then
            BookTracker:ToggleRouteDisplay()
        else
            BookTracker:ToggleRouteDisplay()
        end
    end
end

-- Initialize
addon:RegisterEvent("PLAYER_LOGIN", function()
    if BookTracker.Enable then
        BookTracker:Enable()
    end
end)