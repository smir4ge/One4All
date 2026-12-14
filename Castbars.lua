-- One4All Castbars Module
local addonName, addon = ...
addon.Castbars = addon.Castbars or {}
local Castbars = addon.Castbars

local db -- reference to addon.db.profile.castbars
local L = addon.GetLocaleString

-- Internal state
local castbarFrames = {}
local castbarPool = {}

-- Default castbar settings
local castbarDefaults = {
    enabled = true,
    height = 8,
    width = 0, -- 0 = auto (match nameplate width)
    position = "Below", -- "Below", "Above", "Attached"
    showCastTime = true,
    showSpellIcon = true,
    showShieldIcon = true,
    hideBlizzardCastbars = true,
    colors = {
        casting = {1, 0.7, 0},      -- orange/gold
        channeling = {0, 0.5, 1},   -- blue
        uninterruptible = {0.8, 0.8, 0.8}, -- gray
    },
    font = "GameFontNormalSmall",
    texture = "Interface\\TargetingFrame\\UI-StatusBar",
}

-- Position mapping
local positionMap = {
    Below = {point = "TOP", relativePoint = "BOTTOM", x = 0, y = -4},
    Above = {point = "BOTTOM", relativePoint = "TOP", x = 0, y = 4},
    Attached = {point = "TOP", relativePoint = "BOTTOM", x = 0, y = -2},
}

-- Create a castbar frame
local function CreateCastbar(nameplate)
    local cb = CreateFrame("StatusBar", nil, nameplate)
    cb:SetFrameLevel(nameplate:GetFrameLevel() + 5)
    cb:SetStatusBarTexture(castbarDefaults.texture)
    cb:SetMinMaxValues(0, 1)
    cb:SetValue(0)
    cb:Hide()
    
    -- Background
    cb.bg = cb:CreateTexture(nil, "BACKGROUND")
    cb.bg:SetAllPoints()
    cb.bg:SetTexture(castbarDefaults.texture)
    cb.bg:SetVertexColor(0, 0, 0, 0.8)
    
    -- Border
    cb.border = CreateFrame("Frame", nil, cb, "BackdropTemplate")
    cb.border:SetPoint("TOPLEFT", -1, 1)
    cb.border:SetPoint("BOTTOMRIGHT", 1, -1)
    cb.border:SetBackdrop({
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 8,
        insets = {left = 1, right = 1, top = 1, bottom = 1}
    })
    cb.border:SetBackdropBorderColor(0, 0, 0, 1)
    
    -- Spark
    cb.spark = cb:CreateTexture(nil, "OVERLAY")
    cb.spark:SetTexture("Interface\\CastingBar\\UI-CastingBar-Spark")
    cb.spark:SetSize(16, castbarDefaults.height * 2.5)
    cb.spark:SetBlendMode("ADD")
    cb.spark:Hide()
    
    -- Spell Text
    cb.spellText = cb:CreateFontString(nil, "OVERLAY", castbarDefaults.font)
    cb.spellText:SetPoint("LEFT", 4, 0)
    cb.spellText:SetJustifyH("LEFT")
    cb.spellText:SetTextColor(1, 1, 1)
    cb.spellText:SetShadowOffset(1, -1)
    cb.spellText:SetShadowColor(0, 0, 0, 1)
    
    -- Time Text
    cb.timeText = cb:CreateFontString(nil, "OVERLAY", castbarDefaults.font)
    cb.timeText:SetPoint("RIGHT", -4, 0)
    cb.timeText:SetJustifyH("RIGHT")
    cb.timeText:SetTextColor(1, 1, 1)
    cb.timeText:SetShadowOffset(1, -1)
    cb.timeText:SetShadowColor(0, 0, 0, 1)
    
    -- Spell Icon
    cb.icon = cb:CreateTexture(nil, "ARTWORK")
    cb.icon:SetSize(castbarDefaults.height * 2, castbarDefaults.height * 2)
    cb.icon:SetPoint("RIGHT", cb, "LEFT", -4, 0)
    cb.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    cb.icon:Hide()
    
    -- Icon Border
    cb.iconBorder = cb:CreateTexture(nil, "OVERLAY")
    cb.iconBorder:SetPoint("TOPLEFT", cb.icon, -1, 1)
    cb.iconBorder:SetPoint("BOTTOMRIGHT", cb.icon, 1, -1)
    cb.iconBorder:SetTexture("Interface\\Buttons\\UI-Quickslot2")
    cb.iconBorder:SetTexCoord(0.12, 0.88, 0.12, 0.88)
    cb.iconBorder:Hide()
    
    -- Shield Icon (for uninterruptible)
    cb.shield = cb:CreateTexture(nil, "OVERLAY")
    cb.shield:SetSize(castbarDefaults.height * 1.5, castbarDefaults.height * 1.5)
    cb.shield:SetPoint("LEFT", cb, "RIGHT", 4, 0)
    cb.shield:SetTexture("Interface\\CastingBar\\UI-CastingBar-Small-Shield")
    cb.shield:Hide()
    
    -- Cast data
    cb.casting = nil
    cb.channeling = nil
    cb.notInterruptible = false
    cb.spellID = nil
    cb.startTime = 0
    cb.endTime = 0
    cb.duration = 0
    
    return cb
end

-- Get or create castbar for nameplate
local function GetCastbar(nameplate)
    if not castbarFrames[nameplate] then
        castbarFrames[nameplate] = CreateCastbar(nameplate)
    end
    return castbarFrames[nameplate]
end

-- Update castbar appearance from settings
local function UpdateCastbarAppearance(cb)
    if not cb then return end
    
    cb:SetHeight(db.height)
    if db.width > 0 then
        cb:SetWidth(db.width)
    end
    
    -- Position
    local pos = positionMap[db.position] or positionMap.Below
    cb:ClearAllPoints()
    cb:SetPoint(pos.point, cb:GetParent(), pos.relativePoint, pos.x, pos.y)
    if db.width == 0 then
        cb:SetPoint("LEFT", cb:GetParent(), "LEFT", 0, 0)
        cb:SetPoint("RIGHT", cb:GetParent(), "RIGHT", 0, 0)
    end
    
    -- Texts
    cb.spellText:SetFontObject(db.font)
    cb.timeText:SetFontObject(db.font)
    
    -- Icon size
    local iconSize = db.height * 2
    cb.icon:SetSize(iconSize, iconSize)
    cb.icon:SetPoint("RIGHT", cb, "LEFT", -4, 0)
    cb.shield:SetSize(db.height * 1.5, db.height * 1.5)
    cb.spark:SetSize(16, db.height * 2.5)
    
    -- Texture
    cb:SetStatusBarTexture(db.texture)
    cb.bg:SetTexture(db.texture)
end

-- Show castbar for casting spell
local function ShowCastbar(cb, spellName, spellIcon, startTime, endTime, notInterruptible, spellID)
    if not db.enabled then return end
    
    cb.casting = true
    cb.channeling = false
    cb.notInterruptible = notInterruptible
    cb.spellID = spellID
    cb.startTime = startTime / 1000
    cb.endTime = endTime / 1000
    cb.duration = cb.endTime - cb.startTime
    
    cb:SetMinMaxValues(0, cb.duration)
    cb:SetValue(0)
    
    -- Set color
    local color = notInterruptible and db.colors.uninterruptible or db.colors.casting
    cb:SetStatusBarColor(unpack(color))
    cb.spark:Show()
    
    -- Text
    cb.spellText:SetText(spellName)
    cb.timeText:SetText("")
    
    -- Icon
    if db.showSpellIcon and spellIcon then
        cb.icon:SetTexture(spellIcon)
        cb.icon:Show()
        cb.iconBorder:Show()
    else
        cb.icon:Hide()
        cb.iconBorder:Hide()
    end
    
    -- Shield
    if db.showShieldIcon and notInterruptible then
        cb.shield:Show()
    else
        cb.shield:Hide()
    end
    
    cb:Show()
end

-- Show castbar for channeling spell
local function ShowChannelBar(cb, spellName, spellIcon, startTime, endTime, notInterruptible, spellID)
    if not db.enabled then return end
    
    cb.casting = false
    cb.channeling = true
    cb.notInterruptible = notInterruptible
    cb.spellID = spellID
    cb.startTime = startTime / 1000
    cb.endTime = endTime / 1000
    cb.duration = cb.endTime - cb.startTime
    
    cb:SetMinMaxValues(0, cb.duration)
    cb:SetValue(cb.duration)
    
    -- Set color
    local color = notInterruptible and db.colors.uninterruptible or db.colors.channeling
    cb:SetStatusBarColor(unpack(color))
    cb.spark:Show()
    
    -- Text
    cb.spellText:SetText(spellName)
    cb.timeText:SetText("")
    
    -- Icon
    if db.showSpellIcon and spellIcon then
        cb.icon:SetTexture(spellIcon)
        cb.icon:Show()
        cb.iconBorder:Show()
    else
        cb.icon:Hide()
        cb.iconBorder:Hide()
    end
    
    -- Shield
    if db.showShieldIcon and notInterruptible then
        cb.shield:Show()
    else
        cb.shield:Hide()
    end
    
    cb:Show()
end

-- Hide castbar
local function HideCastbar(cb)
    if not cb then return end
    cb.casting = nil
    cb.channeling = nil
    cb.notInterruptible = false
    cb.spellID = nil
    cb.spark:Hide()
    cb.icon:Hide()
    cb.iconBorder:Hide()
    cb.shield:Hide()
    cb:Hide()
end

-- Update castbar on tick
local function OnCastbarUpdate(cb, elapsed)
    if cb.casting then
        local now = GetTime()
        local progress = now - cb.startTime
        
        if progress >= cb.duration then
            HideCastbar(cb)
            return
        end
        
        cb:SetValue(progress)
        
        if db.showCastTime then
            local remaining = cb.endTime - now
            cb.timeText:SetFormattedText("%.1f", remaining)
        end
        
        -- Spark position
        local sparkPos = (progress / cb.duration) * cb:GetWidth()
        cb.spark:SetPoint("CENTER", cb, "LEFT", sparkPos, 0)
        
    elseif cb.channeling then
        local now = GetTime()
        local progress = cb.endTime - now
        
        if progress <= 0 then
            HideCastbar(cb)
            return
        end
        
        cb:SetValue(progress)
        
        if db.showCastTime then
            cb.timeText:SetFormattedText("%.1f", progress)
        end
        
        -- Spark position (reverse for channeling)
        local sparkPos = (progress / cb.duration) * cb:GetWidth()
        cb.spark:SetPoint("CENTER", cb, "LEFT", sparkPos, 0)
    end
end

-- UNIT_SPELLCAST_START
local function OnSpellCastStart(event, unit, castID, spellID)
    if not db.enabled then return end
    local nameplate = C_NamePlate.GetNamePlateForUnit(unit)
    if not nameplate or not nameplate.UnitFrame then return end
    
    local cb = GetCastbar(nameplate)
    UpdateCastbarAppearance(cb)
    
    local name, _, icon, startTime, endTime, _, _, notInterruptible = UnitCastingInfo(unit)
    if name then
        ShowCastbar(cb, name, icon, startTime, endTime, notInterruptible, spellID)
        cb:SetScript("OnUpdate", OnCastbarUpdate)
    end
end

-- UNIT_SPELLCAST_CHANNEL_START
local function OnSpellChannelStart(event, unit, castID, spellID)
    if not db.enabled then return end
    local nameplate = C_NamePlate.GetNamePlateForUnit(unit)
    if not nameplate or not nameplate.UnitFrame then return end
    
    local cb = GetCastbar(nameplate)
    UpdateCastbarAppearance(cb)
    
    local name, _, icon, startTime, endTime, _, notInterruptible = UnitChannelInfo(unit)
    if name then
        ShowChannelBar(cb, name, icon, startTime, endTime, notInterruptible, spellID)
        cb:SetScript("OnUpdate", OnCastbarUpdate)
    end
end

-- UNIT_SPELLCAST_STOP
local function OnSpellCastStop(event, unit, castID, spellID)
    local nameplate = C_NamePlate.GetNamePlateForUnit(unit)
    if nameplate then
        local cb = castbarFrames[nameplate]
        if cb then
            HideCastbar(cb)
            cb:SetScript("OnUpdate", nil)
        end
    end
end

-- UNIT_SPELLCAST_CHANNEL_STOP
local function OnSpellChannelStop(event, unit, castID, spellID)
    local nameplate = C_NamePlate.GetNamePlateForUnit(unit)
    if nameplate then
        local cb = castbarFrames[nameplate]
        if cb then
            HideCastbar(cb)
            cb:SetScript("OnUpdate", nil)
        end
    end
end

-- UNIT_SPELLCAST_FAILED / INTERRUPTED
local function OnSpellCastFailed(event, unit, castID, spellID)
    local nameplate = C_NamePlate.GetNamePlateForUnit(unit)
    if nameplate then
        local cb = castbarFrames[nameplate]
        if cb then
            HideCastbar(cb)
            cb:SetScript("OnUpdate", nil)
        end
    end
end

-- UNIT_SPELLCAST_DELAYED
local function OnSpellCastDelayed(event, unit, castID, spellID)
    local nameplate = C_NamePlate.GetNamePlateForUnit(unit)
    if not nameplate then return end
    
    local cb = castbarFrames[nameplate]
    if cb and cb.casting then
        local name, _, _, startTime, endTime, _, _, notInterruptible = UnitCastingInfo(unit)
        if name then
            cb.startTime = startTime / 1000
            cb.endTime = endTime / 1000
            cb.duration = cb.endTime - cb.startTime
            cb:SetMinMaxValues(0, cb.duration)
            cb.notInterruptible = notInterruptible
            local color = notInterruptible and db.colors.uninterruptible or db.colors.casting
            cb:SetStatusBarColor(unpack(color))
        end
    end
end

-- UNIT_SPELLCAST_CHANNEL_UPDATE
local function OnSpellChannelUpdate(event, unit, castID, spellID)
    local nameplate = C_NamePlate.GetNamePlateForUnit(unit)
    if not nameplate then return end
    
    local cb = castbarFrames[nameplate]
    if cb and cb.channeling then
        local name, _, _, startTime, endTime, _, notInterruptible = UnitChannelInfo(unit)
        if name then
            cb.startTime = startTime / 1000
            cb.endTime = endTime / 1000
            cb.duration = cb.endTime - cb.startTime
            cb:SetMinMaxValues(0, cb.duration)
            cb.notInterruptible = notInterruptible
            local color = notInterruptible and db.colors.uninterruptible or db.colors.channeling
            cb:SetStatusBarColor(unpack(color))
        end
    end
end

-- Nameplate added/removed
local function OnNameplateAdded(event, nameplateUnitToken)
    local nameplate = C_NamePlate.GetNamePlateForUnit(nameplateUnitToken)
    if not nameplate then return end
    
    -- Check if unit is currently casting
    if db.enabled then
        local cb = GetCastbar(nameplate)
        UpdateCastbarAppearance(cb)
        
        -- Check casting
        local name, _, icon, startTime, endTime, _, _, notInterruptible, spellID = UnitCastingInfo(nameplateUnitToken)
        if name then
            ShowCastbar(cb, name, icon, startTime, endTime, notInterruptible, spellID)
            cb:SetScript("OnUpdate", OnCastbarUpdate)
        else
            -- Check channeling
            local name, _, icon, startTime, endTime, _, notInterruptible = UnitChannelInfo(nameplateUnitToken)
            if name then
                local _, _, _, _, _, spellID = UnitChannelInfo(nameplateUnitToken)
                ShowChannelBar(cb, name, icon, startTime, endTime, notInterruptible, spellID)
                cb:SetScript("OnUpdate", OnCastbarUpdate)
            end
        end
    end
    
    -- Hide Blizzard castbar if enabled
    if db.hideBlizzardCastbars and nameplate.UnitFrame and nameplate.UnitFrame.castBar then
        nameplate.UnitFrame.castBar:Hide()
        nameplate.UnitFrame.castBar.Show = function() end
    end
end

local function OnNameplateRemoved(event, nameplateUnitToken)
    local nameplate = C_NamePlate.GetNamePlateForUnit(nameplateUnitToken)
    if nameplate then
        local cb = castbarFrames[nameplate]
        if cb then
            HideCastbar(cb)
            cb:SetScript("OnUpdate", nil)
        end
    end
end

-- Enable/Disable module
function Castbars:Enable()
    db = addon.db.profile.castbars
    
    -- Ensure all defaults exist
    for k, v in pairs(castbarDefaults) do
        if db[k] == nil then
            db[k] = v
        end
    end
    
    -- Register events
    addon:RegisterEvent("UNIT_SPELLCAST_START", OnSpellCastStart)
    addon:RegisterEvent("UNIT_SPELLCAST_STOP", OnSpellCastStop)
    addon:RegisterEvent("UNIT_SPELLCAST_FAILED", OnSpellCastFailed)
    addon:RegisterEvent("UNIT_SPELLCAST_INTERRUPTED", OnSpellCastFailed)
    addon:RegisterEvent("UNIT_SPELLCAST_DELAYED", OnSpellCastDelayed)
    addon:RegisterEvent("UNIT_SPELLCAST_CHANNEL_START", OnSpellChannelStart)
    addon:RegisterEvent("UNIT_SPELLCAST_CHANNEL_STOP", OnSpellChannelStop)
    addon:RegisterEvent("UNIT_SPELLCAST_CHANNEL_UPDATE", OnSpellChannelUpdate)
    addon:RegisterEvent("NAME_PLATE_UNIT_ADDED", OnNameplateAdded)
    addon:RegisterEvent("NAME_PLATE_UNIT_REMOVED", OnNameplateRemoved)
    
    -- Initial scan
    for _, frame in pairs(C_NamePlate.GetNamePlates()) do
        local unit = frame.UnitFrame and frame.UnitFrame.unit
        if unit then
            OnNameplateAdded(nil, unit)
        end
    end
    
    print("|cff00ff00One4All|r Castbars module enabled.")
end

function Castbars:Disable()
    addon:UnregisterEvent("UNIT_SPELLCAST_START")
    addon:UnregisterEvent("UNIT_SPELLCAST_STOP")
    addon:UnregisterEvent("UNIT_SPELLCAST_FAILED")
    addon:UnregisterEvent("UNIT_SPELLCAST_INTERRUPTED")
    addon:UnregisterEvent("UNIT_SPELLCAST_DELAYED")
    addon:UnregisterEvent("UNIT_SPELLCAST_CHANNEL_START")
    addon:UnregisterEvent("UNIT_SPELLCAST_CHANNEL_STOP")
    addon:UnregisterEvent("UNIT_SPELLCAST_CHANNEL_UPDATE")
    addon:UnregisterEvent("NAME_PLATE_UNIT_ADDED")
    addon:UnregisterEvent("NAME_PLATE_UNIT_REMOVED")
    
    -- Clean up
    for _, cb in pairs(castbarFrames) do
        HideCastbar(cb)
        cb:SetScript("OnUpdate", nil)
    end
    wipe(castbarFrames)
    
    print("|cff00ff00One4All|r Castbars module disabled.")
end

function Castbars:IsEnabled()
    return addon.db.profile.enabled and db and db.enabled
end

function Castbars:RefreshAll()
    for _, frame in pairs(C_NamePlate.GetNamePlates()) do
        local unit = frame.UnitFrame and frame.UnitFrame.unit
        if unit then
            OnNameplateRemoved(nil, unit)
            OnNameplateAdded(nil, unit)
        end
    end
end

-- Config getters/setters
function Castbars:GetOption(key)
    return db[key]
end

function Castbars:SetOption(key, value)
    db[key] = value
    self:RefreshAll()
end