local GAME = 'whip_parkingmeterrobbery.pins'
local OPEN_KEY = 'whip_parkingmeterrobbery:open'

local locks = {}
local lastRob = {}
local picking = {}
local openLocks = {}
local ripping = {}
local nextId = 0

local CELL = 32.0
local LOCK_SIDE = 0.30
local LOCK_LOW, LOCK_HIGH = 0.75, 1.05
local SAME_HEAD = 0.20

local grid = {}
for i, s in ipairs(MeterSpots) do
    local key = math.floor(s[1] / CELL) .. ':' .. math.floor(s[2] / CELL)
    grid[key] = grid[key] or {}
    grid[key][#grid[key] + 1] = i
end

local function meterAt(x, y, z)
    local cx, cy = math.floor(x / CELL), math.floor(y / CELL)
    local best, bestD = nil, LOCK_SIDE * LOCK_SIDE
    for gx = cx - 1, cx + 1 do
        for gy = cy - 1, cy + 1 do
            for _, i in ipairs(grid[gx .. ':' .. gy] or {}) do
                local s = MeterSpots[i]
                local dx, dy, dz = s[1] - x, s[2] - y, z - s[3]
                local d = dx * dx + dy * dy
                if d <= bestD and dz >= LOCK_LOW and dz <= LOCK_HIGH then best, bestD = i, d end
            end
        end
    end
    if best then return best, MeterSpots[best][4] end
    if Config.KnownMetersOnly then return nil end
    return ('%d:%d:%d'):format(math.floor(x * 2), math.floor(y * 2), math.floor(z * 2)), 1
end

local function claim(meter, heads, x, y, z)
    local list = locks[meter] or {}
    for _, l in ipairs(list) do
        local dx, dy, dz = l.x - x, l.y - y, l.z - z
        if heads == 1 or dx * dx + dy * dy + dz * dz < SAME_HEAD * SAME_HEAD then
            return nil, l.busy and 'Someone is already at this meter' or 'This meter is empty'
        end
    end
    if #list >= heads then return nil, 'This meter is empty' end
    local lock = { x = x, y = y, z = z, busy = true }
    list[#list + 1] = lock
    locks[meter] = list
    return lock
end

local function free(meter, lock)
    local list = locks[meter]
    if not list then return end
    for i, l in ipairs(list) do
        if l == lock then table.remove(list, i) break end
    end
    if #list == 0 then locks[meter] = nil end
end

local function reach()
    return Config.Reach + 2.5
end

local function stillNear(source, x, y, z)
    local ped = GetPlayerPed(source)
    if ped == 0 then return false end
    return #(GetEntityCoords(ped) - vector3(x, y, z)) <= reach()
end

local function publish()
    GlobalState[OPEN_KEY] = openLocks
end

local function showOpen(meter, lock)
    nextId = nextId + 1
    local id = tostring(nextId)
    openLocks[id] = { x = lock.x, y = lock.y, z = lock.z, box = 'out' }
    publish()
    SetTimeout(Config.MeterCooldown * 1000, function()
        openLocks[id] = nil
        free(meter, lock)
        publish()
    end)
end

local BEEP = ('@%s/sounds/meter_beep.ogg'):format(GetCurrentResourceName())
local warned = false

local function alarm(lock, heads, bucket)
    local A = Config.Alarm
    if not (A and A.Enabled) then return end
    local key, why = Whip.voice('CreateWorldVoice', {
        name   = 'Parking meter alarm',
        at     = { coords = vector3(lock.x, lock.y, lock.z),
                   model = heads > 1 and 'prop_parknmeter_02' or 'prop_parknmeter_01' },
        range  = math.floor(math.max(2, math.min(300, A.Range))),
        bucket = bucket,
        music  = true,
    })
    if not key then
        if not warned then print(('[whip_parkingmeterrobbery] no meter alarm: %s'):format(tostring(why))) end
        warned = true
        return
    end
    local v = math.max(0, math.min(200, A.Volume)) / 100
    if math.abs(v - 1.0) > 0.001 then
        local db = v > 0.001 and math.max(-60, 20 * math.log(v, 10)) or -60
        Whip.voice('SetWorldVoiceSound', key, { { 'gain', db = db } })
    end
    local played, pwhy = Whip.voice('PlayWorldVoice', key, BEEP, function() end, { loop = true, music = true })
    if not played then
        print(('[whip_parkingmeterrobbery] the meter alarm did not play: %s'):format(tostring(pwhy)))
        Whip.voice('RemoveWorldVoice', key)
        return
    end
    SetTimeout(math.floor(math.max(1, A.Seconds) * 1000), function()
        Whip.voice('StopWorldVoice', key, 800)
        SetTimeout(1500, function() Whip.voice('RemoveWorldVoice', key) end)
    end)
end

local MATCH = 0.12
local function openAt(x, y, z)
    for id, o in pairs(openLocks) do
        local dx, dy, dz = o.x - x, o.y - y, o.z - z
        if dx * dx + dy * dy + dz * dz < MATCH * MATCH then return id, o end
    end
end

local ITEM = RipGame.item

local WHY = {
    timeout   = 'Too slow: the lock is still shut',
    ['too fast'] = 'Something went wrong with the lock',
    busy      = 'Finish what you are doing first',
}

Whip.skillCheckGame(GAME, {
    label  = 'Pin lock (parking meter)',
    desc   = 'Lift every pin to the shear line with a pick while holding tension.',
    levels = {
        easy   = { minMs = 4000, timeoutMs = 120000 },
        medium = { minMs = 4500, timeoutMs = 120000 },
        hard   = { minMs = 5000, timeoutMs = 120000 },
    },
    canStart = function(source)
        if not picking[source] then return false, 'Only at a parking meter' end
        return true
    end,
})

Whip.register(function()
    Whip.core:RegisterItem(ITEM, {
        name   = 'Coin box',
        desc   = "A parking meter's coin box, torn out. Break it open for the coins.",
        weight = 1.5,
        type   = 'loot',
        stack  = true,
        maxStack = 10,
        usable = true,
        prop   = RipGame.coinbox,
        image  = 'html/img/items/whip_parkingmeterrobbery_coinbox.webp',
    })
    Whip.core:RegisterUseHandler(ITEM, {
        label    = 'Breaking the coin box open...',
        duration = math.floor(Config.OpenTime * 1000),
        anim     = { dict = 'mp_arresting', clip = 'a_uncuff' },
        reason   = 'broken open',
        onComplete = function(source)
            local lo = math.min(Config.RewardMin, Config.RewardMax)
            local hi = math.max(Config.RewardMin, Config.RewardMax)
            local amount = math.random(lo, hi)
            local paid, why = Whip.core:PayPlayer(source, amount, { method = 'cash', reason = 'Parking meter coin box' })
            if not paid then return false, why end
            Whip.core:NotifyPlayer(source, ('$%d in coins'):format(amount), 'success')
            Whip.core:LogActivity(source, 'whip_parkingmeterrobbery_cashed', {
                detail = ('$%d from a parking meter coin box'):format(amount),
            })
            return true
        end,
    })

    Whip.core:SecureEvent('whip_parkingmeterrobbery:pick', {
        rateLimit = 2000,
        params    = {
            { 'x', 'number', -20000, 20000 },
            { 'y', 'number', -20000, 20000 },
            { 'z', 'number', -1000, 3000 },
        },
        near = {
            at      = function(_, _, x, y, z) return vector3(x, y, z) end,
            range   = reach,
            message = 'Walk up to the parking meter',
        },
    }, function(source, player, x, y, z)
        if picking[source] then return false, 'You are already at it' end
        local now = os.time()
        local last = lastRob[player.charId]
        if last and now - last < Config.PlayerCooldown then
            return false, ('Wait %d s before the next one'):format(Config.PlayerCooldown - (now - last))
        end
        local pick = Config.Lockpick.Item
        if pick and pick ~= '' and not Whip.core:HasItem(source, pick) then return false, 'You need a lockpick' end

        local meter, heads = meterAt(x, y, z)
        if not meter then return false, 'There is no parking meter here' end
        local lock, taken = claim(meter, heads, x, y, z)
        if not lock then return false, taken end

        picking[source] = true
        local passed, why = Whip.core:SkillCheck(source, Config.Difficulty, {
            game = GAME, timeoutMs = Config.GameTime * 1000 + 15000,
        })
        picking[source] = nil
        lock.busy = false
        local current = Whip.core:IsSessionCurrent(source, player.session)
        if not passed or not current then free(meter, lock) end
        if not current then return false, 'You are no longer the same character' end

        if not passed then
            if why == 'failed' then
                local pick = Config.Lockpick.Item
                if Config.Lockpick.Breaks and pick and pick ~= '' then
                    Whip.core:RemoveItem(source, pick, 1)
                    return false, 'Your lockpick snapped'
                end
                return false, 'The pick slipped: try again'
            end
            return false, WHY[why] or 'You stopped picking the lock'
        end
        if not stillNear(source, lock.x, lock.y, lock.z) then
            free(meter, lock)
            return false, 'You walked away from the meter'
        end

        lastRob[player.charId] = os.time()
        showOpen(meter, lock)
        local bucket = GetPlayerRoutingBucket(source)
        CreateThread(function() alarm(lock, heads, bucket) end)

        Whip.core:NotifyPlayer(source, 'The coin box is out: rip it out', 'success')
        Whip.core:LogActivity(source, 'whip_parkingmeterrobbery_opened', {
            detail = ('a parking meter at %.0f, %.0f'):format(x, y),
        })
    end)

    Whip.core:SecureEvent('whip_parkingmeterrobbery:rip', {
        rateLimit = 1500,
        params    = {
            { 'x', 'number', -20000, 20000 },
            { 'y', 'number', -20000, 20000 },
            { 'z', 'number', -1000, 3000 },
        },
        near = {
            at      = function(_, _, x, y, z) return vector3(x, y, z) end,
            range   = reach,
            message = 'Walk up to the parking meter',
        },
    }, function(source, player, x, y, z)
        if ripping[source] or picking[source] then return false, 'You are already at it' end
        local id, o = openAt(x, y, z)
        if not id then return false, 'There is no coin box here' end
        if o.box ~= 'out' then
            return false, o.box == 'gone' and 'The coin box is gone' or 'Someone is already at it'
        end
        if not Whip.core:CanFitItem(source, ITEM, 1) then return false, 'You have no room for the coin box' end

        ripping[source] = id
        o.box = 'tug'
        publish()
        TriggerClientEvent('whip_parkingmeterrobbery:tug', source, o.x, o.y, o.z)
        local passed, why = Whip.core:SkillCheck(source, 'normal', { game = RipGame.id })
        ripping[source] = nil
        local current = Whip.core:IsSessionCurrent(source, player.session)
        if openLocks[id] ~= o then
            TriggerClientEvent('whip_parkingmeterrobbery:letGo', source)
            return false, 'The coin box is gone'
        end
        local near = current and stillNear(source, o.x, o.y, o.z)
        if not passed or not near then
            o.box = 'out'
            publish()
            TriggerClientEvent('whip_parkingmeterrobbery:letGo', source)
            if not current then return false, 'You are no longer the same character' end
            if not near then return false, 'You walked away from the meter' end
            if why == 'failed' then return false, 'It held: try again' end
            return false, WHY[why] or 'You let go of the coin box'
        end

        o.box = 'rip'
        publish()
        TriggerClientEvent('whip_parkingmeterrobbery:rip', source)
        Wait(RipGame.popMs)
        local H = RipGame.hand
        Whip.core:HoldProps(source, { { model = RipGame.coinbox, bone = H.bone, offset = H.offset, rot = H.rot } }, 'coinbox')
        Wait(RipGame.pocketMs - RipGame.popMs)
        Whip.core:DropHeldProps(source, 'coinbox')
        if openLocks[id] == o then
            o.box = 'gone'
            publish()
        end
        if not Whip.core:IsSessionCurrent(source, player.session) then return false, 'You are no longer the same character' end
        local where, addWhy = Whip.core:AddItem(source, ITEM, 1, false, 'Parking meter coin box')
        if not where then return false, addWhy end
        Whip.core:LogActivity(source, 'whip_parkingmeterrobbery_robbed', {
            detail = ('a coin box from a parking meter at %.0f, %.0f'):format(o.x, o.y),
        })
        if where == 'ground' then Whip.core:NotifyPlayer(source, 'No room: the coin box fell at your feet', 'warning') end
    end)
end)

AddEventHandler('playerDropped', function()
    picking[source] = nil
end)

publish()
Whip.sayStarted()
