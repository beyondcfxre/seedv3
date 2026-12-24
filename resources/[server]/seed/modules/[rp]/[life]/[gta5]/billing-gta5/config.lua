--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG <const> = {}

CFG.BillItem = "blank_bill"

CFG.TemporaryBillTimeout = 120 * 1000

CFG.MaxQuantity = 999
CFG.MaxUnitPrice = 999999999
CFG.MaxItemLabelLength = 64
CFG.MaxRecipientNameLength = 48

CFG.Errors = {
    [0x1] = "generic_error",
    [0x2] = "billing_error_invalid_amount",
    [0x3] = "billing_error_invalid_description",
    [0x4] = "billing_error_target_pending",
    [0x5] = "billing_error_not_enough_money",
    [0x6] = "billing_error_no_bank_account",
    [0x7] = "billing_error_need_blank_bill",
    [0x8] = "billing_error_self_pending"
}

Modules.Get("billing-gta5"):CFG(CFG)