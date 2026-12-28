# Fashion House — Phase 0 Findings (Code & Mod Audit)

> **Date:** 27 Dec 2026  
> **Game directory:** `C:\Program Files (x86)\Steam\steamapps\common\Cyberpunk 2077`

---

## 1. EquipmentEx & NPC Slot Registration (Verified)

- **Installed version:** EquipmentEx `1.3.3` (`r6\scripts\EquipmentEx\EquipmentEx.reds`).
- **Scope confirmed:** EquipmentEx manages **V’s** outfits only, but exposes:
  - `EquipmentEx.OutfitConfig.OutfitSlots()` — returns the full list of ~45+ `ExtraSlotConfig` slot IDs.
  - `OutfitSystem.GetItemSlot(recordID: TweakDBID) -> TweakDBID` (and `GetItemSlot(itemID: ItemID)`) — resolves the exact default EquipmentEx slot for any vanilla or modded clothing item. This directly powers our **"auto-slot by default + optional Change Slot override"** UX.
- **NPC slot registration (`EquipmentEx_NPCs.reds` in NPC Outfit Manager):**
  - Uses `ScriptableTweak.OnApply()` to iterate all `Character_Record` records that already have `AttachmentSlots.Chest` (humanoids).
  - Appends each `outfitSlot.slotID` **only if `!ArrayContains(characterSlots, outfitSlot.slotID)`**, then commits via `TweakDBManager.StartBatch()`.
  - **Takeaway:** Fashion House can ship its own idempotent `ScriptableTweak` with the exact same `!ArrayContains` guard—zero clash if NPC Outfit Manager is installed, and standalone if it is removed.

---

## 2. Hiding Baked-In NPC Clothes & Equipping Items (Verified in Code)

From `bin\x64\plugins\cyber_engine_tweaks\mods\NPC Outfit Manager\init.lua`:

### A. Exposing an Underlying Body (2-tier strategy)
1. **Tier 1 — Native "naked/body" appearance swap (cleanest when available):**
   - Read `TweakDBInterface.GetCharacterRecord(recordID).EntityTemplatePath()`, load the template via `Game.GetResourceDepot():LoadResource(path)`, and inspect `template.appearances` for naked/underwear/body appearances (`naked`, `nude`, `underwear`, `no_clothes`, `body`, `stripper`).
   - Switch via `target:PrefetchAppearanceChange(cname)` + `target:ScheduleAppearanceChange(cname)`.
2. **Tier 2 — Native mesh hiding + optional base body mesh (for NPCs with no naked appearance):**
   - Inspect `target:GetComponents()` (filtering `Mesh` / `SkinnedCloth`) and hide baked-in clothing components with `comp:Toggle(false)` + `comp:TemporaryHide(true)` (grouped by standard CP2077 prefixes: `t0_/t1_/t2_` torso, `l0_/l1_/l2_/p0_/p1_` legs, `s0_/s1_/f0_/f1_` feet, `g0_/g1_/g2_` hands, `a0_/a1_` arms, `hh_` hair).
   - If hiding baked-in clothes leaves missing skin geometry underneath, apply a base body mesh before equipping clothes.
   - **Action for our fixed adult roster:** In our Phase 0 in-game spike, we should check which characters on our roster already have a clean naked/underwear appearance vs. which need mesh-hiding / body-mesh fallback.

### B. Equipping into EquipmentEx Slots & Critical Engine Timing
- **Equip call:**
  ```
  ts:RemoveItemFromSlot(target, slotTDBID)
  ts:GiveItem(target, itemID, 1)
  ts:AddItemToSlot(target, slotTDBID, itemID)
  ```
- **Critical timing requirement:** Clearing slots and equipping new items on the **same frame** fails silently (clothes do not appear). Proven staged pipeline:
  1. **Appearance change first:** `PrefetchAppearanceChange` + `ScheduleAppearanceChange`, then wait until `GetCurrentAppearanceName() == desiredApp` AND the entity’s mesh component list stabilizes (~0.3–0.6 s).
  2. **Clear existing slots:** `RemoveItemFromSlot` across slots, then wait ~0.3 s.
  3. **Equip items:** `GiveItem` + `AddItemToSlot`, wait ~0.3 s, then run a **settle pass** re-equipping any slot where `GetItemInSlot` is still empty (staggered ~50 ms per slot).
  4. **Apply native mesh hides last** (after slots settle).
- **Cancellation token:** Track a monotonically increasing token per entity so a newer apply cleanly cancels any in-flight delayed callbacks.

---

## 3. World-Wide Persistence Pattern (Verified in Code)

- **Lifecycle hooks:** Hook `NPCPuppet.OnGameAttached` and `NPCPuppet.OnGameDetached` (can be done directly in Redscript via `@wrapMethod(NPCPuppet)`).
- **Apply once per spawn:** Track applied entities by `entityID.hash`, apply the resolved `Default / Day / Night` outfit once on attach, and clear the entry on `OnGameDetached`.
- **Keying:** Key saved wardrobes by clean **Character Record ID** (e.g., `Character.Panam`), never by spawned entity hash. Also note **NightCityAllies (`NCA.`)** spawns copies with an `NCA.` prefix on the record ID—easy to handle if desired.
- **Native file storage:** **`RedFileSystem v0.17.0`** is already installed (`r6\scripts\RedFileSystem\RedFileSystem.reds` + `red4ext\plugins\RedFileSystem`), so Redscript can read/write global Lookbook files directly (`FileSystem.GetStorage("FashionHouse")`) without needing a CET bridge. *(Note: `RedData` is not currently installed, so we can either use simple structured serialization in Redscript or optionally add `RedData` for native JSON.)*

---

## 4. Virtual Atelier Brand Grouping (Verified in Code)

- **Installed:** `r6\scripts\virtual-atelier-full\core\systems\VirtualAtelierStoresSystem.reds`.
- **Direct Redscript API:**
  - `VirtualAtelierStoresManager.GetInstance(gi).GetStores()` returns `array<ref<VirtualShop>>`.
  - Each `VirtualShop` exposes `storeID: CName`, `storeName: String`, `items: array<String>`, `atlasResource: ResRef`, and `texturePart: CName`.
  - Wrap with `@if(ModuleExists("VirtualAtelier.Systems"))` so Virtual Atelier remains completely optional.
- **Filtering out weapons / non-clothing:** Validate each `store.items[i]` with `TweakDBInterface.GetClothingRecord(TDBID.Create(itemStr))` — anything returning `null` (weapons, cyberware, consumables, junk) is automatically excluded.

---

## 5. Installed Appearance-Changing Mods Audit

Notable appearance-affecting mods found in the current install:

| Mod | Hook / Mechanism | Conflict Risk with Fashion House |
|---|---|---|
| **NPC Outfit Manager 2.5** | `OnGameAttached`/`OnGameDetached` + radar timer + `ScheduleAppearanceChange` + `AddItemToSlot` | **High** if the same NPC has Auto Outfit enabled in both mods. |
| **CET_NPC_Body_Tweaks** | `ObserveBefore("Entity", "ScheduleAppearanceChange")` + `ObserveAfter("ScriptedPuppet", "OnGameAttached")` + `AIHumanComponent.OnAttach` | **High** — intercepts `ScheduleAppearanceChange` directly! Must test in-game with our persistence spike. |
| **SB13_PanamWardrobe / SB13_JudyWardrobe** | `ScheduleAppearanceChange` + `OnGameAttached` (Panam/Judy wardrobe scripts) | **High** for Panam/Judy if both mods manage them simultaneously. |
| **AppearanceMenuMod (AMM)** | Saved NPC appearances via `ScheduleAppearanceChange` on spawn | **Medium** if an NPC has a saved AMM appearance override. |
| **BeMyGirlfriend** | Companion/appearance management | **Medium** — test alongside styled companions. |
| **CloudsNudePatch / DedraLucyClothesFix / Gift Mods / BodyLab / V_Mannequin** | Targeted NPC/scene tweaks or body/mannequin tools | **Low–Medium** (character- or scene-specific). |

### Recommended Precedence Policy
- **Fashion House only touches characters that have an active Fashion House wardrobe assigned.** Unassigned characters are left completely untouched for other mods.
- For characters **assigned** in Fashion House, apply Fashion House’s staged pipeline slightly after attach (and verify during the Phase 0 spike whether `CET_NPC_Body_Tweaks`’s `ObserveBefore("Entity", "ScheduleAppearanceChange")` blocks or overrides our appearance swap).

---

## 6. Remaining Phase 0 In-Game Spikes (Next)

1. **Spike A — Undressing, Equipping & Persistence Test (1 named NPC):**
   - Pick 1 adult character (e.g., Judy or Panam) and run a minimal Redscript/CET test that:
     1. Switches to their clean body/naked appearance (or hides baked-in clothes).
     2. Equips 2–3 modded EquipmentEx items (e.g., top, bottoms, accessory) using the staged timing pipeline.
     3. Leaves the area / fast-travels away, reloads a save, and returns to verify the outfit automatically re-applies cleanly and isn't overwritten by `CET_NPC_Body_Tweaks` / `SB13_*`.
2. **Spike B — In-Game Storefront Collision Check:**
   - Visit `x -2337.35, y 14.90, z 12.85` in-game (using FreeFly/noclip) to verify invisible walls, doors, and playable bounds inside the `15 m × 4 m × ~14 m` space.
