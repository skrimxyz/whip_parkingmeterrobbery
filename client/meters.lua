Meters = {}

local recs = {}

local function rotY(a) local c, s = math.cos(a), math.sin(a) return { { c, 0, s }, { 0, 1, 0 }, { -s, 0, c } } end
local function rotX(a) local c, s = math.cos(a), math.sin(a) return { { 1, 0, 0 }, { 0, c, s }, { 0, -s, c } } end
local function rotZ(a) local c, s = math.cos(a), math.sin(a) return { { c, -s, 0 }, { s, c, 0 }, { 0, 0, 1 } } end
local I = { { 1, 0, 0 }, { 0, 1, 0 }, { 0, 0, 1 } }

local function meterFrame(entity)
    local o = GetEntityCoords(entity)
    return {
        o = o,
        ex = GetOffsetFromEntityInWorldCoords(entity, 1.0, 0.0, 0.0) - o,
        ey = GetOffsetFromEntityInWorldCoords(entity, 0.0, 1.0, 0.0) - o,
        ez = GetOffsetFromEntityInWorldCoords(entity, 0.0, 0.0, 1.0) - o,
    }
end

function Meters.point(f, p)
    return f.o + f.ex * p.x + f.ey * p.y + f.ez * p.z
end

function Meters.sub(f, p, R)
    local function axis(j) return f.ex * R[1][j] + f.ey * R[2][j] + f.ez * R[3][j] end
    return { o = Meters.point(f, p), ex = axis(1), ey = axis(2), ez = axis(3) }
end

function Meters.place(e, f, p, R, sz)
    R = R or I
    local function axis(j, s) return (f.ex * R[1][j] + f.ey * R[2][j] + f.ez * R[3][j]) * s end
    local right, fwd, up = axis(1, 1.0), axis(2, 1.0), axis(3, sz or 1.0)
    local w = Meters.point(f, p)
    SetEntityMatrix(e, fwd.x, fwd.y, fwd.z, right.x, right.y, right.z, up.x, up.y, up.z, w.x, w.y, w.z)
end

function Meters.spawn(model, f)
    local hash = Whip.core:LoadModel(model)
    if not hash then return nil end
    local e = CreateObjectNoOffset(hash, f.o.x, f.o.y, f.o.z, false, false, false)
    SetModelAsNoLongerNeeded(hash)
    if e == 0 then return nil end
    FreezeEntityPosition(e, true)
    SetEntityCollision(e, false, false)
    return e
end

function Meters.delete(e)
    if e and DoesEntityExist(e) then DeleteObject(e) end
end

function Meters.modelOf(entity)
    local m = GetEntityModel(entity) & 0xFFFFFFFF
    for _, name in ipairs(Config.Models) do
        if m == (joaat(name) & 0xFFFFFFFF) then return name end
    end
end
local modelOf = Meters.modelOf

function Meters.doorFrame(rec, h)
    local hd = rec.heads[h]
    return Meters.sub(rec.frame, vector3(Geo.hinge.x + hd.x, Geo.hinge.y, Geo.hinge.z), rotZ(math.rad(hd.doorAngle)))
end

function Meters.lockFrame(rec, h)
    return Meters.sub(Meters.doorFrame(rec, h), Geo.lock, I)
end

function Meters.lockAt(entity, model, h)
    return GetOffsetFromEntityInWorldCoords(entity, Geo.heads[model][h], Geo.faceY, Geo.lockZ)
end

function Meters.plugFrame(rec, h)
    return Meters.sub(Meters.doorFrame(rec, h), Geo.lock, rotY(math.rad(rec.heads[h].plugAngle)))
end

local function placeHead(rec, h)
    local hd = rec.heads[h]
    local df = Meters.doorFrame(rec, h)
    Meters.place(hd.door, df, vector3(0.0, 0.0, 0.0))
    Meters.place(hd.plug, df, Geo.lock, rotY(math.rad(hd.plugAngle)))
    local a = math.rad(hd.boxTilt)
    local r = Geo.box.y + hd.boxOut - Geo.boxSill
    Meters.place(hd.box, rec.frame, vector3(Geo.box.x + hd.x, Geo.boxSill + r * math.cos(a), Geo.box.z - r * math.sin(a)),
        rotX(a))
end

function Meters.turnPlug(rec, h, plugAngle)
    rec.heads[h].plugAngle = plugAngle
    Meters.place(rec.heads[h].plug, Meters.doorFrame(rec, h), Geo.lock, rotY(math.rad(plugAngle)))
end

function Meters.setHead(rec, h, doorAngle, plugAngle, boxOut, boxTilt)
    local hd = rec.heads[h]
    hd.doorAngle, hd.plugAngle, hd.boxOut, hd.boxTilt = doorAngle, plugAngle, boxOut or 0.0, boxTilt or 0.0
    placeHead(rec, h)
end

function Meters.setCut(rec, h, cut)
    local hd = rec.heads[h]
    if hd.cut == cut then return end
    local door = Meters.spawn(cut and 'whip_pm_door_cut' or 'whip_pm_door', rec.frame)
    local plug = Meters.spawn(cut and 'whip_pm_plug_cut' or 'whip_pm_plug', rec.frame)
    if not door or not plug then
        Meters.delete(door); Meters.delete(plug)
        return
    end
    Meters.delete(hd.door); Meters.delete(hd.plug)
    hd.door, hd.plug, hd.cut = door, plug, cut
    placeHead(rec, h)
end

function Meters.ghost(rec, h, alpha)
    for _, e in ipairs({ rec.body, rec.heads[h].box }) do
        if alpha then SetEntityAlpha(e, alpha, false) else ResetEntityAlpha(e) end
    end
end

local function destroy(rec)
    Meters.delete(rec.body)
    for _, hd in ipairs(rec.heads) do
        Meters.delete(hd.door); Meters.delete(hd.plug); Meters.delete(hd.box)
    end
    if DoesEntityExist(rec.entity) then SetEntityVisible(rec.entity, true, false) end
    recs[rec.entity] = nil
end

local PIECES_RANGE = 5.0
local PIECES_EVERY = 1000
local function countPieces(rec)
    local n = 0
    for _, o in ipairs(GetGamePool('CObject')) do
        if GetEntityModel(o) == rec.hash and #(GetEntityCoords(o) - rec.frame.o) < PIECES_RANGE then n = n + 1 end
    end
    return n
end

function Meters.acquire(entity)
    local model = modelOf(entity)
    if recs[entity] or not model or not DoesEntityExist(entity) then return nil end
    local f = meterFrame(entity)
    local rec = { entity = entity, model = model, hash = GetEntityModel(entity), frame = f, heads = {} }
    rec.pieces = countPieces(rec)
    rec.countedAt = GetGameTimer()
    recs[entity] = rec
    rec.body = Meters.spawn(Geo.open[model], f)
    local ok = rec.body ~= nil
    for h, x in ipairs(Geo.heads[model]) do
        local hd = { x = x, doorAngle = 0.0, plugAngle = 0.0, boxOut = 0.0, boxTilt = 0.0, cut = false }
        hd.door = Meters.spawn('whip_pm_door', f)
        hd.plug = Meters.spawn('whip_pm_plug', f)
        hd.box = Meters.spawn('whip_pm_coinbox', f)
        rec.heads[h] = hd
        ok = ok and hd.door ~= nil and hd.plug ~= nil and hd.box ~= nil
    end
    if not ok or not DoesEntityExist(entity) then
        destroy(rec)
        return nil
    end
    Meters.place(rec.body, f, vector3(0.0, 0.0, 0.0))
    for h, hd in ipairs(rec.heads) do
        local box = Opened.boxAt(Meters.lockAt(entity, model, h))
        if box then
            Meters.setHead(rec, h, Geo.doorOpen, Geo.plugOpen, Geo.boxSlide, Geo.boxTilt)
            if box == 'rip' or box == 'gone' then SetEntityVisible(hd.box, false, false) end
        else
            placeHead(rec, h)
        end
    end
    SetEntityVisible(entity, false, false)
    return rec
end

function Meters.moved(rec)
    local e = rec.entity
    if not DoesEntityExist(e) then return true end
    local now = GetGameTimer()
    if now - rec.countedAt >= PIECES_EVERY then
        rec.countedAt = now
        if countPieces(rec) > rec.pieces then return true end
    end
    if #(GetEntityCoords(e) - rec.frame.o) > 0.15 then return true end
    local up = GetOffsetFromEntityInWorldCoords(e, 0.0, 0.0, 1.0) - GetEntityCoords(e)
    return #(up - rec.frame.ez) > 0.17
end

Meters.release = destroy

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    for _, rec in pairs(recs) do destroy(rec) end
end)
