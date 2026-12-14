-- One4All DamageMeter Module - Combat damage/healing meter with per-fight reset
local addonName, addon = ...
addon.DamageMeter = addon.DamageMeter or {}
local DamageMeter = addon.DamageMeter

local db -- reference to addon.db.profile.damageMeter
local L = addon.GetLocaleString

-- Combat log event constants
local COMBATLOG_OBJECT_AFFILIATION_MINE = COMBATLOG_OBJECT_AFFILIATION_MINE
local COMBATLOG_OBJECT_AFFILIATION_PARTY = COMBATLOG_OBJECT_AFFILIATION_PARTY
local COMBATLOG_OBJECT_AFFILIATION_RAID = COMBATLOG_OBJECT_AFFILIATION_RAID
local COMBATLOG_OBJECT_AFFILIATION_OUTSIDER = COMBATLOG_OBJECT_AFFILIATION_OUTSIDER
local COMBATLOG_OBJECT_TYPE_PET = COMBATLOG_OBJECT_TYPE_PET
local COMBATLOG_OBJECT_TYPE_GUARDIAN = COMBATLOG_OBJECT_TYPE_GUARDIAN

-- Internal state
local currentFight = nil
local fightHistory = {}
local maxHistory = 10
local damageWindow = nil
local isInCombat = false
local combatStartTime = 0
local lastCombatEvent = 0
local COMBAT_TIMEOUT = 5 -- seconds after last event to consider combat ended

-- Data structure for a fight
local function CreateFightData()
    return {
        startTime = GetTime(),
        endTime = nil,
        duration = 0,
        players = {}, -- [guid] = {name, class, damage, healing, petDamage, isSelf, isPet}
        totalDamage = 0,
        totalHealing = 0,
    }
end

-- Get or create player entry
local function GetPlayerEntry(fight, guid, name, class, isSelf, isPet)
    if not fight.players[guid] then
        fight.players[guid] = {
            name = name or "Unknown",
            class = class or "PRIEST",
            damage = 0,
            healing = 0,
            petDamage = 0,
            isSelf = isSelf or false,
            isPet = isPet or false,
            ownerGUID = isPet and UnitGUID("player") or nil,
        }
    else
        -- Update name/class if changed
        fight.players[guid].name = name or fight.players[guid].name
        fight.players[guid].class = class or fight.players[guid].class
    end
    return fight.players[guid]
end

-- Determine player type for coloring
local function GetPlayerType(player, guid)
    if player.isSelf then return "me" end
    if player.isPet then return "pet" end
    
    -- Check if in party/raid
    local inParty = UnitInParty(name) or UnitInRaid(name)
    if inParty then
        return IsInRaid() and "raid" or "party"
    end
    
    return "other"
end

-- Combat log handler
local function OnCombatLogEvent(self, event, ...)
    if not db.enabled then return end
    
    local timestamp, subEvent, hideCaster, sourceGUID, sourceName, sourceFlags, sourceRaidFlags, destGUID, destName, destFlags, destRaidFlags = ...
    
    -- Only process damage/healing events
    local isDamage = subEvent:match("_DAMAGE$") or subEvent == "SWING_DAMAGE" or subEvent == "RANGE_DAMAGE" or subEvent == "SPELL_DAMAGE" or subEvent == "SPELL_PERIODIC_DAMAGE"
    local isHealing = subEvent:match("_HEAL$") or subEvent == "SPELL_HEAL" or subEvent == "SPELL_PERIODIC_HEAL"
    
    if not isDamage and not isHealing then return end
    
    -- Check if source is player, pet, or party/raid member
    local sourceIsMine = bit.band(sourceFlags, COMBATLOG_OBJECT_AFFILIATION_MINE) > 0
    local sourceIsPet = bit.band(sourceFlags, COMBATLOG_OBJECT_TYPE_PET) > 0 or bit.band(sourceFlags, COMBATLOG_OBJECT_TYPE_GUARDIAN) > 0
    local sourceIsParty = bit.band(sourceFlags, COMBATLOG_OBJECT_AFFILIATION_PARTY) > 0
    local sourceIsRaid = bit.band(sourceFlags, COMBATLOG_OBJECT_AFFILIATION_RAID) > 0
    
    if not (sourceIsMine or sourceIsPet or sourceIsParty or sourceIsRaid) then return end
    
    -- Ensure we have a current fight
    if not currentFight then
        currentFight = CreateFightData()
        combatStartTime = GetTime()
    end
    
    lastCombatEvent = GetTime()
    
    -- Get source class
    local _, sourceClass = GetPlayerInfoByGUID(sourceGUID)
    
    -- Get player entry
    local player = GetPlayerEntry(currentFight, sourceGUID, sourceName, sourceClass, sourceIsMine, sourceIsPet)
    
    -- Extract amount
    local amount, overkill, school, resisted, blocked, absorbed, critical, glancing, crushing
    if isDamage then
        if subEvent == "SWING_DAMAGE" then
            amount, overkill, school, resisted, blocked, absorbed, critical, glancing, crushing = ...
        else
            local spellId, spellName, spellSchool = ...
            amount, overkill, school, resisted, blocked, absorbed, critical, glancing, crushing = select(4, ...)
        end
        amount = amount or 0
        player.damage = player.damage + amount
        currentFight.totalDamage = currentFight.totalDamage + amount
        
        if sourceIsPet and db.mergePetDamage and player.ownerGUID then
            local owner = currentFight.players[player.ownerGUID]
            if owner then
                owner.petDamage = owner.petDamage + amount
            end
        end
    elseif isHealing then
        local spellId, spellName, spellSchool = ...
        amount, overkill, absorbed, critical = select(4, ...)
        amount = amount or 0
        player.healing = player.healing + amount
        currentFight.totalHealing = currentFight.totalHealing + amount
    end
    
    -- Update window if visible
    if damageWindow and damageWindow:IsShown() then
        DamageMeter:UpdateWindow()
    end
end

-- Combat state tracking
local function OnCombatStateChange(event)
    local inCombatNow = event == "PLAYER_REGEN_DISABLED"
    
    if inCombatNow and not isInCombat then
        -- Combat started
        isInCombat = true
        currentFight = CreateFightData()
        combatStartTime = GetTime()
        lastCombatEvent = GetTime()
        
        if db.showWindow and damageWindow then
            damageWindow:Show()
            DamageMeter:UpdateWindow()
        end
        
    elseif not inCombatNow and isInCombat then
        -- Combat ended - check timeout
        C_Timer.After(COMBAT_TIMEOUT, function()
            if GetTime() - lastCombatEvent >= COMBAT_TIMEOUT then
                DamageMeter:EndCurrentFight()
            end
        end)
    end
end

-- End current fight and save to history
function DamageMeter:EndCurrentFight()
    if not currentFight then return end
    
    currentFight.endTime = GetTime()
    currentFight.duration = currentFight.endTime - currentFight.startTime
    isInCombat = false
    
    -- Add to history
    table.insert(fightHistory, 1, currentFight)
    if #fightHistory > maxHistory then
        table.remove(fightHistory)
    end
    
    -- Reset for next fight if enabled
    if db.resetOnNewFight then
        currentFight = nil
    end
    
    -- Update window
    if damageWindow and damageWindow:IsShown() then
        self:UpdateWindow()
    end
end

-- Get current or last fight
function DamageMeter:GetCurrentFight()
    return currentFight or (fightHistory[1] or CreateFightData())
end

-- Get fight by index (1 = current/last)
function DamageMeter:GetFight(index)
    return fightHistory[index]
end

-- Create damage meter window
function DamageMeter:CreateWindow()
    if damageWindow then return end
    
    damageWindow = CreateFrame("Frame", "One4AllDamageMeterFrame", UIParent, "BackdropTemplate")
    damageWindow:SetSize(db.windowWidth or 250, db.windowHeight or 300)
    damageWindow:SetPoint("CENTER", 300, 0)
    damageWindow:SetMovable(true)
    damageWindow:SetClampedToScreen(true)
    damageWindow:EnableMouse(true)
    damageWindow:RegisterForDrag("LeftButton")
    damageWindow:SetScript("OnDragStart", damageWindow.StartMoving)
    damageWindow:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        db.windowX = select(4, self:GetPoint(1))
        db.windowY = select(5, self:GetPoint(1))
    end)
    
    -- Backdrop
    local backdrop = db.backdrop or {
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 12,
        insets = {left = 3, right = 3, top = 3, bottom = 3},
    }
    damageWindow:SetBackdrop(backdrop)
    damageWindow:SetBackdropColor(0, 0, 0, 0.8)
    damageWindow:SetBackdropBorderColor(0.5, 0.5, 0.5, 1)
    
    -- Title bar
    damageWindow.titleBar = CreateFrame("Frame", nil, damageWindow, "BackdropTemplate")
    damageWindow.titleBar:SetPoint("TOPLEFT", 3, -3)
    damageWindow.titleBar:SetPoint("TOPRIGHT", -3, -3)
    damageWindow.titleBar:SetHeight(24)
    damageWindow.titleBar:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    })
    damageWindow.titleBar:SetBackdropColor(0.2, 0.2, 0.2, 1)
    
    -- Title text
    damageWindow.titleText = damageWindow.titleBar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    damageWindow.titleText:SetPoint("LEFT", 8, 0)
    damageWindow.titleText:SetText("|cff00ff00One4All|r Damage Meter")
    
    -- Close button
    damageWindow.closeBtn = CreateFrame("Button", nil, damageWindow.titleBar, "UIPanelCloseButton")
    damageWindow.closeBtn:SetPoint("RIGHT", -2, 0)
    damageWindow.closeBtn:SetSize(20, 20)
    damageWindow.closeBtn:SetScript("OnClick", function()
        damageWindow:Hide()
        db.showWindow = false
    end)
    
    -- Reset button
    damageWindow.resetBtn = CreateFrame("Button", nil, damageWindow.titleBar, "UIPanelButtonTemplate")
    damageWindow.resetBtn:SetPoint("RIGHT", damageWindow.closeBtn, "LEFT", -4, 0)
    damageWindow.resetBtn:SetSize(50, 20)
    damageWindow.resetBtn:SetText(L["Reset"])
    damageWindow.resetBtn:SetScript("OnClick", function()
        DamageMeter:ResetCurrentFight()
    end)
    
    -- Toggle detail button
    damageWindow.detailBtn = CreateFrame("Button", nil, damageWindow.titleBar, "UIPanelButtonTemplate")
    damageWindow.detailBtn:SetPoint("RIGHT", damageWindow.resetBtn, "LEFT", -4, 0)
    damageWindow.detailBtn:SetSize(60, 20)
    damageWindow.detailBtn:SetText(L["Detail"])
    damageWindow.detailBtn:SetScript("OnClick", function()
        DamageMeter:ToggleDetailView()
    end)
    
    -- Content area (scroll frame)
    damageWindow.scrollFrame = CreateFrame("ScrollFrame", nil, damageWindow, "UIPanelScrollFrameTemplate")
    damageWindow.scrollFrame:SetPoint("TOPLEFT", damageWindow.titleBar, "BOTTOMLEFT", 0, -4)
    damageWindow.scrollFrame:SetPoint("BOTTOMRIGHT", -24, 4)
    
    damageWindow.content = CreateFrame("Frame")
    damageWindow.content:SetSize(1, 1)
    damageWindow.scrollFrame:SetScrollChild(damageWindow.content)
    
    -- Row templates
    damageWindow.rows = {}
    
    -- Register with MoveMode if available
    if addon.MoveMode then
        addon.MoveMode:RegisterFrame(damageWindow, L["Damage Meter"], "Meters", "CENTER", UIParent, "CENTER", 300, 0)
    end
    
    -- Hide by default
    if not db.showWindow then
        damageWindow:Hide()
    end
    
    print("|cff00ff00One4All|r DamageMeter window created.")
end

-- Update window with current fight data
function DamageMeter:UpdateWindow()
    if not damageWindow or not damageWindow:IsShown() then return end
    
    local fight = self:GetCurrentFight()
    if not fight then return end
    
    -- Sort players by damage (or healing)
    local players = {}
    for guid, player in pairs(fight.players) do
        if not player.isPet or not db.mergePetDamage then
            table.insert(players, {guid = guid, player = player})
        end
    end
    
    table.sort(players, function(a, b)
        return (a.player.damage + a.player.petDamage) > (b.player.damage + b.player.petDamage)
    end)
    
    -- Limit entries
    local maxEntries = db.maxEntries or 10
    if #players > maxEntries then
        for i = maxEntries + 1, #players do
            players[i] = nil
        end
    end
    
    -- Create/update rows
    local rowHeight = 22
    local contentWidth = damageWindow.content:GetWidth() or 220
    
    for i, entry in ipairs(players) do
        local row = damageWindow.rows[i]
        if not row then
            row = CreateFrame("Frame", nil, damageWindow.content)
            row:SetSize(contentWidth, rowHeight)
            row:SetPoint("TOPLEFT", 0, -(i-1) * rowHeight)
            
            -- Background
            row.bg = row:CreateTexture(nil, "BACKGROUND")
            row.bg:SetAllPoints()
            row.bg:SetColorTexture(0.1, 0.1, 0.1, i % 2 == 0 and 0.5 or 0.3)
            
            -- Rank
            row.rank = row:CreateFontString(nil, "OVERLAY", db.font)
            row.rank:SetPoint("LEFT", 4, 0)
            row.rank:SetWidth(20)
            row.rank:SetJustifyH("RIGHT")
            
            -- Name
            row.name = row:CreateFontString(nil, "OVERLAY", db.font)
            row.name:SetPoint("LEFT", row.rank, "RIGHT", 4, 0)
            row.name:SetWidth(100)
            row.name:SetJustifyH("LEFT")
            
            -- Damage
            row.damage = row:CreateFontString(nil, "OVERLAY", db.font)
            row.damage:SetPoint("LEFT", row.name, "RIGHT", 4, 0)
            row.damage:SetWidth(70)
            row.damage:SetJustifyH("RIGHT")
            
            -- DPS
            row.dps = row:CreateFontString(nil, "OVERLAY", db.font)
            row.dps:SetPoint("LEFT", row.damage, "RIGHT", 4, 0)
            row.dps:SetWidth(50)
            row.dps:SetJustifyH("RIGHT")
            
            -- Percent
            row.percent = row:CreateFontString(nil, "OVERLAY", db.font)
            row.percent:SetPoint("LEFT", row.dps, "RIGHT", 4, 0)
            row.percent:SetWidth(40)
            row.percent:SetJustifyH("RIGHT")
            
            -- Pet indicator
            row.petIcon = row:CreateTexture(nil, "OVERLAY")
            row.petIcon:SetSize(14, 14)
            row.petIcon:SetPoint("LEFT", row.percent, "RIGHT", 2, 0)
            row.petIcon:SetTexture("Interface\\Icons\\Ability_Hunter_BeastCall")
            row.petIcon:Hide()
            
            damageWindow.rows[i] = row
        end
        
        local player = entry.player
        local totalDamage = player.damage + (db.mergePetDamage and player.petDamage or 0)
        local dps = fight.duration > 0 and totalDamage / fight.duration or 0
        local percent = fight.totalDamage > 0 and (totalDamage / fight.totalDamage * 100) or 0
        local playerType = GetPlayerType(player, entry.guid)
        local color = db.colors[playerType] or {1, 1, 1}
        
        row.rank:SetText(i)
        row.rank:SetTextColor(unpack(color))
        row.name:SetText(player.name)
        row.name:SetTextColor(unpack(color))
        
        if db.showDamage then
            row.damage:SetText(DamageMeter:FormatNumber(totalDamage))
            row.damage:SetTextColor(1, 1, 1)
        else
            row.damage:SetText("")
        end
        
        if db.showDPS then
            row.dps:SetText(string.format("%.0f", dps))
            row.dps:SetTextColor(1, 0.8, 0)
        else
            row.dps:SetText("")
        end
        
        if db.showPercent then
            row.percent:SetText(string.format("%.1f%%", percent))
            row.percent:SetTextColor(0.7, 0.7, 0.7)
        else
            row.percent:SetText("")
        end
        
        if player.isPet or player.petDamage > 0 then
            row.petIcon:Show()
            row.petIcon:SetVertexColor(unpack(db.colors.pet))
        else
            row.petIcon:Hide()
        end
        
        row:Show()
    end
    
    -- Hide unused rows
    for i = #players + 1, #damageWindow.rows do
        damageWindow.rows[i]:Hide()
    end
    
    -- Update content height
    damageWindow.content:SetHeight(#players * rowHeight)
    
    -- Update title with fight info
    local duration = fight.duration > 0 and fight.duration or (GetTime() - fight.startTime)
    damageWindow.titleText:SetText(string.format("|cff00ff00One4All|r Damage Meter - %.0fs (%.0f DPS)", duration, fight.totalDamage / math.max(1, duration)))
end

-- Format large numbers
function DamageMeter:FormatNumber(num)
    if num >= 1000000 then
        return string.format("%.1fM", num / 1000000)
    elseif num >= 1000 then
        return string.format("%.1fK", num / 1000)
    end
    return tostring(num)
end

-- Reset current fight
function DamageMeter:ResetCurrentFight()
    currentFight = CreateFightData()
    combatStartTime = GetTime()
    lastCombatEvent = GetTime()
    
    if damageWindow and damageWindow:IsShown() then
        self:UpdateWindow()
    end
    
    print("|cff00ff00One4All|r " .. L["Damage Meter reset"])
end

-- Toggle detail view (placeholder for future expansion)
function DamageMeter:ToggleDetailView()
    print("|cff00ff00One4All|r " .. L["Detail view"] .. " - Coming soon!")
end

-- Toggle window visibility
function DamageMeter:ToggleWindow()
    if not damageWindow then self:CreateWindow() end
    
    if damageWindow:IsShown() then
        damageWindow:Hide()
        db.showWindow = false
    else
        damageWindow:Show()
        db.showWindow = true
        self:UpdateWindow()
    end
end

-- Refresh window (public API)
function DamageMeter:RefreshWindow()
    if damageWindow and damageWindow:IsShown() then
        self:UpdateWindow()
    end
end

-- Tooltip hook
function DamageMeter:HookTooltips()
    if self.tooltipHooked then return end
    
    GameTooltip:HookScript("OnTooltipSetUnit", function(self)
        if not db.showInTooltip then return end
        
        local _, unit = self:GetUnit()
        if not unit then return end
        
        local guid = UnitGUID(unit)
        if not guid then return end
        
        local fight = DamageMeter:GetCurrentFight()
        if not fight or not fight.players[guid] then return end
        
        local player = fight.players[guid]
        local totalDamage = player.damage + (db.mergePetDamage and player.petDamage or 0)
        
        self:AddLine(" ")
        self:AddLine("|cff00ff00One4All|r Damage Meter")
        if db.showDamage then
            self:AddDoubleLine(L["Damage:"], DamageMeter:FormatNumber(totalDamage), 1, 1, 1, 1, 1, 1)
        end
        if db.showDPS then
            local duration = fight.duration > 0 and fight.duration or (GetTime() - fight.startTime)
            local dps = duration > 0 and totalDamage / duration or 0
            self:AddDoubleLine(L["DPS:"], string.format("%.0f", dps), 1, 1, 1, 1, 1, 1)
        end
        if player.healing > 0 and db.showHealing then
            self:AddDoubleLine(L["Healing:"], DamageMeter:FormatNumber(player.healing), 1, 1, 1, 1, 1, 1)
        end
        
        self:Show()
    end)
    
    self.tooltipHooked = true
end

-- Slash commands
function DamageMeter:RegisterSlashCommands()
    SLASH_ONE4ALL_DMG1 = "/one4alldmg"
    SLASH_ONE4ALL_DMG2 = "/14dmg"
    SlashCmdList["ONE4ALL_DMG"] = function(msg)
        msg = msg:lower()
        if msg == "show" then
            DamageMeter:ToggleWindow()
        elseif msg == "hide" then
            if damageWindow then damageWindow:Hide() end
            db.showWindow = false
        elseif msg == "reset" then
            DamageMeter:ResetCurrentFight()
        elseif msg == "history" then
            DamageMeter:ShowHistory()
        else
            print("|cff00ff00One4All DamageMeter|r Commands:")
            print("  /one4alldmg show  - Toggle window")
            print("  /one4alldmg reset - Reset current fight")
            print("  /one4alldmg history - Show fight history")
        end
    end
end

-- Show fight history
function DamageMeter:ShowHistory()
    print("|cff00ff00One4All|r " .. L["Fight History"] .. ":")
    for i, fight in ipairs(fightHistory) do
        local duration = fight.duration
        local dps = fight.totalDamage / math.max(1, duration)
        print(string.format("  %d. %s - %.0fs - %.0f DPS - %s dmg", 
            i, date("%H:%M:%S", fight.startTime), duration, dps, 
            DamageMeter:FormatNumber(fight.totalDamage)))
    end
end

-- Enable/Disable module
function DamageMeter:Enable()
    db = addon.db.profile.damageMeter
    
    for k, v in pairs(damageMeterDefaults) do
        if db[k] == nil then
            db[k] = v
        end
    end
    
    -- Register combat log events
    local frame = CreateFrame("Frame")
    frame:SetScript("OnEvent", OnCombatLogEvent)
    frame:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
    self.combatLogFrame = frame
    
    -- Register combat state events
    addon:RegisterEvent("PLAYER_REGEN_DISABLED", OnCombatStateChange)
    addon:RegisterEvent("PLAYER_REGEN_ENABLED", OnCombatStateChange)
    
    -- Create window
    self:CreateWindow()
    
    -- Hook tooltips
    self:HookTooltips()
    
    -- Register slash commands
    self:RegisterSlashCommands()
    
    print("|cff00ff00One4All|r DamageMeter module enabled.")
end

function DamageMeter:Disable()
    if self.combatLogFrame then
        self.combatLogFrame:UnregisterAllEvents()
        self.combatLogFrame:SetScript("OnEvent", nil)
    end
    addon:UnregisterEvent("PLAYER_REGEN_DISABLED")
    addon:UnregisterEvent("PLAYER_REGEN_ENABLED")
    
    if damageWindow then
        damageWindow:Hide()
    end
    
    print("|cff00ff00One4All|r DamageMeter module disabled.")
end

function DamageMeter:IsEnabled()
    return addon.db.profile.enabled and db and db.enabled
end

function DamageMeter:GetOption(key)
    return db[key]
end

function DamageMeter:SetOption(key, value)
    db[key] = value
    if key == "showWindow" then
        if value and damageWindow then damageWindow:Show() 
        elseif damageWindow then damageWindow:Hide() end
    elseif damageWindow then
        self:RefreshWindow()
    end
end

-- Initialize
addon:RegisterEvent("PLAYER_LOGIN", function()
    if DamageMeter.Enable then
        DamageMeter:Enable()
    end
end)