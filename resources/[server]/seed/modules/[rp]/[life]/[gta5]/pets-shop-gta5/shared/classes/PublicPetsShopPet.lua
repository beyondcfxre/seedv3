--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('pets-shop-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicPetsShopPet = Class.Define('PublicPetsShopPet', { extends = worldEditorMod.WorldNode, manual = true })

m.PET_CATEGORIES = {
    DOG = "dog",
    PUPPY = "puppy",
    CAT = "cat",
    POULTRY = "poultry",
    EXOTIC = "exotic",
}

m.PET_CATEGORY_LABELS = {
    [m.PET_CATEGORIES.DOG] = "pet_category_dogs",
    [m.PET_CATEGORIES.PUPPY] = "pet_category_puppies",
    [m.PET_CATEGORIES.CAT] = "pet_category_cats",
    [m.PET_CATEGORIES.POULTRY] = "pet_category_poultry",
    [m.PET_CATEGORIES.EXOTIC] = "pet_category_exotic",
}

m.PET_CATEGORY_ICONS = {
    [m.PET_CATEGORIES.DOG] = "dog",
    [m.PET_CATEGORIES.PUPPY] = "bone",
    [m.PET_CATEGORIES.CAT] = "cat",
    [m.PET_CATEGORIES.POULTRY] = "bird",
    [m.PET_CATEGORIES.EXOTIC] = "paw-print",
}

function PublicPetsShopPet.GetEditorFields()
    return {
        {
            name = 'uniqueId',
            label = 'editor_label_unique_identifier',
            type = 'string',
        },
        {
            name = 'model',
            label = 'model',
            type = 'string',
        },
        {
            name = 'label',
            label = 'editor_label_display_name',
            type = 'string',
        },
        {
            name = "category",
            label = "category",
            type = "string",
            options = {
                { label = m.PET_CATEGORY_LABELS[m.PET_CATEGORIES.DOG], value = m.PET_CATEGORIES.DOG },
                { label = m.PET_CATEGORY_LABELS[m.PET_CATEGORIES.PUPPY], value = m.PET_CATEGORIES.PUPPY },
                { label = m.PET_CATEGORY_LABELS[m.PET_CATEGORIES.CAT], value = m.PET_CATEGORIES.CAT },
                { label = m.PET_CATEGORY_LABELS[m.PET_CATEGORIES.POULTRY], value = m.PET_CATEGORIES.POULTRY },
                { label = m.PET_CATEGORY_LABELS[m.PET_CATEGORIES.EXOTIC], value = m.PET_CATEGORIES.EXOTIC },
            },
        },
        {
            name = 'price',
            label = 'layouts.words.price',
            type = 'number',
            min = 0,
        },
        {
            name = 'female',
            label = 'editor_label_female',
            type = 'boolean',
            optional = true,
        },
        {
            name = 'interactingScenario',
            label = 'editor_label_scenario_interaction',
            type = 'string',
            optional = true,
        },
        {
            name = 'idlingScenario',
            label = 'editor_label_scenario_idle',
            type = 'string',
            optional = true,
        },
    }
end

function PublicPetsShopPet.GetEditorProperties()
    return {
        label = i18n('node_type_pets_shop_pets_label'),
        icon = 'pets',
        description = i18n('node_type_pets_shop_pets_description')
    }
end

m.PublicPetsShopPet = PublicPetsShopPet
worldEditorMod.RegisterNodeType('pets-shop-pets', PublicPetsShopPet)
