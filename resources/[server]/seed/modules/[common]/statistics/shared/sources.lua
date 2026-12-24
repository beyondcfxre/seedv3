--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('statistics')

local register = m.RegisterSource

local INFERRED_DOMAINS <const> = {
    { 'economy', 'Uncategorised economy' },
    { 'inventory', 'Uncategorised inventory' },
    { 'banking-gta5', 'Uncategorised banking' },
    { 'farming', 'Uncategorised farming' },
    { 'drugs-gta5', 'Uncategorised drugs' },
    { 'drugs-selling-gta5', 'Uncategorised drug sales' },
    { 'jobsbuilder', 'Uncategorised jobs' },
    { 'temp-jobs-gta5', 'Uncategorised temp jobs' },
    { 'shop', 'Uncategorised shop' },
    { 'admin', 'Uncategorised staff action' },
    { 'casino-gta5', 'Uncategorised casino' },
    { 'heists-handler-gta5', 'Uncategorised heists' },
    { 'illegal-core-gta5', 'Uncategorised illegal' },
    { 'properties-gta5', 'Uncategorised properties' },
    { 'vehicle', 'Uncategorised vehicles' },
    { 'unknown', 'Unattributed' }
}

for i = 1, #INFERRED_DOMAINS do
    local domain, label = INFERRED_DOMAINS[i][1], INFERRED_DOMAINS[i][2]

    register(domain .. m.WildcardSuffix, {
        flow = 'NEUTRAL',
        domain = domain,
        label = label
    })
end

register('jobs:paycheck.society', {
    flow = 'TRANSFER',
    domain = 'jobs',
    label = 'Salary paid by a society',
    analyse = { 'cash_add' }
})

register('jobs:paycheck.server', {
    flow = 'FAUCET',
    domain = 'jobs',
    label = 'Salary minted by the server',
    analyse = { 'cash_created' }
})

register('jobs:society.sale', {
    flow = 'TRANSFER',
    domain = 'jobs',
    label = 'Sale credited to a society',
    analyse = { 'cash_add' }
})

register('jobs:firefighter.intervention', {
    flow = 'FAUCET',
    domain = 'jobs',
    label = 'Fire intervention paid to the firefighters society',
    analyse = { 'cash_created' }
})

register('delivery:order', {
    flow = 'TRANSFER',
    domain = 'jobs',
    label = 'Delivery order paid'
})

register('delivery:refund', {
    flow = 'TRANSFER',
    domain = 'jobs',
    label = 'Delivery order refunded'
})

register('delivery:reward', {
    flow = 'TRANSFER',
    domain = 'jobs',
    label = 'Share of a delivery paid to the driver',
    analyse = { 'cash_add' }
})

register('jobs:chest.withdraw', {
    flow = 'TRANSFER',
    domain = 'jobs',
    label = 'Withdrawal from a society chest',
    analyse = { 'item_add' },
    analyseCurrency = { 'cash_add' }
})

register('jobs:chest.deposit', {
    flow = 'TRANSFER',
    domain = 'jobs',
    label = 'Deposit into a society chest',
    analyse = { 'item_remove' },
    analyseCurrency = { 'cash_remove' }
})

register('jobs:moneywash', {
    flow = 'FAUCET',
    domain = 'jobs',
    label = 'Laundered money credited to a job account',
    analyse = { 'cash_created' }
})

register('bank:deposit', {
    flow = 'TRANSFER',
    domain = 'bank',
    label = 'Cash deposited to a bank account',
    analyse = { 'banking_transaction_deposit' }
})

register('bank:withdraw', {
    flow = 'TRANSFER',
    domain = 'bank',
    label = 'Cash withdrawn from a bank account',
    analyse = { 'banking_transaction_withdraw' }
})

register('bank:transfer', {
    flow = 'TRANSFER',
    domain = 'bank',
    label = 'Bank to bank transfer',
    analyse = { 'banking_transaction_transfer' }
})

register('bank:purchase', {
    flow = 'SINK',
    domain = 'bank',
    label = 'Card purchase'
})

register('phone:transfer.in', {
    flow = 'TRANSFER',
    domain = 'bank',
    label = 'Received by phone transfer',
    analyse = { 'cash_transfer' }
})

register('phone:transfer.out', {
    flow = 'TRANSFER',
    domain = 'bank',
    label = 'Sent by phone transfer',
    analyse = { 'cash_transfer' }
})

register('phone:transfer.refund', {
    flow = 'TRANSFER',
    domain = 'bank',
    label = 'Refunded phone transfer'
})

register('phone:appstore.purchase', {
    flow = 'SINK',
    domain = 'bank',
    label = 'Phone app purchase'
})

register('phone:birdy.promote', {
    flow = 'SINK',
    domain = 'bank',
    label = 'Birdy post promotion'
})

register('phone:marketplace.post', {
    flow = 'SINK',
    domain = 'bank',
    label = 'Marketplace posting fee'
})

register('phone:pages.post', {
    flow = 'SINK',
    domain = 'bank',
    label = 'Yellow Pages posting fee'
})

register('bank:tax', {
    flow = 'SINK',
    domain = 'bank',
    label = 'Tax collected'
})

register('bank:fine', {
    flow = 'TRANSFER',
    domain = 'bank',
    label = 'Fine paid'
})

register('speedcam:fine', {
    flow = 'SINK',
    domain = 'speeding',
    label = 'Speeding fine paid'
})

register('payment:cash', {
    flow = 'SINK',
    domain = 'economy',
    label = 'Paid with cash (untagged)'
})

register('payment:card', {
    flow = 'SINK',
    domain = 'economy',
    label = 'Paid with a credit card (untagged)'
})

register('payment:society', {
    flow = 'SINK',
    domain = 'economy',
    label = 'Paid from a society account (untagged)'
})

register('shop:purchase', {
    flow = 'SINK',
    domain = 'shop',
    label = 'Bought from an NPC shop',
    analyse = { 'cash_remove' }
})

register('shop:sale', {
    flow = 'FAUCET',
    domain = 'shop',
    label = 'Sold to an NPC shop',
    analyse = { 'cash_created' }
})

register('shop:tokens.grant', {
    flow = 'FAUCET',
    domain = 'shop',
    label = 'Store package delivered'
})

register('shop:groceries', {
    flow = 'SINK',
    domain = 'shop',
    label = 'Bought at a grocery store'
})

register('shop:armory', {
    flow = 'SINK',
    domain = 'shop',
    label = 'Bought at an armoury'
})

register('shop:clothing', {
    flow = 'SINK',
    domain = 'clothing',
    label = 'Bought at a clothing store'
})

register('shop:barber', {
    flow = 'SINK',
    domain = 'shop',
    label = 'Paid at a barber'
})

register('shop:tattoo', {
    flow = 'SINK',
    domain = 'shop',
    label = 'Paid at a tattoo parlour'
})

register('shop:fuel', {
    flow = 'SINK',
    domain = 'shop',
    label = 'Fuel bought at a station'
})

register('shop:mystery-case', {
    flow = 'SINK',
    domain = 'shop',
    label = 'Mystery case bought'
})

register('shop:vending', {
    flow = 'SINK',
    domain = 'shop',
    label = 'Bought from a vending machine'
})

register('shop:pets', {
    flow = 'SINK',
    domain = 'shop',
    label = 'Pet bought'
})

register('shop:makeup', {
    flow = 'SINK',
    domain = 'shop',
    label = 'Paid at a makeup artist'
})

register('shop:surgeon', {
    flow = 'SINK',
    domain = 'shop',
    label = 'Paid for cosmetic surgery'
})

register('garage:repair', {
    flow = 'SINK',
    domain = 'vehicles',
    label = 'Vehicle repaired at a garage'
})

register('garage:pound', {
    flow = 'SINK',
    domain = 'vehicles',
    label = 'Vehicle released from the pound'
})

register('garage:carwash', {
    flow = 'SINK',
    domain = 'vehicles',
    label = 'Vehicle washed'
})

register('garage:rental', {
    flow = 'SINK',
    domain = 'vehicles',
    label = 'Vehicle rented'
})

register('garage:locksmith', {
    flow = 'SINK',
    domain = 'vehicles',
    label = 'Vehicle keys or locks replaced'
})

register('school:driving', {
    flow = 'SINK',
    domain = 'activities',
    label = 'Driving licence paid'
})

register('transport:bus', {
    flow = 'SINK',
    domain = 'activities',
    label = 'Bus ticket'
})

register('transport:travel', {
    flow = 'SINK',
    domain = 'activities',
    label = 'Long distance travel'
})

register('activity:arcade', {
    flow = 'SINK',
    domain = 'activities',
    label = 'Arcade tickets bought'
})

register('service:veterinary', {
    flow = 'SINK',
    domain = 'activities',
    label = 'Veterinary care'
})

register('jobs:government.fee', {
    flow = 'SINK',
    domain = 'jobs',
    label = 'Government paperwork fee'
})

register('bank:fee.account', {
    flow = 'SINK',
    domain = 'bank',
    label = 'Bank account fee'
})

register('bill:paid', {
    flow = 'TRANSFER',
    domain = 'bank',
    label = 'Bill paid to a society'
})

register('farming:harvest', {
    flow = 'FAUCET',
    domain = 'farming',
    label = 'Harvested from a farm zone',
    analyse = { 'item_add' }
})

register('farming:process', {
    flow = 'TRANSFER',
    domain = 'farming',
    label = 'Processed at a farm zone'
})

register('farming:sell', {
    flow = 'FAUCET',
    domain = 'farming',
    label = 'Sold at a farm zone',
    analyse = { 'cash_created' }
})

register('farming:society.cut', {
    flow = 'FAUCET',
    domain = 'farming',
    label = 'Society cut of a farm sale',
    analyse = { 'cash_created' }
})

register('drugs:plant.seed', {
    flow = 'SINK',
    domain = 'drugs',
    label = 'Seed planted',
    analyse = { 'item_remove' }
})

register('drugs:plant.harvest', {
    flow = 'FAUCET',
    domain = 'drugs',
    label = 'Plant harvested',
    analyse = { 'item_add' }
})

register('drugs:coke.production', {
    flow = 'FAUCET',
    domain = 'drugs',
    label = 'Cocaine pouches produced',
    analyse = { 'item_add' }
})

register('drugs:meth.production', {
    flow = 'FAUCET',
    domain = 'drugs',
    label = 'Meth pouches produced',
    analyse = { 'item_add' }
})

register('drugs:selling.deal', {
    flow = 'FAUCET',
    domain = 'drugs',
    label = 'Street drug sale',
    analyse = { 'cash_created' }
})

register('drugs:seed.purchase', {
    flow = 'SINK',
    domain = 'drugs',
    label = 'Seeds bought from a dealer',
    analyse = { 'cash_remove' }
})

register('heists:reward', {
    flow = 'FAUCET',
    domain = 'heists',
    label = 'Heist payout',
    analyse = { 'cash_created' }
})

register('illegal:moneywash', {
    flow = 'FAUCET',
    domain = 'illegal',
    label = 'Street money laundering',
    analyse = { 'cash_created' }
})

register('illegal:laboratory.delivery', {
    flow = 'SINK',
    domain = 'illegal',
    label = 'Paid for a laboratory material delivery',
    analyse = { 'cash_remove' }
})

register('illegal:territory.purchase', {
    flow = 'SINK',
    domain = 'illegal',
    label = 'Territory bought by an organization'
})

register('illegal:territory.income', {
    flow = 'FAUCET',
    domain = 'illegal',
    label = 'Passive income earned from a territory'
})

register('illegal:crew.create', {
    flow = 'SINK',
    domain = 'illegal',
    label = 'Crew founded'
})

register('illegal:event.entry', {
    flow = 'SINK',
    domain = 'illegal',
    label = 'Entry paid for an illegal event'
})

register('activity:fishing.bait', {
    flow = 'SINK',
    domain = 'activities',
    label = 'Fishing bait consumed',
    analyse = { 'item_remove' }
})

register('activity:fishing.catch', {
    flow = 'FAUCET',
    domain = 'activities',
    label = 'Fish caught',
    analyse = { 'item_add' }
})

register('activity:fishing.rod-break', {
    flow = 'SINK',
    domain = 'activities',
    label = 'Fishing rod broken',
    analyse = { 'item_remove' }
})

register('activity:fishing.resell', {
    flow = 'FAUCET',
    domain = 'activities',
    label = 'Fish resold',
    analyse = { 'cash_created' }
})

register('activity:hunting.resell', {
    flow = 'FAUCET',
    domain = 'activities',
    label = 'Game meat resold',
    analyse = { 'cash_created' }
})

register('activity:diving.resell', {
    flow = 'FAUCET',
    domain = 'activities',
    label = 'Seafloor loot resold',
    analyse = { 'cash_created' }
})

register('activity:prospecting.dig', {
    flow = 'FAUCET',
    domain = 'activities',
    label = 'Find dug up with a metal detector',
    analyse = { 'item_add' }
})

register('activity:prospecting.resell', {
    flow = 'FAUCET',
    domain = 'activities',
    label = 'Metal detector finds resold',
    analyse = { 'cash_created' }
})

register('activity:afk.reward', {
    flow = 'FAUCET',
    domain = 'activities',
    label = 'AFK reward',
    analyse = { 'cash_created' }
})

register('activity:temp-job.reward', {
    flow = 'FAUCET',
    domain = 'activities',
    label = 'Temporary job payout',
    analyse = { 'cash_created' }
})

register('advent-calendar:reward', {
    flow = 'FAUCET',
    domain = 'activities',
    label = 'Advent calendar door',
    analyse = { 'item_add', 'cash_created' }
})

register('advent-calendar:unseal', {
    flow = 'NEUTRAL',
    domain = 'activities',
    label = 'Advent calendar bound to its character'
})

register('casino:buy.chips', {
    flow = 'SINK',
    domain = 'casino',
    label = 'Chips bought'
})

register('casino:cash.chips', {
    flow = 'FAUCET',
    domain = 'casino',
    label = 'Chips cashed out'
})

register('casino:win', {
    flow = 'FAUCET',
    domain = 'casino',
    label = 'Casino winnings'
})

register('casino:loss', {
    flow = 'SINK',
    domain = 'casino',
    label = 'Casino losses'
})

register('inventory:give', {
    flow = 'TRANSFER',
    domain = 'inventory',
    label = 'Item handed to another player',
    analyse = { 'item_transfer' },
    analyseCurrency = { 'cash_transfer' }
})

register('inventory:drop', {
    flow = 'TRANSFER',
    domain = 'inventory',
    label = 'Item dropped on the ground',
    analyse = { 'item_remove', 'item_dropped' },
    analyseCurrency = { 'cash_remove' }
})

register('inventory:pickup', {
    flow = 'TRANSFER',
    domain = 'inventory',
    label = 'Item picked up from the ground',
    analyse = { 'item_add', 'item_pickup' },
    analyseCurrency = { 'cash_add' }
})

register('inventory:destroy', {
    flow = 'SINK',
    domain = 'inventory',
    label = 'Item destroyed by its owner',
    analyse = { 'item_remove' },
    analyseCurrency = { 'cash_remove' }
})

register('inventory:use', {
    flow = 'SINK',
    domain = 'inventory',
    label = 'Item consumed'
})

register('property:stash.withdraw', {
    flow = 'TRANSFER',
    domain = 'property',
    label = 'Withdrawal from a property stash',
    analyse = { 'item_add' },
    analyseCurrency = { 'cash_add' }
})

register('property:stash.deposit', {
    flow = 'TRANSFER',
    domain = 'property',
    label = 'Deposit into a property stash',
    analyse = { 'item_remove' },
    analyseCurrency = { 'cash_remove' }
})

register('property:belongings.withdraw', {
    flow = 'TRANSFER',
    domain = 'property',
    label = 'Withdrawal from the personal belongings',
    analyse = { 'item_add' }
})

register('property:belongings.deposit', {
    flow = 'TRANSFER',
    domain = 'property',
    label = 'Deposit into the personal belongings',
    analyse = { 'item_remove' }
})

register('vehicle:trunk.withdraw', {
    flow = 'TRANSFER',
    domain = 'vehicle',
    label = 'Withdrawal from a vehicle trunk',
    analyse = { 'item_add' },
    analyseCurrency = { 'cash_add' }
})

register('vehicle:trunk.deposit', {
    flow = 'TRANSFER',
    domain = 'vehicle',
    label = 'Deposit into a vehicle trunk',
    analyse = { 'item_remove' },
    analyseCurrency = { 'cash_remove' }
})

register('vehicle:sale', {
    flow = 'TRANSFER',
    domain = 'vehicle',
    label = 'Vehicle sold between players',
    analyse = { 'item_transfer' }
})

register('chest:withdraw', {
    flow = 'TRANSFER',
    domain = 'inventory',
    label = 'Withdrawal from a chest',
    analyse = { 'item_add' },
    analyseCurrency = { 'cash_add' }
})

register('chest:deposit', {
    flow = 'TRANSFER',
    domain = 'inventory',
    label = 'Deposit into a chest',
    analyse = { 'item_remove' },
    analyseCurrency = { 'cash_remove' }
})

register('crew:chest.withdraw', {
    flow = 'TRANSFER',
    domain = 'illegal',
    label = 'Withdrawal from a crew chest',
    analyse = { 'item_add' },
    analyseCurrency = { 'cash_add' }
})

register('crew:chest.deposit', {
    flow = 'TRANSFER',
    domain = 'illegal',
    label = 'Deposit into a crew chest',
    analyse = { 'item_remove' },
    analyseCurrency = { 'cash_remove' }
})

register('police:confiscate', {
    flow = 'TRANSFER',
    domain = 'combat',
    label = 'Confiscated during a search',
    analyse = { 'item_transfer' },
    analyseCurrency = { 'cash_transfer' }
})

register('admin:give', {
    flow = 'FAUCET',
    domain = 'admin',
    label = 'Given by a staff member',
    analyse = { 'item_add' },
    analyseCurrency = { 'cash_add' }
})

register('admin:take', {
    flow = 'SINK',
    domain = 'admin',
    label = 'Taken by a staff member',
    analyse = { 'item_remove' },
    analyseCurrency = { 'cash_remove' }
})

register('admin:wipe', {
    flow = 'SINK',
    domain = 'admin',
    label = 'Wiped by a staff member'
})

register('player:connect', {
    flow = 'NEUTRAL',
    domain = 'players',
    label = 'Player connected',
    analyse = { 'player_connection' }
})

register('player:disconnect', {
    flow = 'NEUTRAL',
    domain = 'players',
    label = 'Player disconnected',
    analyse = { 'player_disconnection' }
})

register('player:account.created', {
    flow = 'NEUTRAL',
    domain = 'players',
    label = 'Account created'
})

register('player:character.created', {
    flow = 'NEUTRAL',
    domain = 'players',
    label = 'Character created'
})

register('player:character.deleted', {
    flow = 'NEUTRAL',
    domain = 'players',
    label = 'Character deleted'
})

register('player:session', {
    flow = 'NEUTRAL',
    domain = 'players',
    label = 'Play session'
})

register('combat:kill', {
    flow = 'NEUTRAL',
    domain = 'combat',
    label = 'Player killed',
    heat = 'combat.kill'
})

register('dwell:zone', {
    flow = 'NEUTRAL',
    domain = 'activities',
    label = 'Time spent in a zone'
})

register('player:crash', {
    flow = 'NEUTRAL',
    domain = 'players',
    label = 'Player dropped or crashed',
    heat = 'player.crash'
})

register('vehicle:spawn', {
    flow = 'NEUTRAL',
    domain = 'vehicles',
    label = 'Vehicle taken out'
})

register('vehicle:purchase', {
    flow = 'NEUTRAL',
    domain = 'vehicles',
    label = 'Vehicle bought'
})

register('vehicle:granted', {
    flow = 'NEUTRAL',
    domain = 'vehicles',
    label = 'Vehicle granted without purchase'
})

register('vehicle:trade', {
    flow = 'NEUTRAL',
    domain = 'vehicles',
    label = 'Vehicle traded between players'
})

register('staff:report.created', {
    flow = 'NEUTRAL',
    domain = 'staff',
    label = 'Report opened by a player'
})

register('staff:report.taken', {
    flow = 'NEUTRAL',
    domain = 'staff',
    label = 'Report taken by staff'
})

register('staff:report.rejected', {
    flow = 'NEUTRAL',
    domain = 'staff',
    label = 'Report rejected by staff'
})

register('staff:kick', {
    flow = 'NEUTRAL',
    domain = 'staff',
    label = 'Player kicked by staff'
})

register('staff:ban.permanent', {
    flow = 'NEUTRAL',
    domain = 'staff',
    label = 'Permanent ban'
})

register('staff:ban.temporary', {
    flow = 'NEUTRAL',
    domain = 'staff',
    label = 'Temporary ban'
})

register('staff:item.give', {
    flow = 'NEUTRAL',
    domain = 'staff',
    label = 'Item given by staff'
})

local HEAT_LAYERS <const> = {
    { 'farming:sell', 'economy.faucet' },
    { 'farming:harvest', 'economy.faucet' },
    { 'drugs:selling.deal', 'economy.faucet' },
    { 'drugs:coke.production', 'economy.faucet' },
    { 'drugs:meth.production', 'economy.faucet' },
    { 'drugs:plant.harvest', 'economy.faucet' },
    { 'illegal:moneywash', 'economy.faucet' },
    { 'activity:fishing.resell', 'economy.faucet' },
    { 'activity:hunting.resell', 'economy.faucet' },
    { 'activity:diving.resell', 'economy.faucet' },
    { 'activity:prospecting.resell', 'economy.faucet' },
    { 'activity:temp-job.reward', 'economy.faucet' },

    { 'heists:reward', 'crime.heist' },

    { 'police:confiscate', 'police.activity' },

    { 'admin:give', 'admin.action' },
    { 'admin:take', 'admin.action' }
}

for i = 1, #HEAT_LAYERS do
    local id, layer = HEAT_LAYERS[i][1], HEAT_LAYERS[i][2]
    local source = m.GetSource(id)

    if source then
        source.heat = layer
    elseif DEV then
        IO.Warn(("statistics : heat layer references unknown source '%s'"):format(id))
    end
end
