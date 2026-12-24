--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('rage-menu')

m.Menus = {}

m.Item = {}

m.Options = 0
m.ItemOffset = 0
m.StatisticPanelCount = 0

m.Enums = {
    ALIGNMENT_CENTER = 1,
    ALIGNMENT_RIGHT = 2
}

m.UI = {
    Current = "BiteUI",
    Style = {
        BiteUI = {
            Width = 0
        },
        NativeUI = {
            Width = 0
        }
    }
}

m.Settings = {
    Debug = false,
    Controls = {
        Up = {
            Enabled = true,
            Active = false,
            Pressed = false,
            Keys = {
                { 0, 172 },
                { 1, 172 },
                { 2, 172 },
                { 0, 241 },
                { 1, 241 },
                { 2, 241 }
            }
        },
        Down = {
            Enabled = true,
            Active = false,
            Pressed = false,
            Keys = {
                { 0, 173 },
                { 1, 173 },
                { 2, 173 },
                { 0, 242 },
                { 1, 242 },
                { 2, 242 }
            }
        },
        Left = {
            Enabled = true,
            Active = false,
            Pressed = false,
            Keys = {
                { 0, 174 },
                { 1, 174 },
                { 2, 174 }
            }
        },
        Right = {
            Enabled = true,
            Pressed = false,
            Active = false,
            Keys = {
                { 0, 175 },
                { 1, 175 },
                { 2, 175 }
            }
        },
        SliderLeft = {
            Enabled = true,
            Active = false,
            Pressed = false,
            Keys = {
                { 0, 174 },
                { 1, 174 },
                { 2, 174 }
            }
        },
        SliderRight = {
            Enabled = true,
            Pressed = false,
            Active = false,
            Keys = {
                { 0, 175 },
                { 1, 175 },
                { 2, 175 }
            }
        },
        Select = {
            Enabled = true,
            Pressed = false,
            Active = false,
            Keys = {
                { 0, 201 },
                { 1, 201 },
                { 2, 201 }
            }
        },
        Back = {
            Enabled = true,
            Active = false,
            Pressed = false,
            Keys = {
                { 0, 177 },
                { 1, 177 },
                { 2, 177 },
                { 0, 199 },
                { 1, 199 },
                { 2, 199 },
                { 0, 200 },
                { 1, 200 },
                { 2, 200 }
            }
        },
        Click = {
            Enabled = true,
            Active = false,
            Pressed = false,
            Keys = {
                { 0, 24 }
            }
        },
        Enabled = {
            Controller = {
                { 0, 2 },
                { 0, 1 },
                { 0, 25 },
                { 0, 24 }
            },
            Keyboard = {
                { 0, 201 },
                { 0, 195 },
                { 0, 196 },
                { 0, 187 },
                { 0, 188 },
                { 0, 189 },
                { 0, 190 },
                { 0, 202 },
                { 0, 217 },
                { 0, 242 },
                { 0, 241 },
                { 0, 239 },
                { 0, 240 },
                { 0, 31 },
                { 0, 30 },
                { 0, 21 },
                { 0, 22 },
                { 0, 23 },
                { 0, 75 },
                { 0, 71 },
                { 0, 72 },
                { 0, 59 },
                { 0, 89 },
                { 0, 9 },
                { 0, 8 },
                { 0, 90 },
                { 0, 76 }
            }
        }
    },
    Audio = {
        Use = "BiteUI",
        BiteUI = {
            UpDown = {
                audioName = "HUD_FREEMODE_SOUNDSET",
                audioRef = "NAV_UP_DOWN"
            },
            LeftRight = {
                audioName = "HUD_FRONTEND_DEFAULT_SOUNDSET",
                audioRef = "NAV_LEFT_RIGHT"
            },
            Select = {
                audioName = "HUD_FRONTEND_DEFAULT_SOUNDSET",
                audioRef = "SELECT"
            },
            Back = {
                audioName = "HUD_FRONTEND_DEFAULT_SOUNDSET",
                audioRef = "BACK"
            },
            Error = {
                audioName = "HUD_FRONTEND_DEFAULT_SOUNDSET",
                audioRef = "ERROR"
            },
            Slider = {
                audioName = "HUD_FRONTEND_DEFAULT_SOUNDSET",
                audioRef = "CONTINUOUS_SLIDER",
            }
        },
        NativeUI = {
            UpDown = {
                audioName = "HUD_FRONTEND_DEFAULT_SOUNDSET",
                audioRef = "NAV_UP_DOWN"
            },
            LeftRight = {
                audioName = "HUD_FRONTEND_DEFAULT_SOUNDSET",
                audioRef = "NAV_LEFT_RIGHT"
            },
            Select = {
                audioName = "HUD_FRONTEND_DEFAULT_SOUNDSET",
                audioRef = "SELECT"
            },
            Back = {
                audioName = "HUD_FRONTEND_DEFAULT_SOUNDSET",
                audioRef = "BACK"
            },
            Error = {
                audioName = "HUD_FRONTEND_DEFAULT_SOUNDSET",
                audioRef = "ERROR"
            },
            Slider = {
                audioName = "HUD_FRONTEND_DEFAULT_SOUNDSET",
                audioRef = "CONTINUOUS_SLIDER",
            }
        }
    },
    Items = {
        Title = {
            Background = { Width = 431, Height = 107 },
            Text = { X = 215, Y = 20, Scale = 1.15 }
        },
        Subtitle = {
            Background = { Width = 431, Height = 37 },
            Text = { X = 8, Y = 3, Scale = 0.35 },
            PreText = { X = 425, Y = 3, Scale = 0.35 }
        },
        Background = { Dictionary = "commonmenu", Texture = "gradient_bgd", Y = 0, Width = 431 },
        Navigation = {
            Rectangle = { Width = 431, Height = 18 },
            Offset = 5,
            Arrows = { Dictionary = "commonmenu", Texture = "shop_arrows_upanddown", X = 190, Y = -6, Width = 50, Height = 50 }
        },
        Description = {
            Bar = { Y = 4, Width = 431, Height = 4 },
            Background = { Dictionary = "commonmenu", Texture = "gradient_bgd", Y = 4, Width = 431, Height = 30 },
            Text = { X = 8, Y = 10, Scale = 0.35 }
        }
    },
    Panels = {
        Grid = {
            Background = { Dictionary = "commonmenu", Texture = "gradient_bgd", Y = 4, Width = 431, Height = 275 },
            Grid = { Dictionary = "pause_menu_pages_char_mom_dad", Texture = "nose_grid", X = 115.5, Y = 47.5, Width = 200, Height = 200 },
            Circle = { Dictionary = "mpinventory", Texture = "in_world_circle", X = 115.5, Y = 47.5, Width = 20, Height = 20 },
            Text = {
                Top = { X = 215.5, Y = 15, Scale = 0.35 },
                Bottom = { X = 215.5, Y = 250, Scale = 0.35 },
                Left = { X = 57.75, Y = 130, Scale = 0.35 },
                Right = { X = 373.25, Y = 130, Scale = 0.35 }
            }
        },
        Percentage = {
            Background = { Dictionary = "commonmenu", Texture = "gradient_bgd", Y = 4, Width = 431, Height = 76 },
            Bar = { X = 9, Y = 50, Width = 413, Height = 10 },
            Text = {
                Left = { X = 25, Y = 15, Scale = 0.35 },
                Middle = { X = 215.5, Y = 15, Scale = 0.35 },
                Right = { X = 398, Y = 15, Scale = 0.35 }
            }
        }
    }
}

function m.SetScaleformParams(scaleform, calls)
    for i = 1, #calls, 1 do
        local call = calls[i]
        BeginScaleformMovieMethod(scaleform, call.name)

        if call.params then
            for j = 1, #call.params, 1 do
                local param = call.params[j]
                local typeParam = type(param)

                if typeParam == "boolean" then
                    ScaleformMovieMethodAddParamBool(param)
                elseif typeParam == "string" then
                    ScaleformMovieMethodAddParamTextureNameString(param)
                elseif typeParam == "number" then
                    typeParam = math.type(param)

                    if typeParam == "integer" then
                        ScaleformMovieMethodAddParamInt(param)
                    elseif typeParam == "float" then
                        ScaleformMovieMethodAddParamFloat(param)
                    end
                end
            end
        end

        if call.cb then
            call.cb()
        end

        EndScaleformMovieMethod()
    end
end

function m.CloseAll()
    if m.CurrentMenu then
        local parent = m.CurrentMenu.Parent

        while parent do
            parent.Index = 1
            parent.Pagination.Minimum = 1
            parent.Pagination.Maximum = parent.Pagination.Total
            parent = parent.Parent
        end

        m.CurrentMenu.Index = 1
        m.CurrentMenu.Pagination.Minimum = 1
        m.CurrentMenu.Pagination.Maximum = m.CurrentMenu.Pagination.Total
        m.CurrentMenu.Open = false
        m.CurrentMenu = nil
    end

    m.Options = 0
    m.ItemOffset = 0
    ResetScriptGfxAlign()
end

function m.Banner()
    if m.CurrentMenu and m.CurrentMenu.Display.Header then
        m.ItemsSafeZone(m.CurrentMenu)

        if m.CurrentMenu.Sprite then
            m.RenderSprite(m.CurrentMenu.Sprite.Dictionary, m.CurrentMenu.Sprite.Texture, m.CurrentMenu.X, m.CurrentMenu.Y, m.Settings.Items.Title.Background.Width + m.CurrentMenu.WidthOffset, m.Settings.Items.Title.Background.Height, nil)
        else
            m.RenderRectangle(m.CurrentMenu.X, m.CurrentMenu.Y, m.Settings.Items.Title.Background.Width + m.CurrentMenu.WidthOffset, m.Settings.Items.Title.Background.Height, m.CurrentMenu.Rectangle.R, m.CurrentMenu.Rectangle.G, m.CurrentMenu.Rectangle.B, m.CurrentMenu.Rectangle.A)
        end

        if m.CurrentMenu.Display.Glare then
            local ScaleformMovie = RequestScaleformMovie("MP_MENU_GLARE")

            while not HasScaleformMovieLoaded(ScaleformMovie) do
                Wait(0)
            end

            local Glarewidth = m.Settings.Items.Title.Background.Width
            local Glareheight = m.Settings.Items.Title.Background.Height
            local GlareX = 0.4486 - ((1920 - GetSafeZoneSize() * 1920) / 1920) + (m.CurrentMenu.X + (1920 - GetSafeZoneSize() * 1920) + m.CurrentMenu.WidthOffset) / 1920
            local GlareY = 0.4950 - ((1080 - GetSafeZoneSize() * 1080) / 1080) + (m.CurrentMenu.Y + (1080 - GetSafeZoneSize() * 1080)) / 1080

            m.SetScaleformParams(ScaleformMovie, {
                { name = "SET_DATA_SLOT", params = { GetGameplayCamRelativeHeading() } }
            })

            DrawScaleformMovie(ScaleformMovie, GlareX, GlareY, Glarewidth / 431, Glareheight / 96.75, 255, 255, 255, 255, 0)
        end

        m.RenderText(m.CurrentMenu.Title, m.CurrentMenu.X + m.Settings.Items.Title.Text.X + (m.CurrentMenu.WidthOffset / 2), m.CurrentMenu.Y + m.Settings.Items.Title.Text.Y, 1, m.Settings.Items.Title.Text.Scale, 255, 255, 255, 255, m.Enums.ALIGNMENT_CENTER)
        m.ItemOffset = m.ItemOffset + m.Settings.Items.Title.Background.Height
    end
end

function m.Subtitle()
    if m.CurrentMenu then
        m.ItemsSafeZone(m.CurrentMenu)

        if m.CurrentMenu.Subtitle ~= "" then
            m.RenderRectangle(m.CurrentMenu.X, m.CurrentMenu.Y + m.ItemOffset, m.Settings.Items.Subtitle.Background.Width + m.CurrentMenu.WidthOffset, m.Settings.Items.Subtitle.Background.Height + m.CurrentMenu.SubtitleHeight, 0, 0, 0, 255)
            m.RenderText(m.CurrentMenu.Subtitle, m.CurrentMenu.X + m.Settings.Items.Subtitle.Text.X, m.CurrentMenu.Y + m.Settings.Items.Subtitle.Text.Y + m.ItemOffset, 0, m.Settings.Items.Subtitle.Text.Scale, 245, 245, 245, 255, nil, false, false, m.Settings.Items.Subtitle.Background.Width + m.CurrentMenu.WidthOffset)

            if m.CurrentMenu.Index > m.CurrentMenu.Options or m.CurrentMenu.Index < 0 then
                m.CurrentMenu.Index = 1
            end

            if m.CurrentMenu.Index > 10 then
                local offset = m.CurrentMenu.Index - m.CurrentMenu.Pagination.Total
                m.CurrentMenu.Pagination.Minimum = 1 + offset
                m.CurrentMenu.Pagination.Maximum = m.CurrentMenu.Pagination.Total + offset
            else
                m.CurrentMenu.Pagination.Minimum = 1
                m.CurrentMenu.Pagination.Maximum = m.CurrentMenu.Pagination.Total
            end

            if m.CurrentMenu.PageCounter then
                m.RenderText(m.CurrentMenu.PageCounter, m.CurrentMenu.X + m.Settings.Items.Subtitle.PreText.X + m.CurrentMenu.WidthOffset, m.CurrentMenu.Y + m.Settings.Items.Subtitle.PreText.Y + m.ItemOffset, 0, m.Settings.Items.Subtitle.PreText.Scale, 245, 245, 245, 255, m.Enums.ALIGNMENT_RIGHT)
            else
                m.RenderText(m.CurrentMenu.PageCounterColour .. m.CurrentMenu.Index .. " / " .. m.CurrentMenu.Options, m.CurrentMenu.X + m.Settings.Items.Subtitle.PreText.X + m.CurrentMenu.WidthOffset, m.CurrentMenu.Y + m.Settings.Items.Subtitle.PreText.Y + m.ItemOffset, 0, m.Settings.Items.Subtitle.PreText.Scale, 245, 245, 245, 255, m.Enums.ALIGNMENT_RIGHT)
            end

            m.ItemOffset = m.ItemOffset + m.Settings.Items.Subtitle.Background.Height
        end
    end
end

function m.Background()
    if m.CurrentMenu and m.CurrentMenu.Display.Background then
        m.ItemsSafeZone(m.CurrentMenu)
        SetScriptGfxDrawOrder(0)
        m.RenderSprite(m.Settings.Items.Background.Dictionary, m.Settings.Items.Background.Texture, m.CurrentMenu.X, m.CurrentMenu.Y + m.Settings.Items.Background.Y + m.CurrentMenu.SubtitleHeight, m.Settings.Items.Background.Width + m.CurrentMenu.WidthOffset, m.ItemOffset, 0, 0, 0, 0, 255)
        SetScriptGfxDrawOrder(1)
    end
end

function m.Description()
    if m.CurrentMenu and m.CurrentMenu.Description then
        m.ItemsSafeZone(m.CurrentMenu)
        m.RenderRectangle(m.CurrentMenu.X, m.CurrentMenu.Y + m.Settings.Items.Description.Bar.Y + m.CurrentMenu.SubtitleHeight + m.ItemOffset, m.Settings.Items.Description.Bar.Width + m.CurrentMenu.WidthOffset, m.Settings.Items.Description.Bar.Height, 0, 0, 0, 255)
        m.RenderSprite(m.Settings.Items.Description.Background.Dictionary, m.Settings.Items.Description.Background.Texture, m.CurrentMenu.X, m.CurrentMenu.Y + m.Settings.Items.Description.Background.Y + m.CurrentMenu.SubtitleHeight + m.ItemOffset, m.Settings.Items.Description.Background.Width + m.CurrentMenu.WidthOffset, m.CurrentMenu.DescriptionHeight, 0, 0, 0, 255)
        m.RenderText(m.CurrentMenu.Description, m.CurrentMenu.X + m.Settings.Items.Description.Text.X, m.CurrentMenu.Y + m.Settings.Items.Description.Text.Y + m.CurrentMenu.SubtitleHeight + m.ItemOffset, 0, m.Settings.Items.Description.Text.Scale, 255, 255, 255, 255, nil, false, false, m.Settings.Items.Description.Background.Width + m.CurrentMenu.WidthOffset - 8.0)
        m.ItemOffset = m.ItemOffset + m.CurrentMenu.DescriptionHeight + m.Settings.Items.Description.Bar.Y
    end
end

local MENU_GRACE <const> = 150
local lastRenderAt = -MENU_GRACE

function m.IsMenuOpen()
    return (GetGameTimer() - lastRenderAt) < MENU_GRACE
end

function m.Render()
    if not m.CurrentMenu then
        return
    end

    lastRenderAt = GetGameTimer()

    if m.CurrentMenu.Safezone then
        ResetScriptGfxAlign()
    end

    if m.CurrentMenu.Display.InstructionalButton then
        local menu <const> = m.CurrentMenu

        if not menu.InitScaleform or (menu.Adjustable == true) ~= (menu.ShownAdjustable == true) then
            menu:UpdateInstructionalButtons(true)
            menu.InitScaleform = true
        end

        menu.Adjustable = false

        menu.Instructional:Visible(true)
        menu.Instructional:Draw()
    end

    m.CurrentMenu.Options = m.Options
    m.CurrentMenu.SafeZoneSize = nil
    m.Controls()
    m.Options = 0
    m.StatisticPanelCount = 0
    m.ItemOffset = 0

    if m.NextMenu then
        m.NextMenu:Visible(true, true)
        m.CurrentMenu.Controls.Select.Active = false
        m.NextMenu = nil
        m.LastControl = false
    end
end

function m.ItemsDescription(CurrentMenu, Description, Selected)
    local SettingsDescription = m.Settings.Items.Description
    if Description == nil then
        Description = ""
    end

    if Selected and CurrentMenu.Description ~= Description then
        if Description ~= "" then
            CurrentMenu.Description = Description
            local DescriptionLineCount = m.GetLineCount(CurrentMenu.Description, CurrentMenu.X + SettingsDescription.Text.X, CurrentMenu.Y + SettingsDescription.Text.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, 0, SettingsDescription.Text.Scale, 255, 255, 255, 255, nil, false, false, SettingsDescription.Background.Width + (CurrentMenu.WidthOffset - 5.0))

            if DescriptionLineCount > 1 then
                CurrentMenu.DescriptionHeight = SettingsDescription.Background.Height * DescriptionLineCount
            else
                CurrentMenu.DescriptionHeight = SettingsDescription.Background.Height + 7
            end
        else
            CurrentMenu.Description = nil
            CurrentMenu.DescriptionHeight = SettingsDescription.Background.Height
        end
    end
end

function m.ItemsMouseBounds(CurrentMenu, Selected, Option, SettingsButton)
    local Hovered = m.IsMouseInBounds(CurrentMenu.X + CurrentMenu.SafeZoneSize.X, CurrentMenu.Y + SettingsButton.Rectangle.Y + CurrentMenu.SafeZoneSize.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, SettingsButton.Rectangle.Width + CurrentMenu.WidthOffset, SettingsButton.Rectangle.Height)

    if Hovered and not Selected then
        m.RenderRectangle(CurrentMenu.X, CurrentMenu.Y + SettingsButton.Rectangle.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, SettingsButton.Rectangle.Width + CurrentMenu.WidthOffset, SettingsButton.Rectangle.Height, 255, 255, 255, 20)

        if CurrentMenu.Controls.Click.Active then
            CurrentMenu.Index = Option
            local Audio = m.Settings.Audio
            m.PlaySound(Audio[Audio.Use].Error.audioName, Audio[Audio.Use].Error.audioRef)
        end
    end

    return Hovered
end

function m.ItemsSafeZone(CurrentMenu)
    if not CurrentMenu.SafeZoneSize then
        CurrentMenu.SafeZoneSize = { X = 0, Y = 0 }

        if CurrentMenu.Safezone then
            CurrentMenu.SafeZoneSize = m.GetSafeZoneBounds()
            SetScriptGfxAlign(string.byte('L'), string.byte('T'))
            SetScriptGfxAlignParams(0, 0, 0, 0)
        end
    end
end

function m.CurrentIsEqualTo(Current, To, Style, DefaultStyle)
    if Current == To then
        return Style
    end

    return DefaultStyle or {}
end

function m.Draw(items, panels)
    m.Banner()
    m.Subtitle()

    if items then
        items()
    end

    m.Background()
    m.Navigation()
    m.Description()

    if panels then
        panels()
    end

    m.Render()
end

function m.SetStyleAudio(StyleAudio)
    m.Settings.Audio.Use = StyleAudio or "BiteUI"
end

function m.GetStyleAudio()
    return m.Settings.Audio.Use or "BiteUI"
end