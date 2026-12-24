local resourcesStartOrder = {}

AddEventHandler("onResourceStop", function(resourceName)
    for i = 1, #resourcesStartOrder do
        if resourcesStartOrder[i] == resourceName then
            table.remove(resourcesStartOrder, i)
            break
        end
    end
end)

AddEventHandler("onResourceStarting", function(resourceName)
    for i = 1, #resourcesStartOrder do
        if resourcesStartOrder[i] == resourceName then
            table.remove(resourcesStartOrder, i)
            break
        end
    end

    resourcesStartOrder[#resourcesStartOrder + 1] = resourceName
end)

for resIdx = 0, GetNumResources() - 1 do
    local resourceName = GetResourceByFindIndex(resIdx)
    local resourceState = GetResourceState(resourceName)

    if resourceState == "started" or resourceState == "starting" then
        resourcesStartOrder[#resourcesStartOrder + 1] = resourceName
    end
end

exports("getResourcesStartOrder", function()
    return resourcesStartOrder
end)
