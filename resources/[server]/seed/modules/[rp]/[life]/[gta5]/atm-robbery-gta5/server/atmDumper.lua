local m = Modules.Get('atm-robbery-gta5')

if not m then
    return
end

local COLLECTION <const> = 'atm_robbery'
local DOC_ID <const> = 'dumpedAtms'

local dumped = {}
local loaded = false

local function publish()
    GlobalState.DumpedAtms = dumped
end

local function persist()
    if DB and DB.IsReady and DB.IsReady() then
        DB.Set(COLLECTION, DOC_ID, { id = DOC_ID, atms = dumped })
    end
end

local function load()
    if loaded then
        return
    end

    if DB and DB.IsReady and DB.IsReady() then
        local doc = DB.Get(COLLECTION, DOC_ID)
        dumped = doc and rawtype(doc.atms) == 'table' and doc.atms or {}
        loaded = true
    end

    publish()
end

local function canDump(playerId)
    local player = SEED.GetPlayer(playerId)
    return player and (player:HasPermission('dump_atm') or player:IsOwner()) or false
end

m:OnNet('dumpAtm', function(playerId, coords)
    if not canDump(playerId) or rawtype(coords) ~= 'table' or not tonumber(coords.x) or not tonumber(coords.y) or not tonumber(coords.z) then
        return
    end

    load()

    local atmId = Utils.CoordsToUniqueId(coords.x, coords.y, coords.z)
    if dumped[atmId] then
        return
    end

    dumped[atmId] = true
    persist()
    publish()

    local player = SEED.GetPlayer(playerId)
    if player then
        player:Notify(i18n('atm_robbery_dumped'))
    end
end)

m:OnNet('removeAtm', function(playerId, atmId)
    if not canDump(playerId) or not atmId then
        return
    end

    load()

    if dumped[atmId] then
        dumped[atmId] = nil
        persist()
        publish()
    end
end)

function m.GetDumpedAtms()
    load()
    return dumped
end

CreateThread(function()
    local timeout = GetGameTimer() + 60000

    while not loaded and GetGameTimer() < timeout do
        load()
        Wait(1000)
    end

    publish()
end)
