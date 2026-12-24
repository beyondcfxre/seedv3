local m = Modules.Get('admin')

if not m then
    return
end

local PERMISSION <const> = 'manage_jobs'

local jobsMenu, jobMenu, createMenu, schemaMenu, deleteMenu = nil, nil, nil, nil, nil
local schemas = {}

local createDraft = { name = nil, schemaIndex = 1 }

local function askText(title, options)
    local p = promise.new()
    local inputBox = SEED.Classes.InputBox(title, options or { type = 'text', maxCharacters = 48 })

    inputBox:on('confirmed', function(result)
        inputBox:Close()
        p:resolve(result)
    end)

    inputBox:on('cancelled', function()
        p:resolve(nil)
    end)

    return Citizen.Await(p)
end

local function notifyResult(err, successText)
    if err then
        GAME.Notification(('~r~%s'):format(tostring(err)))
        return false
    end

    if successText then
        GAME.Notification(successText)
    end

    return true
end

local function loadSchemas()
    local p = promise.new()

    m:EmitServerCb('jobs:getSchemas', function(list)
        p:resolve(list or {})
    end)

    schemas = Citizen.Await(p)
    return schemas
end

local function schemaLabels()
    local labels = {}

    for i = 1, #schemas do
        labels[i] = schemas[i].label
    end

    return labels
end

local refreshJobsMenu

local function openJobMenu(job)
    jobMenu:Reset()

    jobMenu:AddButton('Nom', 'Appuie pour renommer'):SetRightText(job.name):SetIcon('pencil'):on('buttonPress', function()
        local name = askText('Nouveau nom du métier')

        if not name or name == '' then
            return
        end

        m:EmitServerCb('jobs:rename', function(err)
            if notifyResult(err, ('Métier renommé en ~g~%s'):format(name)) then
                job.name = name
                openJobMenu(job)
            end
        end, job.id, name)
    end)

    local schemaIndex = 1

    for i = 1, #schemas do
        if schemas[i].name == job.schemaName then
            schemaIndex = i
        end
    end

    jobMenu:AddList('Type de métier', schemaLabels(), 'Change le type puis appuie pour valider', schemaIndex):SetIcon('briefcase'):on('buttonPress', function(listIndex)
        local schema = schemas[listIndex]

        if not schema or schema.name == job.schemaName then
            return
        end

        m:EmitServerCb('jobs:setSchema', function(err)
            if notifyResult(err, ('Type changé : ~g~%s'):format(schema.label)) then
                job.schemaName = schema.name
                job.schemaLabel = schema.label
            end
        end, job.id, schema.name)
    end)

    jobMenu:AddButton('Places maximum', 'Appuie pour changer (0 = illimité)'):SetRightText(job.maxSlots and tostring(job.maxSlots) or 'Illimité'):SetIcon('armchair'):on('buttonPress', function()
        local value = askText('Nombre de places (0 = illimité)', { type = 'number', maxCharacters = 4 })
        local capacity = tonumber(value)

        if not capacity then
            return
        end

        m:EmitServerCb('jobs:setCapacity', function(err)
            if notifyResult(err, 'Places mises à jour') then
                job.maxSlots = capacity > 0 and capacity or nil
                openJobMenu(job)
            end
        end, job.id, capacity)
    end)

    jobMenu:AddButton('Membres, grades et véhicules', 'Ouvre la fiche complète de la société'):SetRightText('➤'):SetIcon('users'):on('buttonPress', function()
        if not m.OpenSocietyMenu or not m.adminSocietyActionMenu then
            return
        end

        m.OpenSocietyMenu(job)
        jobMenu:SwitchTo(m.adminSocietyActionMenu)
    end)

    jobMenu:AddButton('ID', 'Appuie pour copier'):SetRightText(job.id):SetIcon('hash'):on('buttonPress', function()
        SEED.CopyToClipboard(job.id)
        GAME.Notification('ID du métier copié')
    end)

    jobMenu:AddButton('~r~Supprimer le métier', 'Supprime le métier et retire tous ses membres'):SetIcon('trash-2'):on('buttonPress', function()
        deleteMenu:Reset()
        deleteMenu:AddButton(('Supprimer définitivement « %s » ?'):format(job.name)):SetIcon('triangle-alert')
        deleteMenu:AddButton('~r~Oui, supprimer'):SetIcon('check'):on('buttonPress', function()
            m:EmitServerCb('jobs:delete', function(err)
                if notifyResult(err, ('Métier ~r~%s~s~ supprimé'):format(job.name)) then
                    deleteMenu:SwitchTo(jobsMenu)
                    refreshJobsMenu()
                end
            end, job.id)
        end)
        deleteMenu:AddButton('Non, annuler'):SetIcon('x'):on('buttonPress', function()
            deleteMenu:SwitchTo(jobMenu)
        end)
        deleteMenu:Refresh()
        jobMenu:SwitchTo(deleteMenu)
    end)

    jobMenu:Refresh()
end

local function openCreateMenu()
    createMenu:Reset()

    createMenu:AddButton('Nom du métier', 'Appuie pour saisir le nom'):SetRightText(createDraft.name or '...'):SetIcon('pencil'):on('buttonPress', function()
        local name = askText('Nom du métier (ex : LSPD)')

        if name and name ~= '' then
            createDraft.name = name
            openCreateMenu()
        end
    end)

    createMenu:AddList('Type de métier', schemaLabels(), 'Le modèle de métier (police, ambulance, mécano...)', createDraft.schemaIndex):SetIcon('briefcase'):on('listChange', function(listIndex)
        createDraft.schemaIndex = listIndex
    end)

    createMenu:AddButton('~g~Créer le métier'):SetIcon('check'):on('buttonPress', function()
        local schema = schemas[createDraft.schemaIndex]

        if not createDraft.name or createDraft.name == '' then
            GAME.Notification('~r~Saisis d\'abord un nom.')
            return
        end

        if not schema then
            GAME.Notification('~r~Choisis un type de métier.')
            return
        end

        m:EmitServerCb('jobs:create', function(err, job)
            if not notifyResult(err, ('Métier ~g~%s~s~ créé (%s)'):format(createDraft.name, schema.label)) then
                return
            end

            createDraft.name = nil
            createDraft.schemaIndex = 1

            refreshJobsMenu()

            if job then
                openJobMenu(job)
                createMenu:SwitchTo(jobMenu)
            else
                createMenu:SwitchTo(jobsMenu)
            end
        end, createDraft.name, schema.name)
    end)

    createMenu:Refresh()
end

refreshJobsMenu = function()
    m:EmitServerCb('jobs:getList', function(jobs)
        jobsMenu:Reset(true)

        jobsMenu:AddButton('~g~Créer un métier'):SetRightText('➤'):SetIcon('plus'):SetPinned(true):on('buttonPress', function()
            if #schemas == 0 then
                loadSchemas()
            end

            openCreateMenu()
            jobsMenu:SwitchTo(createMenu)
        end)

        jobs = jobs or {}

        if #jobs == 0 then
            jobsMenu:AddButton('Aucun métier pour le moment'):SetIcon('inbox')
        end

        for i = 1, #jobs do
            local job = jobs[i]
            local label = ('%s (%d%s)'):format(job.name, job.membersCount or 0, job.maxSlots and ('/' .. job.maxSlots) or ' membres')

            jobsMenu:AddButton(label, ('Type : %s'):format(job.schemaLabel or 'Aucun')):SetRightText('➤'):SetIcon('briefcase'):on('buttonPress', function()
                if #schemas == 0 then
                    loadSchemas()
                end

                openJobMenu(job)
                jobsMenu:SwitchTo(jobMenu)
            end)
        end

        jobsMenu:Refresh()
    end)
end

m:On('adminMenuCreated', function()
    jobsMenu = SEED.Classes.xMenu('admin_jobs_management_menu', 'Gestion des métiers', 'Liste des métiers')
    jobsMenu:SetSearchable(true, 'Rechercher un métier')
    jobMenu = SEED.Classes.xMenu('admin_job_management_menu', 'Métier', 'Actions')
    createMenu = SEED.Classes.xMenu('admin_job_create_menu', 'Créer un métier', 'Nouveau métier')
    deleteMenu = SEED.Classes.xMenu('admin_job_delete_menu', 'Confirmation', '')

    m.adminServerManagementMenu:AddButton('Gestion des métiers'):SetRightText('➤'):SetIcon('briefcase'):on('buttonPress', function()
        if not CPlayer.HasPermission(PERMISSION) then
            GAME.Notification(i18nU('no_access_functionality'))
            return
        end

        m.adminServerManagementMenu:SwitchTo(jobsMenu)
        loadSchemas()
        refreshJobsMenu()
    end)
end)
