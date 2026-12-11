# Provenance review (clean-room similarity review)

Owner: the maintainer. Specification: [spec/05-clean-room.md](../../spec/05-clean-room.md) (CLR-R11, CLR-R12, CLR-R13, CLR-R14, acceptance in section 5).

{{AppName}} is written from scratch. The spec, the decision log in `docs/decisions/`, and the unbroken commit history together are the evidence of independent creation. This folder holds the written reviews that check, before public releases, that no protected code reached the repository.

## 1. Who may do the review (the "dirty side")

The review compares this repository against the code of other Vietnamese input methods. Only someone who is **allowed to look at those codebases** may do it: the "dirty side". The rule has two halves:

- **Never an implementer.** Nobody who wrote or reviewed engine or input-host code for this project, human or AI agent, may perform or assist the review, because that would contaminate the clean side.
- **Never an AI agent session that also worked on this repository.** If an AI tool helps with the comparison, use a separate session and workspace that never touched this repository's implementation work, and treat its output as a lead, not as proof.

The reviewer should not write engine or input-host code afterwards for the areas compared, and must not hand any code, identifiers or table layouts of the other codebases to the clean side. The clean side only ever receives an abstract finding ("these table orderings in file X match") and rewrites from the spec.

The maintainer records who the reviewer is and why they qualify in each report.

## 2. When

| Moment | Requirement |
|---|---|
| Before the first public release | Full review (CLR-R13) |
| Before 1.0 | Full review (CLR-R13) |
| Every other public release | A report must exist (spec section 5 acceptance): either a delta review of the changes since the last report, or a recorded statement that no engine or input-host code changed since it |
| Any time a contribution looks suspicious | Targeted review of that change |

A public release is not published while a report has an unresolved match ([release runbook](../runbooks/release.md) section 2).

## 3. What is compared

Compare this repository against OpenKey and XKey in particular, and against the other implementations named in CLR-R1 and CLR-R2 where practical. Record the exact version of each codebase (tag or commit) that was compared. The comparison against other codebases is done by an outside reviewer under the [similarity review runbook](../runbooks/similarity-review.md) (since 2026-11-18): it names the paths, tools, thresholds and report format, and its reports hold no path of the compared projects either.

Compare at least:

1. **Identifiers**: names of types, functions, constants, enum cases and files.
2. **Data-structure layouts**: field orders, bit layouts, packed encodings, state-machine shapes.
3. **Table orderings**: key maps, character tables, vowel and consonant lists, tone tables, the order of entries in any data table.
4. **Comments**: wording, typos and unusual remarks.
5. **Test data and word lists**: copied fixtures, shared mistakes, shared quirks.
6. **Behavioural fingerprints**: unusual behaviours that are not in the spec and not required by Vietnamese orthography.

Suggested methods: automated token or identifier overlap measures between the two trees; extracting the identifier sets and diffing them; manual side-by-side reading of the key tables and the composition core; searching distinctive comment strings. Record the tools and versions used.

Common vocabulary is not a match: Vietnamese linguistic terms, Telex and VNI letters, Unicode code points and the names of Apple APIs will legitimately appear in every implementation. The report must say which similarities were judged inevitable and why.

## 4. Process

1. **Freeze the target**: record the commit SHA of this repository under review and the versions of the compared codebases.
2. **Run the comparison** (section 3) and fill in the [report template](report-template.md). Do not quote the other codebase's code in the report: give the location in this repository (file path and line range) and the nature of the similarity. The location in the compared project stays in the reviewer's own notes ([similarity review runbook](../runbooks/similarity-review.md) section 7); no path of a compared project goes into a report.
3. **Classify each finding**: `none`, `inevitable` (with reason), `suspect`, `match`.
4. **Remediate every `suspect` or `match`**: a clean implementer (not the reviewer) rewrites the affected code from the spec, without seeing the other code. The reviewer then re-checks only that the rewritten area no longer matches, and records the new commit SHA. Do not "tweak" the matching code: rewrite it.
5. **Close the report** with a conclusion, the reviewer's signature (name and date) and the maintainer's acknowledgement. Unresolved matches block the release.
6. **Store the report** in `docs/provenance/reports/YYYY-MM-DD-<release>.md`, committed on `main` without rewriting history.

## 5. Related rules

- **CLR-R11**: every source file carries an SPDX header (`MPL-2.0` in the engine packages, the `data/` pipeline and `spec/reference-model/`, `GPL-3.0-or-later` elsewhere; [ADR 0006](../decisions/0006-app-licence-and-pro-edition.md)). The review checks that no source file lacks one.
- **CLR-R12**: the git history is intact from the first commit. No squashing of the early history and no history rewriting on `main`, apart from the rewrites when the repository became public that CLR-R12 records (15 and 16/11/2026: authors, dates and order kept, the original history kept privately with the maps of commit IDs). The review lists the first commit and confirms continuity.
- **CLR-R14**: external contributors confirm they followed the clean-room rule, through the DCO sign-off and the pull request attestation ([CONTRIBUTING.md](../../CONTRIBUTING.md) section 2).
- **CLR-R6 and CLR-R7**: word lists, corpora, icons and images have recorded permissive licences or original authorship ([THIRD_PARTY_NOTICES.md](../../THIRD_PARTY_NOTICES.md)). The review cross-checks that file.
- **CLR-R8**: this repository's AI agents use a new, empty memory project. The review notes whether any agent worked with a memory store that held other input methods' internals.

## 6. Acceptance

- A report exists in `docs/provenance/reports/` for each public release, with no unresolved matches.
- `THIRD_PARTY_NOTICES.md` lists every dependency, word list and asset with its licence.
- The agent instructions file contains the clean-room notice from CLR-R10 ([CLAUDE.md](../../CLAUDE.md), [AGENTS.md](../../AGENTS.md)).

## 7. Asset sources (CLR-R7)

Every icon, image and piece of artwork in the repository has a recorded source. The review (section 3) checks
that each asset below still matches its record and that no new asset arrived without one.
[THIRD_PARTY_NOTICES.md](../../THIRD_PARTY_NOTICES.md) section 4 carries the same entries with licences;
`scripts/tests/test_docs_and_workflows.py` (`AssetRecordTests`) fails when an image has no entry in either file, or when
an SVG has no source comment. Pa's original SVGs under `assets/` are exempt from the comment while they stay
byte-identical to the files Pa supplied (the test pins their SHA-256): the project never edits the product owner's originals. Every image file in the repository is listed, shipped or not.

| Asset | Files | Source record | Origin | Status |
|---|---|---|---|---|
| Source artwork (Pa) | `assets/keyvi_logo.png`, `assets/keyvi_menubar_on_light.svg`, `assets/keyvi_menubar_on_dark.svg`, `assets/keyvi_menubar_off_light.svg`, `assets/keyvi_menubar_off_dark.svg` | This table and THIRD_PARTY_NOTICES.md section 4 | Pa's own artwork, supplied on 2026-11-13 (decision S7), commit `e6b3855` | Source files; every icon below is generated from them |
| App icon | `App/Resources/Assets.xcassets/AppIcon.appiconset/icon_16x16.png`, `App/Resources/Assets.xcassets/AppIcon.appiconset/icon_16x16@2x.png`, `App/Resources/Assets.xcassets/AppIcon.appiconset/icon_32x32.png`, `App/Resources/Assets.xcassets/AppIcon.appiconset/icon_32x32@2x.png`, `App/Resources/Assets.xcassets/AppIcon.appiconset/icon_128x128.png`, `App/Resources/Assets.xcassets/AppIcon.appiconset/icon_128x128@2x.png`, `App/Resources/Assets.xcassets/AppIcon.appiconset/icon_256x256.png`, `App/Resources/Assets.xcassets/AppIcon.appiconset/icon_256x256@2x.png`, `App/Resources/Assets.xcassets/AppIcon.appiconset/icon_512x512.png` and `App/Resources/Assets.xcassets/AppIcon.appiconset/icon_512x512@2x.png` (16 to 512 pt at 1x and 2x) | Header of `scripts/make-app-icon.py`, this table | Generated on 2026-11-13 by `scripts/make-app-icon.py app-icon` from `assets/keyvi_logo.png`: keycap cut out with a rounded-square mask, soft shadow, Apple's macOS icon grid | Final artwork from Pa; re-run the script when the logo changes |
| Menu-bar status icons (9 states: `StatusIcon-vietnamese`, `StatusIcon-english`, `StatusIcon-paused`, `StatusIcon-notWorking`, `StatusIcon-permissionMissing`, `StatusIcon-ignoredApp`, `StatusIcon-secureInputVietnamese`, `StatusIcon-secureInputEnglish`, `StatusIcon-capturing`) | `App/Resources/Assets.xcassets/StatusIcon-*.imageset/*.svg` (light, dark, light high contrast, dark high contrast) | XML comment at the top of each SVG | `vietnamese` and `english` (light, dark) are Pa's `assets/keyvi_menubar_on_*` and `keyvi_menubar_off_*` files with a source comment added; the high-contrast variants and the other states are derived from the same mark by `scripts/make-app-icon.py menu-bar` on 2026-11-13 (`permissionMissing`, the warning badge, on 2026-11-15) | Final artwork from Pa; `menu-bar --check` (scripts/tests) fails when a file drifts from the generator |
| Status glyph loader | `App/Sources/Shell/StatusGlyph.swift` | Header comment of the file | Original code written for this repository; loads the catalog images and draws no artwork (fallback: the system "keyboard" SF Symbol, requested by name, not bundled) | Current |
| Donation VietQR code (`DonationVietQR`) | `App/Resources/Donation.xcassets/DonationVietQR.imageset/vietqr.png`, `site/static/assets/qr/vietqr.png` (the same file) | This table, THIRD_PARTY_NOTICES.md section 4 and [donation setup](../runbooks/donation-setup.md) | Generated on 2026-11-13 by `scripts/make-vietqr.py` from Pa's bank details (decision S8) with the keycap of `assets/keyvi_logo.png` in the centre; rendered with the `qrcode` and Pillow packages (generation tools, not shipped) | Final; no MoMo code (S8). Pa scans it with two banking apps before the first public build |
| Website icons | `site/static/favicon.svg`, `site/static/favicon.ico`, `site/static/apple-touch-icon.png` | XML comment in `favicon.svg`, this table and THIRD_PARTY_NOTICES.md section 4 | Generated on 2026-11-13 by `scripts/make-app-icon.py site` from Pa's artwork (the KV mark for the SVG, the cut-out keycap for `favicon.ico`, the photo for the touch icon); the page header's inline mark repeats the shapes of `favicon.svg`. The raster logo files `assets/brand/app-icon-64.png` and `app-icon-128.png` were removed on 2026-11-17, since no page used them after the redesign | Final; replaces the interim "V" favicon of commit `4b77ba8` |
| Input method spike icon (not shipped) | `SpikeIMK/Resources/SpikeIMK.tiff` | Header comment of `SpikeIMK/Tools/make-icon.py` | Original pixel art generated on 2026-11-13 (commit `82012a6`) by `SpikeIMK/Tools/make-icon.py`, which regenerates it | Test target only, never released |

## Index of reports

| Date | Release | Reviewer | Result | Report |
|---|---|---|---|---|
| 2026-11-17 | 1.0.0 (first public release and 1.0) | Independent clean-side review session (report section 2) | Record checks pass, no match found; the comparison against other codebases is outstanding (report note N1), commissioned on 2026-11-18 under the [similarity review runbook](../runbooks/similarity-review.md) (report section 9) | [2026-11-17-1.0.0.md](reports/2026-11-17-1.0.0.md) |
| 2026-11-18 | 1.0.1 (delta over 1.0.0, from `1.0.1-beta.1`) | Independent clean-side review session (report section 2) | Pass with notes: record checks of `4ebe3bd9..df0a6bb0`, no match found, including the escape rule change that shipped in 1.0.0 after its review; one notice row to add (report note N2); the comparison against other codebases is commissioned and pending (report note N1) | [2026-11-18-1.0.1.md](reports/2026-11-18-1.0.1.md) |
| 2026-11-19 | 1.0.1-beta.2 (addendum to the 1.0.1 report, `bab9473d..7a4c06b6`) | Independent clean-side review session (report section 9.1) | Pass with notes: record checks of the input host's late focus handling, diagnostics and integration harness, no match found, one finding inevitable (Apple's Accessibility error codes); the comparison against other codebases is still pending and must cover the 20 changed files of the input host and injection (report sections 9.5 and N1) | [2026-11-18-1.0.1.md](reports/2026-11-18-1.0.1.md), section 9 |
| 2026-11-19 | 1.1.0 (delta over 1.0.1, `main..833501bb` on `integration/1.1.0`, the typo correction) | Independent clean-side review session (report section 2) | Pass with notes: record checks of 71 commits, no match found; the 26 new SCOWL lists are byte-identical to the pinned archive and the shipped guard filter rebuilds from them bit for bit; the keyboard table derives from the public QWERTY layout (note N6 answered); three findings inevitable (a public hash and the Bloom construction, the QWERTY layout, the Telex keys); the comparison against other codebases is still pending and must cover 34 changed files (report section 5.5 and N1); the merge of stable 1.0.1 and the developer-words data change need an addendum before `1.1.0-beta.1` (N11) | [2026-11-19-1.1.0.md](reports/2026-11-19-1.1.0.md) |
| 2026-11-22 | 1.1.0-beta.1 (addendum to the 1.1.0 report, `833501bb..2007860e`) | Independent clean-side review session (report section 9.1) | Pass with notes: record checks of the developer words added to the tech-always list, the `w` doubling changes REG-40 and REG-41 with their measurement harness, and the merges of the stable 1.0.1, no match found; the data build reproduces and the merges brought nothing under the reviewed paths; the comparison against other codebases is still pending and must now cover 40 changed files (report sections 9.5 and N1); commits after `2007860e` follow the rule of report section 9.8 | [2026-11-19-1.1.0.md](reports/2026-11-19-1.1.0.md), section 9 |
| 2026-11-23 | 1.1.0-beta.2 (addendum to the 1.1.0 report, `28dbd6d0..dec3a14f`, REG-42) | Independent clean-side review session (report section 10.1) | Pass with notes: record checks of the undo of a context restore (ENG-R706) with its tests, fuzz invariant and measurement harness, no match found, one finding inevitable (the public FNV-1a hash in the harness); no data, notice or dependency changed and the inputs of the measurement reproduce bit for bit; the differential figures were not measured again and no Swift suite was run (report notes N16 and N12); the comparison against other codebases is still pending and must now cover 41 changed files (report sections 10.4 and N1); commits after `dec3a14f` follow the rule of report section 10.7 | [2026-11-19-1.1.0.md](reports/2026-11-19-1.1.0.md), section 10 |
| 2026-12-02 | 1.0.2 (patch release from `v1.0.1`, `43a3387e..90b9ff57`) | Independent clean-side review session (report section 2) | Pass with notes: record checks of the updater identity check, the host state log fields, the status menu session and the Word compatibility rule, no match found, one finding inevitable (Apple's Accessibility role constants); no engine change, and the comparison against other codebases is still pending and must cover the three changed input host files (report note N1) | [2026-12-02-1.0.2.md](reports/2026-12-02-1.0.2.md) |
| 2026-12-11 | 1.1.1 (stable; addendum to the 1.1.0 report, `2ced892a..721cb76d`) | Independent clean-side review session (report section 11.1) | Pass with notes: record checks of the merge of 1.0.2 into the 1.1 code, the upgrade and egress test of the virtual machine lab and the 1.1.1 update experience (the 6-hour check, the waiting-update line with its direct install, the updated line), no match found, one finding inevitable (the names and formats of Sparkle, Apple and DNS); the engine and its data are those of `1.1.0-beta.2`, the hand-resolved merges brought exactly the reviewed deltas, and the Sparkle facts the code relies on hold at the pinned revision; no Swift suite was run (report note N12) and ADR 0013, which the spec cites, is not in the tree yet (report note N24); the comparison against other codebases is still pending and must now cover 45 changed files (report sections 11.5 and N1); commits after `721cb76d` follow the rule of report section 11.8 | [2026-11-19-1.1.0.md](reports/2026-11-19-1.1.0.md), section 11 |
