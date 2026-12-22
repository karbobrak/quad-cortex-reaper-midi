# Quad Cortex MIDI tiles for REAPER

A small window with the incoming MIDI commands of the Neural DSP Quad Cortex (CorOS 4.2). Drag a tile onto a track and it becomes a named MIDI item.

One Lua file. No VST, no other extensions and no connection to the unit needed.

**In plain words:** put "load preset 5D" or "switch to scene B" on the REAPER timeline. When playback gets there, the Quad Cortex switches by itself, so you can play without touching the footswitches.

## Install

### With ReaPack (recommended, easy updates)

[ReaPack](https://reapack.com) is a free package manager for REAPER. If you already have it, skip to step 2.

1. **Get ReaPack.** Download the file for your system from [reapack.com](https://reapack.com). In REAPER, choose **Options > Show REAPER resource path**, put the file into the `UserPlugins` folder and restart REAPER. The **Extensions** menu now contains **ReaPack**.
2. **Add this repository.** Choose **Extensions > ReaPack > Import repositories...**, paste this address and click **OK**:

   ```
   https://raw.githubusercontent.com/karbobrak/quad-cortex-reaper-midi/main/index.xml
   ```

3. **Install the script.** Choose **Extensions > ReaPack > Browse packages...**, search for `QC MIDI`, right-click it, choose **Install** and click **OK**.
4. **Run it.** Open **Actions > Show action list**, search for `QC_MIDI` and double-click it.

### Without ReaPack

1. [Open the script](https://github.com/karbobrak/quad-cortex-reaper-midi/blob/main/QC_MIDI.lua) and click the **Download raw file** icon.
2. In REAPER, choose **Options > Show REAPER resource path** and copy `QC_MIDI.lua` into the `Scripts` folder.
3. Open **Actions > Show action list > New action > Load ReaScript** and pick the file.
4. Run it from the action list.

**Toolbar button:** right-click a toolbar, choose **Customize toolbar** and add the `QC_MIDI` action.

## Update

Updates are not installed automatically.

- **With ReaPack:** choose **Extensions > ReaPack > Synchronize packages**. This downloads and installs the latest version.
- **Without ReaPack:** download `QC_MIDI.lua` again and replace the old file in the `Scripts` folder.

If the QC MIDI window is open, close it and run the script again to start the new version. Your existing MIDI items stay as they are.

## Setup

1. Enable the Quad Cortex in **Preferences > MIDI Outputs**.
2. On the Quad Cortex, turn on MIDI over USB and set the MIDI input channel to 1 or OMNI. To use another channel, change `CHANNEL` at the top of the script.
3. Use a track **without any plugins** for the MIDI items. A VST3 plugin on that track can block Program Changes: scenes would still switch, but presets would not.

If the track has no MIDI hardware output, the script sets it to the Quad Cortex.

## First try, step by step

Finish the installation and setup above first.

1. Add an empty track (**Track > Insert new track**).
2. In the QC MIDI window, find **SCENES** and drag the green **B** tile onto that track. A small block named "Scene B" appears.
3. Drag the **A** tile a few seconds further along the same track.
4. Put the cursor before the first block and press play. The Quad Cortex switches to scene B, then to scene A.

To load a preset, click its setlist, bank and letter on the grey buttons, then drag the big blue **PRESET** tile onto the track.

You can move, copy and delete the blocks like any other item in REAPER.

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

## Nothing happens?

- **The Quad Cortex is not in the MIDI Outputs list:** check the USB cable and that MIDI over USB is on. On Windows, also check that the Neural DSP USB driver is installed. Then restart REAPER.
- **Nothing switches:** the MIDI channel on the unit must match the script (1 by default). The track's **Route > MIDI Hardware Output** must be the Quad Cortex, and the track must not be muted.
- **Scenes switch, presets do not:** remove all plugins from the track with the blocks.
- **The wrong preset loads:** check the setlist. Setlist 1 is the first of your own setlists, not Factory Presets or My Presets.
- **Clicking a tile does nothing:** tiles are dragged, not clicked. Drop them onto a track.

## Good to know

- Setlist 1-11 are your own setlists in the order they appear on the unit (CC32 = 2-12).
- A preset takes a moment to load and the sound may drop out briefly. Place preset changes before the song and use scenes during it.
- Footswitch tiles act like pressing the switch on the unit. In Scene mode they select scenes, not stomps.
- Most Looper X commands are toggles.
- The Grid row commands and next / previous preset need CorOS 4.2 or newer.

## Status

Early version, used on Windows with REAPER 7.86 and a Quad Cortex. Not tested on macOS, Linux or the Quad Cortex mini.

Written with AI assistance (Claude).

## License

[MIT](LICENSE): free to use, change and share.

## Similar projects

- [Pedal Cues](https://github.com/thankost/pedal-cues): VST3/AU/standalone, many units
- [CueDrop](https://getcuedrop.vercel.app/): VST3/AU, reads preset and scene names from the unit
- [Quad Cortex MIDI control](https://github.com/6wheels/reaper-quad-cortex-midi-control): switches presets and scenes from REAPER region names
- [Quad Cortex MIDI Helper](https://github.com/gorikvd/reaper-quad-cortex-midi-helper): inserts presets and scenes in the MIDI editor

Unofficial. Not affiliated with or endorsed by Neural DSP.
