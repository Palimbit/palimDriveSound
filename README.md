# palimDriveSound

Floppy and hard disk drive sounds for FPGA recreations of old computers,
written in SystemVerilog. It plays short recordings of real drives when the
core reports motor, head-step and seek activity.

**License: [GPL-3.0-or-later](LICENSE).** It is free software, and any core
that includes it has to be distributed with its source under the same terms.
The recordings come from other authors and keep their own licenses and
credits; see [License](#license).

It was first written for an Amstrad PC1512 core and later pulled out into its
own project. Nothing in it depends on that machine.

## Version

0.1.0

The tag `v0.1.0` of this repository marks the commit of this version. Its RTL is
the one of commit `332ffef` of `palimDriveSound-dev`, the development repository.

## Status

This is a first, experimental release. The modules pass their own simulation
tests. The sounds have not been compared with a real PC1512, and they are not
recordings of that machine's drives: the 5.25-inch floppy sounds come from a
Panasonic 5.25-inch drive, the 3.5-inch floppy sounds from an Alps 3.5-inch
1.44 MB drive, and the hard disk sound is a generic seek.

"Amstrad", "Panasonic" and "Alps" are named only to say which machine the
component was written for and which drives were recorded. This project is not
affiliated with or endorsed by Amstrad, Panasonic or Alps.

## How it was made

This component was made with generative AI through agentic development: AI
coding agents did the work under the author's direction.

The tests in this repository are the evidence that it works.

## Experimental, no warranty

Treat this as an experimental project for retrocomputing and learning. It is
not ready for production use and is not meant for commercial, industrial or
safety-related designs.

As the GPL says, it comes with no warranty of any kind. If you use it, you do
so at your own risk, and the author accepts no responsibility for the results.

## What it does

There are four modules:

| Module | What it does |
| --- | --- |
| `palim_drive_sound_pcm` | Plays the floppy motor loop, the floppy head step and the hard disk seek, and mixes them into one signed 11-bit audio output |
| `palim_drive_sound_floppy` | One floppy sound set inside the player: the step one-shot and the motor loop |
| `palim_drive_sound_compact` | The player for a small device: one floppy set and the hard disk seek in one block RAM, one volume for both, the same samples |
| `palim_fdc765_step_events` | Optional helper that turns the seek activity of a 765-style floppy controller into the step pulses the player expects, per drive and combined |

There are two floppy sound sets, one for 5.25-inch drives and one for
3.5-inch drives. The parameters `SET_525` and `SET_35` choose which sets the
player holds; a core that needs only one set does not pay for the other. With
both, the player is told for each of two drives whether it is a 3.5-inch or a
5.25-inch drive, and plays that drive's motor and steps with its own set.

The player only produces audio. It never feeds back into the disk controller,
so it cannot change how the machine behaves.

Floppy and hard disk have separate volume settings: normal, low, high and off.

## Using it in a core

Compile the three files listed in `rtl/native.f`, and make the sound tables
available to synthesis or simulation under their own names:

| Set | Tables | Bits |
| --- | --- | --- |
| Hard disk, always present | `assets/hd.hex` | 1,792 |
| 5.25-inch (`SET_525`, on by default) | `assets/floppy.hex`, `assets/motor.hex` | 6,656 |
| 3.5-inch (`SET_35`, off by default) | `assets/floppy35.hex`, `assets/motor35.hex` | 6,656 |

The tables share two memories: one holds the 7-bit step and seek sounds, the
other the 3-bit motor loops. A player with one set holds 8,448 bits in two
blocks (M9K or M10K); with both sets it holds 15,104 bits in three blocks.

`palim_drive_sound_compact` reads `assets/compact35.hex` (its default) or
`assets/compact525.hex` instead, which `tools/pack_compact.py` makes from the
tables above: 1,024 words of 9 bits, one M9K.
`sim/compact_diff_tb.sv` compares it with `palim_drive_sound_pcm`.

The player expects a 48 MHz clock and produces 12 kHz audio. With another
clock frequency the pitch and length of the sounds change. Your core provides
the activity signals, the mixer and the audio output.

[docs/interface.md](docs/interface.md) describes every signal.

## Testing

You need Python 3.10 or later, Verilator 5, a C++20 compiler and GNU make.
Development is done on Windows with MSYS2 UCRT64; other platforms should work
but are not tested.

```sh
python tools/run_tests.py --all
python tools/run_tests.py --negative gain
python tools/run_tests.py --negative step-latch
python tools/run_tests.py --negative pcm-tail-drop
python tools/run_tests.py --negative drive-type
```

The first command runs the tests. The other four break the design on purpose
and check that the tests notice. Use `--verilator-root` if Verilator is not on
your PATH.

The sound tables can be rebuilt from the original recordings:

```sh
python tools/make_assets.py --output build/regenerated-assets
```

The result is byte-identical to the tables in `assets/`. This has been
verified on Windows only.

## What is and is not covered

- The sounds are an effect, not an acoustic model. The floppy step is a
  recorded burst, not a measured single step of a particular drive.
- The hard disk has one seek sound, whatever the seek distance, and no
  spindle noise.
- The 3.5-inch set comes from a 1.44 MB drive. Machines with 720 KB drives
  get the same sound; it has not been compared with any 720 KB drive.
- Everything is simulation. Fitting, timing and listening tests on a board
  are the job of the core that uses the component.

## License

Copyright (c) 2026 rtzor (Palimbit) for this project's own work: the RTL,
tests, tools and documentation.

palimDriveSound is released under the
[GNU General Public License, version 3 or later](LICENSE)
(GPL-3.0-or-later).

The recordings are the work of other people and keep their licenses:

| Sound | Author and source | License |
| --- | --- | --- |
| 5.25-inch floppy step and motor (Panasonic JU-475-5) | Andrés del Campo, [RetroDriveSounds](https://github.com/andresdelcampo/RetroDriveSounds) | CC-BY-4.0 |
| 3.5-inch floppy step and motor (Alps DF354H148F) | Andrés del Campo, [RetroDriveSounds](https://github.com/andresdelcampo/RetroDriveSounds) | CC-BY-4.0 |
| Hard disk seek | Marco Bortolin, [IBMulator](https://github.com/barotto/IBMulator) | GPL-3.0-or-later |

The original recordings and their notices are kept unchanged in
`assets/source/`. The tables in `assets/` are shortened, filtered and
resampled versions of them; [NOTICE.md](NOTICE.md) lists exactly what was
changed. If you redistribute the sounds, keep those credits.

In practice: if you distribute an FPGA core that includes this component, the
core has to be distributed with its source under compatible terms.

The repository contains no BIOS, ROMs or disk images.

## Project history and records

Until 19 November 2026 the modules were called `drive_sound_pcm` and
`fdc765_step_events`. They gained the `palim_` prefix before the first
release, and there is no compatibility alias.

The project keeps a record of where every file came from:
[ORIGIN.json](ORIGIN.json), `assets/source/provenance.json` and the files in
`verification/`. Records and evidence written before the rename still use the
old names; that is intentional. These commands check the trail:

```sh
python tools/check_release.py
python tools/rename_record.py
```

They verify file inventories and hashes. They say nothing about whether the
component works.

Development happens in a private repository, `palimDriveSound-dev`. The
repository `palimDriveSound` receives the versions that are released.
