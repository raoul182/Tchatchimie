local function hooked(owner, name, hook)
    if type(owner) == "string" then hook, name, owner = name, owner, _G end
    local previous = owner[name]
    owner[name] = function(...)
        local result = previous(...)
        hook(...)
        return result
    end
end
hooksecurefunc = hooked
local function region(alpha)
    local self = { alpha = alpha, shown = false, writes = 0, scripts = {} }
    function self:GetAlpha() error("protected alpha") end
    function self:SetAlpha(value)
        self.writes = self.writes + 1
        assert(self.writes < 20, "repeated SetAlpha")
        self.alpha = value
    end
    function self:HookScript(name, handler) self.scripts[name] = handler end
    function self:Show()
        self.shown = true
        if self.scripts.OnShow then self.scripts.OnShow(self) end
    end
    function self:SetShown(show) if show then self:Show() else self.shown = false end end
    function self:HasFocus() return self.focus end
    function self:SendText() self.sent = true end
    function self:SetIgnoreParentAlpha(ignore) self.ignoring = ignore end
    function self:IsIgnoringParentAlpha() return self.ignoring end
    function self:GetRegions() return unpack(self.regions or {}) end
    function self:CreateTexture()
        local texture = region(1)
        self.regions = self.regions or {}
        self.regions[#self.regions + 1] = texture
        return texture
    end
    function self:CreateAnimationGroup()
        local target = self
        local group = {}
        function group:SetLooping(mode) assert(mode == "REPEAT") end
        function group:SetToFinalAlpha(apply) assert(not apply) end
        function group:CreateAnimation(kind)
            assert(kind == "Alpha")
            return {
                SetTarget = function(_, art) target = art end,
                SetFromAlpha = function(_, value) assert(value == 0) end,
                SetToAlpha = function(_, value) assert(value == 0) end,
                SetDuration = function() end,
            }
        end
        function group:Play() target.masked = true; self.playing = true end
        function group:IsPlaying() return self.playing end
        function group:Stop() target.masked = false; self.playing = false end
        return group
    end
    function self:GetEffectiveAlpha() return self.masked and 0 or self.alpha end
    return self
end
local function chatFrame(name)
    local frame = region(0.8)
    function frame:GetName() return name end
    frame.editBox = region(0.35)
    frame.editBox.prompt = region(1)
    frame.editBox.chatFrame = frame
    return frame
end

DEFAULT_CHAT_FRAME = chatFrame("ChatFrame1")
ChatFrame1Tab = region(0.6)
local specialEditBox = region(1)
local frames = { DEFAULT_CHAT_FRAME }
local focusOverride
local frameOpened, focusGained = false, false
ChatFrameUtil = {
    ForEachChatFrame = function(callback)
        for _, frame in ipairs(frames) do callback(frame) end
    end,
    SetChatFocusOverride = function(value) focusOverride = value end,
    GetChatFocusOverride = function() return focusOverride end,
    ClearChatFocusOverride = function() focusOverride = nil end,
    SetLastActiveWindow = function(box) box:Show(); box:SetAlpha(0.35); box.prompt:Show() end,
    ActivateChat = function(box) box:Show(); box:SetAlpha(1); box.focus = true end,
}
function FCF_OpenTemporaryWindow()
    local frame = chatFrame("ChatFrame2")
    frames[#frames + 1] = frame
    frame.editBox:Show()
    frame.editBox.prompt:Show()
    return frame
end
function FCF_MinimizeFrame(frame) frame.minFrame = region(0.9); frame.minFrame:Show() end
function CreateFrame()
    return { RegisterEvent = function() end, SetScript = function() end }
end
TchatchimieUI = {
    ready = true, db = { showBlizzardChat = false },
    Open = function() frameOpened = true; return true end,
    editBox = { SetFocus = function() focusGained = true end },
}
dofile("NativeChat.lua")
local tc = TchatchimieUI
local native = DEFAULT_CHAT_FRAME.editBox
assert(tc.SyncBlizzardChat() and tc.IsBlizzardChatMasked())
assert(native:GetEffectiveAlpha() == 0 and native.prompt:GetEffectiveAlpha() == 0 and ChatFrame1Tab:GetEffectiveAlpha() == 0)
assert(not frameOpened)
ChatFrameUtil.SetLastActiveWindow(native)
assert(not frameOpened and native.shown and native.prompt.shown and native:GetEffectiveAlpha() == 0 and native.prompt:GetEffectiveAlpha() == 0)
native:SetShown(true)
native.prompt:SetAlpha(0.7)
ChatFrame1Tab:SetAlpha(0.9)
local clone = native:CreateTexture()
clone:SetIgnoreParentAlpha(true)
clone:SetAlpha(0.75)
clone:Show()
DEFAULT_CHAT_FRAME:SetAlpha(0.95)
DEFAULT_CHAT_FRAME:Show()
assert(native.prompt:GetEffectiveAlpha() == 0 and ChatFrame1Tab:GetEffectiveAlpha() == 0 and specialEditBox.alpha == 1)
assert(clone:GetEffectiveAlpha() == 0 and DEFAULT_CHAT_FRAME:GetEffectiveAlpha() == 0)
assert(clone.writes == 1 and DEFAULT_CHAT_FRAME.writes == 1)
ChatFrameUtil.ActivateChat(native)
native:SendText()
assert(native.focus and native.sent and native:GetEffectiveAlpha() == 0)
local temporary = FCF_OpenTemporaryWindow()
FCF_MinimizeFrame(temporary)
assert(temporary:GetEffectiveAlpha() == 0 and temporary.editBox:GetEffectiveAlpha() == 0
    and temporary.editBox.prompt:GetEffectiveAlpha() == 0 and temporary.minFrame:GetEffectiveAlpha() == 0)
focusOverride:SetFocus()
assert(frameOpened and focusGained)
local broken = chatFrame("ChatFrame3")
function broken:CreateAnimationGroup() error("simulated render failure") end
frames[#frames + 1] = broken
assert(tc.SyncBlizzardChat() and tc.db.showBlizzardChat == false)
assert(DEFAULT_CHAT_FRAME:GetEffectiveAlpha() == 0 and ChatFrame1Tab:GetEffectiveAlpha() == 0)
local otherOverride = {}
ChatFrameUtil.SetChatFocusOverride(otherOverride)
assert(tc.SyncBlizzardChat() and focusOverride == otherOverride and not tc.db.showBlizzardChat)
assert(tc.ShowBlizzardChat(true) and not tc.IsBlizzardChatMasked())
assert(focusOverride == otherOverride and native.alpha == 1 and native.prompt.alpha == 0.7)
assert(ChatFrame1Tab.alpha == 0.9 and temporary.minFrame.alpha == 0.9)
assert(clone:GetEffectiveAlpha() == 0.75 and DEFAULT_CHAT_FRAME:GetEffectiveAlpha() == 0.95)
native.prompt:SetAlpha(0.8)
assert(native.prompt.alpha == 0.8)
print("OK: IM prompt, Show/SetShown, alpha, focus, temporary/minimized windows, competing override and restore")
