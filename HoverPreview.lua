local _, TC = ...

local enabled = true
local pendingIndex
local hoverTime = 0
local elapsedTime = 0

local function IsWriting()
    local edit = TC.editBox

    return TC.writing
        or (edit and edit:HasFocus())
end

local function ResetHover()
    pendingIndex = nil
    hoverTime = 0
end

local function HoveredTab()
    for index,tab in ipairs(TC.tabs or {}) do
        if tab.button
        and tab.button:IsVisible()
        and tab.button:IsMouseOver()
        and not tab.detached then
            return index
        end
    end
end

local function SelectByHover(index)
    if IsWriting() then return end
    if index == TC.selected then return end

    local tab = TC.tabs[index]

    if not tab or tab.detached then return end

    -- Ne pas changer la destination pendant
    -- l'utilisation d'une fenetre detachee.
    for _,w in pairs(TC.detachedWindows or {}) do
        if w.composer == TC.composer then
            return
        end
    end

    -- Conserver l'ordre actuel des onglets.
    TC.keepTabOrder = true

    -- Selection reelle, sans activer la saisie.
    TC.selected = index
    tab.unread = 0

    TC.view:Clear()

    for _,entry in ipairs(tab.history or {}) do
        TC.view:AddMessage(
            entry.text,entry.r,entry.g,entry.b
        )
    end

    TC.view:ScrollToBottom()

    TC.SetExpanded(true)
    TC.RefreshTabs()

    if TC.RefreshComposer then
        TC.RefreshComposer()
    end

    if TC.UpdateMessageArea then
        TC.UpdateMessageArea()
    end
end

local function Update(_,elapsed)
    elapsedTime = elapsedTime + elapsed

    if elapsedTime < 0.03 then return end

    local dt = elapsedTime
    elapsedTime = 0

    if not enabled or IsWriting() then
        ResetHover()
        return
    end

    local index = HoveredTab()

    if not index or index == TC.selected then
        ResetHover()
        return
    end

    if pendingIndex ~= index then
        pendingIndex = index
        hoverTime = 0
        return
    end

    hoverTime = hoverTime + dt

    if hoverTime >= 0.15 then
        ResetHover()
        SelectByHover(index)
    end
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")

loader:SetScript("OnEvent",function(self)
    self:UnregisterAllEvents()

    C_Timer.After(2.5,function()
        if not TC.tabs or not TC.view then return end

        TchatchimieDB = TchatchimieDB or {}

        enabled = TchatchimieDB.hoverPreview ~= false

        self:SetScript("OnUpdate",Update)

        SLASH_TCHATCHIMIEHOVER1 = "/tcsurvol"

        SlashCmdList.TCHATCHIMIEHOVER = function()
            enabled = not enabled
            TchatchimieDB.hoverPreview = enabled

            ResetHover()

            if enabled then
                print("Tchatchimie : selection au survol activee.")
            else
                print("Tchatchimie : selection au survol desactivee.")
            end
        end
    end)
end)