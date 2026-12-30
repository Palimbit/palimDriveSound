# Release review — 12 November 2026

Baseline: `34b4a10dba01745fd8317555fa45eb589b5216d5`.
The review did not change the revision that the machine cores use.

## Findings and corrections

Authored last-address impulses exposed dropped final PCM samples hidden by stock fade-to-zero tables. Corrected one-shot termination to emit all 512/256 samples. Assets, gains and clock are unchanged.

## Validation

72000 exact PCM samples, 16 volume pairs; 3986464 step checks across 16 SRT values; nonzero final-sample oracle; three compiled negatives; all three HEX assets reproduce byte for byte.

[Exact results and hashes](../evidence/review-20261112/summary.json).
Failed baselines and full logs remain in the review build archive. Expected
negative failures are distinct from tool failures; no hardware expectation is
replaced with a DUT-generated answer.

## Fidelity and optimization boundaries

Licensed recorded acoustic effect, not certified original PC1512 mechanism or individual head-step recordings. Audio never feeds controller timing.

Study scheduled ROM-port sharing inside the 4000-clock sample interval only with retrigger/latency equivalence and a fit. No LE or M9K saving claimed.

No new full-core fit, board timing, commercial BIOS/DOS boot or physical test
is claimed. Changed RTL needs host regression and fit/timing before adoption.
Unchanged logic does not imply every silicon behavior is known. No module is
removed merely to achieve an area target.

## Source-package preparation

README and current interface material are reviewed in English. New tests,
source lists where needed and limitations accompany the code. Historical
intake/provenance records are retained; additive maintenance records bind
changes to baseline/current hashes. Package checks verify file integrity,
local Markdown links, replacement characters and unexpected binary payloads.
Licenses, required reference records and reproducible audio originals are
intentional source-package contents, not temporary waste.

The review did not include a release, an update of the machine cores that use
the component, or any operation on a board (SD copy, JTAG, ARM or flash).
Primary recommendation: **correct incrementally**.
