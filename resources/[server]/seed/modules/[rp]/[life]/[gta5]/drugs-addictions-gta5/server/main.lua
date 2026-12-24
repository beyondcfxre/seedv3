local m = Modules.Get('drugs-addictions-gta5')

if not m then
    return
end

local function refreshTimes(character)
    local consumptions = character.drugsConsumptions

    if type(consumptions) ~= 'table' then
        character.drugsConsumptions = {}
        return
    end

    local now = os.time()

    for _, data in pairs(consumptions) do
        if type(data) == 'table' then
            data.times = tonumber(data.times) or 0
            data.timeSinceLastConsumption = data.lastConsumptionAt and math.max(0, now - data.lastConsumptionAt) or (data.timeSinceLastConsumption or 0)
        end
    end
end

local function recordConsumption(player, drugId)
    local character = player and player:GetCharacter()

    if not character or type(drugId) ~= 'string' then
        return
    end

    refreshTimes(character)

    local data = character.drugsConsumptions[drugId] or { times = 0 }
    data.times = (tonumber(data.times) or 0) + 1
    data.lastConsumptionAt = os.time()
    data.timeSinceLastConsumption = 0
    character.drugsConsumptions[drugId] = data

    SEED.SaveCharacter(character)
end

CreateThread(function()
    local drugs = Modules.Get('drugs-gta5')

    if drugs then
        drugs:On('consumingDrug', function(player, _, drugId)
            recordConsumption(player, drugId)
        end)
    end
end)

SEED.On('player:characterSelected', function(player)
    local character = player:GetCharacter()

    if character then
        refreshTimes(character)
    end
end)

function m.ClearAddictions(player)
    local character = player and player:GetCharacter()

    if character then
        character.drugsConsumptions = {}
        SEED.SaveCharacter(character)
    end
end

m:OnStart(function()
    IO.Debug('drugs-addictions-gta5: server ready')
end)
