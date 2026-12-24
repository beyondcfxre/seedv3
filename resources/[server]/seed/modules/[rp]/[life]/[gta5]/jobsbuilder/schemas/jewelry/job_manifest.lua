--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
m.Schema 'jewelry'
:Label(i18n('jeweler'))
:Description 'Métier de bijoutier'
:Set('LockersPermissionsGroup', 'COMPANY')
:AddonField { type = 'coords', name = 'PrivateShop', label = 'editor_label_private_shop_2' }
:AddonField { type = 'entity_spawn', name = 'PrivateShopNpc', label = 'editor_label_shop_seller' }
