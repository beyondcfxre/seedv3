--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('clothes-shops-gta5')

m.PAY_ERRORS = {
    UNKNOWN = 0,
    NOT_ENOUGH_MONEY = 1,
    NOT_ENOUGH_SPACE = 2,
    TOO_MUCH_REQUESTS = 3,
    ALREADY_HAS_BAG = 4,
    NAME_TOO_LONG = 5,
    NO_PERMISSION = 6,
    ITEM_FORBIDDEN_IN_OUTFIT = 7,
    OUTFIT_ALREADY_ON_SALE = 8,
    NOT_ENOUGH_PIECES = 9,
    TOO_MANY_OUTFITS = 10,
    NO_PHOTO = 11,
    WRONG_MODEL = 12,
    OUTFIT_WORN = 13,
    OUTFIT_ALREADY_SAVED = 14,
    NO_ROOM_FOR_GARMENTS = 15,
    NOT_FREEMODE = 16,
}

m.PayErrorsMessage = {
    [m.PAY_ERRORS.UNKNOWN] = 'generic_error',
    [m.PAY_ERRORS.NOT_ENOUGH_MONEY] = 'not_enough_money',
    [m.PAY_ERRORS.NOT_ENOUGH_SPACE] = 'bag_full',
    [m.PAY_ERRORS.TOO_MUCH_REQUESTS] = 'wait_before_doing_action_again',
    [m.PAY_ERRORS.ALREADY_HAS_BAG] = 'already_has_bag',
    [m.PAY_ERRORS.NAME_TOO_LONG] = 'name_too_long',
    [m.PAY_ERRORS.NO_PERMISSION] = 'not_enough_perms',
    [m.PAY_ERRORS.ITEM_FORBIDDEN_IN_OUTFIT] = 'item_forbidden_in_outfit',
    [m.PAY_ERRORS.OUTFIT_ALREADY_ON_SALE] = 'outfit_already_on_sale',
    [m.PAY_ERRORS.NOT_ENOUGH_PIECES] = 'outfit_single_cloth',
    [m.PAY_ERRORS.TOO_MANY_OUTFITS] = 'outfit_too_many',
    [m.PAY_ERRORS.NO_PHOTO] = 'outfit_no_photo',
    [m.PAY_ERRORS.WRONG_MODEL] = 'outfit_wrong_model',
    [m.PAY_ERRORS.OUTFIT_WORN] = 'outfit_forbidden',
    [m.PAY_ERRORS.OUTFIT_ALREADY_SAVED] = 'outfit_already_saved',
    [m.PAY_ERRORS.NO_ROOM_FOR_GARMENTS] = 'outfit_no_room',
    [m.PAY_ERRORS.NOT_FREEMODE] = 'clothes_not_freemode',
}

m.POSSIBLE_HASHS = {
    'h',
    'fh',
    'uh',
    'ufh',
    'dh',
    'dfh',
}