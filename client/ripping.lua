local LOOK = { 0, 1, 2, 26 }
local BLOCK = 'whip_parkingmeterrobbery:rip'
local GIVE_UP = 130000
local BLEND_OUT = 3.0
local LET_GO_EARLY = 330
local at = nil

local function letGo()
    if not at then return end
    local ped = at.ped
    at = nil
    StopAnimTask(ped, RipGame.dict, RipGame.tug, BLEND_OUT)
    StopAnimTask(ped, RipGame.dict, RipGame.rip, BLEND_OUT)
    Whip.core:ReleasePlayerPed(BLOCK)
    Whip.core:UnblockControls(BLOCK)
    RemoveAnimDict(RipGame.dict)
end

RegisterNetEvent('whip_parkingmeterrobbery:tug', function(x, y, z)
    if at then return end
    local e, h, model = Opened.find(vector3(x, y, z))
    if not e or not Whip.core:LoadAnimDict(RipGame.dict) then return end
    local ped = PlayerPedId()
    local me = { ped = ped }
    at = me
    local s = RipGame.standAt
    local spot = GetOffsetFromEntityInWorldCoords(e, Geo.heads[model][h] + s.x, s.y, s.z)
    ClearPedTasksImmediately(ped)
    SetEntityCoordsNoOffset(ped, spot.x, spot.y, spot.z, false, false, false)
    SetEntityHeading(ped, GetEntityHeading(e) + 180.0)
    Whip.core:BlockControls(BLOCK, { all = true, except = LOOK })
    Whip.core:HoldPlayerPed(BLOCK, { frozen = true })
    TaskPlayAnim(ped, RipGame.dict, RipGame.tug, 4.0, 4.0, -1, 1, 0.0, false, false, false)
    SetTimeout(GIVE_UP, function()
        if at == me then letGo() end
    end)
end)

RegisterNetEvent('whip_parkingmeterrobbery:rip', function()
    local me = at
    if not me then return end
    TaskPlayAnim(me.ped, RipGame.dict, RipGame.rip, 6.0, BLEND_OUT, -1, 0, 0.0, false, false, false)
    Wait(math.max(0, math.floor(GetAnimDuration(RipGame.dict, RipGame.rip) * 1000) - LET_GO_EARLY))
    if at == me then letGo() end
end)

RegisterNetEvent('whip_parkingmeterrobbery:letGo', letGo)

AddEventHandler('onResourceStop', function(resource)
    if resource == GetCurrentResourceName() then letGo() end
end)
