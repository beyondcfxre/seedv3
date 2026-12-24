--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('rage-menu')

m.LastControl = false

local ControlActions = {
    'Left',
    'Right',
    'SliderLeft',
    'SliderRight',
    'Select',
    'Click'
}

function m.GetMouseCursorPositionX()
    local screenResX, _ = GetActiveScreenResolution()
    local cursorPositionX, _ = GetNuiCursorPosition()
    return cursorPositionX / screenResX
end

function m.GetMouseCursorPositionY()
    local _, screenResY = GetActiveScreenResolution()
    local _, cursorPositionY = GetNuiCursorPosition()
    return cursorPositionY / screenResY
end

function m.GetMouseCursorPosition()
    local screenResX, screenResY = GetActiveScreenResolution()
    local cursorPositionX, cursorPositionY = GetNuiCursorPosition()
    return cursorPositionX / screenResX, cursorPositionY / screenResY
end

function m.IsMouseInBounds(X, Y, Width, Height)
    local MX, MY = m.GetMouseCursorPosition()
    X, Y = X / 1920, Y / 1080
    Width, Height = Width / 1920, Height / 1080
    return (MX >= X and MX <= X + Width) and (MY > Y and MY < Y + Height)
end

function m.GetSafeZoneBounds()
    local SafeSize = GetSafeZoneSize()
    SafeSize = Utils.Math.Round(SafeSize, 2)
    SafeSize = (SafeSize * 100) - 90
    SafeSize = 10 - SafeSize

    local W, H = 1920, 1080

    return { X = Utils.Math.Round(SafeSize * ((W / H) * 5.4)), Y = Utils.Math.Round(SafeSize * 5.4) }
end

function m.GoBack()
    if not m.CurrentMenu then
        return
    end

    local Audio = m.Settings.Audio
    m.PlaySound(Audio[Audio.Use].Back.audioName, Audio[Audio.Use].Back.audioRef)

    if m.CurrentMenu.Parent then
        if m.CurrentMenu.Closed then
            m.CurrentMenu.Closed()
        end

        m.NextMenu = m.CurrentMenu.Parent

        if m.CurrentMenu.HookNextMenu then
            local nextMenu = m.CurrentMenu.HookNextMenu(m.NextMenu)

            if nextMenu then
                m.NextMenu = nextMenu
            end
        end

        m.CurrentMenu:UpdateCursorStyle()
        return
    end

    m.NextMenu = nil
    m.CurrentMenu:Visible(false)
end

function m.GoUp(Options)
    if not m.CurrentMenu then
        return
    end

    Options = m.CurrentMenu.Options

    if Options ~= 0 then
        if Options > m.CurrentMenu.Pagination.Total then
            if m.CurrentMenu.Index <= m.CurrentMenu.Pagination.Minimum then
                if m.CurrentMenu.Index == 1 then
                    m.CurrentMenu.Pagination.Minimum = Options - (m.CurrentMenu.Pagination.Total - 1)
                    m.CurrentMenu.Pagination.Maximum = Options
                    m.CurrentMenu.Index = Options
                else
                    m.CurrentMenu.Pagination.Minimum = (m.CurrentMenu.Pagination.Minimum - 1)
                    m.CurrentMenu.Pagination.Maximum = (m.CurrentMenu.Pagination.Maximum - 1)
                    m.CurrentMenu.Index = m.CurrentMenu.Index - 1
                end
            else
                m.CurrentMenu.Index = m.CurrentMenu.Index - 1
            end
        else
            if m.CurrentMenu.Index == 1 then
                m.CurrentMenu.Pagination.Minimum = Options - (m.CurrentMenu.Pagination.Total - 1)
                m.CurrentMenu.Pagination.Maximum = Options
                m.CurrentMenu.Index = Options
            else
                m.CurrentMenu.Index = m.CurrentMenu.Index - 1
            end
        end

        local Audio = m.Settings.Audio
        m.PlaySound(Audio[Audio.Use].UpDown.audioName, Audio[Audio.Use].UpDown.audioRef)
        m.LastControl = true

        if m.CurrentMenu.onIndexChange then
            m.CurrentMenu.onIndexChange(m.CurrentMenu.Index)
        end
    else
        local Audio = m.Settings.Audio
        m.PlaySound(Audio[Audio.Use].Error.audioName, Audio[Audio.Use].Error.audioRef)
    end
end

function m.GoDown(Options)
    if not m.CurrentMenu then
        return
    end

    Options = m.CurrentMenu.Options

    if Options ~= 0 then
        if Options > m.CurrentMenu.Pagination.Total then
            if m.CurrentMenu.Index >= m.CurrentMenu.Pagination.Maximum then
                if m.CurrentMenu.Index == Options then
                    m.CurrentMenu.Pagination.Minimum = 1
                    m.CurrentMenu.Pagination.Maximum = m.CurrentMenu.Pagination.Total
                    m.CurrentMenu.Index = 1
                else
                    m.CurrentMenu.Pagination.Maximum = (m.CurrentMenu.Pagination.Maximum + 1)
                    m.CurrentMenu.Pagination.Minimum = m.CurrentMenu.Pagination.Maximum - (m.CurrentMenu.Pagination.Total - 1)
                    m.CurrentMenu.Index = m.CurrentMenu.Index + 1
                end
            else
                m.CurrentMenu.Index = m.CurrentMenu.Index + 1
            end
        else
            if m.CurrentMenu.Index == Options then
                m.CurrentMenu.Pagination.Minimum = 1
                m.CurrentMenu.Pagination.Maximum = m.CurrentMenu.Pagination.Total
                m.CurrentMenu.Index = 1
            else
                m.CurrentMenu.Index = m.CurrentMenu.Index + 1
            end
        end

        local Audio = m.Settings.Audio
        m.PlaySound(Audio[Audio.Use].UpDown.audioName, Audio[Audio.Use].UpDown.audioRef)
        m.LastControl = false

        if m.CurrentMenu.onIndexChange then
            m.CurrentMenu.onIndexChange(m.CurrentMenu.Index)
        end
    else
        local Audio = m.Settings.Audio
        m.PlaySound(Audio[Audio.Use].Error.audioName, Audio[Audio.Use].Error.audioRef)
    end
end

function m.GoActionControl(Controls, Action)
    Action = Action or 'Left'

    if not Controls[Action].Enabled then
        return
    end

    for Index = 1, #Controls[Action].Keys do
        if not Controls[Action].Pressed then
            if IsDisabledControlJustPressed(Controls[Action].Keys[Index][1], Controls[Action].Keys[Index][2]) then
                Controls[Action].Pressed = true

                CreateThread(function()
                    Controls[Action].Active = true
                    Wait(0)
                    Controls[Action].Active = false
                    Wait(175)

                    while Controls[Action].Enabled and IsDisabledControlPressed(Controls[Action].Keys[Index][1], Controls[Action].Keys[Index][2]) do
                        Controls[Action].Active = true
                        Wait(0)
                        Controls[Action].Active = false
                        Wait((Action == ControlActions[3] or Action == ControlActions[4]) and 50 or 125)
                    end

                    Controls[Action].Pressed = false

                    if Action ~= ControlActions[5] then
                        Wait(10)
                    end
                end)

                break
            end
        end
    end
end

function m.Controls()
    if not m.CurrentMenu or not m.CurrentMenu.Open then
        return
    end

    local Controls = m.CurrentMenu.Controls

    if IsDisabledControlJustPressed(0, 200) then
        local pauseMenu <const> = Modules.Get('pausemenu')

        if pauseMenu then
            pauseMenu.SwallowEscape()
        end
    end

    local Options = m.CurrentMenu.Options
    m.Options = m.CurrentMenu.Options

    DisableControlAction(0, 27 , true)
    DisableControlAction(0, 187 , true)

    if m.CurrentMenu.EnableMouse then
        DisableAllControlActions(2)

        SetInputExclusive(2, 239)
        SetInputExclusive(2, 240)
        SetInputExclusive(2, 237)
        SetInputExclusive(2, 238)
    end

    if IsUsingKeyboard(2) then
        for i = 1, #Controls.Enabled.Keyboard, 1 do
            EnableControlAction(Controls.Enabled.Keyboard[i][1], Controls.Enabled.Keyboard[i][2], true)
        end
    else
        for i = 1, #Controls.Enabled.Controller, 1 do
            EnableControlAction(Controls.Enabled.Controller[i][1], Controls.Enabled.Controller[i][2], true)
        end
    end

    if Controls.Up.Enabled then
        for Index = 1, #Controls.Up.Keys, 1 do
            if not Controls.Up.Pressed then
                if IsDisabledControlJustPressed(Controls.Up.Keys[Index][1], Controls.Up.Keys[Index][2]) then
                    Controls.Up.Pressed = true

                    CreateThread(function()
                        m.GoUp(Options)
                        Wait(175)

                        while Controls.Up.Enabled and IsDisabledControlPressed(Controls.Up.Keys[Index][1], Controls.Up.Keys[Index][2]) do
                            m.GoUp(Options)
                            Wait(50)
                        end

                        Controls.Up.Pressed = false
                    end)

                    break
                end
            end
        end
    end

    if Controls.Down.Enabled then
        for Index = 1, #Controls.Down.Keys, 1 do
            if not Controls.Down.Pressed then
                if IsDisabledControlJustPressed(Controls.Down.Keys[Index][1], Controls.Down.Keys[Index][2]) then
                    Controls.Down.Pressed = true

                    CreateThread(function()
                        m.GoDown(Options)
                        Wait(175)

                        while Controls.Down.Enabled and IsDisabledControlPressed(Controls.Down.Keys[Index][1], Controls.Down.Keys[Index][2]) do
                            m.GoDown(Options)
                            Wait(50)
                        end

                        Controls.Down.Pressed = false
                    end)

                    break
                end
            end
        end
    end

    for i = 1, #ControlActions do
        m.GoActionControl(Controls, ControlActions[i])
    end

    if Controls.Back.Enabled and m.CurrentMenu.Closable then
        for Index = 1, #Controls.Back.Keys, 1 do
            if not Controls.Back.Pressed then
                if IsDisabledControlJustPressed(Controls.Back.Keys[Index][1], Controls.Back.Keys[Index][2]) then
                    Controls.Back.Pressed = true

                    CreateThread(function()
                        m.GoBack()
                        Wait(10)

                        while Controls.Down.Enabled and IsDisabledControlPressed(Controls.Back.Keys[Index][1], Controls.Back.Keys[Index][2]) do
                            Wait(50)
                        end

                        Controls.Back.Pressed = false
                    end)

                    break
                end
            end
        end
    end
end

function m.Navigation()
    if not m.CurrentMenu then
        return
    end

    if m.CurrentMenu.EnableMouse then
        SetMouseCursorActiveThisFrame()
    end

    if m.Options > m.CurrentMenu.Pagination.Total then
        local UpHovered = false
        local DownHovered = false

        if not m.CurrentMenu.SafeZoneSize then
            m.CurrentMenu.SafeZoneSize = { X = 0, Y = 0 }

            if m.CurrentMenu.Safezone then
                m.CurrentMenu.SafeZoneSize = m.GetSafeZoneBounds()

                SetScriptGfxAlign(string.byte('L'), string.byte('T'))
                SetScriptGfxAlignParams(0, 0, 0, 0)
            end
        end

        if m.CurrentMenu.EnableMouse then
            UpHovered = m.IsMouseInBounds(m.CurrentMenu.X + m.CurrentMenu.SafeZoneSize.X, m.CurrentMenu.Y + m.CurrentMenu.SafeZoneSize.Y + m.CurrentMenu.SubtitleHeight + m.ItemOffset, m.Settings.Items.Navigation.Rectangle.Width + m.CurrentMenu.WidthOffset, m.Settings.Items.Navigation.Rectangle.Height)
            DownHovered = m.IsMouseInBounds(m.CurrentMenu.X + m.CurrentMenu.SafeZoneSize.X, m.CurrentMenu.Y + m.Settings.Items.Navigation.Rectangle.Height + m.CurrentMenu.SafeZoneSize.Y + m.CurrentMenu.SubtitleHeight + m.ItemOffset, m.Settings.Items.Navigation.Rectangle.Width + m.CurrentMenu.WidthOffset, m.Settings.Items.Navigation.Rectangle.Height)

            if m.CurrentMenu.Controls.Click.Active then
                if UpHovered then
                    m.GoUp(m.Options)
                elseif DownHovered then
                    m.GoDown(m.Options)
                end
            end

            if UpHovered then
                m.RenderRectangle(m.CurrentMenu.X, m.CurrentMenu.Y + m.CurrentMenu.SubtitleHeight + m.ItemOffset, m.Settings.Items.Navigation.Rectangle.Width + m.CurrentMenu.WidthOffset, m.Settings.Items.Navigation.Rectangle.Height, 30, 30, 30, 255)
            else
                m.RenderRectangle(m.CurrentMenu.X, m.CurrentMenu.Y + m.CurrentMenu.SubtitleHeight + m.ItemOffset, m.Settings.Items.Navigation.Rectangle.Width + m.CurrentMenu.WidthOffset, m.Settings.Items.Navigation.Rectangle.Height, 0, 0, 0, 200)
            end

            if DownHovered then
                m.RenderRectangle(m.CurrentMenu.X, m.CurrentMenu.Y + m.Settings.Items.Navigation.Rectangle.Height + m.CurrentMenu.SubtitleHeight + m.ItemOffset, m.Settings.Items.Navigation.Rectangle.Width + m.CurrentMenu.WidthOffset, m.Settings.Items.Navigation.Rectangle.Height, 30, 30, 30, 255)
            else
                m.RenderRectangle(m.CurrentMenu.X, m.CurrentMenu.Y + m.Settings.Items.Navigation.Rectangle.Height + m.CurrentMenu.SubtitleHeight + m.ItemOffset, m.Settings.Items.Navigation.Rectangle.Width + m.CurrentMenu.WidthOffset, m.Settings.Items.Navigation.Rectangle.Height, 0, 0, 0, 200)
            end
        else
            m.RenderRectangle(m.CurrentMenu.X, m.CurrentMenu.Y + m.CurrentMenu.SubtitleHeight + m.ItemOffset, m.Settings.Items.Navigation.Rectangle.Width + m.CurrentMenu.WidthOffset, m.Settings.Items.Navigation.Rectangle.Height, 0, 0, 0, 200)
            m.RenderRectangle(m.CurrentMenu.X, m.CurrentMenu.Y + m.Settings.Items.Navigation.Rectangle.Height + m.CurrentMenu.SubtitleHeight + m.ItemOffset, m.Settings.Items.Navigation.Rectangle.Width + m.CurrentMenu.WidthOffset, m.Settings.Items.Navigation.Rectangle.Height, 0, 0, 0, 200)
        end

        m.RenderSprite(m.Settings.Items.Navigation.Arrows.Dictionary, m.Settings.Items.Navigation.Arrows.Texture, m.CurrentMenu.X + m.Settings.Items.Navigation.Arrows.X + (m.CurrentMenu.WidthOffset / 2), m.CurrentMenu.Y + m.Settings.Items.Navigation.Arrows.Y + m.CurrentMenu.SubtitleHeight + m.ItemOffset, m.Settings.Items.Navigation.Arrows.Width, m.Settings.Items.Navigation.Arrows.Height)
        m.ItemOffset = m.ItemOffset + (m.Settings.Items.Navigation.Rectangle.Height * 2)
    end
end