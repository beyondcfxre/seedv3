--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('rage-menu')

local SettingsButton = {
    Rectangle = { Y = 0, Width = 431, Height = 38 },
    Text = { X = 8, Y = 3, Scale = 0.33 },
    LeftBadge = { Y = -2, Width = 40, Height = 40 },
    RightBadge = { X = 385, Y = -2, Width = 40, Height = 40 },
    RightText = { X = 420, Y = 4, Scale = 0.35 },
    SelectedSprite = {
        Dictionary = "commonmenu",
        Texture = "gradient_nav",
        Y = 0,
        Width = 431,
        Height = 38
    }
}

local SettingsCheckbox = {
    Dictionary = "commonmenu",
    Textures = {
        "shop_box_blankb",
        "shop_box_tickb",
        "shop_box_blank",
        "shop_box_tick",
        "shop_box_crossb",
        "shop_box_cross"
    },
    X = 380,
    Y = -6,
    Width = 50,
    Height = 50
}

m.CheckboxStyle = {
    Tick = 1,
    Cross = 2
}

local function StyleCheckBox(Selected, Checked, Box, BoxSelect, OffSet)
    local CurrentMenu = m.CurrentMenu
    OffSet = OffSet or 0

    if Selected then
        if Checked then
            m.RenderSprite(SettingsCheckbox.Dictionary, SettingsCheckbox.Textures[Box], CurrentMenu.X + SettingsCheckbox.X + CurrentMenu.WidthOffset - OffSet, CurrentMenu.Y + SettingsCheckbox.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, SettingsCheckbox.Width, SettingsCheckbox.Height)
        else
            m.RenderSprite(SettingsCheckbox.Dictionary, SettingsCheckbox.Textures[1], CurrentMenu.X + SettingsCheckbox.X + CurrentMenu.WidthOffset - OffSet, CurrentMenu.Y + SettingsCheckbox.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, SettingsCheckbox.Width, SettingsCheckbox.Height)
        end
    else
        if Checked then
            m.RenderSprite(SettingsCheckbox.Dictionary, SettingsCheckbox.Textures[BoxSelect], CurrentMenu.X + SettingsCheckbox.X + CurrentMenu.WidthOffset - OffSet, CurrentMenu.Y + SettingsCheckbox.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, SettingsCheckbox.Width, SettingsCheckbox.Height)
        else
            m.RenderSprite(SettingsCheckbox.Dictionary, SettingsCheckbox.Textures[3], CurrentMenu.X + SettingsCheckbox.X + CurrentMenu.WidthOffset - OffSet, CurrentMenu.Y + SettingsCheckbox.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, SettingsCheckbox.Width, SettingsCheckbox.Height)
        end
    end
end

function m.CheckboxItem(identifier, Label, Description, Checked, Style, Enabled)
    if Enabled ~= false then
        Enabled = true
    end

    local CurrentMenu = m.CurrentMenu
    if not CurrentMenu then return end

    local Option = m.Options + 1

    if CurrentMenu.Pagination.Minimum <= Option and CurrentMenu.Pagination.Maximum >= Option then
        local Active = CurrentMenu.Index == Option

        m.ItemsSafeZone(CurrentMenu)

        local haveLeftBadge = Style?.LeftBadge and Style?.LeftBadge ~= m.BadgeStyle.None
        local haveRightBadge = Style?.RightBadge and Style?.RightBadge ~= m.BadgeStyle.None

        local LeftBadgeOffset = haveLeftBadge and 27 or 0
        local RightBadgeOffset = haveRightBadge and 32 or 0

        local BoxOffset = 0

        local Hovered = false

        if CurrentMenu.EnableMouse and CurrentMenu.CursorStyle == 0 or CurrentMenu.CursorStyle == 1 then
            Hovered = m.ItemsMouseBounds(CurrentMenu, Active, Option, SettingsButton)
        end

        if Active then
            m.RenderSprite(SettingsButton.SelectedSprite.Dictionary, SettingsButton.SelectedSprite.Texture, CurrentMenu.X, CurrentMenu.Y + SettingsButton.SelectedSprite.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, SettingsButton.SelectedSprite.Width + CurrentMenu.WidthOffset, SettingsButton.SelectedSprite.Height)
        end

        if Enabled then
            m.RenderText(Label, CurrentMenu.X + SettingsButton.Text.X + LeftBadgeOffset, CurrentMenu.Y + SettingsButton.Text.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, 0, SettingsButton.Text.Scale, Active and 0 or 245, Active and 0 or 245, Active and 0 or 245, 255)

            if haveLeftBadge then
                local BadgeData = Style.LeftBadge(Active)
                m.RenderSprite(BadgeData.BadgeDictionary or "commonmenu", BadgeData.BadgeTexture or "", CurrentMenu.X, CurrentMenu.Y + SettingsButton.LeftBadge.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, SettingsButton.LeftBadge.Width, SettingsButton.LeftBadge.Height, 0, BadgeData.BadgeColour and BadgeData.BadgeColour.R or 255, BadgeData.BadgeColour and BadgeData.BadgeColour.G or 255, BadgeData.BadgeColour and BadgeData.BadgeColour.B or 255, BadgeData.BadgeColour and BadgeData.BadgeColour.A or 255)
            end

            if haveRightBadge then
                local BadgeData = Style.RightBadge(Active)
                m.RenderSprite(BadgeData.BadgeDictionary or "commonmenu", BadgeData.BadgeTexture or "", CurrentMenu.X + SettingsButton.RightBadge.X + CurrentMenu.WidthOffset, CurrentMenu.Y + SettingsButton.RightBadge.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, SettingsButton.RightBadge.Width, SettingsButton.RightBadge.Height, 0, BadgeData.BadgeColour and BadgeData.BadgeColour.R or 255, BadgeData.BadgeColour and BadgeData.BadgeColour.G or 255, BadgeData.BadgeColour and BadgeData.BadgeColour.B or 255, BadgeData.BadgeColour and BadgeData.BadgeColour.A or 255)
            end

            if Style?.RightLabel then
                m.RenderText(Style.RightLabel, CurrentMenu.X + SettingsButton.RightText.X - RightBadgeOffset + CurrentMenu.WidthOffset, CurrentMenu.Y + SettingsButton.RightText.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, 0, SettingsButton.RightText.Scale, Active and 0 or 245, Active and 0 or 245, Active and 0 or 245, 255, m.Enums.ALIGNMENT_RIGHT)
                BoxOffset = m.MeasureStringWidth(Style.RightLabel, 0, 0.35)
            end
        else
            local BadgeData = m.BadgeStyle.Lock(Active)
            m.RenderSprite(BadgeData.BadgeDictionary or "commonmenu", BadgeData.BadgeTexture or "", CurrentMenu.X, CurrentMenu.Y + SettingsButton.LeftBadge.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, SettingsButton.LeftBadge.Width, SettingsButton.LeftBadge.Height, 0, BadgeData.BadgeColour.R or 255, BadgeData.BadgeColour.G or 255, BadgeData.BadgeColour.B or 255, BadgeData.BadgeColour.A or 255)

            m.RenderText(Label, CurrentMenu.X + SettingsButton.Text.X + 27, CurrentMenu.Y + SettingsButton.Text.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, 0, SettingsButton.Text.Scale, 163, 159, 148, 255)
        end

        BoxOffset = RightBadgeOffset + BoxOffset

        if Style?.Style then
            if Style.Style == m.CheckboxStyle.Tick then
                StyleCheckBox(Active, Checked, 2, 4, BoxOffset)
            elseif Style.Style == m.CheckboxStyle.Cross then
                StyleCheckBox(Active, Checked, 5, 6, BoxOffset)
            else
                StyleCheckBox(Active, Checked, 2, 4, BoxOffset)
            end
        else
            StyleCheckBox(Active, Checked, 2, 4, BoxOffset)
        end

        m.ItemOffset = m.ItemOffset + SettingsButton.Rectangle.Height
        m.ItemsDescription(CurrentMenu, Description, Active)

        if Hovered and CurrentMenu.Callbacks["UICheckBox"].onHovered then
            CurrentMenu.Callbacks["UICheckBox"].onHovered(identifier)
        end

        if Active and CurrentMenu.Callbacks["UICheckBox"].onActive then
            CurrentMenu.Callbacks["UICheckBox"].onActive(identifier)
        end

        local Selected = Active and (CurrentMenu.Controls.Select.Active or (Hovered and CurrentMenu.Controls.Click.Active))

        if Selected then
            local Audio = m.Settings.Audio
            local AudioUsed = Enabled and Audio[Audio.Use].Select or Audio[Audio.Use].Error
            m.PlaySound(AudioUsed.audioName, AudioUsed.audioRef)

            if CurrentMenu.Callbacks["UICheckBox"].onSelected then
                CurrentMenu.Callbacks["UICheckBox"].onSelected(identifier, Enabled)
            end

            if Enabled then
                Checked = not Checked

                if CurrentMenu.Callbacks["UICheckBox"].onChecked then
                    CurrentMenu.Callbacks["UICheckBox"].onChecked(identifier, Checked)
                end
            end
        end
    end

    m.Options = m.Options + 1
end