# Quad Cortex MIDI tiles for REAPER

A small window with the incoming MIDI commands of the Neural DSP Quad Cortex (CorOS 4.2). Drag a tile onto a track and it becomes a named MIDI item.

One Lua file. No VST, no other extensions and no connection to the unit needed.

## Install

1. In REAPER, choose **Options > Show REAPER resource path** and copy `QC_MIDI.lua` into the `Scripts` folder.
2. Open **Actions > Show action list > New action > Load ReaScript** and pick the file.
3. Run it. To add a toolbar button, right-click a toolbar, choose **Customize toolbar** and add the `QC_MIDI` action.

## Setup

1. Enable the Quad Cortex in **Preferences > MIDI Outputs**.
2. On the Quad Cortex, turn on MIDI over USB and set the MIDI input channel to 1 or OMNI. To use another channel, change `CHANNEL` at the top of the script.
3. Use a track **without any plugins** for the MIDI items. A VST3 plugin on that track can block Program Changes: scenes would still switch, but presets would not.

If the track has no MIDI hardware output, the script sets it to the Quad Cortex.

## How to use

- **Grey buttons** pick the setlist, bank and preset. You can also type it, e.g. `5D`.
- **Coloured tiles** are the commands. Drag them onto a track.
- **Several commands at once:** drop a tile onto an item made by this script. The command is added to it and sent at the same moment.
- **Existing MIDI items:** drop a tile onto a longer MIDI item to insert the command at that position.
- **Dock at bottom** docks the window.
- **Start with REAPER** opens the window automatically by adding a few marked lines to `Scripts/__startup.lua`. Click again to remove them.
- Space = play/stop, Esc = cancel dragging.

## Commands

| Group | MIDI |
|---|---|
| Presets | CC0, CC32, Program Change |
| Next / previous preset | CC63 |
| Scenes A-H | CC43 |
| Footswitches A-H | CC35-42 |
| Preset / Scene / Stomp mode | CC47 |
| Grid rows 1-4: input gate, slots 1-8, output mute and solo | CC65-68 |
| Looper X: actions, settings, quantize, routing | CC48-61 |
| Expression pedals 1 and 2, including smooth sweeps | CC1, CC2 |
| Tap tempo, tuner, Gig View | CC44, CC45, CC46 |
| Ignore Duplicate PC | CC62 |

## Good to know

- Setlist 1-11 are your own setlists in the order they appear on the unit (CC32 = 2-12).
- A preset takes a moment to load and the sound may drop out briefly. Place preset changes before the song and use scenes during it.
- Footswitch tiles act like pressing the switch on the unit. In Scene mode they select scenes, not stomps.
- Most Looper X commands are toggles.
- The Grid row commands and next / previous preset need CorOS 4.2 or newer.

## Status

Early version, used on Windows with REAPER 7.86 and a Quad Cortex. Not tested on macOS, Linux or the Quad Cortex mini.

Written with AI assistance (Claude).

## Similar projects

- [Pedal Cues](https://github.com/thankost/pedal-cues): VST3/AU/standalone, many units
- [CueDrop](https://getcuedrop.vercel.app/): VST3/AU, reads preset and scene names from the unit
- [Quad Cortex MIDI control](https://github.com/6wheels/reaper-quad-cortex-midi-control): switches presets and scenes from REAPER region names
- [Quad Cortex MIDI Helper](https://github.com/gorikvd/reaper-quad-cortex-midi-helper): inserts presets and scenes in the MIDI editor

Unofficial. Not affiliated with or endorsed by Neural DSP.
