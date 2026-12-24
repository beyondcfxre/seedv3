--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local MaterialTypes = m.MaterialTypes

local CUP_OBJECT_DATA <const> = {
    model = `prop_cs_bs_cup`,
    dict = 'amb@code_human_wander_drinking@male@base',
    anim = 'static',
    attachOptions = {
        offset = vec3(0.0060, 0.0010, 0.0),
        rotation = vec3(0.0, 0.0, -150.0),
        boneTag = rageE.PedBoneTag.PH_R_Hand,
        rotOrder = rageE.EulerRotOrder.YXZ
    },
    trayOffset = vec3(-0.2, -0.1, 0.07),
    placementZOffset = 0.05
}

local MATERIAL_TYPE_OPTIONS <const> = {
    { label = 'layouts.words.tray', value = MaterialTypes.TRAY },
    { label = 'editor_label_empty_cup', value = MaterialTypes.EMPTY_CUP },
    { label = 'editor_label_filled_cup', value = MaterialTypes.FILLED_CUP },
    { label = 'editor_label_cooked_steak', value = MaterialTypes.COOKED_STEAK },
    { label = 'editor_label_fries', value = MaterialTypes.COOKED_FRIES },
    { label = 'burger', value = MaterialTypes.BURGER },
    { label = 'editor_label_takeaway_bag', value = MaterialTypes.TAKE_AWAY_BAG }
}

local STATUS_OPTIONS <const> = {
    { label = 'editor_label_hunger', value = 'hunger' },
    { label = 'editor_label_thirst', value = 'thirst' },
    { label = 'alcohol', value = 'alcohol' }
}

local BURGER_MODEL_NAMES <const> = {
    [`bzzz_prop_fastfood_cheese_a`] = 'bzzz_prop_fastfood_cheese_a',
    [`bzzz_prop_fastfood_meat_a`] = 'bzzz_prop_fastfood_meat_a',
    [`bzzz_prop_fastfood_salad_a`] = 'bzzz_prop_fastfood_salad_a',
    [`bzzz_restaurant_material_tomato`] = 'bzzz_restaurant_material_tomato',
    [`bzzz_prop_fastfood_bun_a`] = 'bzzz_prop_fastfood_bun_a'
}

m.Schema 'restaurant'
:Label(i18n('restaurant'))
:Description 'Métier de gestion de restaurant'
:Set('LockersPermissionsGroup', 'COMPANY')
:Set('Errors', {
    [0x1] = 'generic_error',
    [0x2] = 'already_carrying_material',
    [0x3] = 'not_enough_perms',
    [0x4] = 'drink_machine_not_available',
    [0x5] = 'not_enough_ingredients',
    [0x6] = 'not_carrying_this_ingredient',
    [0x7] = 'not_enough_fries_in_fryer',
    [0x8] = 'too_far',
    [0x9] = 'wait_before_doing_action_again',
    [0xA] = 'not_enough_space',
    [0xB] = 'product_already_in_tray',
    [0xC] = 'tray_is_empty',
    [0xD] = 'item_not_saleable',
    [0xE] = 'not_enough_money_for_operation',
    [0xF] = 'no_price_defined_for_this_item',
    [0x10] = 'too_much_posters',
    [0x11] = 'invalid_link'
})
:Set('RecipeItemsToRegister', {
    { icon = 'raw_steak', name = 'raw_steak', label = 'Steak cru', description = "Un steak cru. Il lui manque juste du feu et de la patience." },
    { icon = 'sausage', name = 'sausage', label = 'Saucisse', description = "Une saucisse. Simple, bonne, et franchement drôle dans un hot-dog." },
    { icon = 'cola', name = 'cola', label = 'Cola', description = "Du cola. Ça pétille, ça sucre, ça ne promet rien côté santé." },
    { icon = 'sprunk_mix', name = 'sprunk_mix', label = 'Mix de sprunk', description = "Un mélange de Sprunk. Mélange maison, sans garantie." }
})
:Set('MaterialsObjects', {
    [MaterialTypes.TRAY] = {
        model = `prop_food_bs_tray_01`,
        dict = 'anim@heists@box_carry@',
        anim = 'idle',
        attachOptions = {
            offset = vec3(0.132, 0.002, 0.220),
            rotation = vec3(-3.581, -69.726, -48.441),
            boneTag = rageE.PedBoneTag.IK_L_Hand,
            rotOrder = rageE.EulerRotOrder.YXZ
        }
    },
    [MaterialTypes.EMPTY_CUP] = CUP_OBJECT_DATA,
    [MaterialTypes.FILLED_CUP] = CUP_OBJECT_DATA,
    [MaterialTypes.COOKED_STEAK] = {
        model = `bzzz_prop_fastfood_meat_a`,
        dict = 'anim@heists@humane_labs@finale@keycards',
        anim = 'ped_a_enter_loop',
        attachOptions = {
            offset = vec3(0.062, 0.003, 0.044),
            rotation = vec3(-70.215, 171.220, 36.816),
            boneTag = 0x8CBD,
            rotOrder = rageE.EulerRotOrder.YXZ
        }
    },
    [MaterialTypes.COOKED_FRIES] = {
        model = `bzzz_prop_fastfood_fries_a`,
        dict = 'amb@code_human_wander_drinking@male@base',
        anim = 'static',
        attachOptions = {
            offset = vec3(0.000, -0.000, 0.000),
            rotation = vec3(-0.811, 11.381, -115.071),
            boneTag = rageE.PedBoneTag.PH_R_Hand,
            rotOrder = rageE.EulerRotOrder.YXZ
        },
        trayOffset = vec3(0.2, -0.1, 0.07),
        placementZOffset = 0.06
    },
    [MaterialTypes.BURGER] = {
        model = `bzzz_prop_fastfood_cheeseburger_a`,
        dict = 'amb@code_human_wander_drinking@male@base',
        anim = 'static',
        attachOptions = {
            offset = vec3(-0.008, -0.007, 0.001),
            rotation = vec3(-74.151, -73.912, -70.393),
            boneTag = rageE.PedBoneTag.PH_R_Hand,
            rotOrder = rageE.EulerRotOrder.YXZ
        },
        trayOffset = vec3(0.0, 0.0, 0.02),
        placementZOffset = 0.02
    },
    [MaterialTypes.TAKE_AWAY_BAG] = {
        model = `prop_food_bs_bag_01`,
        dict = 'move_weapon@jerrycan@generic',
        anim = 'idle',
        attachOptions = {
            offset = vec3(0.3800, 0.0, -0.0300),
            rotation = vec3(0.0017365, -79.9999997, 110.0651988),
            boneTag = rageE.PedBoneTag.SKEL_R_Hand,
            rotOrder = rageE.EulerRotOrder.XZY
        },
        placementZOffset = 0.08
    }
})
:AddonField {
    type = 'list',
    name = 'Mapping',
    label = 'editor_label_restaurant_mapping',
    infoDesc = 'Vous devez choisir un mapping pour ce restaurant.',
    list = { 'Burger Shot', 'Burger Shot (Sandy)' },
    listValues = { 'burger_shot', 'burger_shot_sandy' },
    svCheck = function(societyId, jobExtra)
        local mappingId = jobExtra.AddonFields['Mapping']
        local schema = m.Schema('restaurant')
        local jobs = schema:GetJobsActive()
        for job in pairs(jobs) do
            if societyId and job:DbGetId() == societyId then
                goto skip
            end

            if job.extra.AddonFields and job.extra.AddonFields['Mapping'] == mappingId then
                return 'restaurant_mapping_already_linked'
            end

            ::skip::
        end

        return nil
    end
}
:AddonField { type = 'zone', name = 'TrayZone', label = 'editor_label_tray_zone', helpPrompt = { textLabel = 'get_material' } }
:AddonField { type = 'zone', name = 'Fridge', label = 'layouts.words.fridge', helpPrompt = { textLabel = 'access_fridge' } }
:AddonField { type = 'advanced_entity_spawn', name = 'RatingZone', label = 'editor_label_scoring_zone' }
:AddonField { type = 'advanced_entity_spawn', name = 'OfflineShop', label = 'editor_label_offline_shop' }
:Settings {
    icon = 'restaurant',
    description = 'editor_description_preparation_durations_product_effects_dispenser_prices',
    page = 'jobs.restaurant',
    fields = {
        { name = 'CupFillingDuration', label = 'editor_label_cup_filling_duration_ms', type = 'number', min = 0, section = 'editor_section_preparation', serverOnly = true },
        { name = 'SteakCookingDuration', label = 'editor_label_steak_cooking_duration_ms', type = 'number', min = 0, section = 'editor_section_preparation', serverOnly = true },
        { name = 'FriesCookingDuration', label = 'editor_label_fries_cooking_duration_ms', type = 'number', min = 0, section = 'editor_section_preparation', serverOnly = true },
        { name = 'MaxFriesPouringDuration', label = 'editor_label_maximum_fries_pouring_duration_ms', type = 'number', min = 0, section = 'editor_section_preparation' },
        {
            name = 'BurgerElements',
            label = 'editor_label_burger_composition',
            type = 'group',
            isArray = true,
            section = 'burger',
            fields = {
                { name = 'model', label = 'editor_label_object_model_2', type = 'string' },
                { name = 'offsetFromPreviousObject', label = 'editor_label_offset_from_the_previous_element', type = 'number' },
                { name = 'item', label = 'editor_label_item_consumed', type = 'string', optional = true },
                { name = 'label', label = 'editor_label_display_name', type = 'string', optional = true },
                { name = 'neededMaterialType', label = 'editor_label_required_equipment_worn', type = 'number', options = MATERIAL_TYPE_OPTIONS, optional = true },
            },
        },
        { name = 'TrayEatingDuration', label = 'editor_label_tray_consumption_duration_ms', type = 'number', min = 0, section = 'editor_section_consumption' },
        {
            name = 'StatusPerProducts',
            label = 'editor_label_needs_filled_per_product',
            type = 'group',
            isArray = true,
            help = 'editor_help_what_each_product_restores_in_hunger_or_thirst',
            section = 'editor_section_consumption',
            serverOnly = true,
            fields = {
                { name = 'product', label = 'layouts.words.product', type = 'number', options = MATERIAL_TYPE_OPTIONS },
                { name = 'type', label = 'editor_label_need', type = 'string', options = STATUS_OPTIONS },
                { name = 'amount', label = 'editor_label_points_returned', type = 'number', min = 0 },
            },
        },
        {
            name = 'SaleableItemsDefaultPrices',
            label = 'editor_label_default_product_prices',
            type = 'group',
            isArray = true,
            section = 'editor_section_dispenser',
            fields = {
                { name = 'item', label = 'editor_label_item', type = 'string' },
                { name = 'price', label = 'layouts.words.price', type = 'number', min = 0 },
            },
        },
        { name = 'PricesUpdateCooldown', label = 'editor_label_delay_between_two_price_edits_ms', type = 'number', min = 0, section = 'editor_section_dispenser', serverOnly = true },
        { name = 'PostersCountLimit', label = 'editor_label_maximum_number_of_posters', type = 'number', min = 0, section = 'editor_section_posters', serverOnly = true },
        { name = 'PosterUpdateCooldown', label = 'editor_label_delay_between_two_poster_edits_ms', type = 'number', min = 0, section = 'editor_section_posters', serverOnly = true },
        { name = 'FridgeMaxWeight', label = 'editor_label_maximum_fridge_weight', type = 'number', min = 0, section = 'editor_section_inventories', serverOnly = true },
        { name = 'OfflineShopMaxWeight', label = 'editor_label_maximum_dispenser_weight', type = 'number', min = 0, section = 'editor_section_inventories', serverOnly = true },
        { name = 'TakeAwayBagMaxWeight', label = 'editor_label_maximum_takeaway_bag_weight', type = 'number', min = 0, section = 'editor_section_inventories', serverOnly = true },
        { name = 'LockerMaxWeight', label = 'editor_label_locker_max_weight', type = 'number', min = 0, default = 300, section = 'editor_section_lockers', serverOnly = true },
        { name = 'LockerSlots', label = 'editor_label_locker_slots', type = 'number', min = 0, default = 60, section = 'editor_section_lockers', serverOnly = true },
    },
    migrate = function(cfg)
        local burgerElements = {}

        for i = 1, #(cfg.BurgerElements or {}) do
            local element = cfg.BurgerElements[i]
            local model = type(element.model) == 'string' and element.model or BURGER_MODEL_NAMES[element.model]

            if not model then
                IO.Warn(('Restaurant settings migration: unknown object model %s in BurgerElements, entry skipped'):format(tostring(element.model)))
            else
                burgerElements[#burgerElements + 1] = {
                    model = model,
                    offsetFromPreviousObject = element.offsetFromPreviousObject,
                    item = element.item,
                    label = element.label,
                    neededMaterialType = element.neededMaterialType,
                }
            end
        end

        local statuses = {}

        for materialType, status in pairs(cfg.StatusPerProducts or {}) do
            statuses[#statuses + 1] = { product = materialType, type = status.type, amount = status.amount }
        end

        table.sort(statuses, function(a, b)
            return a.product < b.product
        end)

        local prices = {}

        for itemName, price in pairs(cfg.SaleableItemsDefaultPrices or {}) do
            prices[#prices + 1] = { item = itemName, price = price }
        end

        table.sort(prices, function(a, b)
            return a.item < b.item
        end)

        return {
            CupFillingDuration = cfg.CupFillingDuration,
            SteakCookingDuration = cfg.SteakCookingDuration,
            FriesCookingDuration = cfg.FriesCookingDuration,
            MaxFriesPouringDuration = cfg.MaxFriesPouringDuration,
            BurgerElements = burgerElements,
            TrayEatingDuration = cfg.TrayEatingDuration,
            StatusPerProducts = statuses,
            SaleableItemsDefaultPrices = prices,
            PricesUpdateCooldown = cfg.PricesUpdateCooldown,
            PostersCountLimit = cfg.PostersCountLimit,
            PosterUpdateCooldown = cfg.PosterUpdateCooldown,
            FridgeMaxWeight = cfg.FridgeMaxWeight,
            OfflineShopMaxWeight = cfg.OfflineShopMaxWeight,
            TakeAwayBagMaxWeight = cfg.TakeAwayBagMaxWeight,
        }
    end,
}