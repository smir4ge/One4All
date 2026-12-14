-- One4All Options Module - Tabbed Configuration UI
local addonName, addon = ...
addon.Options = addon.Options or {}
local Options = addon.Options
local L = addon.GetLocaleString

local db -- reference to addon.db.profile
local optionsFrame
local tabs = {}
local currentTab = "nameplates"

-- Tab definitions (now 11 tabs)
local tabData = {
    {
        id = "nameplates",
        name = L["Nameplates"],
        icon = "Interface\\Icons\\INV_Misc_Head_Dragon_01",
        create = function(parent) Options:CreateNameplatesTab(parent) end
    },
    {
        id = "castbars",
        name = L["Castbars"],
        icon = "Interface\\Icons\\Spell_Nature_Lightning",
        create = function(parent) Options:CreateCastbarsTab(parent) end
    },
    {
        id = "debuffs",
        name = L["Debuffs"],
        icon = "Interface\\Icons\\Spell_Shadow_ShadowWordPain",
        create = function(parent) Options:CreateDebuffsTab(parent) end
    },
    {
        id = "ahscanner",
        name = L["AH Scanner"],
        icon = "Interface\\Icons\\INV_Misc_Coin_01",
        create = function(parent) Options:CreateAHScannerTab(parent) end
    },
    {
        id = "movemode",
        name = L["MoveMode"],
        icon = "Interface\\Icons\\INV_Misc_GroupLooking",
        create = function(parent) Options:CreateMoveModeTab(parent) end
    },
    {
        id = "damagemeter",
        name = L["DamageMeter"],
        icon = "Interface\\Icons\\Ability_DualWield",
        create = function(parent) Options:CreateDamageMeterTab(parent) end
    },
    {
        id = "booktracker",
        name = L["BookTracker"],
        icon = "Interface\\Icons\\INV_Misc_Book_09",
        create = function(parent) Options:CreateBookTrackerTab(parent) end
    },
    {
        id = "levelguide",
        name = L["LevelGuide"],
        icon = "Interface\\Icons\\INV_Misc_Map_01",
        create = function(parent) Options:CreateLevelGuideTab(parent) end
    },
    {
        id = "aggro",
        name = L["Aggro Thresholds"],
        icon = "Interface\\Icons\\Spell_Fire_SoulBurn",
        create = function(parent) Options:CreateAggroTab(parent) end
    },
    {
        id = "general",
        name = L["General"],
        icon = "Interface\\Icons\\INV_Misc_Gear_01",
        create = function(parent) Options:CreateGeneralTab(parent) end
    },
    {
        id = "profiles",
        name = L["Profiles"],
        icon = "Interface\\Icons\\INV_Misc_GroupLooking",
        create = function(parent) Options:CreateProfilesTab(parent) end
    }
}

function Options:Initialize()
    db = addon.db.profile
    self:CreateMainFrame()
    self:RegisterSlashCommands()
end

function Options:CreateMainFrame()
    optionsFrame = CreateFrame("Frame", "One4AllOptionsFrame", UIParent, "BasicFrameTemplateWithInset")
    optionsFrame:SetSize(680, 520)
    optionsFrame:SetPoint("CENTER")
    optionsFrame:SetMovable(true)
    optionsFrame:EnableMouse(true)
    optionsFrame:RegisterForDrag("LeftButton")
    optionsFrame:SetScript("OnDragStart", optionsFrame.StartMoving)
    optionsFrame:SetScript("OnDragStop", optionsFrame.StopMovingOrSizing)
    optionsFrame:Hide()
    optionsFrame.title = optionsFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    optionsFrame.title:SetPoint("TOP", 0, -8)
    optionsFrame.title:SetText("|cff00ff00One4All|r - " .. L["Configuration"])
    
    -- Close button (already from BasicFrameTemplateWithInset)
    optionsFrame.CloseButton:SetScript("OnClick", function() optionsFrame:Hide() end)
    
    -- Tab buttons container
    local tabContainer = CreateFrame("Frame", nil, optionsFrame)
    tabContainer:SetPoint("TOPLEFT", 12, -36)
    tabContainer:SetSize(656, 32)
    optionsFrame.tabContainer = tabContainer
    
    -- Create tab buttons
    for i, tab in ipairs(tabData) do
        local btn = CreateFrame("Button", "One4AllTab"..i, tabContainer, "PanelTabButtonTemplate")
        btn:SetID(i)
        btn:SetText(tab.name)
        btn:SetPoint("LEFT", tabContainer, "LEFT", (i-1)*130, 0)
        PanelTabButtonTemplate_Resize(btn, 0)
        btn:SetScript("OnClick", function(self) Options:SelectTab(self:GetID()) end)
        tabs[i] = btn
    end
    
    -- Content area
    local content = CreateFrame("Frame", nil, optionsFrame)
    content:SetPoint("TOPLEFT", tabContainer, "BOTTOMLEFT", 0, -8)
    content:SetPoint("BOTTOMRIGHT", -12, 12)
    optionsFrame.content = content
    optionsFrame.contentFrames = {}
    
    -- Create content frames for each tab (lazy)
    for i, tab in ipairs(tabData) do
        local frame = CreateFrame("Frame", nil, content)
        frame:SetAllPoints()
        frame:Hide()
        optionsFrame.contentFrames[i] = frame
    end
    
    -- Select first tab
    self:SelectTab(1)
    
    -- Make it closable with Escape
    tinsert(UISpecialFrames, "One4AllOptionsFrame")
end

function Options:SelectTab(index)
    currentTab = tabData[index].id
    
    -- Update tab button states
    for i, btn in ipairs(tabs) do
        if i == index then
            btn:SetDisabledFontObject(GameFontHighlightSmall)
            btn:Disable()
            btn:GetFontString():SetTextColor(1, 1, 1)
        else
            btn:Enable()
            btn:GetFontString():SetTextColor(1, 0.82, 0)
        end
    end
    
    -- Show/hide content frames
    for i, frame in ipairs(optionsFrame.contentFrames) do
        if i == index then
            frame:Show()
            -- Lazy create content
            if not frame.initialized then
                tabData[i].create(frame)
                frame.initialized = true
            end
        else
            frame:Hide()
        end
    end
end

function Options:Open()
    if not optionsFrame then
        self:Initialize()
    end
    optionsFrame:Show()
    self:RefreshAllTabs()
end

function Options:Close()
    if optionsFrame then
        optionsFrame:Hide()
    end
end

function Options:Toggle()
    if optionsFrame and optionsFrame:IsShown() then
        self:Close()
    else
        self:Open()
    end
end

function Options:RefreshAllTabs()
    if not optionsFrame then return end
    for i, frame in ipairs(optionsFrame.contentFrames) do
        if frame.initialized and frame.Refresh then
            frame:Refresh()
        end
    end
end

-- ============================================
-- TAB 1: NAMENSPLAKETTEN
-- ============================================
function Options:CreateNameplatesTab(parent)
    local y = -10
    
    -- Header
    local header = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    header:SetPoint("TOPLEFT", 10, y)
    header:SetText(L["Nameplates"])
    y = y - 30
    
    -- Section: Anzeige
    y = self:CreateSectionHeader(parent, L["Display"], 10, y)
    y = y - 10
    
    -- Checkbox: Aggro %
    y = self:CreateCheckbox(parent, 
        "showAggroPercent", 
        L["Show Aggro Percent"],
        L["Show Aggro Percent Tooltip"],
        20, y,
        function(val) db.nameplates.showAggroPercent = val; addon.Nameplates:UpdateAllNameplates() end
    )
    y = y - 30
    
    -- Checkbox: Health Numbers
    y = self:CreateCheckbox(parent,
        "showHealthNumbers",
        L["Show Health Numbers"],
        L["Show Health Numbers Tooltip"],
        20, y,
        function(val) db.nameplates.showHealthNumbers = val; addon.Nameplates:UpdateAllNameplates() end
    )
    y = y - 30
    
    -- Checkbox: Health Percent
    y = self:CreateCheckbox(parent,
        "showHealthPercent",
        L["Show Health Percent"],
        L["Show Health Percent Tooltip"],
        20, y,
        function(val) db.nameplates.showHealthPercent = val; addon.Nameplates:UpdateAllNameplates() end
    )
    y = y - 30
    
    -- Checkbox: Stack Nameplates
    y = self:CreateCheckbox(parent,
        "stackNameplates",
        L["Stack Nameplates in Combat"],
        L["Stack Nameplates Tooltip"],
        20, y,
        function(val) db.nameplates.stackNameplates = val; addon.Nameplates:UpdateAllNameplates() end
    )
    y = y - 30
    
    -- Slider: Stack Offset
    y = self:CreateSlider(parent,
        "stackOffset",
        L["Stack Offset"],
        L["Stack Offset Tooltip"],
        20, y,
        20, 100, 5,
        function(val) db.nameplates.stackOffset = val; addon.Nameplates:UpdateAllNameplates() end
    )
    y = y - 40
    
    -- Section: Erscheinungsbild
    y = self:CreateSectionHeader(parent, L["Appearance"], 10, y)
    y = y - 10
    
    -- Dropdown: Font
    y = self:CreateDropdown(parent,
        "nameplateFont",
        L["Font"],
        L["Font Tooltip"],
        20, y,
        {"GameFontNormalSmall", "GameFontNormal", "GameFontNormalLarge", "NumberFontNormalSmall", "NumberFontNormal"},
        function(val) db.nameplates.nameplateFont = val; addon.Nameplates:UpdateAllNameplates() end
    )
    y = y - 40
    
    -- Color pickers for text colors
    y = self:CreateColorPicker(parent,
        "aggroTextColor",
        L["Aggro Text Color"],
        L["Aggro Text Color Tooltip"],
        20, y,
        function(r,g,b) db.nameplates.aggroTextColor = {r,g,b}; addon.Nameplates:UpdateAllNameplates() end
    )
    y = y - 35
    
    y = self:CreateColorPicker(parent,
        "healthTextColor",
        L["Health Text Color"],
        L["Health Text Color Tooltip"],
        20, y,
        function(r,g,b) db.nameplates.healthTextColor = {r,g,b}; addon.Nameplates:UpdateAllNameplates() end
    )
    y = y - 40
    
    -- Section: Verhalten
    y = self:CreateSectionHeader(parent, L["Behavior"], 10, y)
    y = y - 10
    
    -- Checkbox: Only in Combat
    y = self:CreateCheckbox(parent,
        "onlyInCombat",
        L["Only In Combat"],
        L["Only In Combat Tooltip"],
        20, y,
        function(val) db.nameplates.onlyInCombat = val; addon.Nameplates:UpdateAllNameplates() end
    )
    y = y - 30
    
    -- Checkbox: Click Through
    y = self:CreateCheckbox(parent,
        "clickThrough",
        L["Click Through"],
        L["Click Through Tooltip"],
        20, y,
        function(val) db.nameplates.clickThrough = val; addon.Nameplates:UpdateAllNameplates() end
    )
    y = y - 30
    
    -- Checkbox: Show on Friendly
    y = self:CreateCheckbox(parent,
        "showOnFriendly",
        L["Show On Friendly"],
        L["Show On Friendly Tooltip"],
        20, y,
        function(val) db.nameplates.showOnFriendly = val; addon.Nameplates:UpdateAllNameplates() end
    )
    
    -- Store refresh function
    parent.Refresh = function() self:RefreshNameplatesTab(parent) end
end

function Options:RefreshNameplatesTab(parent)
    for _, child in ipairs({parent:GetChildren()}) do
        if child:GetObjectType() == "CheckButton" and child.settingKey then
            child:SetChecked(db.nameplates[child.settingKey])
        elseif child:GetObjectType() == "Slider" and child.settingKey then
            child:SetValue(db.nameplates[child.settingKey])
        end
    end
end

-- ============================================
-- TAB 2: CASTBARS
-- ============================================
function Options:CreateCastbarsTab(parent)
    local y = -10
    
    local header = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    header:SetPoint("TOPLEFT", 10, y)
    header:SetText(L["Castbars"])
    y = y - 30
    
    -- Section: Allgemein
    y = self:CreateSectionHeader(parent, L["General"], 10, y)
    y = y - 10
    
    -- Checkbox: Enable Castbars
    y = self:CreateCheckbox(parent,
        "enabled",
        L["Enable Castbars"],
        L["Enable Castbars Tooltip"],
        20, y,
        function(val) 
            db.castbars.enabled = val
            if val then addon.Castbars:Enable() else addon.Castbars:Disable() end
        end
    )
    y = y - 30
    
    -- Checkbox: Hide Blizzard Castbars
    y = self:CreateCheckbox(parent,
        "hideBlizzardCastbars",
        L["Hide Blizzard Castbars"],
        L["Hide Blizzard Castbars Tooltip"],
        20, y,
        function(val) 
            db.castbars.hideBlizzardCastbars = val
            addon.Castbars:RefreshAll()
        end
    )
    y = y - 30
    
    -- Slider: Height
    y = self:CreateSlider(parent,
        "height",
        L["Castbar Height"],
        L["Castbar Height Tooltip"],
        20, y,
        4, 30, 1,
        function(val) db.castbars.height = val; addon.Castbars:RefreshAll() end
    )
    y = y - 40
    
    -- Slider: Width
    y = self:CreateSlider(parent,
        "width",
        L["Castbar Width"],
        L["Castbar Width Tooltip"],
        20, y,
        0, 300, 10,
        function(val) db.castbars.width = val; addon.Castbars:RefreshAll() end
    )
    y = y - 40
    
    -- Dropdown: Position
    y = self:CreateDropdown(parent,
        "position",
        L["Castbar Position"],
        L["Castbar Position Tooltip"],
        20, y,
        {"Below", "Above", "Attached"},
        function(val) db.castbars.position = val; addon.Castbars:RefreshAll() end
    )
    y = y - 40
    
    -- Section: Anzeige
    y = self:CreateSectionHeader(parent, L["Display"], 10, y)
    y = y - 10
    
    -- Checkbox: Show Cast Time
    y = self:CreateCheckbox(parent,
        "showCastTime",
        L["Show Cast Time"],
        L["Show Cast Time Tooltip"],
        20, y,
        function(val) db.castbars.showCastTime = val end
    )
    y = y - 30
    
    -- Checkbox: Show Spell Icon
    y = self:CreateCheckbox(parent,
        "showSpellIcon",
        L["Show Spell Icon"],
        L["Show Spell Icon Tooltip"],
        20, y,
        function(val) db.castbars.showSpellIcon = val; addon.Castbars:RefreshAll() end
    )
    y = y - 30
    
    -- Checkbox: Show Shield Icon
    y = self:CreateCheckbox(parent,
        "showShieldIcon",
        L["Show Shield Icon"],
        L["Show Shield Icon Tooltip"],
        20, y,
        function(val) db.castbars.showShieldIcon = val; addon.Castbars:RefreshAll() end
    )
    y = y - 40
    
    -- Section: Farben
    y = self:CreateSectionHeader(parent, L["Castbar Colors"], 10, y)
    y = y - 10
    
    y = self:CreateColorPicker(parent,
        "casting",
        L["Color Casting"],
        L["Color Casting Tooltip"],
        20, y,
        function(r,g,b) db.castbars.colors.casting = {r,g,b}; addon.Castbars:RefreshAll() end
    )
    y = y - 35
    
    y = self:CreateColorPicker(parent,
        "channeling",
        L["Color Channeling"],
        L["Color Channeling Tooltip"],
        20, y,
        function(r,g,b) db.castbars.colors.channeling = {r,g,b}; addon.Castbars:RefreshAll() end
    )
    y = y - 35
    
    y = self:CreateColorPicker(parent,
        "uninterruptible",
        L["Color Uninterruptible"],
        L["Color Uninterruptible Tooltip"],
        20, y,
        function(r,g,b) db.castbars.colors.uninterruptible = {r,g,b}; addon.Castbars:RefreshAll() end
    )
    y = y - 35
    
    -- Section: Erscheinungsbild
    y = self:CreateSectionHeader(parent, L["Appearance"], 10, y)
    y = y - 10
    
    y = self:CreateDropdown(parent,
        "font",
        L["Castbar Font"],
        L["Castbar Font Tooltip"],
        20, y,
        {"GameFontNormalSmall", "GameFontNormal", "GameFontNormalLarge", "NumberFontNormalSmall", "NumberFontNormal"},
        function(val) db.castbars.font = val; addon.Castbars:RefreshAll() end
    )
    y = y - 40
    
    y = self:CreateDropdown(parent,
        "texture",
        L["Castbar Texture"],
        L["Castbar Texture Tooltip"],
        20, y,
        {"Interface\\TargetingFrame\\UI-StatusBar", "Interface\\PaperDollInfoFrame\\UI-Character-Skills-Bar", "Interface\\RaidFrame\\Raid-Bar-Hp-Fill", "Interface\\Buttons\\WHITE8x8"},
        function(val) db.castbars.texture = val; addon.Castbars:RefreshAll() end
    )
    
    parent.Refresh = function() self:RefreshCastbarsTab(parent) end
end

function Options:RefreshCastbarsTab(parent)
    local cdb = db.castbars
    for _, child in ipairs({parent:GetChildren()}) do
        if child:GetObjectType() == "CheckButton" and child.settingKey then
            if child.settingKey == "enabled" or child.settingKey == "hideBlizzardCastbars" then
                child:SetChecked(cdb[child.settingKey])
            else
                child:SetChecked(cdb[child.settingKey])
            end
        elseif child:GetObjectType() == "Slider" and child.settingKey then
            child:SetValue(cdb[child.settingKey])
        end
    end
end

-- ============================================
-- TAB 3: DEBUFFS
-- ============================================
function Options:CreateDebuffsTab(parent)
    local y = -10
    
    local header = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    header:SetPoint("TOPLEFT", 10, y)
    header:SetText(L["Debuffs"])
    y = y - 30
    
    -- Section: Allgemein
    y = self:CreateSectionHeader(parent, L["General"], 10, y)
    y = y - 10
    
    -- Checkbox: Enable Debuffs
    y = self:CreateCheckbox(parent,
        "enabled",
        L["Enable Debuffs"],
        L["Enable Debuffs Tooltip"],
        20, y,
        function(val) 
            db.debuffs.enabled = val
            if val then addon.Debuffs:Enable() else addon.Debuffs:Disable() end
        end
    )
    y = y - 30
    
    -- Slider: Max Icons
    y = self:CreateSlider(parent,
        "maxIcons",
        L["Max Icons"],
        L["Max Icons Tooltip"],
        20, y,
        1, 20, 1,
        function(val) db.debuffs.maxIcons = val; addon.Debuffs:RefreshAll() end
    )
    y = y - 40
    
    -- Slider: Icon Size
    y = self:CreateSlider(parent,
        "iconSize",
        L["Icon Size"],
        L["Icon Size Tooltip"],
        20, y,
        12, 40, 1,
        function(val) db.debuffs.iconSize = val; addon.Debuffs:RefreshAll() end
    )
    y = y - 40
    
    -- Slider: Icon Spacing
    y = self:CreateSlider(parent,
        "iconSpacing",
        L["Icon Spacing"],
        L["Icon Spacing Tooltip"],
        20, y,
        0, 10, 1,
        function(val) db.debuffs.iconSpacing = val; addon.Debuffs:RefreshAll() end
    )
    y = y - 40
    
    -- Dropdown: Growth Direction
    y = self:CreateDropdown(parent,
        "growthDirection",
        L["Growth Direction"],
        L["Growth Direction Tooltip"],
        20, y,
        {"RIGHT", "LEFT", "UP", "DOWN"},
        function(val) db.debuffs.growthDirection = val; addon.Debuffs:RefreshAll() end
    )
    y = y - 40
    
    -- Section: Position
    y = self:CreateSectionHeader(parent, L["Position"], 10, y)
    y = y - 10
    
    -- Dropdown: Anchor Point
    y = self:CreateDropdown(parent,
        "anchorPoint",
        L["Anchor Point"],
        L["Anchor Point Tooltip"],
        20, y,
        {"TOPLEFT", "TOP", "TOPRIGHT", "LEFT", "CENTER", "RIGHT", "BOTTOMLEFT", "BOTTOM", "BOTTOMRIGHT"},
        function(val) db.debuffs.anchorPoint = val; addon.Debuffs:RefreshAll() end
    )
    y = y - 40
    
    -- Dropdown: Relative Point
    y = self:CreateDropdown(parent,
        "relativePoint",
        L["Relative Point"],
        L["Relative Point Tooltip"],
        20, y,
        {"TOPLEFT", "TOP", "TOPRIGHT", "LEFT", "CENTER", "RIGHT", "BOTTOMLEFT", "BOTTOM", "BOTTOMRIGHT"},
        function(val) db.debuffs.relativePoint = val; addon.Debuffs:RefreshAll() end
    )
    y = y - 40
    
    -- Slider: X Offset
    y = self:CreateSlider(parent,
        "xOffset",
        L["X Offset"],
        L["X Offset Tooltip"],
        20, y,
        -50, 50, 1,
        function(val) db.debuffs.xOffset = val; addon.Debuffs:RefreshAll() end
    )
    y = y - 40
    
    -- Slider: Y Offset
    y = self:CreateSlider(parent,
        "yOffset",
        L["Y Offset"],
        L["Y Offset Tooltip"],
        20, y,
        -50, 50, 1,
        function(val) db.debuffs.yOffset = val; addon.Debuffs:RefreshAll() end
    )
    y = y - 40
    
    -- Section: Filter
    y = self:CreateSectionHeader(parent, L["Filter"], 10, y)
    y = y - 10
    
    -- Checkbox: Only Player Cast
    y = self:CreateCheckbox(parent,
        "showOnlyPlayerCast",
        L["Only Player Cast"],
        L["Only Player Cast Tooltip"],
        20, y,
        function(val) db.debuffs.showOnlyPlayerCast = val; addon.Debuffs:RefreshAll() end
    )
    y = y - 30
    
    -- Checkbox: Only Dispellable
    y = self:CreateCheckbox(parent,
        "showOnlyDispellable",
        L["Only Dispellable"],
        L["Only Dispellable Tooltip"],
        20, y,
        function(val) db.debuffs.showOnlyDispellable = val; addon.Debuffs:RefreshAll() end
    )
    y = y - 30
    
    -- Dropdown: Filter Mode
    y = self:CreateDropdown(parent,
        "filterMode",
        L["Filter Mode"],
        L["Filter Mode Tooltip"],
        20, y,
        {"None", "Whitelist", "Blacklist"},
        function(val) db.debuffs.filterMode = val; addon.Debuffs:RefreshAll() end
    )
    y = y - 40
    
    -- Custom Spells Section
    y = self:CreateSectionHeader(parent, L["Custom Spells"], 10, y)
    y = y - 10
    
    local customLabel = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    customLabel:SetPoint("TOPLEFT", 20, y)
    customLabel:SetText(L["Custom Spells Desc"])
    customLabel:SetWidth(600)
    customLabel:SetJustifyH("LEFT")
    y = y - 20
    
    -- Spell ID Input
    local spellIdLabel = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    spellIdLabel:SetPoint("TOPLEFT", 20, y)
    spellIdLabel:SetText("Spell ID:")
    y = y - 25
    
    local spellIdEditBox = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    spellIdEditBox:SetPoint("TOPLEFT", 20, y)
    spellIdEditBox:SetSize(100, 28)
    spellIdEditBox:SetAutoFocus(false)
    spellIdEditBox:SetNumeric(true)
    spellIdEditBox:SetMaxLetters(6)
    parent.debuffSpellIdEditBox = spellIdEditBox
    
    -- Whitelist/Blacklist radio buttons
    local whitelistBtn = CreateFrame("CheckButton", nil, parent, "UIRadioButtonTemplate")
    whitelistBtn:SetPoint("LEFT", spellIdEditBox, "RIGHT", 20, 0)
    whitelistBtn.Text:SetText(L["Whitelist"])
    whitelistBtn:SetChecked(db.debuffs.customSpellsAction == "whitelist")
    whitelistBtn:SetScript("OnClick", function(self)
        self:SetChecked(true)
        parent.debuffBlacklistBtn:SetChecked(false)
        db.debuffs.customSpellsAction = "whitelist"
    end)
    
    local blacklistBtn = CreateFrame("CheckButton", nil, parent, "UIRadioButtonTemplate")
    blacklistBtn:SetPoint("LEFT", whitelistBtn, "RIGHT", 80, 0)
    blacklistBtn.Text:SetText(L["Blacklist"])
    parent.debuffBlacklistBtn = blacklistBtn
    blacklistBtn:SetChecked(db.debuffs.customSpellsAction == "blacklist")
    blacklistBtn:SetScript("OnClick", function(self)
        self:SetChecked(true)
        parent.debuffWhitelistBtn:SetChecked(false)
        db.debuffs.customSpellsAction = "blacklist"
    end)
    parent.debuffWhitelistBtn = whitelistBtn
    
    -- Add/Remove buttons
    local addBtn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    addBtn:SetPoint("LEFT", blacklistBtn, "RIGHT", 20, 0)
    addBtn:SetSize(80, 28)
    addBtn:SetText(L["Add"])
    addBtn:SetScript("OnClick", function()
        local spellID = tonumber(spellIdEditBox:GetText())
        if spellID and spellID > 0 then
            local action = db.debuffs.customSpellsAction or "whitelist"
            if action == "whitelist" then
                addon.Debuffs:AddCustomSpell(spellID, true)
            else
                addon.Debuffs:AddCustomSpell(spellID, false)
            end
            spellIdEditBox:SetText("")
            Options:RefreshDebuffsTab(parent)
        end
    end)
    
    local removeBtn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    removeBtn:SetPoint("LEFT", addBtn, "RIGHT", 10, 0)
    removeBtn:SetSize(80, 28)
    removeBtn:SetText(L["Remove"])
    removeBtn:SetScript("OnClick", function()
        local spellID = tonumber(spellIdEditBox:GetText())
        if spellID and spellID > 0 then
            addon.Debuffs:RemoveCustomSpell(spellID)
            spellIdEditBox:SetText("")
            Options:RefreshDebuffsTab(parent)
        end
    end)
    
    y = y - 40
    
    -- Custom Spells List
    local listLabel = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    listLabel:SetPoint("TOPLEFT", 20, y)
    listLabel:SetText(L["Custom Spells List"])
    y = y - 25
    
    local scrollFrame = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
    scrollFrame:SetPoint("TOPLEFT", 20, y)
    scrollFrame:SetSize(600, 150)
    
    local scrollChild = CreateFrame("Frame")
    scrollChild:SetSize(580, 1)
    scrollFrame:SetScrollChild(scrollChild)
    parent.debuffCustomScrollChild = scrollChild
    
    y = y - 160
    
    -- Section: Appearance
    y = self:CreateSectionHeader(parent, L["Appearance"], 10, y)
    y = y - 10
    
    -- Checkbox: Show Cooldown
    y = self:CreateCheckbox(parent,
        "showCooldown",
        L["Show Cooldown"],
        L["Show Cooldown Tooltip"],
        20, y,
        function(val) db.debuffs.showCooldown = val; addon.Debuffs:RefreshAll() end
    )
    y = y - 30
    
    -- Checkbox: Show Stack Count
    y = self:CreateCheckbox(parent,
        "showStackCount",
        L["Show Stack Count"],
        L["Show Stack Count Tooltip"],
        20, y,
        function(val) db.debuffs.showStackCount = val; addon.Debuffs:RefreshAll() end
    )
    y = y - 30
    
    -- Checkbox: Show Border
    y = self:CreateCheckbox(parent,
        "showBorder",
        L["Show Border"],
        L["Show Border Tooltip"],
        20, y,
        function(val) db.debuffs.showBorder = val; addon.Debuffs:RefreshAll() end
    )
    y = y - 30
    
    -- Color Picker: Border Color
    y = self:CreateColorPicker(parent,
        "borderColor",
        L["Border Color"],
        L["Border Color Tooltip"],
        20, y,
        function(r,g,b) db.debuffs.borderColor = {r,g,b}; addon.Debuffs:RefreshAll() end
    )
    y = y - 35
    
    -- Slider: Cooldown Font Size
    y = self:CreateSlider(parent,
        "cooldownFontSize",
        L["Cooldown Font Size"],
        L["Cooldown Font Size Tooltip"],
        20, y,
        8, 18, 1,
        function(val) db.debuffs.cooldownFontSize = val; addon.Debuffs:RefreshAll() end
    )
    y = y - 40
    
    -- Slider: Stack Font Size
    y = self:CreateSlider(parent,
        "stackFontSize",
        L["Stack Font Size"],
        L["Stack Font Size Tooltip"],
        20, y,
        8, 18, 1,
        function(val) db.debuffs.stackFontSize = val; addon.Debuffs:RefreshAll() end
    )
    
    parent.Refresh = function() self:RefreshDebuffsTab(parent) end
end

function Options:RefreshDebuffsTab(parent)
    local ddb = db.debuffs
    for _, child in ipairs({parent:GetChildren()}) do
        if child:GetObjectType() == "CheckButton" and child.settingKey then
            if child.settingKey == "enabled" then
                child:SetChecked(ddb[child.settingKey])
            else
                child:SetChecked(ddb[child.settingKey])
            end
        elseif child:GetObjectType() == "Slider" and child.settingKey then
            child:SetValue(ddb[child.settingKey])
        end
    end
    -- Update custom spells list
    self:UpdateDebuffCustomList(parent)
end

function Options:UpdateDebuffCustomList(parent)
    local scrollChild = parent.debuffCustomScrollChild
    if not scrollChild then return end
    
    -- Clear existing
    for _, child in ipairs({scrollChild:GetChildren()}) do
        child:Hide()
        child:SetParent(nil)
    end
    
    local y = -5
    for spellID, enabled in pairs(db.debuffs.customSpells) do
        local name, _, icon = GetSpellInfo(spellID)
        local spellName = name or ("Spell " .. spellID)
        
        local btn = CreateFrame("Button", nil, scrollChild)
        btn:SetPoint("TOPLEFT", 5, y)
        btn:SetSize(570, 28)
        
        -- Icon
        local iconTex = btn:CreateTexture(nil, "ARTWORK")
        iconTex:SetPoint("LEFT", 5, 0)
        iconTex:SetSize(20, 20)
        iconTex:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
        iconTex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        
        -- Spell name and ID
        local text = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        text:SetPoint("LEFT", iconTex, "RIGHT", 5, 0)
        text:SetText(string.format("%s (ID: %d) - %s", spellName, spellID, enabled and "|cff00ff00Whitelist|r" or "|cffff0000Blacklist|r"))
        
        -- Remove button
        local delBtn = CreateFrame("Button", nil, btn, "UIPanelCloseButton")
        delBtn:SetPoint("RIGHT", -5, 0)
        delBtn:SetSize(20, 20)
        delBtn.spellID = spellID
        delBtn:SetScript("OnClick", function(self)
            addon.Debuffs:RemoveCustomSpell(self.spellID)
            Options:RefreshDebuffsTab(parent)
        end)
        
        y = y - 30
    end
    
    scrollChild:SetHeight(math.max(1, math.abs(y) + 10))
end

-- ============================================
-- TAB 4: AH SCANNER
-- ============================================
function Options:CreateAHScannerTab(parent)
    local y = -10
    
    local header = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    header:SetPoint("TOPLEFT", 10, y)
    header:SetText(L["AH Scanner"])
    y = y - 30
    
    -- Section: Allgemein
    y = self:CreateSectionHeader(parent, L["General"], 10, y)
    y = y - 10
    
    -- Checkbox: Enable AH Scanner
    y = self:CreateCheckbox(parent,
        "enabled",
        L["Enable AH Scanner"],
        L["Enable AH Scanner Tooltip"],
        20, y,
        function(val) 
            db.ahScanner.enabled = val
            if val then addon.AHScanner:Enable() else addon.AHScanner:Disable() end
        end
    )
    y = y - 30
    
    -- Checkbox: Auto Scan at AH
    y = self:CreateCheckbox(parent,
        "autoScanAtAH",
        L["Auto Scan At AH"],
        L["Auto Scan At AH Tooltip"],
        20, y,
        function(val) db.ahScanner.autoScanAtAH = val end
    )
    y = y - 30
    
    -- Checkbox: Show in Tooltip
    y = self:CreateCheckbox(parent,
        "showInTooltip",
        L["Show In Tooltip"],
        L["Show In Tooltip Tooltip"],
        20, y,
        function(val) db.ahScanner.showInTooltip = val end
    )
    y = y - 30
    
    -- Checkbox: Show Vendor Price
    y = self:CreateCheckbox(parent,
        "showVendorPrice",
        L["Show Vendor Price"],
        L["Show Vendor Price Tooltip"],
        20, y,
        function(val) db.ahScanner.showVendorPrice = val end
    )
    y = y - 30
    
    -- Checkbox: Show AH Price
    y = self:CreateCheckbox(parent,
        "showAHPrice",
        L["Show AH Price"],
        L["Show AH Price Tooltip"],
        20, y,
        function(val) db.ahScanner.showAHPrice = val end
    )
    y = y - 30
    
    -- Checkbox: Show Profit
    y = self:CreateCheckbox(parent,
        "showProfit",
        L["Show Profit"],
        L["Show Profit Tooltip"],
        20, y,
        function(val) db.ahScanner.showProfit = val end
    )
    y = y - 30
    
    -- Checkbox: Show Total Value
    y = self:CreateCheckbox(parent,
        "showTotalValue",
        L["Show Total Value"],
        L["Show Total Value Tooltip"],
        20, y,
        function(val) db.ahScanner.showTotalValue = val end
    )
    y = y - 30
    
    -- Checkbox: Ignore Soulbound
    y = self:CreateCheckbox(parent,
        "ignoreSoulbound",
        L["Ignore Soulbound"],
        L["Ignore Soulbound Tooltip"],
        20, y,
        function(val) db.ahScanner.ignoreSoulbound = val end
    )
    y = y - 30
    
    -- Checkbox: Ignore Conjured
    y = self:CreateCheckbox(parent,
        "ignoreConjured",
        L["Ignore Conjured"],
        L["Ignore Conjured Tooltip"],
        20, y,
        function(val) db.ahScanner.ignoreConjured = val end
    )
    y = y - 40
    
    -- Section: Filter
    y = self:CreateSectionHeader(parent, L["Filter"], 10, y)
    y = y - 10
    
    -- Dropdown: Min Quality
    y = self:CreateDropdown(parent,
        "minQuality",
        L["Min Quality"],
        L["Min Quality Tooltip"],
        20, y,
        {"Poor (0)", "Common (1)", "Uncommon (2)", "Rare (3)", "Epic (4)", "Legendary (5)"},
        function(val) 
            local qualityMap = {["Poor (0)"]=0, ["Common (1)"]=1, ["Uncommon (2)"]=2, ["Rare (3)"]=3, ["Epic (4)"]=4, ["Legendary (5)"]=5}
            db.ahScanner.minQuality = qualityMap[val] or 1
        end
    )
    y = y - 40
    
    -- Slider: Min Item Level
    y = self:CreateSlider(parent,
        "minItemLevel",
        L["Min Item Level"],
        L["Min Item Level Tooltip"],
        20, y,
        0, 500, 10,
        function(val) db.ahScanner.minItemLevel = val end
    )
    y = y - 40
    
    -- Dropdown: Price Source
    y = self:CreateDropdown(parent,
        "priceSource",
        L["Price Source"],
        L["Price Source Tooltip"],
        20, y,
        {"market", "minBuyout", "avgPrice"},
        function(val) db.ahScanner.priceSource = val end
    )
    y = y - 40
    
    -- Slider: Scan Interval
    y = self:CreateSlider(parent,
        "scanInterval",
        L["Scan Interval"],
        L["Scan Interval Tooltip"],
        20, y,
        1, 10, 1,
        function(val) db.ahScanner.scanInterval = val end
    )
    y = y - 40
    
    -- Section: Actions
    y = self:CreateSectionHeader(parent, L["Actions"], 10, y)
    y = y - 10
    
    -- Scan Button
    local scanBtn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    scanBtn:SetPoint("TOPLEFT", 20, y)
    scanBtn:SetSize(180, 28)
    scanBtn:SetText(L["Start Scan"])
    scanBtn:SetScript("OnClick", function()
        if addon.AHScanner then
            addon.AHScanner:StartFullScan()
        end
    end)
    
    -- Clear Cache Button
    local clearBtn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    clearBtn:SetPoint("LEFT", scanBtn, "RIGHT", 10, 0)
    clearBtn:SetSize(180, 28)
    clearBtn:SetText(L["Clear Cache"])
    clearBtn:SetScript("OnClick", function()
        if addon.AHScanner then
            wipe(addon.AHScanner.GetResults())
            print("|cff00ff00One4All AH Scanner|r " .. L["Cache Cleared"])
        end
    end)
    
    y = y - 40
    
    -- Status display
    local statusText = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    statusText:SetPoint("TOPLEFT", 20, y)
    statusText:SetText(L["Status"] .. ": |cffffffff" .. L["Ready"] .. "|r")
    parent.ahScannerStatusText = statusText
    
    parent.Refresh = function() self:RefreshAHScannerTab(parent) end
    end

    function Options:RefreshAHScannerTab(parent)
        local adb = db.ahScanner
        for _, child in ipairs({parent:GetChildren()}) do
            if child:GetObjectType() == "CheckButton" and child.settingKey then
                if child.settingKey == "enabled" then
                    child:SetChecked(adb[child.settingKey])
                else
                    child:SetChecked(adb[child.settingKey])
                end
            elseif child:GetObjectType() == "Slider" and child.settingKey then
                child:SetValue(adb[child.settingKey])
            end
        end
    end

    -- ============================================
    -- TAB: MOVE MODE
    -- ============================================
    function Options:CreateMoveModeTab(parent)
        local y = -10
    
        local header = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        header:SetPoint("TOPLEFT", 10, y)
        header:SetText(L["MoveMode"])
        y = y - 30
    
        -- Section: Allgemein
        y = self:CreateSectionHeader(parent, L["General"], 10, y)
        y = y - 10
    
        -- Checkbox: Enable MoveMode
        y = self:CreateCheckbox(parent,
            "enabled",
            L["Enable MoveMode"],
            L["Enable MoveMode Tooltip"],
            20, y,
            function(val) 
                db.moveMode.enabled = val
                if val then addon.MoveMode:Enable() else addon.MoveMode:Disable() end
            end
        )
        y = y - 30
    
        -- Checkbox: Show Hidden in MoveMode
        y = self:CreateCheckbox(parent,
            "showHiddenInMoveMode",
            L["Show Hidden In MoveMode"],
            L["Show Hidden In MoveMode Tooltip"],
            20, y,
            function(val) db.moveMode.showHiddenInMoveMode = val end
        )
        y = y - 30
    
        -- Checkbox: Snap to Grid
        y = self:CreateCheckbox(parent,
            "snapToGrid",
            L["Snap To Grid"],
            L["Snap To Grid Tooltip"],
            20, y,
            function(val) db.moveMode.snapToGrid = val end
        )
        y = y - 30
    
        -- Slider: Grid Size
        y = self:CreateSlider(parent,
            "gridSize",
            L["Grid Size"],
            L["Grid Size Tooltip"],
            20, y,
            5, 50, 5,
            function(val) db.moveMode.gridSize = val end
        )
        y = y - 40
    
        -- Checkbox: Show Coordinates
        y = self:CreateCheckbox(parent,
            "showCoordinates",
            L["Show Coordinates"],
            L["Show Coordinates Tooltip"],
            20, y,
            function(val) db.moveMode.showCoordinates = val end
        )
        y = y - 30
    
        -- Checkbox: Lock in Combat
        y = self:CreateCheckbox(parent,
            "lockInCombat",
            L["Lock In Combat"],
            L["Lock In Combat Tooltip"],
            20, y,
            function(val) db.moveMode.lockInCombat = val end
        )
        y = y - 40
    
        -- Section: Registered Frames
        y = self:CreateSectionHeader(parent, L["Registered Frames"], 10, y)
        y = y - 10
    
        local framesList = addon.MoveMode and addon.MoveMode.GetRegisteredFrames and addon.MoveMode:GetRegisteredFrames() or {}
        if #framesList > 0 then
            for _, frameInfo in ipairs(framesList) do
                local frameText = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
                frameText:SetPoint("TOPLEFT", 20, y)
                local status = frameInfo.hidden and "|cffff0000[Hidden]|r" or "|cff00ff00[Visible]|r"
                frameText:SetText(string.format("  %s %s (%s)", status, frameInfo.name, frameInfo.category))
                y = y - 20
            end
        else
            local noFramesText = parent:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
            noFramesText:SetPoint("TOPLEFT", 20, y)
            noFramesText:SetText(L["No frames registered"])
            y = y - 20
        end
    
        y = y - 20
    
        -- Action buttons
        local toggleBtn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
        toggleBtn:SetPoint("TOPLEFT", 20, y)
        toggleBtn:SetSize(150, 28)
        toggleBtn:SetText(L["Toggle MoveMode"])
        toggleBtn:SetScript("OnClick", function()
            if addon.MoveMode then addon.MoveMode:Toggle() end
        end)
    
        local resetBtn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
        resetBtn:SetPoint("LEFT", toggleBtn, "RIGHT", 10, 0)
        resetBtn:SetSize(150, 28)
        resetBtn:SetText(L["Reset All Positions"])
        resetBtn:SetScript("OnClick", function()
            if addon.MoveMode then addon.MoveMode:ResetAllPositions() end
        end)
    
        y = y - 50
    
        parent.Refresh = function() self:RefreshMoveModeTab(parent) end
    end

    function Options:RefreshMoveModeTab(parent)
        local mdb = db.moveMode
        for _, child in ipairs({parent:GetChildren()}) do
            if child:GetObjectType() == "CheckButton" and child.settingKey then
                child:SetChecked(mdb[child.settingKey])
            elseif child:GetObjectType() == "Slider" and child.settingKey then
                child:SetValue(mdb[child.settingKey])
            end
        end
    end

    -- ============================================
    -- TAB: DAMAGE METER
    -- ============================================
    function Options:CreateDamageMeterTab(parent)
        local y = -10
    
        local header = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        header:SetPoint("TOPLEFT", 10, y)
        header:SetText(L["DamageMeter"])
        y = y - 30
    
        -- Section: Allgemein
        y = self:CreateSectionHeader(parent, L["General"], 10, y)
        y = y - 10
    
        -- Checkbox: Enable DamageMeter
        y = self:CreateCheckbox(parent,
            "enabled",
            L["Enable DamageMeter"],
            L["Enable DamageMeter Tooltip"],
            20, y,
            function(val) 
                db.damageMeter.enabled = val
                if val then addon.DamageMeter:Enable() else addon.DamageMeter:Disable() end
            end
        )
        y = y - 30
    
        -- Checkbox: Show Window
        y = self:CreateCheckbox(parent,
            "showWindow",
            L["Show Window"],
            L["Show Window Tooltip"],
            20, y,
            function(val) 
                db.damageMeter.showWindow = val
                if val and addon.DamageMeter then addon.DamageMeter:ToggleWindow() end
            end
        )
        y = y - 30
    
        -- Checkbox: Reset on New Fight
        y = self:CreateCheckbox(parent,
            "resetOnNewFight",
            L["Reset On New Fight"],
            L["Reset On New Fight Tooltip"],
            20, y,
            function(val) db.damageMeter.resetOnNewFight = val end
        )
        y = y - 30
    
        -- Checkbox: Show Pet Damage
        y = self:CreateCheckbox(parent,
            "showPetDamage",
            L["Show Pet Damage"],
            L["Show Pet Damage Tooltip"],
            20, y,
            function(val) db.damageMeter.showPetDamage = val end
        )
        y = y - 30
    
        -- Checkbox: Merge Pet Damage
        y = self:CreateCheckbox(parent,
            "mergePetDamage",
            L["Merge Pet Damage"],
            L["Merge Pet Damage Tooltip"],
            20, y,
            function(val) db.damageMeter.mergePetDamage = val end
        )
        y = y - 30
    
        -- Checkbox: Show in Tooltip
        y = self:CreateCheckbox(parent,
            "showInTooltip",
            L["Show In Tooltip"],
            L["Show In Tooltip Tooltip"],
            20, y,
            function(val) db.damageMeter.showInTooltip = val end
        )
        y = y - 40
    
        -- Section: Display
        y = self:CreateSectionHeader(parent, L["Display"], 10, y)
        y = y - 10
    
        -- Checkbox: Show DPS
        y = self:CreateCheckbox(parent,
            "showDPS",
            L["Show DPS"],
            L["Show DPS Tooltip"],
            20, y,
            function(val) db.damageMeter.showDPS = val end
        )
        y = y - 30
    
        -- Checkbox: Show Damage
        y = self:CreateCheckbox(parent,
            "showDamage",
            L["Show Damage"],
            L["Show Damage Tooltip"],
            20, y,
            function(val) db.damageMeter.showDamage = val end
        )
        y = y - 30
    
        -- Checkbox: Show Percent
        y = self:CreateCheckbox(parent,
            "showPercent",
            L["Show Percent"],
            L["Show Percent Tooltip"],
            20, y,
            function(val) db.damageMeter.showPercent = val end
        )
        y = y - 30
    
        -- Checkbox: Show Healing
        y = self:CreateCheckbox(parent,
            "showHealing",
            L["Show Healing"],
            L["Show Healing Tooltip"],
            20, y,
            function(val) db.damageMeter.showHealing = val end
        )
        y = y - 40
    
        -- Slider: Max Entries
        y = self:CreateSlider(parent,
            "maxEntries",
            L["Max Entries"],
            L["Max Entries Tooltip"],
            20, y,
            5, 25, 1,
            function(val) db.damageMeter.maxEntries = val; if addon.DamageMeter then addon.DamageMeter:RefreshWindow() end end
        )
        y = y - 40
    
        -- Slider: Window Width
        y = self:CreateSlider(parent,
            "windowWidth",
            L["Window Width"],
            L["Window Width Tooltip"],
            20, y,
            200, 400, 10,
            function(val) db.damageMeter.windowWidth = val; if addon.DamageMeter and damageWindow then damageWindow:SetWidth(val); addon.DamageMeter:RefreshWindow() end end
        )
        y = y - 40
    
        -- Slider: Window Height
        y = self:CreateSlider(parent,
            "windowHeight",
            L["Window Height"],
            L["Window Height Tooltip"],
            20, y,
            200, 500, 10,
            function(val) db.damageMeter.windowHeight = val; if addon.DamageMeter and damageWindow then damageWindow:SetHeight(val); addon.DamageMeter:RefreshWindow() end end
        )
        y = y - 40
    
        -- Dropdown: Font
        y = self:CreateDropdown(parent,
            "font",
            L["Font"],
            L["Font Tooltip"],
            20, y,
            {"GameFontNormalSmall", "GameFontNormal", "GameFontNormalLarge", "NumberFontNormalSmall", "NumberFontNormal"},
            function(val) db.damageMeter.font = val; if addon.DamageMeter then addon.DamageMeter:RefreshWindow() end end
        )
        y = y - 40
    
        -- Dropdown: Texture
        y = self:CreateDropdown(parent,
            "texture",
            L["Texture"],
            L["Texture Tooltip"],
            20, y,
            {"Interface\\TargetingFrame\\UI-StatusBar", "Interface\\PaperDollInfoFrame\\UI-Character-Skills-Bar", "Interface\\RaidFrame\\Raid-Bar-Hp-Fill", "Interface\\Buttons\\WHITE8x8"},
            function(val) db.damageMeter.texture = val; if addon.DamageMeter then addon.DamageMeter:RefreshWindow() end end
        )
        y = y - 40
    
        -- Section: Colors
        y = self:CreateSectionHeader(parent, L["Colors"], 10, y)
        y = y - 10
    
        y = self:CreateColorPicker(parent,
            "me",
            L["Color Me"],
            L["Color Me Tooltip"],
            20, y,
            function(r,g,b) db.damageMeter.colors.me = {r,g,b}; if addon.DamageMeter then addon.DamageMeter:RefreshWindow() end end
        )
        y = y - 35
    
        y = self:CreateColorPicker(parent,
            "pet",
            L["Color Pet"],
            L["Color Pet Tooltip"],
            20, y,
            function(r,g,b) db.damageMeter.colors.pet = {r,g,b}; if addon.DamageMeter then addon.DamageMeter:RefreshWindow() end end
        )
        y = y - 35
    
        y = self:CreateColorPicker(parent,
            "party",
            L["Color Party"],
            L["Color Party Tooltip"],
            20, y,
            function(r,g,b) db.damageMeter.colors.party = {r,g,b}; if addon.DamageMeter then addon.DamageMeter:RefreshWindow() end end
        )
        y = y - 35
    
        y = self:CreateColorPicker(parent,
            "raid",
            L["Color Raid"],
            L["Color Raid Tooltip"],
            20, y,
            function(r,g,b) db.damageMeter.colors.raid = {r,g,b}; if addon.DamageMeter then addon.DamageMeter:RefreshWindow() end end
        )
        y = y - 35
    
        y = self:CreateColorPicker(parent,
            "other",
            L["Color Other"],
            L["Color Other Tooltip"],
            20, y,
            function(r,g,b) db.damageMeter.colors.other = {r,g,b}; if addon.DamageMeter then addon.DamageMeter:RefreshWindow() end end
        )
    
        -- Action buttons
        y = y - 50
        local toggleBtn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
        toggleBtn:SetPoint("TOPLEFT", 20, y)
        toggleBtn:SetSize(150, 28)
        toggleBtn:SetText(L["Toggle Window"])
        toggleBtn:SetScript("OnClick", function()
            if addon.DamageMeter then addon.DamageMeter:ToggleWindow() end
        end)
    
        local resetBtn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
        resetBtn:SetPoint("LEFT", toggleBtn, "RIGHT", 10, 0)
        resetBtn:SetSize(150, 28)
        resetBtn:SetText(L["Reset Current Fight"])
        resetBtn:SetScript("OnClick", function()
            if addon.DamageMeter then addon.DamageMeter:ResetCurrentFight() end
        end)
    
        parent.Refresh = function() self:RefreshDamageMeterTab(parent) end
    end

    function Options:RefreshDamageMeterTab(parent)
        local ddb = db.damageMeter
        for _, child in ipairs({parent:GetChildren()}) do
            if child:GetObjectType() == "CheckButton" and child.settingKey then
                child:SetChecked(ddb[child.settingKey])
            elseif child:GetObjectType() == "Slider" and child.settingKey then
                child:SetValue(ddb[child.settingKey])
            end
        end
    end

-- ============================================
-- TAB: BOOK TRACKER
-- ============================================
function Options:CreateBookTrackerTab(parent)
    local y = -10

    local header = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    header:SetPoint("TOPLEFT", 10, y)
    header:SetText(L["BookTracker"])
    y = y - 30

    -- Section: Allgemein
    y = self:CreateSectionHeader(parent, L["General"], 10, y)
    y = y - 10

    -- Checkbox: Enable BookTracker
    y = self:CreateCheckbox(parent,
        "enabled",
        L["Enable BookTracker"],
        L["Enable BookTracker Tooltip"],
        20, y,
        function(val)
            db.bookTracker.enabled = val
            if val then addon.BookTracker:Enable() else addon.BookTracker:Disable() end
        end
    )
    y = y - 30

    -- Checkbox: Show Map Pins
    y = self:CreateCheckbox(parent,
        "showMapPins",
        L["Show Map Pins"],
        L["Show Map Pins Tooltip"],
        20, y,
        function(val) db.bookTracker.showMapPins = val; if addon.BookTracker then addon.BookTracker:UpdateMapPins() end end
    )
    y = y - 30

    -- Checkbox: Show Minimap Pins
    y = self:CreateCheckbox(parent,
        "showMinimapPins",
        L["Show Minimap Pins"],
        L["Show Minimap Pins Tooltip"],
        20, y,
        function(val) db.bookTracker.showMinimapPins = val; if addon.BookTracker then addon.BookTracker:UpdateMinimapPins() end end
    )
    y = y - 30

    -- Checkbox: Show Route
    y = self:CreateCheckbox(parent,
        "showRoute",
        L["Show Route"],
        L["Show Route Tooltip"],
        20, y,
        function(val) db.bookTracker.showRoute = val; if addon.BookTracker then addon.BookTracker:ToggleRouteDisplay() end end
    )
    y = y - 40

    -- Section: Buch-Liste
    y = self:CreateSectionHeader(parent, L["Book List"], 10, y)
    y = y - 10

    local openBtn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    openBtn:SetPoint("TOPLEFT", 20, y)
    openBtn:SetSize(180, 28)
    openBtn:SetText(L["Open Book Tracker"])
    openBtn:SetScript("OnClick", function()
        if addon.BookTracker then addon.BookTracker:Toggle() end
    end)

    local routeBtn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    routeBtn:SetPoint("LEFT", openBtn, "RIGHT", 10, 0)
    routeBtn:SetSize(180, 28)
    routeBtn:SetText(L["Toggle Route"])
    routeBtn:SetScript("OnClick", function()
        if addon.BookTracker then addon.BookTracker:ToggleRouteDisplay() end
    end)

    y = y - 50

    parent.Refresh = function() self:RefreshBookTrackerTab(parent) end
end

function Options:RefreshBookTrackerTab(parent)
    local bdb = db.bookTracker
    for _, child in ipairs({parent:GetChildren()}) do
        if child:GetObjectType() == "CheckButton" and child.settingKey then
            child:SetChecked(bdb[child.settingKey])
        elseif child:GetObjectType() == "Slider" and child.settingKey then
            child:SetValue(bdb[child.settingKey])
        end
    end
end

-- ============================================
-- TAB: LEVEL GUIDE
-- ============================================
function Options:CreateLevelGuideTab(parent)
    local y = -10

    local header = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    header:SetPoint("TOPLEFT", 10, y)
    header:SetText(L["LevelGuide"])
    y = y - 30

    -- Section: Allgemein
    y = self:CreateSectionHeader(parent, L["General"], 10, y)
    y = y - 10

    -- Checkbox: Enable LevelGuide
    y = self:CreateCheckbox(parent,
        "enabled",
        L["Enable LevelGuide"],
        L["Enable LevelGuide Tooltip"],
        20, y,
        function(val)
            db.levelGuide.enabled = val
            if val then addon.LevelGuide:Enable() else addon.LevelGuide:Disable() end
        end
    )
    y = y - 30

    -- Dropdown: Guide Mode (Race/Class)
    local modeLabel = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    modeLabel:SetPoint("TOPLEFT", 20, y)
    modeLabel:SetText(L["Guide Mode"] .. ":")
    y = y - 25

    local modeDropdown = CreateFrame("Frame", "LevelGuideOptionsModeDropdown", parent, "UIDropDownMenuTemplate")
    modeDropdown:SetPoint("TOPLEFT", 20, y)
    UIDropDownMenu_SetWidth(modeDropdown, 200)

    local function InitializeModeDropdown(self, level)
        local info = UIDropDownMenu_CreateInfo()
        for _, mode in ipairs({"Race", "Class"}) do
            info.text = L[mode]
            info.value = mode
            info.func = function(button)
                db.levelGuide.guideMode = button.value
                UIDropDownMenu_SetSelectedValue(modeDropdown, button.value)
                if addon.LevelGuide and levelGuideFrame then addon.LevelGuide:RefreshGuide() end
            end
            info.checked = (db.levelGuide.guideMode == mode)
            UIDropDownMenu_AddButton(info)
        end
    end

    UIDropDownMenu_Initialize(modeDropdown, InitializeModeDropdown)
    UIDropDownMenu_SetSelectedValue(modeDropdown, db.levelGuide.guideMode or "Race")

    y = y - 40

    -- Checkbox: Show Map Route
    y = self:CreateCheckbox(parent,
        "showMapRoute",
        L["Show Map Route"],
        L["Show Map Route Tooltip"],
        20, y,
        function(val) db.levelGuide.showMapRoute = val; if addon.LevelGuide then addon.LevelGuide:ToggleRouteDisplay() end end
    )
    y = y - 40

    -- Section: Aktionen
    y = self:CreateSectionHeader(parent, L["Actions"], 10, y)
    y = y - 10

    local openBtn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    openBtn:SetPoint("TOPLEFT", 20, y)
    openBtn:SetSize(180, 28)
    openBtn:SetText(L["Open Level Guide"])
    openBtn:SetScript("OnClick", function()
        if addon.LevelGuide then addon.LevelGuide:Toggle() end
    end)

    local routeBtn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    routeBtn:SetPoint("LEFT", openBtn, "RIGHT", 10, 0)
    routeBtn:SetSize(180, 28)
    routeBtn:SetText(L["Toggle Route"])
    routeBtn:SetScript("OnClick", function()
        if addon.LevelGuide then addon.LevelGuide:ToggleRouteDisplay() end
    end)

    y = y - 50

    parent.Refresh = function() self:RefreshLevelGuideTab(parent) end
end

function Options:RefreshLevelGuideTab(parent)
    local ldb = db.levelGuide
    for _, child in ipairs({parent:GetChildren()}) do
        if child:GetObjectType() == "CheckButton" and child.settingKey then
            child:SetChecked(ldb[child.settingKey])
        elseif child:GetObjectType() == "Slider" and child.settingKey then
            child:SetValue(ldb[child.settingKey])
        end
    end
end

-- ============================================
-- TAB: AGGRO-SCHWELLEN
-- ============================================
function Options:CreateAggroTab(parent)
    local y = -10
    
    local header = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    header:SetPoint("TOPLEFT", 10, y)
    header:SetText(L["Aggro Thresholds"])
    y = y - 30
    
    -- Low Threshold
    y = self:CreateSlider(parent,
        "lowThreshold",
        L["Low Threshold"],
        L["Low Threshold Tooltip"],
        20, y,
        10, 90, 5,
        function(val) db.aggro.lowThreshold = val; addon.Nameplates:UpdateAllNameplates() end
    )
    y = y - 40
    
    -- High Threshold
    y = self:CreateSlider(parent,
        "highThreshold",
        L["High Threshold"],
        L["High Threshold Tooltip"],
        20, y,
        10, 99, 5,
        function(val) db.aggro.highThreshold = val; addon.Nameplates:UpdateAllNameplates() end
    )
    y = y - 40
    
    -- Color pickers
    y = self:CreateColorPicker(parent,
        "lowColor",
        L["Color Low"],
        L["Color Low Tooltip"],
        20, y,
        function(r,g,b) db.aggro.colors.low = {r,g,b}; addon.Nameplates:UpdateAllNameplates() end
    )
    y = y - 35
    
    y = self:CreateColorPicker(parent,
        "mediumColor",
        L["Color Medium"],
        L["Color Medium Tooltip"],
        20, y,
        function(r,g,b) db.aggro.colors.medium = {r,g,b}; addon.Nameplates:UpdateAllNameplates() end
    )
    y = y - 35
    
    y = self:CreateColorPicker(parent,
        "highColor",
        L["Color High"],
        L["Color High Tooltip"],
        20, y,
        function(r,g,b) db.aggro.colors.high = {r,g,b}; addon.Nameplates:UpdateAllNameplates() end
    )
    y = y - 35
    
    -- Preview
    local previewLabel = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    previewLabel:SetPoint("TOPLEFT", 20, y)
    previewLabel:SetText(L["Preview"])
    y = y - 25
    
    local previewFrame = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    previewFrame:SetPoint("TOPLEFT", 20, y)
    previewFrame:SetSize(300, 60)
    previewFrame:SetBackdrop({bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", tile = true, tileSize = 16, edgeSize = 16, insets = {left = 4, right = 4, top = 4, bottom = 4}})
    previewFrame:SetBackdropColor(0, 0, 0, 0.8)
    
    local previewTexts = {}
    for i, level in ipairs({"low", "medium", "high"}) do
        local text = previewFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        text:SetPoint("TOPLEFT", 10, -5 - (i-1)*18)
        text:SetText(level .. " (Beispiel: " .. (i*30) .. "%)")
        previewTexts[level] = text
    end
    
    parent.previewTexts = previewTexts
    parent.previewFrame = previewFrame
    parent.Refresh = function() self:RefreshAggroTab(parent) end
end

function Options:RefreshAggroTab(parent)
    if parent.previewTexts then
        for level, text in pairs(parent.previewTexts) do
            local color = db.aggro.colors[level]
            if color then
                text:SetTextColor(unpack(color))
            end
        end
    end
end

-- ============================================
-- TAB 4: ALLGEMEIN
-- ============================================
function Options:CreateGeneralTab(parent)
    local y = -10
    
    local header = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    header:SetPoint("TOPLEFT", 10, y)
    header:SetText(L["General"])
    y = y - 30
    
    -- Enable/Disable Addon
    y = self:CreateCheckbox(parent,
        "enabled",
        L["Enable Addon"],
        L["Enable Addon Tooltip"],
        20, y,
        function(val) 
            db.enabled = val
            if val then 
                addon.Nameplates:Enable() 
                addon.Castbars:Enable()
            else 
                addon.Nameplates:Disable() 
                addon.Castbars:Disable()
            end
        end
    )
    y = y - 30
    
    -- Debug Mode
    y = self:CreateCheckbox(parent,
        "debugMode",
        L["Debug Mode"],
        L["Debug Mode Tooltip"],
        20, y,
        function(val) db.debugMode = val end
    )
    y = y - 30
    
    -- Lock Nameplates
    y = self:CreateCheckbox(parent,
        "lockNameplates",
        L["Lock Nameplates"],
        L["Lock Nameplates Tooltip"],
        20, y,
        function(val) db.lockNameplates = val end
    )
    y = y - 40
    
    -- Character/Spec Profile Settings
    y = self:CreateSectionHeader(parent, L["Profiles"], 10, y)
    y = y - 10
    
    -- Checkbox: Use Character Profile
    y = self:CreateCheckbox(parent,
        "useCharProfile",
        "Charakter-spezifisches Profil",
        "Verwendet ein separates Profil für diesen Charakter",
        20, y,
        function(val) 
            db.useCharProfile = val
            if val then addon:SwitchToCharSpecProfile() end
        end
    )
    y = y - 30
    
    -- Checkbox: Use Spec Profile
    y = self:CreateCheckbox(parent,
        "useSpecProfile",
        "Spezialisierung-spezifisches Profil",
        "Verwendet ein separates Profil für die aktuelle Spezialisierung",
        20, y,
        function(val) 
            db.useSpecProfile = val
            if val then addon:SwitchToCharSpecProfile() end
        end
    )
    y = y - 40
    
    -- Reset button
    local resetBtn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    resetBtn:SetPoint("TOPLEFT", 20, y)
    resetBtn:SetSize(180, 28)
    resetBtn:SetText(L["Reset Settings"])
    resetBtn:SetScript("OnClick", function()
        StaticPopup_Show("ONE4ALL_RESET_CONFIRM")
    end)
    
    -- Register static popup
    StaticPopupDialogs["ONE4ALL_RESET_CONFIRM"] = {
        text = L["Are you sure you want to reset all settings?"],
        button1 = L["Yes"],
        button2 = L["No"],
        OnAccept = function()
            addon:ResetSettings()
            self:RefreshAllTabs()
        end,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        preferredIndex = 3,
    }
    
    y = y - 50
    
    -- Version info
    local versionText = parent:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    versionText:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", 10, 10)
    versionText:SetText(L["Version Info"]:format(addon.version or "1.2.0"))
end

-- ============================================
-- TAB 5: PROFILE
-- ============================================
function Options:CreateProfilesTab(parent)
    local y = -10
    
    local header = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    header:SetPoint("TOPLEFT", 10, y)
    header:SetText(L["Profiles"])
    y = y - 30
    
    -- Current profile display
    local currentProfileText = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    currentProfileText:SetPoint("TOPLEFT", 20, y)
    currentProfileText:SetText(L["Current Profile"]:format("|cffffffff" .. (One4AllDB.currentProfile or "Default") .. "|r"))
    parent.currentProfileText = currentProfileText
    y = y - 40
    
    -- Char/Spec Profile Info
    local charKey = addon.charKey or (UnitName("player") .. "-" .. GetRealmName())
    local specIndex = addon.specIndex or (GetSpecialization() or 1)
    local specName = select(2, GetSpecializationInfo(specIndex)) or "Unbekannt"
    
    local charInfoText = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    charInfoText:SetPoint("TOPLEFT", 20, y)
    charInfoText:SetText("Charakter: |cffffffff" .. charKey .. "|r | Spezialisierung: |cffffffff" .. specName .. " (" .. specIndex .. ")|r")
    y = y - 30
    
    -- Character Profile Assignment
    y = self:CreateSectionHeader(parent, "Charakter-Profil", 10, y)
    y = y - 10
    
    local charProfileLabel = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    charProfileLabel:SetPoint("TOPLEFT", 20, y)
    charProfileLabel:SetText("Profil für diesen Charakter:")
    y = y - 25
    
    local charProfileDropdown = CreateFrame("Frame", nil, parent, "UIDropDownMenuTemplate")
    charProfileDropdown:SetPoint("TOPLEFT", 20, y)
    UIDropDownMenu_SetWidth(charProfileDropdown, 200)
    
    local function InitializeCharProfileDropdown(self, level)
        local info = UIDropDownMenu_CreateInfo()
        info.text = L["Default"]
        info.value = "Default"
        info.func = function(button)
            UIDropDownMenu_SetSelectedValue(charProfileDropdown, button.value)
            addon:SetCharProfile(button.value)
        end
        info.checked = (One4AllDB.charProfiles[charKey] == "Default" or not One4AllDB.charProfiles[charKey])
        UIDropDownMenu_AddButton(info)
        
        for name, _ in pairs(One4AllDB.profiles) do
            if name ~= "Default" then
                info.text = name
                info.value = name
                info.func = function(button)
                    UIDropDownMenu_SetSelectedValue(charProfileDropdown, button.value)
                    addon:SetCharProfile(button.value)
                end
                info.checked = (One4AllDB.charProfiles[charKey] == name)
                UIDropDownMenu_AddButton(info)
            end
        end
    end
    
    UIDropDownMenu_Initialize(charProfileDropdown, InitializeCharProfileDropdown)
    UIDropDownMenu_SetSelectedValue(charProfileDropdown, One4AllDB.charProfiles[charKey] or "Default")
    
    y = y - 40
    
    -- Spec Profile Assignment
    y = self:CreateSectionHeader(parent, "Spezialisierung-Profil (Spec " .. specIndex .. ")", 10, y)
    y = y - 10
    
    local specProfileLabel = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    specProfileLabel:SetPoint("TOPLEFT", 20, y)
    specProfileLabel:SetText("Profil für diese Spezialisierung:")
    y = y - 25
    
    local specProfileDropdown = CreateFrame("Frame", nil, parent, "UIDropDownMenuTemplate")
    specProfileDropdown:SetPoint("TOPLEFT", 20, y)
    UIDropDownMenu_SetWidth(specProfileDropdown, 200)
    
    local function InitializeSpecProfileDropdown(self, level)
        local info = UIDropDownMenu_CreateInfo()
        info.text = L["Default"]
        info.value = "Default"
        info.func = function(button)
            UIDropDownMenu_SetSelectedValue(specProfileDropdown, button.value)
            addon:SetSpecProfile(specIndex, button.value)
        end
        info.checked = (One4AllDB.specProfiles[specIndex] == "Default" or not One4AllDB.specProfiles[specIndex])
        UIDropDownMenu_AddButton(info)
        
        for name, _ in pairs(One4AllDB.profiles) do
            if name ~= "Default" then
                info.text = name
                info.value = name
                info.func = function(button)
                    UIDropDownMenu_SetSelectedValue(specProfileDropdown, button.value)
                    addon:SetSpecProfile(specIndex, button.value)
                end
                info.checked = (One4AllDB.specProfiles[specIndex] == name)
                UIDropDownMenu_AddButton(info)
            end
        end
    end
    
    UIDropDownMenu_Initialize(specProfileDropdown, InitializeSpecProfileDropdown)
    UIDropDownMenu_SetSelectedValue(specProfileDropdown, One4AllDB.specProfiles[specIndex] or "Default")
    
    y = y - 50
    
    -- New profile name input
    local nameLabel = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    nameLabel:SetPoint("TOPLEFT", 20, y)
    nameLabel:SetText(L["New Profile"])
    y = y - 25
    
    local nameEditBox = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    nameEditBox:SetPoint("TOPLEFT", 20, y)
    nameEditBox:SetSize(200, 30)
    nameEditBox:SetAutoFocus(false)
    nameEditBox:SetMaxLetters(30)
    parent.newProfileNameEditBox = nameEditBox
    
    local createBtn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    createBtn:SetPoint("LEFT", nameEditBox, "RIGHT", 10, 0)
    createBtn:SetSize(100, 28)
    createBtn:SetText(L["Create"])
    createBtn:SetScript("OnClick", function()
        local name = nameEditBox:GetText()
        if name and name ~= "" then
            Options:CreateProfile(name)
            nameEditBox:SetText("")
        end
    end)
    y = y - 50
    
    -- Profile list
    local listLabel = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    listLabel:SetPoint("TOPLEFT", 20, y)
    listLabel:SetText(L["Available Profiles"])
    y = y - 30
    
    local scrollFrame = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
    scrollFrame:SetPoint("TOPLEFT", 20, y)
    scrollFrame:SetSize(400, 200)
    
    local scrollChild = CreateFrame("Frame")
    scrollChild:SetSize(380, 1)
    scrollFrame:SetScrollChild(scrollChild)
    parent.profileScrollChild = scrollChild
    
    parent.Refresh = function() self:RefreshProfilesTab(parent) end
end

function Options:RefreshProfilesTab(parent)
    if not One4AllDB or not One4AllDB.profiles then return end
    
    -- Update current profile text
    if parent.currentProfileText then
        parent.currentProfileText:SetText(L["Current Profile"]:format("|cffffffff" .. (One4AllDB.currentProfile or "Default") .. "|r"))
    end
    
    -- Update char/spec dropdowns (they re-initialize on show)
    
    -- Clear and rebuild profile list
    local scrollChild = parent.profileScrollChild
    for _, child in ipairs({scrollChild:GetChildren()}) do
        child:Hide()
        child:SetParent(nil)
    end
    
    local y = -5
    for name, profileData in pairs(One4AllDB.profiles) do
        local btn = CreateFrame("Button", nil, scrollChild, "UIPanelButtonTemplate")
        btn:SetPoint("TOPLEFT", 5, y)
        btn:SetSize(370, 28)
        local label = name == One4AllDB.currentProfile and "|cff00ff00" .. name .. " " .. L["Active"] .. "|r" or name
        btn:SetText(label)
        btn.profileName = name
        btn:SetScript("OnClick", function(self)
            if self.profileName ~= One4AllDB.currentProfile then
                Options:SwitchProfile(self.profileName)
            end
        end)
        
        -- Delete button (not for Default)
        if name ~= "Default" then
            local delBtn = CreateFrame("Button", nil, btn, "UIPanelCloseButton")
            delBtn:SetPoint("RIGHT", -5, 0)
            delBtn:SetSize(20, 20)
            delBtn.profileName = name
            delBtn:SetScript("OnClick", function(self)
                StaticPopup_Show("ONE4ALL_DELETE_PROFILE", self.profileName)
            end)
        end
        
        y = y - 32
    end
    
    scrollChild:SetHeight(math.max(1, math.abs(y) + 10))
    
    -- Delete profile popup
    StaticPopupDialogs["ONE4ALL_DELETE_PROFILE"] = {
        text = L["Delete Profile Confirm"],
        button1 = L["Yes"],
        button2 = L["No"],
        OnAccept = function(self, data)
            Options:DeleteProfile(data)
        end,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        preferredIndex = 3,
    }
end

function Options:CreateProfile(name)
    if One4AllDB.profiles[name] then
        print("|cff00ff00One4All|r " .. L["Profile Exists"]:format(name))
        return
    end
    One4AllDB.profiles[name] = CopyTable(addon.defaults.profile)
    print("|cff00ff00One4All|r " .. L["Profile Created"]:format(name))
    self:RefreshProfilesTab(optionsFrame.contentFrames[5])
end

function Options:SwitchProfile(name)
    if not One4AllDB.profiles[name] then return end
    One4AllDB.currentProfile = name
    addon.db = One4AllDB.profiles[name]
    db = addon.db.profile
    addon.Nameplates:UpdateAllNameplates()
    addon.Castbars:RefreshAll()
    print("|cff00ff00One4All|r " .. L["Profile Switched"]:format(name))
    self:RefreshProfilesTab(optionsFrame.contentFrames[5])
    self:RefreshAllTabs()
end

function Options:DeleteProfile(name)
    if name == "Default" then return end
    if name == One4AllDB.currentProfile then
        self:SwitchProfile("Default")
    end
    -- Also remove from char/spec assignments
    for charKey, profileName in pairs(One4AllDB.charProfiles) do
        if profileName == name then
            One4AllDB.charProfiles[charKey] = nil
        end
    end
    for specIndex, profileName in pairs(One4AllDB.specProfiles) do
        if profileName == name then
            One4AllDB.specProfiles[specIndex] = nil
        end
    end
    One4AllDB.profiles[name] = nil
    print("|cff00ff00One4All|r " .. L["Profile Deleted"]:format(name))
    self:RefreshProfilesTab(optionsFrame.contentFrames[5])
end

-- ============================================
-- HELPER: UI ELEMENT CREATION
-- ============================================
function Options:CreateSectionHeader(parent, text, x, y)
    local header = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    header:SetPoint("TOPLEFT", x, y)
    header:SetText("|cffffd100" .. text .. "|r")
    -- Divider line
    local line = parent:CreateTexture(nil, "ARTWORK")
    line:SetPoint("TOPLEFT", x, y - 18)
    line:SetPoint("TOPRIGHT", -10, y - 18)
    line:SetHeight(1)
    line:SetColorTexture(1, 0.82, 0, 0.5)
    return y - 22
end

function Options:CreateCheckbox(parent, key, label, tooltip, x, y, onChange)
    local cb = CreateFrame("CheckButton", nil, parent, "InterfaceOptionsCheckButtonTemplate")
    cb:SetPoint("TOPLEFT", x, y)
    cb.Text:SetText(label)
    cb.settingKey = key
    cb.tooltipText = tooltip
    cb.isCastbarSetting = (key == "enabled" or key == "hideBlizzardCastbars" or key == "showCastTime" or key == "showSpellIcon" or key == "showShieldIcon")
    cb.isGeneralSetting = (key == "enabled" or key == "debugMode" or key == "lockNameplates" or key == "useCharProfile" or key == "useSpecProfile")
    cb:SetScript("OnClick", function(self)
        local checked = self:GetChecked()
        local targetDB = db
        if self.isCastbarSetting then
            targetDB = db.castbars
        elseif self.isGeneralSetting then
            targetDB = db
        else
            targetDB = db.nameplates
        end
        targetDB[key] = checked
        if onChange then onChange(checked) end
    end)
    cb:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.tooltipText, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    cb:SetScript("OnLeave", GameTooltip_Hide)
    
    -- Set initial checked state
    local targetDB = db
    if cb.isCastbarSetting then
        targetDB = db.castbars
    elseif cb.isGeneralSetting then
        targetDB = db
    else
        targetDB = db.nameplates
    end
    cb:SetChecked(targetDB[key])
    return y
end

function Options:CreateSlider(parent, key, label, tooltip, x, y, minVal, maxVal, step, onChange)
    local slider = CreateFrame("Slider", nil, parent, "OptionsSliderTemplate")
    slider:SetPoint("TOPLEFT", x, y)
    slider:SetWidth(300)
    slider:SetMinMaxValues(minVal, maxVal)
    slider:SetValueStep(step)
    slider:SetObeyStepOnDrag(true)
    slider.Text:SetText(label)
    slider.Low:SetText(tostring(minVal))
    slider.High:SetText(tostring(maxVal))
    slider.settingKey = key
    slider.tooltipText = tooltip
    slider.isCastbarSetting = (key == "height" or key == "width")
    slider:SetScript("OnValueChanged", function(self, value)
        local stepped = math.floor(value / step + 0.5) * step
        self.Value:SetText(stepped)
        local targetDB = self.isCastbarSetting and db.castbars or db.nameplates
        targetDB[key] = stepped
        if onChange then onChange(stepped) end
    end)
    slider:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.tooltipText, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    slider:SetScript("OnLeave", GameTooltip_Hide)
    
    local targetDB = slider.isCastbarSetting and db.castbars or db.nameplates
    slider:SetValue(targetDB[key] or minVal)
    return y
end

function Options:CreateDropdown(parent, key, label, tooltip, x, y, items, onChange)
    local dropdown = CreateFrame("Frame", nil, parent, "UIDropDownMenuTemplate")
    dropdown:SetPoint("TOPLEFT", x - 15, y + 5)
    UIDropDownMenu_SetWidth(dropdown, 200)
    
    local labelText = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    labelText:SetPoint("BOTTOMLEFT", dropdown, "TOPLEFT", 20, 2)
    labelText:SetText(label)
    
    local isCastbarSetting = (key == "position" or key == "font" or key == "texture")
    local isGeneralSetting = (key == "useCharProfile" or key == "useSpecProfile")
    
    local function Initialize(self, level)
        local info = UIDropDownMenu_CreateInfo()
        for _, item in ipairs(items) do
            info.text = item
            info.value = item
            info.func = function(button)
                UIDropDownMenu_SetSelectedValue(dropdown, button.value)
                local targetDB = isCastbarSetting and db.castbars or (isGeneralSetting and db or db.nameplates)
                targetDB[key] = button.value
                if onChange then onChange(button.value) end
            end
            local targetDB = isCastbarSetting and db.castbars or (isGeneralSetting and db or db.nameplates)
            info.checked = (targetDB[key] == item)
            UIDropDownMenu_AddButton(info)
        end
    end
    
    UIDropDownMenu_Initialize(dropdown, Initialize)
    local targetDB = isCastbarSetting and db.castbars or (isGeneralSetting and db or db.nameplates)
    UIDropDownMenu_SetSelectedValue(dropdown, targetDB[key] or items[1])
    
    return y
end

function Options:CreateColorPicker(parent, key, label, tooltip, x, y, onChange)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(24, 24)
    btn:SetPoint("TOPLEFT", x, y)
    
    local texture = btn:CreateTexture(nil, "BACKGROUND")
    texture:SetAllPoints()
    texture:SetColorTexture(1, 1, 1)
    btn.texture = texture
    
    local border = btn:CreateTexture(nil, "BORDER")
    border:SetPoint("TOPLEFT", -1, 1)
    border:SetPoint("BOTTOMRIGHT", 1, -1)
    border:SetColorTexture(0.5, 0.5, 0.5)
    
    local labelText = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    labelText:SetPoint("LEFT", btn, "RIGHT", 8, 0)
    labelText:SetText(label)
    
    local isAggroColor = key == "lowColor" or key == "mediumColor" or key == "highColor"
    local isCastbarColor = key == "casting" or key == "channeling" or key == "uninterruptible"
    
    local color
    if isAggroColor then
        color = db.aggro.colors[key:gsub("Color$", "")]
    elseif isCastbarColor then
        color = db.castbars.colors[key]
    else
        color = db.nameplates[key]
    end
    color = color or {1, 1, 1}
    texture:SetColorTexture(unpack(color))
    
    btn.tooltipText = tooltip
    btn.settingKey = key
    btn.isAggroColor = isAggroColor
    btn.isCastbarColor = isCastbarColor
    
    btn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.tooltipText, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", GameTooltip_Hide)
    
    btn:SetScript("OnClick", function(self)
        local r, g, b = unpack(color)
        ColorPickerFrame:SetColorRGB(r, g, b)
        ColorPickerFrame.hasOpacity = false
        ColorPickerFrame.previousValues = {r, g, b}
        ColorPickerFrame.func = function()
            local nr, ng, nb = ColorPickerFrame:GetColorRGB()
            color = {nr, ng, nb}
            texture:SetColorTexture(nr, ng, nb)
            if self.isAggroColor then
                local colorKey = key:gsub("Color$", "")
                db.aggro.colors[colorKey] = {nr, ng, nb}
            elseif self.isCastbarColor then
                db.castbars.colors[key] = {nr, ng, nb}
            else
                db.nameplates[key] = {nr, ng, nb}
            end
            if onChange then onChange(nr, ng, nb) end
        end
        ColorPickerFrame.cancelFunc = function(prev)
            local pr, pg, pb = unpack(prev)
            color = {pr, pg, pb}
            texture:SetColorTexture(pr, pg, pb)
            if self.isAggroColor then
                local colorKey = key:gsub("Color$", "")
                db.aggro.colors[colorKey] = {pr, pg, pb}
            elseif self.isCastbarColor then
                db.castbars.colors[key] = {pr, pg, pb}
            else
                db.nameplates[key] = {pr, pg, pb}
            end
            if onChange then onChange(pr, pg, pb) end
        end
        ColorPickerFrame:Hide()
        ColorPickerFrame:Show()
    end)
    
    return y
end

-- Slash commands
function Options:RegisterSlashCommands()
    SLASH_ONE4ALL1 = "/one4all"
    SLASH_ONE4ALL2 = "/14a"
    SlashCmdList["ONE4ALL"] = function(msg)
        msg = msg:lower()
        if msg == "config" or msg == "options" or msg == "" then
            self:Toggle()
        elseif msg == "reset" then
            StaticPopup_Show("ONE4ALL_RESET_CONFIRM")
        else
            print("|cff00ff00One4All|r " .. L["Slash Help"])
            print(L["Slash Config"])
            print(L["Slash Reset"])
        end
    end
end

-- Initialize on PLAYER_LOGIN
addon:RegisterEvent("PLAYER_LOGIN", function()
    if Options.Initialize then
        Options:Initialize()
    end
end)