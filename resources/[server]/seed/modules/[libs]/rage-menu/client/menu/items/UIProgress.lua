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
    SelectedSprite = { Dictionary = "commonmenu", Texture = "gradient_nav", Y = 0, Width = 431, Height = 38 },
}

local SettingsProgress = {
    Background = { X = 8, Y = 33, Width = 415, Height = 20 },
    Bar = { X = 11.75, Y = 36.75, Width = 407.5, Height = 12.5 },
    Height = 60
}

function m.ProgressItem(identifier, Label, ProgressStart, ProgressMax, Description, Counter, Enabled)
    if Enabled ~= false then
        Enabled = true
    end

    local CurrentMenu = m.CurrentMenu
    if not CurrentMenu then return end

    local Option = m.Options + 1

    if CurrentMenu.Pagination.Minimum <= Option and CurrentMenu.Pagination.Maximum >= Option then
        local Active = CurrentMenu.Index == Option

        if Active then
            CurrentMenu.Adjustable = true
        end

        m.ItemsSafeZone(CurrentMenu)

        local Hovered = false

        if CurrentMenu.EnableMouse and CurrentMenu.CursorStyle == 0 or CurrentMenu.CursorStyle == 1 then
            Hovered = m.ItemsMouseBounds(CurrentMenu, Active, Option, SettingsButton)
        end

        local ProgressHovered = false

        if Active then
            m.RenderSprite(SettingsButton.SelectedSprite.Dictionary, SettingsButton.SelectedSprite.Texture, CurrentMenu.X, CurrentMenu.Y + SettingsButton.SelectedSprite.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, SettingsButton.SelectedSprite.Width + CurrentMenu.WidthOffset, SettingsProgress.Height)
            ProgressHovered = m.IsMouseInBounds(CurrentMenu.X + SettingsProgress.Bar.X + CurrentMenu.SafeZoneSize.X, CurrentMenu.Y + SettingsProgress.Bar.Y + CurrentMenu.SafeZoneSize.Y + CurrentMenu.SubtitleHeight + m.ItemOffset - 12, SettingsProgress.Bar.Width + CurrentMenu.WidthOffset, SettingsProgress.Bar.Height + 24)
        end

        local ProgressText = (Counter and ("%s/%s"):format(ProgressStart, ProgressMax)) or ((ProgressStart > 0 and ProgressStart <= ProgressMax) and tostring(ProgressStart))

        if Enabled then
            m.RenderText(ProgressText, CurrentMenu.X + SettingsButton.RightText.X + CurrentMenu.WidthOffset, CurrentMenu.Y + SettingsButton.RightText.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, 0, SettingsButton.RightText.Scale, Active and 0 or 245, Active and 0 or 245, Active and 0 or 245, 255, m.Enums.ALIGNMENT_RIGHT)
            m.RenderText(Label, CurrentMenu.X + SettingsButton.Text.X, CurrentMenu.Y + SettingsButton.Text.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, 0, SettingsButton.Text.Scale, Active and 0 or 245, Active and 0 or 245, Active and 0 or 245, 255)

            m.RenderRectangle(CurrentMenu.X + SettingsProgress.Background.X, CurrentMenu.Y + SettingsProgress.Background.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, SettingsProgress.Background.Width + CurrentMenu.WidthOffset, SettingsProgress.Background.Height, Active and 0 or 240, Active and 0 or 240, Active and 0 or 240, 255)
            m.RenderRectangle(CurrentMenu.X + SettingsProgress.Bar.X, CurrentMenu.Y + SettingsProgress.Bar.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, ((ProgressStart / ProgressMax) * (SettingsProgress.Bar.Width + CurrentMenu.WidthOffset)), SettingsProgress.Bar.Height, Active and 240 or 0, Active and 240 or 0, Active and 240 or 0, 255)
        else
            m.RenderText(ProgressText, CurrentMenu.X + SettingsButton.RightText.X + CurrentMenu.WidthOffset, CurrentMenu.Y + SettingsButton.RightText.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, 0, SettingsButton.RightText.Scale, 163, 159, 148, 255, m.Enums.ALIGNMENT_RIGHT)
            m.RenderText(Label, CurrentMenu.X + SettingsButton.Text.X, CurrentMenu.Y + SettingsButton.Text.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, 0, SettingsButton.Text.Scale, 163, 159, 148, 255)

            m.RenderRectangle(CurrentMenu.X + SettingsProgress.Background.X, CurrentMenu.Y + SettingsProgress.Background.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, SettingsProgress.Background.Width + CurrentMenu.WidthOffset, SettingsProgress.Background.Height, Active and 0 or 240, Active and 0 or 240, Active and 0 or 240, 255)
        end

        m.ItemOffset = m.ItemOffset + SettingsProgress.Height
        m.ItemsDescription(CurrentMenu, Description, Active)

        if Active and CurrentMenu.Controls.Left.Active and not CurrentMenu.Controls.Right.Active then
            ProgressStart = ProgressStart > 0 and ProgressStart - 1 or ProgressMax

            local Audio = m.Settings.Audio
            m.PlaySound(Audio[Audio.Use].LeftRight.audioName, Audio[Audio.Use].LeftRight.audioRef)

            if CurrentMenu.Callbacks["UIProgress"].onListChange then
                CurrentMenu.Callbacks["UIProgress"].onListChange(identifier, ProgressStart)
            end
        elseif Active and CurrentMenu.Controls.Right.Active and not CurrentMenu.Controls.Left.Active then
            ProgressStart = ProgressStart < ProgressMax and ProgressStart + 1 or 0

            local Audio = m.Settings.Audio
            m.PlaySound(Audio[Audio.Use].LeftRight.audioName, Audio[Audio.Use].LeftRight.audioRef)

            if CurrentMenu.Callbacks["UIProgress"].onListChange then
                CurrentMenu.Callbacks["UIProgress"].onListChange(identifier, ProgressStart)
            end
        end

        if Hovered and CurrentMenu.Callbacks["UIProgress"].onHovered then
            CurrentMenu.Callbacks["UIProgress"].onHovered(identifier)
        end

        if Active and (CurrentMenu.Controls.Select.Active or ((Hovered and CurrentMenu.Controls.Click.Active) and not ProgressHovered)) then
            local Audio = m.Settings.Audio
            local AudioUsed = Enabled and Audio[Audio.Use].Select or Audio[Audio.Use].Error
            m.PlaySound(AudioUsed.audioName, AudioUsed.audioRef)

            if CurrentMenu.Callbacks["UIProgress"].onSelected then
                CurrentMenu.Callbacks["UIProgress"].onSelected(identifier, ProgressStart)
            end
        elseif Active and (Hovered and CurrentMenu.Controls.Click.Active and ProgressHovered) then
            local Progress = (Utils.Math.Round(m.GetMouseCursorPositionX() * 1920) - CurrentMenu.SafeZoneSize.X) - SettingsProgress.Bar.X
            local BarSize = SettingsProgress.Bar.Width + CurrentMenu.WidthOffset

            if Progress > BarSize then
                Progress = BarSize
            elseif Progress < 0 then
                Progress = 0
            end

            ProgressStart = Utils.Math.Round(ProgressMax * (Progress / BarSize))

            if ProgressStart > ProgressMax or ProgressStart < 0 then
                ProgressStart = 0
            end
        end
    end

    m.Options = m.Options + 1
end