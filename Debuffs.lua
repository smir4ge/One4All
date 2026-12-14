-- One4All Debuffs Module - Shows debuff icons on nameplates
local addonName, addon = ...
addon.Debuffs = addon.Debuffs or {}
local Debuffs = addon.Debuffs

local db -- reference to addon.db.profile.debuffs
local L = addon.GetLocaleString

-- Internal state
local debuffFrames = {}
local debuffIconPool = {}
local maxDebuffs = 10

-- Default debuff settings
local debuffDefaults = {
    enabled = true,
    maxIcons = 5,
    iconSize = 20,
    iconSpacing = 2,
    growthDirection = "RIGHT", -- "RIGHT", "LEFT", "UP", "DOWN"
    anchorPoint = "BOTTOM", -- Where to anchor relative to nameplate
    relativePoint = "TOP",
    xOffset = 0,
    yOffset = 4,
    showOnlyDispellable = false,
    showOnlyPlayerCast = false,
    filterMode = "Blacklist", -- "None", "Whitelist", "Blacklist"
    customSpells = {}, -- spellID = true/false
    showCooldown = true,
    showStackCount = true,
    cooldownFontSize = 11,
    stackFontSize = 11,
    borderColor = {0, 0, 0, 1},
    showBorder = true,
}

-- Growth direction vectors
local growthVectors = {
    RIGHT = {x = 1, y = 0},
    LEFT = {x = -1, y = 0},
    UP = {x = 0, y = 1},
    DOWN = {x = 0, y = -1},
}

-- Create a debuff icon frame
local function CreateDebuffIcon(parent)
    local icon = CreateFrame("Frame", nil, parent)
    icon:SetSize(db.iconSize, db.iconSize)
    
    -- Icon texture
    icon.texture = icon:CreateTexture(nil, "ARTWORK")
    icon.texture:SetAllPoints()
    icon.texture:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    
    -- Border
    icon.border = icon:CreateTexture(nil, "OVERLAY")
    icon.border:SetPoint("TOPLEFT", -1, 1)
    icon.border:SetPoint("BOTTOMRIGHT", 1, -1)
    icon.border:SetTexture("Interface\\Buttons\\UI-Quickslot2")
    icon.border:SetTexCoord(0.12, 0.88, 0.12, 0.88)
    icon.border:SetVertexColor(unpack(db.borderColor))
    icon.border:Hide()
    
    -- Cooldown spiral
    icon.cooldown = CreateFrame("Cooldown", nil, icon, "CooldownFrameTemplate")
    icon.cooldown:SetAllPoints()
    icon.cooldown:SetReverse(true)
    icon.cooldown:SetDrawEdge(true)
    icon.cooldown:SetHideCountdownNumbers(not db.showCooldown)
    
    -- Stack count text
    icon.stackText = icon:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    icon.stackText:SetPoint("BOTTOMRIGHT", -2, 2)
    icon.stackText:SetTextColor(1, 1, 1)
    icon.stackText:SetShadowOffset(1, -1)
    icon.stackText:SetShadowColor(0, 0, 0, 1)
    icon.stackText:SetFont(icon.stackText:GetFont(), db.stackFontSize, "OUTLINE")
    
    -- Spell data
    icon.spellID = nil
    icon.expirationTime = 0
    icon.duration = 0
    icon.stacks = 0
    icon.isPlayer = false
    icon.isDispellable = false
    
    icon:Hide()
    return icon
end

-- Get or create debuff icon from pool
local function GetDebuffIcon(nameplate)
    if not debuffFrames[nameplate] then
        debuffFrames[nameplate] = {}
    end
    
    local icons = debuffFrames[nameplate]
    for _, icon in ipairs(icons) do
        if not icon:IsShown() then
            return icon
        end
    end
    
    -- Create new if under limit
    if #icons < db.maxIcons then
        local icon = CreateDebuffIcon(nameplate)
        table.insert(icons, icon)
        return icon
    end
    
    return nil -- At max limit
end

-- Release debuff icon back to pool
local function ReleaseDebuffIcon(icon)
    icon:Hide()
    icon:SetScript("OnUpdate", nil)
    icon.spellID = nil
    icon.expirationTime = 0
    icon.duration = 0
    icon.stacks = 0
    icon.isPlayer = false
    icon.isDispellable = false
    icon.cooldown:Hide()
    icon.border:Hide()
    icon.texture:SetTexture(nil)
    icon.stackText:SetText("")
end

-- Position all debuff icons on a nameplate
local function PositionDebuffIcons(nameplate)
    local icons = debuffFrames[nameplate]
    if not icons then return end
    
    local shownIcons = {}
    for _, icon in ipairs(icons) do
        if icon:IsShown() then
            table.insert(shownIcons, icon)
        end
    end
    
    if #shownIcons == 0 then return end
    
    local growth = growthVectors[db.growthDirection] or growthVectors.RIGHT
    local iconSize = db.iconSize + db.iconSpacing
    
    for i, icon in ipairs(shownIcons) do
        icon:ClearAllPoints()
        if i == 1 then
            -- First icon anchored to nameplate
            icon:SetPoint(db.anchorPoint, nameplate, db.relativePoint, db.xOffset, db.yOffset)
        else
            -- Subsequent icons grow in configured direction
            local prevIcon = shownIcons[i-1]
            icon:SetPoint(
                growth.x == -1 and "RIGHT" or growth.x == 1 and "LEFT" or 
                growth.y == -1 and "TOP" or "BOTTOM",
                prevIcon,
                growth.x == -1 and "LEFT" or growth.x == 1 and "RIGHT" or 
                growth.y == -1 and "BOTTOM" or "TOP",
                growth.x * db.iconSpacing,
                growth.y * db.iconSpacing
            )
        end
    end
end

-- Check if debuff should be shown based on filters
local function ShouldShowDebuff(spellID, isPlayer, isDispellable)
    if not db.enabled then return false end
    
    -- Custom spell filter
    if db.customSpells[spellID] ~= nil then
        return db.customSpells[spellID]
    end
    
    -- Player cast filter
    if db.showOnlyPlayerCast and not isPlayer then
        return false
    end
    
    -- Dispellable filter
    if db.showOnlyDispellable and not isDispellable then
        return false
    end
    
    -- Whitelist/Blacklist mode
    if db.filterMode == "Whitelist" then
        -- Only show if in custom list (and set to true)
        return db.customSpells[spellID] == true
    elseif db.filterMode == "Blacklist" then
        -- Hide if in custom list (and set to false)
        return db.customSpells[spellID] ~= false
    end
    
    return true
end

-- Update a single debuff icon
local function UpdateDebuffIcon(icon, aura)
    icon.spellID = aura.spellId
    icon.expirationTime = aura.expirationTime
    icon.duration = aura.duration
    icon.stacks = aura.applications or 0
    icon.isPlayer = aura.sourceUnit == "player" or aura.sourceUnit == "pet"
    icon.isDispellable = aura.isDispellable
    
    -- Set texture
    icon.texture:SetTexture(aura.icon)
    
    -- Set border
    if db.showBorder then
        local color = DebuffTypeColor[aura.dispelName] or db.borderColor
        icon.border:SetVertexColor(color.r, color.g, color.b, 1)
        icon.border:Show()
    else
        icon.border:Hide()
    end
    
    -- Set cooldown
    if db.showCooldown and aura.duration > 0 and aura.expirationTime > 0 then
        icon.cooldown:SetCooldown(aura.expirationTime - aura.duration, aura.duration)
        icon.cooldown:SetHideCountdownNumbers(not db.showCooldown)
        icon.cooldown:Show()
    else
        icon.cooldown:Hide()
    end
    
    -- Set stack count
    if db.showStackCount and icon.stacks > 1 then
        icon.stackText:SetText(icon.stacks)
        icon.stackText:SetFont(icon.stackText:GetFont(), db.stackFontSize, "OUTLINE")
    else
        icon.stackText:SetText("")
    end
    
    icon:Show()
end

-- Scan and update all debuffs on a nameplate
local function UpdateNameplateDebuffs(nameplate, unit)
    if not db.enabled then
        -- Hide all icons
        local icons = debuffFrames[nameplate]
        if icons then
            for _, icon in ipairs(icons) do
                ReleaseDebuffIcon(icon)
            end
        end
        return
    end
    
    -- Release all current icons first
    local icons = debuffFrames[nameplate]
    if icons then
        for _, icon in ipairs(icons) do
            ReleaseDebuffIcon(icon)
        end
    end
    
    if not unit or not UnitExists(unit) then return end
    
    -- Get debuffs (harmful auras)
    local filter = "HARMFUL"
    if db.showOnlyPlayerCast then
        filter = filter .. "|PLAYER"
    end
    
    local auraIndex = 1
    local shownCount = 0
    
    while shownCount < db.maxIcons do
        local aura = C_UnitAuras.GetAuraDataByIndex(unit, auraIndex, filter)
        if not aura then break end
        
        if ShouldShowDebuff(aura.spellId, aura.sourceUnit == "player", aura.isDispellable) then
            local icon = GetDebuffIcon(nameplate)
            if icon then
                UpdateDebuffIcon(icon, aura)
                shownCount = shownCount + 1
            else
                break -- Max icons reached
            end
        end
        
        auraIndex = auraIndex + 1
    end
    
    -- Position icons
    PositionDebuffIcons(nameplate)
end

-- Nameplate added/removed
local function OnNameplateAdded(event, nameplateUnitToken)
    local nameplate = C_NamePlate.GetNamePlateForUnit(nameplateUnitToken)
    if not nameplate then return end
    
    UpdateNameplateDebuffs(nameplate, nameplateUnitToken)
end

local function OnNameplateRemoved(event, nameplateUnitToken)
    local nameplate = C_NamePlate.GetNamePlateForUnit(nameplateUnitToken)
    if nameplate then
        local icons = debuffFrames[nameplate]
        if icons then
            for _, icon in ipairs(icons) do
                ReleaseDebuffIcon(icon)
            end
        end
    end
end

-- Aura updates
local function OnUnitAura(event, unit)
    local nameplate = C_NamePlate.GetNamePlateForUnit(unit)
    if nameplate then
        UpdateNameplateDebuffs(nameplate, unit)
    end
end

-- Enable/Disable module
function Debuffs:Enable()
    db = addon.db.profile.debuffs
    
    -- Ensure all defaults exist
    for k, v in pairs(debuffDefaults) do
        if db[k] == nil then
            db[k] = v
        end
    end
    
    -- Register events
    addon:RegisterEvent("NAME_PLATE_UNIT_ADDED", OnNameplateAdded)
    addon:RegisterEvent("NAME_PLATE_UNIT_REMOVED", OnNameplateRemoved)
    addon:RegisterEvent("UNIT_AURA", OnUnitAura)
    
    -- Initial scan
    for _, frame in pairs(C_NamePlate.GetNamePlates()) do
        local unit = frame.UnitFrame and frame.UnitFrame.unit
        if unit then
            OnNameplateAdded(nil, unit)
        end
    end
    
    print("|cff00ff00One4All|r Debuffs module enabled.")
end

function Debuffs:Disable()
    addon:UnregisterEvent("NAME_PLATE_UNIT_ADDED")
    addon:UnregisterEvent("NAME_PLATE_UNIT_REMOVED")
    addon:UnregisterEvent("UNIT_AURA")
    
    -- Clean up
    for _, icons in pairs(debuffFrames) do
        for _, icon in ipairs(icons) do
            ReleaseDebuffIcon(icon)
        end
    end
    wipe(debuffFrames)
    
    print("|cff00ff00One4All|r Debuffs module disabled.")
end

function Debuffs:IsEnabled()
    return addon.db.profile.enabled and db and db.enabled
end

function Debuffs:RefreshAll()
    for _, frame in pairs(C_NamePlate.GetNamePlates()) do
        local unit = frame.UnitFrame and frame.UnitFrame.unit
        if unit then
            UpdateNameplateDebuffs(frame, unit)
        end
    end
end

-- Config getters/setters
function Debuffs:GetOption(key)
    return db[key]
end

function Debuffs:SetOption(key, value)
    db[key] = value
    self:RefreshAll()
end

-- Add custom spell to filter
function Debuffs:AddCustomSpell(spellID, enabled)
    db.customSpells[spellID] = enabled
    self:RefreshAll()
end

-- Remove custom spell from filter
function Debuffs:RemoveCustomSpell(spellID)
    db.customSpells[spellID] = nil
    self:RefreshAll()
end