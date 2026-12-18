# BluTracker — Code Map

Blue Magic tracker addon for **Ashita v4 / HorizonXI** (75-era, LSB server).
Install path: `<Ashita>/addons/blutracker/` — load with `/addon load blutracker`.
Current version: **1.62** (HorizonXI 2.1.1 Blue Magic data: 114 spells).

> Keep this file up to date after every change and re-upload it to the
> "FFXI BlueTracker" project.

---

## Files

| File | Role |
|---|---|
| `blutracker.lua` | Addon host. Owns settings (`default_config`), the `vt` view-table, the title-bar gear helper, and all Ashita events. Drives `tracker.lua`. |
| `tracker.lua` | The whole UI + logic module (`M`). ~5200 lines. Main window tabs: Spells, Zones, Presets (was Traits), Counter, Settings; plus the separate mini Tracker window. |
| `BlueLearn.lua` | "Action Learned!" splash (gdifonts). Optional — pcall-required. |
| `gdifonts/` | Thorny's gdifonts library (native DLL + Lua wrappers) used by BlueLearn. |
| `src/gamemap.lua` | Reads the live client zone map (sig-scan + DAT decode) for the map views. Optional/guarded. |
| `sounds/blu_action_learned.wav` | Splash sound. |
| `tools/build_mob_positions.py` | Generates `data/mob_positions.lua` from the LSB DB. |

### data/

Source priority for spell data: Horizon (in-game cards / user, client datamine at https://horizon-mine.surge.sh — raw JSON under
`/data/` (`releases.json`, `diff-<from>-<to>.json` with `.blu[]` = points / unbridled / level / family / physical), HorizonXI wiki) > LSB / ASB > retail (bg-wiki),
with the source noted in a comment when it isn't Horizon.

| File | Contents |
|---|---|
| `bluemage_spells.lua` | Spell DB (`DB.SPELLS`, `DB.BY_KEY`, `DB.keyify`, ROLES/FAMILIES/TRAITS lists). key = lowercase name, non-alnum stripped. Level, kind, trait, family and MP **verified against the in-game spell cards** (`cards/` folder, 106 cards) in 1.43. 1.62 adds the 8 HorizonXI 2.1.1 spells (Howl, Battery Charge, Medusa Javelin, Goblin Rush, Kibosh, Quake Stomp, Sinker Drill, Rail Cannon; 114 total): fields not yet confirmed in game are `'?'` (kind `'?'` shows as "Type unknown" / `?`; trait `'?'` is kept out of `DB.TRAITS`), family `'—'`. `DB.STATS` (key -> card text, e.g. `'HP-5 MP+5'`; 100 spells, the other 6 cards list none) → `rec.stats`, shown as "Stats when set" in the Spells tab tooltip and the Presets hover card. |
| `bluemage_spellids.lua` (`SID`) | spell key -> FFXI spell id (512+). `id - 0x200` is the byte used in packets 0x102/0x044. |
| `bluemage_setpoints.lua` (`BP`) | spell key -> set-point cost, from the HorizonXI wiki spell list "B" column. Used for spells not on the trait sheet (sheet cost wins). All 14 no-trait spells' values match the in-game cards. |
| `cards/` | User's in-game spell tooltip screenshots (one per spell, png/webp) — the source of truth for level / MP / set points / trait / trait points / family. Not loaded by the addon. |
| `bluemage_traits.lua` (`TRD.TRAITS`) | Era+ trait sheet (set cost / trait points / level verified against the in-game cards in 1.43; Store TP, Counter, Resist Gravity, Resist Slow added): `{ name, need, max, rule, note, spells = { {lvl, name, setCost, traitPts}, ... } }`. Only remaining `note`: "Frost Breath adds a tier on its own." (the Geist Wall / Blood Saber "bugged high" note was removed in 1.36 at the user's request — they are still bugged). |
| `bluemage_learnfrom.lua` (`LF.DATA`) | key -> list of `{ mob, level, zone, isNM }`. |
| `bluemage_mrl.lua` / `bluemage_reqskill.lua` | Min level / skill to learn each spell. |
| `bluemage_skillcaps.lua` | Blue Magic skill cap per BLU level 1-75 (rank A+, 276 at 75; FFXIclopedia). Loaded into `M.SKILLCAP` (pcall). |
| `bluemage_zones.lua` / `bluemage_zonecaps.lua` | Zone id -> name; level-capped zones (filters learn-from rows; also stops the off-job level/skill cache). Caps: Promyvion-Holla/Dem/Mea + Spire of Holla/Dem/Mea 30, Promyvion-Vahzl + Spire of Vahzl 50, Riverne-Site A01 40, B01 50, Phomiuna Aqueducts 40. |
| `bluemage_mobmoves.lua` | Extra monster-move names for the "seen" counter. |
| `mob_positions.lua` | Spawn points per zone/mob (big, generated). |
| `zone_map_index.lua` | Zone -> client map table index. |

### Folders on disk

`<Ashita>` = `AshitaCore:GetInstallPath()` = `~/Games/HorizonXI/Game` on Linux (Wine `Z:\home\talrir\Games\HorizonXI\Game`), `C:\Games\HorizonXI\Game` on Windows. Ashita settings folders are named `<Name>_<ServerId>`; `defaults/` is used before login.

| Folder | Read / write | What's there |
|---|---|---|
| `<Ashita>/addons/blutracker/` | R | The code (`addon.path`), `data/`, `src/`, `gdifonts/`, `sounds/` (BlueLearn splash wav). The addon writes nothing here. |
| `<Ashita>/addons/blutracker/maps/` | R (optional) | PNG zone maps for `load_map_texture` in tracker.lua. **The folder doesn't exist**, so each lookup is cached as a miss and returns nil. |
| `<Ashita>/addons/blutracker/cards/`, `tools/` | — | Reference screenshots and the generator script. Not loaded. |
| `<Ashita>/config/addons/BluTracker/<Name>_<ServerId>/settings.lua` | R + W | `cfg` (Ashita settings, per character: Falrir, Kalrir, Potelf) plus `defaults/settings.lua`. Holds the off-job cache, presets and the floor cache (`bluemage_floorcache_str`). |
| `<Ashita>/config/addons/BluTracker/*/floorcache.lua` | — | Leftover from an older version. The current code keeps the floor cache inside settings.lua and never reads this file. |
| FFXI client DATs (`<Ashita>/SquareEnix/FINAL FANTASY XI/ROM*/`) | R | `src/gamemap.lua` opens zone map DATs through Ashita's ResourceManager (`GetFilePath`), so the path is never hard-coded. |

---

## blutracker.lua (host)

- `default_config` — every persisted key (per character via Ashita `settings`).
  Spells-tab filter keys: `bluemage_hide_learned`, **`bluemage_only_my_skill`**, `bluemage_only_my_level`.
  Off-job cache (1.49): **`bluemage_cache_level`**, **`bluemage_cache_skill`** (0 = never seen on BLU);
  learned spells are cached in `bluemage_data.learned` (per character).
  Traits-tab keys: `bluemage_trait_manual`, `_points`, `_last_level`,
  `_only_learned`, `_only_level`, `_can_combo`, **`_grouped`** (Trait Sets view, default off), `_design` (spell id -> true; sheet id or DB key),
  **`_sets`** (saved set-ups), **`_loaded`** (name of last saved/loaded set-up).
- Events:
  - `load` → `BlueMage.init(host)`
  - `command` → `BlueMage.command`
  - `text_in` → `BlueMage.text_in`
  - `packet_in`: `0x00A` sets `reinit_pending` (settings reload + `BlueMage.init` run on the
    next `d3d_present`, not inside the packet callback); `0x00B` save; `0x028` → seen counter;
    **`0x044` → `BlueMage.packet_in` (current set Blue Magic spells, for Apply)**
  - `packet_out`: `0x102` → `BlueMage.packet_out` (spell-change timer)
  - `d3d_present` → `BlueMage.render`

## tracker.lua (module `M`) — approximate line numbers

| Lines | Section |
|---|---|
| 1–130 | Requires (DB, LF, SID, MRL, REQSK, ZONES, caps filter, POS, gamemap, BlueLearn, MOBMOVES), `SORTED`, zone maps |
| ~134 | `ZONE_ALIAS` / `Canon(name)` — maps learn-from zone strings to the game's zone name (`Pso'Xja` → `PsoXja`, `Bibiki Bay - Purgonorgo Isle` → `Bibiki Bay`). Every zone match (mini tracker Zone mode, Zone tab, maps) goes through `Canon`, so a learn-from zone string that isn't the exact game zone name needs an alias here. |
| 380–400 | Main-chunk state: `cfg`, `vt`, `settings`, `learned`, `tracked`, `seen`, `BLU_JOB_ID = 16` |
| 500–915 | `UIK` UI kit (panels `section_begin/end`, `rows_begin/row`, `check`, `button`, `slider`, `note`, `block_begin`, `frame_begin`, headings, tab bar styling) |
| 923–960 | Window theme push/pop |
| 964–1300 | Helpers: `GetBluLevel`, `GetBlueSkill` (live, BLU main only), `GetCurrentZone`, **`M.on_blu()`** (BLU main or sub), **`M.blu_state()`** → `lvl, skill, live` (see Off-job cache), zone/pos, floor caches, `SpellsInZone`, `CountLearned`, `SyncFromSpellbook` |
| 1280–1530 | Spells-tab rows/filters/progress bar. `PassesFilter(r, needle, bluLvl, skill)` — Hide learned, **<= Skill level** (`REQSK[key] <= skill`, only when BLU is main job and skill is readable), <= my level, role/trait/family combos, search. `LearnStatus` = green/yellow/dim colouring |
| 1530–2210 | Map drawing (mini-map hover, zone map) |
| 2210–2270 | `SeenBy` per-monster counts |
| 2272 | `M.init(host)` |
| 2360–2990 | "Seen" counter: chat parsing, action packet (0x028) parsing, `M.packet_in` (also dispatches 0x044 → `M._trt_packet`) |
| ~2880 | `MinLvl` / `MaxLvl` (level-string parsing), `TrackerEntry` — one spell in the mini tracker; its mob list is sorted **lowest level first** (min level, then max level, then mob name, then area) |
| ~2995 | `RenderTracker()` — mini tracker window (Specific / Zone mode) |
| 3093 | `RenderZoneTab()` |
| 3334–4500 | **Presets tab** closure (`RenderTraitsTab`; tab label "Presets", formerly "Traits") — see below |
| 4345 | `RenderCounterTab` closure |
| ~5250 | **Spell-change timer** (`do` block, on `M`): `M.packet_out` (near `M.packet_in`) sets `M._lock_pending` for an outgoing 0x102 with job byte 16 (`SendBlu` sets it too); `M._setlock_render()` (called from `M.render` right after `RenderTracker`, so it shows with the main window closed) starts a fixed `LOCK_SECS` = 60 countdown (`os.clock`) and draws a small title-less window "Blue Magic ready in Ns" (`_text`) + `DrawProgressBar` (filling up; `_w` × `_h` px, `_color` ARGB fill — `DrawProgressBar` takes an optional fill color) while on BLU main/sub. Position `cfg.bluemage_setlock_x/_y`, honours `bluemage_lock_ui`; off with `bluemage_setlock_bar`. `M.setlock_preview()` = Test Timer (shows even off BLU / with the bar turned off), `M.setlock_testing()` / `M.setlock_cancel()` = the button turns into Cancel while a test runs (a real spell change ends the test and keeps counting), `M.setlock_reset_pos(x, y)` = Reset position (ImGuiCond_Always for one frame). All `bluemage_setlock_*` keys are reset by `M.reset_settings`. 60 s comes from the LSB 0x102 handler (forces a 60 s recast on every set spell after any 0x102 for BLU, the all-zero refresh included); it's a local timer, not read from the client's recast memory. |
| ~5300 | `RenderConfigTab()` (Settings tab). Sections: Window, Action Learned Splash, **Spell-Change Timer** (Show timer bar, Bar width, Bar height, Show countdown text, Bar color, Test Timer/Cancel + Reset position), Maps, Seen Counter, Defaults |
| ~4700 | `M.render()` — per-frame: splash, seen flush, **`M._trt_tick()`**, spellbook sync, tracker window, main window + tabs, then **`M._trt_windows()`** |
| 4981+ | `M.command`, `M.seen_command`, `M.debug_floors`, `M.text_in`, `M.splash_preview`, `M.unload`, `M.reset_settings` |

### Off-job cache (1.49)

- `M.blu_state()` — on BLU main: live level / skill, and writes them to `cfg.bluemage_cache_level` /
  `_skill` (saved on change). Not written inside a `ZONECAPS` zone or while **`M.level_restricted()`** (Level
  Restriction status, buff id 143 — covers capped battlefields too) (level and skill held at the cap), and a
  skill still reading 0 while loading is ignored (falls back to the cached skill). Off BLU main: returns
  the cached values with `live = false` (nil if BLU was never seen).
- Used by the Spells tab (heading shows "(last seen on BLU)" when cached), filters, Zones tab and the
  mini tracker. Presets uses `BlueJobLevel()` (live main/sub) first, then the cached level;
  `MaxBluePoints` off BLU prefers `bluemage_cache_level` over `bluemage_trait_last_level`.
- Seen counter (`CountSeen`, `M._handle_action`) and Apply still need BLU live (`GetBluLevel` / `BlueJobLevel`).
- `SyncFromSpellbook` only reads while `M.on_blu()`; an all-empty read while spells are saved is
  skipped (spell list not loaded yet); `settings.save()` when a flag changes. `SeenBy.is_learned`
  only reads live on BLU.

> The main chunk is near Lua's 200-local limit — new features go inside a
> closure (like the Traits/Counter tabs) or hang off `M`.

### Crash-safety rules (1.45)

- **Nothing that reads game memory runs inside `packet_in`.** Packet callbacks only copy
  bytes: 0x028 data goes to `M._act_q` (max 64), drained by `M._drain_actions()` →
  `M._handle_action(data)` from `M.render`; 0x044 slot bytes go to `AP.pending`, handled at
  the top of `M._trt_tick()`. A native fault (EXCEPTION_ACCESS_VIOLATION) can't be caught by
  `pcall` and unloads the addon.
- **Entity indexes must be 1..0x8FF.** The client entity array has 2304 slots and Ashita does
  not bounds-check `ent:GetServerId/GetName/GetClaimStatus(i)`. `IndexOfServerId` and the
  `packets_working` probe only try `serverId % 0x1000` when it is < 0x900.
- No `GetResourceManager():GetSpellById` call for spell indexes from 0x044 (`IdOfIdx` names
  unknown spells via `IdxName` → "spell #N").

### Ashita ImGui binding gotchas

- `imgui.BeginChild(id, size)` — the 3rd arg is **child flags (number)**, not a
  `border` boolean. Passing `true` raises a Lua error mid-frame and leaves the
  ImGui stack unbalanced ("Missing End()/EndChild()/PopStyleColor()" popup).
- Any code between Begin*/End* or Push*/Pop* that could error should be wrapped
  (see `Guard` in the Traits tab) so the closing call always runs.

### Presets tab (inside `RenderTraitsTab` closure; internal names still say "trait")

- `TRAITS` — trait sheet resolved to DB records (sheet rows with no DB spell are skipped, so
  the Presets tab lists 111 of the 114 spells: 92 on Trait Sets + 19 No Traits (Goblin Rush, Sinker Drill, Rail Cannon can't be set:
  the client marks ids 736-738 unbridled, and the HorizonXI wiki says so for Goblin Rush); a spell with no `BP` cost and not on the
  sheet is **left out of `EXTRAS`** (so out of Presets / Apply), so it never looks free);
  `t.unreachable` = the trait's spells together have fewer trait points than `need` (Counter,
  Resist Gravity, Resist Slow: 4 / 8) — shown with an orange "Only X / Y trait points from these
  spells." line and never hidden by the Can Combo filter; each spell `s = { lvl, name, cost, pts, rec, id, idx }`
  (`s.id` = sheet key, `s.idx` = spell id − 0x200).
- `ALL_BY_ID` / `EXTRAS` — every spell the designer can hold: sheet entries + every other DB
  spell (no job trait, `extra = true`, `pts = 0`, cost from `BP`). `IdOfIdx(idx)` (in the
  Saved set-ups block) maps an in-game spell index to a designer id and adds unknown spells
  on the fly (name from the client resource manager).
- `TierOf`, `TraitSpellBlock/Hidden`, `TraitCombos` (subset enumeration, cached),
  `Design()` (= `cfg.bluemage_trait_design`), `UseCombo`, `DesignTotals` (trait spells + `EXTRAS`).
- Spell details (Spells-tab info) for every Presets spell: `SpellInfo(s)` → type
  ("Magical - Enfeeble" / "Physical - Damage", `ROLE_COLORS`), element (`ELEM_COLORS`), effect
  (`rec.prop`), MP, stats when set (`rec.stats`). Shown **only in the hover card** `SpellTooltip(s, block, isL, trait_line)`
  (Trait Sets, No Traits and the Spells Set list) — rows stay one line (user preference: less
  clutter; a second info line was tried in 1.29 and removed in 1.30).
- Left pane (a group: search row, then scrolling child
  `##bm_traits_ref`, whose height is the pane height minus the measured controls height):
  - `RenderSpellSearch(w)` — InputText (`trt_search`, no label) + X clear button, no tooltips;
    lined up with the **Trait Sets card** below it: `RenderTraitReference` records the card's
    screen x / width each frame in `trt_card`, and the search row uses it (one-frame lag). `SearchNeedle()`,
    `NameHit(name, needle)` (case-insensitive substring).
  - `RenderTypeFilters()` — Magic / Physical / Ranged checkboxes on the **"Spell type" row at the
    bottom of the Blue Points & Filters panel**, right after the Element dropdown
    (`trt_kind`; none ticked = all types; ticked = any of; Physical excludes Ranged; Ranged =
    `elem == 'Ranged'`). **MAB** box after Ranged (1.51, `trt_kind.mab`): narrows (AND, not "any of") to
    `MabHit(r)` = kind Mag + role Damage, prop not "Breath...", not in `MAB_EXCLUDE` (1000 Needles,
    Self-Destruct, Temporal Shift, Plasma Charge) — the 14 magical nukes Magic Attack Bonus boosts.
  - `RenderCostFilters()` (1.53) — **"Cost" row under Spell type**: checkboxes 1-4 (`trt_cost[1..4]`,
    session-only; none ticked = any cost; ticked = any of, matched on `s.cost`, so cost-5 spells hide
    whenever a box is ticked). `CostActive()`; checked first in `KindHit`, included in
    `FiltersActive` / `FilterSig`. **Sort by cost** box after 4 (1.58, `trt_cost_sort`, session-only):
    `ByCost` (cost, then level, then name) sorts the flat list, each trait's table and No Traits.
  - `RenderElementFilter(w)` — "Element: X" combo, **first item on the "Spell type" row**
    (width from `ElementComboWidth()` = longest label + arrow) (`TRT_ELEMENTS`: None +
    Fire/Ice/Wind/Earth/Thunder/Water/Light/Dark + Slashing/Piercing/Blunt (physical damage types,
    matched on `rec.elem`); None = no element filter). Session-only state. `KindHit(s)` applies them; `FiltersActive(needle)`
    = search or any of these in use.
  - Expand state while filtering: matching traits start **collapsed**; clicking a header opens
    it (`filter_open[name]`). `FilterSig(needle)` — when the search/element/type combination
    changes, `filter_open` is cleared (all collapsed again). With no filter active, the user's
    own `trait_open` state is used (also collapsed by default).
  - `RenderTraitReference` — "Trait Sets": a search hit on the trait name keeps all its spells,
    otherwise only matching spells; element/type filters always apply; traits are collapsed
    by default.
    `RenderTraitBody` draws one trait's body: optional orange `t.note`, spell table, the
    clickable cheapest-per-tier lines (no heading; text is only `Tier N  cost X` — no spell
    names; click = `UseCombo` with that cheapest set). The "All valid / tier I combinations"
    list was removed in 1.41 (`TraitCombos` still computes `minimal` — it feeds `used` for the
    Can Combo filter). The
    trait sheet's `rule` text is no longer shown (still in the data file).
  - **List view (1.54)**: `cfg.bluemage_trait_grouped` (the **Trait Sets** box at the end of the
    "Spells List" row) picks the left-pane view. Off (default): `RenderAllSpells(myLvl, learnedCount, pw)`
    — one "Spells (N)" table (Set | Cost | Spell | Lv) of every sheet spell + `EXTRAS`, deduped by id,
    sorted level then name; same level/learned/search/element/type/cost filters; search also matches
    trait names (`TRAITS_OF[id]` = `{ {t, pts}, ... }`); Can Combo keeps a trait spell if any of its
    traits is unreachable or uses it in a combo (no-trait spells always kept); hover card lists every
    trait + pts. On: `RenderTraitReference` + `RenderNoTraits` (below). `NoteCard(pw)` records
    `trt_card` for the search row in either view.
  - `RenderNoTraits(myLvl, pw)` — "No Traits (N)": every `EXTRAS` spell (no job trait), table
    Set | Cost | Spell | Lv with a checkbox into the designer; honours the level/learned filters
    and the search / element / type filters; hover card shows the spell details.
- `BlueJobLevel`, `MaxBluePoints` (10 +5 per 10 levels from the current, possibly capped, level + Assimilation).
  HorizonXI Assimilation (hidden, main job) from **total** learned spells (horizonffxi.wiki/BLU):
  `AssimBonusFor(n)` = 50-59 +1, 60-69 +2, 70-79 +3, 80-89 +4, 90+ +5 (`ASSIM_SPELLS` 50, `ASSIM_STEP` 10,
  `ASSIM_MAX` 5); `AssimNext(n)` = spells for the next +1. Confirmed in game: Lv50 cap, 52 spells = 31.
  `ManualMaxPoints` = 45 + Assimilation.
- **Saved set-ups + Apply** (`-- ---------- Saved set-ups + Apply to the game ----------`):
  - Storage: `SavedSets()` → `cfg.bluemage_trait_sets` = array of `{ name, ids = {spell ids} }`
    (older saves may still carry an ignored `reserved` field).
    `SaveSetup(name)`, `LoadSetup(entry)` (replaces designer), `DeleteSetup(i)`, `MatchesSaved`.
  - Applier state `AP` (`current` = slot 1..20 → spell idx from 0x044, `running`, `status`).
  - `StartApply()` — needs BLU main or sub; skips spells above level / not learned.
  - `M._trt_packet(e)` — parses 0x044 (byte 0x04 = job 16; bytes 0x08..0x1B = 20 slots) into
    `AP.pending` only; `M._trt_tick()` applies it (sets `AP.current`, runs a pending Load
    Current Set, releases the Apply wait).
  - `M._trt_tick()` — one change per server reply, `SET_SPEED` 0.65 s after each 0x044,
    `REPLY_WAIT` 2.5 s timeout (2 timeouts → stop). Order: refresh → remove **every** set
    spell not in the set-up → add missing set-up spells into first empty slot. The game ends
    up exactly matching Your Set-up (BLUSets-style).
  - `SendBlu(add_idx, slot, slot_val)` — outgoing 0x102 (0xA4 bytes, header `02 53`):
    0x04 = spell idx to add (0 = remove), 0x08 = 16, 0x0C+slot−1 = non-zero target slot
    (when removing: idx of the spell in that slot). All-zero = server just replies 0x044.
  - `ActiveInGame()` — "Active in game." / "Not applied yet." indicator.
  - **Load Current Set** (button in the **Spells Set** section, right of Clear set-up; shown
    alone under the "Tick spells..." note when the set-up is empty):
    `LoadCurrentSetClicked()` sends the all-zero 0x102 refresh, sets `AP.show_until`; the 0x044
    reply (handled in `M._trt_tick`) calls `LoadCurrentSet(cur)` → replaces the designer with **all** set
    spells (`IdOfIdx`), clears
    `_loaded`. Silent on success (no status message); errors still show in the status line.
    Timeout in `M._trt_tick` falls back to the last known `AP.current`.
  - Save / Load windows: small **non-modal** floating windows (`FloatWindow(key, title, body)`,
    state in `WIN = { save, load, focus }`), opened under the buttons and drawn from
    `M.render` after the main window via **`M._trt_windows()`**. Not modal popups — modals dim
    the screen and capture all input (locks the game chat log).
    `SavePopupBody` (name box, Replace if exists), `LoadPopupBody` / `LoadListRows`
    (2-column table in a child: selectable name — click selects, double-click loads — and a
    per-row Delete → "Sure?" button; bottom Load | Close).
  - `Guard(where, fn)` — pcall wrapper used inside popups/child/table so a Lua error can't
    skip the matching End*/Pop* calls (that unbalances the whole window → "Missing End()"
    ImGui error). Reports each distinct error to chat once.
  - `RenderSetupButtons(used, budget)` — Save | Load | Apply (Apply→Cancel while running;
    Apply tooltip: "Equip Currently Selected Spells"),
    "Loaded: name (modified)", status line.
- `RenderTraitDesigner` — right pane: **Your Set-up** (`Set points: X / Y - Z Left`,
  over-budget warning, Save/Load/Apply), Traits Gained, **Stats Gained** (3×3 grid in `STAT_ORDER`,
  totals from `StatTotals(chosen)` parsing each `rec.stats`; green gain, red loss, grey 0),
  Spells Set (no-trait spells too; buttons: Clear set-up | Load Current Set).
- `RenderTraitsTab` — controls panel "Blue Points & Filters" (rows: Blue points [Set manually],
  Max points (manual only), Assimilation, Spells List (was "Filters") [Only learned, At/below my
  level, Can Combo, Trait Sets], Spell type [Element dropdown, Magic, Physical, Ranged, MAB], Cost [1-4]) + two panes.

---

## Packets used

| Dir | Id | Use |
|---|---|---|
| out | 0x102 | (watched) Blue Magic set change → spell-change timer bar |
| in | 0x00A / 0x00B | Zone in (reload per-char settings) / zone out (save) |
| in | 0x028 | Action packet → seen counter |
| in | 0x044 | Job extra data → current BLU set spells (Presets Apply / Load Current Set) |
| out | 0x102 | Set / unset one Blue Magic spell (Traits Apply); all-zero = refresh request |

## Commands

`/blutracker` (`/blut`) toggle · `config|settings` · `test [spell]` · `floors` · `seen [reset [spell]|debug]`

## Change log

- **1.62** — HorizonXI 2.1.1 data: MP changes for 15 spells (Screwdriver 19, Smite of Rage 25, Bludgeon 18,
  Terror Touch 28, Mandibular Bite 34, Sickle Slash 37, Helldive 14, Jet Stream 42, Claw Cyclone 22, Uppercut 28,
  Pinecone Bomb 43, Grand Slam 22, Vanity Dive 26, Quadratic Continuum 50, Empty Thrash 41). 8 new spells (ids
  655 Howl, 662 Battery Charge, 666 Medusa Javelin, 736 Goblin Rush, 714 Kibosh, 712 Quake Stomp, 737 Sinker Drill,
  738 Rail Cannon); reqskill / MRL derived (cap at level − 31). Set points (client values, user-confirmed): Howl 2,
  Battery Charge 3, Medusa Javelin 3, Kibosh 6, Quake Stomp 6; Goblin Rush, Sinker Drill and Rail Cannon none
  (can't be set: client "unbridled" flag; Unbridled-only spells carry 0 points)
  (Triumphant Roar removed from `bluemage_setpoints.lua`). Skill-rule fixes: Empty Thrash 74 / Lv24, Winds of
  Promyvion 152 / Lv50. From the HorizonXI wiki (2026-12-17): Howl Demons, Battery Charge Arcana (Magic Pots),
  Medusa Javelin Phys Piercing Petrify (Luminians/Aern), Goblin Rush Phys Blunt Fusion/Impaction (Beastmen),
  Rail Cannon Mag; learn-from rows for Howl, Battery Charge, Goblin Rush. Kibosh, Quake Stomp, Sinker Drill:
  filled from LSB mob skills (Kibosh Amnesia / Quake Stomp next-attack buff, both Beastmen: Qiqirn / Trolls) and
  LSB SC (Sinker Drill Gravitation/Reverb.). No stats for the three unsettable spells.
  Still `'?'`: traits of the 2.1.1 spells, Sinker Drill damage type; no learn-from rows (LSB/retail mobs are ToAU / Lv76+).
- **1.61** — Presets: new **Stats Gained** card under Traits Gained with the totals for Your Set-up.
- **1.60** — Spell descriptions: "Stats when set" line (stats gained / lost, from the spell cards) in the
  Spells tab tooltip and the Presets hover card.
- **1.59** — Presets: Cost and Lv columns swapped (Set | Cost | Spell | Lv, Pts last in trait tables).
- **1.58** — Presets: **Sort by cost** box on the Cost row — spell lists go lowest to highest cost.
- **1.57** — Spell-Change Timer settings: Duration removed (fixed 60 s), Bar height added, Test Timer
  turns into Cancel while the test runs.
- **1.56** — Settings: own **Spell-Change Timer** section (on/off, duration, bar width, countdown text,
  bar color, Test Timer, Reset position); the row in Window was removed. Reset All covers it.
- **1.55** — Spell-change timer: after any Blue Magic set change (game menu, Apply or Load Current Set) a
  small bar counts down the 60 s before Blue Magic can be cast. Settings → Window: on/off + Preview.
- **1.54** — Presets: "Filters" row renamed **Spells List**; new **Trait Sets** box at its end. Off (default)
  the left pane is one level-ordered list of every spell; on, it's the old Trait Sets + No Traits view.
- **1.53** — Presets: new Cost row under Spell type — 1 / 2 / 3 / 4 set-point boxes filter Trait Sets
  and No Traits (any of; none ticked = all costs).
- **1.52** — Spells tab heading shows "Blue Magic Skill current / max" (max = skill cap for your level, or the
  capped level in a level-capped area) from new `data/bluemage_skillcaps.lua`.
- **1.51** — Presets: MAB checkbox on the Spell type row (after Ranged) — shows only spells Magic Attack
  Bonus boosts (magical nukes; breath, physical, drain and fixed-damage spells left out).
- **1.50** — Presets: Assimilation is tiered (+1 at 50 spells, +1 per 10 more, +5 at 90) instead of a flat
  +5 at 90; counts all learned spells even in level-capped areas (Lv50 cap + 52 spells = 31). Assimilation
  row shows the next tier. Zone caps: added Spire of Holla/Dem/Mea (30) and Spire of Vahzl (50). Off-job
  cache also skips saving while you have Level Restriction (buff 143).
- **1.49** — Off-job cache: learned spells, BLU level and Blue Magic skill are kept per character
  when you're not on BLU (spellbook only read on BLU main/sub; level/skill cached from BLU main, not in
  level-capped zones). Spells/Zones/Presets tabs and the mini tracker use the cached values; the Spells
  heading says "(last seen on BLU)".
- **1.48** — Fix: Venom Shell missing from the mini tracker (Zone mode) in Bibiki Bay. Its Coralline
  Uragnite row's zone is "Bibiki Bay - Purgonorgo Isle", which never matched the game zone "Bibiki Bay";
  added a `ZONE_ALIAS` entry (also merges the duplicate Zone-tab entry and fixes the spawn-map hover).
  Audit: it was the only learn-from zone string not matching a game zone name.
- **1.47** — Presets: Element dropdown also lists Slashing, Piercing and Blunt.
- **1.46** — Presets: Refueling, Feather Barrier and Enervation were hidden by the Can Combo filter
  (their traits have one 4-point spell, need 8, so no combination exists). Traits that can't reach
  their points are now always listed with a note. Removed White Wind, Osmosis and Seedspray from
  the trait sheet (not on this server). Presets now lists all 106 spells.
- **1.45** — Fix: game crash "BluTracker threw an exception in event 'packet_in'
  (EXCEPTION_ACCESS_VIOLATION)". Entity lookups for monster actions could pass an index above
  the client's 2304-entity array (now bounded to < 0x900); all game-memory reads moved out of the
  packet callback into the render tick (0x028 action queue, 0x044 pending slots, zone-in
  settings reload / re-init); `IdOfIdx` no longer calls the client resource manager.
- **1.44** — Presets: Load Current Set moved from Blue Points & Filters to the Spells Set
  section, next to Clear set-up.
- 1.43 — Full data check against the 106 in-game spell cards (`cards/`): fixed 32 spells.
  MP: Actinic Burst 24, Auroral Drape 71, Blood Saber 48, Disseverment 74, Empty Thrash 45,
  Exuviation 40, Feather Barrier 56, Heat Breath 169, Ice Break 98, Light of Penance 38, Lowing 66,
  Maelstrom 115, Mind Blast 82, Occultation 28, Plasma Charge 24, Pollen 5, Quad. Continuum 55,
  Ram Charge 79, Reactor Cool 28, Saline Coat 66, Temporal Shift 48, Vertical Cleave 86, Winds 108.
  Families filled/fixed (Luminians, Empty, Beasts, Demons, Vermin; Cannonball Vermin, Heat Breath
  Beasts, Disseverment/Plasma Charge Luminians). Traits: Frenetic Rip → Accuracy Bonus, Refueling →
  Resist Slow. Trait sheet: Frost Breath cost 4, Voracious Trunk cost 3, Light of Penance 3 pts,
  Hysteric Barrage Lv69, Saline Coat added to Defense Bonus; new traits Store TP (Sickle Slash, Tail
  Slap), Counter (Enervation), Resist Gravity (Feather Barrier), Resist Slow (Refueling).
  'Luminians' added to `DB.FAMILIES`. Spell list columns re-aligned.
- 1.42 — Data (from in-game tooltip): Vanity Dive set cost 4 (was 2), MP 29, family Empty,
  effect "Dmg varies with TP". Added 'Empty' to `DB.FAMILIES` (Spells-tab family filter).
- 1.41 — Presets: removed the "All valid / tier I combinations" list under each trait.
- 1.40 — Presets: tier lines show only the overall cost per tier (no spell names).
- 1.39 — Presets: Element dropdown moved onto the Spell type row, before the three boxes.
- 1.38 — Presets: Element dropdown moved into Blue Points & Filters (row under Spell type);
  search box now spans exactly the Trait Sets card width.
- 1.37 — Presets: Magic / Physical / Ranged moved into Blue Points & Filters as a "Spell type"
  row at the bottom.
- 1.36 — Presets: Magic / Physical / Ranged boxes moved above the search box (Element
  dropdown stays under it). Removed the Geist Wall / Blood Saber "bugged" note from the data.
- 1.35 — Presets: traits stay collapsed by default while filtering; removed the trait rule
  text ("Any 2 spells...") and the "Cheapest per tier" heading (tier lines kept).
- 1.34 — Fix: traits can be collapsed while a search / element / type filter is active.
- 1.33 — Presets: element dropdown (None + 8 elements) and Magic / Physical / Ranged
  checkboxes under the search box; filter Trait Sets and No Traits.
- 1.32 — Spells tab: new **<= Skill level** filter (between Hide learned and <= my level) —
  hides spells your current Blue Magic skill can't learn yet.
- 1.31 — Search box: removed the "Search" label (box spans the pane).
- 1.30 — Removed the second info line (details now only in the hover card) and the search
  box / clear-button tooltips.
- 1.29 — Presets: every spell shows Type | Element | Effect | MP under its name (Trait Sets
  and No Traits), plus a full hover card (also on the Spells Set list).
- 1.28 — Traits tab renamed **Presets** (saved last-tab "Traits" migrates). New **No Traits**
  section under Trait Sets (tick no-trait spells into Your Set-up). **Search** bar above both.
- 1.27 — Apply button tooltip simplified to "Equip Currently Selected Spells".
- 1.26 — Mini tracker: each spell's mob list sorted lowest level → highest (was area/name).
- 1.25 — Designer holds every spell (no-trait spells counted with costs from
  `data/bluemage_setpoints.lua`); Load Current Set loads everything; Apply makes the game match
  exactly; Reserved slider removed. Trait-sheet vs wiki cost differences (sheet kept):
  Metallic Body 3 vs 1, Blood Saber 3 vs 2, Feather Tickle 3 vs 2, Plasma Charge 5 vs 4.
- 1.24 — Renamed to Load Current Set, moved right of Set manually, no success message.
- 1.23 — Traits tab: Show Current Set button (loads the spells set in game into Your Set-up).
- 1.22 — Save / Load are now normal floating windows (no screen dimming, chat not locked).
  Data: Magic Hammer has no job trait (removed from Magic Attack Bonus), MP 30.
  Designer ignores selections no longer on the trait sheet.
  Fixed Load window crash (BeginChild boolean arg → ImGui "Missing End()" error).
  Load window: per-row Delete (click twice), popups guarded against errors.
- 1.21 — Traits tab: Save / Load / Apply set-ups (BLUSets-style). "Set points: X / Y - Z Left" on one line.
- 1.20 — baseline when this code map was created.
