--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if not DEV then
    return
end

local failures = {}

local function expect(cond, msg)
    if not cond then
        failures[#failures + 1] = '  - ' .. msg
    end
end

expect(Utils.IsValidUrl('https://youtube.com/watch?v=abc', 'https', 'youtube.com'), 'the bare domain is accepted')
expect(Utils.IsValidUrl('https://www.youtube.com/watch?v=abc', 'https', 'youtube.com'), 'a subdomain is accepted by default')
expect(Utils.IsValidUrl('https://WWW.YouTube.com/watch?v=abc', 'https', 'youtube.com'), 'the host is compared without case')
expect(not Utils.IsValidUrl('https://www.youtube.com/x', 'https', 'youtube.com', false), 'subdomain = false refuses a subdomain')
expect(Utils.IsValidUrl('https://r2.fivemanage.com/x.png', 'https', 'fivemanage.com', 'r2'), 'a named subdomain is accepted')
expect(not Utils.IsValidUrl('https://fivemanage.com/x.png', 'https', 'fivemanage.com', 'r2'), 'a named subdomain is required')
expect(not Utils.IsValidUrl('https://evil.tld/youtube.com/a.mp3', 'https', 'youtube.com'), 'the domain in the path is not the host')
expect(not Utils.IsValidUrl('https://evil.tld/youtuXbe/a.mp3', 'https', 'youtu.be'), 'the dot of the domain is not a wildcard')
expect(not Utils.IsValidUrl('https://youtu-be/<img src=x onerror=1>', 'https', 'youtu.be'), 'a lookalike host is refused')
expect(not Utils.IsValidUrl('https://notyoutube.com/x', 'https', 'youtube.com'), 'a host that only ends like the domain is refused')
expect(not Utils.IsValidUrl('https://youtube.com@evil.tld/x', 'https', 'youtube.com'), 'userinfo does not pass as the host')
expect(not Utils.IsValidUrl('https://youtube.com:8443/x', 'https', 'youtube.com'), 'a port is refused')
expect(not Utils.IsValidUrl('http://youtube.com/x', 'https', 'youtube.com'), 'the protocol is checked')
expect(not Utils.IsValidUrl('https://youtube.com', 'https', 'youtube.com'), 'a URL without a path is refused, as before')
expect(not Utils.IsValidUrl({ 'https://youtube.com/x' }, 'https', 'youtube.com'), 'a non-string is refused, not an error')
expect(not Utils.IsValidUrl(nil, 'https', 'youtube.com'), 'nil is refused, not an error')

expect(Utils.IsValidMediaUrl('https://i.ibb.co/abcdefgh/abcdefgh.png'), 'an ibb image is accepted')
expect(Utils.IsValidMediaUrl('https://i.goopics.net/abcdefghij.jpg'), 'a goopics image is accepted')
expect(not Utils.IsValidMediaUrl('https://i-ibb.co/abcdefgh/abcdefgh.png'), 'a lookalike of ibb is refused')
expect(not Utils.IsValidMediaUrl('https://iaibb.co/abcdefgh/abcdefghi.png'), 'another lookalike of ibb is refused')
expect(not Utils.IsValidMediaUrl('https://i.goopicsXnet/abcdefghijk.jpg'), 'a lookalike of goopics is refused')
expect(not Utils.IsValidMediaUrl('https://i.ibb.co/abcdefgh/abcdefghXpng'), 'the extension needs its dot')
expect(not Utils.IsValidMediaUrl({}), 'a non-string is refused, not an error')

if #failures == 0 then
    IO.Info('Utils.test: passed')
else
    IO.Error('Utils.test: failed\n' .. table.concat(failures, '\n'))
end
