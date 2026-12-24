--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('rage-menu')

function m.PlaySound(Library, Sound, IsLooped)
    if IsLooped then
        CreateThread(function()
            local audioId = GetSoundId()
            PlaySoundFrontend(audioId, Sound, Library, true)
            Wait(0)
            StopSound(audioId)
            ReleaseSoundId(audioId)
        end)
    else
        PlaySoundFrontend(-1, Sound, Library, true)
    end
end

function m.RenderRectangle(X, Y, Width, Height, R, G, B, A)
    X, Y, Width, Height = (tonumber(X) or 0) / 1920, (tonumber(Y) or 0) / 1080, (tonumber(Width) or 0) / 1920, (tonumber(Height) or 0) / 1080
    DrawRect(X + Width * 0.5, Y + Height * 0.5, Width, Height, tonumber(R) or 255, tonumber(G) or 255, tonumber(B) or 255, tonumber(A) or 255)
end

function m.RenderSpriteRectangle(dict, name, X, Y, Width, Height, u1, v1, u2, v2, heading, R, G, B, A)
    X, Y, Width, Height = (tonumber(X) or 0) / 1920, (tonumber(Y) or 0) / 1080, (tonumber(Width) or 0) / 1920, (tonumber(Height) or 0) / 1080
    DrawSpriteUv(dict, name, X + Width * 0.5, Y + Height * 0.5, Width, Height, u1 + 0.0, v1 + 0.0, u2 + 0.0, v2 + 0.0, heading or 0.0, tonumber(R) or 255, tonumber(G) or 255, tonumber(B) or 255, tonumber(A) or 255)
end

function m.RenderSprite(TextureDictionary, TextureName, X, Y, Width, Height, Heading, R, G, B, A)
    X, Y, Width, Height = (tonumber(X) or 0.0) / 1920, (tonumber(Y) or 0.0) / 1080, (tonumber(Width) or 0.0) / 1920, (tonumber(Height) or 0.0) / 1080

    if not HasStreamedTextureDictLoaded(TextureDictionary) then
        RequestStreamedTextureDict(TextureDictionary, false)
    end

    DrawSprite(TextureDictionary, TextureName, X + Width * 0.5, Y + Height * 0.5, Width, Height, Heading or 0.0, tonumber(R) or 255, tonumber(G) or 255, tonumber(B) or 255, tonumber(A) or 255)
end

function m.MeasureStringWidth(str, font, scale)
    BeginTextCommandWidth("CELL_EMAIL_BCON")
    m.AddText(str)
    SetTextFont(font or 0)
    SetTextScale(1.0, scale + 0.0 or 0.0)
    return EndTextCommandGetWidth(true) * 1920
end

function m.GetCharacterCount(Str)
    local Chars = 0

    for Char in Str:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
        Chars = Chars + 1
    end

    return Chars
end

function m.AddText(Text)
    local Characters = m.GetCharacterCount(Text)

    if Characters < 100 then
        AddTextComponentSubstringPlayerName(Text)
    else
        local StringsNeeded = (Characters % 100 == 0) and Characters / 100 or (Characters / 100) + 1

        for i = 0, StringsNeeded do
            AddTextComponentSubstringPlayerName(Text:sub(i * 100, (i * 100) + 100))
        end
    end
end

function m.GetLineCount(Text, X, Y, Font, Scale, R, G, B, A, Alignment, DropShadow, Outline, WordWrap)
    Text = tostring(Text)
    X = (tonumber(X) or 0) / 1920
    Y = (tonumber(Y) or 0) / 1080
    Font = Font or 0
    Scale = Scale or 0.0
    R, G, B, A = R or 255, G or 255, B or 255, A or 255
    WordWrap = WordWrap or 0

    SetTextFont(Font)
    SetTextScale(1.0, Scale)
    SetTextColour(R, G, B, A)

    if DropShadow then
        SetTextDropShadow()
    end

    if Outline then
        SetTextOutline()
    end

    if Alignment then
        if Alignment == "Center" then
            SetTextCentre(true)
        elseif Alignment == "Right" then
            SetTextRightJustify(true)
        end
    end

    if WordWrap ~= 0 then
        if Alignment == "Center" then
            SetTextWrap(X - ((WordWrap / 1920) / 2), X + ((WordWrap / 1920) / 2))
        elseif Alignment == "Right" then
            SetTextWrap(0.0, X)
        else
            SetTextWrap(X, X + (WordWrap / 1920))
        end
    else
        if Alignment == "Right" then
            SetTextWrap(0.0, X)
        end
    end

    BeginTextCommandLineCount("CELL_EMAIL_BCON")
    m.AddText(Text)
    return EndTextCommandGetLineCount(X, Y)
end

function m.RenderText(Text, X, Y, Font, Scale, R, G, B, A, Alignment, DropShadow, Outline, WordWrap)
    Text = tostring(Text)
    X = (tonumber(X) or 0) / 1920
    Y = (tonumber(Y) or 0) / 1080
    Font = Font or 0
    Scale = Scale or 0.0
    R, G, B, A = R or 255, G or 255, B or 255, A or 255
    WordWrap = WordWrap or 0

    SetTextFont(Font)
    SetTextScale(1.0, Scale)
    SetTextColour(R, G, B, A)

    if DropShadow then
        SetTextDropShadow()
    end

    if Outline then
        SetTextOutline()
    end

    if Alignment then
        if Alignment == m.Enums.ALIGNMENT_CENTER then
            SetTextCentre(true)
        elseif Alignment == m.Enums.ALIGNMENT_RIGHT then
            SetTextRightJustify(true)
        end
    end

    if WordWrap ~= 0 then
        if Alignment == m.Enums.ALIGNMENT_CENTER then
            SetTextWrap(X - ((WordWrap / 1920) / 2), X + ((WordWrap / 1920) / 2))
        elseif Alignment == m.Enums.ALIGNMENT_RIGHT then
            SetTextWrap(0.0, X)
        else
            SetTextWrap(X, X + (WordWrap / 1920))
        end
    else
        if Alignment == m.Enums.ALIGNMENT_RIGHT then
            SetTextWrap(0.0, X)
        end
    end

    BeginTextCommandDisplayText("CELL_EMAIL_BCON")
    m.AddText(Text)
    EndTextCommandDisplayText(X, Y)
end