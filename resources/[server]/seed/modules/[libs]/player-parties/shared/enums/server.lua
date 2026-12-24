local m = Modules.Get("player-parties")

if not m then
    return
end

m:OnStart(function()
    IO.Debug(("module %s: server bootstrap only"):format(m.name))
end)
