# Contributing to palimDriveSound

The recordings under `assets/` belong to other people. Keep their credits,
their CC-BY-4.0 and GPL-3.0-or-later terms, the unchanged originals in
`assets/source/` and the recipe that rebuilds the tables from them. A new
recording needs a clear licence before it can go in. The RTL, the tests and
the tools are GPL-3.0-or-later.

The player only makes sound. It must never feed the timing of the disk
controller, an IRQ, the DMA or READY, however convenient that might look.

When you report a result, say whether you simulated it, fitted it or listened
to it on a board, since those are three different claims. BIOS files, ROMs and
disk images do not belong in the repository.
