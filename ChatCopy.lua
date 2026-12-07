local TC = TchatchimieUI

local function readable(text)
    if issecretvalue and issecretvalue(text) then return nil end
    if type(text) == "string" then return text end
end

function TC.PlainChatText(text)
    text = readable(text)
    if not text then return end
    -- Reserve escaped pipes while interpreting the client's markup.
    text = text:gsub("\1", ""):gsub("||", "\1")
    text = text:gsub("|H.-|h(.-)|h", "%1")
        :gsub("|cn[%w_]+:", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
        :gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("|K.-|k", ""):gsub("|n", "\n")
    return (text:gsub("\1", "|"))
end

function TC.GetConversationCopy(view, thread)
    local lines = {}
    for _, message in ipairs(view.messages) do
        if TC.IncludesMessage(view, thread, message) then
            local body = TC.PlainChatText(message.text)
            if body then
                local author = TC.PlainChatText(message.author)
                local time = readable(message.time)
                local prefix = (time and time ~= "" and "[" .. time .. "] " or "")
                    .. (author and author ~= "" and author .. " : " or "")
                lines[#lines + 1] = prefix .. body
            end
        end
    end
    return table.concat(lines, "\n")
end

local panel, editor
local function showCopy(text)
    if not text or text == "" then return end
    if not panel then
        panel = CreateFrame("Frame", nil, UIParent, "TooltipBackdropTemplate")
        panel:SetFrameStrata("FULLSCREEN_DIALOG")
        panel:SetPoint("CENTER")
        panel:EnableMouse(true)
        TC.ApplyBackdrop(panel, "Interface\\Buttons\\WHITE8X8", "Interface\\Tooltips\\UI-Tooltip-Border", 12)
        TC.SetPanelColor(panel, 0.045, 0.051, 0.061, 1)
        TC.SetPanelBorderColor(panel, 0.68, 0.49, 0.23, 1)
        local title = TC.MakeText(panel, "GameFontNormal", "Copier le texte avec Ctrl + C", 15)
        title:SetPoint("TOPLEFT", 13, -11)
        local close = TC.MakeButton(panel, "Fermer", 70, 23, function() panel:Hide() end)
        close:SetPoint("TOPRIGHT", -10, -7)

        local scroll = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
        scroll:SetPoint("TOPLEFT", 13, -36)
        scroll:SetPoint("BOTTOMRIGHT", -31, 12)
        editor = CreateFrame("EditBox", nil, scroll)
        editor:SetAutoFocus(false)
        editor:SetMultiLine(true)
        editor:SetFontObject(GameFontHighlight)
        editor:SetHeight(1)
        scroll:SetScrollChild(editor)
        editor:SetScript("OnEscapePressed", function() panel:Hide() end)
        panel:SetScript("OnHide", function()
            editor:ClearFocus()
            editor:SetText("")
        end)
    end
    panel:SetSize(math.min(620, UIParent:GetWidth() - 24), math.min(380, UIParent:GetHeight() - 24))
    editor:SetWidth(panel:GetWidth() - 44)
    editor:SetText(text)
    panel:Show()
    editor:SetFocus()
    editor:HighlightText()
end

function TC.ShowCopyText(text)
    local plain = TC.PlainChatText(text)
    if plain and plain ~= "" then showCopy(plain) end
end

local linkClicks = setmetatable({}, { __mode = "k" })
function TC.SuppressCopyMenu(widget)
    linkClicks[widget] = true
    C_Timer.After(0, function() linkClicks[widget] = nil end)
end

function TC.AttachCopyMenu(widget, view, thread, message)
    widget:EnableMouse(true)
    widget:SetScript("OnMouseUp", function(self, button)
        if button ~= "RightButton" or not self:IsMouseOver() or linkClicks[self] then return end
        local function openMenu()
            if not self:IsVisible() then return end
            MenuUtil.CreateContextMenu(self, function(_, menu)
                if message then
                    menu:CreateButton("Copier ce message", function() showCopy(TC.PlainChatText(message.text)) end)
                end
                menu:CreateButton("Copier la conversation affichée", function()
                    showCopy(TC.GetConversationCopy(view, thread))
                end)
            end)
        end
        if message then
            C_Timer.After(0, function()
                if not linkClicks[self] then openMenu() end
            end)
        else
            openMenu()
        end
    end)
end
