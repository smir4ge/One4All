-- One4All Core Addon Initialization
local addonName, addon = ...
addon = addon or {}
_G[addonName] = addon

addon.name = "One4All"
addon.version = "1.0.0"
addon.events = CreateFrame("Frame")

-- Default settings
addon.defaults = {
    profile = {
        nameplates = {
            showAggroPercent = true,
            showHealthNumbers = true,
            showHealthPercent = true,
            stackNameplates = true,
            stackOffset = 40, -- vertical offset between stacked nameplates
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
    end
    
    self.db = One4AllDB.profiles[One4AllDB.currentProfile]
    print("|cff00ff00One4All|r v" .. self.version .. " loaded. Type /one4all for options.")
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
    if msg == "config" or msg == "options" then
        addon:OpenConfig()
    elseif msg == "reset" then
        addon:ResetSettings()
    else
        print("|cff00ff00One4All|r Commands:")
        print("  /one4all config  - Open configuration")
        print("  /one4all reset   - Reset to defaults")
    end
end

-- Config placeholder (will be expanded in Config.lua)
function addon:OpenConfig()
    print("|cff00ff00One4All|r Config UI coming soon. Use /one4all reset for now.")
end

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