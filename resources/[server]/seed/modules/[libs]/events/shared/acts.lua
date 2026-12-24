--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('events')

local ACTION_BY_ACT <const> = {
    ['anticheat.detection'  ] = 'anticheat.detection',
    ['auction.item'         ] = 'economy.item',
    ['auction.money'        ] = 'economy.money',
    ['ban.sanction'         ] = 'staff.sanction',
    ['billing.money'        ] = 'economy.money',
    ['casino.money'         ] = 'economy.money',
    ['connect.connect'      ] = 'player.connect',
    ['death.death'          ] = 'player.death',
    ['default.drug.sell'    ] = 'drug.sell',
    ['default.ems.revive'   ] = 'ems.revive',
    ['default.food.consume' ] = 'food.consume',
    ['default.heist.done'   ] = 'heist.complete',
    ['disconnect.disconnect'] = 'player.disconnect',
    ['drop.drop'            ] = 'economy.drop',
    ['drop.pickup'          ] = 'economy.pickup',
    ['realestate.command'   ] = 'staff.command',
    ['screenshot.screenshot'] = 'staff.screenshot',
    ['shop.item'            ] = 'economy.item',
    ['shop.money'           ] = 'economy.money',
    ['society.item'         ] = 'economy.item',
    ['society.job.join'     ] = 'job.join',
    ['society.money'        ] = 'economy.money',
    ['society.org.join'     ] = 'organization.join',
    ['staff.airdrop'        ] = 'staff.command',
    ['staff.command'        ] = 'staff.command',
    ['staff.delete'         ] = 'character.delete',
    ['staff.item'           ] = 'economy.item',
    ['staff.item.delete'    ] = 'economy.item',
    ['staff.item.give'      ] = 'economy.item',
    ['staff.kick'           ] = 'staff.sanction',
    ['staff.money'          ] = 'economy.money',
    ['staff.permission'     ] = 'staff.command',
    ['staff.report.rejected'] = 'staff.report',
    ['staff.report.taken'   ] = 'staff.report',
    ['staff.sanction'       ] = 'staff.sanction',
    ['transaction.item'     ] = 'economy.item',
    ['transaction.money'    ] = 'economy.money',
    ['warn.sanction'        ] = 'staff.sanction',
    ['webshop.item'         ] = 'economy.item'
}

function m.ActionOfAct(act)
    return ACTION_BY_ACT[act] or m.Action.WORLD_ACTION
end

function m.IsAct(act)
    local category = act:match('^([^.]+)%.')
    return category ~= nil and m.IsCategory(category)
end
