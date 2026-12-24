--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

m.DELIVERY_ERRORS = {
    UNKNOWN = 0,
    INVALID = 1,
    NOT_FOUND = 2,
    NOT_ALLOWED = 3,
    NOT_YOURS = 4,
    NOT_MEMBER = 5,
    RATE_LIMITED = 6,
    BUSY = 7,
    DEAD = 8,
    TOO_FAR = 9,
    CLOSED = 10,
    NO_DRIVER = 11,
    NO_PAYER = 12,
    NO_MONEY = 13,
    NO_STOCK = 14,
    TOO_MANY_ORDERS = 15,
    TOO_MANY_LINES = 16,
    BAD_QUANTITY = 17,
    UNKNOWN_ITEM = 18,
    TOO_HEAVY = 19,
    IN_PROGRESS = 20,
    STARTED = 21,
    NO_AGENT = 22,
    OFF_DUTY = 23,
    TAKEN = 24,
    NOT_READY = 25,
    TOO_MANY_ASSIGNED = 26,
    NOT_ASSIGNED = 27,
    ASSIGNED_OTHER = 28,
    HANDS_FULL = 29,
    NO_PARCEL = 30,
    NO_VEHICLE = 31,
    NOT_A_TRUCK = 32,
    LOCKED = 33,
    FULL = 34,
    EMPTY = 35,
    STOCK_FULL = 36,
    NO_TRUNK = 37,
    NO_ACCESS = 38,
    CONTAINER_FULL = 39,
    TARGET_BUSY = 40,
    UNREACHABLE = 41,
    CARRYING = 42,
    SELF = 43,
}

m.DeliveryErrorsMessage = {
    [m.DELIVERY_ERRORS.UNKNOWN] = 'generic_error',
    [m.DELIVERY_ERRORS.INVALID] = 'delivery_err_invalid',
    [m.DELIVERY_ERRORS.NOT_ALLOWED] = 'delivery_err_not_allowed',
    [m.DELIVERY_ERRORS.NOT_MEMBER] = 'delivery_err_not_member',
    [m.DELIVERY_ERRORS.BUSY] = 'delivery_err_busy',
    [m.DELIVERY_ERRORS.DEAD] = 'delivery_err_dead',
    [m.DELIVERY_ERRORS.TOO_FAR] = 'delivery_err_too_far',
    [m.DELIVERY_ERRORS.NOT_ASSIGNED] = 'delivery_err_not_assigned',
    [m.DELIVERY_ERRORS.ASSIGNED_OTHER] = 'delivery_err_assigned_other',
    [m.DELIVERY_ERRORS.HANDS_FULL] = 'delivery_err_hands_full',
    [m.DELIVERY_ERRORS.NO_PARCEL] = 'delivery_err_no_parcel',
    [m.DELIVERY_ERRORS.NO_VEHICLE] = 'delivery_err_no_vehicle',
    [m.DELIVERY_ERRORS.NOT_A_TRUCK] = 'delivery_err_not_a_truck',
    [m.DELIVERY_ERRORS.LOCKED] = 'delivery_err_locked',
    [m.DELIVERY_ERRORS.FULL] = 'delivery_err_full',
    [m.DELIVERY_ERRORS.EMPTY] = 'delivery_err_empty',
    [m.DELIVERY_ERRORS.STOCK_FULL] = 'delivery_err_stock_full',
    [m.DELIVERY_ERRORS.NO_TRUNK] = 'vehicle_no_trunk',
    [m.DELIVERY_ERRORS.NO_ACCESS] = 'not_enough_perms',
    [m.DELIVERY_ERRORS.CONTAINER_FULL] = 'delivery_err_container_full',
    [m.DELIVERY_ERRORS.TARGET_BUSY] = 'delivery_err_target_busy',
    [m.DELIVERY_ERRORS.CARRYING] = 'delivery_err_carrying',
}