--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("npcs")

local worldEditorMod = Modules.Get("world-editor")

local CNpcIID = IID.NewFactory(1, 0xFFFF)

local emotes = Modules.Get('emotes-gta5')

local worldNpcs = worldEditorMod.GetNodeManager("npcs")

m.Npcs = {}

local function addNpcToSystem(npcUid, npc)
    npc:CreateStreamablePed()
    m.Npcs[npcUid] = npc
end

function m.CreateLocalNpc(model, coords, heading, name, interactions, interactionDistance)
    local npc
    local interactionTitle

    if type(interactions) == 'function' then
        local onInteract <const> = interactions
        interactionTitle = name

        interactions = {
            {
                label = 'Intéragir',
                icon = 'user',
                onSelect = function()
                    onInteract(npc)
                end
            }
        }
    end

    local uid = CNpcIID:NextId()
    npc = m.WorldNpc.New(uid, model, coords, heading, name, nil, nil, interactions, nil, interactionDistance)
    npc.interactionTitle = interactionTitle
    addNpcToSystem(uid, npc)
    return npc
end

function m.GetNpcFromUniqueId(npcUid)
    return m.Npcs[npcUid]
end

local function newNpcFromServer(data)
    local interactions = nil

    if data.hasInteraction then
        interactions = {
            {
                label = 'Intéragir',
                icon = 'user',
                onSelect = function()
                    m:EmitServer("interact", data.uniqueId)
                end
            }
        }
    end

    local cnpc = m.WorldNpc.New(data.uniqueId, data.model, data.coords, data.heading, data.name, data.animation, nil, interactions, data.components)

    if data.hasInteraction then
        cnpc.interactionTitle = data.name
    end

    return cnpc
end

function m.PlayNpcAnimation(npcEntity, animation, isStillValidFn)
    if type(animation) == 'string' then
        local stopFn = emotes and emotes.LoopEmoteOnPed(npcEntity, animation, isStillValidFn)
        if stopFn and (not DoesEntityExist(npcEntity) or (isStillValidFn and not isStillValidFn())) then
            stopFn()
            return nil
        end
        return stopFn
    end

    if type(animation) ~= 'table' or not animation.dict or not animation.name then
        return
    end

    local freeAnimDict = GAME.RequestAnimDict(animation.dict)
    if not DoesEntityExist(npcEntity) or (isStillValidFn and not isStillValidFn()) then
        freeAnimDict()
        return
    end

    local flag = animation.flag == nil and 0 or animation.flag
    TaskPlayAnim(npcEntity, animation.dict, animation.name, 8.0, -8.0, -1, flag)
    freeAnimDict()
end

function m.PlayNpcExpression(npcEntity, expression)
    if emotes then
        emotes.SetExpressionOnPed(npcEntity, expression)
    end
end

m.NpcsSync:OnUpsert(function(idStr, rec)
    local uid = m.DecodeNpcSyncKey(idStr, rec.isNumericId)
    local animation = rec.hasAnim and { dict = rec.animDict, name = rec.animName, flag = rec.animFlag } or nil
    local model = rec.modelSigned and (rec.model - 0x100000000) or rec.model
    local name = rec.name ~= '' and rec.name or nil
    local compBlob = rec.componentsBlob or ''

    local existing = m.Npcs[uid]
    if existing then
        local headingDiff = math.abs((((existing.heading or 0.0) - (rec.heading or 0.0) + 180.0) % 360.0) - 180.0)
        local sameStructure = existing._syncModel == model
            and existing._syncName == name
            and existing._syncHasInteraction == rec.hasInteraction
            and existing._syncCompBlob == compBlob
            and existing.coords
            and #(existing.coords - rec.coords) < 0.05
            and headingDiff < 0.05

        if sameStructure then
            existing.animation = animation
            m:Thread(function()
                if m.Npcs[uid] == existing then
                    existing:PlayAnimation()
                end
            end)
            return
        end

        existing:Destroy()
        m.Npcs[uid] = nil
    end

    local components = {}
    if #compBlob > 0 then
        local ok, unpacked = pcall(msgpack.unpack, compBlob)
        if ok and type(unpacked) == 'table' then
            components = unpacked
        end
    end

    local npc = newNpcFromServer({
        uniqueId = uid,
        model = model,
        coords = rec.coords,
        heading = rec.heading,
        name = name,
        animation = animation,
        hasInteraction = rec.hasInteraction,
        components = components,
    })
    npc._fromWorldSync = true
    npc._syncModel = model
    npc._syncName = name
    npc._syncHasInteraction = rec.hasInteraction
    npc._syncCompBlob = compBlob
    addNpcToSystem(uid, npc)
    m:Emit('newNpcCreatedFromServer', npc)
end)

m.NpcsSync:OnRemove(function(idStr, oldData)
    local uid = m.DecodeNpcSyncKey(idStr, oldData and oldData.isNumericId)

    local npc = m.Npcs[uid]
    if not npc then
        return
    end

    npc:Destroy()
    m.Npcs[uid] = nil
end)

m:OnNet("rpc", function(npcUid, funcName, argsPayload)
    local npc <const> = m.Npcs[npcUid]
    if not npc then
        IO.Warn(("NPC with uniqueId %s does not exist"):format(npcUid))
        return
    end

    if not argsPayload then
        return npc[funcName](npc)
    end

    return npc[funcName](npc, Utils.UnpackArgs(argsPayload))
end)

m:OnStop(function()
    for uid, npc in pairs(m.Npcs) do
        if npc._fromWorldSync then
            npc:Destroy()
            m.Npcs[uid] = nil
        end
    end
end)

worldNpcs:on("created", function(npcNode)
    m.Npcs[npcNode.uniqueId] = npcNode
end)

worldNpcs:on("destroyed", function(npcNode)
    m.Npcs[npcNode.uniqueId] = nil
end)