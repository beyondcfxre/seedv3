--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('rage-menu')

local Percentage = {
    Background = {
        Dictionary = "commonmenu",
        Texture = "gradient_bgd",
        Y = 4,
        Width = 431,
        Height = 76
    },
    Bar = { X = 9, Y = 50, Width = 413, Height = 10 },
    Text = {
        Left = { X = 25, Y = 15, Scale = 0.35 },
        Middle = { X = 215.5, Y = 15, Scale = 0.35 },
        Right = { X = 398, Y = 15, Scale = 0.35 }
    }
}

function m.PercentagePanel(identifier, Percent, HeaderText, MinText, MaxText, Index)
    local CurrentMenu = m.CurrentMenu
    if not CurrentMenu then return end

    if Index == nil or CurrentMenu.Index == Index then
        local Hovered = m.IsMouseInBounds(CurrentMenu.X + Percentage.Bar.X + CurrentMenu.SafeZoneSize.X, CurrentMenu.Y + Percentage.Bar.Y + CurrentMenu.SafeZoneSize.Y + CurrentMenu.SubtitleHeight + m.ItemOffset - 4, Percentage.Bar.Width + CurrentMenu.WidthOffset, Percentage.Bar.Height + 8)
        local Selected = false
        local Progress = Percentage.Bar.Width

        if Percent < 0.0 then
            Percent = 0.0
        elseif Percent > 1.0 then
            Percent = 1.0
        end

        Progress = Progress * Percent

        m.RenderSprite(Percentage.Background.Dictionary, Percentage.Background.Texture, CurrentMenu.X, CurrentMenu.Y + Percentage.Background.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, Percentage.Background.Width + CurrentMenu.WidthOffset, Percentage.Background.Height)
        m.RenderRectangle(CurrentMenu.X + Percentage.Bar.X + (CurrentMenu.WidthOffset / 2), CurrentMenu.Y + Percentage.Bar.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, Percentage.Bar.Width, Percentage.Bar.Height, 87, 87, 87, 255)
        m.RenderRectangle(CurrentMenu.X + Percentage.Bar.X + (CurrentMenu.WidthOffset / 2), CurrentMenu.Y + Percentage.Bar.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, Progress, Percentage.Bar.Height, 245, 245, 245, 255)

        m.RenderText(HeaderText or "Opacité", CurrentMenu.X + Percentage.Text.Middle.X + (CurrentMenu.WidthOffset / 2), CurrentMenu.Y + Percentage.Text.Middle.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, 0, Percentage.Text.Middle.Scale, 245, 245, 245, 255, m.Enums.ALIGNMENT_CENTER)
        m.RenderText(MinText or "0%", CurrentMenu.X + Percentage.Text.Left.X + (CurrentMenu.WidthOffset / 2), CurrentMenu.Y + Percentage.Text.Left.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, 0, Percentage.Text.Left.Scale, 245, 245, 245, 255, m.Enums.ALIGNMENT_CENTER)
        m.RenderText(MaxText or "100%", CurrentMenu.X + Percentage.Text.Right.X + (CurrentMenu.WidthOffset / 2), CurrentMenu.Y + Percentage.Text.Right.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, 0, Percentage.Text.Right.Scale, 245, 245, 245, 255, m.Enums.ALIGNMENT_CENTER)

        if Hovered then
            if IsDisabledControlPressed(0, 24) then
                Selected = true
                Progress = Utils.Math.Round(m.GetMouseCursorPositionX() * 1920) - CurrentMenu.SafeZoneSize.X - (CurrentMenu.X + Percentage.Bar.X + (CurrentMenu.WidthOffset / 2))

                if Progress < 0 then
                    Progress = 0
                elseif Progress > Percentage.Bar.Width then
                    Progress = Percentage.Bar.Width
                end

                Percent = Utils.Math.Round(Progress / Percentage.Bar.Width, 2)

                if CurrentMenu.Callbacks["UIPercentagePanel"].onPercentageChange then
                    CurrentMenu.Callbacks["UIPercentagePanel"].onPercentageChange(identifier, Percent)
                end
            end
        end

        m.ItemOffset = m.ItemOffset + Percentage.Background.Height + Percentage.Background.Y

        if Hovered and Selected then
            local Audio = m.Settings.Audio
            m.PlaySound(Audio[Audio.Use].Slider.audioName, Audio[Audio.Use].Slider.audioRef, true)

            if CurrentMenu.Callbacks["UIPercentagePanel"].onSelected then
                CurrentMenu.Callbacks["UIPercentagePanel"].onSelected(identifier, Percent)
            end
        end
    end
end