--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('rage-menu')

function m.CreateMenu(Title, Subtitle, X, Y, TextureDictionary, TextureName, R, G, B, A)
    local Menu = setmetatable({}, { __index = m.Menus })

    Menu.Display = {}
    Menu.Display.Header = true
    Menu.Display.Glare = true
    Menu.Display.Subtitle = true
    Menu.Display.Background = true
    Menu.Display.Navigation = true
    Menu.Display.InstructionalButton = true

    Menu.Title = Title or ""
    Menu.Subtitle = Subtitle or ""
    Menu.SubtitleHeight = -37
    Menu.DescriptionHeight = m.Settings.Items.Description.Background.Height
    Menu.X = X or 0
    Menu.Y = Y or 0
    Menu.Parent = nil
    Menu.WidthOffset = m.UI.Style[m.UI.Current].Width
    Menu.Open = false
    Menu.Controls = m.Settings.Controls
    Menu.Index = 1
    Menu.Indexes = { }
    Menu.I = Menu.Indexes
    Menu.CustomLists = { }
    Menu.CL = Menu.CustomLists

    Menu.Callbacks = {
        ["UIButton"] = { },
        ["UICheckBox"] = { },
        ["UIList"] = { },
        ["UIProgress"] = { },
        ["UISlider"] = { },
        ["UISliderHeritage"] = { },
        ["UISliderProgress"] = { },
        ["UIButtonPanel"] = { },
        ["UIColorPanel"] = { },
        ["UIGridPanel"] = { },
        ["UIPercentagePanel"] = { },
        ["UIHeritageWindow"] = { }
    }
    Menu.CB = Menu.Callbacks

    Menu.Sprite = {
        Dictionary = TextureDictionary or "commonmenu",
        Texture = TextureName or "interaction_bgd",
        Color = { R = R, G = G, B = B, A = A }
    }

    Menu.Pagination = { Minimum = 1, Maximum = 10, Total = 10 }
    Menu.Safezone = true
    Menu.EnableMouse = false
    Menu.Options = 0
    Menu.Closable = true
    Menu.CursorStyle = 1

    Menu.InstructionalButtons = {}
    Menu.InitScaleform = false

    if Utils.String.StartsWith(Menu.Subtitle, "~") then
        Menu.PageCounterColour = string.sub(Menu.Subtitle, 1, 3)
    else
        Menu.PageCounterColour = ""
    end

    if Menu.Subtitle ~= "" then
        local SubtitleLineCount = m.GetLineCount(Menu.Subtitle, Menu.X + m.Settings.Items.Subtitle.Text.X, Menu.Y + m.Settings.Items.Subtitle.Text.Y, 0, m.Settings.Items.Subtitle.Text.Scale, 245, 245, 245, 255, nil, false, false, m.Settings.Items.Subtitle.Background.Width + Menu.WidthOffset)

        if SubtitleLineCount > 1 then
            Menu.SubtitleHeight = 18 * SubtitleLineCount
        else
            Menu.SubtitleHeight = 0
        end
    end

    return Menu
end

function m.Menus:CreateSubMenu(Title, Subtitle, X, Y, TextureDictionary, TextureName, R, G, B, A)
    local Menu = m.CreateMenu(Title or self.Title, Subtitle or self.Subtitle, X or self.X, Y or self.Y, TextureDictionary or self.TextureDictionary, TextureName, R, G, B, A)
    Menu.Parent = self
    Menu.Display = self.Display
    Menu.WidthOffset = self.WidthOffset
    Menu.Safezone = self.Safezone
    Menu.EnableMouse = self.EnableMouse

    if self.Sprite then
        Menu.Sprite = {
            Dictionary = TextureDictionary or self.Sprite.Dictionary,
            Texture = TextureName or self.Sprite.Texture,
            Color = { R = R or self.Sprite.Color.R, G = G or self.Sprite.Color.G, B = B or self.Sprite.Color.B, A = A or self.Sprite.Color.A }
        }
    else
        Menu.Rectangle = self.Rectangle
    end

    return setmetatable(Menu, {
        __index = m.Menus
    })
end

function m.Menus:DisplayHeader(boolean)
    self.Display.Header = boolean
    return self
end

function m.Menus:DisplayGlare(boolean)
    self.Display.Glare = boolean
    return self
end

function m.Menus:DisplaySubtitle(boolean)
    self.Display.Subtitle = boolean
    return self
end

function m.Menus:DisplayNavigation(boolean)
    self.Display.Navigation = boolean
    return self
end

function m.Menus:DisplayInstructionalButton(boolean)
    self.Display.InstructionalButton = boolean
    return self
end

function m.Menus:SetTitle(Title)
    self.Title = Title
    return self
end

function m.Menus:SetSizeWidth(Value)
    local witdh

    if Value >= 0 and Value <= 100 then
        witdh = Value
    else
        witdh = 100
    end

    self.WidthOffset = witdh
    return self
end

function m.Menus:GetStyleSize()
    if self.WidthOffset == 100 then
        return "BiteUI"
    elseif self.WidthOffset == 0 then
        return "NativeUI"
    else
        return self.WidthOffset
    end
end

function m.Menus:SetCursorStyle(Int)
    self.CursorStyle = Int or 1
    SetMouseCursorSprite(Int)
    return self
end

function m.Menus:ResetCursorStyle()
    self.CursorStyle = 1
    SetMouseCursorSprite(1)
    return self
end

function m.Menus:UpdateCursorStyle()
    SetMouseCursorSprite(self.CursorStyle)
    return self
end

function m.Menus:RefreshIndex()
    self.Index = 1
    return self
end

function m.Menus:SetSubtitle(Subtitle)
    self.Subtitle = Subtitle or self.Subtitle

    if Utils.String.StartsWith(self.Subtitle, "~") then
        self.PageCounterColour = string.sub(self.Subtitle, 1, 3)
    else
        self.PageCounterColour = ""
    end

    if self.Subtitle ~= "" then
        local SubtitleLineCount = m.GetLineCount(self.Subtitle, self.X + m.Settings.Items.Subtitle.Text.X, self.Y + m.Settings.Items.Subtitle.Text.Y, 0, m.Settings.Items.Subtitle.Text.Scale, 245, 245, 245, 255, nil, false, false, m.Settings.Items.Subtitle.Background.Width + self.WidthOffset)

        if SubtitleLineCount > 1 then
            self.SubtitleHeight = 18 * SubtitleLineCount
        else
            self.SubtitleHeight = 0
        end
    else
        self.SubtitleHeight = -37
    end

    return self
end

function m.Menus:SetPageCounter(Subtitle)
    self.PageCounter = Subtitle
    return self
end

function m.Menus:EditSpriteColor(color)
    if self.Sprite.Dictionary == "commonmenu" then
        self.Sprite.Color = color
    end

    return self
end

function m.Menus:SetPosition(X, Y)
    self.X = tonumber(X) or self.X
    self.Y = tonumber(Y) or self.Y
    return self
end

function m.Menus:SetTotalItemsPerPage(Value)
    self.Pagination.Total = Value
    self.Pagination.Maximum = Value
    return self
end

function m.Menus:SetRectangleBanner(R, G, B, A)
    self.Rectangle = { R = tonumber(R) or 255, G = tonumber(G) or 255, B = tonumber(B) or 255, A = tonumber(A) or 255 }
    self.Sprite = nil
    return self
end

function m.Menus:SetSpriteBanner(TextureDictionary, Texture)
    self.Sprite = { Dictionary = TextureDictionary or "commonmenu", Texture = Texture or "interaction_bgd" }
    self.Rectangle = nil
    return self
end

function m.Menus:CanClose(v)
    if type(v) == "boolean" then
        self.Closable = v
    else
        error("Type is not boolean")
    end

    return self
end

function m.Menus:UpdateInstructionalButtons(Visible)
    if not Visible then
        return
    end

    local buttons <const> = self.Instructional or m.InstructionalButton.New({ exclusive = true })
    self.Instructional = buttons

    local list <const> = {
        { 'Naviguer', { keys = { { key = 'ArrowUp', pad = 'dpad_up' }, { key = 'ArrowDown', pad = 'dpad_down' } }, sep = '/' } }
    }

    if self.Adjustable then
        list[#list + 1] = { 'Modifier', { keys = { { key = 'ArrowLeft', pad = 'dpad_left' }, { key = 'ArrowRight', pad = 'dpad_right' } }, sep = '/' } }
    end

    self.ShownAdjustable = self.Adjustable == true

    list[#list + 1] = { 'Valider', 201 }

    if self.Closable then
        list[#list + 1] = { 'Retour', { key = 'Échap', pad = SEED.GetControlPadButton(202) } }
    end

    for i = 1, #self.InstructionalButtons do
        local ib <const> = self.InstructionalButtons[i]
        list[#list + 1] = { GetLabelText(ib[2]), ib[1] }
    end

    buttons:Set(list)
    buttons:Visible(true)

    return self
end

function m.Menus:AddInstructionButton(inputControl, textEntry)
    table.insert(self.InstructionalButtons, { inputControl, textEntry })
    self:UpdateInstructionalButtons(true)
    return self
end

function m.Menus:RemoveInstructionButton(inputControl, textEntry)
    for i = 1, #self.InstructionalButtons do
        local ib = self.InstructionalButtons[i]

        if (inputControl == nil or ib[1] == inputControl) and (textEntry == nil or ib[2] == textEntry) then
            table.remove(self.InstructionalButtons, i)
            self:UpdateInstructionalButtons(true)
            break
        end
    end

    return self
end

function m.Menus:Visible(Value, skipClosed)
    if type(Value) ~= "boolean" then
        return self.Open
    end

    if Value then
        if not self.Open then
            if m.CurrentMenu then
                if not skipClosed and m.CurrentMenu.Closed then
                    m.CurrentMenu.Closed()
                end

                m.CurrentMenu.Open = false

                if m.CurrentMenu.Instructional then
                    m.CurrentMenu.Instructional:Hide()
                end

                self:UpdateInstructionalButtons(Value)
                self:UpdateCursorStyle()
            end

            m.CurrentMenu = self
            self.Open = true
            m.Options = 0
            m.ItemOffset = 0
            m.LastControl = false
        end
    else
        local canPass = false

        if self.Open then
            canPass = true
        elseif m.CurrentMenu and m.CurrentMenu.Parent then
            local menuParent = m.CurrentMenu.Parent

            repeat
                if menuParent == self then
                    canPass = true
                else
                    menuParent = menuParent.Parent
                end
            until canPass or menuParent == nil
        end

        if canPass then
            local CurrentMenu = m.CurrentMenu

            if not skipClosed and CurrentMenu.Closed then
                CurrentMenu.Closed()
            end

            m.CurrentMenu = nil
            CurrentMenu.Open = false

            if CurrentMenu.Instructional then
                CurrentMenu.Instructional:Hide()
            end
            m.Options = 0
            m.ItemOffset = 0
            m.LastControl = false
        end
    end

    return self
end