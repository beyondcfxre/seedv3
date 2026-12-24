--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('rage-menu')

local GridType = {
    Default = 1,
    Horizontal = 2,
    Vertical = 3
}

local GridSprite = {
    [GridType.Default] = { Dictionary = "pause_menu_pages_char_mom_dad", Texture = "nose_grid", },
    [GridType.Horizontal] = { Dictionary = "BiteUI", Texture = "horizontal_grid", },
    [GridType.Vertical] = { Dictionary = "BiteUI", Texture = "vertical_grid", },
}

local Grid = {
    Background = { Dictionary = "commonmenu", Texture = "gradient_bgd", Y = 4, Width = 431, Height = 275 },
    Grid = { X = 115.5, Y = 47.5, Width = 200, Height = 200 },
    Circle = { Dictionary = "mpinventory", Texture = "in_world_circle", X = 115.5, Y = 47.5, Width = 20, Height = 20 },
    Text = {
        Top = { X = 215.5, Y = 15, Scale = 0.35 },
        Bottom = { X = 215.5, Y = 250, Scale = 0.35 },
        Left = { X = 57.75, Y = 130, Scale = 0.35 },
        Right = { X = 373.25, Y = 130, Scale = 0.35 }
    }
}

local function UIGridPanel(Type, identifier, StartedX, StartedY, TopText, BottomText, LeftText, RightText, Index)
    local CurrentMenu = m.CurrentMenu
    if not CurrentMenu then return end

    if Index == nil or CurrentMenu.Index == Index then
        local X = Type == GridType.Default and StartedX or Type == GridType.Horizontal and StartedX or Type == GridType.Vertical and 0.5
        local Y = Type == GridType.Default and StartedY or Type == GridType.Horizontal and 0.5 or Type == GridType.Vertical and StartedY

        local Hovered = m.IsMouseInBounds(CurrentMenu.X + Grid.Grid.X + CurrentMenu.SafeZoneSize.X + 20, CurrentMenu.Y + Grid.Grid.Y + CurrentMenu.SafeZoneSize.Y + CurrentMenu.SubtitleHeight + m.ItemOffset + 20, Grid.Grid.Width + CurrentMenu.WidthOffset - 40, Grid.Grid.Height - 40)
        local Selected = false

        local CircleX = CurrentMenu.X + Grid.Grid.X + (CurrentMenu.WidthOffset / 2) + 20
        local CircleY = CurrentMenu.Y + Grid.Grid.Y + CurrentMenu.SubtitleHeight + m.ItemOffset + 20

        if X < 0.0 then
            X = 0.0
        elseif X > 1.0 then
            X = 1.0
        end

        if Y < 0.0 then
            Y = 0.0
        elseif Y > 1.0 then
            Y = 1.0
        end

        CircleX = CircleX + ((Grid.Grid.Width - 40) * X) - (Grid.Circle.Width / 2)
        CircleY = CircleY + ((Grid.Grid.Height - 40) * Y) - (Grid.Circle.Height / 2)

        m.RenderSprite(Grid.Background.Dictionary, Grid.Background.Texture, CurrentMenu.X, CurrentMenu.Y + Grid.Background.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, Grid.Background.Width + CurrentMenu.WidthOffset, Grid.Background.Height)
        m.RenderSprite(GridSprite[Type].Dictionary, GridSprite[Type].Texture, CurrentMenu.X + Grid.Grid.X + (CurrentMenu.WidthOffset / 2), CurrentMenu.Y + Grid.Grid.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, Grid.Grid.Width, Grid.Grid.Height)
        m.RenderSprite(Grid.Circle.Dictionary, Grid.Circle.Texture, CircleX, CircleY, Grid.Circle.Width, Grid.Circle.Height)

        if Type == GridType.Default then
            m.RenderText(TopText or "", CurrentMenu.X + Grid.Text.Top.X + (CurrentMenu.WidthOffset / 2), CurrentMenu.Y + Grid.Text.Top.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, 0, Grid.Text.Top.Scale, 245, 245, 245, 255, m.Enums.ALIGNMENT_CENTER)
            m.RenderText(BottomText or "", CurrentMenu.X + Grid.Text.Bottom.X + (CurrentMenu.WidthOffset / 2), CurrentMenu.Y + Grid.Text.Bottom.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, 0, Grid.Text.Bottom.Scale, 245, 245, 245, 255, m.Enums.ALIGNMENT_CENTER)
            m.RenderText(LeftText or "", CurrentMenu.X + Grid.Text.Left.X + (CurrentMenu.WidthOffset / 2), CurrentMenu.Y + Grid.Text.Left.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, 0, Grid.Text.Left.Scale, 245, 245, 245, 255, m.Enums.ALIGNMENT_CENTER)
            m.RenderText(RightText or "", CurrentMenu.X + Grid.Text.Right.X + (CurrentMenu.WidthOffset / 2), CurrentMenu.Y + Grid.Text.Right.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, 0, Grid.Text.Right.Scale, 245, 245, 245, 255, m.Enums.ALIGNMENT_CENTER)
        elseif Type == GridType.Vertical then
            m.RenderText(TopText or "", CurrentMenu.X + Grid.Text.Top.X + (CurrentMenu.WidthOffset / 2), CurrentMenu.Y + Grid.Text.Top.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, 0, Grid.Text.Top.Scale, 245, 245, 245, 255, m.Enums.ALIGNMENT_CENTER)
            m.RenderText(BottomText or "", CurrentMenu.X + Grid.Text.Bottom.X + (CurrentMenu.WidthOffset / 2), CurrentMenu.Y + Grid.Text.Bottom.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, 0, Grid.Text.Bottom.Scale, 245, 245, 245, 255, m.Enums.ALIGNMENT_CENTER)
        elseif Type == GridType.Horizontal then
            m.RenderText(LeftText or "", CurrentMenu.X + Grid.Text.Left.X + (CurrentMenu.WidthOffset / 2), CurrentMenu.Y + Grid.Text.Left.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, 0, Grid.Text.Left.Scale, 245, 245, 245, 255, m.Enums.ALIGNMENT_CENTER)
            m.RenderText(RightText or "", CurrentMenu.X + Grid.Text.Right.X + (CurrentMenu.WidthOffset / 2), CurrentMenu.Y + Grid.Text.Right.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, 0, Grid.Text.Right.Scale, 245, 245, 245, 255, m.Enums.ALIGNMENT_CENTER)
        end

        if Hovered then
            if IsDisabledControlPressed(0, 24) then
                Selected = true

                local MX, MY = m.GetMouseCursorPosition()
                CircleX = Utils.Math.Round(MX * 1920) - CurrentMenu.SafeZoneSize.X - (Grid.Circle.Width / 2)
                CircleY = Utils.Math.Round(MY * 1080) - CurrentMenu.SafeZoneSize.Y - (Grid.Circle.Height / 2)

                if CircleX > (CurrentMenu.X + Grid.Grid.X + (CurrentMenu.WidthOffset / 2) + 20 + Grid.Grid.Width - 40) then
                    CircleX = CurrentMenu.X + Grid.Grid.X + (CurrentMenu.WidthOffset / 2) + 20 + Grid.Grid.Width - 40
                elseif CircleX < (CurrentMenu.X + Grid.Grid.X + 20 - (Grid.Circle.Width / 2)) then
                    CircleX = CurrentMenu.X + Grid.Grid.X + 20 - (Grid.Circle.Width / 2)
                end

                if CircleY > (CurrentMenu.Y + Grid.Grid.Y + CurrentMenu.SubtitleHeight + m.ItemOffset + 20 + Grid.Grid.Height - 40) then
                    CircleY = CurrentMenu.Y + Grid.Grid.Y + CurrentMenu.SubtitleHeight + m.ItemOffset + 20 + Grid.Grid.Height - 40
                elseif CircleY < (CurrentMenu.Y + Grid.Grid.Y + CurrentMenu.SubtitleHeight + m.ItemOffset + 20 - (Grid.Circle.Height / 2)) then
                    CircleY = CurrentMenu.Y + Grid.Grid.Y + CurrentMenu.SubtitleHeight + m.ItemOffset + 20 - (Grid.Circle.Height / 2)
                end

                X = Utils.Math.Round((CircleX - (CurrentMenu.X + Grid.Grid.X + (CurrentMenu.WidthOffset / 2) + 20) + (Grid.Circle.Width / 2)) / (Grid.Grid.Width - 40), 2)
                Y = Utils.Math.Round((CircleY - (CurrentMenu.Y + Grid.Grid.Y + CurrentMenu.SubtitleHeight + m.ItemOffset + 20) + (Grid.Circle.Height / 2)) / (Grid.Grid.Height - 40), 2)

                if X < 0.0 then
                    X = 0.0
                elseif X > 1.0 then
                    X = 1.0
                end

                if Y < 0.0 then
                    Y = 0.0
                elseif Y > 1.0 then
                    Y = 1.0
                end

                if (StartedX ~= X or StartedY ~= Y) and CurrentMenu.Callbacks["UIGridPanel"].onPositionChange then
                    CurrentMenu.Callbacks["UIGridPanel"].onPositionChange(identifier, X, Y)
                end
            end
        end

        m.ItemOffset = m.ItemOffset + Grid.Background.Height + Grid.Background.Y

        if Hovered and Selected then
            local Audio = m.Settings.Audio
            m.PlaySound(Audio[Audio.Use].Slider.audioName, Audio[Audio.Use].Slider.audioRef, true)

            if CurrentMenu.Callbacks["UIGridPanel"].onSelected then
                CurrentMenu.Callbacks["UIGridPanel"].onSelected(identifier, X, Y)
            end
        end
    end
end

function m.GridPanel(identifier, StartedX, StartedY, TopText, BottomText, LeftText, RightText, Index)
    UIGridPanel(GridType.Default, identifier, StartedX, StartedY, TopText, BottomText, LeftText, RightText, Index)
end

function m.GridHorizontalPanel(identifier, StartedX, LeftText, RightText, Index)
    UIGridPanel(GridType.Horizontal, identifier, StartedX, nil, nil, nil, LeftText, RightText, Index)
end

function m.GridVerticalPanel(identifier, StartedY, TopText, BottomText, Index)
    UIGridPanel(GridType.Vertical, identifier, nil, StartedY, TopText, BottomText, nil, nil, Index)
end