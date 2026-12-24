--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('ui')

local visible = false

function m.IsTutoVisible()
    return visible
end

function m.ShowTuto(config)
    if visible then return end

    visible = true

    m.vueUi:Focus(true, false)
    m.vueUi:SendMessage({
        action = 'setInterfaceData',
        interfaceId = 'gameTuto',
        data = {
            visible = true,
            heading = config.heading or i18n('tutorial'),
            headingIcon = config.headingIcon or 'user',
            pages = config.pages
        }
    })
end

function m.HideTuto()
    if not visible then return end

    visible = false

    m.vueUi:Unfocus()
    m.vueUi:SendMessage({
        action = 'setInterfaceData',
        interfaceId = 'gameTuto',
        data = { visible = false },
    })
end

local UiReceivers <const> = {
    ['gameTuto_hideUI'] = function(_, cb)
        m.HideTuto()

        cb({})
    end
}

m:On('ready', function()
    m.vueUi:on('message', function(data, cb)
        local receiver <const> = UiReceivers[data.action]

        if receiver then
            receiver(data, cb)
        end
    end)
end)

if DEV then
    local DEMO_CONFIG <const> = {
        heading = 'Tutoriel : Laboratoires',
        headingIcon = 'user',
        pages = {
            {
                title = 'Accès au Laboratoire',
                content = {
                    {
                        type = 'container',
                        config = {
                            block = {
                                type = 'text',
                                text = "L'entrée du complexe souterrain est dissimulée derrière une fausse porte d'entrepôt dans le secteur industriel. La discrétion est primordiale pour ne pas éveiller les soupçons.",
                            },
                        },
                    },
                    {
                        type = 'container',
                        marginTop = 6,
                        fullWidth = true,
                        config = {
                            backgroundImage = 'https://w0.peakpx.com/wallpaper/806/329/HD-wallpaper-grand-theft-auto-grand-theft-auto-v.jpg',
                            cornerLabel = {
                                text = 'Vue de la porte blindée externe',
                                position = 'bottom-left',
                            },
                            height = 'md',
                        },
                    },
                    {
                        type = 'row',
                        marginTop = 6,
                        justify = 'center',
                        children = {
                            {
                                type = 'container',
                                grow = true,
                                config = {
                                    block = {
                                        type = 'step',
                                        title = 'Déverrouillage',
                                        icon = 'fingerprint',
                                        description = "Placez-vous face au digicode externe et intéragissez avec le lecteur d'empreintes biométrique.",
                                        emphasis = 80,
                                        keyHint = {
                                            before = 'Touche',
                                            key = 'E',
                                            after = 'pour la vérification.',
                                        },
                                    },
                                },
                            },
                            {
                                type = 'container',
                                grow = true,
                                config = {
                                    block = {
                                        type = 'step',
                                        title = "Règle d'or du serveur",
                                        icon = 'shield',
                                        description = "Il est formellement interdit de stationner un véhicule de gang devant la porte. Toute saisie policière entrainera la fermeture du point de farm pour 24h.",
                                        emphasis = 80,
                                    },
                                },
                            },
                        },
                    },
                },
            },
            {
                title = 'Protocole de Synthèse',
                content = {
                    {
                        type = 'container',
                        config = {
                            block = {
                                type = 'text',
                                text = "Une fois à l'intérieur, vous devrez manipuler des produits chimiques instables. Suivez l'ordre d'exécution à la lettre, étape par étape, pour éviter l'échec critique de la recette ou une explosion.",
                            },
                        },
                    },
                    {
                        type = 'container',
                        config = {
                            block = {
                                type = 'alert',
                                variant = 'danger',
                                title = 'Équipement de protection obligatoire',
                                description = "Achetez et équipez un masque à gaz depuis l'armurerie avant de lancer les machines. Sans masque, vous subirez des dégâts toxiques en continu.",
                            },
                        },
                    },
                    {
                        type = 'grid',
                        marginTop = 6,
                        columns = 2,
                        equalRows = true,
                        children = {
                            {
                                type = 'container',
                                grow = true,
                                config = {
                                    block = {
                                        type = 'numbered',
                                        number = 1,
                                        title = 'Chargement des cuves',
                                        description = "Approchez-vous du mélangeur central. Insérez 10x Pseudoéphédrine et 5x Lithium dans l'inventaire de la machine.",
                                        emphasis = 80,
                                    },
                                },
                            },
                            {
                                type = 'container',
                                grow = true,
                                config = {
                                    block = {
                                        type = 'numbered',
                                        number = 2,
                                        title = 'Mini-jeu de Pression',
                                        description = "Lancez la cuisson. Pendant les 3 prochaines minutes, maintenez l'aiguille de pression dans la zone verte en utilisant les valves. Une erreur fera chuter la qualité.",
                                        emphasis = 80,
                                    },
                                },
                            },
                            {
                                type = 'container',
                                grow = true,
                                config = {
                                    block = {
                                        type = 'numbered',
                                        number = 3,
                                        title = 'Mini-jeu de Température',
                                        description = "Une fois la cuisson terminée, maintenez la température dans la zone verte en ajustant le brûleur. Une surchauffe détruira le lot.",
                                        emphasis = 80,
                                    },
                                },
                            },
                            {
                                type = 'container',
                                grow = true,
                                config = {
                                    block = {
                                        type = 'numbered',
                                        number = 4,
                                        title = 'Récolte du produit',
                                        description = "Une fois le processus terminé, récupérez le produit final dans l'inventaire de la machine. Vérifiez la qualité avant de le vendre.",
                                        emphasis = 80,
                                    },
                                },
                            },
                        },
                    },
                },
            },
            {
                title = 'Organisation & Raccourcis',
                content = {
                    {
                        type = 'container',
                        config = {
                            block = {
                                type = 'text',
                                text = "Familiarisez-vous avec la topographie des lieux et maîtrisez vos commandes pour optimiser le rendement. Plus vous passerez de temps à faire de la bonne production, plus vous vendrez votre méthamphétamine plus cher.",
                            },
                        },
                    },
                    {
                        type = 'container',
                        marginTop = 6,
                        config = {
                            block = {
                                type = 'title',
                                title = "Topographie de l'espace de travail",
                            },
                        },
                    },
                    {
                        type = 'grid',
                        marginTop = 4,
                        columns = 2,
                        equalRows = true,
                        children = {
                            {
                                type = 'container',
                                config = {
                                    block = {
                                        type = 'media',
                                        image = 'https://picsum.photos/seed/cuisson/400/240',
                                        icon = 'flame',
                                        iconColor = 'warning',
                                        title = 'Secteur Cuisson (Zone Rouge)',
                                        description = "C'est ici que s'effectuent le mélange et la montée en pression. La zone est hautement toxique et instable. Restez concentré sur les jauges thermiques.",
                                    },
                                },
                            },
                            {
                                type = 'container',
                                config = {
                                    block = {
                                        type = 'media',
                                        image = 'https://picsum.photos/seed/emballage/400/240',
                                        icon = 'package',
                                        iconColor = 'info',
                                        title = 'Secteur Emballage (Zone Bleue)',
                                        description = "Une fois la cuisson terminée, amenez la marchandise ici. Vous pourrez y peser et conditionner le produit final en pochons prêts à la vente.",
                                    },
                                },
                            },
                        },
                    },
                    {
                        type = 'container',
                        marginTop = 6,
                        config = {
                            block = {
                                type = 'shortcuts',
                                title = 'Raccourcis indispensables',
                                icon = 'keyboard',
                                shortcuts = {
                                    { label = "Ouvrir l'inventaire de la cuve pour déposer les ingrédients", key = 'I' },
                                    { label = 'Relâcher manuellement la pression lors de la cuisson', key = 'MAINTENIR ALT' },
                                    { label = "Arrêt d'urgence (détruit la marchandise en cours)", key = 'G' },
                                },
                            },
                        },
                    },
                    {
                        type = 'container',
                        marginTop = 6,
                        config = {
                            block = {
                                type = 'alert',
                                variant = 'success',
                                title = 'Astuce de rentabilité',
                                description = "Astuce de vétéran : Si vous parvenez à maintenir la température de la cuve exactement à 82°C durant toute la phase de cuisson, la pureté du produit final \"Grade A\" vous offrira un bonus de revente de 15% auprès des PNJ.",
                            },
                        },
                    },
                },
            },
        },
    }

    SEED.AddCommand('gametuto', function()
        if m.IsTutoVisible() then
            m.HideTuto()
            return
        end

        m.ShowTuto(DEMO_CONFIG)
    end, nil, { everyone = true })
end
