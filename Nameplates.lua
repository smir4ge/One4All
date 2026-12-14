-- One4All Nameplates Module
local addonName, addon = ...
addon.Nameplates = addon.Nameplates or {}
local Nameplates = addon.Nameplates

local db -- reference to addon.db.profile.nameplates

-- Internal state
local nameplateFrames = {}
local nameplateStack = {} -- tracks stacked nameplates in combat
local inCombat = false
local updateThrottle = 0

-- Utility: Get threat percentage for unit
local function GetThreatPercent(unit)
    if not UnitExists(unit) then return 0 end
    
    local isTanking, status, threatpct, rawthreatpct, threatvalue = UnitDetailedThreatSituation("player", unit)
    if threatpct then
        return threatpct
    elseif rawthreatpct then
        return rawthreatpct
    end
    return 0
end

-- Utility: Get threat color based on percentage
local function GetThreatColor(threatPct)
    local aggroDB = addon.db.profile.aggro
    if threatPct >= aggroDB.highThreshold then
        return unpack(aggroDB.colors.high)
    elseif threatPct >= aggroDB.lowThreshold then
        return unpack(aggroDB.colors.medium)
    else
        return unpack(aggroDB.colors.low)
    end
end

-- Create aggro text on nameplate
local function CreateAggroText(nameplate)
    if nameplate.One4AllAggroText then return end
    
    local font = db.nameplateFont or "GameFontNormalSmall"
    local text = nameplate:CreateFontString(nil, "OVERLAY", font)
    text:SetPoint("BOTTOM", nameplate, "TOP", 0, 2)
    text:SetTextColor(1, 1, 1)
    text:SetShadowOffset(1, -1)
    text:SetShadowColor(0, 0, 0, 1)
    nameplate.One4AllAggroText = text
end

-- Create health text on nameplate
local function CreateHealthText(nameplate)
    if nameplate.One4AllHealthText then return end
    
    local font = db.nameplateFont or "GameFontNormalSmall"
    local text = nameplate:CreateFontString(nil, "OVERLAY", font)
    text:SetPoint("TOP", nameplate, "BOTTOM", 0, -2)
    text:SetTextColor(1, 1, 1)
    text:SetShadowOffset(1, -1)
    text:SetShadowColor(0, 0, 0, 1)
    nameplate.One4AllHealthText = text
end

-- Check if we should show info for this unit
local function ShouldShowForUnit(unit)
    if not db.showOnFriendly then
        -- Default: only enemies
        return UnitCanAttack("player", unit)
    else
        -- Show for all units (friendly + enemy)
        return UnitExists(unit) and not UnitIsDead(unit)
    end
end

-- Check if we should show info based on combat state
local function ShouldShowInCombat()
    if db.onlyInCombat then
        return inCombat
    end
    return true
end

-- Update aggro display
local function UpdateAggroDisplay(nameplate, unit)
    if not db.showAggroPercent or not ShouldShowInCombat() then
        if nameplate.One4AllAggroText then
            nameplate.One4AllAggroText:Hide()
        end
        return
    end
    
    CreateAggroText(nameplate)
    local threatPct = GetThreatPercent(unit)
    
    if threatPct > 0 then
        local r, g, b = GetThreatColor(threatPct)
        -- Override with custom color if not using threat-based coloring
        if db.aggroTextColor and not db.useThreatColors then
            r, g, b = unpack(db.aggroTextColor)
        end
        nameplate.One4AllAggroText:SetTextColor(r, g, b)
        nameplate.One4AllAggroText:SetFormattedText("Aggro: %.0f%%", threatPct)
        nameplate.One4AllAggroText:Show()
    else
        nameplate.One4AllAggroText:Hide()
    end
end

-- Update health display
local function UpdateHealthDisplay(nameplate, unit)
    if not (db.showHealthNumbers or db.showHealthPercent) or not ShouldShowInCombat() then
        if nameplate.One4AllHealthText then
            nameplate.One4AllHealthText:Hide()
        end
        return
    end
    
    CreateHealthText(nameplate)
    local current = UnitHealth(unit)
    local max = UnitHealthMax(unit)
    
    if max > 0 then
        local parts = {}
        if db.showHealthNumbers then
            table.insert(parts, FormatLargeNumber(current) .. " / " .. FormatLargeNumber(max))
        end
        if db.showHealthPercent then
            table.insert(parts, string.format("(%.0f%%)", (current / max) * 100))
        end
        nameplate.One4AllHealthText:SetText(table.concat(parts, " "))
        
        -- Apply custom color
        if db.healthTextColor then
            nameplate.One4AllHealthText:SetTextColor(unpack(db.healthTextColor))
        else
            nameplate.One4AllHealthText:SetTextColor(1, 1, 1)
        end
        
        nameplate.One4AllHealthText:Show()
    else
        nameplate.One4AllHealthText:Hide()
    end
end

-- Format large numbers (1000 -> 1.0k, 1000000 -> 1.0M)
function FormatLargeNumber(num)
    if num >= 1000000 then
        return string.format("%.1fM", num / 1000000)
    elseif num >= 1000 then
        return string.format("%.1fk", num / 1000)
    end
    return tostring(num)
end

-- Stack nameplates to prevent overlap
local function StackNameplates()
    if not db.stackNameplates or not inCombat then
        -- Reset positions when not stacking
        for _, frame in pairs(nameplateFrames) do
            if frame.One4AllStackData then
                frame:ClearAllPoints()
                frame:SetPoint(frame.One4AllStackData.originalPoint, frame.One4AllStackData.originalRelativeTo, frame.One4AllStackData.originalRelativePoint, frame.One4AllStackData.originalX, frame.One4AllStackData.originalY)
                frame.One4AllStackData = nil
            end
        end
        wipe(nameplateStack)
        return
    end
    
    -- Collect visible nameplates (filter by settings)
    local visiblePlates = {}
    for _, frame in pairs(nameplateFrames) do
        if frame:IsShown() and frame.UnitFrame and frame.UnitFrame.unit then
            local unit = frame.UnitFrame.unit
            if ShouldShowForUnit(unit) and not UnitIsDead(unit) then
                table.insert(visiblePlates, frame)
            end
        end
    end
    
    -- Sort by distance (closest first)
    table.sort(visiblePlates, function(a, b)
        local ad = a.UnitFrame.unit and UnitDistance("player", a.UnitFrame.unit) or 999
        local bd = b.UnitFrame.unit and UnitDistance("player", b.UnitFrame.unit) or 999
        return ad < bd
    end)
    
    -- Stack them vertically
    local offset = db.stackOffset or 40
    for i, frame in ipairs(visiblePlates) do
        if i == 1 then
            -- First (closest) nameplate keeps original position
            if not frame.One4AllStackData then
                local point, relTo, relPoint, x, y = frame:GetPoint(1)
                frame.One4AllStackData = {originalPoint = point, originalRelativeTo = relTo, originalRelativePoint = relPoint, originalX = x, originalY = y}
            end
        else
            -- Stack above the previous one
            frame:ClearAllPoints()
            frame:SetPoint("BOTTOM", visiblePlates[i-1], "TOP", 0, offset)
            frame:SetFrameLevel(visiblePlates[i-1]:GetFrameLevel() + 10)
        end
    end
    
    -- Make nameplates clickable (enable mouse) if clickThrough enabled
    for _, frame in pairs(visiblePlates) do
        if frame.UnitFrame then
            if db.clickThrough then
                frame.UnitFrame:EnableMouse(true)
                frame.UnitFrame:SetScript("OnMouseDown", function(self, button)
                    if button == "LeftButton" and self.unit then
                        TargetUnit(self.unit)
                    end
                end)
            else
                frame.UnitFrame:EnableMouse(false)
                frame.UnitFrame:SetScript("OnMouseDown", nil)
            end
        end
    end
end

-- Nameplate created/updated callback
local function OnNameplateAdded(event, nameplateUnitToken)
    local nameplate = C_NamePlate.GetNamePlateForUnit(nameplateUnitToken)
    if not nameplate then return end
    
    nameplateFrames[nameplateUnitToken] = nameplate
    
    -- Hook into the unit frame
    if nameplate.UnitFrame then
        nameplate.UnitFrame:HookScript("OnShow", function()
            if Nameplates:IsEnabled() then
                Nameplates:UpdateNameplate(nameplateUnitToken)
            end
        end)
    end
    
    if Nameplates:IsEnabled() then
        Nameplates:UpdateNameplate(nameplateUnitToken)
    end
end

local function OnNameplateRemoved(event, nameplateUnitToken)
    local nameplate = nameplateFrames[nameplateUnitToken]
    if nameplate and nameplate.One4AllAggroText then
        nameplate.One4AllAggroText:Hide()
    end
    if nameplate and nameplate.One4AllHealthText then
        nameplate.One4AllHealthText:Hide()
    end
    nameplateFrames[nameplateUnitToken] = nil
end

-- Combat state tracking
local function OnCombatChange(event)
    inCombat = event == "PLAYER_REGEN_DISABLED"
    if Nameplates:IsEnabled() then
        Nameplates:UpdateAllNameplates()
    end
end

-- Main update function for a single nameplate
function Nameplates:UpdateNameplate(nameplateUnitToken)
    local nameplate = C_NamePlate.GetNamePlateForUnit(nameplateUnitToken)
    if not nameplate or not nameplate.UnitFrame or not nameplate.UnitFrame.unit then return end
    
    local unit = nameplate.UnitFrame.unit
    if not ShouldShowForUnit(unit) then return end
    
    UpdateAggroDisplay(nameplate, unit)
    UpdateHealthDisplay(nameplate, unit)
    
    -- Re-stack if in combat
    if inCombat and db.stackNameplates then
        StackNameplates()
    end
end

-- Update all visible nameplates
function Nameplates:UpdateAllNameplates()
    for token, _ in pairs(nameplateFrames) do
        self:UpdateNameplate(token)
    end
    if inCombat and db.stackNameplates then
        StackNameplates()
    end
end

-- Throttled update on tick
local updateFrame = CreateFrame("Frame")
updateFrame:SetScript("OnUpdate", function(self, elapsed)
    updateThrottle = updateThrottle + elapsed
    if updateThrottle >= 0.1 then -- 10 updates per second max
        updateThrottle = 0
        if Nameplates:IsEnabled() then
            Nameplates:UpdateAllNameplates()
        end
    end
end)

-- Enable/Disable module
function Nameplates:Enable()
    db = addon.db.profile.nameplates
    
    -- Register events
    addon:RegisterEvent("NAME_PLATE_UNIT_ADDED", OnNameplateAdded)
    addon:RegisterEvent("NAME_PLATE_UNIT_REMOVED", OnNameplateRemoved)
    addon:RegisterEvent("PLAYER_REGEN_DISABLED", OnCombatChange)
    addon:RegisterEvent("PLAYER_REGEN_ENABLED", OnCombatChange)
    addon:RegisterEvent("UNIT_THREAT_LIST_UPDATE", function(_, unit)
        if unit and nameplateFrames[unit] then
            self:UpdateNameplate(unit)
        end
    end)
    addon:RegisterEvent("UNIT_HEALTH", function(_, unit)
        if unit and nameplateFrames[unit] then
            self:UpdateNameplate(unit)
        end
    end)
    addon:RegisterEvent("UNIT_MAXHEALTH", function(_, unit)
        if unit and nameplateFrames[unit] then
            self:UpdateNameplate(unit)
        end
    end)
    
    -- Initial scan for existing nameplates
    for _, frame in pairs(C_NamePlate.GetNamePlates()) do
        local unit = frame.UnitFrame and frame.UnitFrame.unit
        if unit then
            OnNameplateAdded(nil, unit)
        end
    end
    
    print("|cff00ff00One4All|r Nameplates module enabled.")
end

function Nameplates:Disable()
    addon:UnregisterEvent("NAME_PLATE_UNIT_ADDED")
    addon:UnregisterEvent("NAME_PLATE_UNIT_REMOVED")
    addon:UnregisterEvent("PLAYER_REGEN_DISABLED")
    addon:UnregisterEvent("PLAYER_REGEN_ENABLED")
    addon:UnregisterEvent("UNIT_THREAT_LIST_UPDATE")
    addon:UnregisterEvent("UNIT_HEALTH")
    addon:UnregisterEvent("UNIT_MAXHEALTH")
    
    -- Clean up custom texts
    for _, nameplate in pairs(nameplateFrames) do
        if nameplate.One4AllAggroText then
            nameplate.One4AllAggroText:Hide()
        end
        if nameplate.One4AllHealthText then
            nameplate.One4AllHealthText:Hide()
        end
        -- Reset stacked positions
        if nameplate.One4AllStackData then
            nameplate:ClearAllPoints()
            nameplate:SetPoint(nameplate.One4AllStackData.originalPoint, nameplate.One4AllStackData.originalRelativeTo, nameplate.One4AllStackData.originalRelativePoint, nameplate.One4AllStackData.originalX, nameplate.One4AllStackData.originalY)
            nameplate.One4AllStackData = nil
        end
    end
    wipe(nameplateFrames)
    wipe(nameplateStack)
    
    print("|cff00ff00One4All|r Nameplates module disabled.")
end

function Nameplates:IsEnabled()
    return addon.db.profile.enabled and db and (db.showAggroPercent or db.showHealthNumbers or db.showHealthPercent or db.stackNameplates)
end

-- Config getters/setters for external config UI
function Nameplates:GetOption(key)
    return db[key]
end

function Nameplates:SetOption(key, value)
    db[key] = value
    self:UpdateAllNameplates()
end