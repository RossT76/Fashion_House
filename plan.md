# Fashion House — Master Build Plan

> **Shared GitHub repo:** `https://github.com/RossT76/Fashion_House`  
> **Working folder:** `N:\Mods\Cyberpunk 2077\Fashion House`  
> **Working Blender file:** `N:\Mods\Cyberpunk 2077\Fashion House\blender\ClothingStore.blend`  
> **Build log & test notes:** `clothing-store.md`  
> **Phase 0 technical audit:** `phase0-findings.md`  
> **Last updated:** 28 Dec 2026 (room rules aligned to v0.8.5)

---

## 1. Vision & Current Baseline

- **Identity:** A private **Personal Stylist’s office & fitting studio** in **Downtown, City Center** (`x -2337.35, y 14.90, z 12.85`, the wide recessed storefront on the raised walkway).
- **Aesthetic:** High-fashion neo-kitsch (marble, dark wood/lacquer, gold/chrome trim, warm spotlighting, 4 street-facing display mannequins, fitting stage, client lounge, stylist desk).
- **Purpose:** Not a normal shop for V. Come to the studio to design outfits from **all base-game and modded clothing (30,025+ items)** on **Window Mannequins**, **V**, **Blank Models**, and **Named Adult NPCs** (via safe preview copies), save reusable **Lookbooks**, and assign context-aware wardrobes that named NPCs wear **across all of Night City**.

### What Already Works (v0.8.4 Baseline)
- **Studio room & entrance:** Working glass hinged entrance door (`single_door_hinged.ent`, `doors_single_glass`), solid floor/wall/ceiling collision, EP1 occluders removed, East back wall trimmed to `X = -2323.0` to clear the alley weapon vending kiosk, and Clothing map/minimap marker.
- **Window mannequins:** 4 solid custom mannequins (`Character.FashionHouse_Mannequin_Female` / `Male`, finishes `white / black / chrome / gold`) spawning upright in the cleared Downtown display window.
- **Catalog & EquipmentEx foundation:** Dynamic indexing of 30,025 `gamedataClothing_Record` items, optional Virtual Atelier brand grouping (non-clothing filtered out), idempotent EquipmentEx NPC slot registration, and `RedFileSystem` persistence (`mannequins.txt`, `lookbooks.txt`, `favorites.txt`).
- **Console interaction & prototype UI:** 4 Display Control Consoles inside the studio with native `[F]` prompts opening the v0.8 prototype Stylist Menu (no hotkey).

---

## 2. Division of Labor & Hard Constraints

To avoid overwriting each other’s work across sessions:

| Owner | Scope | Primary Files |
|---|---|---|
| **Claude** | **Office / Studio Interior & 3D Assets** — Blender layout, lighting, furniture, collision, world archive, and mannequin mesh/rig assets (e.g., heel/flat feet). | `blender\ClothingStore.blend`, `worldbuilder\FashionHouse_v1.json`, `build_archive.py`, `archive_build\*`, `mannequins\*` |
| **Claude** (was Gemini until 29 Dec) | **Clothing Designer UI & Styling Systems** — Console look-at trigger, On-Screen 3D Preview Designer UI, catalog icons/filters, mannequin poses & dressing, Lookbooks, and Named NPC persistence. | `scripts\FashionHouse\*`, `cet\FashionHouseMarker\*` |

### Hard Technical Rules (Everyone)
1. **EP1 sectors first:** Always take `expectedNodes` and deletion indices from `archive\pc\ep1\ep1_1_nightcity.archive` (never `basegame_3_nightcity.archive` when EP1 contains the sector).
2. **Room boundary (changed in 0.8.5):** Keep the notch `x -2324.92 to -2321.92, y 10.82 to 16.82` empty for the back-street shop. The full outline is in the 0.8.5 section of `clothing-store.md`.
3. **No hotkeys for consoles:** All console styling triggers through in-world `[F]` interaction at the 4 Display Control Consoles.
4. **Compile before packaging:** Run `N:\Mods\Tools\redscript\Check-Redscript.bat` (0 errors) before building any Vortex-ready `.zip` in `release\`.
5. **VRAM & stability budget (< 12 GB):** Never preload all catalog textures or spawn excess models at once. Lazy-load clothing preview icons for visible rows/pages only and cap texture/model memory.
6. **Resilient saves:** Store stable TweakDB item names/IDs (never list indices) and gracefully skip missing items from uninstalled mods.

---

## 3. Core Architecture: Unified Clothing Designer UI

### Key Design Decision: On-Screen 3D Preview → Push to Live Model
Instead of styling the live window mannequins from behind through the glass:
1. Walk up to a **Display Control Console (1–4)**, **look at it**, and press **`[F]`**.
2. The **Clothing Designer UI** opens with an **interactive on-screen 3D preview model** (360° mouse-drag rotation and zoom) loaded with that mannequin’s current rig, finish, pose, and outfit.
3. Browse 30,000+ items with **preview icons**, search, Virtual Atelier brand filters, 7 clothing categories, Favourites, and optional EquipmentEx slot overrides — seeing every change cleanly on the on-screen model with zero world flicker or bad lighting.
4. Click **Apply** to push the finished outfit, rig, finish, and pose to the live Window Mannequin (and save to disk), **Save Lookbook** to store the outfit for reuse, or **Cancel** to discard drafts and leave the window untouched.
5. **One UI for everything:** The same Clothing Designer UI will later serve **V**, **Blank Models**, and **Named NPCs** (from the Stylist Desk / Fitting Stage) without rebuilding the interface.

---

## 4. Build Milestones (UI & Styling Focus)

### Milestone 1 — Console Look-At Trigger & On-Screen Preview Spike *(Next)*
Prove the preview mechanism and tighten console interaction before rebuilding the full UI:
- [ ] **Console look-at trigger:** Update `FashionHouse_Consoles.reds` so the `[F] Style Window Mannequin 1–4` prompt only appears when V is within range **and** looking toward that console (view-cone / dot-product check, picking the best-aimed console).
- [ ] **On-screen 3D preview spike:** Validate the cleanest way to render an interactive, rotatable, zoomable 3D mannequin preview inside the UI (testing Cyberpunk’s native `inkPuppetPreview` / `GarmentPreview` with `FashionHouse_Mannequin_Female` / `Male` + EquipmentEx slots, vs. a dedicated preview puppet/camera). Confirm rig swap (Fem/Masc), finish swap (`white/black/chrome/gold`), and modded EquipmentEx garments all render accurately.
- **Done when:** Looking at Console 1–4 shows its `[F]` prompt (turning away hides it), and pressing `[F]` opens a working prototype screen where a mannequin can be spun 360° and dressed with a test outfit, then pushed to the live window mannequin on Apply.

### Milestone 2 — Clothing Designer UI (Core Screen & Icons)
Build the full neo-kitsch Clothing Designer screen around the validated preview:
- [ ] **Layout:** Wardrobe / Virtual Atelier-inspired screen — large interactive 3D preview on the left/center (drag to rotate, scroll to zoom), neo-kitsch obsidian-and-gold catalog panel on the right.
- [ ] **Clothing preview icons:** Display native `inkImage` item preview icons (`UIIcon` atlas/part from `gamedataClothing_Record`) in the catalog list/grid, **lazy-loaded per visible page** with safe fallback when a modded item has no icon.
- [ ] **Navigation & layering:** Instant search, Virtual Atelier brand filter (weapons/non-clothing excluded, `Uncategorized / Modded` fallback), 7 category tabs (`Head`, `Neck`, `Upper`, `Lower`, `Hands`, `Feet`, `Full`) + `Favourites`, auto-equip to default EquipmentEx slot + **Change Slot** override picker, and active-outfit strip (click to unequip individual pieces).
- [ ] **Draft / Apply / Lookbook workflow:** Explicit **Apply to Mannequin**, **Cancel / Revert**, **Strip All**, and **Save / Load Lookbook** (with rig tagging: Fem/Masc).
- **Done when:** You can comfortably browse 30k+ items with icons at smooth FPS, dress a mannequin on-screen, save a Lookbook, and push the completed outfit cleanly to Window Mannequins 1–4.

### Milestone 3 — Mannequin Polish (Real Poses & Heel/Flat Feet)
Upgrade the mannequins from static yaw rotations to full fashion display models:
- [ ] **Real standing poses:** Replace yaw-only rotation with a curated list of real standing/fashion poses (idle/workspot/photomode pose animations that hold cleanly while frozen, plus optional facing angle).
- [ ] **Heel vs. flat-shoe foot support:** Coordinate with Claude’s `FashionHouse_Mannequins.archive` so mannequins support switching foot geometry/stance between flat shoes and high heels (either automatic based on equipped footwear tags/records or an explicit UI toggle, with height offset so feet sit flush on the window platform).
- **Done when:** Each window mannequin can hold distinct fashion poses and wear both flat shoes and heels cleanly without floating or clipping.

### Milestone 4 — V, Blank Models & Named NPC Styling + World-Wide Persistence
Expand the same Clothing Designer UI to the core Personal Stylist experience:
- [ ] **Risk spike (baked-in NPC clothes):** Validate hiding a named NPC’s default baked-in outfit and exposing a clean body mesh underneath before equipping EquipmentEx items, plus confirming outfit survival across fast travel and save/reload.
- [ ] **Mod-precedence rule:** Enforce a clean yield/override rule with installed appearance mods (*NPC Outfit Manager*, *Be My Girlfriend*, `CET_NPC_Body_Tweaks`, etc.) so mods never fight on entity spawn.
- [ ] **Client roster & preview:** Curated fixed adult NPC roster + V + Blank Fem/Masc models, accessible from the Stylist Desk / Fitting Stage using the same Clothing Designer UI (never teleporting the real quest NPC).
- [ ] **Split storage:** Global external Lookbooks (reusable across saves and assignable to any mannequin or compatible client) + per-save character wardrobe assignments keyed by character ID.
- [ ] **v1 Context slots:** **Default**, **Day** (06:00–20:00), and **Night** (20:00–06:00) switching **out-of-sight / on-spawn only**, plus **Quest / Scene Lock** (respects forced quest appearances by default, with optional per-NPC override).
- **Done when:** An outfit designed in the studio sticks on a named NPC across Night City, switches cleanly between Day and Night out of sight, and survives save/reload without breaking quests.

### Milestone 5 — Testing, VRAM Profiling & v1.0 Release
- [ ] Stress test fast travel, time skips (Day ↔ Night), save/reload, and active quest scenes across the roster.
- [ ] Verify conflict handling with *NPC Outfit Manager* and *Be My Girlfriend*.
- [ ] Profile VRAM and icon/model caching (confirm safe headroom under 12 GB and zero model-overload crashes).
- [ ] Package final Vortex-ready archive with clear dependency and install/uninstall notes.

### Post-v1 Expansion
- [ ] **Resident Personal Stylist NPC** at the studio desk.
- [ ] **Combat** and **Intimate / Hangout** context slots (plus optional live-swap toggle).
- [ ] Extra quality-of-life features (colourway grouping, custom manual outfit slots, camera presets).
