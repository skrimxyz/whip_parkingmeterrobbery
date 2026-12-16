local KEY = 51
local LOOK = { 0, 1, 2, 26 }
local BLOCK = 'whip_parkingmeterrobbery:ripgame'
local SCREEN = 'rip'
local PASS_MS = 450
local MISS_MS = 700
local current = nil

local function keyLabel()
    local b = GetControlInstructionalButton(0, KEY, true)
    if type(b) == 'string' and b:sub(1, 2) == 't_' then return b:sub(3) end
    return 'E'
end

local function stage(me, i, s)
    local gain = 1.0 / math.max(1, s.Presses)
    local drain = math.max(0, s.Drain) / 100
    local ms = math.floor(s.Seconds * 1000)
    SendNUIMessage({ action = 'ripStage', stage = i, drain = drain, ms = ms })
    local fill, began = 0.0, GetGameTimer()
    local last, pad = began, not IsUsingKeyboard(0)
    while true do
        Wait(0)
        if me.stop or IsEntityDead(PlayerPedId()) then return false, 'cancelled' end
        local now = GetGameTimer()
        fill = math.max(0.0, fill - drain * (now - last) / 1000)
        last = now
        local usingPad = not IsUsingKeyboard(0)
        if usingPad ~= pad then
            pad = usingPad
            SendNUIMessage({ action = 'ripPad', pad = pad })
        end
        if IsDisabledControlJustPressed(0, KEY) then
            fill = math.min(1.0, fill + gain)
            SendNUIMessage({ action = 'ripPress', fill = fill })
            if fill >= 1.0 then return true end
        end
        if now - began >= ms then return false, 'failed' end
    end
end

function RipGame.run(token)
    if current then return false, 'busy' end
    local me = { token = token }
    current = me
    local stages = Config.Rip.Stages
    Whip.core:SetScreenOpen(true, SCREEN, { keepHud = true })
    Whip.core:BlockControls(BLOCK, { all = true, except = LOOK })
    SendNUIMessage({ action = 'ripOpen', stages = #stages, key = keyLabel(), pad = not IsUsingKeyboard(0) })
    local passed, why = true, nil
    for i, s in ipairs(stages) do
        local ok, w = stage(me, i, s)
        if not ok then
            passed, why = false, w
            if w == 'failed' then
                SendNUIMessage({ action = 'ripFail' })
                Wait(MISS_MS)
            end
            break
        end
        SendNUIMessage({ action = 'ripStageDone', stage = i })
        Wait(PASS_MS)
    end
    SendNUIMessage({ action = 'ripClose' })
    Whip.core:UnblockControls(BLOCK)
    Whip.core:SetScreenOpen(false, SCREEN)
    current = nil
    return passed, why
end

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() or not current then return end
    Whip.core:UnblockControls(BLOCK)
    Whip.core:SetScreenOpen(false, SCREEN)
end)

function RipGame.cancel(token)
    if current and current.token == token then current.stop = true end
end
