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
    Text = { X = 8, Y = 3, Scale = 0.33 }
}

function m.SeparatorItem(Label)
    local CurrentMenu = m.CurrentMenu
    if not CurrentMenu then return end

    local Option = m.Options + 1

    if CurrentMenu.Pagination.Minimum <= Option and CurrentMenu.Pagination.Maximum >= Option then
        if Label then
            m.RenderText(Label, CurrentMenu.X + SettingsButton.Text.X + (CurrentMenu.WidthOffset * 2.5 ~= 0 and CurrentMenu.WidthOffset * 2.5 or 200), CurrentMenu.Y + SettingsButton.Text.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, 0, SettingsButton.Text.Scale, 245, 245, 245, 255, m.Enums.ALIGNMENT_CENTER)
        end

        m.ItemOffset = m.ItemOffset + SettingsButton.Rectangle.Height

        if CurrentMenu.Index == Option then
            if m.LastControl then
                CurrentMenu.Index = Option - 1

                if CurrentMenu.Index < 1 then
                    CurrentMenu.Index = m.CurrentMenu.Options
                end
            else
                CurrentMenu.Index = Option + 1
            end
        end
    end

    m.Options = m.Options + 1
end