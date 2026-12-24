--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('printer-gta5')

if not m then
    return
end

local CFG = m:CFG() or {}
local MAX_PRINTS <const> = CFG.MaxPrintsAtOnce or 10
local MAX_URL_LENGTH <const> = 512
local PRINT_COOLDOWN <const> = 1500

local lastPrint = {}

local function ensureItems()
    if not SEED.GetItem('printer_paper') then
        SEED.RegisterItem('printer_paper', CFG.ItemLabels and CFG.ItemLabels.printer_paper or 'Papier à imprimer', {
            category = 'material',
            icon = 'printer_paper',
            weight = 0.01,
            description = 'Une feuille vierge pour l\'imprimante.',
        })
    end

    if not SEED.GetItem('printed_paper') then
        SEED.RegisterItem('printed_paper', CFG.ItemLabels and CFG.ItemLabels.printed_paper or 'Papier imprimé', {
            category = 'documents',
            icon = 'printed_paper',
            weight = 0.01,
            isUnique = true,
            description = 'Une feuille imprimée, à lire ou à placarder.',
        })
    end

    local printed = SEED.GetItem('printed_paper')

    if printed and not printed.hasPrinterAction then
        printed.hasPrinterAction = true

        printed:Action('read_paper', i18n('printer_read'), { icon = 'newspaper' }, function(player, record)
            local extra = record.extra or {}

            m:EmitClient('openPaper', player.source, extra.url, extra.text)
        end)
    end

    return true
end

local function validateUrl(url)
    if type(url) ~= 'string' then
        return nil
    end

    url = Utils.String.Trim(url)

    if #url < 8 or #url > MAX_URL_LENGTH or url:sub(1, 8) ~= 'https://' then
        return nil
    end

    if url:find('[%s%c<>]') then
        return nil
    end

    return url
end

local function countItem(player, name)
    local inventory = Modules.Get('inventory')

    if inventory and inventory.GetItemCount then
        local inventoryId = player:GetSession('characterInventoryId')

        if not inventoryId then
            local character = player:GetCharacter()
            inventoryId = character and (character.inventoryId or character.id) or nil
        end

        if inventoryId then
            local count = inventory.GetItemCount(inventoryId, name)

            if count then
                return count
            end
        end
    end

    return player:GetItemCount(name)
end

local function removeItem(player, name, amount)
    local inventory = Modules.Get('inventory')

    if inventory and inventory.RemoveItemFromCharacter then
        return inventory.RemoveItemFromCharacter(player, name, amount) == true
    end

    return player:RemoveItem(name, amount)
end

local function givePaper(player, amount, extra)
    local inventory = Modules.Get('inventory')

    if inventory and inventory.AddItemToCharacter then
        for _ = 1, amount do
            if not inventory.AddItemToCharacter(player, 'printed_paper', 1, extra) then
                return false
            end
        end

        return true
    end

    return player:AddItem('printed_paper', amount, extra) ~= nil
end

m:OnNet('printImage', function(playerId, url, amount)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:GetCharacter() then
        return
    end

    local now = GetGameTimer()

    if lastPrint[playerId] and now - lastPrint[playerId] < PRINT_COOLDOWN then
        return
    end

    lastPrint[playerId] = now

    local cleanUrl = validateUrl(url)
    local sheets = Utils.ValidateInteger(amount, 1, MAX_PRINTS)

    if not cleanUrl or not sheets then
        player:Notify(i18n('invalid_input'))
        return
    end

    if countItem(player, 'printer_paper') < sheets then
        player:Notify(i18n('items_not_enough_papers'))
        return
    end

    if not removeItem(player, 'printer_paper', sheets) then
        player:Notify(i18n('generic_error'))
        return
    end

    if not givePaper(player, sheets, { url = cleanUrl }) then
        local inventory = Modules.Get('inventory')

        if inventory and inventory.AddItemToCharacter then
            inventory.AddItemToCharacter(player, 'printer_paper', sheets)
        else
            player:AddItem('printer_paper', sheets)
        end

        player:Notify(i18n('inventory_full'))
        return
    end

    player:Notify(i18n('printer_printed'))

    local logs = Modules.Get('logs')
    if logs then
        logs.Write('rp.printer', '${actor} a imprimé ${count} feuille(s) (${url})', {
            actor = player,
            count = sheets,
            url = cleanUrl,
        })
    end
end)

AddEventHandler('playerDropped', function()
    lastPrint[source] = nil
end)

m:OnStart(function()
    ensureItems()
end)

SEED.On('itemRegistered', function(item)
    if item.name == 'printed_paper' or item.name == 'printer_paper' then
        ensureItems()
    end
end)
