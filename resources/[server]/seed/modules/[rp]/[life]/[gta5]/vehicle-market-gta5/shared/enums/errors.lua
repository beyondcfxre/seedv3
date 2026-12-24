--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('vehicle-market-gta5')

m.ERRORS = {
    UNKNOWN = 0,
    NOT_OWNED = 1,
    SHOP_VEHICLE = 2,
    SOCIETY_VEHICLE = 3,
    DAMAGED = 4,
    NO_SLOT = 5,
    NO_PHONE = 6,
    INVALID_PRICE = 7,
    INVALID_DURATION = 8,
    NOT_ENOUGH_MONEY = 9,
    TOO_FAR = 10,
    NOT_DRIVING = 12,
    NO_CONTACT_NUMBER = 13,
    PHONE_UNAVAILABLE = 14,
    BOAT_IN_CAR_MARKET = 15,
    CAR_IN_BOAT_MARKET = 16,
    NO_PERMISSION = 17
}

m.ErrorsMessage = {
    [m.ERRORS.UNKNOWN] = 'generic_error',
    [m.ERRORS.NOT_OWNED] = 'vehicle_not_owned',
    [m.ERRORS.SHOP_VEHICLE] = 'vehicle_market_shop_vehicle',
    [m.ERRORS.SOCIETY_VEHICLE] = 'vehicle_market_society_vehicle',
    [m.ERRORS.DAMAGED] = 'vehicle_market_damaged',
    [m.ERRORS.NO_SLOT] = 'vehicle_market_no_slot',
    [m.ERRORS.NO_PHONE] = 'vehicle_market_no_phone',
    [m.ERRORS.INVALID_PRICE] = 'vehicle_market_invalid_price',
    [m.ERRORS.INVALID_DURATION] = 'vehicle_market_invalid_duration',
    [m.ERRORS.NOT_ENOUGH_MONEY] = 'not_enough_money',
    [m.ERRORS.TOO_FAR] = 'vehicle_market_too_far',
    [m.ERRORS.NOT_DRIVING] = 'vehicle_market_not_driving',
    [m.ERRORS.NO_CONTACT_NUMBER] = 'vehicle_market_no_contact_number',
    [m.ERRORS.PHONE_UNAVAILABLE] = 'vehicle_market_phone_unavailable',
    [m.ERRORS.BOAT_IN_CAR_MARKET] = 'vehicle_market_boat_in_car_market',
    [m.ERRORS.CAR_IN_BOAT_MARKET] = 'vehicle_market_car_in_boat_market',
    [m.ERRORS.NO_PERMISSION] = 'no_permission'
}