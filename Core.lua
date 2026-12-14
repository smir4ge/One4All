-- One4All Core Addon Initialization
local addonName, addon = ...
addon = addon or {}
_G[addonName] = addon

addon.name = "One4All"
addon.version = "1.7.0"
addon.events = CreateFrame("Frame")

-- Castbar defaults (defined here to avoid circular dependency)
local castbarDefaults = {
    enabled = true,
    height = 8,
    width = 0,
    position = "Below",
    showCastTime = true,
    showSpellIcon = true,
    showShieldIcon = true,
    hideBlizzardCastbars = true,
    colors = {
        casting = {1, 0.7, 0},
        channeling = {0, 0.5, 1},
        uninterruptible = {0.8, 0.8, 0.8},
    },
    font = "GameFontNormalSmall",
    texture = "Interface\\TargetingFrame\\UI-StatusBar",
}

-- Debuff defaults
local debuffDefaults = {
    enabled = true,
    maxIcons = 5,
    iconSize = 20,
    iconSpacing = 2,
    growthDirection = "RIGHT",
    anchorPoint = "BOTTOM",
    relativePoint = "TOP",
    xOffset = 0,
    yOffset = 4,
    showOnlyDispellable = false,
    showOnlyPlayerCast = false,
    filterMode = "Blacklist",
    customSpells = {},
    showCooldown = true,
    showStackCount = true,
    cooldownFontSize = 11,
    stackFontSize = 11,
    borderColor = {0, 0, 0, 1},
    showBorder = true,
}

-- AH Scanner defaults
local ahScannerDefaults = {
    enabled = true,
    autoScanAtAH = true,
    showInTooltip = true,
    showVendorPrice = true,
    showAHPrice = true,
    showProfit = true,
    minQuality = 1,
    minItemLevel = 0,
    scanInterval = 2,
    priceSource = "market",
    ignoreSoulbound = true,
    ignoreConjured = true,
    showTotalValue = true,
}

-- MoveMode defaults
local moveModeDefaults = {
    enabled = true,
    showHiddenInMoveMode = true,
    snapToGrid = false,
    gridSize = 10,
    showCoordinates = true,
    lockInCombat = true,
    positions = {},
}

-- DamageMeter defaults
local damageMeterDefaults = {
    enabled = true,
    showWindow = true,
    windowWidth = 250,
    windowHeight = 300,
    maxEntries = 10,
    showDPS = true,
    showDamage = true,
    showPercent = true,
    showPetDamage = true,
    mergePetDamage = false,
    resetOnNewFight = true,
    resetOnJoinGroup = false,
    showInTooltip = true,
    font = "GameFontNormalSmall",
    texture = "Interface\\TargetingFrame\\UI-StatusBar",
    backdrop = {
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 12,
        insets = {left = 3, right = 3, top = 3, bottom = 3},
    },
    colors = {
        me = {0, 1, 0},        -- Green for self
        pet = {0, 0.8, 1},     -- Cyan for pet
        party = {1, 1, 0},     -- Yellow for party
        raid = {1, 0.5, 0},    -- Orange for raid
        other = {0.7, 0.7, 0.7}, -- Gray for others
    },
}

-- BookTracker defaults
local bookTrackerDefaults = {
    enabled = true,
    showMapPins = true,
    showMinimapPins = true,
    showRoute = false,
    foundBooks = {},
}

-- LevelGuide defaults
local levelGuideDefaults = {
    enabled = true,
    guideMode = "Race", -- "Race" or "Class"
    showMapRoute = true,
}

-- Default settings
addon.defaults = {
    profile = {
        enabled = true,
        debugMode = false,
        lockNameplates = false,
        -- Character/Spec profile settings
        useCharProfile = false,
        useSpecProfile = true,
        charProfileName = "",
        specProfileNames = {
            [1] = "", -- Spec 1
            [2] = "", -- Spec 2
            [3] = "", -- Spec 3
            [4] = "", -- Spec 4
        },
        nameplates = {
            -- Anzeige
            showAggroPercent = true,
            showHealthNumbers = true,
            showHealthPercent = true,
            stackNameplates = true,
            stackOffset = 40,
            nameplateFont = "GameFontNormalSmall",
            aggroTextColor = {1, 1, 1},
            healthTextColor = {1, 1, 1},
            -- Verhalten
            onlyInCombat = false,
            clickThrough = true,
            showOnFriendly = false,
        },
        aggro = {
            lowThreshold = 50,
            highThreshold = 80,
            colors = {
                low = {0, 1, 0},
                medium = {1, 1, 0},
                high = {1, 0, 0},
            }
        },
        castbars = castbarDefaults,
        debuffs = debuffDefaults,
        ahScanner = ahScannerDefaults,
        moveMode = moveModeDefaults,
        damageMeter = damageMeterDefaults,
        bookTracker = bookTrackerDefaults,
        levelGuide = levelGuideDefaults,
    }
}

-- Initialize database
function addon:OnInitialize()
    One4AllDB = One4AllDB or {}
    One4AllDB.profiles = One4AllDB.profiles or {}
    One4AllDB.currentProfile = One4AllDB.currentProfile or "Default"
    
    -- Character/Spec profile keys
    local charKey = UnitName("player") .. "-" .. GetRealmName()
    local specIndex = GetSpecialization() or 1
    
    One4AllDB.charProfiles = One4AllDB.charProfiles or {}
    One4AllDB.specProfiles = One4AllDB.specProfiles or {}
    
    -- Determine active profile
    local activeProfile = self:GetActiveProfile(charKey, specIndex)
    
    if not One4AllDB.profiles[activeProfile] then
        One4AllDB.profiles[activeProfile] = CopyTable(self.defaults.profile)
    else
        -- Migrate: ensure all default keys exist
        self:MigrateProfile(One4AllDB.profiles[activeProfile])
    end
    
    -- Set current profile reference
    One4AllDB.currentProfile = activeProfile
    self.db = One4AllDB.profiles[activeProfile]
    
    -- Store char/spec info for later use
    self.charKey = charKey
    self.specIndex = specIndex
    
    print("|cff00ff00One4All|r v" .. self.version .. " loaded. Type /one4all for options.")
end

-- Get active profile based on char/spec settings
function addon:GetActiveProfile(charKey, specIndex)
    local profile = One4AllDB.profiles[One4AllDB.currentProfile]
    
    if profile.useCharProfile and One4AllDB.charProfiles[charKey] then
        return One4AllDB.charProfiles[charKey]
    elseif profile.useSpecProfile and One4AllDB.specProfiles[specIndex] then
        return One4AllDB.specProfiles[specIndex]
    end
    
    return One4AllDB.currentProfile
end

-- Switch to char/spec profile
function addon:SwitchToCharSpecProfile()
    local charKey = self.charKey
    local specIndex = self.specIndex
    local profile = self.db.profile
    
    local newProfile = self:GetActiveProfile(charKey, specIndex)
    
    if newProfile ~= One4AllDB.currentProfile then
        One4AllDB.currentProfile = newProfile
        
        if not One4AllDB.profiles[newProfile] then
            One4AllDB.profiles[newProfile] = CopyTable(self.defaults.profile)
        else
            self:MigrateProfile(One4AllDB.profiles[newProfile])
        end
        
        self.db = One4AllDB.profiles[newProfile]
        print("|cff00ff00One4All|r " .. L["Profile Switched"]:format(newProfile))
        
        -- Refresh all modules
        if self.Nameplates then self.Nameplates:UpdateAllNameplates() end
        if self.Castbars then self.Castbars:RefreshAll() end
        if self.Debuffs then self.Debuffs:RefreshAll() end
        if self.AHScanner then self.AHScanner:RefreshAll() end
        if self.MoveMode then self.MoveMode:RefreshAll() end
        if self.DamageMeter then self.DamageMeter:RefreshWindow() end
        if self.BookTracker then self.BookTracker:RefreshBookList() end
        if self.LevelGuide then self.LevelGuide:RefreshGuide() end
        if self.Options then self.Options:RefreshAllTabs() end
    end
end

-- Set character profile
function addon:SetCharProfile(profileName)
    local charKey = self.charKey
    One4AllDB.charProfiles[charKey] = profileName
    if self.db.profile.useCharProfile then
        self:SwitchToCharSpecProfile()
    end
end

-- Set spec profile
function addon:SetSpecProfile(specIndex, profileName)
    One4AllDB.specProfiles[specIndex] = profileName
    if self.db.profile.useSpecProfile then
        self:SwitchToCharSpecProfile()
    end
end

-- Migrate profile to add missing keys from defaults
function addon:MigrateProfile(profile)
    local function mergeDefaults(target, defaults)
        for k, v in pairs(defaults) do
            if target[k] == nil then
                if type(v) == "table" then
                    target[k] = CopyTable(v)
                else
                    target[k] = v
                end
            elseif type(v) == "table" and type(target[k]) == "table" then
                mergeDefaults(target[k], v)
            end
        end
    end
    mergeDefaults(profile, self.defaults.profile)
end

-- Event handling
function addon:RegisterEvent(event, callback)
    self.events:RegisterEvent(event)
    self.events:SetScript("OnEvent", function(_, e, ...)
        if e == event and callback then
            callback(self, ...)
        end
    end)
end

function addon:UnregisterEvent(event)
    self.events:UnregisterEvent(event)
end

-- Slash command
SLASH_ONE4ALL1 = "/one4all"
SLASH_ONE4ALL2 = "/14a"
SlashCmdList["ONE4ALL"] = function(msg)
    msg = msg:lower()
    if msg == "config" or msg == "options" or msg == "" then
        if addon.Options and addon.Options.Toggle then
            addon.Options:Toggle()
        else
            print("|cff00ff00One4All|r Options module not loaded yet.")
        end
    elseif msg == "reset" then
        StaticPopup_Show("ONE4ALL_RESET_CONFIRM")
    else
        print("|cff00ff00One4All|r Commands:")
        print("  /one4all          - Toggle configuration")
        print("  /one4all config   - Open configuration")
        print("  /one4all reset    - Reset to defaults")
    end
end

-- Reset settings (called from Options)
function addon:ResetSettings()
    One4AllDB.profiles[One4AllDB.currentProfile] = CopyTable(self.defaults.profile)
    self.db = One4AllDB.profiles[One4AllDB.currentProfile]
    print("|cff00ff00One4All|r Settings reset to defaults.")
    ReloadUI()
end

-- Utility: Deep copy table
function CopyTable(orig)
    local copy = {}
    for k, v in pairs(orig) do
        if type(v) == "table" then
            copy[k] = CopyTable(v)
        else
            copy[k] = v
        end
    end
    return copy
end

-- Initialize on ADDON_LOADED
addon:RegisterEvent("ADDON_LOADED", function(self, name)
    if name == addonName then
        self:OnInitialize()
        self:UnregisterEvent("ADDON_LOADED")
    end
end)

-- Enable modules on PLAYER_LOGIN
addon:RegisterEvent("PLAYER_LOGIN", function(self)
    self:EnableModules()
end)

-- Handle spec change
addon:RegisterEvent("PLAYER_SPECIALIZATION_CHANGED", function(self, unit)
    if unit == "player" then
        self.specIndex = GetSpecialization() or 1
        self:SwitchToCharSpecProfile()
    end
end)

function addon:EnableModules()
    -- Initialize Nameplates module
    if self.Nameplates and self.Nameplates.Enable then
        self.Nameplates:Enable()
    end
    -- Initialize Castbars module
    if self.Castbars and self.Castbars.Enable then
        self.Castbars:Enable()
    end
    -- Initialize Debuffs module
    if self.Debuffs and self.Debuffs.Enable then
        self.Debuffs:Enable()
    end
    -- Initialize AH Scanner module
    if self.AHScanner and self.AHScanner.Enable then
        self.AHScanner:Enable()
    end
    -- Initialize MoveMode module
    if self.MoveMode and self.MoveMode.Enable then
        self.MoveMode:Enable()
    end
    -- Initialize DamageMeter module
    if self.DamageMeter and self.DamageMeter.Enable then
        self.DamageMeter:Enable()
    end
    -- Initialize BookTracker module
    if self.BookTracker and self.BookTracker.Enable then
        self.BookTracker:Enable()
    end
    -- Initialize LevelGuide module
    if self.LevelGuide and self.LevelGuide.Enable then
        self.LevelGuide:Enable()
    end
end