-- One4All Core Addon Initialization
local addonName, addon = ...
addon = addon or {}
_G[addonName] = addon

addon.name = "One4All"
addon.version = "1.1.0"
addon.events = CreateFrame("Frame")

-- Default settings (expanded for full Options UI)
addon.defaults = {
    profile = {
        enabled = true,
        debugMode = false,
        lockNameplates = false,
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
                low = {0, 1, 0},      -- green
                medium = {1, 1, 0},   -- yellow
                high = {1, 0, 0},     -- red
            }
        }
    }
}

-- Initialize database
function addon:OnInitialize()
    One4AllDB = One4AllDB or {}
    One4AllDB.profiles = One4AllDB.profiles or {}
    One4AllDB.currentProfile = One4AllDB.currentProfile or "Default"
    
    if not One4AllDB.profiles[One4AllDB.currentProfile] then
        One4AllDB.profiles[One4AllDB.currentProfile] = CopyTable(self.defaults.profile)
    else
        -- Migrate: ensure all default keys exist
        self:MigrateProfile(One4AllDB.profiles[One4AllDB.currentProfile])
    end
    
    self.db = One4AllDB.profiles[One4AllDB.currentProfile]
    print("|cff00ff00One4All|r v" .. self.version .. " loaded. Type /one4all for options.")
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

-- Slash command (handled by Options.lua now, but keep for compatibility)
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

function addon:EnableModules()
    -- Initialize Nameplates module
    if self.Nameplates and self.Nameplates.Enable then
        self.Nameplates:Enable()
    end
end