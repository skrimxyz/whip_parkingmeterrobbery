local GAME = 'whip_parkingmeterrobbery.pins'
local BLOCK = 'whip_parkingmeterrobbery:pick'

Picking = { target = nil }

local PINS = { easy = 3, medium = 4, hard = 5 }
local WINDOW = { easy = 0.0014, medium = 0.0010, hard = 0.0007 }

local PIN_ZONE = 0.0016
local PICK_LOW = -0.0015
local PICK_SPEED = 0.020
local MOUSE_Y = 0.015
local MOUSE_Z = 0.0045
local SET_HOLD = 120
local STRESS_UP = 0.25
local STRESS_DOWN = 0.35
local TARGET_AGE = 15000
local GHOST = 60
local APPROACH = 1800
local BACK_EASE = 900
local LIGHT_AT = vector3(0.16, -0.02, 0.07)
local LIGHT_RANGE = 0.45
local LIGHT_POWER = 0.6

local play = nil

local function ease(t)
    t = math.max(0.0, math.min(1.0, t))
    return t * t * (3.0 - 2.0 * t)
end

local function rotation(from, to)
    local d = to - from
    local flat = math.sqrt(d.x * d.x + d.y * d.y)
    return vector3(math.deg(math.atan(d.z, flat)), 0.0, math.deg(math.atan(-d.x, d.y)))
end

local function sound(name, set)
    PlaySoundFrontend(-1, name, set, true)
end

local function newPins(n)
    local pins = {}
    for i = 1, n do
        local k = math.random(1, #Geo.keyLen)
        pins[i] = { y = Geo.pinY[i], model = Geo.keyPins[k], len = Geo.keyLen[k], tip = Geo.tipRest, set = false, jam = nil }
    end
    local order = {}
    for i = 1, n do order[i] = i end
    for i = n, 2, -1 do
        local j = math.random(1, i)
        order[i], order[j] = order[j], order[i]
    end
    return pins, order
end

local function topOf(p)
    if p.jam then return p.jam end
    if p.set then return Geo.shear - p.len end
    return math.min(Geo.tipMax, Geo.chamberTop - Geo.springSolid - Geo.driverLen - p.len)
end

local function pinAt(pins, y)
    for i, p in ipairs(pins) do
        if math.abs(y - p.y) < PIN_ZONE then return i, p end
    end
end

local function spawnParts(g)
    local f = g.rec.frame
    for _, p in ipairs(g.pins) do
        p.key = Meters.spawn(p.model, f)
        p.driver = Meters.spawn('whip_pm_dpin', f)
        p.spring = Meters.spawn('whip_pm_spring', f)
        if not (p.key and p.driver and p.spring) then return false end
    end
    g.pick = Meters.spawn('whip_pm_pick', f)
    g.wrench = Meters.spawn('whip_pm_wrench', f)
    return g.pick ~= nil and g.wrench ~= nil
end

local function deletePins(g)
    for _, p in ipairs(g.pins) do
        Meters.delete(p.key); Meters.delete(p.driver); Meters.delete(p.spring)
        p.key, p.driver, p.spring = nil, nil, nil
    end
end

local function placeParts(g, shake)
    local rec, h = g.rec, g.h
    local lf = Meters.lockFrame(rec, h)
    local pf = Meters.plugFrame(rec, h)
    for _, p in ipairs(g.pins) do
        if p.key then
            Meters.place(p.key, pf, vector3(0.0, p.y, p.tip))
            local bottom = p.tip + p.len
            if p.set then bottom = math.max(bottom, Geo.shear + 0.00015) end
            Meters.place(p.driver, lf, vector3(0.0, p.y, bottom))
            local sb = bottom + Geo.driverLen
            Meters.place(p.spring, lf, vector3(0.0, p.y, sb), nil, (Geo.chamberTop - sb) / Geo.springLen)
        end
    end
    if g.pick then Meters.place(g.pick, pf, vector3(0.0, g.py, g.pz + shake)) end
    if g.wrench then Meters.place(g.wrench, pf, vector3(0.0, 0.0, 0.0)) end
end

local function pinView(g)
    local lf = Meters.lockFrame(g.rec, g.h)
    local mid = (g.pins[1].y + g.pins[#g.pins].y) / 2
    local target = Meters.point(lf, vector3(0.0, mid, 0.0065))
    local pos = target + lf.ex * 0.20 + lf.ey * 0.012 + lf.ez * 0.016
    return { pos = pos, rot = rotation(pos, target), fov = 12.0 }
end

local function nearView(g)
    local lf = Meters.lockFrame(g.rec, g.h)
    local target = Meters.point(lf, vector3(0.0, -0.025, 0.0065))
    local pos = target + lf.ex * 0.55 + lf.ey * 0.30 + lf.ez * 0.16
    return { pos = pos, rot = rotation(pos, target), fov = 30.0 }
end

local function glide(views, times)
    local keys = {}
    for i, v in ipairs(views) do
        keys[i] = { t = times[i], move = i < #views and 'glide' or 'cut', ease = 'smooth',
                    shot = { kind = 'fixed', pos = v.pos, rot = v.rot, fov = v.fov } }
    end
    return Whip.core:PlayCameraSequence({ keys = keys }, { hold = true, transitionOut = BACK_EASE, async = true })
end

local function backToPlayer()
    SetGameplayCamRelativeHeading(0.0)
    SetGameplayCamRelativePitch(-10.0, 1.0)
    Whip.core:StopCamera()
end

local function hint(g, now)
    local left = math.max(0, g.deadline - now)
    local pct = math.floor(left * 100 / g.length)
    local jammed = false
    for _, p in ipairs(g.pins) do jammed = jammed or p.jam ~= nil end
    local text = jammed and 'A pin is stuck | Let go of [Right mouse] to drop the pins'
        or 'Pick the lock | [Mouse] Move the pick  [Right mouse] Hold tension  [Esc] Stop'
    local tone = (jammed or g.stress > 0.55) and 'warn' or nil
    if text == g.shownText and pct == g.shownPct and tone == g.shownTone then return end
    g.shownText, g.shownPct, g.shownTone = text, pct, tone
    Whip.core:ShowText(text, { icon = 'lockpick', progress = pct, tone = tone })
end

local function drop(g)
    local any = false
    for _, p in ipairs(g.pins) do
        any = any or p.set or p.jam ~= nil
        p.set, p.jam = false, nil
    end
    g.setCount = 0
    if any then sound('TUMBLER_RESET', 'SAFE_CRACK_SOUNDSET') end
end

local function step(g, dt)
    local mx = GetDisabledControlNormal(0, 1)
    local my = GetDisabledControlNormal(0, 2)
    local tension = IsDisabledControlPressed(0, 25)
    if g.tension and not tension then drop(g) end
    g.tension = tension

    local binding = g.pins[g.order[g.setCount + 1]]

    local ny = g.py + mx * MOUSE_Y
    ny = math.max(g.pins[#g.pins].y - 0.0025, math.min(-0.0040, ny))
    local _, under = pinAt(g.pins, g.py)
    for _, p in ipairs(g.pins) do
        if p ~= under and math.abs(ny - p.y) < PIN_ZONE and g.pz > p.tip - 0.0002 then
            ny = g.py < p.y and p.y - PIN_ZONE or p.y + PIN_ZONE
        end
    end
    g.py = ny
    _, under = pinAt(g.pins, g.py)

    local want = -my * MOUSE_Z
    local speed = PICK_SPEED * dt * ((under and under == binding and g.tension) and 0.5 or 1.0)
    local nz = g.pz + math.max(-speed * 2.0, math.min(speed, want))
    local top = under and topOf(under) or Geo.tipMax
    if nz > top then
        if under and my < 0 then g.stress = g.stress - my * STRESS_UP end
        nz = top
    end
    g.pz = math.max(PICK_LOW, nz)
    g.stress = math.max(0.0, g.stress - STRESS_DOWN * dt)
    if g.stress >= 1.0 then return 'snap' end

    for _, p in ipairs(g.pins) do
        p.tip = (p == under) and math.max(p.jam or Geo.tipRest, g.pz) or (p.jam or Geo.tipRest)
    end

    if g.tension and binding and binding == under and not binding.jam then
        local keyTop = binding.tip + binding.len
        if keyTop > Geo.shear + g.window then
            binding.jam = Geo.shear + g.window + 0.0004 - binding.len
            binding.tip = binding.jam
            g.dwell = 0
        elseif keyTop >= Geo.shear then
            g.dwell = g.dwell + dt * 1000
            if g.dwell >= SET_HOLD then
                binding.set = true
                g.setCount = g.setCount + 1
                g.dwell = 0
                sound('TUMBLER_PIN_FALL', 'SAFE_CRACK_SOUNDSET')
                if g.setCount == #g.pins then return 'set' end
            end
        else
            g.dwell = 0
        end
    else
        g.dwell = 0
    end

    local aim = g.tension and (1.2 + 0.8 * g.setCount) or 0.0
    local hd = g.rec.heads[g.h]
    Meters.turnPlug(g.rec, g.h, hd.plugAngle + (aim - hd.plugAngle) * math.min(1.0, dt * 14.0))
end

local function lamp(at, power)
    DrawLightWithRange(at.x, at.y, at.z, 255, 236, 210, LIGHT_RANGE, LIGHT_POWER * power)
end

local function dimLamp(at)
    CreateThread(function()
        local start = GetGameTimer()
        while true do
            local t = (GetGameTimer() - start) / BACK_EASE
            if t >= 1.0 then return end
            lamp(at, 1.0 - ease(t))
            Wait(0)
        end
    end)
end

local function animate(g, ms, fn)
    local start = GetGameTimer()
    while true do
        Wait(0)
        if g.stop or Meters.moved(g.rec) then return false end
        SetEntityLocallyInvisible(g.ped)
        lamp(g.light, 1.0)
        local t = (GetGameTimer() - start) / ms
        fn(math.min(1.0, t))
        if t >= 1.0 then return true end
    end
end

local function open(g)
    local rec, h = g.rec, g.h
    sound('TUMBLER_TURN', 'SAFE_CRACK_SOUNDSET')
    local from = rec.heads[h].plugAngle
    return animate(g, 700, function(t)
        Meters.turnPlug(rec, h, from + (Geo.plugOpen - from) * ease(t))
        placeParts(g, 0.0)
    end)
end

local function cleanup(g)
    deletePins(g)
    Meters.delete(g.pick); Meters.delete(g.wrench)
    if g.rec then
        if g.passed then Opened.play(g.target.entity, g.target.model, g.h) end
        Meters.release(g.rec)
    end
    backToPlayer()
    if g.lit then dimLamp(g.light) end
    Whip.core:HideText()
    Whip.core:UnblockControls(BLOCK)
    Whip.core:ReleasePlayerPed(BLOCK)
    StopAnimTask(g.ped, Config.Anim.dict, Config.Anim.clip, 2.0)
    if g.frozeMeter and DoesEntityExist(g.target.entity) then FreezeEntityPosition(g.target.entity, false) end
    ReleaseAmbientAudioBank()
    ReleaseNamedScriptAudioBank('DLC_MPHEIST/HEIST_FLEECA_DRILL')
end

local function playGame(g)
    g.rec = Meters.acquire(g.target.entity)
    if not g.rec then return false, 'cancelled', 'the open meter models did not load' end
    if not spawnParts(g) then return false, 'cancelled', 'the lock models did not load' end
    Meters.setCut(g.rec, g.h, true)

    local from = { pos = GetGameplayCamCoord(), rot = GetGameplayCamRot(2), fov = GetGameplayCamFov() }
    local shown, why = glide({ from, nearView(g), pinView(g) }, { 0, math.floor(APPROACH * 0.6), APPROACH })
    if not shown then return false, why == 'busy' and 'busy' or 'cancelled', 'camera: ' .. tostring(why) end
    Meters.ghost(g.rec, g.h, nil)
    Whip.core:BlockControls(BLOCK, { all = true, mode = true })
    Whip.core:HoldPlayerPed(BLOCK, { frozen = true })
    FreezeEntityPosition(g.target.entity, true)
    g.frozeMeter = true

    local ped = g.ped
    local m = g.rec.frame
    local spot = Meters.point(m, vector3(g.rec.heads[g.h].x, 0.58, 0.0))
    SetEntityCoordsNoOffset(ped, spot.x, spot.y, GetEntityCoords(ped).z, false, false, false)
    SetEntityHeading(ped, GetEntityHeading(g.target.entity) + 180.0)
    if Whip.core:LoadAnimDict(Config.Anim.dict) then
        TaskPlayAnim(ped, Config.Anim.dict, Config.Anim.clip, 4.0, 4.0, -1, 1, 0.0, false, false, false)
        RemoveAnimDict(Config.Anim.dict)
    end
    RequestAmbientAudioBank('SAFE_CRACK', false)
    RequestScriptAudioBank('DLC_MPHEIST/HEIST_FLEECA_DRILL', false)

    g.light = Meters.point(Meters.lockFrame(g.rec, g.h), LIGHT_AT)
    local began = GetGameTimer()
    while true do
        Wait(0)
        if g.stop then return false, 'cancelled' end
        if IsEntityDead(ped) then return false, 'cancelled' end
        if Meters.moved(g.rec) then return false, 'cancelled' end
        local t = (GetGameTimer() - began) / APPROACH
        if t > 0.6 then SetEntityLocallyInvisible(ped) end
        local alpha = math.floor(255 - (255 - GHOST) * ease((t - 0.55) / 0.4))
        Meters.ghost(g.rec, g.h, alpha < 255 and alpha or nil)
        lamp(g.light, ease((t - 0.5) / 0.5))
        if t >= 1.0 then break end
    end
    Meters.ghost(g.rec, g.h, GHOST)
    g.lit = true

    local start = GetGameTimer()
    g.deadline = start + g.length
    while true do
        Wait(0)
        if g.stop then return false, 'cancelled' end
        local now = GetGameTimer()
        if now > g.deadline then return false, 'timeout' end
        if IsDisabledControlJustPressed(0, 200) or IsDisabledControlJustPressed(0, 202) then return false, 'cancelled' end
        if IsEntityDead(ped) then return false, 'cancelled' end
        if Meters.moved(g.rec) then return false, 'cancelled' end
        if #(GetEntityCoords(ped) - m.o) > 4.0 then return false, 'cancelled' end
        SetEntityLocallyInvisible(ped)
        lamp(g.light, 1.0)
        local res = step(g, GetFrameTime())
        if res == 'snap' then
            sound('Drill_Pin_Break', 'DLC_HEIST_FLEECA_SOUNDSET')
            Meters.delete(g.pick)
            g.pick = nil
            placeParts(g, 0.0)
            animate(g, 600, function() end)
            return false, 'failed'
        end
        placeParts(g, g.stress > 0.4 and (math.random() - 0.5) * 0.00016 * g.stress or 0.0)
        hint(g, now)
        if res == 'set' then
            g.passed = open(g)
            if not g.passed then return false, 'cancelled' end
            return true
        end
    end
end

local function run(difficulty, token)
    local target = Picking.target
    Picking.target = nil
    if play or not target or GetGameTimer() - target.at > TARGET_AGE then
        print('[whip_parkingmeterrobbery] lock game not played: no meter chosen just before')
        return false, 'cancelled'
    end
    local n = PINS[difficulty] or PINS.medium
    local pins, order = newPins(n)
    local g = {
        token = token, target = target, h = target.h, ped = PlayerPedId(),
        pins = pins, order = order, window = WINDOW[difficulty] or WINDOW.medium,
        py = -0.0045, pz = PICK_LOW, tension = false, setCount = 0, stress = 0.0, dwell = 0,
        length = Config.GameTime * 1000, passed = false,
    }
    play = g
    local ok, passed, why, detail = pcall(playGame, g)
    cleanup(g)
    play = nil
    if not ok then error(passed, 0) end
    if detail then print(('[whip_parkingmeterrobbery] the lock game could not start: %s'):format(detail)) end
    return passed, why
end

AddEventHandler('onResourceStop', function(resource)
    if resource == GetCurrentResourceName() and play then cleanup(play) end
end)

Whip.skillCheckGame(GAME, {
    run = run,
    cancel = function(token)
        if play and play.token == token then play.stop = true end
    end,
})
