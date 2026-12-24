--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('rage-menu')

local TextPanels = {
    Background = {
        Dictionary = "commonmenu",
        Texture = "gradient_bgd",
        Y = 4,
        Width = 431,
        Height = 42
    },
    Text = {
        Left = { X = 8, Y = 10, Scale = 0.35 },
        Right = { X = 8, Y = 10, Scale = 0.35 }
    }
}

function m.ButtonPanel(LeftText, RightText, Index)
    local CurrentMenu = m.CurrentMenu
    if not CurrentMenu then return end

    local leftTextSize = m.MeasureStringWidth(LeftText)

    if Index == nil or CurrentMenu.Index == Index then
        m.RenderRectangle(CurrentMenu.X, CurrentMenu.Y + TextPanels.Background.Y + CurrentMenu.SubtitleHeight + m.ItemOffset + (m.StatisticPanelCount * 42), TextPanels.Background.Width + CurrentMenu.WidthOffset, TextPanels.Background.Height, 0, 0, 0, 170)
        m.RenderText(LeftText or "", CurrentMenu.X + TextPanels.Text.Left.X, (m.StatisticPanelCount * 40) + CurrentMenu.Y + TextPanels.Text.Left.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, 0, TextPanels.Text.Left.Scale, 245, 245, 245, 255)
        m.RenderText(RightText or "", CurrentMenu.X + TextPanels.Background.Width + CurrentMenu.WidthOffset - leftTextSize, (m.StatisticPanelCount * 40) + CurrentMenu.Y + TextPanels.Text.Left.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, 0, TextPanels.Text.Left.Scale, 245, 245, 245, 255, m.Enums.ALIGNMENT_RIGHT)
        m.StatisticPanelCount = m.StatisticPanelCount + 1
    end
end