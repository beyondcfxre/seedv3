--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('fires-gta5')

local MANAGE_ERRORS <const> = {
    UNKNOWN = 0,
    NOT_ENOUGH_FIREFIGHTERS = 1,
    PROPERTY_INVALID = 2,
    EVENT_TYPE_ALREADY_RUNNING = 3,
    NO_FIRE_POSITIONS = 4,
    EVENT_ALREADY_EXISTS_IN_PROPERTY = 5,
    NO_WATER_CANNON_ITEM = 6,
    WATER_CANNON_TRUCK_FULL = 7,
    WATER_CANNON_ALREADY_CONNECTED = 8,
    WATER_CANNON_INVALID_VEHICLE = 9,
    WATER_REFILL_NOT_FIREFIGHTER = 10,
    WATER_REFILL_TRUCK_TOO_FAR = 11,
    WATER_REFILL_TANK_FULL = 12,
    WATER_REFILL_ALREADY_IN_PROGRESS = 13,
    EVENT_ALREADY_AT_LOCATION = 14,
    WATER_CANNON_NOT_FIREFIGHTER = 15,
}

m.Errors = {
    [MANAGE_ERRORS.UNKNOWN] = 'Erreur inconnue.',
    [MANAGE_ERRORS.NOT_ENOUGH_FIREFIGHTERS] = 'Pas assez de pompiers disponibles.',
    [MANAGE_ERRORS.PROPERTY_INVALID] = 'Propriété invalide.',
    [MANAGE_ERRORS.EVENT_TYPE_ALREADY_RUNNING] = 'Trop de feux de ce type sont déjà en cours.',
    [MANAGE_ERRORS.NO_FIRE_POSITIONS] = 'Cet intérieur n\'a pas de positions de feu configurées.',
    [MANAGE_ERRORS.EVENT_ALREADY_EXISTS_IN_PROPERTY] = 'Un événement de feu est déjà en cours dans cette propriété.',
    [MANAGE_ERRORS.NO_WATER_CANNON_ITEM] = 'Vous n\'avez pas de lance à eau.',
    [MANAGE_ERRORS.WATER_CANNON_TRUCK_FULL] = 'Ce camion a déjà le nombre maximum de lances branchées.',
    [MANAGE_ERRORS.WATER_CANNON_ALREADY_CONNECTED] = 'Vous êtes déjà connecté à une lance à eau.',
    [MANAGE_ERRORS.WATER_CANNON_INVALID_VEHICLE] = 'Ce véhicule ne peut pas accueillir de lance à eau.',
    [MANAGE_ERRORS.WATER_REFILL_NOT_FIREFIGHTER] = 'Seuls les pompiers en service peuvent remplir ce réservoir.',
    [MANAGE_ERRORS.WATER_REFILL_TRUCK_TOO_FAR] = 'Le camion doit être garé près de la bouche à incendie.',
    [MANAGE_ERRORS.WATER_REFILL_TANK_FULL] = 'Le réservoir est déjà plein.',
    [MANAGE_ERRORS.WATER_REFILL_ALREADY_IN_PROGRESS] = 'Le réservoir est déjà en train d\'être rempli.',
    [MANAGE_ERRORS.EVENT_ALREADY_AT_LOCATION] = 'Un feu est déjà actif à cet emplacement.',
    [MANAGE_ERRORS.WATER_CANNON_NOT_FIREFIGHTER] = 'Seuls les pompiers en service peuvent utiliser la lance à eau.',
}

m.MANAGE_ERRORS = MANAGE_ERRORS