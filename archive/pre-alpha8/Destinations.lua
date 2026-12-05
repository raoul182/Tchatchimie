local _, TC = ...

local destinations = {}
local changing = 0
local restoring = false

local function ActiveIndex()
    local edit = TC.editBox

    if edit then
        for index,w in pairs(TC.detachedWindows or {}) do
            if edit:GetParent() == w.composer then
                return index
            end
        end
    end

    return TC.selected
end

local function Destination(index)
    local tab = TC.tabs[index]

    if not tab or not tab.kind then
        return nil
    end

    if not destinations[index] then
        destinations[index] = {
            kind = tab.kind
        }
    end

    return destinations[index]
end

local function Remember()
    if restoring or changing > 0 then
        return
    end

    local edit = TC.editBox

    if not edit
    or not edit:IsVisible()
    or not edit:HasFocus() then
        return
    end

    local index = ActiveIndex()
    local kind = edit:GetAttribute("chatType")
    local target = edit:GetAttribute("tellTarget")

    if not kind then return end

    -- Le module de routage doit d'abord
    -- transferer le chuchotement vers le RP.

    if kind == "WHISPER" then
        if index ~= 4 then return end
        if not target or target == "" then return end
    end

    if TC.RouteIndex and TC.RouteIndex(kind)
    and TC.RouteIndex(kind) ~= index then
        return
    end

    if not Destination(index) then return end

    destinations[index] = {
        kind = kind,
        target = target,
        channel = edit:GetAttribute("channelTarget")
    }
end

local function PaintDestination(index)
    local state = Destination(index)

    if not state then return end

    local w = TC.detachedWindows
        and TC.detachedWindows[index]

    local label = w and w.destination
        or TC.destinationLabel

    if not label then return end

    local labels = {
        SAY = "Dire",
        YELL = "Crier",
        GUILD = "Guilde",
        PARTY = "Groupe",
        RAID = "Raid",
        OFFICER = "Officier",
        WHISPER = "Chuchoter",
        CHANNEL = "Canal",
        INSTANCE_CHAT = "Instance",
        EMOTE = "Emote"
    }

    local value = labels[state.kind]
        or state.kind

    if state.kind == "WHISPER"
    and state.target then
        value = "À : "..state.target

    elseif state.kind == "CHANNEL"
    and state.channel then
        value = "Canal : "..tostring(state.channel)

    else
        value = value.." :"
    end

    label:SetText(value)

    local color = ChatTypeInfo
        and ChatTypeInfo[state.kind]

    if color then
        label:SetTextColor(
            color.r,color.g,color.b
        )

        if TC.editBox
        and ActiveIndex() == index then
            TC.editBox:SetTextColor(
                color.r,color.g,color.b
            )
        end
    end
end

local function Restore(index)
    if restoring then return end

    local state = Destination(index)
    local edit = TC.editBox

    if not state or not edit then return end
    if ActiveIndex() ~= index then return end

    restoring = true

    local ok,err = pcall(function()
        edit:SetAttribute(
            "chatType",state.kind
        )

        edit:SetAttribute(
            "tellTarget",state.target
        )

        edit:SetAttribute(
            "channelTarget",state.channel
        )

        if ChatEdit_UpdateHeader then
            ChatEdit_UpdateHeader(edit)
        end

        PaintDestination(index)
    end)

    restoring = false

    if not ok and TC.errors then
        table.insert(
            TC.errors,
            "Destinations: "..tostring(err)
        )
    end
end

local function Install()
    if not TC.editBox or not TC.tabs then
        return
    end

    if TC.destinationsInstalled then return end
    TC.destinationsInstalled = true

    local edit = TC.editBox

    for index in pairs(TC.tabs) do
        Destination(index)
    end

    -- Encadrer les changements de conversation.
    -- Les modifications internes du champ ne
    -- doivent pas remplacer la destination choisie.

    local originalSelect = TC.SelectTab

    TC.SelectTab = function(index,...)
        Remember()

        changing = changing + 1

        local ok,err = pcall(
            originalSelect,index,...
        )

        changing = changing - 1

        if not ok then error(err) end

        if ActiveIndex() == index then
            Restore(index)
        end
    end

    local originalOpen = TC.OpenComposer

    TC.OpenComposer = function(tab,...)
        local composer = TC.composer

        if not composer or not tab or not tab.kind then
            return
        end

        local alpha = composer:GetAlpha()

        -- Ne pas montrer les etats intermediaires.
        composer:SetAlpha(0)

        changing = changing + 1

        local ok,err = pcall(
            originalOpen,tab,...
        )

        changing = changing - 1

        if ok then
            ok,err = pcall(function()
                Restore(ActiveIndex())

                if TC.SyncComposerAppearance then
                    TC.SyncComposerAppearance()
                end

                if TC.RefreshNativeButtons then
                    TC.RefreshNativeButtons(true)
                end
            end)
        end

        composer:SetAlpha(alpha)

        if not ok then error(err) end
    end

    -- Memoriser les commandes de canal
    -- effectuees pendant une saisie active.

    local pending = false

    local function ScheduleRemember()
        if restoring or changing > 0 then
            return
        end

        if pending then return end
        pending = true

        C_Timer.After(0,function()
            pending = false
            Remember()
        end)
    end

    edit:HookScript(
        "OnAttributeChanged",
        function(_,key)
            if key == "chatType"
            or key == "tellTarget"
            or key == "channelTarget" then
                ScheduleRemember()
            end
        end
    )

    edit:HookScript(
        "OnTextChanged",
        ScheduleRemember
    )

    -- En dehors de la saisie, afficher la
    -- destination memorisee et non le canal
    -- temporaire du champ natif Blizzard.

    edit:HookScript(
        "OnEditFocusLost",
        function()
            local index = ActiveIndex()

            C_Timer.After(0,function()
                if ActiveIndex() == index
                and not edit:HasFocus() then
                    PaintDestination(index)
                end
            end)
        end
    )

    local originalSync = TC.SyncComposerAppearance

    if originalSync then
        TC.SyncComposerAppearance = function(...)
            originalSync(...)

            if not edit:HasFocus() then
                PaintDestination(ActiveIndex())
            end
        end
    end

    -- Surveillance legere de l'affichage.
    -- Ne modifie pas les attributs Blizzard
    -- lorsque le joueur ne saisit rien.

    local observer = CreateFrame("Frame")
    local elapsed = 0

    observer:SetScript("OnUpdate",function(_,dt)
        elapsed = elapsed + dt

        if elapsed < 0.1 then return end
        elapsed = 0

        if changing > 0 or restoring then
            return
        end

        if edit:HasFocus() then
            Remember()
        else
            local index = TC.selected

            if TC.composer
            and TC.composer:IsVisible() then
                PaintDestination(index)
            end

            for i,w in pairs(
                TC.detachedWindows or {}
            ) do
                if w.composer
                and w.composer:IsVisible() then
                    PaintDestination(i)
                end
            end
        end
    end)

    TC.destinationObserver = observer

    -- Diagnostic des destinations memorisees.

    SLASH_TCHATCHIMIEDESTINATIONS1 =
        "/tcdestinations"

    SlashCmdList.TCHATCHIMIEDESTINATIONS =
        function()
            print(
                "|cffffd100Tchatchimie - Destinations|r"
            )

            for index,tab in pairs(TC.tabs) do
                local state = Destination(index)

                if state then
                    local value = state.kind

                    if state.target then
                        value = value.." : "..state.target
                    end

                    print(tab.name.." = "..value)
                else
                    print(tab.name.." = Lecture seule")
                end
            end
        end
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")

loader:SetScript("OnEvent",function(self)
    self:UnregisterAllEvents()
    C_Timer.After(0.8,Install)
end)