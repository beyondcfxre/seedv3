--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("pets-shop-gta5")
local CFG = m:CFG()

local petsModule = Modules.Get("pets-gta5")
local paymentGateway = Modules.Get("payment-gateway-gta5")

local worldEditorMod = Modules.Get('world-editor')

local eco = Modules.Get('economy')

local ui = Modules.Get('ui')

local ERRORS <const> = {
    [0x1] = "Une erreur est survenue",
    [0x2] = "Vous n'avez pas assez d'argent pour acheter cet animal",
    [0x4] = "Le nom de votre animal est invalide",
}

function m.GetErrorMessage(errorCode)
    if errorCode == 0x3 then
        return ("Vous ne pouvez pas détenir plus de %i animaux"):format(CFG.MaxPetsPerCharacter)
    end

    return ERRORS[errorCode]
end

m.isFocusedOnExpositionPed = false

local function askForPetName(petLabel)
    local p = promise.new()
    local inputBox = SEED.Classes.InputBox(("Nom de votre %s:"):format(petLabel), { maxCharacters = 10 })
    if not inputBox then
        return
    end

    inputBox:on("confirmed", function(result)
        inputBox:Close()

        p:resolve(result)
    end)

    inputBox:on("cancelled", function()
        p:resolve(nil)
    end)

    local petName <const> = Citizen.Await(p)

    if not petName or #petName == 0 then
        GAME.Notification("Vous devez entrer un nom pour votre animal")
        return
    end

    if #petName < CFG.MinPetNameLength or #petName > CFG.MaxPetNameLength then
        GAME.Notification(("Le nom de votre animal doit contenir entre %i et %i caractères"):format(CFG.MinPetNameLength, CFG.MaxPetNameLength))
        return
    end

    if not m.ValidatePetName(petName) then
        GAME.Notification(m.GetErrorMessage(0x4))
        return
    end

    return petName
end

function m.NamePet(petDbId, petLabel, cb)
    local petName <const> = askForPetName(petLabel)
    if not petName then
        return
    end

    m:EmitServerCb("namePet", function(errorCode)
        if errorCode then
            GAME.Notification(m.GetErrorMessage(errorCode))
            return
        end

        cb(petName)
    end, petDbId, petName)
end

function m.GetPetNode(petNodeId)
    local manager = worldEditorMod.GetNodeManager('pets-shop-pets')
    return manager and manager:GetNode(petNodeId)
end

function m.OpenPetShopMenu(npc, petsToSell)
    if SEED.Classes.xMenu.IsAnyMenuOpened() then
        return
    end

    local p = promise.new()
    petsModule:TriggerServerCallback("retrieveOwnedPets", function(pets)
        p:resolve(pets)
    end)

    local playerPets = Citizen.Await(p)

    local menu <const> = SEED.Classes.xMenu("pet_shop", "Éleveur", "Animaux en vente", true, true)
    local giveBackMenu <const> = SEED.Classes.xMenu("pet_shop_give_back", "Restituer un animal", "Animaux possédés", true, true)

    menu:on("close", function(_, goingToMenu)
        if goingToMenu then return end
        npc:SetFocused(false)
    end)

    menu:AddSubmenu(giveBackMenu):SetIcon("undo-2"):SetRightText("➤")

    for i = 1, #petsToSell do
        local petNode = m.GetPetNode(petsToSell[i].pet)

        if petNode then
            local petPrice = eco.SA(petNode.price, eco.AT.LIFE_COSTS)

            menu:AddButton(("Acheter un %s"):format(petNode.label)):SetIcon("paw-print")
                :SetRightText(SEED.LocalizeCurrency(petPrice, "cash", true))
                :on("buttonPress", function()
                    paymentGateway.OpenPaymentMenu(petPrice, true, menu, function(paymentMethod)
                        if not paymentMethod then
                            return
                        end

                        Wait(0)
                        menu:Show(false, true)
                        local petName <const> = askForPetName(petNode.label)
                        menu:Show(true)

                        if not petName then
                            return
                        end

                        m:TriggerServerCallback("buyPet", function(errorCode)
                            if errorCode then
                                npc:PlaySpeech("GENERIC_FRIGHTENED_MED", "SPEECH_PARAMS_FORCE")
                                GAME.Notification(m.GetErrorMessage(errorCode))
                                return
                            end

                            menu:Show(false)
                            GAME.Notification("Achat ~g~effectué")
                            PlaySoundFrontend(-1, "Mission_Pass_Notify", "DLC_HEISTS_GENERAL_FRONTEND_SOUNDS")
                            ui.ShowSplash("Achat effectué", ("Vous êtes désormais l'heureux propriétaire d'un%s ~y~%s"):format(petNode.female and "e" or "", petNode.label), 7000)
                            npc:PlaySpeech("GENERIC_THANKS", "SPEECH_PARAMS_FORCE")
                        end, paymentMethod, petNode.uniqueId, petName)
                    end, true)
                end)
        end
    end

    for i = 1, #playerPets do
        local pet <const> = playerPets[i]

        if pet.isAtVeterinary then
            goto continue
        end

        giveBackMenu:AddButton(("%s (%s)"):format(pet.name, pet.petTypeLabel)):SetIcon("paw-print"):on("buttonPress", function()
            if pet.isDead then
                npc:PlaySpeech("GENERIC_FRIGHTENED_MED", "SPEECH_PARAMS_FORCE")
                GAME.Notification("Vous ne pouvez pas laisser un animal blessé à la SPCA")
                return
            end

            m:TriggerServerCallback("giveBackPet", function(errorCode, reward)
                if errorCode then
                    npc:PlaySpeech("GENERIC_FRIGHTENED_MED", "SPEECH_PARAMS_FORCE")
                    GAME.Notification(m.GetErrorMessage(errorCode))
                    return
                end

                npc:PlaySpeech("GENERIC_THANKS", "SPEECH_PARAMS_FORCE")
                GAME.Notification(("Vous empochez ~g~%s ~s~pour avoir rendu <b>%s</b>"):format(SEED.LocalizeCurrency(reward, "cash", true), pet.name))
                giveBackMenu:Show(false, true)
                npc:SetFocused(false)
            end, pet.dbId)
        end)
        :: continue ::
    end

    npc:SetFocused(true)
    menu:Show(true)
end
function m.OpenAdminGivePetMenu(targetId, parentMenu)
    local manager <const> = worldEditorMod.GetNodeManager("pets-shop-pets")
    if not manager then
        return
    end

    local petNodes <const> = {}
    local petCategories <const> = {}

    for _, petNode in pairs(manager:GetAllNodes()) do
        petNodes[#petNodes + 1] = petNode
        petCategories[petNode] = i18n(m.PET_CATEGORY_LABELS[petNode.category])
    end

    table.sort(petNodes, function(a, b)
        local categoryA <const>, categoryB <const> = petCategories[a], petCategories[b]

        if categoryA ~= categoryB then
            return categoryA < categoryB
        end

        return a.label < b.label
    end)

    local menu <const> = SEED.Classes.xMenu("pet_shop_admin_give", i18n("admin_give_pet"), i18n("admin_give_pet_subtitle"))
    local categoryMenus <const> = {}

    for i = 1, #petNodes do
        local petNode <const> = petNodes[i]
        local category <const> = petCategories[petNode]
        local categoryMenu = categoryMenus[category]

        if not categoryMenu then
            categoryMenu = SEED.Classes.xMenu("pet_shop_admin_give_" .. category, category, i18n("admin_give_pet_subtitle"))
            categoryMenus[category] = categoryMenu

            menu:AddSubmenu(categoryMenu):SetIcon(m.PET_CATEGORY_ICONS[petNode.category]):SetRightText("➤")
        end

        categoryMenu:AddButton(petNode.label):SetIcon(m.PET_CATEGORY_ICONS[petNode.category]):on("buttonPress", function()
            categoryMenu:Show(false, true)
            local petName <const> = askForPetName(petNode.label)
            categoryMenu:Show(true)

            if not petName then
                return
            end

            m:TriggerServerCallback("adminGivePet", function(errorCode)
                if errorCode then
                    GAME.Notification(m.GetErrorMessage(errorCode))
                    return
                end

                GAME.Notification(i18n("admin_pet_given", petNode.label, petName))
            end, targetId, petNode.uniqueId, petName)
        end)
    end

    parentMenu:SwitchTo(menu)
end
