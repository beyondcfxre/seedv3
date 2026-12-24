--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('clothes-shops-gta5')

local worldEditorMod = Modules.Get('world-editor')

local npcsMod = Modules.Get('npcs')

local FEAR_ANIM <const> = { dict = 'missheist_agency2ahands_up', name = 'handsup_anxious', flag = 1 }

local PublicClothesShop = m.PublicClothesShop

function PublicClothesShop.New(baseNode, npc, coords, radius, brand, blip, forceRadius)
    local self = PublicClothesShop:Adopt(baseNode)
    self.npc = npc
    self.coords = coords
    self.radius = radius
    self.brand = brand
    self.blip = blip
    self.forceRadius = forceRadius

    self:Spawn()

    return self
end

function PublicClothesShop:RefreshBlip()
    local blip = self.blip and self.blip.blip
    local shopBrandInfo = m.GetShopBrandInfo(self.brand)

    if blip and shopBrandInfo and shopBrandInfo.blipInfo then
        blip:SetDetails(
            shopBrandInfo.blipInfo.title,
            shopBrandInfo.blipInfo.dict,
            shopBrandInfo.blipInfo.tex,
            shopBrandInfo.blipInfo.content
        )

        blip.Details.rating = shopBrandInfo.blipInfo.rating
    end
end

function PublicClothesShop:Spawn()
    self:RefreshBlip()
    self:UpdateFear()

    self.npc:on('streamedIn', function(pedHandle)
        if not self.scared then
            TaskStartScenarioInPlace(pedHandle, GAME.GetRandomStaticPedScenario(), -1, false)
        end
    end)
end

function PublicClothesShop:UpdateFear()
    local scared <const> = m.IsShopScared(self)
    if scared == (self.scared == true) then
        return
    end

    self.scared = scared
    local npc <const> = self.npc
    
    if scared then
        self.calmAnimation = npc.animation
        npc.animation = FEAR_ANIM
    else
        npc.animation = self.calmAnimation
        self.calmAnimation = nil
    end

    if not npc.pedHandle then
        return
    end

    npc:ClearTasks(true)
    npc:PlayAnimation()

    if scared then
        npc:PlaySpeech('SHOP_SCARED_START', 'SPEECH_PARAMS_FORCE')
    else
        TaskStartScenarioInPlace(npc.pedHandle, GAME.GetRandomStaticPedScenario(), -1, false)
    end
end

function PublicClothesShop:CanInteract()
    return CPlayer.IsPedFreemode() and not m.IsBrandBlocked(self.brand) and m.CanInteractWithBrand(self.brand)
end

worldEditorMod.RegisterInteriorEntry({
    nodeType = 'clothes-shops',
    label = function()
        return i18n('clothes_shop_change_clothes')
    end,
    canUse = function(shop)
        return shop:CanInteract()
    end,
    isBusy = function()
        return m.IsShopBusy()
    end,
    onSelect = function(shop)
        m.OpenShop(shop)
    end,
    extras = {
        {
            label = function()
                return i18n('clothes_shop_outfits')
            end,
            control = 'context_secondary',
            onSelect = function(shop)
                m.OpenShop(shop, true)
            end
        }
    }
})

m:On('settingsChanged', function(changed)
    if not worldEditorMod.HasSettingChanged(changed, 'ShopBrandsInfo') then
        return
    end

    local manager = worldEditorMod.GetNodeManager('clothes-shops')
    if not manager then
        return
    end

    for _, shop in pairs(manager:GetAllNodes()) do
        shop:RefreshBlip()
    end
end)

function PublicClothesShop.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local npc = npcsMod.WorldNpc.FromClientData(clData.npc)
    local coords = vector3(clData.coords.x, clData.coords.y, clData.coords.z)
    local blip = clData.blip and worldEditorMod.WorldBlip.FromClientData(clData.blip) or nil

    return PublicClothesShop.New(baseNode, npc, coords, clData.radius, clData.brand, blip, clData.forceRadius)
end
