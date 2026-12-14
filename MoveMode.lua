-- One4All MoveMode Module - Drag & Drop for all UI elements
local addonName, addon = ...
addon.MoveMode = addon.MoveMode or {}
local MoveMode = addon.MoveMode

local db -- reference to addon.db.profile.moveMode
local L = addon.GetLocaleString

-- Internal state
local isMoveModeActive = false
local moveFrames = {} -- All registered movable frames
local originalPositions = {} -- Store original positions
local overlayFrames = {} -- Visual overlay frames for hidden elements

-- Default settings
local moveModeDefaults = {
    enabled = true,
    showHiddenInMoveMode = true,
    snapToGrid = false,
    gridSize = 10,
    showCoordinates = true,
    lockInCombat = true,
}

-- Register a frame as movable
function MoveMode:RegisterFrame(frame, name, category, defaultPoint, defaultRelativeTo, defaultRelativePoint, defaultX, defaultY)
    if not frame or not name then return end
    
    moveFrames[name] = {
        frame = frame,
        name = name,
        category = category or "General",
        defaultPoint = defaultPoint or "CENTER",
        defaultRelativeTo = defaultRelativeTo or UIParent,
        defaultRelativePoint = defaultRelativePoint or "CENTER",
        defaultX = defaultX or 0,
        defaultY = defaultY or 0,
        isHidden = false,
        wasHidden = false,
    }
    
    -- Make frame movable
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(self)
        if isMoveModeActive then
            self:StartMoving()
        end
    end)
    frame:SetScript("OnDragStop", function(self)
        if isMoveModeActive then
            self:StopMovingOrSizing()
            MoveMode:SavePosition(name)
            if db.showCoordinates then
                MoveMode:PrintPosition(name)
            end
        end
    end)
    
    -- Store original position
    local point, relativeTo, relativePoint, x, y = frame:GetPoint(1)
    if point then
        originalPositions[name] = {
            point = point,
            relativeTo = relativeTo,
            relativePoint = relativePoint,
            x = x,
            y = y,
        }
    end
end

-- Unregister a frame
function MoveMode:UnregisterFrame(name)
    if moveFrames[name] then
        local frame = moveFrames[name].frame
        frame:SetScript("OnDragStart", nil)
        frame:SetScript("OnDragStop", nil)
        moveFrames[name] = nil
    end
end

-- Save frame position to database
function MoveMode:SavePosition(name)
    local data = moveFrames[name]
    if not data then return end
    
    local frame = data.frame
    local point, relativeTo, relativePoint, x, y = frame:GetPoint(1)
    
    if not db.positions then db.positions = {} end
    db.positions[name] = {
        point = point,
        relativePoint = relativePoint,
        x = x,
        y = y,
    }
end

-- Load frame position from database
function MoveMode:LoadPosition(name)
    local data = moveFrames[name]
    if not data then return end
    
    if db.positions and db.positions[name] then
        local pos = db.positions[name]
        data.frame:ClearAllPoints()
        data.frame:SetPoint(pos.point, UIParent, pos.relativePoint, pos.x, pos.y)
    else
        -- Use default position
        data.frame:ClearAllPoints()
        data.frame:SetPoint(data.defaultPoint, data.defaultRelativeTo, data.defaultRelativePoint, data.defaultX, data.defaultY)
    end
end

-- Reset frame to default position
function MoveMode:ResetPosition(name)
    local data = moveFrames[name]
    if not data then return end
    
    data.frame:ClearAllPoints()
    data.frame:SetPoint(data.defaultPoint, data.defaultRelativeTo, data.defaultRelativePoint, data.defaultX, data.defaultY)
    
    if db.positions then
        db.positions[name] = nil
    end
end

-- Reset all frames
function MoveMode:ResetAllPositions()
    for name, _ in pairs(moveFrames) do
        self:ResetPosition(name)
    end
    print("|cff00ff00One4All|r " .. L["All positions reset"])
end

-- Activate move mode
function MoveMode:Activate()
    if isMoveModeActive then return end
    isMoveModeActive = true
    
    print("|cff00ff00One4All|r " .. L["Move Mode Activated"] .. " - " .. L["Drag frames to move"])
    
    for name, data in pairs(moveFrames) do
        local frame = data.frame
        
        -- Check if frame is hidden
        data.wasHidden = not frame:IsShown()
        
        if data.wasHidden and db.showHiddenInMoveMode then
            -- Show hidden frame with overlay
            self:ShowWithOverlay(frame, name)
            data.isHidden = true
        end
        
        -- Enable mouse for dragging
        frame:EnableMouse(true)
        frame:SetMovable(true)
        
        -- Show overlay border
        self:ShowMoveBorder(frame, name)
    end
    
    -- Show coordinate display
    if db.showCoordinates then
        self:ShowCoordinateDisplay()
    end
    
    -- Register escape to exit
    self:RegisterEscapeHandler()
end

-- Deactivate move mode
function MoveMode:Deactivate()
    if not isMoveModeActive then return end
    isMoveModeActive = false
    
    print("|cff00ff00One4All|r " .. L["Move Mode Deactivated"])
    
    for name, data in pairs(moveFrames) do
        local frame = data.frame
        
        -- Hide overlay border
        self:HideMoveBorder(frame)
        
        -- Restore hidden state
        if data.isHidden and data.wasHidden then
            frame:Hide()
            self:HideOverlay(frame)
            data.isHidden = false
        end
        
        -- Disable mouse unless frame has its own click handlers
        frame:EnableMouse(false)
        frame:SetMovable(false)
    end
    
    -- Hide coordinate display
    self:HideCoordinateDisplay()
    
    -- Unregister escape handler
    self:UnregisterEscapeHandler()
end

-- Toggle move mode
function MoveMode:Toggle()
    if isMoveModeActive then
        self:Deactivate()
    else
        self:Activate()
    end
end

-- Show frame with semi-transparent overlay for hidden frames
function MoveMode:ShowWithOverlay(frame, name)
    if overlayFrames[name] then return end
    
    local overlay = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    overlay:SetAllPoints()
    overlay:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 12,
        insets = {left = 3, right = 3, top = 3, bottom = 3}
    })
    overlay:SetBackdropColor(0, 0, 0, 0.5)
    overlay:SetBackdropBorderColor(0, 1, 0, 0.8)
    overlay:SetFrameLevel(frame:GetFrameLevel() + 10)
    
    -- Label
    overlay.label = overlay:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    overlay.label:SetPoint("CENTER")
    overlay.label:SetText("|cff00ff00" .. name .. "|r")
    overlay.label:SetTextColor(0, 1, 0, 1)
    
    -- Hidden indicator
    overlay.hiddenText = overlay:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    overlay.hiddenText:SetPoint("TOP", overlay.label, "BOTTOM", 0, -5)
    overlay.hiddenText:SetText("|cffffff00" .. L["Hidden - Drag to move"] .. "|r")
    
    frame:Show()
    overlayFrames[name] = overlay
end

-- Hide overlay
function MoveMode:HideOverlay(frame)
    -- Overlays are hidden when frame hides
end

-- Show move border around frame
function MoveMode:ShowMoveBorder(frame, name)
    if frame.moveModeBorder then return end
    
    local border = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    border:SetPoint("TOPLEFT", -2, 2)
    border:SetPoint("BOTTOMRIGHT", 2, -2)
    border:SetBackdrop({
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 2,
    })
    border:SetBackdropBorderColor(0, 1, 0, 1)
    border:SetFrameLevel(frame:GetFrameLevel() + 20)
    
    -- Name label
    border.nameLabel = border:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    border.nameLabel:SetPoint("BOTTOM", border, "TOP", 0, 2)
    border.nameLabel:SetText("|cff00ff00" .. name .. "|r")
    border.nameLabel:SetTextColor(0, 1, 0)
    border.nameLabel:SetShadowOffset(1, -1)
    
    frame.moveModeBorder = border
end

-- Hide move border
function MoveMode:HideMoveBorder(frame)
    if frame.moveModeBorder then
        frame.moveModeBorder:Hide()
        frame.moveModeBorder = nil
    end
end

-- Coordinate display
local coordFrame

function MoveMode:ShowCoordinateDisplay()
    if coordFrame then coordFrame:Show() return end
    
    coordFrame = CreateFrame("Frame", "One4AllMoveModeCoords", UIParent)
    coordFrame:SetSize(200, 30)
    coordFrame:SetPoint("TOP", 0, -50)
    coordFrame:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 12,
        insets = {left = 3, right = 3, top = 3, bottom = 3}
    })
    coordFrame:SetBackdropColor(0, 0, 0, 0.8)
    coordFrame:SetBackdropBorderColor(0, 1, 0, 1)
    
    coordFrame.text = coordFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    coordFrame.text:SetPoint("CENTER")
    coordFrame.text:SetTextColor(0, 1, 0)
    
    coordFrame:SetScript("OnUpdate", function(self)
        if not isMoveModeActive then
            self:Hide()
            return
        end
        
        -- Update with selected frame position
        for name, data in pairs(moveFrames) do
            if data.frame:IsMouseOver() then
                local point, _, relativePoint, x, y = data.frame:GetPoint(1)
                self.text:SetText(string.format("%s: %s %.0f, %.0f", name, point, x, y))
                return
            end
        end
        self.text:SetText(L["Hover a frame to see coordinates"])
    end)
end

function MoveMode:HideCoordinateDisplay()
    if coordFrame then coordFrame:Hide() end
end

-- Print position to chat
function MoveMode:PrintPosition(name)
    local data = moveFrames[name]
    if not data then return end
    
    local point, _, relativePoint, x, y = data.frame:GetPoint(1)
    print(string.format("|cff00ff00One4All|r %s: %s %.0f, %.0f", name, point, x, y))
end

-- Escape handler
function MoveMode:RegisterEscapeHandler()
    if self.escapeRegistered then return end
    self.escapeRegistered = true
    
    local originalOnKeyDown = GetScript("OnKeyDown")
    WorldFrame:HookScript("OnKeyDown", function(self, key)
        if key == "ESCAPE" and isMoveModeActive then
            MoveMode:Deactivate()
        end
    end)
end

function MoveMode:UnregisterEscapeHandler()
    -- Can't easily unhook, but we check isMoveModeActive
end

-- Slash command
function MoveMode:RegisterSlashCommands()
    SLASH_ONE4ALL_MOVE1 = "/one4allmove"
    SLASH_ONE4ALL_MOVE2 = "/14move"
    SlashCmdList["ONE4ALL_MOVE"] = function(msg)
        msg = msg:lower()
        if msg == "reset" then
            MoveMode:ResetAllPositions()
        elseif msg == "show" then
            MoveMode:Activate()
        elseif msg == "hide" then
            MoveMode:Deactivate()
        else
            MoveMode:Toggle()
        end
    end
end

-- Get registered frames list
function MoveMode:GetRegisteredFrames()
    local list = {}
    for name, data in pairs(moveFrames) do
        table.insert(list, {name = name, category = data.category, hidden = data.isHidden})
    end
    return list
end

-- Enable/Disable module
function MoveMode:Enable()
    db = addon.db.profile.moveMode
    
    for k, v in pairs(moveModeDefaults) do
        if db[k] == nil then
            db[k] = v
        end
    end
    
    self:RegisterSlashCommands()
    
    -- Load all saved positions
    for name, _ in pairs(moveFrames) do
        self:LoadPosition(name)
    end
    
    print("|cff00ff00One4All|r MoveMode module enabled.")
end

function MoveMode:Disable()
    self:Deactivate()
    print("|cff00ff00One4All|r MoveMode module disabled.")
end

function MoveMode:IsEnabled()
    return addon.db.profile.enabled and db and db.enabled
end

-- Auto-disable in combat if configured
addon:RegisterEvent("PLAYER_REGEN_DISABLED", function()
    if isMoveModeActive and db.lockInCombat then
        MoveMode:Deactivate()
        print("|cff00ff00One4All|r " .. L["Move Mode disabled in combat"])
    end
end)

-- Initialize
addon:RegisterEvent("PLAYER_LOGIN", function()
    if MoveMode.Enable then
        MoveMode:Enable()
    end
end)