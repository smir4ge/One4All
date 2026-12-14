-- One4All Options Module - Tabbed Configuration UI
local addonName, addon = ...
addon.Options = addon.Options or {}
local Options = addon.Options

local db -- reference to addon.db.profile
local optionsFrame
local tabs = {}
local currentTab = "nameplates"

-- Tab definitions
local tabData = {
    {
        id = "nameplates",
        name = "Namensplaketten",
        icon = "Interface\\Icons\\INV_Misc_Head_Dragon_01",
        create = function(parent) Options:CreateNameplatesTab(parent) end
    },
    {
        id = "aggro",
        name = "Aggro-Schwellen",
        icon = "Interface\\Icons\\Spell_Shadow_ShadowWordPain",
        create = function(parent) Options:CreateAggroTab(parent) end
    },
    {
        id = "general",
        name = "Allgemein",
        icon = "Interface\\Icons\\INV_Misc_Gear_01",
        create = function(parent) Options:CreateGeneralTab(parent) end
    },
    {
        id = "profiles",
        name = "Profile",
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
    optionsFrame.title:SetText("|cff00ff00One4All|r - Konfiguration")
    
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
    header:SetText("Namensplaketten-Einstellungen")
    y = y - 30
    
    -- Section: Anzeige
    y = self:CreateSectionHeader(parent, "Anzeige", 10, y)
    y = y - 10
    
    -- Checkbox: Aggro %
    y = self:CreateCheckbox(parent, 
        "showAggroPercent", 
        "Aggro-Prozent anzeigen",
        "Zeigt den aktuellen Aggro-Wert in Prozent über der Namensplakette an",
        20, y,
        function(val) db.nameplates.showAggroPercent = val; addon.Nameplates:UpdateAllNameplates() end
    )
    y = y - 30
    
    -- Checkbox: Health Numbers
    y = self:CreateCheckbox(parent,
        "showHealthNumbers",
        "Lebenspunkte als Zahlen anzeigen",
        "Zeigt aktuelle/maximale Lebenspunkte als formatierte Zahlen (z.B. 1.2M / 5.0M)",
        20, y,
        function(val) db.nameplates.showHealthNumbers = val; addon.Nameplates:UpdateAllNameplates() end
    )
    y = y - 30
    
    -- Checkbox: Health Percent
    y = self:CreateCheckbox(parent,
        "showHealthPercent",
        "Lebenspunkte als Prozent anzeigen",
        "Zeigt die Lebenspunkte zusätzlich als Prozentwert in Klammern (z.B. (24%))",
        20, y,
        function(val) db.nameplates.showHealthPercent = val; addon.Nameplates:UpdateAllNameplates() end
    )
    y = y - 30
    
    -- Checkbox: Stack Nameplates
    y = self:CreateCheckbox(parent,
        "stackNameplates",
        "Namensplaketten im Kampf stapeln",
        "Stapelt alle gegnerischen Namensplaketten im Kampf vertikal übereinander (nicht überlappend, klickbar)",
        20, y,
        function(val) db.nameplates.stackNameplates = val; addon.Nameplates:UpdateAllNameplates() end
    )
    y = y - 30
    
    -- Slider: Stack Offset
    y = self:CreateSlider(parent,
        "stackOffset",
        "Stapel-Abstand (Pixel)",
        "Vertikaler Abstand zwischen gestapelten Namensplaketten",
        20, y,
        20, 100, 5,
        function(val) db.nameplates.stackOffset = val; addon.Nameplates:UpdateAllNameplates() end
    )
    y = y - 40
    
    -- Section: Erscheinungsbild
    y = self:CreateSectionHeader(parent, "Erscheinungsbild", 10, y)
    y = y - 10
    
    -- Dropdown: Font
    y = self:CreateDropdown(parent,
        "nameplateFont",
        "Schriftart",
        "Schriftart für die Zusatztexte auf Namensplaketten",
        20, y,
        {"GameFontNormalSmall", "GameFontNormal", "GameFontNormalLarge", "NumberFontNormalSmall", "NumberFontNormal"},
        function(val) db.nameplates.nameplateFont = val; addon.Nameplates:UpdateAllNameplates() end
    )
    y = y - 40
    
    -- Color pickers for text colors
    y = self:CreateColorPicker(parent,
        "aggroTextColor",
        "Aggro-Text Farbe (Standard)",
        "Standardfarbe für Aggro-Text wenn keine Bedrohung vorliegt",
        20, y,
        function(r,g,b) db.nameplates.aggroTextColor = {r,g,b}; addon.Nameplates:UpdateAllNameplates() end
    )
    y = y - 35
    
    y = self:CreateColorPicker(parent,
        "healthTextColor",
        "Lebenspunkte-Text Farbe",
        "Farbe für die Lebenspunkte-Anzeige",
        20, y,
        function(r,g,b) db.nameplates.healthTextColor = {r,g,b}; addon.Nameplates:UpdateAllNameplates() end
    )
    y = y - 40
    
    -- Section: Verhalten
    y = self:CreateSectionHeader(parent, "Verhalten", 10, y)
    y = y - 10
    
    -- Checkbox: Only in Combat
    y = self:CreateCheckbox(parent,
        "onlyInCombat",
        "Nur im Kampf anzeigen",
        "Blendet die Zusatzinformationen außerhalb des Kampfes aus",
        20, y,
        function(val) db.nameplates.onlyInCombat = val; addon.Nameplates:UpdateAllNameplates() end
    )
    y = y - 30
    
    -- Checkbox: Click Through
    y = self:CreateCheckbox(parent,
        "clickThrough",
        "Klick-Durchreichung deaktivieren",
        "Macht gestapelte Namensplaketten klickbar (Linksklick = Ziel auswählen)",
        20, y,
        function(val) db.nameplates.clickThrough = val; addon.Nameplates:UpdateAllNameplates() end
    )
    y = y - 30
    
    -- Checkbox: Show on Friendly
    y = self:CreateCheckbox(parent,
        "showOnFriendly",
        "Auch bei freundlichen Einheiten anzeigen",
        "Aktiviert die Anzeigen auch für freundliche Namensplaketten (Standard: nur Gegner)",
        20, y,
        function(val) db.nameplates.showOnFriendly = val; addon.Nameplates:UpdateAllNameplates() end
    )
    
    -- Store refresh function
    parent.Refresh = function() self:RefreshNameplatesTab(parent) end
end

function Options:RefreshNameplatesTab(parent)
    -- Update checkbox states
    for _, child in ipairs({parent:GetChildren()}) do
        if child:GetObjectType() == "CheckButton" and child.settingKey then
            child:SetChecked(db.nameplates[child.settingKey])
        elseif child:GetObjectType() == "Slider" and child.settingKey then
            child:SetValue(db.nameplates[child.settingKey])
        end
    end
end

-- ============================================
-- TAB 2: AGGRO-SCHWELLEN
-- ============================================
function Options:CreateAggroTab(parent)
    local y = -10
    
    local header = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    header:SetPoint("TOPLEFT", 10, y)
    header:SetText("Aggro-Schwellenwerte & Farben")
    y = y - 30
    
    -- Low Threshold
    y = self:CreateSlider(parent,
        "lowThreshold",
        "Niedriger Schwellenwert (%)",
        "Ab diesem Wert wechselt die Farbe von Grün zu Gelb",
        20, y,
        10, 90, 5,
        function(val) db.aggro.lowThreshold = val; addon.Nameplates:UpdateAllNameplates() end
    )
    y = y - 40
    
    -- High Threshold
    y = self:CreateSlider(parent,
        "highThreshold",
        "Hoher Schwellenwert (%)",
        "Ab diesem Wert wechselt die Farbe von Gelb zu Rot",
        20, y,
        10, 99, 5,
        function(val) db.aggro.highThreshold = val; addon.Nameplates:UpdateAllNameplates() end
    )
    y = y - 40
    
    -- Color pickers
    y = self:CreateColorPicker(parent,
        "lowColor",
        "Farbe: Niedrig (Sicher)",
        "Farbe wenn Aggro unter niedrigem Schwellenwert",
        20, y,
        function(r,g,b) db.aggro.colors.low = {r,g,b}; addon.Nameplates:UpdateAllNameplates() end
    )
    y = y - 35
    
    y = self:CreateColorPicker(parent,
        "mediumColor",
        "Farbe: Mittel (Warnung)",
        "Farbe wenn Aggro zwischen niedrigem und hohem Schwellenwert",
        20, y,
        function(r,g,b) db.aggro.colors.medium = {r,g,b}; addon.Nameplates:UpdateAllNameplates() end
    )
    y = y - 35
    
    y = self:CreateColorPicker(parent,
        "highColor",
        "Farbe: Hoch (Gefahr)",
        "Farbe wenn Aggro über hohem Schwellenwert",
        20, y,
        function(r,g,b) db.aggro.colors.high = {r,g,b}; addon.Nameplates:UpdateAllNameplates() end
    )
    y = y - 35
    
    -- Preview
    local previewLabel = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    previewLabel:SetPoint("TOPLEFT", 20, y)
    previewLabel:SetText("Vorschau:")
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
-- TAB 3: ALLGEMEIN
-- ============================================
function Options:CreateGeneralTab(parent)
    local y = -10
    
    local header = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    header:SetPoint("TOPLEFT", 10, y)
    header:SetText("Allgemeine Einstellungen")
    y = y - 30
    
    -- Enable/Disable Addon
    y = self:CreateCheckbox(parent,
        "enabled",
        "Addon aktivieren",
        "Schaltet das gesamte Addon ein/aus",
        20, y,
        function(val) 
            db.enabled = val
            if val then addon.Nameplates:Enable() else addon.Nameplates:Disable() end
        end
    )
    y = y - 30
    
    -- Debug Mode
    y = self:CreateCheckbox(parent,
        "debugMode",
        "Debug-Modus",
        "Zeigt Debug-Informationen im Chat-Fenster an",
        20, y,
        function(val) db.debugMode = val end
    )
    y = y - 30
    
    -- Lock Nameplates
    y = self:CreateCheckbox(parent,
        "lockNameplates",
        "Namensplaketten position sperren",
        "Verhindert versehentliches Verschieben der Namensplaketten",
        20, y,
        function(val) db.lockNameplates = val end
    )
    y = y - 40
    
    -- Reset button
    local resetBtn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    resetBtn:SetPoint("TOPLEFT", 20, y)
    resetBtn:SetSize(180, 28)
    resetBtn:SetText("Auf Standardwerte zurücksetzen")
    resetBtn:SetScript("OnClick", function()
        StaticPopup_Show("ONE4ALL_RESET_CONFIRM")
    end)
    
    -- Register static popup
    StaticPopupDialogs["ONE4ALL_RESET_CONFIRM"] = {
        text = "Alle Einstellungen auf Standardwerte zurücksetzen?",
        button1 = "Ja",
        button2 = "Nein",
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
    versionText:SetText("One4All v" .. (addon.version or "1.1.0") .. " | WoW Forever / Classic Era")
end

-- ============================================
-- TAB 4: PROFILE
-- ============================================
function Options:CreateProfilesTab(parent)
    local y = -10
    
    local header = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    header:SetPoint("TOPLEFT", 10, y)
    header:SetText("Profil-Verwaltung")
    y = y - 30
    
    -- Current profile display
    local currentProfileText = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    currentProfileText:SetPoint("TOPLEFT", 20, y)
    currentProfileText:SetText("Aktuelles Profil: |cffffffff" .. (One4AllDB.currentProfile or "Default") .. "|r")
    parent.currentProfileText = currentProfileText
    y = y - 40
    
    -- New profile name input
    local nameLabel = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    nameLabel:SetPoint("TOPLEFT", 20, y)
    nameLabel:SetText("Neues Profil erstellen:")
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
    createBtn:SetText("Erstellen")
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
    listLabel:SetText("Verfügbare Profile:")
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
        parent.currentProfileText:SetText("Aktuelles Profil: |cffffffff" .. (One4AllDB.currentProfile or "Default") .. "|r")
    end
    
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
        local label = name == One4AllDB.currentProfile and "|cff00ff00" .. name .. " (aktiv)|r" or name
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
        text = "Profil '%s' wirklich löschen?",
        button1 = "Ja",
        button2 = "Nein",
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
        print("|cff00ff00One4All|r Profil '" .. name .. "' existiert bereits.")
        return
    end
    One4AllDB.profiles[name] = CopyTable(addon.defaults.profile)
    print("|cff00ff00One4All|r Profil '" .. name .. "' erstellt.")
    self:RefreshProfilesTab(optionsFrame.contentFrames[4])
end

function Options:SwitchProfile(name)
    if not One4AllDB.profiles[name] then return end
    One4AllDB.currentProfile = name
    addon.db = One4AllDB.profiles[name]
    db = addon.db.profile
    addon.Nameplates:UpdateAllNameplates()
    print("|cff00ff00One4All|r Profil gewechselt zu: " .. name)
    self:RefreshProfilesTab(optionsFrame.contentFrames[4])
    self:RefreshAllTabs()
end

function Options:DeleteProfile(name)
    if name == "Default" then return end
    if name == One4AllDB.currentProfile then
        self:SwitchProfile("Default")
    end
    One4AllDB.profiles[name] = nil
    print("|cff00ff00One4All|r Profil '" .. name .. "' gelöscht.")
    self:RefreshProfilesTab(optionsFrame.contentFrames[4])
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
    cb:SetScript("OnClick", function(self)
        local checked = self:GetChecked()
        db.nameplates[key] = checked
        if onChange then onChange(checked) end
    end)
    cb:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.tooltipText, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    cb:SetScript("OnLeave", GameTooltip_Hide)
    cb:SetChecked(db.nameplates[key])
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
    slider:SetScript("OnValueChanged", function(self, value)
        local stepped = math.floor(value / step + 0.5) * step
        self.Value:SetText(stepped)
        db.nameplates[key] = stepped
        if onChange then onChange(stepped) end
    end)
    slider:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.tooltipText, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    slider:SetScript("OnLeave", GameTooltip_Hide)
    slider:SetValue(db.nameplates[key] or minVal)
    return y
end

function Options:CreateDropdown(parent, key, label, tooltip, x, y, items, onChange)
    local dropdown = CreateFrame("Frame", nil, parent, "UIDropDownMenuTemplate")
    dropdown:SetPoint("TOPLEFT", x - 15, y + 5)
    UIDropDownMenu_SetWidth(dropdown, 200)
    
    local labelText = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    labelText:SetPoint("BOTTOMLEFT", dropdown, "TOPLEFT", 20, 2)
    labelText:SetText(label)
    
    local function Initialize(self, level)
        local info = UIDropDownMenu_CreateInfo()
        for _, item in ipairs(items) do
            info.text = item
            info.value = item
            info.func = function(button)
                UIDropDownMenu_SetSelectedValue(dropdown, button.value)
                db.nameplates[key] = button.value
                if onChange then onChange(button.value) end
            end
            info.checked = (db.nameplates[key] == item)
            UIDropDownMenu_AddButton(info)
        end
    end
    
    UIDropDownMenu_Initialize(dropdown, Initialize)
    UIDropDownMenu_SetSelectedValue(dropdown, db.nameplates[key] or items[1])
    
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
    
    local color = db.aggro and db.aggro.colors and db.aggro.colors[key] or db.nameplates[key] or {1, 1, 1}
    texture:SetColorTexture(unpack(color))
    
    btn.tooltipText = tooltip
    btn.settingKey = key
    btn.isAggroColor = db.aggro and db.aggro.colors and db.aggro.colors[key] ~= nil
    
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
                db.aggro.colors[key] = {nr, ng, nb}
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
                db.aggro.colors[key] = {pr, pg, pb}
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
            print("|cff00ff00One4All|r Befehle:")
            print("  /one4all          - Konfiguration öffnen/schließen")
            print("  /one4all config   - Konfiguration öffnen")
            print("  /one4all reset    - Alle Einstellungen zurücksetzen")
        end
    end
end

-- Initialize on PLAYER_LOGIN
addon:RegisterEvent("PLAYER_LOGIN", function()
    if Options.Initialize then
        Options:Initialize()
    end
end)