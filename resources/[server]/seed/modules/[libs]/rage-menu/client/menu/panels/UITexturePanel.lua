--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('rage-menu')

local Texture = {
    Background = { Dictionary = "commonmenu", Texture = "gradient_bgd", Y = 0.0, Width = 431.0, Height = 200.0 }
}

function m.TexturePanel(Txd, Txn, Height)
    local CurrentMenu = m.CurrentMenu
    if not CurrentMenu then return end

    local CustomHeight = Height or Texture.Background.Height
    m.RenderSprite(Texture.Background.Dictionary, Texture.Background.Texture, CurrentMenu.X, CurrentMenu.Y + Texture.Background.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, Texture.Background.Width + CurrentMenu.WidthOffset, CustomHeight)
    m.RenderSprite(Txd, Txn, CurrentMenu.X , CurrentMenu.Y + Texture.Background.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, Texture.Background.Width + CurrentMenu.WidthOffset, CustomHeight)
    m.ItemOffset = m.ItemOffset + CustomHeight + Texture.Background.Y
end