# Authorship and asset licenses

Copyright (c) 2026 rtzor (Palimbit) for the playback RTL, the FDC observer,
the tests, tools and documentation. Palimbit maintains this component, which
was extracted from the same author's PC1512 FPGA project; earlier private
revisions named the holder as "PC1512 FPGA contributors". It is licensed under
GPL-3.0-or-later; the full text is in LICENSE.

No license had been decided during private development. Until 19 November
2026 the working files carried a placeholder MIT header that the copyright
owner had not chosen; no copy was distributed under it. On that date the owner
set GPL-3.0-or-later, the first and only license this component has been
released under. The placeholder text is not shipped; dated records and
evidence that say "MIT" describe those private working files, not the current
terms.

The audio assets are the work of other authors and retain their own licenses.
CC-BY-4.0 material may be included in a GPL-3.0 work as long as its
attribution is kept, which this file and `assets/ATTRIBUTION.txt` do. Asset
names identify their role in playback.

| Playback asset | Original source and author | License | Modifications |
| --- | --- | --- | --- |
| `floppy.hex` | Andrés del Campo, RetroDriveSounds, Panasonic JU-475-5 POST recording | CC-BY-4.0 | Cropped burst, high-pass filter, antialias filtering, 48-to-12 kHz resampling, envelope and signed 7-bit quantization |
| `motor.hex` | Andrés del Campo, RetroDriveSounds, Panasonic JU-475-5 directory recording | CC-BY-4.0 | Cropped ambience, filtering, resampling, loop crossfade and signed 3-bit quantization |
| `floppy35.hex` | Andrés del Campo, RetroDriveSounds, Alps DF354H148F 3.5-inch drive loading DOS from a disk | CC-BY-4.0 | Cropped single head step, high-pass filter, antialias filtering, 48-to-12 kHz resampling, envelope and signed 7-bit quantization |
| `motor35.hex` | Andrés del Campo, RetroDriveSounds, the same Alps DF354H148F recording, spindle between steps | CC-BY-4.0 | Cropped ambience, filtering, resampling, loop crossfade and signed 3-bit quantization |
| `hd.hex` | Marco Bortolin, IBMulator, generic HDD `drive_seek.wav` | GPL-3.0-or-later repository distribution | Filtering, resampling, trimming and signed 7-bit quantization |

RetroDriveSounds source revision is `88a3fd41050bc7c0f8f9c3240f3a97146d786e4a`
for both drives. The author's notice, README and the unchanged 5.25-inch
recordings are under `assets/source/retro`; the unchanged 3.5-inch recording
is under `assets/source/retro35`. [Source repository](https://github.com/andresdelcampo/RetroDriveSounds).
[CC-BY-4.0 terms](https://creativecommons.org/licenses/by/4.0/).

IBMulator source revision is `48b5bb7a4733672e6fbc5c8b0e3b945ed5659e27`.
Original AUTHORS, COPYING, README and the unchanged recording are under
`assets/source/ibmulator`. The full GPL text is also retained in
`LICENSES/GPL-3.0-or-later.txt`. [Source repository](https://github.com/barotto/IBMulator).

`assets/source/provenance.json` preserves URLs, dates, paths, sizes and SHA-256
of the intake. `assets/recipe.json` describes the derived tables. The original
WAV recordings are audio inputs and are preserved byte for byte.

The PCM burst has not been established as one physical step of a stock PC1512
floppy drive. The 3.5-inch recording is of a 1.44 MB drive, not of the 720 KB
drive of any particular machine. The generic HDD asset has not been identified as the PC1512's
period MFM drive. These limits are preserved with the component.
