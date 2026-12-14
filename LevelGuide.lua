-- One4All LevelGuide Module - Leveling guide with quests & routes per race/class
local addonName, addon = ...
addon.LevelGuide = addon.LevelGuide or {}
local LevelGuide = addon.LevelGuide

local db -- reference to addon.db.profile.levelGuide
local L = addon.GetLocaleString

-- Race constants
local RACES = {
    "Human", "Orc", "Dwarf", "NightElf", "Undead", "Tauren", "Gnome", "Troll",
    "BloodElf", "Draenei", "Goblin", "Worgen", "Pandaren", "Nightborne", "HighmountainTauren",
    "VoidElf", "LightforgedDraenei", "ZandalariTroll", "KulTiran", "DarkIronDwarf",
    "MagharOrc", "Mechagnome", "Dracthyr"
}

-- Class constants
local CLASSES = {
    "Warrior", "Paladin", "Hunter", "Rogue", "Priest", "DeathKnight", "Shaman", "Mage",
    "Warlock", "Monk", "Druid", "DemonHunter", "Evoker"
}

-- Simplified level guide data structure
-- In reality this would be much larger - this is a framework with examples
local LEVEL_GUIDE_DATA = {
    -- Alliance - Human
    ["Human"] = {
        [1] = {
            zone = "Northshire Valley",
            quests = {
                {id = 28757, name = "First Steps", coords = {50.1, 43.2}},
                {id = 28758, name = "The Boar Hunter", coords = {48.5, 44.8}},
                {id = 28759, name = "A Most Interesting Find", coords = {49.2, 42.1}},
            },
            route = {
                {zone = "Northshire Valley", x = 50.1, y = 43.2, note = "Start"},
                {zone = "Northshire Valley", x = 48.5, y = 44.8, note = "Kill boars"},
                {zone = "Northshire Valley", x = 49.2, y = 42.1, note = "Turn in"},
            }
        },
        [2] = {
            zone = "Northshire Valley",
            quests = {
                {id = 28760, name = "Wolves Across the Border", coords = {51.3, 45.7}},
                {id = 28761, name = "Enduring the Elements", coords = {52.8, 44.2}},
            },
            route = {
                {zone = "Northshire Valley", x = 51.3, y = 45.7, note = "Kill wolves"},
                {zone = "Northshire Valley", x = 52.8, y = 44.2, note = "Gather herbs"},
            }
        },
        [3] = {
            zone = "Northshire Valley -> Goldshire",
            quests = {
                {id = 28762, name = "The Stolen Tome", coords = {49.8, 41.5}},
                {id = 28763, name = "Speak with Gryan", coords = {42.4, 65.8}},
            },
            route = {
                {zone = "Northshire Valley", x = 49.8, y = 41.5, note = "Find tome"},
                {zone = "Elwynn Forest", x = 42.4, y = 65.8, note = "Travel to Goldshire"},
            }
        },
        [4] = {
            zone = "Goldshire",
            quests = {
                {id = 28764, name = "Gold Dust Exchange", coords = {41.8, 65.9}},
                {id = 28765, name = "A Fishy Peril", coords = {40.2, 77.4}},
            },
            route = {
                {zone = "Elwynn Forest", x = 41.8, y = 65.9, note = "Gold Dust Exchange"},
                {zone = "Elwynn Forest", x = 40.2, y = 77.4, note = "Kill murlocs"},
            }
        },
        [5] = {
            zone = "Goldshire -> Eastvale Logging Camp",
            quests = {
                {id = 28766, name = "Protect the Frontier", coords = {73.8, 58.1}},
                {id = 28767, name = "Bounty on Garrick", coords = {79.2, 68.9}},
            },
            route = {
                {zone = "Elwynn Forest", x = 73.8, y = 58.1, note = "Kill kobolds"},
                {zone = "Elwynn Forest", x = 79.2, y = 68.9, note = "Find Garrick"},
            }
        },
    },
    
    -- Horde - Orc
    ["Orc"] = {
        [1] = {
            zone = "Valley of Trials",
            quests = {
                {id = 25126, name = "Your Place In The World", coords = {43.3, 68.8}},
                {id = 25127, name = "Cutting Teeth", coords = {45.2, 63.4}},
            },
            route = {
                {zone = "Valley of Trials", x = 43.3, y = 68.8, note = "Start"},
                {zone = "Valley of Trials", x = 45.2, y = 63.4, note = "Kill boars"},
            }
        },
        [2] = {
            zone = "Valley of Trials",
            quests = {
                {id = 25128, name = "Sting of the Scorpid", coords = {40.1, 62.7}},
                {id = 25129, name = "Hana'zua", coords = {39.8, 58.2}},
            },
            route = {
                {zone = "Valley of Trials", x = 40.1, y = 62.7, note = "Kill scorpid"},
                {zone = "Valley of Trials", x = 39.8, y = 58.2, note = "Find Hana'zua"},
            }
        },
    },
    
    -- Death Knight (starts at level 8 in Acherus)
    ["DeathKnight"] = {
        [8] = {
            zone = "Acherus: The Ebon Hold",
            quests = {
                {id = 12593, name = "In Service Of The Lich King", coords = {48.9, 28.7}},
                {id = 12619, name = "The Emblazoned Runeblade", coords = {47.4, 31.2}},
            },
            route = {
                {zone = "Acherus", x = 48.9, y = 28.7, note = "Speak to Lich King"},
                {zone = "Acherus", x = 47.4, y = 31.2, note = "Get Runeblade"},
            }
        },
        [9] = {
            zone = "Acherus: The Ebon Hold",
            quests = {
                {id = 12842, name = "Runeforging: Preparation For Battle", coords = {47.5, 32.1}},
                {id = 12848, name = "The Endless Hunger", coords = {47.5, 32.1}},
            },
            route = {
                {zone = "Acherus", x = 47.5, y = 32.1, note = "Runeforge"},
                {zone = "Acherus", x = 47.5, y = 32.1, note = "Hunger quest"},
            }
        },
    },
}

-- Helper: Get player's race and class
local function GetPlayerRaceClass()
    local _, class = UnitClass("player")
    local _, race = UnitRace("player")
    return race, class
end

-- Get guide data for current race/class
local function GetGuideData()
    local race, class = GetPlayerRaceClass()
    local key = db.guideMode == "Class" and class or race
    return LEVEL_GUIDE_DATA[key] or {}
end

-- Get current level
local function GetCurrentLevel()
    return UnitLevel("player")
end

-- Get current guide entry
local function GetCurrentGuideEntry()
    local data = GetGuideData()
    local level = GetCurrentLevel()
    
    -- Find closest available level <= current level
    local availableLevels = {}
    for lvl, _ in pairs(data) do
        if lvl <= level then table.insert(availableLevels, lvl) end
    end
    table.sort(availableLevels)
    
    if #availableLevels > 0 then
        return data[availableLevels[#availableLevels]], availableLevels[#availableLevels]
    end
    return nil, 0
end

-- Get next guide entry
local function GetNextGuideEntry()
    local data = GetGuideData()
    local level = GetCurrentLevel()
    
    local availableLevels = {}
    for lvl, _ in pairs(data) do
        if lvl > level then table.insert(availableLevels, lvl) end
    end
    table.sort(availableLevels)
    
    if #availableLevels > 0 then
        return data[availableLevels[1]], availableLevels[1]
    end
    return nil, 0
end

-- Create main level guide frame
local levelGuideFrame
local guideFrames = {}

function LevelGuide:CreateMainFrame()
    if levelGuideFrame then return end
    
    levelGuideFrame = CreateFrame("Frame", "One4AllLevelGuideFrame", UIParent, "BasicFrameTemplateWithInset")
    levelGuideFrame:SetSize(600, 500)
    levelGuideFrame:SetPoint("CENTER")
    levelGuideFrame:SetMovable(true)
    levelGuideFrame:EnableMouse(true)
    levelGuideFrame:RegisterForDrag("LeftButton")
    levelGuideFrame:SetScript("OnDragStart", levelGuideFrame.StartMoving)
    levelGuideFrame:SetScript("OnDragStop", levelGuideFrame.StopMovingOrSizing)
    levelGuideFrame:Hide()
    levelGuideFrame.title = levelGuideFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    levelGuideFrame.title:SetPoint("TOP", 0, -8)
    levelGuideFrame.title:SetText("|cff00ff00One4All|r - " .. L["Level Guide"])
    levelGuideFrame.CloseButton:SetScript("OnClick", function() levelGuideFrame:Hide() end)
    
    -- Mode selector (Race/Class)
    local modeLabel = levelGuideFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    modeLabel:SetPoint("TOPLEFT", 15, -35)
    modeLabel:SetText(L["Guide Mode"] .. ":")
    
    local modeDropdown = CreateFrame("Frame", "LevelGuideModeDropdown", levelGuideFrame, "UIDropDownMenuTemplate")
    modeDropdown:SetPoint("TOPLEFT", modeLabel, "BOTTOMLEFT", -15, -5)
    UIDropDownMenu_SetWidth(modeDropdown, 150)
    
    local function InitializeModeDropdown(self, level)
        local info = UIDropDownMenu_CreateInfo()
        for _, mode in ipairs({"Race", "Class"}) do
            info.text = L[mode]
            info.value = mode
            info.func = function(button)
                db.guideMode = button.value
                UIDropDownMenu_SetSelectedValue(modeDropdown, button.value)
                LevelGuide:RefreshGuide()
            end
            info.checked = (db.guideMode == mode)
            UIDropDownMenu_AddButton(info)
        end
    end
    UIDropDownMenu_Initialize(modeDropdown, InitializeModeDropdown)
    UIDropDownMenu_SetSelectedValue(modeDropdown, db.guideMode or "Race")
    
    -- Current level display
    local levelText = levelGuideFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    levelText:SetPoint("TOPLEFT", 200, -35)
    levelGuideFrame.levelText = levelText
    
    -- Current zone display
    local zoneText = levelGuideFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    zoneText:SetPoint("TOPLEFT", 200, -60)
    levelGuideFrame.zoneText = zoneText
    
    -- Scroll frame for quest list
    local scrollFrame = CreateFrame("ScrollFrame", nil, levelGuideFrame, "UIPanelScrollFrameTemplate")
    scrollFrame:SetPoint("TOPLEFT", 15, -90)
    scrollFrame:SetPoint("BOTTOMRIGHT", -28, 40)
    
    local scrollChild = CreateFrame("Frame")
    scrollChild:SetSize(1, 1)
    scrollFrame:SetScrollChild(scrollChild)
    levelGuideFrame.scrollChild = scrollChild
    levelGuideFrame.scrollFrame = scrollFrame
    
    -- Action buttons
    local showRouteBtn = CreateFrame("Button", nil, levelGuideFrame, "UIPanelButtonTemplate")
    showRouteBtn:SetPoint("BOTTOMLEFT", 15, 15)
    showRouteBtn:SetSize(130, 25)
    showRouteBtn:SetText(L["Show Route on Map"])
    showRouteBtn:SetScript("OnClick", function()
        LevelGuide:ToggleRouteDisplay()
    end)
    
    local nextLevelBtn = CreateFrame("Button", nil, levelGuideFrame, "UIPanelButtonTemplate")
    nextLevelBtn:SetPoint("LEFT", showRouteBtn, "RIGHT", 10, 0)
    nextLevelBtn:SetSize(130, 25)
    nextLevelBtn:SetText(L["Next Level"])
    nextLevelBtn:SetScript("OnClick", function()
        LevelGuide:ShowNextLevel()
    end)
    
    local prevLevelBtn = CreateFrame("Button", nil, levelGuideFrame, "UIPanelButtonTemplate")
    prevLevelBtn:SetPoint("LEFT", nextLevelBtn, "RIGHT", 10, 0)
    prevLevelBtn:SetSize(130, 25)
    prevLevelBtn:SetText(L["Previous Level"])
    prevLevelBtn:SetScript("OnClick", function()
        LevelGuide:ShowPrevLevel()
    end)
    
    -- Register with MoveMode
    if addon.MoveMode then
        addon.MoveMode:RegisterFrame(levelGuideFrame, L["Level Guide"], "Tools", "CENTER", UIParent, "CENTER", 0, 0)
    end
    
    tinsert(UISpecialFrames, "One4AllLevelGuideFrame")
end

-- Refresh guide display
function LevelGuide:RefreshGuide()
    if not levelGuideFrame or not levelGuideFrame:IsShown() then return end
    
    local race, class = GetPlayerRaceClass()
    local level = GetCurrentLevel()
    local guideData = GetGuideData()
    
    -- Update header
    levelGuideFrame.levelText:SetText(string.format("|cffffffff%s|r %s |cffffffff%d|r", L[db.guideMode], L[db.guideMode == "Race" and race or class], level))
    
    local currentEntry, currentLevel = GetCurrentGuideEntry()
    if currentEntry then
        levelGuideFrame.zoneText:SetText("|cff00ff00" .. L["Current Zone"] .. ":|r " .. currentEntry.zone)
    else
        levelGuideFrame.zoneText:SetText("|cffff0000" .. L["No guide data for this level"] .. "|r")
    end
    
    -- Clear existing quest frames
    for _, frame in ipairs(guideFrames) do
        frame:Hide()
        frame:SetParent(nil)
    end
    wipe(guideFrames)
    
    if not currentEntry then return end
    
    local scrollChild = levelGuideFrame.scrollChild
    local y = -10
    
    -- Quest list header
    local questHeader = scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    questHeader:SetPoint("TOPLEFT", 10, y)
    questHeader:SetText(string.format("%s (%s %d)", L["Available Quests"], L["Level"], currentLevel))
    y = y - 30
    
    -- Quest entries
    for i, quest in ipairs(currentEntry.quests) do
        local row = CreateFrame("Frame", nil, scrollChild)
        row:SetPoint("TOPLEFT", 10, y)
        row:SetPoint("TOPRIGHT", -10, y)
        row:SetHeight(50)
        
        -- Background
        row.bg = row:CreateTexture(nil, "BACKGROUND")
        row.bg:SetAllPoints()
        row.bg:SetColorTexture(0.1, 0.1, 0.1, i % 2 == 0 and 0.5 or 0.3)
        
        -- Quest name
        local nameText = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        nameText:SetPoint("TOPLEFT", 10, -5)
        nameText:SetText(string.format("|cffffffff%d. %s|r", i, quest.name))
        
        -- Coordinates
        local coordText = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        coordText:SetPoint("TOPLEFT", 10, -22)
        coordText:SetText(string.format("|cff88ccffZone:|r %s |cff88ccffCoords:|r %.1f, %.1f", currentEntry.zone, quest.coords[1], quest.coords[2]))
        
        -- Waypoint button
        local waypointBtn = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
        waypointBtn:SetPoint("TOPRIGHT", -10, -5)
        waypointBtn:SetSize(100, 22)
        waypointBtn:SetText(L["Set Waypoint"])
        waypointBtn:SetScript("OnClick", function()
            C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(currentEntry.zoneMapID or 1, quest.coords[1]/100, quest.coords[2]/100))
            C_SuperTrack.SetSuperTrackedUserWaypoint(true)
            print("|cff00ff00One4All|r " .. L["Waypoint set to"] .. " " .. quest.name)
        end)
        
        y = y - 55
    end
    
    -- Route info
    y = y - 10
    local routeHeader = scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    routeHeader:SetPoint("TOPLEFT", 10, y)
    routeHeader:SetText(L["Suggested Route"])
    y = y - 30
    
    for i, point in ipairs(currentEntry.route) do
        local routeText = scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        routeText:SetPoint("TOPLEFT", 10, y)
        routeText:SetWidth(520)
        routeText:SetJustifyH("LEFT")
        routeText:SetText(string.format("%d. %s - %.1f, %.1f |cffaaaaaa(%s)|r", i, point.zone, point.x, point.y, point.note))
        y = y - 20
    end
    
    scrollChild:SetHeight(math.max(1, math.abs(y) + 20))
end

-- Toggle main frame
function LevelGuide:Toggle()
    if not levelGuideFrame then
        self:CreateMainFrame()
    end
    
    if levelGuideFrame:IsShown() then
        levelGuideFrame:Hide()
    else
        levelGuideFrame:Show()
        self:RefreshGuide()
    end
end

-- Show next level
function LevelGuide:ShowNextLevel()
    local nextEntry, nextLevel = GetNextGuideEntry()
    if nextEntry then
        print(string.format("|cff00ff00One4All|r %s %d: %s", L["Next level guide"], nextLevel, nextEntry.zone))
    else
        print("|cffff0000One4All|r " .. L["No guide data for higher levels"])
    end
end

-- Show previous level
function LevelGuide:ShowPrevLevel()
    local data = GetGuideData()
    local level = GetCurrentLevel()
    local availableLevels = {}
    for lvl, _ in pairs(data) do
        if lvl < level then table.insert(availableLevels, lvl) end
    end
    table.sort(availableLevels, function(a,b) return a > b end)
    
    if #availableLevels > 0 then
        local prevEntry = data[availableLevels[1]]
        print(string.format("|cff00ff00One4All|r %s %d: %s", L["Previous level guide"], availableLevels[1], prevEntry.zone))
    else
        print("|cffff0000One4All|r " .. L["No guide data for lower levels"])
    end
end

-- Map pins for route
local routePins = {}
local routeLines = {}

function LevelGuide:UpdateMapPins()
    for _, pin in pairs(routePins) do
        if pin.Remove then pin:Remove() end
    end
    wipe(routePins)
    
    for _, line in pairs(routeLines) do
        if line.Hide then line:Hide() end
    end
    wipe(routeLines)
    
    if not WorldMapFrame:IsShown() or not db.showMapRoute then return end
    
    local currentEntry = GetCurrentGuideEntry()
    if not currentEntry then return end
    
    -- Create pins for route points
    for i, point in ipairs(currentEntry.route) do
        local pin = WorldMapFrame:AcquirePin("One4AllLevelGuidePin", point)
        if pin then table.insert(routePins, pin) end
    end
    
    -- Draw lines between points
    for i = 1, #currentEntry.route - 1 do
        local line = WorldMapFrame:AcquirePin("One4AllLevelGuideRouteLine", currentEntry.route[i], currentEntry.route[i+1])
        if line then table.insert(routeLines, line) end
    end
end

-- Toggle route display
function LevelGuide:ToggleRouteDisplay()
    db.showMapRoute = not db.showMapRoute
    if db.showMapRoute then
        self:UpdateMapPins()
        print("|cff00ff00One4All|r " .. L["Route displayed on map"])
    else
        for _, pin in pairs(routePins) do if pin.Remove then pin:Remove() end end
        for _, line in pairs(routeLines) do if line.Hide then line:Hide() end end
        wipe(routePins)
        wipe(routeLines)
        print("|cff00ff00One4All|r " .. L["Route hidden"])
    end
end

-- Slash commands
function LevelGuide:RegisterSlashCommands()
    SLASH_ONE4ALL_LEVEL1 = "/one4alllevel"
    SLASH_ONE4ALL_LEVEL2 = "/14level"
    SlashCmdList["ONE4ALL_LEVEL"] = function(msg)
        msg = msg:lower()
        if msg == "show" then
            LevelGuide:Toggle()
        elseif msg == "next" then
            LevelGuide:ShowNextLevel()
        elseif msg == "prev" then
            LevelGuide:ShowPrevLevel()
        elseif msg == "route" then
            LevelGuide:ToggleRouteDisplay()
        else
            LevelGuide:Toggle()
        end
    end
end

-- Enable/Disable module
function LevelGuide:Enable()
    db = addon.db.profile.levelGuide
    
    for k, v in pairs({
        enabled = true,
        guideMode = "Race", -- "Race" or "Class"
        showMapRoute = true,
    }) do
        if db[k] == nil then
            db[k] = v
        end
    end
    
    self:RegisterSlashCommands()
    
    -- Update on level up
    addon:RegisterEvent("PLAYER_LEVEL_UP", function(_, newLevel)
        if levelGuideFrame and levelGuideFrame:IsShown() then
            LevelGuide:RefreshGuide()
        end
        print(string.format("|cff00ff00One4All|r " .. L["Level up! New guide available for level %d"], newLevel))
    end)
    
    -- Update on zone change
    addon:RegisterEvent("ZONE_CHANGED_NEW_AREA", function()
        if levelGuideFrame and levelGuideFrame:IsShown() then
            LevelGuide:RefreshGuide()
        end
        LevelGuide:UpdateMapPins()
    end)
    
    -- Map show/hide
    if WorldMapFrame then
        WorldMapFrame:HookScript("OnShow", function()
            LevelGuide:UpdateMapPins()
        end)
    end
    
    print("|cff00ff00One4All|r LevelGuide module enabled.")
end

function LevelGuide:Disable()
    addon:UnregisterEvent("PLAYER_LEVEL_UP")
    addon:UnregisterEvent("ZONE_CHANGED_NEW_AREA")
    
    if levelGuideFrame then
        levelGuideFrame:Hide()
    end
    
    print("|cff00ff00One4All|r LevelGuide module disabled.")
end

function LevelGuide:IsEnabled()
    return addon.db.profile.enabled and db and db.enabled
end

function LevelGuide:GetOption(key)
    return db[key]
end

function LevelGuide:SetOption(key, value)
    db[key] = value
    if key == "guideMode" and levelGuideFrame then
        LevelGuide:RefreshGuide()
    elseif key == "showMapRoute" then
        LevelGuide:ToggleRouteDisplay()
    end
end

-- Initialize
addon:RegisterEvent("PLAYER_LOGIN", function()
    if LevelGuide.Enable then
        LevelGuide:Enable()
    end
end)