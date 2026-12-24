--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('rage-menu')

local Statistics = {
    Background = {
        Dictionary = "commonmenu",
        Texture = "gradient_bgd",
        Y = 4,
        Width = 431,
        Height = 42
    },
    Text = {
        Left = { X = -40, Y = 15, Scale = 0.35 },
    },
    Bar = { Right = 8, Y = 27, Width = 200, Height = 10, OffsetRatio = 0.5 },
    Divider = {
        { X = 200, Y = 27, Width = 2, Height = 10 },
        { X = 200, Y = 27, Width = 2, Height = 10 },
        { X = 200, Y = 27, Width = 2, Height = 10 },
        { X = 200, Y = 27, Width = 2, Height = 10 },
        { X = 200, Y = 27, Width = 2, Height = 10 }
    }
}

function m.StatisticPanel(Percent, Text, Index)
    local CurrentMenu = m.CurrentMenu
    if not CurrentMenu then return end

    if Index == nil or CurrentMenu.Index == Index then
        local BarWidth = Statistics.Bar.Width + CurrentMenu.WidthOffset * Statistics.Bar.OffsetRatio

        m.RenderRectangle(CurrentMenu.X, CurrentMenu.Y + Statistics.Background.Y + CurrentMenu.SubtitleHeight + m.ItemOffset + (m.StatisticPanelCount * 42), Statistics.Background.Width + CurrentMenu.WidthOffset, Statistics.Background.Height, 0, 0, 0, 170)
        m.RenderText(Text or "", CurrentMenu.X + 8.0, (m.StatisticPanelCount * 40) + CurrentMenu.Y + Statistics.Text.Left.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, 0, Statistics.Text.Left.Scale, 245, 245, 245, 255)
        m.RenderRectangle(CurrentMenu.X + m.Settings.Items.Title.Background.Width - BarWidth - Statistics.Bar.Right + CurrentMenu.WidthOffset, (m.StatisticPanelCount * 40) + CurrentMenu.Y + Statistics.Bar.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, BarWidth, Statistics.Bar.Height, 87, 87, 87, 255)
        m.RenderRectangle(CurrentMenu.X + m.Settings.Items.Title.Background.Width - BarWidth - Statistics.Bar.Right + CurrentMenu.WidthOffset, (m.StatisticPanelCount * 40) + CurrentMenu.Y + Statistics.Bar.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, Percent * BarWidth, Statistics.Bar.Height, 255, 255, 255, 255)

        for i = 1, #Statistics.Divider, 1 do
            m.RenderRectangle((CurrentMenu.X + m.Settings.Items.Title.Background.Width - BarWidth - Statistics.Bar.Right) + i * ((BarWidth - (#Statistics.Divider / Statistics.Divider[i].Width)) / (#Statistics.Divider + 1)) + CurrentMenu.WidthOffset, (m.StatisticPanelCount * 40) + CurrentMenu.Y + Statistics.Divider[i].Y + CurrentMenu.SubtitleHeight + m.ItemOffset, Statistics.Divider[i].Width, Statistics.Divider[i].Height, 0, 0, 0, 255)
        end

        m.StatisticPanelCount = m.StatisticPanelCount + 1
    end
end

function m.StatisticPanelAdvanced(Text, Percent, RGBA1, Percent2, RGBA2, RGBA3, Index)
    local CurrentMenu = m.CurrentMenu
    if not CurrentMenu then return end

    if Index == nil or CurrentMenu.Index == Index then
        RGBA1 = RGBA1 or { 255, 255, 255, 255 }
        local BarWidth = Statistics.Bar.Width + CurrentMenu.WidthOffset * Statistics.Bar.OffsetRatio

        m.RenderRectangle(CurrentMenu.X, CurrentMenu.Y + Statistics.Background.Y + CurrentMenu.SubtitleHeight + m.ItemOffset + (m.StatisticPanelCount * 42), Statistics.Background.Width + CurrentMenu.WidthOffset, Statistics.Background.Height, 0, 0, 0, 170)
        m.RenderText(Text or "", CurrentMenu.X + 8.0, (m.StatisticPanelCount * 40) + CurrentMenu.Y + Statistics.Text.Left.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, 0, Statistics.Text.Left.Scale, 245, 245, 245, 255)
        m.RenderRectangle(CurrentMenu.X + m.Settings.Items.Title.Background.Width - BarWidth - Statistics.Bar.Right + CurrentMenu.WidthOffset, (m.StatisticPanelCount * 40) + CurrentMenu.Y + Statistics.Bar.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, BarWidth, Statistics.Bar.Height, 87, 87, 87, 255)
        m.RenderRectangle(CurrentMenu.X + m.Settings.Items.Title.Background.Width - BarWidth - Statistics.Bar.Right + CurrentMenu.WidthOffset, (m.StatisticPanelCount * 40) + CurrentMenu.Y + Statistics.Bar.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, Percent * BarWidth, Statistics.Bar.Height, RGBA1[1], RGBA1[2], RGBA1[3], RGBA1[4])

        RGBA2 = RGBA2 or { 0, 153, 204, 255 }
        RGBA3 = RGBA3 or { 185, 0, 0, 255 }

        if Percent2 and Percent2 > 0 then
            local X = CurrentMenu.X + m.Settings.Items.Title.Background.Width - BarWidth - Statistics.Bar.Right + CurrentMenu.WidthOffset + Percent * BarWidth
            m.RenderRectangle(X, (m.StatisticPanelCount * 40) + CurrentMenu.Y + Statistics.Bar.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, Percent2 * BarWidth, Statistics.Bar.Height, RGBA2[1], RGBA2[2], RGBA2[3], RGBA2[4])
        elseif Percent2 and Percent2 < 0 then
            local X = CurrentMenu.X + m.Settings.Items.Title.Background.Width - BarWidth - Statistics.Bar.Right + CurrentMenu.WidthOffset + Percent * BarWidth
            m.RenderRectangle(X, (m.StatisticPanelCount * 40) + CurrentMenu.Y + Statistics.Bar.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, Percent2 * BarWidth, Statistics.Bar.Height, RGBA3[1], RGBA3[2], RGBA3[3], RGBA3[4])
        end

        for i = 1, #Statistics.Divider, 1 do
            m.RenderRectangle((CurrentMenu.X + m.Settings.Items.Title.Background.Width - BarWidth - Statistics.Bar.Right) + i * ((BarWidth - (#Statistics.Divider / Statistics.Divider[i].Width)) / (#Statistics.Divider + 1)) + CurrentMenu.WidthOffset, (m.StatisticPanelCount * 40) + CurrentMenu.Y + Statistics.Divider[i].Y + CurrentMenu.SubtitleHeight + m.ItemOffset, Statistics.Divider[i].Width, Statistics.Divider[i].Height, 0, 0, 0, 255)
        end

        m.StatisticPanelCount = m.StatisticPanelCount + 1
    end
end