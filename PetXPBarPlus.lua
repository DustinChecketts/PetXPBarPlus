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

-- Name of the active Edit Mode layout, or nil when the client doesn't expose it.
-- The position is stored per layout so each layout keeps its own spot for the bar.
local function GetLayoutKey()
    local manager = _G.EditModeManagerFrame
    if manager and manager.GetActiveLayoutInfo then
        local ok, info = pcall(manager.GetActiveLayoutInfo, manager)
        if ok and type(info) == "table" and type(info.layoutName) == "string" and info.layoutName ~= "" then
            return info.layoutName
        end
    end
    return nil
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
    local position = {
        anchor = "UIParent",
        point = "TOPLEFT",
        relativePoint = "TOPLEFT",
        x = x,
        y = y,
    }
    local layoutKey = GetLayoutKey()
    if layoutKey then
        Addon.db.positions = Addon.db.positions or {}
        Addon.db.positions[layoutKey] = position
    else
        Addon.db.position = position
    end
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x, y)
    f:SetUserPlaced(false)
end
Addon.SavePosition = SavePosition

local function RestorePosition()
    if not Addon.db or f.isDragging then
        return
    end

    -- A layout without its own saved spot starts from the shared position.
    local layoutKey = GetLayoutKey()
    local position = (layoutKey and Addon.db.positions and Addon.db.positions[layoutKey]) or Addon.db.position
    local petFrame = GetNativePetFrame()
    f:ClearAllPoints()
    if type(position) == "table" and position.anchor == "UIParent" then
        f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", position.x or 0, position.y or 0)
    elseif petFrame and petFrame:IsVisible() then
        -- Convert older PetFrame-relative saves once the native frame is available.
        if type(position) == "table" and position.point and position.relativePoint then
            f:SetPoint(position.point, petFrame, position.relativePoint, position.x or 0, position.y or 0)
        else
            f:SetPoint(
                "TOPLEFT",
                petFrame,
                "BOTTOMLEFT",
                Compat.isForever and 13.5 or -2,
                Compat.isForever and 12.7 or 12
            )
        end
        SavePosition()
    else
        f:SetPoint("CENTER", UIParent, "CENTER", -100, -120)
    end
end

function Addon.ResetPosition()
    if Addon.db then
        local layoutKey = GetLayoutKey()
        if layoutKey and Addon.db.positions then
            Addon.db.positions[layoutKey] = nil
        end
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

-- A plain texture avoids the inset rendering observed in Forever's StatusBar.
f.bar = CreateFrame("Frame", nil, f)
f.bar:SetSize(46, 8)
f.bar:SetPoint("LEFT", f, "LEFT", 2, 0)
f.bar.fill = f.bar:CreateTexture(nil, "ARTWORK")
f.bar.fill:SetPoint("TOPLEFT")
f.bar.fill:SetPoint("BOTTOMLEFT")
f.bar.fill:SetColorTexture(1, 1, 1, 1)

local function SetXPPercent(percent)
    f.bar.percent = math.max(0, math.min(100, percent))
    f.bar.fill:SetWidth(math.max(0.001, f.bar:GetWidth() * f.bar.percent / 100))
    f.bar.fill:SetShown(f.bar.percent > 0)
end

function Addon.ApplyXPBarColor()
    local db = Addon.db
    if db and type(db.xpColor) == "table" then
        f.bar.fill:SetColorTexture(db.xpColor.r or 1, db.xpColor.g or 1, db.xpColor.b or 1, 1)
    elseif Compat.isForever then
        f.bar.fill:SetColorTexture(108 / 255, 0, 187 / 255, 1)
    else
        f.bar.fill:SetColorTexture(8 / 255, 36 / 255, 161 / 255, 1)
    end
end

SetXPPercent(0)
Addon.ApplyXPBarColor()

-- Keep the rounded artwork above the fill; clip the fill with a stationary mask.
local borderTexture = f.bar:CreateTexture(nil, "OVERLAY")
borderTexture:SetTexture("Interface\\Tooltips\\UI-StatusBar-Border")

local fillMask
if f.bar.CreateMaskTexture and f.bar.fill.AddMaskTexture then
    fillMask = f.bar:CreateMaskTexture()
    fillMask:SetTexture("Interface\\Common\\common-iconmask.blp", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    fillMask:SetAllPoints(f.bar)
end
local maskAttached = false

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
    SetXPPercent(f.bar.percent or 0)

    borderTexture:ClearAllPoints()
    borderTexture:SetPoint("TOPLEFT", f.bar, "TOPLEFT", -border, border)
    borderTexture:SetPoint("BOTTOMRIGHT", f.bar, "BOTTOMRIGHT", border, -border)
    borderTexture:SetShown(border > 0)
    if fillMask and border > 0 and not maskAttached then
        f.bar.fill:AddMaskTexture(fillMask)
        maskAttached = true
    elseif fillMask and border == 0 and maskAttached then
        f.bar.fill:RemoveMaskTexture(fillMask)
        maskAttached = false
    end
end

-- Center percentage above the fill; poll mouse geometry without intercepting clicks.
f.bar.percentText = f.bar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
f.bar.percentText:SetPoint("CENTER", f.bar, "CENTER")
f.bar.percentText:SetTextColor(1, 1, 1)
local percentFont = f.bar.percentText:GetFont()
if percentFont then
    f.bar.percentText:SetFont(percentFont, 9, "OUTLINE")
end
f.bar.percentText:Hide()

local function RefreshPercentVisibility()
    local db = Addon.db
    local shown = db and f.bar:IsVisible() and f.bar.hasXP and (db.showXPPercent or f.bar:IsMouseOver())
    f.bar.percentText:SetShown(shown and true or false)
end

local hoverElapsed = 0
f.bar:SetScript("OnUpdate", function(_, elapsed)
    hoverElapsed = hoverElapsed + elapsed
    if hoverElapsed >= 0.1 then
        hoverElapsed = 0
        RefreshPercentVisibility()
    end
end)
f.bar:SetScript("OnHide", function()
    f.bar.percentText:Hide()
end)

-- Forever artwork and typography verified in-game on the native player badge.
f.levelBadge = CreateFrame("Frame", "PetXPBarPlusLevelBadge", f)
f.levelBadge:SetFrameLevel(f:GetFrameLevel() + 8)
f.levelBadge.background = f.levelBadge:CreateTexture(nil, "BACKGROUND")
f.levelBadge.background:SetAllPoints()
if Compat.isForever then
    f.levelBadge.background:SetAtlas("UI-HUD-UnitFrame-SmallCircle")
else
    f.levelBadge.background:SetTexture("Interface\\COMMON\\Indicator-Gray")
end

f.levelBadge.text = f.levelBadge:CreateFontString("PetXPBarText", "OVERLAY", "GameFontNormalSmall")
f.levelBadge.text:SetPoint("CENTER")
local badgeFont, _, badgeFlags = f.levelBadge.text:GetFont()

function Addon.ApplyBadgeAppearance()
    local db = Addon.db
    if not db then
        return
    end
    local size = math.max(12, math.min(64, tonumber(db.badgeSize) or 39))
    local fontSize = math.max(6, math.min(32, tonumber(db.badgeFontSize) or 14))
    f.levelBadge:SetSize(size, size)
    f.levelBadge:ClearAllPoints()
    f.levelBadge:SetPoint("BOTTOM", f.bar, "TOPLEFT", db.badgeX or 0, db.badgeY or 0)
    f.levelBadge.background:SetShown(db.showBadgeBackground)
    if badgeFont then
        f.levelBadge.text:SetFont(
            Compat.isForever and "Fonts\\FRIZQT__.TTF" or badgeFont,
            fontSize,
            Compat.isForever and "" or badgeFlags
        )
    end
    local color = db.badgeTextColor
    if type(color) == "table" then
        f.levelBadge.text:SetTextColor(color.r, color.g, color.b)
    end
end

local function UpdatePetXP()
    local hasUI, isHunterPet = GetHunterPetState()
    f.bar.hasXP = false
    if not (hasUI and isHunterPet) then
        SetXPPercent(0)
        f.bar.percentText:Hide()
        f.levelBadge.text:SetText("")
        return
    end

    local currentXP, nextXP = GetPetXP()
    local level = GetUnitLevel("pet")

    if currentXP and nextXP and nextXP > 0 then
        local percent = math.max(0, math.min(100, (currentXP / nextXP) * 100))
        SetXPPercent(percent)
        f.bar.hasXP = Addon.db ~= nil
        local decimals = Addon.db and Addon.db.xpPercentDecimals == 1 and 1 or 0
        f.bar.percentText:SetText(string.format("%." .. decimals .. "f%%", percent))
        RefreshPercentVisibility()
    else
        SetXPPercent(0)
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
        RefreshPercentVisibility()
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
        Addon.ApplyBadgeAppearance()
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
    print("  Edit Mode layout: " .. tostring(GetLayoutKey()))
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
-- Switching Edit Mode layouts moves the bar to that layout's saved spot. The event
-- is registered through pcall so clients without Edit Mode keep working.
pcall(eventFrame.RegisterEvent, eventFrame, "EDIT_MODE_LAYOUTS_UPDATED")

eventFrame:SetScript("OnEvent", function(_, event, unit)
    if event == "EDIT_MODE_LAYOUTS_UPDATED" then
        if f:IsShown() then
            RestorePosition()
        end
    elseif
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
