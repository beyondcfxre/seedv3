local m = Modules.Get("vehicle-finder-gta5")

if not m then
    return
end

m:OnStart(function()
    IO.Debug(("module %s: server bootstrap only"):format(m.name))
end)
