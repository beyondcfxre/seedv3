--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if not CHECK_SERVER(eServerType.UNITY) then
    return
end

local CFG <const> = {}

CFG.Model = 'seed_scoot'

CFG.PickupDistance = 6.0
CFG.MaxPerCharacter = 10
CFG.NearbyRange = 20.0

CFG.StreamDistance = 90.0
CFG.Blip = { Sprite = 226, Colour = 5, Name = 'Trottinettes électriques' }

CFG.Props = {
    base = `uni_scoot_base`,
    body = `uni_scoot_body`,
    door = `uni_scoot_door`,
    railA = `uni_scoot_rail_a`,
    railB = `uni_scoot_rail_b`,
    tray = `uni_scoot_tray`
}

CFG.Anim = {
    BaseSink = 0.06,
    BodyHeight = 1.545,
    DoorTravel = 1.5,

    Rise = 2.4,
    Door = 1.2,
    Approach = 0.6,
    Push = 2.4,
    Back = 1.8,
    DoorClose = 1.2,
    Sink = 2.4,

    ScooterStartX = -0.3,
    ScooterLength = 1.2,
    Contact = 0.32,
    PushDistance = 1.75,
    FloorZ = 0.08,
    SpawnLift = 0.38,
    SpawnAhead = 0.5,

    RailARatio = 0.38,
    RailBRatio = 0.7
}

CFG.Hotwire = {
    GainPerPress = 0.07,
    DecayPerSecond = 0.35,
    MinDuration = 1.5,
    Cooldown = 3000
}

Modules.Get("scooters-gta5"):CFG(CFG)
