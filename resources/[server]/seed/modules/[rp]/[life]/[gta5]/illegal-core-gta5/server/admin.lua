local m = Modules.Get('illegal-core-gta5')

if not m then
    return
end

local NODE_TYPE <const> = 'organizations'
local FOLDER_LABEL <const> = 'Organisations illégales'
local FLAG_COLLECTION <const> = 'illegal_core'
local FLAG_ID <const> = 'defaultOrganizationsSeeded'

local DEFAULT_ORGANIZATIONS <const> = {
    {
        orgLabel = 'Families',
        faction = 'gang',
        colourIndex = 3,
        crewTag = 'GSF',
        recruiterModel = 'g_m_y_famca_01',
        recruiter = vector4(114.33, -1961.11, 20.95, 200.0),
        stash = vector4(85.92, -1959.42, 21.12, 320.0),
    },
    {
        orgLabel = 'Vagos',
        faction = 'gang',
        colourIndex = 4,
        crewTag = 'LSV',
        recruiterModel = 'g_m_y_mexgoon_01',
        recruiter = vector4(334.94, -2039.76, 21.07, 140.0),
        stash = vector4(343.52, -2028.06, 22.35, 230.0),
    },
    {
        orgLabel = 'The Lost MC',
        faction = 'organisation',
        colourIndex = 9,
        crewTag = 'LOST',
        recruiterModel = 'g_m_y_lost_01',
        recruiter = vector4(982.37, -103.07, 74.85, 225.0),
        stash = vector4(977.05, -104.06, 74.85, 40.0),
    },
    {
        orgLabel = 'Cartel Madrazo',
        faction = 'cartel',
        colourIndex = 7,
        crewTag = 'CTL',
        recruiterModel = 'g_m_m_mexboss_01',
        recruiter = vector4(1394.61, 1141.72, 114.61, 90.0),
        stash = vector4(1400.12, 1130.25, 114.33, 0.0),
    },
}

local function xyzw(v)
    return { x = v.x + 0.0, y = v.y + 0.0, z = v.z + 0.0, w = v.w + 0.0 }
end

local function ensureFolder(store)
    for id, folder in pairs(store.GetFolders() or {}) do
        if folder.name == FOLDER_LABEL then
            return folder.id or id
        end
    end

    local record = {
        id = DB.GenerateId(),
        name = FOLDER_LABEL,
        parentId = nil,
        permissions = {},
        version = 1,
        createdAt = os.time(),
        updatedAt = os.time(),
        createdBy = 'system',
    }

    store.SaveFolderRecord(record)
    return record.id
end

local function seed()
    local editor = Modules.Get('world-editor')
    local store = editor and editor.Store

    if not store or not store.ready or not DB or not DB.IsReady() then
        return false
    end

    local migrated = 0
    for _, node in ipairs(store.GetNodesOfType(NODE_TYPE) or {}) do
        local values = node.values or node

        if values.faction == 'mafia' then
            values.faction = 'organisation'
            node.version = (node.version or 1) + 1
            node.updatedAt = os.time()
            store.SaveNode(node)
            migrated = migrated + 1
        end
    end

    if migrated > 0 and editor.Init and editor.Init.Invalidate then
        editor.Init.Invalidate(NODE_TYPE)
    end
    if DB.Get(FLAG_COLLECTION, FLAG_ID) then
        return true
    end

    local existing = store.GetNodesOfType(NODE_TYPE) or {}
    local added = 0

    if #existing == 0 then
        local folderId = ensureFolder(store)

        for _, org in ipairs(DEFAULT_ORGANIZATIONS) do
            store.SaveNode({
                id = DB.GenerateId(),
                nodeType = NODE_TYPE,
                folderId = folderId,
                label = org.orgLabel,
                disabled = false,
                version = 1,
                values = {
                    orgLabel = org.orgLabel,
                    capacity = 3,
                    faction = org.faction,
                    colourIndex = org.colourIndex,
                    crewTag = org.crewTag,
                    recruiterModel = GetHashKey(org.recruiterModel) & 0xFFFFFFFF,
                    recruiter = xyzw(org.recruiter),
                    stash = xyzw(org.stash),
                },
                createdAt = os.time(),
                updatedAt = os.time(),
                createdBy = 'system',
                lastActor = 'system',
            })

            added = added + 1
        end
    end

    DB.Set(FLAG_COLLECTION, FLAG_ID, { id = FLAG_ID, at = os.time(), added = added })

    if added > 0 then
        if editor.Init and editor.Init.Invalidate then
            editor.Init.Invalidate(NODE_TYPE)
        end

        IO.Info(('illegal-core-gta5: %d default organization(s) added to the world editor'):format(added))
    end

    return true
end

CreateThread(function()
    local deadline = GetGameTimer() + 60000

    while GetGameTimer() < deadline do
        local ok, done = pcall(seed)

        if not ok then
            IO.Warn(('illegal-core-gta5: default organizations not added: %s'):format(tostring(done)))
            return
        end

        if done then
            return
        end

        Wait(500)
    end
end)
