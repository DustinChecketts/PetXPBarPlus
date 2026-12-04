local ADDON_NAME = ...
PetXPBarPlus = PetXPBarPlus or {}
local Addon = PetXPBarPlus
local Compat = Addon.Compat

local PURPLE = { r = 108 / 255, g = 0, b = 187 / 255 }
local BLUE = { r = 8 / 255, g = 36 / 255, b = 161 / 255 }

local DEFAULTS = {
    showXPBar = true,
    showPetLevel = true,
    showXPPercent = false,
    xpPercentDecimals = 0,
    xpShadowOpacity = 60,
    alwaysShowXPBar = false,
    alwaysShowPetLevel = false,
    locked = false,
    barWidth = Compat.isForever and 102 or 46,
    barHeight = Compat.isForever and 9 or 8,
    borderThickness = 1,
    badgeSize = Compat.isForever and 24 or 23,
    badgeFontSize = 10,
    showBadgeBackground = Compat.isForever,
    badgeX = Compat.isForever and -7 or 7,
    badgeY = Compat.isForever and -15 or 0,
}
Addon.DEFAULTS = DEFAULTS

local function CopyColor(color)
    return { r = color.r, g = color.g, b = color.b }
end

local function DefaultBadgeColor()
    return { r = 1, g = Compat.isForever and 1 or 0.82, b = Compat.isForever and 1 or 0 }
end

local function InitializeDB()
    PetXPBarPlusDB = type(PetXPBarPlusDB) == "table" and PetXPBarPlusDB or {}
    Addon.db = PetXPBarPlusDB

    for key, value in pairs(DEFAULTS) do
        if Addon.db[key] == nil then
            Addon.db[key] = value
        end
    end

    if type(Addon.db.badgeTextColor) ~= "table" then
        Addon.db.badgeTextColor = DefaultBadgeColor()
    end
    if Addon.db.xpColorMode == "purple" then
        Addon.db.xpColor = CopyColor(PURPLE)
    elseif Addon.db.xpColorMode == "blue" then
        Addon.db.xpColor = CopyColor(BLUE)
    end
    if type(Addon.db.xpColor) ~= "table" then
        Addon.db.xpColor = CopyColor(Compat.isForever and PURPLE or BLUE)
    end
end

local controls = {}
local colorRadios = {}
local customLabel
local customSample
local precisionRadios = {}
local sliders = {}
local refreshingSliders = false

local function ColorToHex(color)
    local r = math.floor((color.r or 0) * 255 + 0.5)
    local g = math.floor((color.g or 0) * 255 + 0.5)
    local b = math.floor((color.b or 0) * 255 + 0.5)
    return string.format("#%02X%02X%02X", r, g, b)
end

local function SameColor(a, b)
    return a and b and math.abs(a.r - b.r) < 0.001 and math.abs(a.g - b.g) < 0.001 and math.abs(a.b - b.b) < 0.001
end

local function Apply()
    Addon.ApplyBadgeAppearance()
    Addon.ApplyPercentAppearance()
    if Addon.ApplyBarSize then
        Addon.ApplyBarSize()
    end
    if Addon.ApplyDisplayOptions then
        Addon.ApplyDisplayOptions()
    end
    if Addon.ApplyXPBarColor then
        Addon.ApplyXPBarColor()
    end
    if Addon.UpdatePetXP then
        Addon.UpdatePetXP()
    end
    if Addon.SetLocked then
        Addon.SetLocked(Addon.db.locked)
    end
end

local function RefreshControls()
    refreshingSliders = true
    for key, slider in pairs(sliders) do
        slider:SetValue(tonumber(Addon.db[key]) or DEFAULTS[key])
    end
    refreshingSliders = false
    for key, check in pairs(controls) do
        check:SetChecked(Addon.db[key])
    end
    local mode = Addon.db.xpColorMode
    if not mode then
        if SameColor(Addon.db.xpColor, PURPLE) then
            mode = "purple"
        elseif SameColor(Addon.db.xpColor, BLUE) then
            mode = "blue"
        else
            mode = "custom"
        end
    end
    for key, radio in pairs(colorRadios) do
        radio:SetChecked(key == mode)
    end
    for decimals, radio in pairs(precisionRadios) do
        radio:SetChecked((Addon.db.xpPercentDecimals == 1 and 1 or 0) == decimals)
    end
    if customSample then
        local color = mode == "custom" and Addon.db.xpColor or { r = 1, g = 1, b = 1 }
        customSample:SetColorTexture(color.r, color.g, color.b)
    end
    if customLabel then
        customLabel:SetText(mode == "custom" and ("Custom (" .. ColorToHex(Addon.db.xpColor) .. ")") or "Custom (Pick)")
    end
end

local function SetColor(color, mode)
    Addon.db.xpColor = CopyColor(color)
    if mode then
        Addon.db.xpColorMode = mode
    end
    RefreshControls()
    Apply()
end

local function ResetDefaults()
    for key, value in pairs(DEFAULTS) do
        Addon.db[key] = value
    end
    Addon.db.badgeTextColor = DefaultBadgeColor()
    Addon.db.xpColor = CopyColor(Compat.isForever and PURPLE or BLUE)
    Addon.db.xpColorMode = Compat.isForever and "purple" or "blue"
    RefreshControls()
    Apply()
    if Addon.ResetPosition then
        Addon.ResetPosition()
    end
end
Addon.ResetDefaults = ResetDefaults

local categoryPanel = CreateFrame("Frame", "PetXPBarPlusOptionsPanel")
categoryPanel.name = "PetXPBarPlus"
local scroll = CreateFrame("ScrollFrame", nil, categoryPanel, "UIPanelScrollFrameTemplate")
scroll:SetPoint("TOPLEFT", 0, 0)
scroll:SetPoint("BOTTOMRIGHT", -26, 40)
local panel = CreateFrame("Frame", nil, scroll)
panel:SetSize(480, 640)
scroll:SetScrollChild(panel)

local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
title:SetPoint("TOPLEFT", 16, -16)
title:SetText("PetXPBarPlus")

local subtitle = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
subtitle:SetText("Pet experience display options.")

local function MakeCheckbox(label, key, y, x)
    local check = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
    check:SetPoint("TOPLEFT", x or 16, y)
    local textRegion = check.Text or check.text
    if textRegion then
        textRegion:SetText(label)
    end
    controls[key] = check
    check:SetScript("OnShow", function(self)
        if Addon.db then
            self:SetChecked(Addon.db[key])
        end
    end)
    check:SetScript("OnClick", function(self)
        Addon.db[key] = self:GetChecked() and true or false
        Apply()
    end)
    return check
end

MakeCheckbox("Show XP Bar", "showXPBar", -58)
MakeCheckbox("Show Pet Level", "showPetLevel", -58, 240)

local behaviorTitle = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
behaviorTitle:SetPoint("TOPLEFT", 16, -96)
behaviorTitle:SetText("Visibility Behavior")

MakeCheckbox("Always Show XP Bar", "alwaysShowXPBar", -120)
MakeCheckbox("Always Show Pet Level", "alwaysShowPetLevel", -120, 240)

local behaviorNote = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
behaviorNote:SetPoint("TOPLEFT", 16, -152)
behaviorNote:SetWidth(430)
behaviorNote:SetJustifyH("LEFT")
behaviorNote:SetText(
    "By default, the XP bar hides when your pet cannot gain XP, and the pet level hides at the level cap."
)

local appearanceTitle = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
appearanceTitle:SetPoint("TOPLEFT", 16, -194)
appearanceTitle:SetText("XP Bar Color")

local function MakeButton(label, x, y, width, onClick)
    local button = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    button:SetSize(width, 22)
    button:SetPoint("TOPLEFT", x, y)
    button:SetText(label)
    button:SetScript("OnClick", onClick)
    return button
end

local function MakeColorRadio(key, label, color, y)
    local radio = CreateFrame("CheckButton", nil, panel, "UIRadioButtonTemplate")
    radio:SetPoint("TOPLEFT", 16, y)
    colorRadios[key] = radio

    local sample = panel:CreateTexture(nil, "ARTWORK")
    sample:SetSize(18, 18)
    sample:SetPoint("LEFT", radio, "RIGHT", 4, 0)
    sample:SetColorTexture(color.r, color.g, color.b)

    local textRegion = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    textRegion:SetPoint("LEFT", sample, "RIGHT", 8, 0)
    textRegion:SetText(label)

    radio:SetScript("OnClick", function()
        SetColor(color, key)
    end)
    return radio, textRegion
end

MakeColorRadio("purple", "Forever", PURPLE, -218)
MakeColorRadio("blue", "Classic", BLUE, -248)

local customRadio = CreateFrame("CheckButton", nil, panel, "UIRadioButtonTemplate")
customRadio:SetPoint("TOPLEFT", 16, -278)
colorRadios.custom = customRadio

customSample = panel:CreateTexture(nil, "ARTWORK")
customSample:SetSize(18, 18)
customSample:SetPoint("LEFT", customRadio, "RIGHT", 4, 0)
customSample:SetColorTexture(1, 1, 1)

customLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
customLabel:SetPoint("LEFT", customSample, "RIGHT", 8, 0)
customLabel:SetText("Custom (Pick)")

local function OpenColorPicker()
    local old = CopyColor(Addon.db.xpColor)
    local oldMode = Addon.db.xpColorMode
    Addon.db.xpColorMode = "custom"
    RefreshControls()

    local function changed()
        local r, g, b = ColorPickerFrame:GetColorRGB()
        customSample:SetColorTexture(r, g, b)
        SetColor({ r = r, g = g, b = b }, "custom")
    end
    local function cancelled(previous)
        local restore = (type(previous) == "table" and previous.r) and previous or old
        customSample:SetColorTexture(restore.r, restore.g, restore.b)
        SetColor(restore, oldMode)
    end

    if ColorPickerFrame.SetupColorPickerAndShow then
        ColorPickerFrame:SetupColorPickerAndShow({
            r = old.r,
            g = old.g,
            b = old.b,
            swatchFunc = changed,
            cancelFunc = cancelled,
            hasOpacity = false,
        })
    else
        ColorPickerFrame.hasOpacity = false
        ColorPickerFrame.previousValues = old
        ColorPickerFrame.func = changed
        ColorPickerFrame.cancelFunc = cancelled
        ColorPickerFrame:SetColorRGB(old.r, old.g, old.b)
        ColorPickerFrame:Show()
    end
end
customRadio:SetScript("OnClick", OpenColorPicker)
customLabel:SetScript("OnMouseDown", OpenColorPicker)
customLabel:EnableMouse(true)
local positionTitle = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
positionTitle:SetPoint("TOPLEFT", 16, -322)
positionTitle:SetText("Position")

MakeCheckbox("Lock Position", "locked", -344)
MakeButton("Reset Position", 42, -376, 112, function()
    if Addon.ResetPosition then
        Addon.ResetPosition()
    end
end)

local percentTitle = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
percentTitle:SetPoint("TOPLEFT", 240, -194)
percentTitle:SetText("XP Percentage")

MakeCheckbox("Always Show XP Percentage", "showXPPercent", -218, 240)

local function MakePrecisionRadio(decimals, label, y)
    local radio = CreateFrame("CheckButton", nil, panel, "UIRadioButtonTemplate")
    radio:SetPoint("TOPLEFT", 260, y)
    local text = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    text:SetPoint("LEFT", radio, "RIGHT", 6, 0)
    text:SetText(label)
    precisionRadios[decimals] = radio
    radio:SetScript("OnClick", function()
        Addon.db.xpPercentDecimals = decimals
        RefreshControls()
        Apply()
    end)
end

MakePrecisionRadio(0, "Whole percent (67%)", -250)
MakePrecisionRadio(1, "1 decimal (67.4%)", -280)

local function MakeSizeSlider(key, label, minimum, maximum, y, x)
    local slider = CreateFrame("Slider", nil, panel, "OptionsSliderTemplate")
    slider:SetPoint("TOPLEFT", x or 250, y)
    slider:SetSize(170, 16)
    slider:SetMinMaxValues(minimum, maximum)
    slider:SetValueStep(1)
    slider:SetObeyStepOnDrag(true)
    local caption = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    caption:SetPoint("BOTTOMLEFT", slider, "TOPLEFT", 0, 1)
    slider:SetScript("OnValueChanged", function(_, value)
        value = math.floor(value + 0.5)
        caption:SetText(label .. ": " .. value)
        if not refreshingSliders and Addon.db then
            Addon.db[key] = value
            Addon.ApplyBarSize()
            Addon.ApplyBadgeAppearance()
            Addon.ApplyPercentAppearance()
        end
    end)
    sliders[key] = slider
    caption:SetText(label .. ": " .. DEFAULTS[key])
end

MakeSizeSlider("xpShadowOpacity", "XP text shadow (%)", 0, 100, -322)
MakeSizeSlider("barWidth", "Bar width", 30, 300, -374)
MakeSizeSlider("barHeight", "Bar height", 4, 32, -417)
MakeSizeSlider("borderThickness", "Border thickness", 0, 5, -460)

local badgeTitle = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
badgeTitle:SetPoint("TOPLEFT", 16, -494)
badgeTitle:SetText("Pet Level Appearance")
MakeCheckbox("Show badge background", "showBadgeBackground", -514)
MakeSizeSlider("badgeSize", "Badge size", 12, 64, -558, 26)
MakeSizeSlider("badgeFontSize", "Level font size", 6, 32, -558)
MakeSizeSlider("badgeX", "Horizontal offset", -100, 100, -598, 26)
MakeSizeSlider("badgeY", "Vertical offset", -100, 100, -598)

MakeButton("Level Text Color", 250, -514, 150, function()
    local old = CopyColor(Addon.db.badgeTextColor)
    local function changed()
        local r, g, b = ColorPickerFrame:GetColorRGB()
        Addon.db.badgeTextColor = { r = r, g = g, b = b }
        Addon.ApplyBadgeAppearance()
    end
    local function cancelled()
        Addon.db.badgeTextColor = old
        Addon.ApplyBadgeAppearance()
    end
    if ColorPickerFrame.SetupColorPickerAndShow then
        ColorPickerFrame:SetupColorPickerAndShow({
            r = old.r,
            g = old.g,
            b = old.b,
            swatchFunc = changed,
            cancelFunc = cancelled,
            hasOpacity = false,
        })
    else
        ColorPickerFrame.hasOpacity = false
        ColorPickerFrame.previousValues = old
        ColorPickerFrame.func = changed
        ColorPickerFrame.cancelFunc = cancelled
        ColorPickerFrame:SetColorRGB(old.r, old.g, old.b)
        ColorPickerFrame:Show()
    end
end)

local defaultsButton = MakeButton("Defaults", 16, -650, 96, ResetDefaults)
defaultsButton:SetParent(categoryPanel)
defaultsButton:ClearAllPoints()
defaultsButton:SetPoint("BOTTOMLEFT", 16, 8)

categoryPanel:SetScript("OnShow", function()
    if Addon.db then
        RefreshControls()
    end
end)

local category = Compat.RegisterOptionsPanel(categoryPanel)

function Addon.OpenOptions()
    Compat.OpenOptionsPanel(categoryPanel, category)
end

-- SavedVariables are guaranteed to be available for this addon when
-- ADDON_LOADED fires. Initializing earlier can replace the table before the
-- client restores PetXPBarPlusDB, which makes settings appear to work for the
-- current session but revert after logout/reload on affected clients.
local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, _, loadedAddon)
    if loadedAddon ~= ADDON_NAME then
        return
    end

    self:UnregisterEvent("ADDON_LOADED")
    InitializeDB()
    RefreshControls()
    Apply()
end)
