--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local lib = {}

function lib.attr(node, name)
    local attrs = node and node.attrs
    return attrs and attrs[name] or nil
end

function lib.child(node, tag)
    local kids = node and node.kids
    if kids then
        for i = 1, #kids do
            if kids[i].tag == tag then return kids[i] end
        end
    end
    return nil
end

function lib.children(node, tag)
    local out = {}
    local kids = node and node.kids
    if kids then
        for i = 1, #kids do
            local kid = kids[i]
            if tag == nil or kid.tag == tag then out[#out + 1] = kid end
        end
    end
    return out
end

function lib.text(node)
    return node and node.text or nil
end

function lib.childText(node, tag)
    local kids = node and node.kids
    if kids then
        for i = 1, #kids do
            local kid = kids[i]
            if kid.tag == tag then return kid.text end
        end
    end
    return nil
end

function lib.value(node, tag)
    local kids = node and node.kids
    if kids then
        for i = 1, #kids do
            local kid = kids[i]
            if kid.tag == tag then
                local attrs = kid.attrs
                return attrs and attrs.value or nil
            end
        end
    end
    return nil
end

function lib.num(node, tag)
    return tonumber(lib.value(node, tag))
end

function lib.boolean(node, tag)
    return lib.value(node, tag) == 'true'
end

function lib.ref(node, tag)
    local kids = node and node.kids
    if kids then
        for i = 1, #kids do
            local kid = kids[i]
            if kid.tag == tag then
                local attrs = kid.attrs
                return attrs and attrs.ref or nil
            end
        end
    end
    return nil
end

return lib
