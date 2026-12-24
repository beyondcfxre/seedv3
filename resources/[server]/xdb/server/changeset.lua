local Changeset = {}
Changeset.entries = {}
Changeset.maxEntries = 1000

function Changeset.Record(tableName, operation, recordId, data)
    local entry = {
        id = #Changeset.entries + 1,
        table = tableName,
        operation = operation,
        recordId = recordId,
        data = data,
        timestamp = os.time(),
    }

    table.insert(Changeset.entries, entry)

    if #Changeset.entries > Changeset.maxEntries then
        table.remove(Changeset.entries, 1)
    end

    return entry.id
end

function Changeset.GetSince(sinceId)
    local results = {}
    for i = 1, #Changeset.entries do
        if Changeset.entries[i].id > sinceId then
            table.insert(results, Changeset.entries[i])
        end
    end
    return results
end

function Changeset.Clear()
    Changeset.entries = {}
end

exports('ChangesetRecord', Changeset.Record)
exports('ChangesetGetSince', Changeset.GetSince)
exports('ChangesetClear', Changeset.Clear)
