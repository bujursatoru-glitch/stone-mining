# STONE MINING: The Lost Vein — Development Log

Session 1 · 2026-12-21 · branch `claude/gracious-newton-rcbvry`

The project arrived as an upload (`STONE_MINING__The_Lost_Vein.zip`). It was imported into the repository unmodified
(commit `a85fd5e`) so that every change after it is a reviewable diff.

---

## 1. Architecture map (verified against the code, not only the docs)

| Area | Where | Notes |
|---|---|---|
| Boot | `index.html` → `src/main.js` | settings → display/input → store (IndexedDB → localStorage → memory) → strings → boot atlases → camera/renderer/FX/audio → UI → systems `init()` → HUD → loop → main menu. `?dev=<zone>` starts a throwaway game. |
| Global context | `src/G.js` | Read at call time only. `window.__SM` exposes it to tests. |
| Loop | `src/core/loop.js` | Fixed 60 Hz update with interpolated render, 8-step catch-up cap, optional 30 FPS display cap, hitstop. |
| Events | `src/core/events.js` | Synchronous bus; handler errors are logged, never thrown into the emitter. |
| World | `src/world/world.js`, `zone.js`, `maps/*`, `mapgen/*` | `travel()` loads the map def, the zone atlas, runs spawners, frees the previous zone's atlas, autosaves on arrival. Mine floors are generated deterministically per seed. |
| Systems | `src/systems/*` (`index.js` = order) | inventory, economy, mining (+ mine-interact, mine-drops, mine-events), upgrades, crafting, collection, time, farming, animals, pets, npcs, quests, story, combat, achievements, metrics, save, unlock. |
| Rendering | `src/render/*`, `src/art/*` | All art is painted in code with `PixelCanvas` and baked into atlas pages per group. |
| UI | `src/ui/*` | DOM over the canvas; screen router with `registerScreen`, toasts, dialogs, touch controls. |
| Audio | `src/audio/*` | Synthesized with Web Audio (music, SFX, ambience). |
| Save | `src/save/*` | Schema v1 with validate/repair, migrations chain, slot/tmp/bak keys, export/import with checksum, optional cloud mirror. |

Code quality is generally high: the economy uses idempotency tokens and transaction locks, quests mark completion before
granting rewards, inventory changes go through one API, and there are no unsafe HTML insertions of player data. The
problems found were therefore subtle ones, at the edges between systems.

---

## 2. Prioritized issue report

Severity: CRITICAL / HIGH / MEDIUM / LOW / INFO. Status: FIXED (verified by a test), HARNESS (test-tool problem, not a
game bug), OPEN.

| # | Sev. | Issue | Root cause | Status |
|---|---|---|---|---|
| 1 | HIGH | **Save / Quit reported "save failed" while an autosave was writing.** Quit showed a scary "quit anyway?" dialog. | `saveGame()` refused (`return false`) whenever another write was in flight and scheduled a retry instead. | FIXED: one write queue; a request during a write is queued, never refused. |
| 2 | HIGH | **Importing / restoring a cloud copy could corrupt the imported save and the running game.** | `writeImported()` temporarily replaced `G.state` and called `saveGame()`, which wrote the *live* player position and zone into the imported save, while the game loop ran against the wrong state. A busy autosave made the import fail and the retry then saved the previous state. | FIXED: imports snapshot the given state and write through the same queue; `G.state` is never touched. |
| 3 | MEDIUM | **Progress from an interrupted write was silently discarded.** | `loadSlot()` preferred the slot copy over the newer write-ahead (`tmp`) copy left by a crash between the two writes. | FIXED: the newer valid copy (by `savedAt`) of slot/tmp wins, then backup. |
| 4 | MEDIUM | Delete racing an in-flight save could resurrect a deleted slot / its menu entry. | `deleteSlot()` was outside any ordering with saves (read-modify-write of `meta`). | FIXED: deletes go through the write queue. |
| 5 | MEDIUM | A save requested inside a transaction failed instead of waiting. | Same refusal path as #1. | FIXED: waits for `G.txLock` (bounded) then snapshots. |
| 6 | MEDIUM | **7 of 8 hub shops were unreachable.** Mosslight, Emberdeep, Sunscar, Frostglass, Verdant, Starfall and Vein Below shops existed in data with stock and prices, but no prop opened them. | Only Greenhaven's `general_store`/`forge` had `interact: 'shop'`; the stall prop was never made (open item in the previous report). | FIXED: new `trade_stall` prop in 5 hubs; Emberdeep tent and Sunscar dig camp now open their shops. |
| 7 | MEDIUM | **Skipping a journal replay could not exit** a scene that contains a choice. | The director never auto-answers choices, even on replays that write nothing to the save. | FIXED: skipped replays resolve choices with the player's recorded decision. |
| 8 | LOW | Shop prompt label read "Wira's Shop" for every merchant using the shared key. | `prompt.shop` is a fixed string. | FIXED: `prompt.merchant` shows the name of the shop the prop opens. |
| 9 | LOW | Items lying on the ground were lost on an artifact hot-reload. | Ground drops are flushed on `save:start`, which the hot-reload snapshot does not emit. | FIXED: new `save:prepare` event fired by both snapshot paths. |
| 10 | LOW (hardening) | `takeFromSlot`, `add`, `remove`, storage `transfer` and crafting accepted NaN / negative / fractional / Infinity quantities, which can duplicate items or write NaN into the save. No current UI path sends such values (pickers clamp). | No quantity validation at the API boundary. | FIXED: shared `qty()` guard; crafting rejects non-finite quantities with a translated error. |
| 11 | — | E2E: opening cinematic "not skippable", mining failed, touch controls "missing", replay failed. | Harness: it never answered the opening's choice, returned before delayed arrival scenes started, let a nearby slime take the smart-tool action, pressed keyboard keys on touch devices (the game correctly hides touch controls on key input), and called `play()` without `replay: true`. | HARNESS: fixed in `tools/e2e.mjs`. |
| 12 | INFO | Economy: no buy→sell or buy→craft→sell arbitrage. | Checked from data: shop markup 2.5× vs. ±15 % weekly demand; no buyable recipe sells above cost. | No change needed. |
| 13 | INFO | Quests, board requests, furnace collect/cancel, sell-all: reward-once and rollback guards are correct. | Code review. | No change needed. |
| 14 | INFO | No XSS: player-controlled text is rendered with `textContent`; the one `innerHTML` (tutorial hints) escapes its input first. | Code review. | No change needed. |
| 15 | INFO | Client-side single-player game: a player who controls their browser can always edit their own save. Validation repairs malformed saves but is not anti-cheat. | Inherent. | Documented. |

---

## 3. Files modified

| File | Change |
|---|---|
| `src/save/manager.js` | Write queue, txLock wait, `writeSnapshot`, isolated `writeImported`, queued `deleteSlot`, tmp-vs-slot recovery, `save:prepare`. |
| `src/ui/shell-saves.js` | `writeSlot` no longer needs to hide `G.player`. |
| `src/main.js` | Hot-reload snapshot emits `save:prepare`. |
| `src/systems/mining.js` | Ground drops flushed on `save:prepare`. |
| `src/cinematic/director.js`, `src/data/cinematics.js` | Skipped replays resolve choices (`replayValue` = recorded decision). |
| `src/systems/inventory.js`, `src/systems/crafting.js`, `src/i18n/strings/systems.js` | `qty()` guard; `craft.err.qty` (ID/EN). |
| `src/art/objects/common.js`, `src/data/props/common.js` | New `trade_stall` prop (5 awning variants). |
| `src/world/maps/{mosslight,frostglass,verdant,starfall,veinbelow}.js` | Stall placed and reserved by the cart station. |
| `src/data/props/{emberdeep,sunscar}.js` | Tent / dig camp open their shops. |
| `src/data/shops.js`, `src/systems/mine-interact.js`, `src/i18n/strings/core.js` | `shopIdForProp()`, merchant prompt label, `prompt.merchant` (ID/EN). |
| `docs/CONTRACTS.md` | `save:prepare` event documented. |
| `tests/unit/save-manager.test.mjs` (new), `tests/unit/hardening.test.mjs` (new) | Regression tests for #1–#5, #10. |
| `tools/e2e.mjs` | Harness fixes (#11), save-during-autosave check, hub-shop check, isolated economy check. |

---

## 4. Tests executed (all actually run in this session)

| Suite | Before | After |
|---|---|---|
| Unit (`node --test tests/unit/*.test.mjs`) | 108 / 108 | **120 / 120** (+7 save-manager, +5 hardening) |
| E2E (`node tools/e2e.mjs`, Playwright Chromium, headless) | 15 / 20 | **23 / 23**, zero console errors |

New unit tests were run against the *original* code first. 4 save tests and 3 hardening tests failed there, which
confirmed the bugs. They pass after the fixes. The replay-skip fix was confirmed the same way: the original director
stayed in the cinematic for 10 s+ after a skip; the fixed one returns to play 250 ms later.

Additional measurements (headless Chromium, software rendering, so **not** a substitute for a real Android device):

| Check | Result |
|---|---|
| Frame time, 4× CPU throttle, phone viewport 1600×720, walking. Greenhaven and `mine:emberdeep:3`, graphics low/medium/high | p50 16.7 ms (60 fps) in all six runs; p95 16.8–33.4 ms; worst ≤ 50 ms; JS heap 25–28 MB. Differences between quality levels were within run-to-run noise, so no rendering change was made. |
| Leak soak: 30 zone travels across all 9 hubs + 2 mine floors | Heap after GC flat at 22 MB; atlas groups stay at 10 (zone art freed); no event-listener or DOM growth; no errors. |
| Session soak: 6× quit to menu → new game → enter mine | Heap flat at 22 MB; no listener growth; no errors. |
| Hub merchants | All 7 reachable on foot from the cart arrival (tile BFS), correct label, correct shop opened with the real interact key. |

Not tested: real Android hardware, audio by ear, cloud save inside claude.ai, a full chapter 1–8 playthrough, boss fights.

---

## 5. Known issues / remaining risks

- **Forage patches in Mosslight moved.** Reserving space for the stall changed the seeded scatter, so the 4 glowcap
  patches sit on different tiles. Effect on existing saves: on the update day only, patches already picked that day can
  be picked once more (max 4 glowcaps). There is no save corruption.
- The previous report's open art items remain: shore foam drawn under edge overlays, Bayer cross-hatch in chunk tint,
  2-tile decals clipped at chunk edges, berry bush without a "picked" look.
- A tutorial hint can appear out of context (e.g. "talk to villagers" shown in a mine) when the player reaches the mine
  very quickly after the quest starts. This is cosmetic.
- `PROP_SHOP.cabin_snow` still maps to `frost_lodge`, but the cabin keeps its lore interaction (the Frostglass stall
  sells instead). The mapping is harmless.

## 6. Not started this session (from the overhaul brief)

These items are honestly **not done**: the mining system expansion (Secret ore tier, rare discoveries, more events),
the visual overhaul (sprites, animation, lighting), the UI/UX redesign, the audio pass, adaptive-quality auto-switching,
farming/NPC/combat/story depth passes, and a full playthrough. The brief is larger than one session. The stability layer
(saves, economy, inventory, test harness) is now solid enough to build on.

## 7. Exact next starting point

1. `npm test` and `node tools/serve.mjs 8080 & node tools/e2e.mjs`: confirm 120/120 and 23/23.
2. **Playthrough harness**: extend `tools/e2e.mjs` to drive chapter 1–3 quests end to end (talk, mine, sell, smelt,
   upgrade pickaxe, lift repair) using real inputs. This is the largest remaining verification gap. Find bugs before
   adding features.
3. **Boss fight test** (`mine:greenhaven` boss floor, `deep_warden`): phases, rewards once, defeat/respawn path.
4. **Mining pillar (Phase B)**: audit `src/data/ores.js` + `src/data/mine-tuning.js` against the requested tiers
   (Common…Mythic exist; a *Secret* tier does not). Design it in data first, with depth/spawn rules, and add unit tests
   in `tests/unit/drops.test.mjs` before touching rendering.
5. Then the art backlog in §5, and real-device performance numbers (the in-game FPS overlay is in Settings).
