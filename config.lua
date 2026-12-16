Config = {}

-- Parking meter models that can be robbed.
Config.Models = {
    'prop_parknmeter_01',
    'prop_parknmeter_02',
}

-- How close a player must stand (m). The server allows this + 2.5.
Config.Reach = 1.5

-- The lock: 'easy' (3 pins), 'medium' (4) or 'hard' (5); fewer pins also forgive more.
Config.Difficulty = 'medium'

-- Seconds to pick the lock.
Config.GameTime = 60

-- The item picking needs. Item = the item's key on your server ('' or false: none needed); Breaks = it snaps and is
-- lost when the pick breaks in the lock.
Config.Lockpick = {
    Item   = 'lockpick',
    Breaks = true,
}

-- Cash in a coin box, picked between these (dollars) when it is broken open.
Config.RewardMin = 20
Config.RewardMax = 80

-- Seconds it takes to break a coin box open (using the item).
Config.OpenTime = 4

Config.MeterCooldown  = 1800   -- seconds before the same meter has cash again (its door stays open until then)
Config.PlayerCooldown = 120    -- seconds between two robberies by one character

-- Only the GTA map's own meters pay (the server checks the lock against server/spots.lua, made from the game's
-- ymaps). Set false if your server adds parking meters of its own (less safe: the client then names the spot).
Config.KnownMetersOnly = true

-- The alarm: an opened meter beeps softly from its head for a while, heard in 3D by everyone near. It plays
-- through the voice system (whip_voice's world voices); without one there is no alarm.
Config.Alarm = {
    Enabled = true,
    Seconds = 25,      -- how long it beeps
    Range   = 30,      -- metres it carries (2-300)
    Volume  = 80,      -- percent (0-200)
}

-- The rip: once the coin box is out, the player tears it from the meter with their hands by mashing a key (E, or a
-- pad's d-pad right). A ring round the key fills with every press and drains on its own; fill it before the stage's
-- time runs out. The stages come one after another, each harder (1 to 5 of them).
--   Presses = presses that fill the ring when nothing drains, Drain = % of the ring lost a second, Seconds = its time
Config.Rip = {
    Stages = {
        { Presses = 10, Drain = 15, Seconds = 6 },
        { Presses = 12, Drain = 25, Seconds = 6 },
        { Presses = 15, Drain = 35, Seconds = 6 },
    },
}

-- Emptied meters are shown open to players this close (m).
Config.ShowRange = 40.0

Config.Anim = { dict = 'anim@amb@clubhouse@tutorial@bkr_tut_ig3@', clip = 'machinic_loop_mechandplayer' }
