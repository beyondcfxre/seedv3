--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("airdrop-gta5")

m.ERRORS = {
    UNKNOWN = 0,
    NOT_AVAILABLE = 1,
    TOO_FAR = 2,
    BUSY = 3,
    NO_PERMISSION = 4,
    TOO_MANY_REQUESTS = 5,
    ALREADY_ACTIVE = 6,
    INVALID_PARAMS = 7,
    ITEMS_REFUSED = 8,
    NO_ORGANIZATIONS = 9,
    NOT_INVITED = 10,
}

m.ErrorsMessage = {
    [m.ERRORS.UNKNOWN] = "generic_error",
    [m.ERRORS.NOT_AVAILABLE] = "airdrop_not_available",
    [m.ERRORS.TOO_FAR] = "airdrop_too_far",
    [m.ERRORS.BUSY] = "airdrop_busy",
    [m.ERRORS.NO_PERMISSION] = "not_enough_perms",
    [m.ERRORS.TOO_MANY_REQUESTS] = "wait_before_doing_action_again",
    [m.ERRORS.ALREADY_ACTIVE] = "airdrop_already_active",
    [m.ERRORS.INVALID_PARAMS] = "airdrop_invalid_params",
    [m.ERRORS.ITEMS_REFUSED] = "airdrop_items_refused",
    [m.ERRORS.NO_ORGANIZATIONS] = "airdrop_menu_no_organizations",
    [m.ERRORS.NOT_INVITED] = "airdrop_not_invited",
}
