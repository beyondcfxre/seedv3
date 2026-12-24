--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('events')

m.Action = {
    PLAYER_CONNECT    = 'player.connect',
    PLAYER_DISCONNECT = 'player.disconnect',
    PLAYER_SESSION    = 'player.session',
    PLAYER_DEATH      = 'player.death',
    PLAYER_CRASH      = 'player.crash',

    CHARACTER_CREATE  = 'character.create',
    CHARACTER_DELETE  = 'character.delete',

    ECONOMY_MONEY     = 'economy.money',
    ECONOMY_ITEM      = 'economy.item',
    ECONOMY_DROP      = 'economy.drop',
    ECONOMY_PICKUP    = 'economy.pickup',

    STAFF_COMMAND     = 'staff.command',
    STAFF_SANCTION    = 'staff.sanction',
    STAFF_REPORT      = 'staff.report',
    STAFF_SCREENSHOT  = 'staff.screenshot',

    ANTICHEAT         = 'anticheat.detection',

    WORLD_DWELL       = 'world.dwell',
    WORLD_ACTION      = 'world.action',

    ORGANIZATION_JOIN = 'organization.join',
    JOB_JOIN          = 'job.join',

    HEIST_COMPLETE    = 'heist.complete',
    DRUG_SELL         = 'drug.sell',
    FOOD_CONSUME      = 'food.consume',
    EMS_REVIVE        = 'ems.revive',

    UNKNOWN           = 'unknown.event'
}

m.Category = {
    ANALYSE             = 'analyse',
    ANTICHEAT           = 'anticheat',
    AUCTION_HOUSES      = 'auction',
    BAN                 = 'ban',
    BILLING             = 'billing',
    CASE                = 'case',
    CASINO_TRANSACTIONS = 'casino',
    CONNECT             = 'connect',
    DEFAULT             = 'default',
    DISCONNECT          = 'disconnect',
    DROP                = 'drop',
    JUTSUS_EDITOR       = 'jutsus',
    NARRATION_COMMAND   = 'narration',
    PLAYER_DEATH        = 'death',
    REALESTATE          = 'realestate',
    SCREENSHOT          = 'screenshot',
    SHOP_EXTERNAL       = 'shop',
    SOCIETY             = 'society',
    STAFF_COMMAND       = 'staff',
    TRANSACTION         = 'transaction',
    WARN                = 'warn',
    WEB_SHOP            = 'webshop'
}

local CATEGORY_BY_ACTION <const> = {
    [m.Action.PLAYER_CONNECT]    = m.Category.CONNECT,
    [m.Action.PLAYER_DISCONNECT] = m.Category.DISCONNECT,
    [m.Action.PLAYER_SESSION]    = m.Category.DISCONNECT,
    [m.Action.PLAYER_DEATH]      = m.Category.PLAYER_DEATH,
    [m.Action.PLAYER_CRASH]      = m.Category.DISCONNECT,

    [m.Action.CHARACTER_CREATE]  = m.Category.DEFAULT,
    [m.Action.CHARACTER_DELETE]  = m.Category.DEFAULT,

    [m.Action.ECONOMY_MONEY]     = m.Category.TRANSACTION,
    [m.Action.ECONOMY_ITEM]      = m.Category.TRANSACTION,
    [m.Action.ECONOMY_DROP]      = m.Category.DROP,
    [m.Action.ECONOMY_PICKUP]    = m.Category.DROP,

    [m.Action.STAFF_COMMAND]     = m.Category.STAFF_COMMAND,
    [m.Action.STAFF_SANCTION]    = m.Category.BAN,
    [m.Action.STAFF_REPORT]      = m.Category.STAFF_COMMAND,
    [m.Action.STAFF_SCREENSHOT]  = m.Category.SCREENSHOT,

    [m.Action.ANTICHEAT]         = m.Category.ANTICHEAT,

    [m.Action.WORLD_DWELL]       = m.Category.DEFAULT,
    [m.Action.WORLD_ACTION]      = m.Category.DEFAULT,

    [m.Action.ORGANIZATION_JOIN] = m.Category.SOCIETY,
    [m.Action.JOB_JOIN]          = m.Category.SOCIETY,

    [m.Action.HEIST_COMPLETE]    = m.Category.DEFAULT,
    [m.Action.DRUG_SELL]         = m.Category.DEFAULT,
    [m.Action.FOOD_CONSUME]      = m.Category.DEFAULT,
    [m.Action.EMS_REVIVE]        = m.Category.DEFAULT,

    [m.Action.UNKNOWN]           = m.Category.DEFAULT
}

function m.CategoryOfAction(action)
    return CATEGORY_BY_ACTION[action] or m.Category.DEFAULT
end

function m.IsAction(action)
    return CATEGORY_BY_ACTION[action] ~= nil
end

do
    local known = {}

    for _, category in pairs(m.Category) do
        known[category] = true
    end

    function m.IsCategory(category)
        return known[category] == true
    end
end

m.Flow = {
    NEUTRAL  = 'neutral',
    FAUCET   = 'faucet',
    SINK     = 'sink',
    TRANSFER = 'transfer'
}

m.FlowName = {
    [0] = m.Flow.NEUTRAL,
    [1] = m.Flow.FAUCET,
    [2] = m.Flow.SINK,
    [3] = m.Flow.TRANSFER
}

m.AnalyseId = {
    'player_connection',
    'player_disconnection',
    'cash_created',
    'cash_add',
    'cash_remove',
    'cash_transfer',
    'item_add',
    'item_remove',
    'item_transfer',
    'item_dropped',
    'item_pickup',
    'banking_transaction_deposit',
    'banking_transaction_withdraw',
    'banking_transaction_transfer'
}

do
    local known = {}

    for i = 1, #m.AnalyseId do
        known[m.AnalyseId[i]] = true
    end

    function m.IsAnalyseId(id)
        return known[id] == true
    end
end

m.Level = {
    DEBUG = 'debug',
    INFO  = 'info',
    WARN  = 'warn',
    ERROR = 'error'
}
