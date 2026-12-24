--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('statistics')
local CFG = m:CFG()

m.Sources = {}

m.UnknownSources = {}

local WILDCARD_SUFFIX <const> = ':?'

function m.RegisterSource(id, options)
    options = options or {}

    if DEV then
        assert(type(id) == 'string' and id ~= '', 'statistics#RegisterSource expects a non empty string id')

        if m.Sources[id] then
            IO.Warn(("statistics#RegisterSource : '%s' is already registered"):format(id))
        end
    end

    local flow = options.flow
    if type(flow) == 'string' then
        flow = m.FlowByName[flow]

        if DEV and not flow then
            IO.Warn(("statistics#RegisterSource : '%s' has an unknown flow '%s'"):format(id, tostring(options.flow)))
        end
    end

    local function hashAnalyseIds(analyseIds)
        if not analyseIds then
            return nil
        end

        local hashes, hashesLen = {}, 0

        for i = 1, #analyseIds do
            local analyseId = analyseIds[i]

            if not m.IsAnalyseId(analyseId) then
                IO.Warn(("statistics#RegisterSource : '%s' maps to unknown analyse id '%s'"):format(id, tostring(analyseId)))
            else
                hashesLen = hashesLen + 1
                hashes[hashesLen] = m.AnalyseHash(analyseId)
            end
        end

        return hashesLen > 0 and hashes or nil
    end

    local source = {
        id = id,
        flow = flow or m.Flow.NEUTRAL,
        domain = options.domain or (id:match('^([^:]+)') or 'unknown'),
        label = options.label or id,
        analyse = options.analyse,
        analyseHashes = hashAnalyseIds(options.analyse),
        analyseCurrency = options.analyseCurrency,
        analyseCurrencyHashes = hashAnalyseIds(options.analyseCurrency),
        heat = options.heat
    }

    m.Sources[id] = source
    return source
end

function m.GetSource(id)
    return m.Sources[id]
end

local function resolveSourceInternal(id)
    local source = m.Sources[id]
    if source then
        return source, true
    end

    local domain = id:match('^([^:]+)')
    if domain then
        local domainSource = m.Sources[domain .. WILDCARD_SUFFIX]
        if domainSource then
            return domainSource, false
        end
    end

    if not m.UnknownSources[id] then
        m.UnknownSources[id] = 0

        if DEV or CFG.WarnOnUnknownSource then
            IO.Warn(("statistics : undeclared source tag '%s'"):format(id))
        end
    end

    m.UnknownSources[id] = m.UnknownSources[id] + 1
    return nil, false
end

m.ResolveSource = resolveSourceInternal

function m.Ctx(src, extra)
    return { src = src, extra = extra }
end

function m.NormalizeCtx(ctx)
    local ctxType = type(ctx)

    if ctxType == 'table' then
        return ctx
    end

    if ctxType == 'string' then
        return { src = ctx }
    end

    return { src = 'unknown' .. WILDCARD_SUFFIX, inferred = true }
end

m.WildcardSuffix = WILDCARD_SUFFIX

function m.ToCashValue(currency, amount)
    if not currency or not amount or amount == 0 then
        return amount or 0
    end

    local cfgCurrency = GlobalCFG.Currencies[currency]
    local rate = cfgCurrency and cfgCurrency.cashValue

    if not rate or rate == 1 then
        return amount
    end

    return amount * rate
end
