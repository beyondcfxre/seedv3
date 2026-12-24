--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('statistics')

m.EventKind = {
    MONEY     = 1,
    ITEM      = 2,
    SESSION   = 3,
    KILL      = 4,
    DWELL     = 5,
    LIFECYCLE = 6,
    ACTION    = 7
}

m.EventKindName = {
    [1] = 'money',
    [2] = 'item',
    [3] = 'session',
    [4] = 'kill',
    [5] = 'dwell',
    [6] = 'lifecycle',
    [7] = 'action'
}

m.Flow = {
    NEUTRAL  = 0,
    FAUCET   = 1,
    SINK     = 2,
    TRANSFER = 3
}

m.FlowName = {
    [0] = 'neutral',
    [1] = 'faucet',
    [2] = 'sink',
    [3] = 'transfer'
}

m.FlowByName = {
    NEUTRAL  = m.Flow.NEUTRAL,
    FAUCET   = m.Flow.FAUCET,
    SINK     = m.Flow.SINK,
    TRANSFER = m.Flow.TRANSFER
}

m.Granularity = {
    HOUR = 'h',
    DAY  = 'd'
}

m.GranularitySeconds = {
    h = 3600,
    d = 86400
}

m.OwnerType = {
    CHARACTER = 'CHARACTER',
    SOCIETY   = 'SOCIETY',
    VEHICLE   = 'OWNEDVEHICLE',
    PROPERTY  = 'PROPERTY',
    BANK      = 'BANK',
    WORLD     = 'WORLD'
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
    local byName = {}
    local hashes = {}

    for i = 1, #m.AnalyseId do
        local name = m.AnalyseId[i]
        byName[name] = true
        hashes[name] = ujoaat(name)
    end

    m.IsAnalyseId = function(name)
        return byName[name] == true
    end

    m.AnalyseHash = function(name)
        return hashes[name]
    end
end

function m.BucketTimestamp(timestamp, granularity)
    local size = m.GranularitySeconds[granularity]
    if not size then
        return math.floor(timestamp)
    end

    return math.floor(timestamp / size) * size
end
