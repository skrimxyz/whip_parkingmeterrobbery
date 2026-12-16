# whip_parkingmeterrobbery

Parking meter robbery for the [WHIP](https://whipfx.net) FiveM framework. The players pick the meter's lock, the
meter's vault opens, they tear its coin box out by hand and break it open later for the cash.

- **Pick the lock.** Go round to the back of a meter (both GTA models, and both heads of the double one) and pick
  its pin lock in a 3D lock game. The camera glides down to the lock, and you see it cut in half.
  - Move the pick with the mouse and hold tension with the right button.
  - Lift each pin to the shear line. The pins bind one at a time in a random order.
  - Push a pin too far and it jams. Push too hard and the pick snaps.
- **The vault opens.** The plug turns, the door swings open and the coin box slides out over the sill. Everyone near
  sees it, and a soft alarm beeps from the meter for a while.
- **Rip the box out.** Anyone near can take it, not only the player who picked the lock. Your character grips the
  box and tugs, and the box rocks in the meter. Meanwhile you mash a key to fill a ring before the time runs out,
  over one to five stages that get harder. Miss and the box stays in the meter, so you can try again. Pass and it
  comes out into your hand and goes into your pockets.
- **Break it open.** The coin box is an item. Use it to break it open for the cash. You can also keep it, trade it
  or drop it.
- **The meter stays open, and empty, for everyone** until it has cash again. Each meter has its own refill time,
  and each character has a wait between robberies.

## Requirements

- [whip_core](https://github.com/WHIPFX/whip_core) 1.6.2 or newer (tested on 1.6.3). No changes to whip_core are
  needed.
- OneSync, as WHIP already needs.
- Optional: [whip_voice](https://github.com/WHIPFX/whip_voice) for the alarm. Without it there is no alarm, and
  everything else works.

## Install

1. Put the `whip_parkingmeterrobbery` folder in your `resources` folder.
2. Add it to `server.cfg` after WHIP's own resources:
   ```
   ensure whip_parkingmeterrobbery
   ```
3. Restart the server. Players already in the game must reconnect once, because the meter models and clips are
   streamed.

There is no SQL to import. The coin box item is registered by the resource itself. The lockpick is whip_core's own
`lockpick` item; if your server uses another one, set it in the settings.

### The meter models

The resource streams its own versions of the game's two parking meters, `prop_parknmeter_01` and
`prop_parknmeter_02`. They look the same as the game's, plus a vault that can open. Every meter on the map uses
them, so **another resource that streams these two models will clash with this one**. Keep only one.

## Settings

`/whip` → Settings → **Parking Meters**:

| Setting | Default |
|---|---|
| Least cash / Most cash (in a coin box) | $20 / $80 |
| Breaking it open (seconds) | 4 |
| Lock | Medium (4 pins) |
| Time to pick (seconds) | 60 |
| Lockpick item | `lockpick` (empty: none needed) |
| Lockpick snaps (lost when the pick breaks) | on |
| Meter refill (seconds) | 1800 |
| Player wait (seconds) | 120 |
| Alarm / length / range / volume | on, 25 s, 30 m, 80 % |
| Rip stages (presses, drain %/s, seconds) | 10, 15, 6 · 12, 25, 6 · 15, 35, 6 |
| Seen from (metres) | 40 |
| Map meters only | on |
| Reach (metres) | 1.5 |

The same defaults are in `config.lua`.

- **Map meters only.** Only the meters the GTA map places can be robbed. The server knows where each one is, so a
  player can't claim a meter that isn't there. Turn it off only if your server adds meters of its own; the server
  then trusts the spot the player names.
- **Breaking it open** and **Reach** take effect after the resource restarts. Everything else takes effect at once.

## Controls

| Lock game | |
|---|---|
| Mouse | move the pick along the keyway and lift it |
| Right mouse (hold) | tension |
| Esc / Backspace | stop |

| Rip | |
|---|---|
| `E` (or your Interact key), a pad's d-pad right | fill the ring |

While you rip, only the camera moves; the character stays at the box.

## Staff

The Activity Log records each robbery: `whip_parkingmeterrobbery_opened` when a lock is picked,
`whip_parkingmeterrobbery_robbed` when a coin box is torn out, and `whip_parkingmeterrobbery_cashed` when one is broken
open (with the cash it held).

The two minigames are also WHIP skill check games, so the Director's Skill Check card can use them:
`whip_parkingmeterrobbery.pins` (the lock) and `whip_parkingmeterrobbery.rip` (the rip).

## Credits

The meter models, the lock's parts, the coin box, the animations and the alarm sound were made for this resource.
The meters are built on the game's own models.
