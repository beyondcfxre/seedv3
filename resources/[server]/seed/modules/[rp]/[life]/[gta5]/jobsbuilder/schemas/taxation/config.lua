--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local CFG = {}

CFG.MinTransactionAlertAmount = 50000
CFG.MinDepositAlertAmount = 5000

CFG.TaxInterval = DEV and 5000 or 7 * 24 * 60 * 60 * 1000
CFG.TaxAmount = 400

CFG.FineTakePercentage = 1.0

SetSchemaCFG('taxation', CFG)