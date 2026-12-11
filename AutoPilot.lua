local FADE_DURATION = 0.6
local HINT_IDLE_DURATION = 3

local frame = CreateFrame("Frame", nil, WorldFrame)
local hint = CreateFrame("Frame", nil, WorldFrame, "BackdropTemplate")

local bagParent = CreateFrame("Frame", nil, WorldFrame)
bagParent:SetAllPoints(UIParent)

local onTaxi = false
local uiVisible = true
local currentAlpha = 1
local targetAlpha = 1
local cursorX, cursorY
local hintExpiresAt
local bagsDetached = false
local bagsVisible = false

local hiddenCVars = {
    "UnitNameOwn",
    "UnitNameFriendlyPlayerName",
    "UnitNameEnemyPlayerName",
    "UnitNameFriendlyMinionName",
    "UnitNameEnemyMinionName",
    "UnitNameNPC",
    "UnitNameHostleNPC",
    "UnitNameFriendlySpecialNPCName",
    "UnitNameInteractiveNPC",
    "UnitNameNonCombatCreatureName",
    "nameplateShowAll",
    "nameplateShowFriends",
    "nameplateShowEnemies",
    "nameplateShowFriendlyPlayers",
    "nameplateShowFriendlyNpcs",
    "nameplateShowSelf",
}

local savedCVars

local hintTranslations = {
    enUS = {
        hide = "Press %s to hide the UI",
        show = "Press %s to show the UI",
        unbound = "No key assigned to Toggle User Interface",
    },
    deDE = {
        hide = "%s drücken, um die UI auszublenden",
        show = "%s drücken, um die UI einzublenden",
        unbound = "Interface-Taste nicht belegt",
    },
    frFR = {
        hide = "Appuyez sur %s pour masquer l’interface",
        show = "Appuyez sur %s pour afficher l’interface",
        unbound = "Aucun raccourci pour afficher ou masquer l’interface",
    },
    esES = {
        hide = "Pulsa %s para ocultar la interfaz",
        show = "Pulsa %s para mostrar la interfaz",
        unbound = "No hay una tecla asignada para alternar la interfaz",
    },
    esMX = {
        hide = "Presiona %s para ocultar la interfaz",
        show = "Presiona %s para mostrar la interfaz",
        unbound = "No hay una tecla asignada para alternar la interfaz",
    },
    itIT = {
        hide = "Premi %s per nascondere l’interfaccia",
        show = "Premi %s per mostrare l’interfaccia",
        unbound = "Nessun tasto assegnato per mostrare o nascondere l’interfaccia",
    },
    ptBR = {
        hide = "Pressione %s para ocultar a interface",
        show = "Pressione %s para mostrar a interface",
        unbound = "Nenhuma tecla atribuída para alternar a interface",
    },
    ruRU = {
        hide = "Нажмите %s, чтобы скрыть интерфейс",
        show = "Нажмите %s, чтобы показать интерфейс",
        unbound = "Клавиша для переключения интерфейса не назначена",
    },
    koKR = {
        hide = "%s 키를 눌러 인터페이스 숨기기",
        show = "%s 키를 눌러 인터페이스 표시하기",
        unbound = "인터페이스 전환에 지정된 키가 없습니다",
    },
    zhCN = {
        hide = "按 %s 隐藏界面",
        show = "按 %s 显示界面",
        unbound = "未设置切换界面的快捷键",
    },
    zhTW = {
        hide = "按 %s 隱藏介面",
        show = "按 %s 顯示介面",
        unbound = "尚未設定切換介面的快捷鍵",
    },
}

local hintText = hintTranslations[GetLocale()] or hintTranslations.enUS

local function HideWorldNames()
    if savedCVars then
        return
    end

    savedCVars = {}

    for _, name in ipairs(hiddenCVars) do
        local value = GetCVar(name)

        if value ~= nil then
            savedCVars[name] = value
            SetCVar(name, "0")
        end
    end
end

local function RestoreWorldNames()
    if not savedCVars then
        return
    end

    for name, value in pairs(savedCVars) do
        SetCVar(name, value)
    end

    savedCVars = nil
end

hint:SetSize(245, 30)
hint:SetPoint("BOTTOMLEFT", WorldFrame, "BOTTOMLEFT", 20, 20)
hint:SetFrameStrata("TOOLTIP")
hint:SetBackdrop({
    bgFile = "Interface\\Buttons\\WHITE8X8",
})
hint:SetBackdropColor(0, 0, 0, 0.35)
hint:SetAlpha(0.65)

local label = hint:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
label:SetPoint("CENTER")
label:SetTextColor(1, 1, 1)
label:SetShadowColor(0, 0, 0, 1)
label:SetShadowOffset(1, -1)

hint:Hide()

local function UpdateHint()
    if not onTaxi or not hintExpiresAt or bagsVisible then
        hint:Hide()
        return
    end

    local key = GetBindingKey("TOGGLEUI")
    if key then
        local message = uiVisible and hintText.hide or hintText.show
        label:SetText(message:format(GetBindingText(key, "KEY_")))
    else
        label:SetText(hintText.unbound)
    end

    hint:SetWidth(math.max(245, label:GetStringWidth() + 24))
    hint:Show()
end

local function UpdateBagParent()
    local detach = not uiVisible
    if InCombatLockdown() or bagsDetached == detach then
        return
    end

    local bagBarParent = BagsBar:GetParent()
    if uiVisible then
        ContainerFrame_ClearFullScreenFrame()
    else
        bagParent:SetScale(UIParent:GetEffectiveScale() / WorldFrame:GetEffectiveScale())
        ContainerFrame_SetFullScreenFrame(bagParent)
    end
    -- Blizzard moves the bag bar with the panels. Keep the bar with the rest of the UI.
    FrameUtil.SetParentMaintainRenderLayering(BagsBar, bagBarParent)
    bagsDetached = detach
end

local function AreBagsVisible()
    return not uiVisible and bagsDetached and IsAnyBagOpen()
end

local function SetInterfaceVisible(visible)
    uiVisible = visible
    targetAlpha = visible and 1 or 0

    if visible then
        UIParent:Show()
        RestoreWorldNames()
    else
        HideWorldNames()
    end

    UpdateBagParent()
    bagsVisible = AreBagsVisible()
    UpdateHint()
end

local function UpdateTaxiHint()
    local containersVisible = AreBagsVisible()
    if containersVisible ~= bagsVisible then
        bagsVisible = containersVisible
        UpdateHint()
    end

    local x, y = GetCursorPosition()
    local now = GetTime()

    if x ~= cursorX or y ~= cursorY then
        cursorX, cursorY = x, y
        local wasHidden = not hintExpiresAt
        hintExpiresAt = now + HINT_IDLE_DURATION
        if wasHidden then
            UpdateHint()
        end
    elseif hintExpiresAt and now >= hintExpiresAt then
        hintExpiresAt = nil
        UpdateHint()
    end
end

local function UpdateInterfaceFade(elapsed)
    if currentAlpha == targetAlpha then
        return
    end

    local step = elapsed / FADE_DURATION

    if currentAlpha < targetAlpha then
        currentAlpha = math.min(targetAlpha, currentAlpha + step)
    else
        currentAlpha = math.max(targetAlpha, currentAlpha - step)
    end

    UIParent:SetAlpha(currentAlpha)

    if currentAlpha == 0 then
        UIParent:Hide()
    end
end

frame:SetScript("OnUpdate", function(_, elapsed)
    if onTaxi then
        UpdateTaxiHint()
    end
    UpdateInterfaceFade(elapsed)
end)

local toggleButton = CreateFrame("Button", "AutoPilotInterfaceToggleButton", WorldFrame)
toggleButton:RegisterForClicks("AnyDown")
toggleButton:SetScript("OnClick", function()
    if not InCombatLockdown() then
        SetInterfaceVisible(not uiVisible)
    end
end)

local function UpdateInterfaceBindings()
    if InCombatLockdown() then
        return
    end

    ClearOverrideBindings(toggleButton)

    for _, key in ipairs({GetBindingKey("TOGGLEUI")}) do
        SetOverrideBindingClick(toggleButton, false, key, toggleButton:GetName())
    end
end

local function UpdateFlightState()
    local flying = UnitOnTaxi("player") and true or false

    if flying == onTaxi then
        return
    end

    onTaxi = flying
    hintExpiresAt = nil
    if onTaxi then
        cursorX, cursorY = GetCursorPosition()
    end
    SetInterfaceVisible(not onTaxi)
end

local events = CreateFrame("Frame", nil, WorldFrame)

events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("PLAYER_CONTROL_LOST")
events:RegisterEvent("PLAYER_CONTROL_GAINED")
events:RegisterEvent("UPDATE_BINDINGS")
events:RegisterEvent("PLAYER_REGEN_ENABLED")

events:SetScript("OnEvent", function(_, event)
    if event == "UPDATE_BINDINGS" then
        UpdateInterfaceBindings()
        UpdateHint()
    elseif event == "PLAYER_REGEN_ENABLED" then
        UpdateInterfaceBindings()
        UpdateBagParent()
    else
        C_Timer.After(0.1, UpdateFlightState)
    end
end)

UpdateInterfaceBindings()
