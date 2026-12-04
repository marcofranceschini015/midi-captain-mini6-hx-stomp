# MIDI Captain Mini 6 + HX Stomp

Configuration for a PaintAudio **MIDI Captain Mini 6** (firmware FW5.x, Super Mode) driving a Line 6 **HX Stomp**.
One page file = one HX Stomp preset, four snapshot keys, a tuner key, a tap-tempo key, and bank (preset) navigation.

## Repository layout

```
backup/    Untouched factory content of the pedal (supersetup, timeengine, manuals). Used by reset.sh.
src/       My configuration: page0.txt, page1.txt, ... (replaces the pedal's supersetup/pageN.txt)
script/    deploy.sh  -> copy src/ to the pedal and eject
           reset.sh   -> factory reset from backup/ and eject
           common.sh  -> shared helpers (not run directly)
```

## Workflow

1. Put the pedal in **USB Setup mode** (hold key 1 while powering on). A volume called `MIDICAPTAIN` appears.
2. Run one of the scripts. Both verify the copy byte by byte and then eject the volume.
3. Reboot the pedal.

```bash
script/deploy.sh            # copy src/*.txt to MIDICAPTAIN/supersetup, eject
script/deploy.sh --prune    # same, and delete pageN.txt on the pedal that are not in src/
script/reset.sh             # restore factory supersetup from backup/ (asks for confirmation)
```

Both accept `--no-eject`; `reset.sh` also accepts `--yes`.

> **Use `--prune` while you have fewer pages than the factory (24).** The pedal walks through *every* `pageN.txt`
> it finds, so leftover factory pages would show up when you press BANK+ after your last page.

## Key layout (every page)

```
+-------------------+-------------------+-----------------------+
| 1  CLEAN          | 2  CRUNCH         | 3  TUNER  (long: BANK+) |
|    snapshot 1     |    snapshot 2     |    CC 68 on/off         |
+-------------------+-------------------+-----------------------+
| A  RHYTHM         | B  LEAD           | C  TAP    (long: BANK-) |
|    snapshot 3     |    snapshot 4     |    CC 64 + blinking LED |
+-------------------+-------------------+-----------------------+
```

| Key | Short press | Long press (1 s) | LED |
|-----|-------------|------------------|-----|
| 1, 2, A, B | Select snapshot 1 / 2 / 3 / 4 (CC 69) | - | Preset color. Selected key full brightness, the others dimmed but still tinted. |
| 3 | Tuner on, next press tuner off (CC 68) | BANK+ (next page + PC) | White when tuner is on, dim white when off |
| C | Tap tempo (CC 64) | BANK- (previous page + PC) | Cyan, blinks at the tapped tempo |

Details:

- **Exclusive snapshot LEDs.** Keys 1, 2, A, B use `ledmode = [select]`: only the last pressed key is lit. With
  `LEDSelectLowLight = [on]` the others stay visible at `brightness / LowLightLevel` (set to 5; raise it for darker, lower it for brighter).
- **Colors per preset.** Each page has its own colors (page0: blue/green/orange/red, page1: purple/magenta/yellow/cyan).
  `ledcolor0` is the idle (dim) color, `ledcolor1` the pressed color.
- **Tap and long press.** Tap is sent on *release* (`short_up`) so holding the key to change bank does not send a tap.
- **Screen.** The screen shows `page_name` (max 4 characters, e.g. `HX01`) and the key names (`*_name` fields).
  The layout itself is fixed by the firmware; BPM is not shown on screen, the tap LED blink shows it instead.
- **PC only at bank change.** Snapshot keys never send a Program Change. The long press on key 3 / C changes the
  pedal page *and* sends one explicit PC to the HX Stomp for the preset of the page you land on.

## How it talks to the HX Stomp

MIDI channel 1. The pedal sends:

### Program Change (preset selection)

| Message | Sent by | HX Stomp action |
|---------|---------|-----------------|
| PC 0 | BANK+/BANK- landing on page0 (also sent at power-on through `pc_open_num = [0]`) | Load preset 1 |
| PC 1 | BANK+/BANK- landing on page1 | Load preset 2 |
| PC n | page n | Load preset n+1 (HX Stomp has 126 presets, PC 0-125) |

PC numbers are 0-based, preset numbers on the HX Stomp are 1-based.

### Control Change

| CC | Value | Sent by | HX Stomp action |
|----|-------|---------|-----------------|
| 69 | 0 / 1 / 2 / 3 | Keys 1 / 2 / A / B | Select snapshot 1 / 2 / 3 / 4 |
| 68 | 127 / 0 | Key 3 (alternating) | Tuner on / off (64-127 = on, 0-63 = off) |
| 64 | 127 | Key C | Tap tempo (the HX Stomp needs values 64-127) |

### Tempo

The HX Stomp has no MIDI command that sets an exact BPM (CC 64 is tap only). Store 120 BPM (or whatever you want) **inside each preset** with HX Edit;
it is recalled on every PC. Use the TAP key to override it live.

### HX Stomp settings to check

- Global Settings > MIDI/Tempo: MIDI channel = `1` or `Omni`, PC receive on, MIDI In from the pedal (TRS cable and type A/B adapter must match).
- Snapshots: the HX Stomp has **3** snapshots, the **XL** has 4. On a plain HX Stomp, key B (CC 69 = 3) does nothing.

## Adding a preset (new page)

1. Copy `src/page1.txt` to `src/page2.txt`, change `page_name`, colors, key names.
2. In `page1.txt` set the BANK+ PC to `2`; in `page2.txt` set BANK+ to `0` (loop back) and BANK- to `1`.
3. In `page0.txt` set the BANK- PC to `2` (the last page).
4. `script/deploy.sh --prune`.

## Unverified assumptions

Based on the PaintAudio Super Mode manual V1.2 and the FW5.0 command specification; not yet tested on the real pedal:

- BANK+ on the last page / BANK- on the first page wrap around to the other end.
- Commands in the same `long1` line run in order (`[preset]` first, then the PC).
- After a page change no snapshot key is lit until you press one.

## References

- [PaintAudio downloads and changelog](https://paintaudio.com/pages/surports)
- [Super Mode manual V1.2](https://cdn.shopify.com/s/files/1/0656/8312/8548/files/Super_Mode_V1.2.en.pdf)
- `backup/FW5.0Program Instruction Specification/` (command syntax)
