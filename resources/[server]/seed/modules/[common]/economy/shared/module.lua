--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('economy')

m:LoadConfigs({
    AmountType = m.AmountType
})

local CFG = m:CFG()

local AT <const> = m.AmountType

local multiplierPerType = {
    [AT.MIXED] = 1.0,
    [AT.LIFE_COSTS] = 1.0,
    [AT.LEGAL_EARNINGS] = 1.0,
    [AT.ILLEGAL_EARNINGS] = 1.0
}

local function indexSettings()
    local multiplier <const> = CFG.Multiplier or {}

    multiplierPerType[AT.MIXED] = multiplier.mixed or 1.0
    multiplierPerType[AT.LIFE_COSTS] = multiplier.lifeCosts or 1.0
    multiplierPerType[AT.LEGAL_EARNINGS] = multiplier.legalEarnings or 1.0
    multiplierPerType[AT.ILLEGAL_EARNINGS] = multiplier.illegalEarnings or 1.0
end

m:On('settingsInit', indexSettings)
m:On('settingsChanged', indexSettings)

function m.GetMultiplier(_type)
    return multiplierPerType[_type] or 1.0
end

m.stocks = {}

function m.RegisterStock(id, options)
    if m.stocks[id] then
        IO.Warn(("economy#RegisterStock : '%s' is already a registered stock"):format(id))
    end
    local stock = m.Classes.Stock(id, options)

    if IS_SERVER then
        stock:on('totalSupplyUpdated', function(old)
        end)
    end

    m.stocks[id] = stock
end

function m.ScaleAmount(amount, _type, keepDecimals)
    _type = _type or m.AmountType.MIXED
    local scaledAmount = amount * m.GetMultiplier(_type)
    return keepDecimals and scaledAmount or math.ceil(scaledAmount)
end

function m.ScaleAndLocalizeAmount(amount, _type, currencyName, symbol, keepDecimals)
    _type = _type or m.AmountType.MIXED
    local scaledAmount = amount * m.GetMultiplier(_type)
    scaledAmount = keepDecimals and scaledAmount or math.ceil(scaledAmount)
    return SEED.LocalizeCurrency(scaledAmount, currencyName, symbol)
end

function m.UnscaleAmount(amount, _type, keepDecimals)
    _type = _type or m.AmountType.MIXED
    local scaledAmount = amount / m.GetMultiplier(_type)
    return keepDecimals and scaledAmount or math.ceil(scaledAmount)
end

m.SA = m.ScaleAmount
m.SLA = m.ScaleAndLocalizeAmount
m.USA = m.UnscaleAmount