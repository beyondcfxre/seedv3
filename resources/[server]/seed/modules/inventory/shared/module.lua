--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('inventory')

local WorldSync = Modules.Get('world-sync')

m.DroppedLootsSync = WorldSync.RegisterChannel('dropped_loots', {
    priority = WorldSync.Priority.P0,
    idType = 'u32',
    spatial = true,
    posField = 'coords',
    bucketed = true,
    codec = {
        { 'coords', 'vec3_q' },
        { 'objectModel', 'i32' },
        { 'thrownBy', 'u16' },
        { 'hasPose', 'bool' },
        { 'poseFwd', 'normal3' },
        { 'poseUp', 'normal3' },
        { 'itemBlob', 'str' },
    },
})

local function unpackItemUid(uid)
    return table.unpack(Utils.String.Split(uid, '.'))
end

local function getDefaultItemModel()
    if IS_RDR3 then
        return `p_package10`
    end

    return `prop_paper_bag_01`
end

local function getItemOwnObjectModel(itemName)
    local item = SEED.GetItem(itemName)

    if item and item.objectModel then
        return item.objectModel
    end

    local model = m.ITEM_MODELS and m.ITEM_MODELS[itemName]
    if model then
        return model
    end

    if m.ITEM_PROPS and m.ITEM_PROPS[itemName] then
        return GetHashKey(itemName)
    end

    return nil
end

local function getItemObjectModel(itemName)
    local own = getItemOwnObjectModel(itemName)
    if own then
        return own
    end

    local statuses = IS_GTA5 and Modules.Get('statuses-gta5')
    local consumable = statuses and statuses.GetConsumable(itemName)
    local prop = consumable and consumable.anim and consumable.anim.prop
    return prop and prop.model or nil
end

if IS_GTA5 then
    m.SEARCHING_PLAYER_AS = {
        ADMIN = 1,
        POLICE = 2,
        ILLEGAL = 3,
        CIVILIAN_SECURITY = 4
    }

    if CHECK_SERVER(eServerType.HURRICANE) or MATCH_PROJECT('rp:ninja') then
        m.SEARCHING_PLAYER_AS.CIVILIAN = 5
    end
elseif IS_RDR3 then
    m.SEARCHING_PLAYER_AS = {
        ADMIN = 1,
        CIVILIAN = 2
    }
end

local GRAVITY <const> = 9.81

local function getThrowVelocity(start, aimPoint, speed, lift)
    local x, y, z = aimPoint.x - start.x, aimPoint.y - start.y, aimPoint.z - start.z
    local length = math.sqrt(x * x + y * y + z * z)

    if length < 1.0e-4 then
        x, y, z, length = 0.0, 1.0, 0.0, 1.0
    end

    x, y, z = x / length, y / length, z / length + lift

    length = math.sqrt(x * x + y * y + z * z)

    return vec3(x / length * speed, y / length * speed, z / length * speed)
end

local function getThrowPosition(start, velocity, t)
    return vec3(start.x + velocity.x * t, start.y + velocity.y * t, start.z + velocity.z * t - 0.5 * GRAVITY * t * t)
end

local function estimateThrowLanding(start, velocity, groundZ, maxSeconds)
    local discriminant = velocity.z * velocity.z + 2.0 * GRAVITY * (start.z - groundZ)
    local t = discriminant >= 0.0 and (velocity.z + math.sqrt(discriminant)) / GRAVITY or 0.0

    t = math.max(0.0, math.min(t, maxSeconds or 5.0))

    return vec3(start.x + velocity.x * t, start.y + velocity.y * t, groundZ)
end

local function discountOwnChanges(own, delta, now)
    local i = 1

    while i <= #own do
        local expected = own[i]

        if expected.expires <= now then
            table.remove(own, i)
        elseif delta ~= 0 and (expected.delta > 0) == (delta > 0) then
            local taken = math.min(math.abs(delta), math.abs(expected.delta))
            local sign = delta > 0 and 1 or -1

            delta = delta - sign * taken
            expected.delta = expected.delta - sign * taken

            if expected.delta == 0 then
                table.remove(own, i)
            else
                i = i + 1
            end
        else
            i = i + 1
        end
    end

    return delta
end

local function getHandPlacement(itemName)
    local configured = m:CFG().HandPlacement[itemName]
    local item = SEED.GetItem(itemName)
    local tuned = item and item.handPlacement

    if not tuned then
        return configured
    end

    return {
        offset = vec3(tuned.offset.x, tuned.offset.y, tuned.offset.z),
        rotation = vec3(tuned.rotation.x, tuned.rotation.y, tuned.rotation.z),
        boneTag = tuned.boneTag,
        rotOrder = tuned.rotOrder,
        model = configured and configured.model
    }
end

m.GetHandPlacement = getHandPlacement
m.DiscountOwnChanges = discountOwnChanges
m.UnpackItemUid = unpackItemUid
m.GetDefaultItemModel = getDefaultItemModel
m.GetItemObjectModel = getItemObjectModel
m.GetItemOwnObjectModel = getItemOwnObjectModel
m.GetThrowVelocity = getThrowVelocity
m.GetThrowPosition = getThrowPosition
m.EstimateThrowLanding = estimateThrowLanding