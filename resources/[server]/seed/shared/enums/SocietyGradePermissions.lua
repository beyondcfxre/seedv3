--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

E.SocietyGradePermissions = {
    MANAGE_GRADES = 1 << 0,
    MANAGE_MEMBERS = 1 << 1,
    MANAGE_TREASURY = 1 << 2,
    ACCESS_GARAGE = 1 << 3,
    ACCESS_WEAPONS = 1 << 4,
    ACCESS_ITEMS = 1 << 5,
    MANAGE_VEHICLES = 1 << 6,
    MANAGE_PROPERTIES = 1 << 7,
    MANAGE_BILLBOARDS = 1 << 8,
    RESET_SERVICES = 1 << 9,
    MANAGE_OUTFITS = 1 << 10,
    MANAGE_BILL_PRESETS = 1 << 11,
}

E.SGPermissions = E.SocietyGradePermissions
E.SGPermissions.ALL = ~0
E.SGPermissions.NONE = 0
E.SGPermissions.DEFAULT = E.SGPermissions.ACCESS_GARAGE | E.SGPermissions.ACCESS_WEAPONS | E.SGPermissions.ACCESS_ITEMS

E.SocietyGradePermissionsGroups = {}

E.SocietyGradePermissionsGroups.POLICE = {
    CHANGE_RADIO_ENCRYPTION = 1 << 1,
    PLACE_BRACELET = 1 << 2,
    UNSEAL_SEIZURE = 1 << 3,
    USE_VOICE_RECORDER = 1 << 4,
    REMOVE_BRACELET = 1 << 5,
    VIEW_LOCKERS = 1 << 6,
    MANAGE_LOCKERS = 1 << 7,
    SEND_ALERT = 1 << 8,
    MANAGE_BODYCAMS = 1 << 9,
    JAIL = 1 << 11,
}

E.SocietyGradePermissionsGroups.AMBULANCE = {
    ASSIGN_WEAPON_LICENSE = 1 << 0,
    CHANGE_RADIO_ENCRYPTION = 1 << 1,
    VIEW_LOCKERS = 1 << 2,
    MANAGE_LOCKERS = 1 << 3,
}

E.SocietyGradePermissionsGroups.FIREFIGHTER = {
    VIEW_LOCKERS = 1 << 0,
    MANAGE_LOCKERS = 1 << 1,
}

E.SocietyGradePermissionsGroups.SECURITY = {
    VIEW_LOCKERS = 1 << 0,
    MANAGE_LOCKERS = 1 << 1,
}

E.SocietyGradePermissionsGroups.REALESTATE = {
    BUILD_PROPERTY = 1 << 0,
    SELL_PROPERTY = 1 << 1,
    MANAGE_RENTAL = 1 << 2,
    KICK_HOLDER = 1 << 3,
    DESTROY_PROPERTY = 1 << 4,
    VIEW_LOCKERS = 1 << 5,
    MANAGE_LOCKERS = 1 << 6,
}

E.SocietyGradePermissionsGroups.LABEL = {
    PUBLISH_MUSIC = 1 << 0,
    VIEW_LOCKERS = 1 << 1,
    MANAGE_LOCKERS = 1 << 2,
}

E.SocietyGradePermissionsGroups.BAR = {
    MANAGE_SERVICES = 1 << 0,
    VIEW_LOCKERS = 1 << 1,
    MANAGE_LOCKERS = 1 << 2,
}

E.SocietyGradePermissionsGroups.VEHICLE_DEALER = {
    SET_SALE_PERCENTAGE = 1 << 0,
}

if MATCH_PROJECT('rp:ninja') then
    E.SocietyGradePermissionsGroups.VILLAGE = {
        USE_BELL = 1 << 0,
        RETREAT = 1 << 1
    }

    E.SocietyGradePermissionsGroups.ACADEMY = {
        PROMOTE_NINJA_RANK = 1 << 0,
        DEMOTE_NINJA_RANK = 1 << 1
    }

    E.SocietyGradePermissionsGroups.MISSION_OFFICE = {
        CREATE_MISSION = 1 << 0,
        ASSIGN_MISSION = 1 << 1,
        MANAGE_MISSION = 1 << 2,
        SHOW_ALL_MISSION = 1 << 3,
    }
end

E.SocietyGradePermissionsGroups.GOVERNMENT = {
    SEND_ALERT = 1 << 0,
    VIEW_LOCKERS = 1 << 1,
    MANAGE_LOCKERS = 1 << 2,
}

E.SocietyGradePermissionsGroups.COMPANY = {
    VIEW_LOCKERS = 1 << 0,
    MANAGE_LOCKERS = 1 << 1,
}

E.SGPermissionsGroups = E.SocietyGradePermissionsGroups
E.SGPG = E.SocietyGradePermissionsGroups
