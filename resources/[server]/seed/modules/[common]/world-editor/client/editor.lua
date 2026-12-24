--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('world-editor')
local Camera = m.Camera
local Editor = m.Editor
local LibraryPreview = m.LibraryPreview
local Markers = m.Markers
local Placement = m.Placement
local Preview = m.Preview
local PropPlacer = m.PropPlacer
local Settings = m.Settings

local ui = Modules.Get('ui')

local adminMod = Modules.Get('admin')

local editorOpen = false
local debugInfoRenderActive = false

local categoryActions = {}

function Editor.IsOpen()
    return editorOpen
end

function m.RegisterCategoryAction(category, action)
    categoryActions[category] = action
end

function Editor.RunCategoryAction(category)
    local action = categoryActions[category]

    if action then
        action()
    end
end

local function availableCategories()
    local available = {}

    for category in pairs(categoryActions) do
        available[category] = true
    end

    return available
end

function m.SetWorldEditorDisplay(state)
    if not ui.vueUi then
        return
    end

    if state then
        if not editorOpen then
            if adminMod.IsNoclipActive() then
                adminMod:Once('noclipStopped', function()
                    m.SetWorldEditorDisplay(true)
                end)

                ExecuteCommand('noclip')

                return
            end

            editorOpen = true
            ui.SetHudHiddenBy('world-editor', true)

            Camera.Attach()
        end

        Editor.SetInterfaceData({ visible = true, availableCategories = availableCategories() })
    else
        if editorOpen then
            editorOpen = false
            ui.SetHudHiddenBy('world-editor', false)

            m:EmitServer('closeWorldEditorSession')
            Placement.SetNodePicking(false)
            Placement.SetGizmoLocal(false)
            Markers.SetActive(false)
            Preview.ClearVisualization()
            Settings.ClearAllPreviews()
            Camera.Detach()
        end

        Editor.SetInterfaceData({ visible = false })
    end
end

function Editor.Close()
    Placement.StopMoveSession()
    Placement.EndLiveMove(true)
    Placement.CancelEntitySelection()
    PropPlacer.Stop()
    LibraryPreview.Clear()
    Preview.ClearAll()
    m.SetWorldEditorDisplay(false)
end

function Editor.OpenAtNode(nodeId)
    if not CPlayer.HasPermission('manage_world_editor') then
        return
    end

    Editor.AccessNode({ nodeId = nodeId, withNode = true }, function(result)
        if not result then
            GAME.Notification(i18n('world_editor_node_not_found_in_editor'))
            return
        end

        m.SetWorldEditorDisplay(true)
        Editor.SetInterfaceData(result)
    end)
end

m.RegisterCategoryAction('Info Debug', function()
    debugInfoRenderActive = not debugInfoRenderActive

    if not debugInfoRenderActive then
        return
    end

    m:Thread(function()
        local debugInfo = {}
        local debugInfoColor <const> = { 170, 170, 170, 255 }

        local function addDebugLine(text)
            debugInfo[#debugInfo + 1] = text
        end

        while debugInfoRenderActive do
            local Player = CPlayer()

            addDebugLine(string.format("player id : %d", Player.ID))
            addDebugLine(string.format("player server id : %d", Player.ServerID))
            addDebugLine(string.format("ped id : %d", Player.Ped))

            addDebugLine(string.format("ped coords : %s", Utils.Math.CoordsToReadableString(Player.Coords, true)))
            addDebugLine(string.format("ped rotation : %s", Utils.Math.CoordsToReadableString(GetEntityRotation(Player.Ped, 2), true)))
            addDebugLine(string.format("ped velocity : %s", Utils.Math.CoordsToReadableString(GetEntityVelocity(Player.Ped), true)))
            addDebugLine(string.format("ped speed : %.4f", GetEntitySpeed(Player.Ped)))

            addDebugLine(string.format("cam rotation : %s", Utils.Math.CoordsToReadableString(GetFinalRenderedCamRot(2), true)))

            addDebugLine(string.format("interior id : %d", GetInteriorFromEntity(Player.Ped)))

            GAME.DrawText(table.concat(debugInfo, '\n'), vec2(GAME.PxToVpX(10), 0.3), 0.35, 19, debugInfoColor)

            table.wipe(debugInfo)

            Wait(0)
        end
    end)
end)
