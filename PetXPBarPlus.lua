PetXPBarPlus = PetXPBarPlus or {}
local Addon = PetXPBarPlus
local PREFIX = "|cff1980ffPetXPBarPlus|r"
local Compat = Addon.Compat

local function Print(message)
    print(PREFIX .. ": " .. message)
end

local function SafeNumber(value)
    return type(value) == "number" and value or nil
end

local function GetHunterPetState()
    if type(HasPetUI) ~= "function" then
        return false, false
    end

    local ok, hasUI, isHunterPet = pcall(HasPetUI)
    if not ok then
        return false, false
    end

    return hasUI == true, isHunterPet == true
end

local function GetPetXP()
    if type(GetPetExperience) ~= "function" then
        return nil, nil
    end

    local ok, currentXP, nextXP = pcall(GetPetExperience)
    if not ok then
        return nil, nil
    end

    return SafeNumber(currentXP), SafeNumber(nextXP)
end

local function GetUnitLevel(unit)
    if type(UnitLevel) ~= "function" then
        return nil
    end

    local ok, level = pcall(UnitLevel, unit)
    if not ok then
        return nil
    end

    return SafeNumber(level)
end

local f = CreateFrame("Frame", "PetXPBarPlusFrame", UIParent)
f:SetSize(50, 10)
f:SetMovable(true)
f:SetClampedToScreen(true)
f:SetFrameStrata("MEDIUM")
f:SetUserPlaced(false)
f:EnableMouse(true)
f:RegisterForDrag("LeftButton")
f:SetScript("OnDragStart", function(self)
    if not self.isLocked then
        self.isDragging = true
        self:StartMoving()
        self:SetUserPlaced(false)
    end
end)
local function FinishDrag(self)
    if not self.isDragging then
        return
    end
    self:StopMovingOrSizing()
    self:SetUserPlaced(false)
    if Addon.SavePosition then
        Addon.SavePosition()
    end
    self.isDragging = false
end
f:SetScript("OnDragStop", FinishDrag)
f:SetScript("OnHide", FinishDrag)
f:Hide()
f.isLocked = false

local xpTicker
local lastXP
local lastNextXP
local lastPetLevel

local function GetNativePetFrame()
    return _G.PetFrame
end

-- SavedVariables own the position; the native frame is only a default-placement hint.
local function SavePosition()
    if not Addon.db then
        return
    end

    local left, top = f:GetLeft(), f:GetTop()
    local rootLeft, rootTop = UIParent:GetLeft(), UIParent:GetTop()
    if not (left and top and rootLeft and rootTop) then
        return
    end

    local x, y = left - rootLeft, top - rootTop
    Addon.db.position = {
        anchor = "UIParent",
        point = "TOPLEFT",
        relativePoint = "TOPLEFT",
        x = x,
        y = y,
    }
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x, y)
    f:SetUserPlaced(false)
end
Addon.SavePosition = SavePosition

local function RestorePosition()
    if not Addon.db or f.isDragging then
        return
    end

    local position = Addon.db.position
    local petFrame = GetNativePetFrame()
    f:ClearAllPoints()
    if type(position) == "table" and position.anchor == "UIParent" then
        f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", position.x or 0, position.y or 0)
    elseif petFrame and petFrame:IsVisible() then
        -- Convert older PetFrame-relative saves once the native frame is available.
        if type(position) == "table" and position.point and position.relativePoint then
            f:SetPoint(position.point, petFrame, position.relativePoint, position.x or 0, position.y or 0)
        else
            f:SetPoint("TOPLEFT", petFrame, "BOTTOMLEFT", Compat.isForever and 0 or -2, 12)
        end
        SavePosition()
    else
        f:SetPoint("CENTER", UIParent, "CENTER", -100, -120)
    end
end

function Addon.ResetPosition()
    if Addon.db then
        Addon.db.position = nil
    end
    RestorePosition()
    return true
end

function Addon.SetLocked(locked)
    if locked then
        FinishDrag(f)
    end
    f.isLocked = locked and true or false
    f:EnableMouse(not f.isLocked)
    if Addon.db then
        Addon.db.locked = f.isLocked
    end
end

function Addon.ApplyXPBarColor()
    local db = Addon.db
    if db and type(db.xpColor) == "table" then
        f.bar:SetStatusBarColor(db.xpColor.r or 1, db.xpColor.g or 1, db.xpColor.b or 1)
    elseif Compat.isForever then
        f.bar:SetStatusBarColor(0.58, 0.24, 0.86)
    else
        f.bar:SetStatusBarColor(25 / 255, 125 / 255, 255 / 255)
    end
end

f.bar = CreateFrame("StatusBar", nil, f)
f.bar:SetWidth(46)
f.bar:SetHeight(8)
f.bar:SetPoint("LEFT", f, "LEFT", 2, 0)
f.bar:SetMinMaxValues(0, 100)
f.bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
local statusTexture = f.bar:GetStatusBarTexture()
if statusTexture then
    statusTexture:SetHorizTile(false)
    statusTexture:SetVertTile(false)
end
-- Forever uses purple for the player's experience bar; mirror that visual language.
if Compat.isForever then
    f.bar:SetStatusBarColor(0.58, 0.24, 0.86)
else
    f.bar:SetStatusBarColor(25 / 255, 125 / 255, 255 / 255)
end

f.bar.border = f.bar:CreateTexture("PetXPBarBorder", "OVERLAY")
f.bar.border:SetTexture("Interface\\Tooltips\\UI-StatusBar-Border")

local edges = {}
for i = 1, 4 do
    edges[i] = f.bar:CreateTexture(nil, "OVERLAY")
    edges[i]:SetColorTexture(0, 0, 0, 1)
end

function Addon.ApplyBarSize()
    local db = Addon.db
    if not db then
        return
    end

    local width = math.max(30, math.min(300, tonumber(db.barWidth) or 46))
    local height = math.max(4, math.min(32, tonumber(db.barHeight) or 8))
    local border = math.max(0, math.min(5, tonumber(db.borderThickness) or 1))
    f:SetSize(width + 4, height + 2)
    f.bar:SetSize(width, height)

    -- Preserve the native artwork at the default thickness.
    f.bar.border:ClearAllPoints()
    local inset = Compat.isForever and 1 or 0
    f.bar.border:SetPoint("TOPLEFT", f.bar, "TOPLEFT", -inset, inset)
    f.bar.border:SetPoint("BOTTOMRIGHT", f.bar, "BOTTOMRIGHT", inset, -inset)
    f.bar.border:SetShown(border == 1)

    for i = 1, 4 do
        edges[i]:ClearAllPoints()
        edges[i]:SetShown(border > 1)
    end
    if border > 1 then
        edges[1]:SetPoint("BOTTOMLEFT", f.bar, "TOPLEFT", -border, 0)
        edges[1]:SetSize(width + border * 2, border)
        edges[2]:SetPoint("TOPLEFT", f.bar, "BOTTOMLEFT", -border, 0)
        edges[2]:SetSize(width + border * 2, border)
        edges[3]:SetPoint("TOPRIGHT", f.bar, "TOPLEFT")
        edges[3]:SetSize(border, height)
        edges[4]:SetPoint("TOPLEFT", f.bar, "TOPRIGHT")
        edges[4]:SetSize(border, height)
    end
end

-- Optional percentage text sits below the bar to avoid the pet level badge.
f.bar.percentText = f.bar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
f.bar.percentText:SetPoint("TOP", f.bar, "BOTTOM", 0, -3)
f.bar.percentText:SetTextColor(1, 1, 1)
local percentFont = f.bar.percentText:GetFont()
if percentFont then
    f.bar.percentText:SetFont(percentFont, 9, "OUTLINE")
end
f.bar.percentText:Hide()

-- Pet level display. Forever receives the compact medallion treatment;
-- Classic Era/Anniversary retain the original text presentation.
f.levelBadge = CreateFrame("Frame", "PetXPBarPlusLevelBadge", f)
f.levelBadge:SetSize(23, 23)
f.levelBadge:SetFrameLevel(f:GetFrameLevel() + 8)
if Compat.isForever then
    f.levelBadge:SetPoint("BOTTOM", f.bar, "TOPLEFT", 0, -6)
else
    f.levelBadge:SetPoint("BOTTOM", f.bar, "TOPLEFT", 7, 0)
end

-- Build the pet badge from simple native primitives instead of reusing
-- UI-TargetingFrame-LevelBackground. That atlas is not a standalone circle
-- in Forever and rendered as the square/gradient artifact seen in testing.
-- Use Blizzard's actual unit-frame level-border artwork rather than trying
-- to simulate the bronze ring with two tinted circles.
f.levelBadge.inner = f.levelBadge:CreateTexture(nil, "BACKGROUND")
f.levelBadge.inner:SetPoint("CENTER")
f.levelBadge.inner:SetSize(21, 21)
f.levelBadge.inner:SetTexture("Interface\\COMMON\\Indicator-Gray")
f.levelBadge.inner:SetVertexColor(0.035, 0.035, 0.035, 1)

f.levelBadge.border = f.levelBadge:CreateTexture(nil, "BORDER")
f.levelBadge.border:SetPoint("CENTER")
f.levelBadge.border:SetSize(27, 27)
f.levelBadge.border:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame")
-- Crop the circular level medallion/ring from Blizzard's targeting-frame sheet.
f.levelBadge.border:SetTexCoord(0.41015625, 0.52734375, 0.74609375, 0.98046875)

f.levelBadge.text = f.levelBadge:CreateFontString("PetXPBarText", "OVERLAY", "GameFontNormalSmall")
f.levelBadge.text:SetPoint("CENTER", 0, 0)
f.levelBadge.text:SetTextColor(1, 1, 1)
local badgeFont, _, badgeFlags = f.levelBadge.text:GetFont()
if badgeFont and Compat.isForever then
    f.levelBadge.text:SetFont(badgeFont, 8, badgeFlags)
end

if not Compat.isForever then
    f.levelBadge.inner:Hide()
    f.levelBadge.border:Hide()
    f.levelBadge:SetSize(1, 1)
    f.levelBadge.text:SetTextColor(1, 0.82, 0)
end

local function UpdatePetXP()
    local hasUI, isHunterPet = GetHunterPetState()
    if not (hasUI and isHunterPet) then
        f.bar:SetValue(0)
        f.bar.percentText:Hide()
        f.levelBadge.text:SetText("")
        return
    end

    local currentXP, nextXP = GetPetXP()
    local level = GetUnitLevel("pet")

    if currentXP and nextXP and nextXP > 0 then
        local percent = math.max(0, math.min(100, (currentXP / nextXP) * 100))
        f.bar:SetValue(percent)
        if Addon.db and Addon.db.showXPPercent and f.bar:IsShown() then
            local decimals = Addon.db.xpPercentDecimals == 1 and 1 or 0
            f.bar.percentText:SetText(string.format("%." .. decimals .. "f%%", percent))
            f.bar.percentText:Show()
        else
            f.bar.percentText:Hide()
        end
    else
        f.bar:SetValue(0)
        f.bar.percentText:Hide()
    end

    f.levelBadge.text:SetText(level or "")
end

Addon.UpdatePetXP = UpdatePetXP

local function StopXPTicker()
    if xpTicker then
        xpTicker:Cancel()
        xpTicker = nil
    end
end

local function ApplyDisplayOptions()
    local db = Addon.db
    if not db then
        return
    end

    local playerLevel = GetUnitLevel("player")
    local petLevel = GetUnitLevel("pet")
    local maxLevel = Compat.GetLevelCap()

    -- A hunter pet cannot earn XP while it is caught up to its hunter.
    -- At the client level cap, neither the XP bar nor pet-level label is useful.
    local petAtHunterLevel = playerLevel and petLevel and petLevel >= playerLevel
    local petAtLevelCap = petLevel and maxLevel and petLevel >= maxLevel

    local xpBarEligible = db.alwaysShowXPBar or (not petAtHunterLevel and not petAtLevelCap)
    local petLevelEligible = db.alwaysShowPetLevel or not petAtLevelCap

    if db.showXPBar and xpBarEligible then
        f.bar:Show()
        if db.showXPPercent then
            UpdatePetXP()
        else
            f.bar.percentText:Hide()
        end
    else
        f.bar:Hide()
        f.bar.percentText:Hide()
    end

    if db.showPetLevel and petLevelEligible then
        f.levelBadge:Show()
    else
        f.levelBadge:Hide()
    end
end
Addon.ApplyDisplayOptions = ApplyDisplayOptions

local function HunterPetActive()
    local hasUI, isHunterPet = GetHunterPetState()
    if not (hasUI and isHunterPet) then
        f:Hide()
        f.levelBadge:Hide()
        StopXPTicker()
        return
    end

    local playerLevel = GetUnitLevel("player")
    local petLevel = GetUnitLevel("pet")
    local maxLevel = Compat.GetLevelCap()

    -- If Forever withholds one of these values, prefer showing the frame
    -- rather than incorrectly hiding it.
    local shouldShow = true
    if playerLevel and petLevel and maxLevel then
        shouldShow = playerLevel < maxLevel or petLevel < maxLevel
    end

    if not shouldShow and not (Addon.db and (Addon.db.alwaysShowXPBar or Addon.db.alwaysShowPetLevel)) then
        f:Hide()
        f.levelBadge:Hide()
        StopXPTicker()
        return
    end

    if Addon.db then
        Addon.ApplyBarSize()
        Addon.SetLocked(Addon.db.locked)
        Addon.ApplyXPBarColor()
    end
    f:Show()
    RestorePosition()
    UpdatePetXP()
    ApplyDisplayOptions()

    if not xpTicker then
        xpTicker = C_Timer.NewTicker(1, function()
            if not f:IsShown() then
                return
            end

            local currentXP, nextXP = GetPetXP()
            local level = GetUnitLevel("pet")

            if currentXP ~= lastXP or nextXP ~= lastNextXP or level ~= lastPetLevel then
                UpdatePetXP()
                ApplyDisplayOptions()
                lastXP = currentXP
                lastNextXP = nextXP
                lastPetLevel = level
            end
        end)
    end
end

local function PrintDiagnostics()
    local version, build, _, interfaceVersion = GetBuildInfo()
    local hasUI, isHunterPet = GetHunterPetState()
    local currentXP, nextXP = GetPetXP()

    Print("diagnostics")
    print("  Client: " .. tostring(version) .. " (" .. tostring(build) .. "), Interface " .. tostring(interfaceVersion))
    print("  PetFrame: " .. tostring(GetNativePetFrame() ~= nil))
    print("  HasPetUI: " .. tostring(hasUI) .. ", hunter pet: " .. tostring(isHunterPet))
    print("  GetPetExperience API: " .. tostring(type(GetPetExperience) == "function"))
    print("  Pet XP: " .. tostring(currentXP) .. " / " .. tostring(nextXP))
    print("  Pet level: " .. tostring(GetUnitLevel("pet")))
    print("  Level cap: " .. tostring(Compat.GetLevelCap()))
    print("  Forever client: " .. tostring(Compat.isForever))
end

SLASH_PXP1 = "/pxp"
SlashCmdList.PXP = function(msg)
    msg = strtrim((msg or ""):lower())

    if msg == "reset" then
        if Addon.ResetPosition() then
            Print("reset to its default position")
        end
    elseif msg == "lock" then
        Addon.SetLocked(true)
        Print("frame is now LOCKED")
    elseif msg == "unlock" then
        Addon.SetLocked(false)
        Print("is now UNLOCKED and may be dragged to reposition")
    elseif msg == "options" or msg == "config" then
        if PetXPBarPlus and PetXPBarPlus.OpenOptions then
            PetXPBarPlus.OpenOptions()
        else
            Print("open Options > AddOns > PetXPBarPlus")
        end
    elseif msg == "debug" or msg == "diag" then
        PrintDiagnostics()
    else
        Print("Commands:")
        print("  /pxp lock   - Lock the XP bar in place")
        print("  /pxp unlock - Unlock the XP bar for repositioning")
        print("  /pxp reset  - Reset the XP bar to its default position")
        print("  /pxp options - Open the options pane")
        print("  /pxp debug   - Print Forever API diagnostics")
    end
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("UNIT_PET")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("PLAYER_ALIVE")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("UNIT_PET_EXPERIENCE")

eventFrame:SetScript("OnEvent", function(_, event, unit)
    if
        event == "UNIT_PET"
        or event == "PLAYER_LOGIN"
        or event == "PLAYER_ALIVE"
        or event == "PLAYER_ENTERING_WORLD"
    then
        HunterPetActive()
    elseif event == "UNIT_PET_EXPERIENCE" and (unit == nil or unit == "pet") then
        UpdatePetXP()
        ApplyDisplayOptions()
    end
end)

