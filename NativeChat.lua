local TC = TchatchimieUI
local concealed = {}
local observed = setmetatable({}, { __mode = "k" })
local watchedRegions = setmetatable({}, { __mode = "k" })
local watchedBoxes = setmetatable({}, { __mode = "k" })
local masks = setmetatable({}, { __mode = "k" })
local masking = false
local lastDiagnostic
local reported = {}

function TC.IsBlizzardChatMasked()
    return masking
end

local function diagnostic(scope, detail)
    local message = scope .. " : " .. tostring(detail)
    lastDiagnostic = message
    if reported[scope] == message then return end
    reported[scope] = message
    local text = "Tchatchimie — " .. message .. " (/tcblizzard status)"
    if UIErrorsFrame then pcall(UIErrorsFrame.AddMessage, UIErrorsFrame, text, 1, 0.45, 0.3, 1) end
    TC.reportingChatError = true
    pcall(print, text)
    TC.reportingChatError = false
end

function TC.ReportBlizzardChatStatus()
    local count = 0
    for _ in pairs(concealed) do count = count + 1 end
    local requested = TC.db and TC.db.showBlizzardChat == false
    local fade = C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("UIFadeForever")
    local fadeChat = fade and type(UIFadeForeverDB) == "table" and UIFadeForeverDB.chatAutoHide == true
    print(("Tchatchimie %s — masque demandé : %s, actif : %s, éléments : %d, UIFadeForever chargé : %s.")
        :format(TC.version, tostring(not not requested), tostring(masking), count, tostring(not not fade)))
    if fade then print("UIFadeForever — Fondu du chat : " .. (fadeChat and "activé" or "désactivé")) end
    if lastDiagnostic then print(lastDiagnostic) end
end

local function ensureAnimation(region, owner)
    local group = masks[region]
    if not group then
        group = (owner or region):CreateAnimationGroup()
        group:SetLooping("REPEAT")
        group:SetToFinalAlpha(false)
        local alpha = group:CreateAnimation("Alpha")
        if owner then alpha:SetTarget(region) end
        alpha:SetFromAlpha(0)
        alpha:SetToAlpha(0)
        alpha:SetDuration(1)
        masks[region] = group
    end
    if not group:IsPlaying() then group:Play() end
    return group
end

local function conceal(region, owner)
    if type(region) ~= "table" and type(region) ~= "userdata" then return end
    local state = concealed[region]
    if state then
        ensureAnimation(region, owner)
        return
    end
    local name = region.GetName and region:GetName()
    local ok, group = pcall(ensureAnimation, region, owner)
    if not ok then
        diagnostic(name or "Élément du chat sans nom", group)
        return
    end
    state = { group = group }
    concealed[region] = state
    if type(region.IsMouseClickEnabled) == "function" and type(region.IsMouseMotionEnabled) == "function" then
        state.click, state.motion = region:IsMouseClickEnabled(), region:IsMouseMotionEnabled()
        region:SetMouseClickEnabled(false)
        region:SetMouseMotionEnabled(false)
    elseif type(region.IsMouseEnabled) == "function" then
        state.mouse = region:IsMouseEnabled()
        region:EnableMouse(false)
    end
    if type(region.IsMouseWheelEnabled) == "function" then
        state.wheel = region:IsMouseWheelEnabled()
        region:EnableMouseWheel(false)
    end
    if not observed[region] and type(region.HookScript) == "function" then
        pcall(region.HookScript, region, "OnShow", function(self)
            local current = concealed[self]
            if masking and current and not current.group:IsPlaying() then current.group:Play() end
        end)
        observed[region] = true
    end
end

local function watchArtwork(box, ...)
    for index = 1, select("#", ...) do
        local region = select(index, ...)
        if type(region.IsIgnoringParentAlpha) == "function" then
            local ignoring = region:IsIgnoringParentAlpha()
            if (not issecretvalue or not issecretvalue(ignoring)) and ignoring then conceal(region, box) end
        end
        if not watchedRegions[region] and type(region.SetIgnoreParentAlpha) == "function" then
            hooksecurefunc(region, "SetIgnoreParentAlpha", function(self, ignoring)
                if masking and concealed[box] and (not issecretvalue or not issecretvalue(ignoring)) and ignoring then
                    conceal(self, box)
                end
            end)
            watchedRegions[region] = true
        end
    end
end

local function concealEditBox(box)
    if not box then return end
    conceal(box)
    if box.prompt then conceal(box.prompt, box) end
    if box.GetRegions then watchArtwork(box, box:GetRegions()) end
    if not watchedBoxes[box] and box.CreateTexture and box.GetRegions then
        hooksecurefunc(box, "CreateTexture", function()
            if masking then watchArtwork(box, box:GetRegions()) end
        end)
        watchedBoxes[box] = true
    end
end
local function concealWindows()
    ChatFrameUtil.ForEachChatFrame(function(frame)
        if not frame then return end
        conceal(frame)
        if frame.GetRegions then watchArtwork(frame, frame:GetRegions()) end
        concealEditBox(frame.editBox)
        conceal(frame.ScrollBar)
        conceal(frame.ScrollToBottomButton)
        conceal(frame.clickAnywhereButton)
        conceal(frame.minimizeButton)
        conceal(frame.minFrame)
        conceal(frame.ResizeButton)
        conceal(frame.CombatLogQuickButtonFrame)
        local name = frame:GetName()
        if name then
            concealEditBox(_G[name .. "EditBox"])
            conceal(_G[name .. "EditBoxPrompt"])
            conceal(_G[name .. "Tab"])
            conceal(_G[name .. "ButtonFrame"])
            conceal(_G[name .. "EditBoxLanguage"])
            conceal(_G[name .. "Minimized"])
        end
    end)
    conceal(GeneralDockManager)
    if GeneralDockManager then conceal(GeneralDockManager.overflowButton) end
    conceal(GENERAL_CHAT_DOCK)
    if GENERAL_CHAT_DOCK then conceal(GENERAL_CHAT_DOCK.overflowButton) end
    conceal(ChatFrameMenuButton)
    conceal(ChatFrameChannelButton)
    conceal(QuickJoinToastButton)
    conceal(ChatFrameToggleVoiceDeafenButton)
    conceal(ChatFrameToggleVoiceMuteButton)
    conceal(CombatLogQuickButtonFrame_Custom)
end

local function restoreWindows()
    masking = false
    for region, state in pairs(concealed) do
        concealed[region] = nil
        pcall(state.group.Stop, state.group)
        if state.click ~= nil then
            pcall(region.SetMouseClickEnabled, region, state.click)
            pcall(region.SetMouseMotionEnabled, region, state.motion)
        elseif state.mouse ~= nil then
            pcall(region.EnableMouse, region, state.mouse)
        end
        if state.wheel ~= nil then pcall(region.EnableMouseWheel, region, state.wheel) end
    end
end

local override = { supportsSlashCommands = true }
function override:SetFocus()
    if TC.activeView and TC.activeView.role == "journal" and TC.IsJournalReadOnly(TC.activeView) then
        local fallback = TC.GetTab(TC.lastWritableTab) or TC.GetWritableFallbackTab()
        TC.activeTab = fallback and fallback.key or TC.tabs[1].key
        TC.activeThread = nil
        TC.RebuildFrame()
    end
    if TC.Open() and TC.editBox then TC.editBox:SetFocus() end
end
function override:SetText(value)
    if not TC.editBox or not TC.frame or not TC.frame:IsShown() then return end
    if type(issecretvalue) == "function" and issecretvalue(value) then return end
    if type(value) ~= "string" then return end
    if TC.IsStandaloneChatLink(value) then
        TC.OpenChatWithLink(value)
        return
    end
    local prefix = SLASH_WHISPER1 and SLASH_WHISPER1 .. " "
    if prefix and value:sub(1, #prefix) == prefix and value:sub(-1) == " " then
        local name = value:sub(#prefix + 1, -2)
        if name ~= "" and TC.FocusPlayerWhisper(name) then return end
    end
    if value ~= "" then TC.editBox:SetText(value) end
end

local function releaseFocus()
    if ChatFrameUtil and ChatFrameUtil.GetChatFocusOverride
        and ChatFrameUtil.GetChatFocusOverride() == override then
        ChatFrameUtil.ClearChatFocusOverride()
    end
end

function TC.SyncBlizzardChat()
    if not TC.ready or not TC.db or TC.db.showBlizzardChat ~= false then
        releaseFocus()
        restoreWindows()
        return true
    end
    if not ChatFrameUtil or not ChatFrameUtil.ForEachChatFrame or not ChatFrameUtil.SetChatFocusOverride
        or not ChatFrameUtil.GetChatFocusOverride or not ChatFrameUtil.ClearChatFocusOverride
        or not DEFAULT_CHAT_FRAME or not DEFAULT_CHAT_FRAME.editBox
        or type(DEFAULT_CHAT_FRAME.editBox.SendText) ~= "function" or type(hooksecurefunc) ~= "function" then
        diagnostic("Masquage indisponible", "API de chat incomplète")
        return false
    end
    local current = ChatFrameUtil.GetChatFocusOverride()
    masking = true
    local ok, failure = pcall(concealWindows)
    -- Visibility and ownership of the native keyboard override are independent.
    if ok and not current then
        local claimed, reason = pcall(ChatFrameUtil.SetChatFocusOverride, override)
        if not claimed then diagnostic("Raccourci Entrée indisponible", reason) end
    elseif ok and current ~= override then
        diagnostic("Raccourci Entrée partagé", "un autre relais de saisie est actif")
    end
    if not ok then
        releaseFocus()
        restoreWindows()
        diagnostic("Masquage interrompu", failure)
    end
    return ok
end

function TC.ShowBlizzardChat(show)
    if TC.db then TC.db.showBlizzardChat = show end
    lastDiagnostic = nil
    reported = {}
    return TC.SyncBlizzardChat()
end

if ChatFrameUtil and type(ChatFrameUtil.SendTell) == "function" and type(hooksecurefunc) == "function" then
    hooksecurefunc(ChatFrameUtil, "SendTell", function(name, chatFrame)
        if not masking or (issecretvalue and issecretvalue(name)) or type(name) ~= "string" then return end
        local frame = chatFrame or DEFAULT_CHAT_FRAME
        local box = frame and frame.editBox
        if not box or not box:HasFocus() then return end
        local text, kind, target = box:GetText(), box:GetChatType(), box:GetTellTarget()
        if issecretvalue and (issecretvalue(text) or issecretvalue(kind) or issecretvalue(target)) then return end
        if text == "" and kind == "WHISPER" and type(target) == "string"
            and TC.WhisperNameKey(name) == TC.WhisperNameKey(target) then
            TC.FocusPlayerWhisper(name)
        end
    end)
end

local function refreshWindows()
    if masking then
        local ok, failure = pcall(concealWindows)
        if not ok then diagnostic("Actualisation du chat natif", failure) end
    end
end
for _, method in ipairs({ "FCF_OpenNewWindow", "FCF_OpenTemporaryWindow", "FCF_DockUpdate", "FCF_MinimizeFrame" }) do
    if type(_G[method]) == "function" and type(hooksecurefunc) == "function" then
        hooksecurefunc(method, refreshWindows)
    end
end

if ChatFrameUtil and type(hooksecurefunc) == "function" then
    for _, method in ipairs({ "ActivateChat", "SetLastActiveWindow" }) do
        if type(ChatFrameUtil[method]) == "function" then
            hooksecurefunc(ChatFrameUtil, method, function(box)
                if masking and box and box.chatFrame and box.chatFrame.editBox == box then
                    pcall(concealEditBox, box)
                end
            end)
        end
    end
end

local refreshListener = CreateFrame("Frame")
refreshListener:RegisterEvent("PLAYER_ENTERING_WORLD")
refreshListener:RegisterEvent("ADDON_LOADED")
refreshListener:SetScript("OnEvent", function(_, event, addon)
    if event == "PLAYER_ENTERING_WORLD" or addon == "UIFadeForever" or addon == "Blizzard_CombatLog" then
        refreshWindows()
    end
end)
