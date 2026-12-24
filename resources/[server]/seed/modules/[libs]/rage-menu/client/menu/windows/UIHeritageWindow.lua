--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('rage-menu')

local Heritage = {
    Background = {
        Dictionary = "pause_menu_pages_char_mom_dad",
        Texture = "mumdadbg",
        Width = 431,
        Height = 228
    },
    Mum = { Dictionary = "char_creator_portraits", X = 25, Width = 228, Height = 228 },
    Dad = { Dictionary = "char_creator_portraits", X = 195, Width = 228, Height = 228 }
}

function m.HeritageWindow(txnMum, txnDad)
    local CurrentMenu = m.CurrentMenu
    if not CurrentMenu then return end

    m.RenderSprite(Heritage.Background.Dictionary, Heritage.Background.Texture, CurrentMenu.X, CurrentMenu.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, Heritage.Background.Width + (CurrentMenu.WidthOffset / 1), Heritage.Background.Height)
    m.RenderSprite(Heritage.Mum.Dictionary, txnMum, CurrentMenu.X + Heritage.Mum.X + (CurrentMenu.WidthOffset / 2), CurrentMenu.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, Heritage.Mum.Width, Heritage.Mum.Height)
    m.RenderSprite(Heritage.Dad.Dictionary, txnDad, CurrentMenu.X + Heritage.Dad.X + (CurrentMenu.WidthOffset / 2), CurrentMenu.Y + CurrentMenu.SubtitleHeight + m.ItemOffset, Heritage.Dad.Width, Heritage.Dad.Height)

    m.ItemOffset = m.ItemOffset + Heritage.Background.Height
end