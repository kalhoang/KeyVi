# 03. Product specification

Prefix: PRD-R

This file defines what {{AppName}} is for, who it serves, how it looks and behaves from the user's point of view, and which defaults it ships with. Typing rules live in `01-engine.md` (ENG-R), macOS integration (event tap, injection, permissions, per-app compatibility rules) in `02-platform.md` (PLT-R), quality and release in `04-quality-release.md` (QA-R), provenance in `05-clean-room.md` (CLR-R). Where this file states a behaviour that another file implements, the other file owns the mechanism and this file owns the user-visible outcome. Status: draft, 2026-11-13, adversarial review applied (defaults aligned with `01-engine.md`, minimum macOS aligned with `02-platform.md`).

Placeholders: `{{AppName}}` (display name), `{{app-slug}}` (ASCII slug: bundle ID `vn.kal.{{app-slug}}`, Homebrew cask `{{app-slug}}`, site `{{app-slug}}.kal.vn`). Do not invent a name.

---

## 1. Product principles

These are tie-breakers. When two requirements conflict, the earlier principle wins.

1. **Typing never breaks.** No key sequence may crash the app, freeze the machine, eat characters or leave stray characters. When unsure, pass the key through unchanged (fail open). A missed tone mark is a small annoyance; a lost word or a frozen Mac is a reason to uninstall.
2. **Right by default.** A new user who never opens Settings must get the best behaviour for typical Vietnamese writing mixed with English. A support answer of the form "turn on setting X" is a bug in the defaults, not a fix.
3. **Invisible when it works, honest when it does not.** No popups, nags or animations during normal typing. When something is wrong (missing permission, Secure Input held by another app, an app that cannot be supported), say exactly what, which app, and what the user can do.
4. **Private by construction.** Typed content never leaves the Mac and is never written to disk, with one exception the user starts by hand: a typing trace for a bug report (section 11.2), limited to 60 to 180 seconds, shown with a visible countdown, reviewed by the user before sharing, deleted after 24 hours and never sent automatically. The only automatic network traffic is the update check (while an update installs, macOS may also check the update's signing certificate with Apple, a request of the system that carries no data of the app, `02-platform.md` PLT-R906, amended 2026-11-23). No telemetry, no analytics SDK, no "anonymous usage data".
5. **Few settings.** Every setting is a maintenance cost and a support question. A setting exists only if real users need both values. Per-app special cases are data, not settings.
6. **Restore exactly what was typed.** Undo and English restore reproduce the user's own keystrokes (digits stay digits in VNI, doubled letters stay doubled), never a re-encoded guess.

---

## 2. Personas and top jobs

| Persona | Typical apps | Top jobs | What breaks today (from public bug reports) |
|---|---|---|---|
| **Office worker (Linh)** | Excel, Google Sheets, Word, Outlook, Chrome/Edge/Safari, Zalo, Messenger, Teams | Type long Vietnamese text fast in documents, spreadsheet cells, chat and web forms; search in the browser address bar | Duplicated or swallowed letters in Sheets/Excel cells and sheet names, address-bar autocomplete duplicating letters, first letter lost in Safari on Sheets |
| **Developer (Minh)** | Terminal, iTerm2, Ghostty, tmux, VS Code, Cursor, JetBrains IDEs, Claude Code / CLI agents, Slack, browser | Write code and commands in English all day, switch to Vietnamese for chat and commit messages, never get `đ` from `dd` or `tét` from `test` | English words getting marks (text, user, case, wifi, USB), lost characters in terminals and CLI agents, ESC being hijacked, IDE lag |
| **Designer (Trang)** | Figma (app and web), Adobe Illustrator/Photoshop/InDesign, Affinity, Canva, DaVinci Resolve | Type Vietnamese in text layers; use single-key tool shortcuts (V, T, Backspace to delete a shape) without interference | Backspace or Delete on a selected shape interpreted as text editing, lag in Illustrator, tool shortcuts swallowed |
| **Gamer (Khoa)** | Steam games, League of Legends, Valorant chat, Discord | WASD and hotkeys must never be touched or delayed; Vietnamese only in chat | Game input lag when the IME queries apps per keystroke |
| **Bilingual writer (Hà)** | Notion, Obsidian, Google Docs, Pages, Telegram, Messenger, X/Facebook in the browser | Mix Vietnamese and English inside one sentence without switching; edit a word after moving back with Backspace; type proper nouns and place names (Buôn Ma Thuột, Krông Pắc) | Restore damaging valid words and names, losing the edit context after `, ` or `. `, jitter in Notion |

PRD-R1 Every release MUST be checked against the top jobs above for the apps listed in the "Tier 1" column of the compatibility matrix (section 9, QA-R in `04-quality-release.md`).

---

## 3. Scope

### 3.0 P0: the product owner's daily annoyances (must be fixed before anything else ships)

Pa uses the predecessor (XKey) every day. These three problems are the reason this product exists; each one is a release blocker for v0.1 and has an automated test.

| ID | What happens today | What {{AppName}} does | Requirements |
|---|---|---|---|
| P0-1 | Vietnamese typing is blocked "at random" in some apps, most often iTerm2, as if a password were being typed. Cause: iTerm2 turns on secure keyboard entry by itself when it thinks a password prompt is showing; while any app holds secure input, macOS stops delivering keys to every keyboard tool (Apple TN2150), so no event-tap input method can work. | Never pause on guesses, only on the OS secure-input state or a real password field; say in the menu which app holds secure input and how to turn it off (iTerm2 included); resume on the very first key after it is released; spike whether an IMKit input source keeps working in terminals under secure input. | PLT-R395 to PLT-R398D |
| P0-2 | Slang cannot be typed: the `dz` onset (`dzô`, `dzậy`) is impossible because only one-letter extra onsets were allowed; `hẹo` works "sometimes". Cause of the second: a dictionary without `hẹo` restored it to `heoj`, but only when Space ended the word. | Validity comes from the rules of Vietnamese spelling, not a dictionary, so any valid syllable (`hẹo`) is kept; `dz` and `z` are accepted slang onsets; the result never depends on which key ends the word. | 01-engine.md 3.3, ENG-R316, REG-28, REG-29 |
| P0-3 | Automatic return to English works only with Space; `, . ; : ! ?` leave `tẽt`, so the user types Space then Backspace. | Every boundary key (all punctuation, Return, Tab, whitespace) runs the same commit as Space; the punctuation reaches the app after the correction; Return is delivered only after the correction, so a chat app never sends the wrong word. | ENG-R910, ENG-R803, 13.9.1 (B053-B064), REG-30 |

- **PRD-R0** A build that fails any P0 test MUST NOT be released, including private alphas.

### 3.1 v1.0 scope (MUST)

PRD-R2 v1.0 MUST include:
- Telex and VNI typing methods with the full Vietnamese syllable inventory (`01-engine.md`).
- Automatic English restore, on by default, with no download.
- Traditional and modern tone placement styles.
- One global VI/EN toggle hotkey plus per-app VI/EN memory.
- Per-app rules (always English, always Vietnamese, remember, ignore app).
- Macros (text expansion) with import and export.
- Menu bar status indicator and menu.
- Onboarding with permission guidance and a practice field.
- Settings window (small, section 7).
- Apps page with compatibility status and per-app rules (section 9).
- Diagnostics and one-click bug report without typed content (section 11).
- Sparkle 2 updates with stable and beta channels (section 12).
- Vietnamese and English UI (section 14).
- Settings export, import and reset to defaults.
- Layout-independent key mapping (QWERTY, QWERTZ, AZERTY, Dvorak, Colemak).
- Universal binary (Apple silicon and Intel).

### 3.2 Non-goals for v1.0

PRD-R3 The following MUST NOT ship in v1.0. Each line has the reason so nobody re-adds it casually.
- Legacy encodings (TCVN3, VNI-Windows, CP1258) for typing output: rarely used, were broken in XKey, and every encoding multiplies test cases. Unicode precomposed (NFC) only.
- Text conversion tool between encodings: roadmap candidate, separate window, not part of the typing path.
- Translation, AI rewriting, word suggestions, autocomplete: requires network or large models and conflicts with principle 4.
- Clipboard history, emoji pickers, themes: out of product focus.
- Window-title regex rules: XKey's global title rules misfired across apps. Per-app rules plus compatibility profiles cover the need.
- iCloud sync: export/import covers it for v1; sync is on the roadmap (1.x) as opt-in.
- Mac App Store or sandboxed edition: an event-tap input method needs Accessibility, which the sandbox does not allow. VERIFY whether an IMKit-only sandboxed edition is worth a separate product later (PHTV is attempting one).
- Windows, Linux, iOS, Android.
- Custom user-defined typing methods.
- Quick Telex consonant shortcuts (`cc` to `ch`, `kk` to `kh`, `nn` to `ng`, `tt` to `th`, `gg` to `gi`, `f`/`j`/`w` as `ph`/`gi`/`qu` at word start): on by default in XKey they mangled ordinary typing (`cc` became `ch`, `kkk` became `khk`); not offered even as an option (ENG-R121).
- A switch for "type tone marks anywhere in the word": tone, modifier and `đ` keys always work after later letters (`vieetj`, `caanf`, `dangd`), so there is nothing to switch (ENG-R107). XKey's most common support answer was "turn this on", which means it should never have been off.
- Auto-capitalisation of sentences: intrusive and frequently reported as broken; macOS and most apps already offer it.

### 3.3 Roadmap

| Stage | Audience | Entry criteria | Exit criteria |
|---|---|---|---|
| **Private alpha** (0.1.x) | Pa plus up to 10 invited testers, direct DMG | Engine corpus green, fuzz clean, onboarding usable | 2 weeks of daily use by Pa with zero lost-text incidents; all Tier 1 apps pass the compatibility script; no crash reports |
| **Closed beta** (0.5.x) | 50 to 150 testers from a signup form, beta appcast | Bug report flow works end to end; Apps page shows real profiles | Reopen rate under 15%; no P0 open; median time to fix P1 under 7 days; migration import tested from XKey and OpenKey exports |
| **Public beta** (0.9.x) | Anyone, website + Homebrew tap, beta channel default for this stage | Notarized, signed updates proven across 3 consecutive releases without settings loss | 4 weeks without a P0; compatibility matrix covers Tier 1 and Tier 2 with verified dates; provenance review done (CLR-R13) |
| **1.0** | Everyone, stable channel | All PRD-R and QA-R MUST items met | n/a |
| **1.x candidates** | | | Opt-in iCloud sync of settings and macros; per-website memory in browsers (VERIFY feasibility without per-keystroke Accessibility calls); encoding converter; Telex+VNI combined method; optional IMKit marked-text mode for apps that cannot accept injected backspaces; typo and spelling correction (PRD-R4A, planned for 1.1.0) |

PRD-R4 Each stage transition MUST be recorded as a decision in `docs/decisions/` with the exit criteria evidence.

PRD-R4A Typo and spelling correction *(backlog, the product owner's decision of 16/11/2026: built after 1.0 ships, not part of 1.0; planned for 1.1.0 and on by default, the product owner's decision of 18/11/2026, `docs/decisions/0009-pa-decisions-2026-11-18.md`)*. At the commit of a word (a boundary key), {{AppName}} replaces a clearly mistyped word with the one word it was meant to be, offline, from bundled data, with no suggestion list (the 3.2 non-goal "word suggestions, autocomplete" stays). Direction agreed with the product owner, to be specified in `01-engine.md` before any code:
- Vietnamese first: a word that is valid Vietnamese is never corrected, nor an English word of the lexicon, a word on the user's lists (ENG-R860) or a word the learned memory holds. Only a word that is neither valid Vietnamese nor English is a candidate.
- Only one-key mistakes (two neighbouring letters swapped, one letter missing, one extra, one neighbouring key), only when exactly one word fits, and only for words of at least five letters: `androdi` gives `android`, `gramar` gives `grammar`. English typos first; Vietnamese typo patterns next, and only the unambiguous ones (a mistyped Vietnamese syllable is usually close to many valid ones).
- Never in the `code` context (terminals, code editors), in links, e-mail addresses and paths, or in words written in capitals.
- Escape right after a correction gives the typed word back (as after a revision, ENG-R829); a word the user gave back is never corrected again (learned per user), and a "do not correct" list sits with the keep lists.
- Case study (product owner, 16/11/2026): `gramar` composes "grẩm" today, because the Tier B onset clusters for place names (`gr` as in `Ia Grai`, 01-engine.md 3.3) make it a Tier B syllable and L6 keeps it when the raw keys are not English. The product owner chose to leave it until this feature exists, so the correction MUST treat a word that is only Tier B through such a cluster, with raw keys that are not English, as a candidate: `gramar` gives `grammar`.
- Default: **on**, with a switch in Settings (product owner, 18/11/2026; the integrator had recommended on, given the strict conditions above). Like every default (PRD-R5, PRD-R6), a user who turns it off keeps that choice across updates. The engine section in `01-engine.md` is written by the spec track before any code.

---

## 4. Defaults

PRD-R5 The app MUST ship with exactly the defaults below. Changing a default after 1.0 requires a decision record and a release-note entry; existing users keep their explicit choices.

PRD-R6 A setting the user never touched MUST follow future default changes; a setting the user changed MUST be preserved across updates forever (store "unset" distinctly from "set to the default value").

| # | Setting (UI label vi / en) | Default | Why |
|---|---|---|---|
| D1 | Kiểu gõ / Typing method | **Telex** | Most common method among Vietnamese Mac users; VNI one click away in onboarding and menu |
| D2 | Kiểu đặt dấu / Tone placement | **Traditional (hòa, thủy, khỏe)** | Matches what most Vietnamese readers see in press, law and the long-standing default of popular Windows IMEs, so text "looks normal" to recipients. Modern (hoà, thuỷ, khoẻ) is one toggle away. Evidence recorded in ENG-R510: Decision 1989/QĐ-BGDĐT (25 May 2018), Article 8, prescribes the modern placement for curricula and textbooks only, so readers taught after 2018 may prefer modern. Confirmed by the product owner on 13/11/2026; the setting stays |
| D3 | Đặt dấu tự do / Type tone marks anywhere in the word | **Always on, not a setting** | Users type the tone key after the final consonant (`vieetj`, `tieengs`), in the middle, or the `đ` key at the end (`dangd`); the engine's viability rule makes this safe for every valid syllable (ENG-R107). XKey's most common support answer was "turn this on", which is why it is not a switch here |
| D4 | Tự khôi phục từ tiếng Anh / Automatic English restore | **On** | #1 request; words like text, user, case, wifi, USB, with, this must come out unchanged. Bundled data, no download (data licence per CLR-R6) |
| D5 | Telex: `w` đứng riêng thành `ư` / Telex: lone `w` becomes `ư` | **On** | Standard Telex; English restore reverts `w` in English words. Off for users who never want it |
| D6 | Telex: phím `[` `]` thành `ơ` `ư` / Bracket keys produce ơ, ư | **Off** | Mangles code and Markdown (`[`, `]` typed twice produced `?`-like output in XKey reports) |
| D7 | Gõ tắt phụ âm nhanh / Quick consonant shortcuts | **Not offered** (non-goal, section 3.2) | Mangles normal typing (cc becomes ch, kkk becomes khk); the engine does not implement it (ENG-R121) |
| D8 | Phím khôi phục từ vừa gõ / Restore-last-word hotkey | **Escape**, with an on/off setting (decision of the product owner, 13/11/2026) | One key that users of other input methods know, free inside a word in ordinary text fields. The key is consumed only if the current word contains a transformation, or right after a commit that changed a word by itself (a restore that the words before decided, a revision of the previous word or a typo correction: ENG-R706, ENG-R829, ENG-R1117; the first added on 23/11/2026, REG-42); a second consecutive press always passes through (ENG-R701, ENG-R702), so Escape still closes Spotlight and dialogs. Compatibility rules turn it off automatically in terminals, IDEs and code editors, games and remote desktop clients, and in launchers such as Spotlight, Raycast and Alfred, where Escape has its own meaning (PLT-R353) |
| D9 | Viết tắt (macro) / Macros | **On, empty list** | Costs nothing until the user adds an entry |
| D10 | Viết tắt khi ở chế độ tiếng Anh / Expand macros in English mode | **Off** | Prevents surprise expansions while coding |
| D11 | Phím chuyển Việt/Anh / VI/EN toggle hotkey | **Tap Control+Shift** (press and release both modifiers, no other key or click in between, within 500 ms) | Same muscle memory as Unikey/EVKey on Windows; no clash with macOS input-source shortcuts (Control+Space, Control+Option+Space), Spotlight (Command+Space), Character Viewer (Control+Command+Space) or the Globe key. Holding the chord for other shortcuts does not toggle |
| D12 | Nhớ Việt/Anh theo ứng dụng / Remember VI/EN per app | **On** | Developers live in English in terminals and Vietnamese in chat; one switch per app teaches the app forever |
| D13 | Chế độ cho ứng dụng mới / Mode for an app seen for the first time | **Inherit current mode** | Least surprise |
| D14 | Hiện thông báo nhỏ khi chuyển / Show switch indicator | **On**, only on manual toggle | Silent mode errors are a top annoyance; no indicator on automatic per-app switches |
| D15 | Âm thanh khi chuyển / Sound on switch | **Off** | Noise in shared spaces |
| D16 | Bấm biểu tượng để chuyển Việt/Anh / Click menu bar icon to toggle | **Off** | macOS convention is click to open menu; offered because users asked |
| D17 | Khởi động cùng hệ thống / Open at login | **On** (shown pre-checked in onboarding) | An IME that does not start is a broken IME |
| D18 | Ngôn ngữ giao diện / Interface language | **Vietnamese** | Target users are Vietnamese, many run macOS in English; English selectable |
| D19 | Tự động kiểm tra cập nhật / Check for updates automatically | **On**, every 6 hours on every channel (daily before 1.1.1; PRD-R50, amended 2026-11-23) | Fixes for app compatibility must reach users |
| D20 | Tự động cài cập nhật / Install updates automatically | **On**, installs on next quit or restart, never mid-typing | Users should not run stale builds; install timing never interrupts |
| D21 | Kênh cập nhật / Update channel | **Stable** | Beta is opt-in |
| D22 | Tạm dừng khi dùng bộ gõ khác (Nhật, Trung, Hàn...) / Pause while a non-Latin input source is active | **Always on, not a setting** | Typing `kore` in a Japanese IME must not become `kỏe` |
| D23 | Ô mật khẩu / Secure Input | **Always pass through, not a setting** | Security |
| D24 | Bố cục bàn phím / Keyboard layout | **Follow the active macOS layout, not a setting** | Layout independence is automatic |
| D25 | Bảng mã / Output encoding | **Unicode NFC, not a setting** | Legacy encodings are a non-goal |
| D26 | Ghi lại thao tác gõ để báo lỗi / Typing trace for a bug report | **Not a setting: on-demand action** (60 s, at most 180 s, visible countdown, deleted after 24 h) | The only case where typed content touches the disk, under the user's eyes (section 11.2, PLT-R905). Everything else in diagnostics is content-free at all times |
| D27 | Đồng bộ iCloud / iCloud sync | n/a in v1 | Roadmap, opt-in |
| D28 | Nhớ cách bạn chọn giữa từ tiếng Anh và tiếng Việt / Learn which reading you choose | **On** | Decision of the product owner, 15/11/2026: per user, all apps, from corrections and silent acceptance; the list is visible and clearable (PRD-R78) |
| D29 | Sửa lại từ trước khi từ sau cho biết ngôn ngữ / Fix the previous word once the next word shows the language | **On**, under Advanced, also at Return in chat apps (decision of the product owner, 15/11/2026) | `tricky as hell` and `tricky á nha` both come out right; off automatically where edits are fragile (PLT-R357), except that in terminals and code editors it still gives a command word that starts a Vietnamese line its Vietnamese display once the next word is typed (`tả thử cái này`, ENG-R850, 16/11/2026); a first word written with a capital (`Tả thử cái này`) is decided at its own commit, whatever D29 says |
| D30 | Tự sửa từ gõ nhầm / Fix mistyped words | **On** (decision of the product owner, 18/11/2026, recorded by the release track in the decision record `docs/decisions/0009-pa-decisions-2026-11-18.md`, as PRD-R5 requires for a default added after 1.0) | Planned for 1.1.0 (PRD-R4A; `01-engine.md` section 11A). A clearly mistyped English word (`androdi`, `gramar`) becomes the one word it can be (`android`, `grammar`) when the word is committed; Vietnamese words, English words, words on the user's lists, words in all capitals and everything typed in terminals and code editors are never changed, nor is a word one key away from a Vietnamese word, a word written right after `.`, `@` or `/` (the parts of links, e-mail addresses and paths after the first) or a word in an app where the restore key is off; the restore key of D8 gives the typed word back and teaches the never-correct list (PRD-R81). Shown in the Typing pane under D28 (PRD-R80); follows D4: off, and shown disabled, while English restore is off |

PRD-R7 Settings that are "not a setting" above MUST NOT appear in the UI. They are documented on the website FAQ.

PRD-R8 Minimum macOS: **macOS 12 Monterey**, on Apple silicon and Intel Macs (Pa's decision of 2026-11-13: as old as possible, and Intel; PLT-R106, docs/decisions/0315-minimum-macos-12.md). Rationale: 12.0 is the floor of the only dependency (Sparkle 2.10.1) and of the Xcode 27 SDK, and it keeps Macs that stop at Monterey, Ventura or Sonoma (MacBook Air 2018 and 2019, some 2016 and 2017 models). macOS 27 runs on Apple silicon only (Intel stays on macOS 26), so the universal binary MUST be kept (PLT-R105). Differences on older systems: macOS 12 has System Preferences instead of System Settings, so onboarding names and opens the macOS 12 panes (PRD-R64, PLT-R704); the app cannot add itself to the login items there, so "Khởi động cùng hệ thống" is disabled and explains how to add the app in System Preferences > Users & Groups > Login Items; small visual fallbacks (single-line practice field, no row context menus where buttons offer the same commands) apply below macOS 13. The website lists the minimum macOS and which systems are tested (PLT-R107).

---

## 5. Menu bar UI and status indicator

PRD-R9 The app MUST show its status icon in the menu bar at all times while running. The icon is the KV mark of the product owner's artwork (decision S7, 13/11/2026), drawn in colour and not a template image, so the emerald dot keeps its colour; light, dark and Increase Contrast variants follow the menu bar's appearance. The user cannot hide it (status is safety-relevant), but MAY quit the app.

PRD-R10 Icon states, each with a VoiceOver label. The glyphs are coloured, not template images: the emerald dot (#0EA674) means Vietnamese typing is on. Every state is still told apart without colour (PRD-R67), by letter opacity (solid, dimmed, faint) and badge shape (dot, ring, lock, pause bars, slash, warning disc, recording ring) in the dot's place:

| State | Glyph | VoiceOver label (vi / en) |
|---|---|---|
| Vietnamese active | `KV` in solid letters with the emerald dot | "Đang gõ tiếng Việt" / "Vietnamese typing on" |
| English active | `KV` with dimmed letters and a grey dot | "Đang gõ tiếng Anh" / "English typing" |
| Ignored app (rule) | dimmed `KV` with a ring in the dot's place | "Bỏ qua ứng dụng này" / "Ignored in this app" |
| Secure Input active | solid (Vietnamese) or dimmed (English) `KV` with a lock badge | "Ô bảo mật đang bật" / "Secure input active" |
| Paused (non-Latin input source) | faint `KV` with pause bars | "Tạm dừng: đang dùng bộ gõ khác" / "Paused: another input source is active" |
| Permission missing or revoked (`noPermission`, `failOpen(permissionRevoked)`) | faint `KV` with a warning badge: an exclamation mark in a filled circle in the alert colour, larger than the dot (amendment of 15/11/2026, decision 0005: the status line alone was too easy to miss; the badge appears as soon as the host knows, within about a second of macOS reporting the revoked grant, PLT-R721, and goes as soon as the grant is back) | "Cảnh báo: chưa gõ được, cần cấp quyền" / "Warning: not working, permission needed" |
| Not working for another reason (tap unavailable, posting broken, watchdog, circuit breaker; PLT-R330, PLT-R332) | faint `KV` with a slash | "Chưa gõ được: mở menu để xem cách khắc phục" / "Not working: open the menu to see how to fix it" |
| Typing trace recording (D26) | solid `KV` with a recording ring | "Đang ghi thao tác gõ" / "Recording a typing trace" |

PRD-R11 Menu layout (top to bottom). Items marked "conditional" appear only in that state.

1. Status line (conditional): plain sentence explaining the current problem, clickable to the fix. Examples: "Chưa có quyền điều khiển thiết bị. Bấm để cấp quyền." / "1Password đang giữ chế độ nhập bảo mật." (with app name and icon). When no other line applies, the same place shows a downloaded update that waits to install (PRD-R50) or, for 24 hours after an update, the version now installed (PRD-R52), with their PRD-R43 rows. *(Amendment of 2026-11-23 (1.1.1), the product owner's decisions, `docs/decisions/0011-pa-decisions-2026-11-23.md` items 5 and 6.)* The sentence of the waiting update is not clickable: its action installs (PRD-R50, amended 2026-12-11).
2. `Tiếng Việt` / `Tiếng Anh` radio pair, with the hotkey shown on the right.
3. Separator. `Telex` / `VNI` radio pair.
4. Submenu `Với <App name>` (frontmost app before the menu opened): `Nhớ lựa chọn` (default), `Luôn tiếng Anh`, `Luôn tiếng Việt`, `Bỏ qua ứng dụng này`, then `Báo lỗi với ứng dụng này...`.
5. Separator. `Viết tắt...`, `Cài đặt...` (Command+,).
6. Separator. `Báo lỗi...`, `Kiểm tra cập nhật...`.
7. `Ủng hộ {{AppName}}...` (opens the About pane, where the donation block is; no badge, no counter).
8. `Thoát {{AppName}}` (Command+Q).

PRD-R12 The switch indicator (D14) is a small non-activating HUD near the screen centre bottom showing `V` or `E` for 600 ms, MUST NOT take focus, MUST respect Reduce Motion (no animation, plain fade off), and MUST NOT appear for automatic per-app switches.

PRD-R13 The menu MUST open within 100 ms and MUST NOT block typing while open. *(Amendment, 2026-11-15, after the incident of that day: an open status menu takes the keyboard and the mouse, so a main thread that waits while it is open blocks the whole Mac.)* Building the menu and its items only reads state: the open-time checks (PLT-R395, PLT-R721) never make the main thread wait for a permission call, and an answer that changes the state updates the open menu and the icon. *(Amendment, 2026-12-02, release 1.0.2, from the product owner's check of that day.)* The click that opens the menu is a mouse-down the tap sees, so it asks for focus reads (PLT-R389) that can end `paused(noTextFocus)` while the menu is open; the menu was rebuilt from the new state and its status line with the one-click "type here anyway" action (PLT-R540) disappeared at once. While the menu is open it therefore keeps the status line and the "Với <App>" submenu it opened with; the other items and the icon follow the state. The answers of the open-time checks (permission, PLT-R721; secure input, PLT-R395) and a fail-open state still replace the line. The override and "Báo lỗi..." chosen from the menu use the host state and focus the menu opened with (PRD-R43); started from Settings or the Diagnostics window, a report reads the live state.

Acceptance: a tester can tell the current mode, the reason for any problem, and the fix, from the menu bar alone, with VoiceOver on and with Increase Contrast on.

---

## 6. Hotkeys and per-app memory

### 6.1 Hotkeys

PRD-R14 The VI/EN toggle default is the Control+Shift tap (D11). The recogniser MUST: fire on release of the last modifier; cancel if any other key, mouse button or scroll occurs between press and release; cancel if the chord is held longer than 500 ms; ignore auto-repeat.

PRD-R15 Users MAY choose a different toggle from a recorder that accepts: modifier-only taps (Control+Shift, Command+Shift, Option+Shift, Control+Option, right Command alone, right Option alone), and modifier+key combos (at least one modifier plus one key). The recorder MUST capture the combo in any press order (fixes "must press Space before Control").

PRD-R16 If the user records a combo that macOS already uses (Command+Space, Control+Space, Control+Option+Space, Control+Command+Space, Command+Tab, Command+Q, Command+W), the recorder MUST accept it but show an inline warning naming the macOS feature and a link to the help page explaining how to free it in System Settings > Keyboard > Keyboard Shortcuts. Never silently refuse.

PRD-R17 Globe/fn as a toggle: MAY be offered as an option only if the platform spec confirms it can be detected reliably without conflicting with the macOS "Press Globe key to" setting; when held with another key it MUST NOT toggle. VERIFY.

PRD-R18 Only two configurable global hotkeys exist in v1: VI/EN toggle (default set, D11) and "Restore last word" (default Escape, D8; it can be turned off or recorded as another key, and the setting explains the second-press rule). No other default global hotkeys.

### 6.2 Per-app VI/EN memory and rules

PRD-R19 With D12 on, when the frontmost app changes, the mode MUST switch to the remembered mode for that app within one keystroke (the first key typed after activation already uses the right mode).

PRD-R20 The remembered mode for an app updates whenever the user toggles manually while that app is frontmost.

PRD-R21 Explicit per-app rules take precedence over memory, in this order: `Bỏ qua ứng dụng này` (ignore: the app sees raw keys, nothing is transformed, toggle does nothing and shows the ignored indicator) > `Luôn tiếng Anh` > `Luôn tiếng Việt` > remembered mode > D13. A rule MUST win on every activation (XKey bug: excluded apps re-enabled Vietnamese from stale memory).

PRD-R22 Rules are keyed by bundle identifier. Apps without a bundle identifier (command-line tools inside a terminal) inherit the host app's rule. Overlay panels (Spotlight, Raycast, Alfred, menu bar popovers) are identified by the system-wide accessibility focus (PLT-R381, PLT-R390), so the rule and the memory follow the panel the user is typing into, not the app that was frontmost before the overlay opened. Acceptance: open Spotlight over Terminal (remembered EN), type `vieetj`: Spotlight's own memory (default: inherit) applies, Terminal's EN does not.

PRD-R23 Memory MUST survive app restarts and updates and MUST be included in settings export.

Acceptance: switch to Terminal, toggle to EN, switch to Zalo (VI), back to Terminal: first keystroke is English. Set VS Code to "Bỏ qua": no transformation regardless of history.

---

## 7. Settings information architecture

PRD-R24 The Settings window MUST have these seven panes, in this order (Pa, 15/11/2026: `Gõ phím` became `Kiểu gõ`, `Gõ tắt` became `Viết tắt`, and About & Support was split into About, Support and Licences). Rarely used options sit behind a `Tùy chọn nâng cao` disclosure at the bottom of a pane, collapsed by default and remembered once expanded.

| Pane (vi / en) | Contents |
|---|---|
| **Chung / General** | Open at login (D17); toggle hotkey (D11); remember per app (D12); switch indicator (D14); interface language (D18). Advanced: sound on switch (D15), click icon to toggle (D16) |
| **Kiểu gõ / Typing** | Method Telex/VNI (D1) with a live practice field; tone placement traditional/modern (D2) showing `hòa`/`hoà` side by side; English restore (D4) with its two user lists (keep as typed, keep Vietnamese; ENG-R860); per-app learned entries show their app and can be removed or made global (ENG-R862, non-collision words); D28 with `Xem từ đã học...` (PRD-R78). Advanced: lone `w` (D5), brackets (D6), restore-last-word hotkey (D8), D29 |
| **Ứng dụng / Apps** | Section 9 |
| **Viết tắt / Macros** | Section 8 |
| **Giới thiệu / About** | The app's icon, name with its trademark sign, one-line description, version and build; `Xem lại hướng dẫn làm quen` (PRD-R40); channel and update controls (D19 to D21, PRD-R53); donation block (section 13) |
| **Hỗ trợ / Support** | Report a problem and diagnostics (D26); help on the website (`/ho-tro`) and by email (when the support address is set); export, import and the global reset (PRD-R26); privacy summary |
| **Bản quyền / Licences** | The copyright line of the LICENSE files (`Bản quyền © 2026 các tác giả {{AppName}}`), a licence summary, a link to the source repository once it is public; the app's licence (GPL-3.0-or-later, the full text the bundle carries), the Mozilla Public License 2.0 of the Vietnamese engine (its NOTICE and LICENSE), and the acknowledgements (the bundled word lists' notices, Sparkle), each text under its own disclosure |

PRD-R25 Every setting MUST have a one-line explanation under it in plain language, with an example where relevant (e.g. "Ví dụ: gõ `text` vẫn ra `text`, không thành `tẽt`.").

PRD-R26 `Khôi phục mặc định` (reset) MUST exist per pane and globally, MUST ask for confirmation, and MUST offer to export current settings first. Reset does not delete macros unless the user ticks a separate checkbox.

PRD-R27 Settings changes MUST apply immediately without restart and without losing the current word.

PRD-R28 The Settings window is a normal window: it does not float above other apps, and its size and position are remembered. *(Amended 15/11/2026, retest of beta 2: with Settings open and covered by another app's window, Command+Tab could not bring it back.)* Like any app's window, it can be reached again with Command+Tab, the Dock and the Window menu: while Settings, onboarding, Diagnostics or another window of {{AppName}} is open (shown or minimized), the app shows its icon in the Dock and in the Command+Tab switcher and has a standard menu bar (the app menu with About, `Cài đặt...` on Command+comma, Hide and Quit; Edit; Window); when the last of these windows closes, it is a menu-bar app again (PLT-R201) and the app that was in front before is active again, with its menus and the keyboard. The switch HUD, alerts and sheets do not count on their own. A click on the Dock icon brings back a minimized window (also while the switch HUD is on screen), or opens Settings when none is open.

PRD-R78 The learned-words sheet lists every memory entry that currently votes as `word -> choice (context)`, rendered from the bundled list in the interface language, with remove per row and `Xóa tất cả` with confirmation; it never shows counters, apps or neighbouring words. Turning D28 off stops learning and lookup and keeps the file until `Xóa tất cả`. In detail: the D28 row sits in the English restore section of the Typing pane, under the two user lists, with `Xem từ đã học...` under its switch, in the row's control column so it adds no height (PRD-R24); the button stays available with D28 off. Each row shows the word's keys, an arrow, what the word becomes (the keys for English, the Telex reading of the bundled word with the user's tone placement, D2, and lone `w`, D5, for Vietnamese; the VNI reading for the rows typed with digits) and the context in words (`đầu câu`, `sau từ tiếng Việt`, `sau từ tiếng Anh`, `sau từ không rõ ngôn ngữ` for a neutral word, `mọi ngữ cảnh`), sorted by word, the any-context entry first. Every remove button has a VoiceOver label naming its word and context, and a hint (PRD-R66); from macOS 13 a row also has a context menu with the same command, macOS 12 keeps the buttons only (PRD-R8). Entries in conflict and entries with acceptances only are not choices and are not listed; `Xóa tất cả` deletes them too, and the file. The empty state names the restore key of D8 (Escape by default, the key in words when another one is set, with the legend printed on a non-printing key and the arrow keys named, never Apple's symbols, or that the key is off), since corrections with that key are what teaches it (ENG-R864). Resetting the Typing pane or everything (PRD-R26) clears the learned words as well, and both confirmations say so. Export and import carry the memory as the `collisionMemory` section, each with its own checkbox; import adds counters (PRD-R72, PLT-R914). *(Amended 15/11/2026.)* When the learned words could not be loaded (the bundled word lists failed to load, so nothing is learned or written, PLT-R914), the sheet lists no rows, keeps every remove button and `Xóa tất cả...` disabled, and shows one line in place of the list saying that the list could not be loaded and that reopening the app may help (PRD-R79).

PRD-R79 Copy of D28, D29 and the learned-words sheet, in standard neutral Vietnamese addressed to "bạn" (PRD-R62), with the app name as a format argument. D28's explanation: `Khi bạn sửa một từ vừa là tiếng Anh vừa là tiếng Việt (as/á, car/cả), {{AppName}} ghi nhớ lựa chọn đó cho lần sau. Chỉ lưu trên máy này.` Its button: `Xem từ đã học...`. The sheet's empty state: `Chưa có từ nào. {{AppName}} học khi bạn sửa một từ bằng phím Escape.` Its buttons: `Xóa tất cả...` (opening the confirmation) and `Xong`. D29's explanation: `Ví dụ: gõ cái này tricky as hell thì á đổi lại thành as khi bạn gõ hell. Trong Terminal và trình soạn mã, chỉ sửa chữ đầu dòng khi chữ sau là tiếng Việt (tar thử thành tả thử).` *(Amended 15/11/2026, retest item 21: typed from an empty field, `tricky as hell` gives no revision, because `as` is already restored at its own commit (ENG-R823), so the example starts with Vietnamese words. Amended 16/11/2026, REG-36: the second sentence said `Tắt trong Terminal và trình soạn mã theo quy tắc ứng dụng.`, which RV5 of ENG-R828 made partly false, since the line-start fix still runs there under D29; the new sentence is a draft for the product owner's review, docs/decisions/0005-pa-decisions-2026-11-13.md. Its example was made lowercase the same day: under the product owner's rule of 16/11/2026 a first word written with a capital (`Tar thử`) is decided at its own commit whatever D29 says, ENG-R850.)* The sheet when the learned words could not be loaded (PRD-R78): `Không tải được danh sách từ đã học. Mở lại {{AppName}} có thể khắc phục lỗi này.` The rest of the sheet's copy follows these and is reviewed by the product owner with them before v1.

PRD-R80 D30 (`Tự sửa từ gõ nhầm` / `Fix mistyped words`; planned for 1.1.0, PRD-R4A, `01-engine.md` section 11A) is a main row of the English restore section of the Typing pane, right under the D28 row, not under `Tùy chọn nâng cao`: it is on by default, and a user who wants it off must find it (principle 5 is met: both values are needed, by users who type many names or rare words and by everyone else). Its one-line explanation (PRD-R25), in standard neutral Vietnamese addressed to "bạn" (PRD-R62): `Gõ nhầm một từ tiếng Anh (androdi, gramar) thì {{AppName}} sửa thành từ đúng (android, grammar) khi bạn gõ dấu cách. Không sửa từ tiếng Việt, từ viết hoa toàn bộ hay chữ gõ trong Terminal. Nhấn Escape ngay sau đó để lấy lại từ bạn đã gõ.` English: `When you mistype an English word (androdi, gramar), {{AppName}} replaces it with the one word it can be (android, grammar) as you type the space. Vietnamese words, words in all capitals and anything typed in Terminal are never changed. Press Escape right after to get the word you typed back.` The words `toàn bộ` / `all` follow Q10 of `01-engine.md`, answered on 19/11/2026: a capitalised word at a sentence start is corrected, so the copy keeps `toàn bộ` / `all` (`docs/decisions/0010-pa-decisions-2026-11-19.md` item 1). The key is named as in PRD-R78: Escape by default, the key in words when another one is set, or that the key is off. While D4 is off the row is disabled and its explanation ends with `Bật Tự khôi phục từ tiếng Anh để dùng.` / `Turn on Automatic English restore to use this.`; the host passes D30 to the engine ANDed with D4, with the app rule's `englishRestore` switch and with the restore key (D8 on and the rule's `restoreHotkey`), so no word is corrected where the key cannot undo it, such as Spotlight (ENG-R1119). The setting applies at once (PRD-R27) and is a non-content setting in diagnostics (PLT-R1202). Nothing is shown when a word is corrected (principle 3): the only feedback is the word itself and the restore key.

PRD-R81 The never-correct list (`Không tự sửa` / `Never correct`; ENG-R1118) is the third list of the English restore section, under `Giữ nguyên như đã gõ` and `Giữ là tiếng Việt`, with the same controls: about seven visible rows, remove per row with a VoiceOver label naming the word (PRD-R66), and the entry field `Thêm từ mới` (the acceptance of this section). Its explanation: `Những từ {{AppName}} luôn giữ như bạn gõ, không sửa. Từ bạn lấy lại bằng phím Escape được thêm vào đây.` / `Words {{AppName}} always leaves as you typed them. A word you take back with Escape is added here.` (the key named as in PRD-R78). An entry is lowercase letters without marks; anything else is refused with `Chỉ nhận chữ cái không dấu, không có số hay ký hiệu.` / `Letters only, without marks, digits or symbols.` A word the user takes back with the restore key right after a correction is added at once, without confirmation, for every app (ENG-R1117, ENG-R1118). The list is per user, stored with the keep lists, exported and imported with them as part of the settings (PRD-R72, no separate checkbox), cleared by the Typing pane reset and the global reset like the keep lists, with the confirmations saying so (PRD-R26), and never sent anywhere (as macros, PRD-R33; diagnostics report its count only, PRD-R45). The copy is reviewed by the product owner with the 1.1.0 strings.

Layout (Pa, 2026-11-14, manual-test feedback item 6): the window looks like macOS System Settings. A fixed sidebar on the left lists the seven panes in the PRD-R24 order, each with an SF Symbol on a small coloured rounded tile (decoration only: the pane name is beside it, PRD-R67); the arrow keys and Command+1 to Command+7 move between panes. On the right are the pane title, the store notices, then rounded grouped sections: each setting is a row with its title and its PRD-R25 explanation on the left and its control on the right (a switch, a pop-up menu, or a segmented control where both values show side by side, such as `hòa`/`hoà`). `Tùy chọn nâng cao` and the pane's `Khôi phục mặc định...` are sections of their own, and a disclosure opens from a click anywhere on its title row (Pa, 15/11/2026: the Advanced options could not be opened); the Apps and Macros lists sit in rounded list boxes with their buttons under the list. In the Apps table the rule, remembered and status columns are as wide as their longest value in the interface language, and the app name column takes the rest of the width. As in System Settings, the sidebar runs the window's full height with the window buttons inside it, under a transparent title bar, and the pane title sits in the title bar row. The window can be resized down to about 715 x 470 points, like System Settings. macOS 12 has no grouped form style, so it shows the same sidebar with boxed sections.

Copy of the new panes (Pa, 15/11/2026; `gởi` as Pa wrote it): Support's diagnostics row says `Xem tình trạng bộ gõ, hoặc ghi lại thao tác gõ trong thời gian ngắn để gởi kèm báo lỗi.`; its settings row says `Lưu cài đặt và dễ dàng nhập lại ở máy khác mà không cần cấu hình lại, hoặc đưa tất cả về mặc định.` above `Xuất cài đặt...`, `Nhập cài đặt...` and `Khôi phục mặc định...`; its privacy summary says `{{AppNameTM}} chỉ lưu thông tin ở máy hiện hành và không lưu nội dung bạn viết cũng như không tự ý gởi về server các hoạt động mà không có sự đồng ý của người dùng. Kết nối mạng duy nhất là kiểm tra cập nhật.` Licences starts with `Bản quyền © 2026 các tác giả {{AppName}}`, the line of the LICENSE files. General's D17 row is `Khởi động cùng hệ thống`.

Acceptance: a new user finds and changes Telex to VNI in under 15 seconds in a moderated test; no pane scrolls on a 13-inch display at default text size except the Apps and Macros lists, Typing, whose two word lists show about seven rows each (Pa, 15/11/2026: twice the first height, and the pane scrolls), About, whose donation block (section 13) sits below the update section, and Licences while a licence text is open (Pa, 2026-11-14, feedback item 6 layout; 15/11/2026, seven panes). The entry field under each word list says `Thêm từ mới` (Pa, 15/11/2026; it said `Các phím đã gõ`).

---

## 8. Macros (text expansion)

PRD-R29 A macro is `shortcut -> expansion` (engine contract: `01-engine.md` section 11). Shortcut: 1 to 32 printable ASCII characters without spaces (letters, digits and punctuation such as `@`, `;`, `.`, `~`); Vietnamese letters are not allowed because the shortcut is matched on the keys as typed (`dc`, not `đc`), and the editor says so. Expansion: up to 4,000 characters, multi-line allowed. The editor rejects a shortcut that equals an existing shortcut plus trailing punctuation or a trailing main-row digit (the shorter one would always fire first) and explains why (digit added on 13/11/2026, ENG-R1103).

PRD-R30 Expansion triggers when the shortcut is typed followed by space, Return, Tab or a punctuation character; the terminator is kept (`vn.` gives `Việt Nam.`). Case adapts: `vn` -> `Việt Nam`, `Vn` -> `Việt Nam`, `VN` -> `VIỆT NAM` (adaptive casing MAY be turned off per macro; it is skipped for shortcuts without letters, such as `@@`). Backspace right after an expansion followed by the restore hotkey brings the shortcut back as typed.

PRD-R31 Each macro has an enable checkbox; the list has search, sort, add, edit, duplicate, delete, and "enable all / disable all".

PRD-R32 Import MUST accept: the app's own JSON export; plain text with one `shortcut<TAB>expansion` per line; CSV with two columns; macOS Text Replacements plist (the file produced by dragging entries out of System Settings > Keyboard > Text Replacements). Import shows a preview with counts of new, duplicate and invalid rows and lets the user choose "keep mine" or "use imported" for duplicates.

PRD-R33 Macros are never sent anywhere and are excluded from diagnostics bundles (only the count is reported).

---

## 9. Apps page and compatibility

PRD-R34 The Apps pane lists apps the user has typed in (most recent first) plus apps with explicit rules. Columns: icon and name, rule (`Nhớ lựa chọn` / `Luôn tiếng Anh` / `Luôn tiếng Việt` / `Bỏ qua`), remembered mode, compatibility status.

PRD-R35 Compatibility status comes from the shipped verification file `compat/matrix.json` (owned by `02-platform.md` section 13.3 and `04-quality-release.md` QA-R17; distinct from the behaviour rules in `compat-rules.json`). Status values shown to users:
- `Hoạt động tốt` / Works: verified on a recent version.
- `Hoạt động, có lưu ý` / Works with notes: one-line note, e.g. "Trong ô địa chỉ, gợi ý tự động có thể bị tắt khi đang gõ dấu."
- `Chưa kiểm tra` / Not yet verified.
- `Hạn chế đã biết` / Known limitation: plain explanation and a workaround, e.g. "iPhone Mirroring: macOS không cho bộ gõ gửi phím vô ứng dụng này." (VERIFY each limitation before publishing).

PRD-R36 Users MUST NOT be asked to pick an "injection method" in normal use. An `Chế độ tương thích` override per app MAY exist under Advanced in the app's detail sheet, with at most three plain choices whose effect is explained in one sentence each; choosing one attaches it automatically to the next bug report for that app.

PRD-R37 `Báo lỗi với ứng dụng này...` is reachable for every app row: from macOS 13 in the row's context menu (next to `Chi tiết...`), and on every version through the button under the list for the selected row (Pa, 2026-11-14, manual-test feedback item 6: the System Settings style layout has no per-row button column). It opens the bug report flow pre-filled with the app's bundle ID, version and active profile.

PRD-R38 Both compatibility files (`compat-rules.json` for behaviour, `compat/matrix.json` for verification status) ship inside the app and update only with app updates (no separate download in v1, PLT-R504). The website compatibility matrix is generated from `compat/matrix.json`.

PRD-R39 Tier lists (initial; maintained per QA-R):
- Tier 1 (re-verified for every stable release candidate; every row at most 90 days old at release time, PLT-R531, QA-R19): Safari, Chrome, Edge, Firefox, Arc or its successor, Notes, TextEdit, Pages, Word, Excel, PowerPoint, Outlook, Google Docs and Sheets (in Chrome and Safari), Zalo, Messenger (web and app), Telegram, Slack, Discord, Notion, Obsidian, VS Code, Cursor, Terminal, iTerm2, JetBrains IDE (one), Spotlight, Finder rename, Figma.
- Tier 2 (verified every minor release): Raycast, Alfred, Ghostty, WezTerm, Warp, tmux in a terminal, Teams, Zoom chat, LibreOffice, OneNote, Anki, Adobe Illustrator, Photoshop, InDesign, Affinity, Canva, DaVinci Resolve, Logi Options+ coexistence, Microsoft Remote Desktop / Windows App, Chrome Remote Desktop, a full-screen game, iPhone Mirroring.

---

## 10. Onboarding

PRD-R40 Onboarding runs on first launch and can be reopened from the About pane. It MUST be completable in under 90 seconds by a user who already knows Telex. Every screen has `Quay lại` and, except permissions, `Bỏ qua`. Window: 640 x 480 pt, centred, not floating. Copy below is a draft for the Vietnamese UI (English UI uses an equivalent translation); tone is neutral and friendly, uses "bạn", no slang, no exclamation marks except the final screen.

**Screen 1: Welcome**
- Title: `Chào mừng bạn đến với {{AppName}}`
- Body: `Bộ gõ tiếng Việt cho Mac. Cài đặt chỉ mất khoảng một phút, sau đó bạn cứ gõ như bình thường.`
- Footnote: `{{AppName}} không gửi nội dung bạn gõ đi đâu cả và không lưu lại những gì bạn gõ.`
- Button: `Bắt đầu`

**Screen 2: Permission**
- Title: `Cho phép {{AppName}} nhận phím gõ`
- Body: `Để thêm dấu khi bạn gõ, macOS cần bạn cho phép {{AppName}} trong mục Quyền riêng tư & Bảo mật.`
- Bullets: `{{AppName}} chỉ xử lý phím khi bạn gõ chữ.` / `Ô mật khẩu luôn được bỏ qua.` / `Không có dữ liệu nào rời khỏi máy của bạn.`
- Dynamic instruction (by macOS version): on macOS 27 and later `Mở Cài đặt hệ thống > Quyền riêng tư & Bảo mật > Điều khiển thiết bị và truy cập dữ liệu, rồi bật {{AppName}}.`; on macOS 13 to 26 the same with `Trợ năng`; on macOS 12, where the app is called System Preferences, `Mở Tùy chọn Hệ thống > Bảo mật & Quyền riêng tư > Quyền riêng tư > Trợ năng, rồi bật {{AppName}}.` The names of macOS 12.7.6 and 27.2 match Apple's localization tables of those builds (decision 0005 Q37, docs/runbooks/vm-test-lab.md section 10.3); VERIFY them as displayed on a Vietnamese-language system, and the names of macOS 13 to 26, before release; the English names are "Device Control and Data Access" (macOS 27), "Accessibility" (macOS 13 to 26) and "System Preferences > Security & Privacy > Privacy > Accessibility" (macOS 12). Names come from the OS-version table of PLT-R704, never from code.
- Permission rows (Pa, 2026-11-14, PLT-R705): under the line `Đang chờ bạn bật quyền...` (or `Đã cấp quyền` with a check mark once every row is on), one row per permission the app needs, named as System Settings names it in the macOS language (PLT-R704 table), each with its live state `Đã bật` (check mark) or `Cần bật` (empty circle): Accessibility always (`Điều khiển thiết bị và truy cập dữ liệu` on macOS 27, `Trợ năng` on macOS 12 to 26); Input Monitoring (`Giám sát đầu vào`) as soon as the app knows the tap needs it (PLT-R702), kept as `Đã bật` once that need cleared. The dynamic instruction above names the pane of the first row still `Cần bật`.
- Button: `Mở {{Pane}}`, where {{Pane}} is the name of the first row still `Cần bật` (name from the PLT-R704 table, macOS language; for example `Mở Điều khiển thiết bị và truy cập dữ liệu`, then `Mở Giám sát đầu vào`); it opens exactly that pane (Pa, 2026-11-14: a button that always opened the Accessibility pane while Input Monitoring was the missing switch left the user stuck). A short looping illustration (static image when Reduce Motion is on) shows the toggle.
- Input Monitoring line, under the rows while that row is `Cần bật` (PLT-R702, PLT-R712): `macOS cần thêm quyền {{InputMonitoring}} để {{AppName}} nhận phím gõ. Nếu công tắc đã bật mà dòng này vẫn báo cần bật, hãy mở lại {{AppName}}.` with the button `Mở lại {{AppName}}`. When the row first appears, macOS is asked once to list the app and show its own prompt.
- Live state: the screen polls permission state and advances automatically within 1 s of the grant, showing `Đã cấp quyền` with a check mark. Accessibility is the only permission requested up front (PLT-R701); Input Monitoring only if the tap needs it (PLT-R702). If the app was launched from the DMG or another temporary location, the move-to-Applications offer (PLT-R710) comes before this screen.
- Help link: `Không thấy {{AppName}} trong danh sách?` opens a sheet: remove and re-add steps, and a `Đặt lại quyền` button that resets only this app's entry after confirmation.

**Screen 3: Typing method**
- Title: `Bạn gõ kiểu nào?`
- Two cards: `Telex` (example `tieengs Vieetj -> tiếng Việt`), `VNI` (example `tie61ng Vie65t -> tiếng Việt`). Telex preselected.
- Practice field under the cards, live.
- Button: `Tiếp tục`

**Screen 4: Switching between Vietnamese and English**
- Title: `Chuyển Việt / Anh`
- Body: `Nhấn rồi thả Control + Shift để chuyển. Biểu tượng trên thanh menu hiện V khi gõ tiếng Việt, E khi gõ tiếng Anh.`
- Second paragraph: `{{AppName}} nhớ lựa chọn của bạn cho từng ứng dụng. Ví dụ: Terminal luôn tiếng Anh, Zalo luôn tiếng Việt.`
- Third paragraph: `Từ tiếng Anh như text, user, wifi sẽ tự giữ nguyên, nên phần lớn thời gian bạn không cần chuyển.`
- Link: `Đổi phím chuyển` opens the recorder inline.
- Button: `Tiếp tục`

**Screen 5: Conflicts (conditional)**
- Shown only if another Vietnamese input method is running (XKey, OpenKey, EVKey, Gõ Nhanh, PHTV, GoTiengViet, or others listed in the platform spec) or a built-in Vietnamese input source is enabled.
- Title: `Có bộ gõ khác đang chạy`
- Body: `Hai bộ gõ cùng lúc sẽ làm lặp hoặc mất chữ. Bạn nên thoát {{OtherApp}} và tắt nó khi đăng nhập.`
- Buttons: `Hướng dẫn thoát {{OtherApp}}` (help page), `Kiểm tra lại`. The app MUST NOT quit or modify other apps itself.
- For the built-in input source: `Bạn có thể giữ hoặc gỡ bộ gõ Tiếng Việt của macOS. Khi dùng {{AppName}}, hãy chọn bàn phím ABC hoặc U.S.` with a button to open Keyboard settings.

**Screen 6: Import (conditional)**
- Shown if a known export file or a known competitor app is detected (section 15). Title: `Mang danh sách viết tắt và cài đặt từ {{OtherApp}}`. Body: `Bạn có thể chuyển danh sách viết tắt từ {{OtherApp}} sang bằng file văn bản theo mẫu.` Buttons: `Chọn file...`, `Để sau`. (No importer reads another input method's own files yet: the user exports or retypes the list in the text template of PRD-R32. Body changed by the product owner on 13/11/2026; `viết tắt` and `file` on 15/11/2026.)

**Screen 7: Try it** (wording by Pa's feedback, 2026-11-14: the first draft was unclear)
- Title: `Thử gõ một chút`
- Intro: `Gõ vào ô bên dưới. Mỗi mục được đánh dấu khi bạn làm xong.`
- A text field, then three checklist items, each ticks when done. Each item has two lines; the phrase to type, the keys to press and the shortcut are set apart in a semibold monospaced face, and the quotes are part of the copy:
  - `Gõ cụm từ “Tiếng Việt có dấu”`; second line `Phím cần gõ (Telex): Tieengs Vieetj cos daaus`, with VNI selected `Phím cần gõ (VNI): Tie61ng Vie65t co1 da61u`.
  - `Gõ các từ tiếng Anh “text user wifi”`; second line `Phím cần gõ: text user wifi. Chữ phải giữ nguyên, không bị thêm dấu.`
  - `Nhấn rồi thả {{ToggleKey}} để chuyển sang tiếng Anh, rồi làm lại một lần nữa để về tiếng Việt`; second line `Biểu tượng trên thanh menu đổi từ V sang E, rồi về lại V.` {{ToggleKey}} is the switch shortcut set in Settings, in words (`Control + Shift` by default; modifiers in Apple's order fn, Control, Option, Shift, Command; `Command phải`, `Option phải` for the right-hand keys). When the window opens in English mode the two languages and the letters swap.
- VoiceOver reads each item as `Chưa xong: ` or `Đã xong: ` followed by both lines (PRD-R66).
- Button: `Xong`

**Screen 8: Done**
- Title: `Xong rồi!`
- Body: `{{AppName}} nằm trên thanh menu, góc trên bên phải màn hình.` An arrow points at the icon.
- Checkbox (checked): `Khởi động {{AppName}} cùng hệ thống` (Pa, 15/11/2026; was `Mở {{AppName}} khi đăng nhập`)
- Button: `Bắt đầu` (Pa, 2026-11-14; was `Bắt đầu gõ`)
- No donation prompt, no newsletter, no rating request.

PRD-R41 If the user closes onboarding before granting permission, the menu bar icon shows the warning badge (PRD-R10; the slashed state before 15/11/2026) and the status line offers to resume onboarding at screen 2.

PRD-R42 Onboarding MUST NOT show again after completion, including after updates, unless permissions are lost (then only screen 2 is shown, with the line `macOS đã tắt quyền của {{AppName}}, thường sau khi cập nhật hệ điều hành. Bật lại là gõ được ngay.`). *(Amendment, 2026-11-15, decision 0005.)* A grant lost while the app runs shows screen 2 at once, once per loss, next to the icon's warning badge; the window comes to the front without activating the app, so the keyboard focus stays where the user types (PRD-R44).

Acceptance: 5 moderated first-time users (at least 2 non-technical) complete onboarding unaided; time to first correct Vietnamese word under 2 minutes for all.

---

## 11. Error states, empty states, diagnostics and bug reports

### 11.1 Error and empty states

PRD-R43 Every error message MUST state what happened, which app or component is involved, and one concrete action. No error codes alone, no "unknown error".

| Situation | Where shown | Copy draft (vi) | Action |
|---|---|---|---|
| Permission missing or revoked | Menu status line, icon with the warning badge (PRD-R10); screen 2 of onboarding when the grant is lost while the app runs (PRD-R42) | `Chưa có quyền nhận phím gõ. {{AppName}} đang tạm dừng để không ảnh hưởng bàn phím.` | `Cấp quyền...` |
| Secure Input held by another app | Menu status line, lock badge | `{{HolderApp}} đang bật chế độ nhập bảo mật, nên mọi bộ gõ đều tạm dừng. Thường do một ô mật khẩu còn mở.` | `Hiện {{HolderApp}}`; if unknown holder: `Không xác định được ứng dụng. Hướng dẫn...` |
| Tap disabled by the system and re-enabled | Nothing visible if recovered within 1 s; otherwise status line | `Bộ gõ vừa bị macOS tạm ngắt và đã chạy lại.` | `Báo lỗi...` |
| Secure Input turned on and off repeatedly while the user types (`secureInputBursts` health event, PLT-R397B) | Diagnostics window under the state line, with the label `Chế độ nhập bảo mật bật tắt liên tục`, for 24 hours after the event; the same words in the report text and the copied report | `Có ứng dụng liên tục bật rồi tắt chế độ nhập bảo mật (Secure Input) trong lúc bạn gõ, nên vài phím có thể không tới được {{AppName}}. Hãy thử thoát các bộ gõ khác, trình quản lý mật khẩu hoặc ứng dụng chạy nền mới cài để tìm ra ứng dụng đó.` | none |
| Non-Latin input source active | Dimmed icon, status line | `Đang dùng bàn phím {{SourceName}}. {{AppName}} tạm dừng.` | none |
| App in Known limitation list | Status line when that app is frontmost | one-line limitation text | `Tìm hiểu thêm` |
| Update failed | Update window | `Không tải được bản cập nhật. Bạn vẫn đang dùng bản {{Version}}, mọi thứ hoạt động bình thường.` | `Thử lại`, `Tải từ trang web` |
| Update downloaded, waiting to install (PRD-R50, 1.1.1) | Menu status line when no other line applies; no icon badge | `Bản {{Version}} đã tải xong, sẽ được cài khi bạn thoát {{AppName}} hoặc khởi động lại máy.` | `Cài ngay và mở lại` (installs the update at once and reopens the app, no window; `Cài ngay và mở lại...` only if the fallback ships, where the click opens the update window first and `Install and Relaunch` installs it, `docs/decisions/0011-pa-decisions-2026-11-23.md` item 5) |
| First 24 hours after an update (PRD-R52, 1.1.1) | Menu status line when no other line applies; no window, notification or icon badge | `{{AppName}} đã được cập nhật lên bản {{Version}}.` | `Xem có gì mới` (that version's section of the website changelog, in the browser) |
| Import file invalid | Import sheet | `File này không đúng định dạng. Dòng 12: thiếu phần nội dung đầy đủ.` | `Chọn file khác` |
| Macros empty | Macros pane | `Chưa có mục viết tắt nào. Ví dụ: gõ "vn" để ra "Việt Nam".` | `Thêm viết tắt`, `Nhập từ file...` |
| Apps list empty | Apps pane | `Các ứng dụng bạn gõ sẽ hiện ở đây để bạn đặt quy tắc riêng.` | none |

*(Amendment of 2026-11-23 (1.1.1), the product owner's decisions, `docs/decisions/0011-pa-decisions-2026-11-23.md` items 5 and 6:)* the two update rows are not errors but share the menu status line and its form (what happened, which version, one action). They rank below every other line of the status line (PRD-R11 item 1), the waiting update above the installed version, so they never hide a problem or the frontmost app's limitation.

PRD-R44 When permission is missing or the tap is not running, keyboard input MUST pass through unchanged (fail open). The app MUST never leave the keyboard unusable.

### 11.2 Diagnostics

PRD-R45 Diagnostics MUST NOT contain typed characters, words, macro contents, clipboard contents or window titles. Allowed fields: app version and build, macOS version, hardware class (Apple silicon / Intel), keyboard layout ID, enabled input sources (IDs only), settings snapshot (values, no macro text), permission states, Secure Input state and holder app name, frontmost app bundle ID and version, active compatibility profile, recent event categories (key class such as letter, digit, backspace, modifier; never the key value), injection outcome codes, timing percentiles, tap disable/re-enable counts, crash and hang reports produced locally by the system.

PRD-R46 Content-free health events and timing histograms live in memory and in a small rotating log (PLT-R903: at most 5 files of 1 MB, 14 days, readable only by the user), so a crash or a tap timeout that happened before the user opened the report can still be explained. The typing trace (D26, PLT-R905) is the only artefact that contains typed characters: started by hand, visible countdown, stored for at most 24 hours, reviewed by the user before export, never uploaded automatically.

### 11.3 One-click bug report

PRD-R47 `Báo lỗi...` opens a sheet with:
1. `Lỗi xảy ra ở ứng dụng nào?` app picker preselected with the last frontmost app.
2. `Chuyện gì xảy ra?` choice chips: `Mất chữ`, `Lặp chữ`, `Sai dấu`, `Không gõ được tiếng Việt`, `Chậm / giật`, `Khác`.
3. `Bạn gõ gì và mong ra gì?` free text, with a hint: `Bạn tự gõ lại ví dụ ở đây. {{AppName}} không tự gửi những gì bạn đã gõ.`
4. A `Xem trước dữ liệu sẽ gửi` disclosure showing the exact redacted diagnostics text.
5. Buttons: `Mở GitHub` (opens a prefilled issue form URL with the summary in the body and copies the full diagnostics block to the clipboard, telling the user to paste it), `Gửi qua email` (opens a mail draft to the support address with the diagnostics as an attachment), `Lưu file...`.

PRD-R48 The app writes to the user's clipboard on purpose only when the user clicks a button that says so (the report flow's copy and `Mở GitHub` buttons, and the `Sao chép` buttons of the donation block, Pa 15/11/2026), apart from the opt-in paste compatibility mode for a specific app, which saves and restores the clipboard around each paste (PLT-R461) and is explained when the user turns it on. The report sheet MUST say so before writing to the clipboard.

PRD-R49 The report flow MUST work without a GitHub account (email path) and MUST include a "test in the practice field" button that opens a local text field so users can check whether the problem is app-specific.

Acceptance: a non-technical tester files a usable report in under 2 minutes; a maintainer can reproduce at least 70% of beta reports from the report alone without asking for logs.

---

## 12. Update UX

PRD-R50 Updates use Sparkle 2 with the standard user driver, configured so that: automatic checks run every 6 hours on every channel (D19); stable updates download in the background and install on quit or restart (D20); the user can choose `Install and Relaunch` from the update window; no update ever installs while the app is in the middle of a word. While a downloaded update waits to install, the menu status line says so (PRD-R43, `Bản {{Version}} đã tải xong, sẽ được cài khi bạn thoát {{AppName}} hoặc khởi động lại máy.`); its action `Cài ngay và mở lại` installs that update and reopens the app at once (`02-platform.md` PLT-R1105), without a window and without showing the release notes first (the line that follows the update links to them, PRD-R52). The sentence itself runs nothing and carries no VoiceOver hint: it says that the update installs at quit or restart, so the action, whose label says what it does, is the one item that installs at once. Only the prompt that follows that click is answered this way: `Kiểm tra cập nhật...`, the About pane button, scheduled checks and the window of a critical update (PRD-R54) still show the update window. If the real-session check of the direct install, which runs after the release of 1.1.1, does not confirm it, a later release makes the action open the update window instead, where `Install and Relaunch` installs it, and its label ends with an ellipsis (`docs/decisions/0011-pa-decisions-2026-11-23.md` item 5). With automatic install (D20) off, an offer that the user declines before anything is downloaded (`Remind Me Later` or the window's close button) comes back at every scheduled check, so every 6 hours, until the user installs it or chooses `Skip This Version`, and turning D19 off stops every scheduled offer; with D20 on, the same holds for a major upgrade or an information-only item. Known limitations, as before 1.1.1: while an update waits, no check reads the appcast, so a newer or critical release, or the removal of the waiting release from the appcast, is seen only after the waiting update installed; and a beta downloaded before the user switched back to Stable still installs, unless the user chooses `Skip This Version` in the update window, which Sparkle shows by itself right after the switch and `Kiểm tra cập nhật...` opens again (PRD-R53). *(Amendment of 2026-11-23 (1.1.1), the product owner's decisions, `docs/decisions/0011-pa-decisions-2026-11-23.md` items 4 and 5: checks ran daily, counted from the last check, and nothing told the user that an update downloaded while they typed was waiting, which an input method that rarely quits can keep for days. The product owner asked that the click restart and install. Sparkle 2.10.1 allows it without holding its update cycle, either through its update window (one more click, the release notes shown) or by answering its prompt with an install at once (one click); the integrator chose the one-click answer under the product owner's wording, with the update window as the fallback, item 5.)* *(Amendment of 2026-12-11 (1.1.1), from the review of the release candidate: the sentence ran the same install as its action, although it says that the update installs at quit or restart, so a click on it, to read it or to close the menu, quit the app and installed the update without a word of warning; only the action installs now.)* *(Amendment of 2026-12-11 (1.1.1), the product owner's answer to design question 6 of that day: the offer that comes back at every check with D20 off, a consequence of the 6-hour interval that the whole-branch review found, is accepted as it is; Sparkle has no separate reminder interval, and a mitigation would also delay the news of a newer release.)* *(Amendment of 2026-12-11 (1.1.1), the product owner's decisions of that day, ADR 0013: the real-session check was a release gate of 1.1.1; the product owner waived it when 1.1.1 was published at once as a stable release, without a beta, so the direct install ships and the check runs after the release.)*

PRD-R51 The update window MUST show release notes in the interface language, short (5 lines max visible, "more" link to the changelog), led by user-visible fixes listed by app name.

PRD-R52 After an update, settings, per-app memory, macros and permissions MUST be intact. For 24 hours from the first launch after an update, the menu status line shows `{{AppName}} đã được cập nhật lên bản {{Version}}.` with `Xem có gì mới`, which opens that version's section of the website changelog in the interface language (PRD-R43); no window, no notification, no icon badge. The line is not shown after a fresh install or a downgrade, nor for an update whose first launch opens the permission screen (QA-R42, PRD-R42), and it ends early when the user opens the changelog from it. When a setting's meaning changed in a release, that version's changelog names it first and the line carries a hint saying so (its copy is drafted with the first such setting). Permission loss after an update is a release-blocking bug (QA-R). *(Amendment of 2026-11-23 (1.1.1), the product owner's decision, `docs/decisions/0011-pa-decisions-2026-11-23.md` item 6: the first launch after an update showed nothing unless a setting meaning changed, and then one line for 24 hours linking to the release notes.)*

PRD-R53 Users MAY switch channel (Stable/Beta) in the About pane. Switching from Beta back to Stable offers the next stable when it is newer; it does not downgrade automatically and says so.

PRD-R54 Critical updates (security, data loss) are marked as such and show the window immediately but remain dismissible.

PRD-R55 No Sparkle system profile submission (disabled, not offered).

---

## 13. Donation UX

PRD-R56 {{AppName}} is free. Donations are a tip jar, never a nag.

PRD-R57 Donation entry points, and only these: the `Ủng hộ {{AppName}}...` menu item; the donation block in the About pane; the website `/ung-ho` page; the GitHub repository Sponsor button, only if GitHub Sponsors is enabled later; one plain line at the bottom of release notes on the website (not in the in-app update window). *(Amended 17/11/2026, website redesign design 7.3 item 7, approved by the product owner: also the plain `donate` link in the website footer on every page, and one quiet closing line on the website home page linking to `/ung-ho`. Neither is a popup, banner or prompt (PRD-R58).)*

PRD-R58 Forbidden: popups, timers, counters, "you have typed N words" messages, badges, features locked behind donating, donation prompts in onboarding, during updates or after a crash or bug report.

PRD-R59 Donation block content (Pa's copy of 15/11/2026, in the About pane; the website's `/ung-ho` page takes the same copy when Pa and the integrator redo the site (done 17/11/2026, website redesign)): two columns. On the left: the title `Ủng hộ {{AppNameTM}}`; the lines `{{AppNameTM}} miễn phí vĩnh viễn. Nếu bạn thấy hữu dụng, có thể mời Kal 1 ly cafe để có tinh thần phát triển thêm tính năng mới.` and `Bạn có thể ủng hộ bằng cách chuyển khoản tới tài khoản bên dưới hoặc đơn giản là chia sẻ, giới thiệu {{AppName}} cho nhiều người sử dụng.`; `Thông tin tài khoản` with the bank name LioBank (an OCB digital bank, NAPAS BIN 970448) and the account number 688688678, each selectable with a `Sao chép` button, and the holder name never shown (the VietQR payload carries no name; bank apps show the holder after lookup); `Nội dung chia sẻ` with a read-only text in Pa's words, kept verbatim because the user posts it in their own voice (`Giới thiệu với mọi người {{AppNameTM}}, một bộ gõ tiếng Việt miễn phí nhưng rất ngon nè! Tải ở đây: https://{{app-slug}}.kal.vn`; English `Check out {{AppNameTM}}, a free Vietnamese keyboard for Mac that is really good! Get it here: https://{{app-slug}}.kal.vn`), a `Chia sẻ...` button that opens the macOS share menu and a `Sao chép` button. On the right: the bank VietQR (Napas) code for Pa's account, as large as the layout allows, with its caption and the line telling the user that the bank app shows the recipient's name. No MoMo QR and no other payment method (decision of the product owner, 13/11/2026, S8). A GitHub Sponsors link appears only once a sponsor page exists (the website's `sponsorsUrl` is empty until then). QR images are bundled assets, not fetched.

PRD-R60 Polar.sh MUST NOT be used for donations (its acceptable-use policy prohibits donations and sponsorship); Polar is only an option if a paid product is ever sold. Buy Me a Coffee is not used (Vietnam is not a payout country).

PRD-R61 No public sponsor list for now (decision of the product owner, 13/11/2026); if one is added later, it lists only sponsors who opt in, on the website. No donor data is stored in the app.

---

## 14. Localisation and accessibility

### 14.1 Localisation

PRD-R62 The UI ships in Vietnamese (default, D18) and English. All strings live in a String Catalog; no hard-coded user-visible text. Vietnamese copy uses standard, neutral wording understood nationwide and avoids slang and regional idioms.

Name and trademark sign (Pa, 15/11/2026): where the product presents itself, the name carries the trademark sign of the brand files (`{{AppNameTM}}`, `APP_TRADEMARK_SIGN`): the About, Support and Licences panes' titles and prose, the donation block, the privacy text, the front-door Markdown and the user documentation, and the website's page titles and prose once the site is redone (Pa, 15/11/2026: the website is not changed now) (done 17/11/2026, website redesign). The sign is never in menu items, buttons, window titles, onboarding, notifications, system permission prompts, the bundle name, URLs, file names or any identifier. Vietnamese copy says `file` (never `tệp`), except where it quotes a macOS pane, menu or button exactly as macOS shows it (PRD-R64).

PRD-R63 Changing the interface language applies immediately without restart.

PRD-R64 System pane names in instructions MUST match the user's macOS language and version (Vietnamese system shows Vietnamese pane names). Maintain a small table per macOS version; VERIFY entries.

PRD-R65 Date, number and version formats follow the selected interface language.

### 14.2 Accessibility

PRD-R66 Every control has a VoiceOver label and hint; the menu bar icon announces its state (PRD-R10); the switch HUD posts an accessibility announcement ("Tiếng Việt" / "Tiếng Anh") instead of relying on the visual alone.

PRD-R67 Full keyboard navigation in Settings and onboarding; visible focus rings; no information conveyed by colour only; contrast meets WCAG AA in light, dark and Increase Contrast modes; Reduce Motion disables all animations.

PRD-R68 VERIFY with VoiceOver users how injected backspace-and-retype sequences are announced while typing Vietnamese; if VoiceOver reads every intermediate deletion, document the behaviour and track a 1.x improvement.

---

## 15. Migration from other input methods

PRD-R69 {{AppName}} MUST NOT read other apps' private containers or preference files silently. On macOS 27, reading other developers' app data triggers a system prompt, and it is also bad practice. Migration works from files the user exports, or from known locations only after an explicit `Nhập từ {{OtherApp}}` click.

| From | What can be imported | Source | Notes |
|---|---|---|---|
| XKey | Macros; typing method; tone style; toggle hotkey if expressible; excluded apps as "Bỏ qua" rules | XKey's settings export file and macro export file | VERIFY both formats from a real export generated with a current XKey build (observe the file, do not read XKey source). Unknown keys are ignored and listed in the import summary |
| OpenKey | Macros | OpenKey macro export file | VERIFY format from a real export |
| EVKey (macOS legacy or GPL rewrite) | Macros | Exported macro file | VERIFY format; legacy EVKey Mac may store macros only internally, in which case use the plain-text path |
| Gõ Nhanh | Macros, per-app settings if exportable | Exported file | VERIFY whether an export exists |
| PHTV | Macros | Exported file | VERIFY |
| Built-in macOS Vietnamese | Nothing to import; Text Replacements plist (PRD-R32) | User drag-out | Onboarding explains choosing ABC/U.S. instead of the built-in Vietnamese source |
| Any | Macros | Plain text TAB-separated or CSV | Universal fallback, documented on the website with a template |

PRD-R70 Importers MUST be tolerant: skip invalid rows with a reason, never abort the whole import for one bad row, and never overwrite existing user data without the duplicate choice (PRD-R32).

PRD-R71 The website has a migration page per source app with screenshots of how to export from that app and how to stop it from launching at login.

PRD-R72 Settings export format (own): versioned JSON, UTF-8, documented on the website, containing settings, per-app rules and memory, and macros, with a `schemaVersion` field. Import of a newer schema shows which fields were skipped. *(Amended 15/11/2026.)* The learned words (the `collisionMemory` section, PLT-R914) are checked against the bundled word list before the summary is shown, exactly as the import checks them, so `Từ đã học: %d mục` counts only the entries that will be imported; entries left out (a word this version's list does not have, an invalid entry) are counted in the same line, the way the macro line counts invalid macros: `Từ đã học: %1$d mục, bỏ qua %2$d mục mà phiên bản này không dùng được`. The `Nhập từ đã học` checkbox is offered only when some entry will be imported. While the learned words could not be loaded (the bundled word lists failed to load), the checkbox is shown off and disabled with one line under it: `Chưa nhập được từ đã học vì không tải được danh sách từ đã học. Mở lại {{AppName}} có thể khắc phục lỗi này.`; nothing of that section is imported.

---

## 16. Website ({{app-slug}}.kal.vn)

PRD-R73 Static site, Vietnamese at `/` and English at `/en/`. Required pages:

| Path (vi) | Purpose | Must contain |
|---|---|---|
| `/` | Landing | One-sentence value statement, typing demo generated from the engine ([design of 16/11/2026](../docs/superpowers/specs/2026-11-16-website-redesign-design.md)), which never autoplays under reduced motion and shows its final state without JavaScript, download button with version and minimum macOS, `brew install --cask {{app-slug}}` line, three proof points (no telemetry, free, open-source engine). *(Amended 17/11/2026, the product owner's review of the preview: no link to the compatibility page, since every matrix entry is still not verified; the apps section names categories and apps without status or date; a learning section shows the engine's learning demo, design section 9.)* |
| `/tai-ve` | Download | Latest stable DMG and beta DMG, SHA-256, signature and notarization statement, system requirements, Homebrew instructions, older versions archive |
| `/tuong-thich` | Compatibility matrix | Generated from the shipped compatibility data: app, status, notes, last verified date and macOS version; filter by category; "report an app" link. *(Amended 17/11/2026.)* Unlisted: no other page, header, footer or sitemap links to it and it carries `noindex`; it stays at its URL because the app's menu opens it for a known-limitation app |
| `/nhat-ky-thay-doi` | Changelog | Per release: date, channel, user-visible changes grouped by app, known issues |
| `/rieng-tu` | Privacy | Plain-language list of everything the app stores and sends (update check only), what diagnostics contain and do not contain, website analytics policy |
| `/ho-tro` | Support | FAQ, troubleshooting by symptom (permission, Secure Input, conflicts, app-specific), how to report a bug, response targets (QA-R), migration guides |
| `/ung-ho` | Donate | Same content as the in-app block |
| `/appcast.xml` | Sparkle feed | One stable URL that never moves; beta builds are items with `sparkle:channel="beta"` in the same feed (PLT-R1101, QA-R28) |

Motion on the website (design 7.2): it explains and never decorates; typing at a human pace of 80 to 110 ms per key and interface motion of 200 to 600 ms; loops pause off-screen and while the tab is hidden; the hero has a pause and play button; no parallax and no scroll hijacking; under `prefers-reduced-motion: reduce` nothing autoplays and every demo shows its final state.

PRD-R74 The website MUST NOT use trackers or cookies that require consent. Traffic numbers come from cookieless aggregate analytics (decision of the product owner, 13/11/2026): Umami, self-hosted by the project (no cookies, no local storage, no personal data, IP addresses not stored, Do Not Track respected, aggregated page views only), so no consent banner is needed. The script URL and the website id are configuration values; while they are empty the site loads no analytics. Analytics never runs in the app or on the release-notes pages. `/rieng-tu` describes exactly what is collected.

PRD-R75 The appcast host MUST serve over HTTPS from a domain Pa controls, so the feed can outlive any hosting provider.

---

## 17. Success metrics without telemetry

PRD-R76 Success is measured only from data that exists without instrumenting users:

| Metric | Source | Target for 1.0 + 3 months |
|---|---|---|
| Downloads | GitHub release asset counts; Homebrew public install analytics | Trend up month over month |
| Active installs (approx.) | Daily count of appcast requests in server logs, aggregated, IP addresses not retained, disclosed on `/rieng-tu`. *(Amendment of 2026-11-23 (1.1.1), `docs/decisions/0011-pa-decisions-2026-11-23.md` item 4:)* from 1.1.1 a copy checks up to four times a day instead of once, and the log keeps no address and nothing from the request headers, so requests cannot be told apart by version; the series is a trend with a step at the adoption of 1.1.1, not a count of Macs, and the server does not start logging the app version from the request headers to divide it (privacy first) | Trend; no per-user identifiers |
| Reopen rate | GitHub issues (QA-R) | Under 10% (XKey: 32%) |
| App-specific share of bugs | Issue labels | Falling release over release |
| Time to fix P0/P1 | Issue timestamps | P0 within 72 h, P1 within the next release |
| "Toggle setting X" resolutions | Issue labels `resolution:setting-workaround` | Under 5% of closed bugs; each one triggers a defaults review |
| Compatibility coverage | Matrix data | 100% of Tier 1 rows re-verified for every stable release candidate and at most 90 days old at release time (PLT-R531); Tier 2 within 90 days |
| Settings loss after update | Issue label `update-regression` | Zero |
| Qualitative | Voluntary feedback, forum mentions (voz, tinhte, Facebook groups) | Net positive sentiment; tracked manually monthly |

PRD-R77 No in-app survey, rating prompt or usage counter.

---

## 18. Open decisions for Pa

All answered on 13/11/2026; every answer and where it is implemented is listed in `docs/decisions/0005-pa-decisions-2026-11-13.md` (the app licence in `docs/decisions/0006-app-licence-and-pro-edition.md`).

1. Product name: decided; the display name and slug live only in `Config/Brand.xcconfig` and `scripts/brand.env`, and this spec keeps the placeholders.
2. App licence: GPL-3.0-or-later for the app, MPL-2.0 for the engine packages, the `data/` pipeline and the reference model (ADR 0006, amended 15/11/2026). There is no paid edition: every feature ships in the free app, which is supported by donations and sponsorships (ADR 0006 as amended on 15/11/2026; the Pro edition decided on 13/11 is withdrawn).
3. Default tone placement: traditional, with the setting (D2).
4. Restore-last-word hotkey: Escape by default, with an on/off setting and automatic exclusions through compatibility rules (D8, PRD-R18, PLT-R353).
5. Website analytics: self-hosted Umami, cookieless (PRD-R74; first answer PostHog Cloud, replaced the same day).
6. Donation: bank VietQR only, bank name and account number shown, holder name not shown, no public sponsor list for now (PRD-R59, PRD-R61).
7. Minimum macOS: macOS 12.0 with Intel support (PRD-R8, PLT-R106; `docs/decisions/0315-minimum-macos-12.md`).
8. Macro shortcuts: keep printable ASCII without spaces, no Vietnamese letters (PRD-R29).
