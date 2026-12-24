if IS_SERVER then
    SEED.TextEntries = {}

    local LABELS_LOCALES = {
        ['en'] = { 'en', 'en-au', 'en-ca', 'en-gb', 'en-in', 'en-nz', 'en-ph', 'en-us', 'en-za', 'en-zw' },
        ['fr'] = { 'fr', 'fr-be', 'fr-ca', 'fr-ch', 'fr-fr', 'fr-lu' },
        ['de'] = { 'de', 'de-at', 'de-be', 'de-ch', 'de-de', 'de-lu' },
        ['it'] = { 'it', 'it-ch', 'it-it' },
        ['ko'] = { 'ko', 'ko-kr' },
        ['pl'] = { 'pl', 'pl-pl' },
        ['pt'] = { 'pt', 'pt-br', 'pt-pt' },
        ['es'] = { 'es', 'es-es' },
        ['es-mx'] = {
            'es-ar', 'es-bo', 'es-cl', 'es-co', 'es-cr', 'es-do', 'es-ec', 'es-gt', 'es-hn', 'es-mx',
            'es-ni', 'es-pa', 'es-pe', 'es-pr', 'es-py', 'es-sv', 'es-us', 'es-uy', 'es-ve'
        }
    }

    local locale = GetConvar('locale', 'fr-FR'):lower()
    local code = nil

    for candidate, locales in pairs(LABELS_LOCALES) do
        for i = 1, #locales do
            if locales[i] == locale then
                code = candidate
                break
            end
        end

        if code then break end
    end

    if not code then
        IO.Warn(("game: no baked labels mapping for locale %s — defaulting to fr"):format(locale))
        code = 'fr'
    end

    local labelsFile = ('server/data/gta5/labels_texts/%s.dat'):format(code)
    local packed = Utils.LoadBinaryFile(CURRENT_RESOURCE, labelsFile)

    if not packed or #packed == 0 then
        IO.Warn(("game: %s missing — run `breakout bake-game-info +set gamename gta5` to generate it"):format(labelsFile))
    else
        local ok, labelsData = pcall(msgpack.unpack, packed)

        if not ok or type(labelsData) ~= 'table' or labelsData.v ~= 1 then
            IO.Warn(("game: %s is invalid or has an unsupported version — re-run `breakout bake-game-info`"):format(labelsFile))
        else
            for hash, text in pairs(labelsData.labels) do
                SEED.TextEntries[hash] = text
            end
        end
    end

    ---@diagnostic disable-next-line: duplicate-set-field
    function SEED.GetLabelText(label, removeFormattingChars)
        if not label then
            return nil
        end

        local labelText = SEED.TextEntries[ujoaat(label:lower())]
        if not labelText or labelText == '' or labelText == 'NULL' then
            return nil
        end

        return removeFormattingChars and labelText:gsub('µ', ' ') or labelText
    end

    function SEED.AddTextEntry(label, text)
        SEED.TextEntries[ujoaat(label:lower())] = text
    end

    function SEED.AddTextEntryByHash(hash, text)
        SEED.TextEntries[ujoaat(hash)] = text
    end
else
    ---@diagnostic disable-next-line: duplicate-set-field
    function SEED.GetLabelText(label, removeFormattingChars)
        if not label then
            return nil
        end

        local labelText = GetFilenameForAudioConversation(label)
        if not labelText or labelText == '' or labelText == 'NULL' then
            return nil
        end

        return removeFormattingChars and labelText:gsub('µ', ' ') or labelText
    end
end