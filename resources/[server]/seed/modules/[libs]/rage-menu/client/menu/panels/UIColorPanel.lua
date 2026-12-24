--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('rage-menu')

local Color = {
    Background = { Dictionary = "commonmenu", Texture = "gradient_bgd", Y = 4, Width = 431, Height = 112 },
    LeftArrow = { Dictionary = "commonmenu", Texture = "arrowleft", X = 7.5, Y = 15, Width = 30, Height = 30 },
    RightArrow = { Dictionary = "commonmenu", Texture = "arrowright", X = 393.5, Y = 15, Width = 30, Height = 30 },
    Header = { X = 215.5, Y = 15, Scale = 0.35 },
    Box = { X = 15, Y = 55, Width = 44.5, Height = 44.5 },
    SelectedRectangle = { X = 15, Y = 47, Width = 44.5, Height = 8 }
}

function m.ColorPanel(identifier, Title, Colors, CurrentIndex, DisplayIndex)
    local CurrentMenu = m.CurrentMenu
    if not CurrentMenu then return end

    if DisplayIndex == nil or CurrentMenu.Index == DisplayIndex then
        local MinimumIndex = CurrentIndex - 4

        if MinimumIndex < 1 then
            MinimumIndex = 1
        elseif MinimumIndex > ((#Colors + 1) - 9) then
            MinimumIndex = ((#Colors + 1) - 9)
        end

        local Maximum = (#Colors > 9) and 9 or #Colors
        local Hovered = m.IsMouseInBounds(CurrentMenu.X + Color.Box.X + CurrentMenu.SafeZoneSize.X + (CurrentMenu.WidthOffset / 2), CurrentMenu.Y + Color.Box.Y + CurrentMenu.SafeZoneSize.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, (Color.Box.Width * Maximum), Color.Box.Height)

        local LeftArrowHovered = m.IsMouseInBounds(CurrentMenu.X + Color.LeftArrow.X + CurrentMenu.SafeZoneSize.X + (CurrentMenu.WidthOffset / 2), CurrentMenu.Y + Color.LeftArrow.Y + CurrentMenu.SafeZoneSize.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, Color.LeftArrow.Width, Color.LeftArrow.Height)
        local RightArrowHovered = m.IsMouseInBounds(CurrentMenu.X + Color.RightArrow.X + CurrentMenu.SafeZoneSize.X + (CurrentMenu.WidthOffset / 2), CurrentMenu.Y + Color.RightArrow.Y + CurrentMenu.SafeZoneSize.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, Color.RightArrow.Width, Color.RightArrow.Height)

        local Selected = false

        m.RenderSprite(Color.Background.Dictionary, Color.Background.Texture, CurrentMenu.X, CurrentMenu.Y + Color.Background.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, Color.Background.Width + CurrentMenu.WidthOffset, Color.Background.Height)
        m.RenderSprite(Color.LeftArrow.Dictionary, Color.LeftArrow.Texture, CurrentMenu.X + Color.LeftArrow.X + (CurrentMenu.WidthOffset / 2), CurrentMenu.Y + Color.LeftArrow.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, Color.LeftArrow.Width, Color.LeftArrow.Height)
        m.RenderSprite(Color.RightArrow.Dictionary, Color.RightArrow.Texture, CurrentMenu.X + Color.RightArrow.X + (CurrentMenu.WidthOffset / 2), CurrentMenu.Y + Color.RightArrow.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, Color.RightArrow.Width, Color.RightArrow.Height)

        m.RenderRectangle(CurrentMenu.X + Color.SelectedRectangle.X + (Color.Box.Width * (CurrentIndex - MinimumIndex)) + (CurrentMenu.WidthOffset / 2), CurrentMenu.Y + Color.SelectedRectangle.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, Color.SelectedRectangle.Width, Color.SelectedRectangle.Height, 245, 245, 245, 255)

        for i = 1, Maximum, 1 do
            m.RenderRectangle(CurrentMenu.X + Color.Box.X + (Color.Box.Width * (i - 1)) + (CurrentMenu.WidthOffset / 2), CurrentMenu.Y + Color.Box.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, Color.Box.Width, Color.Box.Height, table.unpack(Colors[MinimumIndex + i - 1]))
        end

        m.RenderText((Title and Title or "") .. " (" .. CurrentIndex .. " - " .. #Colors .. ")", CurrentMenu.X + m.Settings.Panels.Grid.Text.Top.X + (CurrentMenu.WidthOffset / 2), CurrentMenu.Y + m.Settings.Panels.Grid.Text.Top.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, 0, m.Settings.Panels.Grid.Text.Top.Scale, 245, 245, 245, 255, m.Enums.ALIGNMENT_CENTER)

        if Hovered or LeftArrowHovered or RightArrowHovered then
            if m.Settings.Controls.Click.Active then
                Selected = true

                if LeftArrowHovered then
                    CurrentIndex = CurrentIndex - 1

                    if CurrentIndex < 1 then
                        CurrentIndex = #Colors
                        MinimumIndex = #Colors - Maximum + 1
                    elseif CurrentIndex < MinimumIndex then
                        MinimumIndex = MinimumIndex - 1
                    end
                elseif RightArrowHovered then
                    CurrentIndex = CurrentIndex + 1

                    if CurrentIndex > #Colors then
                        CurrentIndex = 1
                        MinimumIndex = 1
                    elseif CurrentIndex > MinimumIndex + Maximum - 1 then
                        MinimumIndex = MinimumIndex + 1
                    end
                elseif Hovered then
                    for i = 1, Maximum, 1 do
                        if m.IsMouseInBounds(CurrentMenu.X + Color.Box.X + (Color.Box.Width * (i - 1)) + CurrentMenu.SafeZoneSize.X + (CurrentMenu.WidthOffset / 2), CurrentMenu.Y + Color.Box.Y + CurrentMenu.SafeZoneSize.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, Color.Box.Width, Color.Box.Height) then
                            CurrentIndex = MinimumIndex + i - 1
                        end
                    end
                end

                if CurrentMenu.Callbacks["UIColorPanel"].onColorChange then
                    CurrentMenu.Callbacks["UIColorPanel"].onColorChange(identifier, CurrentIndex)
                end
            end
        end

        m.ItemOffset = m.ItemOffset + Color.Background.Height + Color.Background.Y

        if (Hovered or LeftArrowHovered or RightArrowHovered) and m.Settings.Controls.Click.Active then
            local Audio = m.Settings.Audio
            m.PlaySound(Audio[Audio.Use].Select.audioName, Audio[Audio.Use].Select.audioRef)

            if CurrentMenu.Callbacks["UIColorPanel"].onSelected then
                CurrentMenu.Callbacks["UIColorPanel"].onSelected(identifier, CurrentIndex)
            end
        end
    end
end