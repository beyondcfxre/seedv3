--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if (Modules.Get('illegal-core-gta5') or {}).CrewsMode ~= 'organization' then
    return
end

local m = iAm('illegal-core-gta5')

local clothesShopsMod = Modules.Get('clothes-shops-gta5')

local PublicBlackmarketShop = m.PublicBlackmarketShop

function PublicBlackmarketShop.New(clothesShopNode, crew)
    local self = PublicBlackmarketShop:Adopt(clothesShopNode)
    self.crew = crew
    return self
end

function PublicBlackmarketShop.FromClientData(clData)
    local clothesShopNode = clothesShopsMod.PublicClothesShop.FromClientData(clData)
    return PublicBlackmarketShop.New(clothesShopNode, clData.crew)
end

function PublicBlackmarketShop:CanInteract()
    return CPlayer.IsCharacterInSociety(self.crew)
end

local worldEditorMod = Modules.Get("world-editor")

worldEditorMod.RegisterInteriorEntry({
    nodeType = "blackmarket-shops",
    label = function()
        return i18n("clothes_shop_change_clothes")
    end,
    canUse = function(shop)
        return shop:CanInteract()
    end,
    isBusy = function()
        return clothesShopsMod.IsShopBusy()
    end,
    onSelect = function(shop)
        clothesShopsMod.OpenShop(shop)
    end,
    extras = {
        {
            label = function()
                return i18n("clothes_shop_outfits")
            end,
            control = 'context_secondary',
            onSelect = function(shop)
                clothesShopsMod.OpenShop(shop, true)
            end
        }
    }
})

m.PublicBlackmarketShop = PublicBlackmarketShop