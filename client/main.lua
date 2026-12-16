local function headBehind(entity, model)
    local at = GetOffsetFromEntityGivenWorldCoords(entity, GetEntityCoords(PlayerPedId()))
    if at.y < 0.0 then return nil end
    local best, bestD
    for h, x in ipairs(Geo.heads[model]) do
        local d = math.abs(at.x - x)
        if not bestD or d < bestD then best, bestD = h, d end
    end
    return best
end

local modelName = Meters.modelOf

Whip.register(function()
    Whip.core:AddAction({
        id          = 'meter',
        at          = { model = Config.Models, offset = vector3(0.0, 0.06, 0.95) },
        reach       = Config.Reach,
        label       = 'Pick the lock',
        icon        = 'lockpick',
        canInteract = function(ctx)
            local entity = ctx.entity
            if not entity or not DoesEntityExist(entity) then return false end
            local model = modelName(entity)
            if not model or HasObjectBeenBroken(entity) then return false end
            local h = headBehind(entity, model)
            local box = h and Opened.boxAt(Meters.lockAt(entity, model, h))
            if box == 'gone' then return false, 'It is empty' end
            if box then return false end
            return true
        end,
        onSelect    = function(ctx)
            local entity = ctx.entity
            if not entity or not DoesEntityExist(entity) then return end
            local model = modelName(entity)
            local h = model and headBehind(entity, model)
            if not h then
                Whip.core:Notify('Go round to the back of the meter', 'error')
                return
            end
            local lock = Meters.lockAt(entity, model, h)
            Picking.target = { entity = entity, model = model, h = h, at = GetGameTimer() }
            TriggerServerEvent('whip_parkingmeterrobbery:pick', lock.x, lock.y, lock.z)
        end,
    })

    Whip.core:AddAction({
        id          = 'coinbox',
        at          = { model = Config.Models, offset = vector3(0.0, 0.16, 0.87) },
        reach       = Config.Reach,
        label       = 'Rip out the coin box',
        icon        = 'pickup',
        canInteract = function(ctx)
            local entity = ctx.entity
            if not entity or not DoesEntityExist(entity) then return false end
            local model = modelName(entity)
            if not model or HasObjectBeenBroken(entity) then return false end
            local h = headBehind(entity, model)
            if not h then return false end
            local box = Opened.boxAt(Meters.lockAt(entity, model, h))
            if box == 'out' then return true end
            if box == 'tug' or box == 'rip' then return false, 'Someone is at it' end
            return false
        end,
        onSelect    = function(ctx)
            local entity = ctx.entity
            if not entity or not DoesEntityExist(entity) then return end
            local model = modelName(entity)
            local h = model and headBehind(entity, model)
            if not h then return end
            local lock = Meters.lockAt(entity, model, h)
            TriggerServerEvent('whip_parkingmeterrobbery:rip', lock.x, lock.y, lock.z)
        end,
    })
end)
