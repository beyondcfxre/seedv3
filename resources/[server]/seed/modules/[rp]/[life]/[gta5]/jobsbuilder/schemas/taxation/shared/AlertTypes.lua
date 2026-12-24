--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

m.AlertTypes = {
    HIGH_TRANSACTION = 1,
    HIGH_DEPOSIT = 2,
    HIGH_PURCHASE = 3,
    HIGH_SALE = 4
}

m.AlertNames = {
    [m.AlertTypes.HIGH_TRANSACTION] = i18n('taxation_alert_high_transaction'),
    [m.AlertTypes.HIGH_DEPOSIT] = i18n('taxation_alert_high_deposit'),
    [m.AlertTypes.HIGH_PURCHASE] = i18n('taxation_alert_high_purchase'),
    [m.AlertTypes.HIGH_SALE] = i18n('taxation_alert_high_sale')
}