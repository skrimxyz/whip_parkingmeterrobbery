Opened = {}

local open = GlobalState['whip_parkingmeterrobbery:open'] or {}
local MATCH = 0.12
local GRACE = 6000
local FRESH = 4000
local HOLD = 0.999
local LENGTH = { o = 3100, r = RipGame.popMs }

local meters = {}
local found = {}
local listed = {}

local function openNear(lock)
    for _, o in pairs(open) do
        if #(vector3(o.x, o.y, o.z) - lock) < MATCH then return o end
    end
end

function Opened.boxAt(lock)
    local o = openNear(lock)
    return o and (o.box or 'out')
end

local function findMeter(lock)
    for _, name in ipairs(Config.Models) do
        local e = GetClosestObjectOfType(lock.x, lock.y, lock.z, 1.2, joaat(name), false, false, false)
        if e ~= 0 then
            for h in ipairs(Geo.heads[name]) do
                if #(Meters.lockAt(e, name, h) - lock) < MATCH then return e, h, name end
            end
        end
    end
end

Opened.find = findMeter

local STILL = { o = 'h', t = 'h', r = 'g' }

local function moving(hd, now)
    if not hd or not hd.moving then return nil end
    if hd.moving == 't' then return hd.box == 'tug' and 't' or nil end
    return now < hd.till and hd.moving or nil
end

local function still(hd)
    if not hd then return 's' end
    return (hd.box == 'rip' or hd.box == 'gone') and 'g' or 'h'
end

local function clipFor(m, now)
    local count = #Geo.heads[m.model]
    local letters, mover, moverSince = {}, nil, -1
    for h = 1, count do
        local hd = m.heads[h]
        local mv = moving(hd, now)
        if mv and hd.since > moverSince then mover, moverSince = h, hd.since end
        letters[h] = mv or still(hd)
    end
    for h = 1, count do
        if h ~= mover and STILL[letters[h]] then letters[h] = STILL[letters[h]] end
    end
    local name = (count == 1 and 'm1_' or 'm2_') .. table.concat(letters)
    if not mover then return name, HOLD, false end
    local hd = m.heads[mover]
    return name, hd.from or 0.0, hd.moving == 't', hd.since
end

local BONE = 'pm_door_a'
local WAKE_MS, WAKE_STEADY = 1000, 300

local function wake(e)
    if GetEntityBoneIndexByName(e, BONE) ~= -1 then return end
    local frozen = IsEntityPositionFrozen(e)
    SetEntityDynamic(e, true)
    SetActivateObjectPhysicsAsSoonAsItIsUnfrozen(e, true)
    FreezeEntityPosition(e, true)
    Wait(0)
    if not DoesEntityExist(e) then return end
    if not frozen then
        FreezeEntityPosition(e, false)
        ActivatePhysics(e)
    end
    local giveUp, since = GetGameTimer() + WAKE_MS, nil
    while GetGameTimer() < giveUp do
        Wait(0)
        if not DoesEntityExist(e) then return end
        if GetEntityBoneIndexByName(e, BONE) == -1 then
            since = nil
        else
            since = since or GetGameTimer()
            if GetGameTimer() - since >= WAKE_STEADY then return end
        end
    end
end

local INSTANT_IN, INSTANT_OUT = 1000.0, -1000.0

local function play(e, m, clip, phase, loop, since)
    local old = m.clip
    m.clip, m.loop = clip, loop
    if not Whip.core:LoadAnimDict(Geo.clips.dict) or not DoesEntityExist(e) then return end
    wake(e)
    if not DoesEntityExist(e) then return end
    if since then
        local ms = GetAnimDuration(Geo.clips.dict, clip) * 1000
        if ms > 0 then
            phase = phase + (GetGameTimer() - since) / ms
            phase = loop and phase % 1.0 or math.min(HOLD, phase)
        end
    end
    PlayEntityAnim(e, clip, Geo.clips.dict, INSTANT_IN, loop, true, false, phase, 0)
    if old and old ~= clip then StopEntityAnim(e, old, Geo.clips.dict, INSTANT_OUT) end
    ForceEntityAiAndAnimationUpdate(e)
end

local function show(e, m)
    if not next(m.heads) then
        if m.clip and DoesEntityExist(e) then StopEntityAnim(e, m.clip, Geo.clips.dict, INSTANT_OUT) end
        meters[e] = nil
        return
    end
    local clip, phase, loop, since = clipFor(m, GetGameTimer())
    play(e, m, clip, phase, loop, since)
    for _, hd in pairs(m.heads) do
        if hd.moving == 'r' and not hd.popping then
            hd.popping = true
            SetTimeout(math.max(0, hd.till - GetGameTimer()), function()
                if meters[e] ~= m or hd.moving ~= 'r' then return end
                hd.moving = nil
                show(e, m)
            end)
        end
    end
end

local function start(hd, what, from)
    local now = GetGameTimer()
    hd.moving, hd.since, hd.from = what, now, from
    hd.till = now + (LENGTH[what] or 0)
end

local function follow(hd, box, live)
    box = box or 'out'
    if hd.box == box then return false end
    hd.box = box
    if box == 'tug' then
        start(hd, 't', 0.0)
    elseif box == 'rip' and live then
        start(hd, 'r', 0.0)
    elseif hd.moving ~= 'o' then
        hd.moving = nil
    end
    return true
end

local sync

local function refresh(me, now)
    local busy = false
    for e, m in pairs(meters) do
        if not DoesEntityExist(e) or #(me - GetEntityCoords(e)) > Config.ShowRange + 10.0 then
            meters[e] = nil
        else
            local changed = false
            for h, hd in pairs(m.heads) do
                local o = hd.id and open[hd.id]
                if (hd.id and not o) or (not hd.id and now - hd.at > GRACE) then
                    m.heads[h] = nil
                    changed = true
                elseif o and follow(hd, o.box, true) then
                    changed = true
                end
                if hd.moving == 'o' and now >= hd.till then hd.moving = nil end
                busy = busy or hd.box == 'tug' or hd.box == 'rip'
            end
            if changed then
                show(e, m)
            elseif m.clip and not IsEntityPlayingAnim(e, Geo.clips.dict, m.clip, 3) then
                show(e, m)
            end
        end
    end
    return busy
end

function Opened.play(e, model, h)
    local m = meters[e] or { model = model, heads = {} }
    meters[e] = m
    local hd = { at = GetGameTimer(), box = 'out' }
    m.heads[h] = hd
    start(hd, 'o', Geo.clips.from)
    show(e, m)
    sync()
end

local syncing = false
local poked = false

local function nap(ms)
    local till = GetGameTimer() + ms
    repeat Wait(50) until poked or GetGameTimer() >= till
    poked = false
end

function sync()
    if syncing then return end
    syncing = true
    CreateThread(function()
        while true do
            local me = GetEntityCoords(PlayerPedId())
            local now = GetGameTimer()
            for id, o in pairs(open) do
                local lock = vector3(o.x, o.y, o.z)
                if not found[id] and #(me - lock) < Config.ShowRange then
                    local e, h, model = findMeter(lock)
                    if e then
                        local m = meters[e] or { model = model, heads = {} }
                        meters[e] = m
                        found[id] = e
                        local hd = m.heads[h]
                        if hd and not hd.id then
                            hd.id = id
                            follow(hd, o.box, true)
                        else
                            hd = { id = id, at = now }
                            m.heads[h] = hd
                            follow(hd, o.box, false)
                            if hd.box == 'out' and listed[id] and now - listed[id] < FRESH then
                                start(hd, 'o', 0.0)
                                hd.since, hd.till = listed[id], listed[id] + LENGTH.o
                            end
                        end
                        show(e, m)
                    end
                end
            end
            for id, at in pairs(listed) do
                if not open[id] or now - at >= FRESH then listed[id] = nil end
            end
            for id, e in pairs(found) do
                if not open[id] or not meters[e] then found[id] = nil end
            end
            local busy = refresh(me, now)
            if not next(open) and not next(meters) then break end
            nap(busy and 100 or (next(meters) and 250 or 1000))
        end
        syncing = false
    end)
end

AddStateBagChangeHandler('whip_parkingmeterrobbery:open', 'global', function(_, _, value)
    value = value or {}
    local now = GetGameTimer()
    for id in pairs(value) do
        if not open[id] then listed[id] = now end
    end
    open = value
    poked = true
    sync()
end)

CreateThread(function()
    if next(open) then sync() end
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    for e, m in pairs(meters) do
        if m.clip and DoesEntityExist(e) then StopEntityAnim(e, m.clip, Geo.clips.dict, INSTANT_OUT) end
    end
end)
