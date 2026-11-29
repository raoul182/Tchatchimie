local _, TC = ...

local function PositionEditBox()
    local edit = TC.editBox

    if not edit then return end

    edit:ClearAllPoints()

    edit:SetPoint(
        "TOPLEFT",TC.composer,"TOPLEFT",12,-28
    )

    edit:SetPoint(
        "BOTTOMRIGHT",TC.composer,"BOTTOMRIGHT",-12,8
    )
end

local function UpdateDestination()
    local edit = TC.editBox
    if not edit then return end

    local kind = edit:GetAttribute("chatType") or "SAY"
    local target = edit:GetAttribute("tellTarget")

    local labels = {
        SAY="Dire",
        GUILD="Guilde",
        PARTY="Groupe",
        RAID="Raid",
        YELL="Crier",
        OFFICER="Officier",
        CHANNEL="Canal",
        WHISPER="Chuchoter"
    }

    local text = labels[kind] or kind

    if kind == "WHISPER" and target then
        text = "À : "..target
    elseif kind == "CHANNEL" then
        local channel = edit:GetAttribute("channelTarget")

        if channel then
            text = "Canal : "..tostring(channel)
        end
    end

    if not text:find(":",1,true) then
        text = text.." :"
    end

    TC.destinationLabel:SetText(text)

    local color = ChatTypeInfo
        and ChatTypeInfo[kind]

    if color then
        TC.destinationLabel:SetTextColor(
            color.r,color.g,color.b
        )

        if not TC.composer.tcGlassConnected then
            TC.composer:SetBackdropBorderColor(
                color.r,color.g,color.b,0.65
            )
        end

        edit:SetTextColor(
            color.r,color.g,color.b
        )
    end
end

function TC.CloseComposer()
    TC.writing = false

    if TC.editBox then
        TC.editBox:ClearFocus()
        TC.editBox:Hide()
    end

    TC.composer:Hide()
    TC.UpdateMessageArea()
end

function TC.OpenComposer(tab)
    local edit = TC.editBox

    if not edit or not tab.kind then return end

    TC.writing = true
    TC.SetExpanded(true)
    TC.composer:Show()
    TC.UpdateMessageArea()

    edit:SetAttribute("chatType",tab.kind)

    if ChatEdit_ActivateChat then
        ChatEdit_ActivateChat(edit)
    end

    edit:SetAttribute("chatType",tab.kind)

    PositionEditBox()
    edit:Show()
    edit:SetFocus()

    UpdateDestination()
end

function TC.InitializeComposer()
    local edit = ChatFrame1EditBox

    if not edit then
        error("Champ natif Blizzard introuvable.")
    end

    TC.editBox = edit

    edit:ClearFocus()
    edit:SetParent(TC.composer)
    edit:SetAlpha(1)
    edit:SetFrameLevel(
        TC.composer:GetFrameLevel()+5
    )

    edit:SetAutoFocus(false)
    edit:EnableMouse(true)
    edit:SetTextInsets(3,3,2,2)

    local font,_,flags = ChatFontNormal:GetFont()

    if font then
        edit:SetFont(font,16,flags)
    end

    local regions = {edit:GetRegions()}

    for _,region in ipairs(regions) do
        if region:GetObjectType() == "Texture" then
            region:SetAlpha(0)
        end
    end

    if edit.header then
        edit.header:SetAlpha(0)
    end

    if edit.headerSuffix then
        edit.headerSuffix:SetAlpha(0)
    end

    edit:SetTextInsets(3,3,2,2)

    PositionEditBox()

    edit:HookScript("OnShow",function()
        TC.writing = true
        TC.SetExpanded(true)
        TC.composer:Show()
        TC.UpdateMessageArea()

        PositionEditBox()
        UpdateDestination()
    end)

    edit:HookScript("OnHide",function()
        TC.writing = false
        TC.composer:Hide()
        TC.UpdateMessageArea()
    end)

    edit:HookScript("OnAttributeChanged",function(_,name)
        if name == "chatType" or name == "tellTarget" then
            UpdateDestination()
        end
    end)

    edit:HookScript("OnEnterPressed",function(self)
        C_Timer.After(0,function()
            if self:GetText() == "" then
                TC.CloseComposer()
            end
        end)
    end)

    edit:HookScript("OnEscapePressed",function()
        TC.CloseComposer()
    end)

    TC.CloseComposer()
end

function TC.OpenWhisper(name)
    local edit = TC.editBox

    if not edit or not name or name == "" then
        return
    end

    TC.writing = true
    TC.SetExpanded(true)
    TC.composer:Show()
    TC.UpdateMessageArea()

    if ChatEdit_ActivateChat then
        ChatEdit_ActivateChat(edit)
    end

    edit:SetAttribute("chatType","WHISPER")
    edit:SetAttribute("tellTarget",name)

    PositionEditBox()
    edit:Show()
    edit:SetFocus()

    UpdateDestination()
end

-- Synchronisation visuelle uniquement.
-- Le moteur de saisie Blizzard reste intact.

local function NativeHeader(edit)
    return edit.header
        or _G[edit:GetName().."Header"]
end

function TC.SyncComposerAppearance()
    local edit = TC.editBox

    if not edit or not TC.writing then
        return
    end

    local header = NativeHeader(edit)
    local suffix = edit.headerSuffix
        or _G[edit:GetName().."HeaderSuffix"]

    local kind = edit:GetAttribute("chatType")
        or "SAY"

    local target = edit:GetAttribute("tellTarget")

    -- Les attributs actifs du champ sont la reference.
    -- Ne pas reutiliser un ancien libelle Blizzard.

    UpdateDestination()

    -- Masquer le prefixe natif sans perdre son texte.

    if header then
        header:SetAlpha(0)
    end

    if suffix then
        suffix:SetAlpha(0)
    end

    -- Les marges restent gerees par Blizzard.
end

function TC.InitializeComposerAppearance()
    local edit = TC.editBox

    if not edit then return end

    local label = TC.destinationLabel
    local font,_,flags = label:GetFont()

    if font then
        label:SetFont(font,16,flags)
    end

    label:SetWordWrap(false)
    label:SetJustifyH("LEFT")

    local observer = CreateFrame("Frame",nil,TC.root)
    local elapsed = 0

    observer:SetScript("OnUpdate",function(_,dt)
        if not TC.writing then
            elapsed = 0
            return
        end

        elapsed = elapsed + dt

        if elapsed < 0.05 then return end

        elapsed = 0
        TC.SyncComposerAppearance()
    end)

    TC.composerObserver = observer

    edit:HookScript("OnTextChanged",function()
        TC.SyncComposerAppearance()
    end)

    edit:HookScript("OnEditFocusGained",function()
        C_Timer.After(0,function()
            TC.SyncComposerAppearance()
        end)
    end)
end