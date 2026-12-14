-- One4All Configuration Module (placeholder for future UI)
local addonName, addon = ...
addon.Config = addon.Config or {}

function addon.Config:Initialize()
    -- Will be expanded with AceConfigDialog or native WoW options panel
end

function addon.Config:Open()
    -- Open configuration panel
    if Settings and Settings.OpenToCategory then
        Settings.OpenToCategory(addonName)
    else
        InterfaceOptionsFrame_OpenToCategory(addonName)
        InterfaceOptionsFrame_OpenToCategory(addonName) -- called twice to ensure it opens
    end
end

-- Register options panel (to be called after ADDON_LOADED)
function addon.Config:RegisterOptions()
    local panel = CreateFrame("Frame", "One4AllOptionsPanel", UIParent)
    panel.name = "One4All"
    
    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("One4All - Enhanced Nameplates")
    
    local desc = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    desc:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    desc:SetWidth(600)
    desc:SetJustifyH("LEFT")
    desc:SetText("Configure nameplate enhancements for WoW Forever.\nUse /one4all config to open this panel.")
    
    -- Checkbox: Show Aggro %
    local cbAggro = CreateFrame("CheckButton", "One4AllAggroCheck", panel, "InterfaceOptionsCheckButtonTemplate")
    cbAggro:SetPoint("TOPLEFT", desc, "BOTTOMLEFT", 0, -16)
    cbAggro.Text:SetText("Show Aggro Percentage")
    cbAggro:SetScript("OnClick", function(self)
        addon.Nameplates:SetOption("showAggroPercent", self:GetChecked())
    end)
    cbAggro:SetScript("OnShow", function(self)
        self:SetChecked(addon.Nameplates:GetOption("showAggroPercent"))
    end)
    
    -- Checkbox: Show Health Numbers
    local cbHealthNum = CreateFrame("CheckButton", "One4AllHealthNumCheck", panel, "InterfaceOptionsCheckButtonTemplate")
    cbHealthNum:SetPoint("TOPLEFT", cbAggro, "BOTTOMLEFT", 0, -8)
    cbHealthNum.Text:SetText("Show Health Numbers")
    cbHealthNum:SetScript("OnClick", function(self)
        addon.Nameplates:SetOption("showHealthNumbers", self:GetChecked())
    end)
    cbHealthNum:SetScript("OnShow", function(self)
        self:SetChecked(addon.Nameplates:GetOption("showHealthNumbers"))
    end)
    
    -- Checkbox: Show Health Percent
    local cbHealthPct = CreateFrame("CheckButton", "One4AllHealthPctCheck", panel, "InterfaceOptionsCheckButtonTemplate")
    cbHealthPct:SetPoint("TOPLEFT", cbHealthNum, "BOTTOMLEFT", 0, -8)
    cbHealthPct.Text:SetText("Show Health Percentage")
    cbHealthPct:SetScript("OnClick", function(self)
        addon.Nameplates:SetOption("showHealthPercent", self:GetChecked())
    end)
    cbHealthPct:SetScript("OnShow", function(self)
        self:SetChecked(addon.Nameplates:GetOption("showHealthPercent"))
    end)
    
    -- Checkbox: Stack Nameplates
    local cbStack = CreateFrame("CheckButton", "One4AllStackCheck", panel, "InterfaceOptionsCheckButtonTemplate")
    cbStack:SetPoint("TOPLEFT", cbHealthPct, "BOTTOMLEFT", 0, -8)
    cbStack.Text:SetText("Stack Nameplates in Combat (non-overlapping, clickable)")
    cbStack:SetScript("OnClick", function(self)
        addon.Nameplates:SetOption("stackNameplates", self:GetChecked())
    end)
    cbStack:SetScript("OnShow", function(self)
        self:SetChecked(addon.Nameplates:GetOption("stackNameplates"))
    end)
    
    -- Slider: Stack Offset
    local sliderOffset = CreateFrame("Slider", "One4AllStackOffsetSlider", panel, "OptionsSliderTemplate")
    sliderOffset:SetPoint("TOPLEFT", cbStack, "BOTTOMLEFT", 0, -24)
    sliderOffset:SetWidth(300)
    sliderOffset:SetMinMaxValues(20, 100)
    sliderOffset:SetValueStep(5)
    sliderOffset:SetObeyStepOnDrag(true)
    sliderOffset.Text:SetText("Stack Vertical Offset")
    sliderOffset.Low:SetText("20")
    sliderOffset.High:SetText("100")
    sliderOffset:SetScript("OnValueChanged", function(self, value)
        self.Value:SetText(math.floor(value))
        addon.Nameplates:SetOption("stackOffset", math.floor(value))
    end)
    sliderOffset:SetScript("OnShow", function(self)
        self:SetValue(addon.Nameplates:GetOption("stackOffset") or 40)
    end)
    
    -- Add to interface options
    if Settings and Settings.RegisterCanvasLayoutCategory then
        local category = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
        Settings.RegisterAddOnCategory(category)
    else
        InterfaceOptions_AddCategory(panel)
    end
end

-- Initialize config panel on PLAYER_LOGIN
addon:RegisterEvent("PLAYER_LOGIN", function()
    if addon.Config.RegisterOptions then
        addon.Config:RegisterOptions()
    end
end)