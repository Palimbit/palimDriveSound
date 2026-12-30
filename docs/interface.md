# Interface contract

## PCM player

`palim_drive_sound_pcm` uses one synchronous 48 MHz clock, reset and master enable.
A divider advances one sample every 4,000 service clocks, at 12 kHz.
Inputs must be synchronous to the service clock. A one-clock `floppy_step` or
`hd_seek` pulse starts or retriggers the corresponding fragment. Pulses between
sample ticks remain pending until the next tick. Several pulses within one
audio-sample interval coalesce into one retrigger.

`floppy_motor` enables the quiet looping motor sample. Disabling it immediately
gates that contribution. The floppy and HD volume inputs are independent
two-bit Normal/Low/High/Off selectors, encoded 0/1/2/3. `sample_out` is signed
11-bit PCM within ±528. A host mixer supplies headroom or saturation when
combining it with other sources.

Master disable and reset suppress PCM immediately and clear dividers, active
fragments and pending events. ROM output registers retain their synchronous RAM
inference. Active/valid flags suppress their old contents after re-enabling.
Audio state has no output to CPU READY, DMA, IRQ, disk commands or memory arbitration.

The parent keeps its option bits, menu, output mixer and DAC. The component has
no host firmware or storage-service dependency. Its HEX files are FPGA memory
initialization assets supplied at build time.

## Sound sets and drive types

Two parameters choose the floppy sound sets: `SET_525` (default 1) holds
`floppy.hex` and `motor.hex`, `SET_35` (default 0) holds `floppy35.hex` and
`motor35.hex`. Each set is one `palim_drive_sound_floppy` instance with its
own step one-shot, motor loop and pending-step latch; a set that is not
selected has no logic and no table space. `hd.hex` is always present.

The tables share two read-only memories. The 7-bit memory holds the 5.25-inch
step (512 entries), the 3.5-inch step (512) and the hard disk seek (256), in
that order, for the sets present; the 3-bit memory holds the 5.25-inch motor
loop (1,024) and then the 3.5-inch one. The player reads each table's next
entry in turn, one memory read per clock in a cycle of four, and plays it at
the following 12 kHz tick, so the samples and their timing match a player
with one memory per table. Every step and seek table starts with a zero
entry, which plays when a step or seek restarts it.

`drive_motor[1:0]`, `drive_step[1:0]` and `drive_35[1:0]` describe drives A
(bit 0) and B (bit 1): motor on, a one-clock head-step pulse, and the drive
type, 1 for a 3.5-inch drive and 0 for a 5.25-inch drive. The type may change
at any time; it selects the set that hears the drive's motor and steps from
the next clock. A drive whose set is not present plays the set that is. The
two drives of one type share their set: their steps retrigger the same
one-shot and their motors gate the same loop. Drives of different types play
at the same time, each set with its own tables, and their levels add before
the floppy volume.

`floppy_motor` and `floppy_step` play the 5.25-inch set, or the 3.5-inch set
when it is the only one present. A core that uses only them ties the three
per-drive inputs to zero. With both sets present the floppy level can reach
110 and `sample_out` stays within ±748; with one set the bound is ±528.

## Optional FDC observer

`palim_fdc765_step_events` accepts a service clock, reset, one-microsecond enable,
two drive-seeking bits, two starting pulses, the shared four-bit SRT value and
`rate_500`.
A starting pulse while seeking latches that drive's SRT. Its step-event period
is `2000 * (16-SRT)` microsecond enables with `rate_500` low, and
`1000 * (16-SRT)` with it high. The step rate time of the controller counts
periods of its clock: one unit is 1 ms with the clock of the 500 kbit/s rate
and 2 ms with half that clock, at 250 kbit/s (WD37C65 data sheet, Specify
command). A host that only runs at 250 kbit/s ties `rate_500` to zero. A change
of rate during a seek applies from the next unit.
Later SRT changes leave that active seek's reload value intact.

Stopping a seek or resetting clears that drive's timing state. The two drives
run independently. Coincident head movements combine into one output pulse,
`step_event`. `step_events[1:0]` carries the same pulses per drive for a
player that tells the drive types apart. The host FDC supplies its
actual seek activity and remains responsible for the emulated disk timing.

An HDD controller supplies its existing seek-event output directly to the PCM
player. The component does not execute HDD command protocols or infer head
motion from SD sector transfers.

## ROM lengths and retrigger boundaries

The floppy one-shot emits 512 samples (42.667 ms at 12 kHz); HD emits 256 samples
(21.333 ms). A retrigger restarts at sample 0 on the next sample tick; that tick
wins over finishing an old fragment. The test fixtures put a nonzero value in the
last entry of each table, so a dropped final sample is detected even though the
recorded tables fade to zero. All 1024 motor samples loop while its contribution
is enabled.

Per-device Off only changes gain; fragment positions/events keep progressing.
Master disable or reset clears the divider and pending playback. The 4000-clock
period is relative to the 48 MHz service domain; using another clock without a
new divider changes pitch and duration. No CDC is present for event inputs.

Test-only fixtures under sim/assets/tail are authored impulses and are not
replacement recordings. Each test suite selects its own asset set explicitly;
production continues to use the licensed assets listed at component level.
The host must preserve their basenames for $readmemh and implement its output
mixer/headroom. Audio cannot feed CPU READY, IRQ, DMA or controller state.
