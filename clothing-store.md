# Clothing store (started 27 Dec 2026)

- **Mod folder:** save everything for this mod in `N:\Mods\Cyberpunk 2077\Fashion House` (user, 27 Dec). A copy of these notes goes there as `clothing-store.md`
- **Shared working location (user, 28 Dec):** `https://github.com/RossT76/Fashion_House`, branch `main`. The mod folder above is its copy on the PC. Claude is connected to the repo and pushes its own changes, including the Blender file. Everyone: run `git status` and `git pull` before starting, commit and push when done, and never overwrite the other's unpushed work. **Version numbers:** claim the next one in `VERSIONS.md` and push before starting work; never replace a released zip. Release zips are in the repo from 0.9.4 on. `backups` is not (`.gitignore`)
- **Zip names start with `RT-` (user, 29 Dec):** `RT-FashionHouse_v0.9.33.zip` and so on, so all the user's own mods sit together in Vortex. The older zips in `release` were renamed too, contents unchanged; notes written before then use the names without `RT-`
- **Working Blender file:** `N:\Mods\Cyberpunk 2077\Fashion House\blender\ClothingStore.blend` (copied 27 Dec; the original below is kept as a backup)
- **Spot:** x -2337.35, y 14.90, z 12.85 (Downtown, City Center)
- **Snapshot:** `N:\Mods\Cyberpunk 2077\CP77BlenderWorldBuilder\snapshots\ClothingStore\ClothingStore.blend`, built 27 Dec, 35 m around and 18 m up and down
- **Captured:** 1,003 objects, 226 models. 2 glowing-plane models did not convert (33 placements, `base\fx\meshes\primitives\plane_emissive_*.w2mesh`). Checked from the manifest only; not yet compared with the game
- **Map files:** every captured object is in outdoor sectors, mainly `exterior_-37_0_0_0` and `exterior_-37_-1_0_0`; none came from indoor sectors
- **Not in the snapshot:** lights, decals, NPCs, entity objects (some doors and devices), and anything installed mods add or remove
- **Script change:** `snapshot.py` now also scans indoor sectors (32 m base cell). Original: `snapshot.py.bak-2026-12-27`

## Command used
`python "N:\Mods\Cyberpunk 2077\CP77BlenderWorldBuilder\snapshot.py" --name ClothingStore --center -2337.35 14.90 12.85 --radius 35 --z-radius 18 --lods 0 1 2 --build-blend`

## Concept (user, 27 Dec)
- Not a normal shop for V: go to the store, pick an NPC or a "blank" model, and create outfits for them
- Shop front chosen from the Blender view: the wide recessed front on the raised walkway
- Must include clothing from the installed clothing mods, not only base-game clothes

## Mod clothing (checked in files 27 Dec, not tested)
- 595 files in `r6\tweaks` define clothing on the game's generic clothing types: 5,411 definitions, and many files are templates that make several colours each, so the real item count is higher
- The game's clothing records can be listed in script (`gamedataClothing_Record`), so the menu can find mod items without a hand-made list. It needs search, categories and favourites
- 124 script files mention Virtual Atelier stores; their item lists could supply brand groupings

## How outfits could work (read in code, not tested)
- NPC Outfit Manager 2.5 (installed, menu key not set on 27 Dec) equips V's clothing items on the NPC you look at, saves looks and has an optional paid mode. It offers no functions for other mods to call, so the store needs its own menu using the same game functions
- Its `EquipmentEx_NPCs.reds` adds the EquipmentEx outfit slots to human NPCs

## Build notes (Gemini builds, checked by Claude 27 Dec)
- Removal files (`.xl`) must give `expectedNodes` for each sector, or ArchiveXL rejects them. `generate_xl_deletions` in `blender_bridge.py` leaves it out. For `exterior_-37_0_0_0` it is 568
- World Builder layouts are not loaded by the game on their own: they must be exported to an archive
- 0.4: scripts did not compile. 0.5: scripts compile and all removals apply, but the door was not registered as a device
- 0.5.1 (built 23:02) adds the door registration: a `nodeRef`, `custom_devices.devices` and a `resource: patch:` entry, as in BREW. Files checked; not yet tested in game
- 0.5.2 (built 23:15) gives the door World Builder's default node flags and uses Lizzy Wizzy's chrome body for the window mannequins. Files checked; not yet tested in game
- 0.5.2 risk: `HideHeadForDummy` runs after the clothes go on and hides any part whose name contains `t1_`, `t2_`, `l1_`, `s1_` or `i1_`, so it may hide the chosen clothes too. Fix: record the body's own parts before dressing and hide only those
- No build so far removes any invisible collision, so the doorway may still be blocked

## 0.5.2 in-game test (27 Dec, 23:22 screenshot, measured by Claude)
- Works: tank gone, 4 chrome mannequins spawn, new hinged door spawns and is seen standing open
- The shopfront model has a real doorway: y 14.11 to 15.61, floor z 12.83, top z 15.33, wall x -2337.0 to -2336.42. No wall needs cutting
- New door is in the wrong place: frame spans about y 14.88 to 16.57 with its front at x -2337.3. Estimated fix: move it by x +0.85, y -0.86, to about x -2335.4, y 13.25 (from the screenshot, so expect a small adjustment)
- A door panel still fills the doorway at about x -2336.5, y 14.17 to 15.55. It is not part of the shopfront model. Suspect: a low-detail stand-in for the deleted decorative door (`worldEntityProxyMeshNode` or `worldCookedGenericProxyMeshNode`; BREW had to delete both types), not confirmed
- Mannequins: bent over, and their legs end about 0.3 m above the window floor (floor z 13.42). Likely frozen mid-animation, with the feet hidden. 0.5.3 (built 23:19) fixes the clothes-hiding fault but not this

## 0.8 in-game test (28 Dec) and 0.8.3 fix
- Works: door opens and V can walk in, mannequins stand in the window (female shown), menu opens and lists 30,025 clothing items
- Fault: parts of the floor, walls and ceiling vanish. The layout has no gaps; the game hides them because invisible occluder boxes of the original building fill the room
- The game with Phantom Liberty loads map files from `archive\pc\ep1\ep1_1_nightcity.archive`, not `basegame_3_nightcity.archive`. Always take node counts and indices from the ep1 copy
- `exterior_-3_0_0_4` has 430 nodes in the ep1 copy (436 in the base copy). Occluders to delete there: 153, 148 (`worldStaticOccluderMeshNode`), 401, 416 (`worldInstancedOccluderNode`). 0.8 to 0.8.2 used the base numbers, so ArchiveXL rejected them
- `release\FashionHouse_v0.8.3.zip` (Claude) = 0.8.2 with only those numbers corrected. In game 28 Dec: the room is whole
- Black world behind the menu: the consoles stand inside the main occluder box, so the same fix probably cures it

## 0.8.4: back wall moved in (28 Dec, built by Claude, seen working in game; layout replaced by 0.8.5)
- A weapon vending kiosk is built into the back of the building, facing the alley (floor z 11.0, x -2322.80 outwards, y about 9.4 to 13.7). Its two machines came through the shop's back corner
- Back wall moved from x -2321.92 to -2323.0; last column of floor, ceiling and side walls trimmed to match, with the collision boxes; back pillars and two vases moved by the same 1.08 m
- `worldbuilder\FashionHouse_v1.json`, `build_archive.py` and `archive_build` updated to match; old copies in `backups\before_0.8.4`. `blender\ClothingStore.blend` is now synced to 0.8.4 as well (all 75 static meshes updated + 3 `529` window backdrop panels hidden)

## 0.8.5: new layout and working menu (28 Dec, built by Claude, not yet tested in game)
- 0.8.4 in game 28 Dec: back corner clean, shop visible behind the menu
- **The room is no longer a box and the "west of x -2323.0" rule is gone.** Outline (metres): showroom x -2336.92 to -2321.92, y 10.82 to 25.82, minus a notch x -2324.92 to -2321.92, y 10.82 to 16.82 left free for the back-street shop (its gate and vending kiosk). Fitting room in the empty shell to the north: y 25.82 to 31.82, with a bay out to y 34.82
- The shell was checked: the only occluders in it are ones already deleted (153, 401), and no collision reaches inside
- Front wall now has an inside surface at x -2336.36, with openings for the door and window. The display has a lowered ceiling (z 15.905) that the building's own spotlights sit in, and a marble front edge
- Kit note: `int_nkt_apartment_a_wall_*_h100/h200` show only their far (+Y) side; the 4 m walls show both. `low()` in `layout.py` turns them round
- Lights: every light sits under a visible lamp. The building's leftover display light (node 39 in `exterior_-37_0_0_0`) is deleted; it shone through a mannequin
- Consoles moved to x -2333.75, against the display. Tablets use `tablet_d_neo_kistch` with `screen_fluff_horizontal`, because a `screen_UI` screen stays black without a device behind it
- Collision added for desk, cabinets, sofas, table and consoles
- `build_archive.py` had pitch and roll swapped, so tilted pieces leaned sideways. Now Yaw(Z) * Pitch(X) * Roll(Y), same as `blender_bridge.py`
- **To change the room:** edit `layout.py`, run it, then run `build_archive.py`. Collision boxes and lights are in `build_archive.py`. Old files: `backups\before_0.8.5`. `ClothingStore.blend` matches 0.8.5
- **Script changes (Gemini: keep these):** `FashionHousePopup.UseCursor()` returns true (Codeware shows no mouse pointer without it, so nothing could be clicked). Clicks compare `GetCurrentTarget()` with the button itself. `RedFileSystem` gives a mod its folder once per game launch and revokes it on a second request, so nothing was ever saved: all scripts now use `FHStorage.Get()` in the new `FashionHouse_Storage.reds`. After equipping, a second pass refits an item that did not attach
- Checked with a redscript 0.5.31 compiler against the game's scripts plus the mods these scripts use: no errors in Fashion House files. Not a full check with every installed mod

## 0.9.0: Clothing Designer UI, icons, turntable & console look-at (28 Dec, built by Gemini, not yet tested in game)
- Built on top of Claude's 0.8.5 room archive, removals, and script fixes (`UseCursor`, `GetCurrentTarget`, `FHStorage.Get`, `GetPanelPosition` at `x -2333.75`)
- **Console look-at trigger (`FashionHouse_Consoles.reds`):** `[F]` prompt now requires both proximity (`<= 1.85 m`) and aiming toward the console tablet (dot product `> 0.65`), picking the best-aimed console
- **Draft preview + 360° turntable (`FashionHouse_Mannequins.reds` + `FashionHouse_UI.reds`):** Opening a console starts a draft session, turns that mannequin to face V inside the studio (`-90°`), and adds a bottom-left turntable bar (`< -45`, `FRONT`, `SIDE L`, `BACK`, `SIDE R`, `+45 >`). Changes stay in draft until you click **APPLY TO WINDOW** (saves & turns back to street-facing pose); **CANCEL** or `ESC` reverts to the pre-edit backup
- **Lazy-loaded clothing preview icons (`FashionHouse_UI.reds`):** 8-per-page neo-kitsch rows with `46x46` `inkImage` thumbnails resolved lazily via `IconPath -> IconsNameResolver -> itemRec.Icon()` (zero preload/VRAM spike, `FH` fallback if unmapped)
- Compiled cleanly via `scc_lib.dll` against game bundle + EquipmentEx + Virtual Atelier + Codeware + ArchiveXL + TweakXL + RedFileSystem (0 errors, 0 warnings); packaged in `release\FashionHouse_v0.9.0.zip`

## 0.9.1: Full-screen 4K UI, auto-framed front preview & unfreeze fix (28 Dec, built by Gemini)
- **Full-screen 3840×2160 layout (`FashionHouse_UI.reds`):** Cyberpunk's InkUI virtual canvas is `3840×2160` (which is why the `980px` panel sat in the corner). Now uses the full screen: Left half (`1720×2040`) = gold-framed live 3D model stage with header & turntable bar; Right half (`1960×2040`) = spacious 4K-scaled neo-kitsch catalog (9 rows/page, `36pt` text)
- **Fixed overflowing clothing icons:** Switched `inkImage` content alignment to `Fill` with explicit `120×90` size inside `128×98` thumbnail boxes so icons scale cleanly into their frames
- **Auto-framed front preview & unfreeze fix (`FashionHouse_Mannequins.reds`):** Opening a console saves V's spot, steps V to `X = -2331.95, Y = manY + 0.85`, levels camera pitch (`ResetPitch()`), and calls `UnsetIndividualTimeDilation()` before rotating or equipping/unequipping so both the turntable spin and newly equipped clothes apply immediately on screen (then re-freezes after `0.25–0.45 s`). Closing restores V's exact position/yaw
- Compiled cleanly (0 errors, 0 warnings); packaged in `release\FashionHouse_v0.9.1.zip`

## 0.9.3: True isolated on-screen 3D preview puppet (Option A, 28 Dec, built by Gemini)
- **Live window dummies untouched:** All 4 window mannequins stay facing the street untouched while designing. V's camera no longer moves or teleports
- **New `FashionHouse_Preview.reds` (`FHPreviewSystem`):** Opens Cyberpunk's native isolated 3D studio preview (`base\gameplay\gui\widgets\notifications\garment_item_preview.inkwidget`) behind the full-screen Clothing Designer UI — clean dark studio backdrop (`bg` opacity 0.97, no street/cars/console in frame), 3D preview puppet centered in the left stage (`wrapper/preview`), stripped of V's initial clothes and loaded with the target window mannequin's draft outfit
- **Instant turntable spin & zoom:** `< -45°`, `RESET VIEW`, `+45° >` call native `WardrobeSetPreviewGameController.Rotate()`, plus `ZOOM -` / `ZOOM +`
- **True Draft -> Apply / Cancel:** All catalog clicks dress only the isolated on-screen preview puppet. Clicking **APPLY TO WINDOW** pushes the completed outfit, rig, finish, and window pose to the live window mannequin and saves; **CANCEL** / `ESC` closes the preview without ever touching the window
- Compiled cleanly (0 errors, 0 warnings); packaged in `release\FashionHouse_v0.9.3.zip`

## 0.9.10–0.9.11: Option B Fitting Room preview dummy + free camera (28 Dec, built by Gemini, built on Claude's 0.9.9)
- **Why Option A was dropped:** Cyberpunk's `garment_item_preview.inkwidget` is hardcoded to V's character puppet, and `inkEntityPreviewGameController` spawns a static `GameObject` with no clothing slots. Removed all `WardrobeSetPreviewGameController` wraps (normal wardrobe untouched) and `fh_studio_bg`
- **Free camera + separate dummy (`FashionHouse_Preview.reds`):** V is never teleported. Spawns `base\entities\cameras\simple_free_camera.ent` at `(-2329.67, 28.30, 14.00)` (yaw `0`, FOV `35`) and a separate temporary mannequin at `(-2330.92, 32.60, 13.06)` (yaw `180`, never added to `m_mannequins` or `mannequins.txt`). All 4 live window mannequins stay untouched until **APPLY TO WINDOW**
- **0.9.11 fixes from Claude's 0.9.10 review:**
  - **In-place rotation:** `< -45°`, `+45° >`, `RESET VIEW`, and `POSE` now unfreeze and `Teleport` the same dummy in place (verifying `GetWorldYaw()`, only respawning as a fallback if `Teleport` ignored yaw)
  - **Separate Stage 4 freeze:** Both `RunDummyApplyStage` and `RunApplyStage` now wait `0.35 s` in Stage 4 before freezing if Stage 3 had to retry an item
  - **Visible failure banner & guard:** Camera/dummy spawn failures set `m_errorMessage`, show a red banner in the left stage header (checked automatically after the 3.0 s timeout), and block `RIG`/`MAT`/draft buttons while `!m_active`
  - **POSE & Lookbooks:** `POSE` turns the preview dummy to its live display angle; loading a Lookbook now switches `FEM`/`MASC` to match the Lookbook's saved rig
- Compiled cleanly (0 errors, 0 warnings); `release\FashionHouse_v0.9.11.zip` pushed to GitHub

## 0.9.14: Square icons, no P1-P4 tabs, and two-tier EquipmentEx slots (28 Dec, built by Gemini, includes Claude's 0.9.15 satin chrome & 0.9.13 bathroom)
- **Square 1:1 clothing icons (`FashionHouse_UI.reds`):** Thumbnail frame changed from `128x98` (`120x90` image) to true square `98x98` (`92x92` image) so clothing icons no longer stretch horizontally
- **Removed `P1–P4` tabs:** Each console strictly controls its own window mannequin; Row 1 now spreads `RIG`, `MAT`, `POSE`, `STRIP ALL`, and `LOOKBOOKS` evenly across the panel
- **Two-tier EquipmentEx slot filters (`FashionHouse_Slots.reds` + `FashionHouse_UI.reds`):** Primary row shows `ALL`, `HEAD`, `TORSO IN`, `TORSO MID`, `TORSO OUT`, `LEGS MID`, `LEGS OUT`, `FEET`, `FAV`, and `MORE v`; clicking `MORE v` reveals 2 sub-slot rows (`MASK`, `GLASSES`, `WREATH`, `TORSO UND`, `TORSO AUX`, `LEGS IN`, `BODY UND`, `BODY MID`, `BODY OUT`, `NECK`, `EARS`, `HANDS`, `WRISTS`, `WAIST/BCK`, `OTHER`)
- **Two-tier `SLOT` override picker:** Defaults to the 16 common slots with an `ALL 45+ SLOTS v` toggle on request
- Compiled cleanly (0 errors, 0 warnings); `release\FashionHouse_v0.9.14.zip` pushed to GitHub (includes Claude's `0.9.15` `mannequins\FashionHouse_Mannequins.archive`, `0.9.13` `FashionHouse_Bathroom.reds`, and `interactions\FashionHouse.json`)

## 0.9.17: Fix clothes not appearing on mannequins (28 Dec, built by Gemini, built on Claude's 0.9.16)
- **Root cause:** `Character.FashionHouse_Mannequin_Female` / `Male` inherit from `Character.NightlifeWoman` / `NightlifeMale` (crowd records that don't include `AttachmentSlots.Chest`), so `RegisterFHOutfitSlotsToNPCs`'s `if ArrayContains(characterSlots, t"AttachmentSlots.Chest")` filter skipped both mannequins and never registered EquipmentEx `OutfitSlots.*` on them
- **Fix (`FashionHouse_Slots.reds`):** Unconditionally register all EquipmentEx `OutfitSlots.*` + base clothing `AttachmentSlots.*` on `Character.FashionHouse_Mannequin_Female` and `Character.FashionHouse_Mannequin_Male`
- **Fix (`FashionHouse_Preview.reds`):** `DraftEquipItem` now unfreezes first and schedules Stage 2 (`AddItemToSlot`) `0.05 s` later so the NPC is running at `1.0x` time when garments attach, with `FTLog` if `AddItemToSlot` ever returns `false`
- Compiled cleanly (0 errors, 0 warnings); `release\FashionHouse_v0.9.17.zip` pushed to GitHub

## 0.9.19: mannequin gender tags put back (28 Dec, built by Claude on Gemini's 0.9.18, not yet tested in game)
- In game with 0.9.17: menu shows 5 equipped, dummy bare. The 22:31 session's gamelog has no "AddItemToSlot failed" line, so the slots probably accept the items and the garments are not drawn
- **Likely cause (not proven):** `make_game_files.py` emptied `visualTags` on every mannequin appearance. Base-game nightlife people carry `Male` or `Female` (65 of 65 men, 78 of 79 women) and `Average`. Garments pick a male or female version, so with no gender tag the game may find no version to draw
- **Fix:** all 8 appearances now have `Male`/`Female` + `Average`. Only the two `.app` files changed; the other 10 files are byte-identical. The `.ent` matches the stock one apart from its appearance list and default
- **Log lines** (CET `gamelog.log`): Stage2 now shows `gender=`, Stage3 shows `garment=` (the garment's appearance name)
- **In game 29 Dec 09:33 (from gamelog): did NOT fix it.** T-shirt, scarf, trousers and shoes all base-game: `gender=None slots=87 gave=true add=true`, then 0.3 s later `attached=false`. So the game accepts the item but the garment never arrives; nothing is there to draw
- Untested suspects: (1) Stage3 calls `RemoveItemFromSlot` after only 0.3 s, which may cancel a garment that is still loading, then the model is frozen 0.35 s later. Try: add once, never remove, stay unfrozen, poll `IsSlotSpawningItem` and `GetItemInSlot` for up to 10 s and log both. (2) The slots are on the record but maybe not on the live model: log `CanPlaceItemInSlot`, or call `InitializeSlots(npc, slots)` first, as the game's turrets do. (3) `gender=None`: compare with a normal NPC before relying on it
- If still bare: read those lines first. `attached=true` with an empty gender or garment name means the version choice still fails; `attached=false` means the item never arrived
- Every build must use the current `mannequins\FashionHouse_Mannequins.archive` (new file since 0.9.28, see there)

## 0.9.20: bathroom door trim, brown clothes rails (29 Dec, built by Claude on 0.9.19, not yet tested in game)
- **Bathroom door (user's screenshot, 29 Dec):** the wood panel's hole is 1.6 m wide with rounded top corners; the door's casing is 1.5 m and square, so there was a 5 cm gap each side. All the `single_door.ent` styles that fit this wall share that casing, except the glass ones, so a different style would not help. The door's own outer frame is in its file but does not show in game
- **Fix:** `int_nkt_apartment_a_frame_door_single_aa.mesh`, the kit's own trim for this panel, on both sides (`Bath_Door_Trim_Out`, `_In`). Opening 1.5 m with rounded corners, outside 1.65 m, stands 2 cm out from the wall. Real colour not seen yet
- **Clothes rails:** the game's stand has one colour, so ours is a copy: `fashion_house\props\fh_clothes_rail.mesh` with its own `.mlsetup`. Frame and feet dark brown and no longer metal; wooden shelf unchanged. Made by `props_rail.py`, kept in `archive_build\props`; `pack.py` adds that folder to the archive
- **Building without `pack.py` leaves the rails out.** To change the colour: `colorScale` in `props_rail.py`
- Checked: packed and read back (257 nodes: two trims added, three rails changed, nothing else), door rendered outside the game

## 0.9.21: clothes not attaching, second try (29 Dec, built by Claude on 0.9.20, not yet tested in game)
- **Checked in the game's own files (REDmod tweaks, unpacked `.ent` files):**
  - `Character` records have no `gender` field, so `gender: Gender.Female` would do nothing. Gender is in a `genders` list (`GenderEntity`: `initial`, `gender`, `entity`). The game's NPC copies of V (`Character.q110_tpp_female_v` / `_male_v`) use it. Judy has none, so `gender=None` may be normal for NPCs
  - The mannequin `.ent` is not missing anything: `AttachmentSlots`, `Item_Attachment_Slot` (44 slots) and `Inventory` are there as in `judy.ent` and `player_wa_tpp.ent`. No new `.ent` needed
  - `isCrowd: true` is confirmed on the parent records. Nothing found that says crowds refuse clothes, but it is switched off anyway, as the game does for `Character.HobotownHomelessWoman`
- **Changed:** `genders`, `isCrowd: false`, `priority: Regular`, `items: []` on both records. Preview and window dressing no longer remove and re-add after 0.3 s; the model stays unfrozen until every garment arrives, for up to 10 s, then freezes
- **Log:** Stage2 adds `vGender` (V, for comparison), `crowd`, `can` (`CanPlaceItemInSlot`), `loading` (`IsSlotSpawningItem`). Stage3 adds `try` and `loading`
- **Reading it:** `loading=true` then `attached=true` = the old retry was probably cancelling it. `loading=false attached=false` from the start = the game drops the item; next step is the same test on a stock NPC. `attached=true` but bare = look at `garment=`
- Several changes went in together, so a success will not show which one did it
- Compiled with redscript 0.5.31 (patched to read the current script bundle, which has one more header table) against the game's scripts plus EquipmentEx, Virtual Atelier, Codeware, ArchiveXL, TweakXL and RedFileSystem: no errors in Fashion House files

## 0.9.22: hats, desk chair, sofas (29 Dec, built by Claude on 0.9.21, not yet tested in game)
- **0.9.21 in game (user, 29 Dec 10:57): clothes work** on the designer's model and the window mannequin: jacket, T-shirt, trousers, shoes. Shower, toilet flush and mirror work. Rails are brown. Do not go back to removing and re-adding garments, or to the crowd records
- **Hats did not show:** the log says `attached=true` for every one, so they were on but hidden. Head and face items pick their version by gender and camera. The first-person version hides the hat completely (`chunkMask` 0); the third-person one shows it. Mannequins probably get the first-person one (not proven)
- **Fix:** `FHSlotHelper.ShowHeadgear` in `FashionHouse_Slots.reds`, called in the preview and the window once everything has arrived. It switches items with `UseHeadgearGarmentAggregator` to the `&TPP` name, with `&Bald` where the item has a hair version. ArchiveXL dynamic items (`!` in the name) are left alone
- **Log:** `Headgear item= current= wanted=`. If hats still do not show and `current` already says TPP, the camera idea is wrong; look at the headgear aggregator next
- **Desk chair:** V stood up onto the desk. Chair moved back 0.4 m to x -2325.55 and turned 50 degrees away from the desk (layout yaw 40), with its collision. How far V steps when standing up is estimated at 0.6 to 0.9 m
- **Sofas:** sit action on both showroom sofas (one seat each) and the fitting room sofa (left and right; not the middle, where V would stand up onto the table). Same action type as the desk chair. Rule: action yaw = layout yaw minus 180

## 0.9.23: icons, modded headgear, desk computer (29 Dec, built by Claude on 0.9.22, not yet tested in game)
- **0.9.22 in game (user, 29 Dec 11:33): hats work.** Mannequins get the first-person version of head and face items, so they have to be switched to the third-person one
- **Icons stretched:** icons in one picture sheet have different shapes (trousers are about 0.4 as wide as tall), and the menu forced each into a square. `FHIconFitter` in `FashionHouse_UI.reds` reads the icon's shape from its sheet and fits it inside the thumbnail. It checks every 0.1 s while sheets load, up to 5 s. For icons given only as a fraction of the sheet, it also uses the sheet's size; if that is unknown it assumes a square sheet
- **Ear items not showing:** the log says the headset (`scorpion_opscore_headset_void`) attached. It is an ArchiveXL dynamic item with only a `&camera=tpp` version. `ShowHeadgear` now adds `+camera=tpp` to dynamic names. ArchiveXL 1.29 hashes such overrides with the wrong length, so a padded copy (`+camera=tppxxxxxx`) goes first; keep both. Dynamic items that name their variant in the `.app` file (`name!variant`) may not match
- **Desk** moved 0.45 m towards the front of the shop (`DX` in `layout.py`), with its lamps, lights and collision. Chair stays, now turned only 20 degrees
- **Computer:** `ep1\gameplay\devices\masters\computers\computer_oa.ent`, appearance `computer_ep1_oa_neokitsch_21x9`, `ComputerControllerPS`, node ref `$/fashion_house/desk_computer`. **Needs Phantom Liberty.** Its screen faces its own -X; origin 0.4 m above its foot. No files or messages on it yet. Keyboard is decoration (`keyboard_a`, `kitsch`)
- Checked: packed and read back (259 nodes, 5 devices), scripts compile with no new kinds of error, rendered outside the game

## 0.9.24: standard computer, darker rails, tap prompt (29 Dec, built by Claude on 0.9.23, not yet tested in game)
- **0.9.23 in game (user, 29 Dec 12:04):** bathroom door trim fits, no gap. Shop door and window edge look right. The computer showed Orbital Air's baggage retrieval
- **Computer:** now `base\gameplay\devices\masters\computers\computer_1.ent`, appearance `computer_computer_4`: the same neo-kitsch monitor with the standard screen (`computer_21_9.inkwidget`, `ComputerUIPresets.DefaultPreset`). No longer needs Phantom Liberty. Origin is at its foot. Lesson: check a device's `WorldWidgetComponent` and `stylePreset`, not only its class
- **Rails:** `colorScale` `7835cc_69039f` (0.10, 0.06, 0.02), about half as bright and less red
- **Tap prompt was hidden by the mirror's.** Mirror prompt now needs V to look within 25 degrees (was 50) of a point higher on the mirror (z 14.75). Look down for the tap

## 0.9.25: models set back on the floor (29 Dec, built by Claude on 0.9.24, not yet tested in game)
- **0.9.23 in game (user, 29 Dec 12:08):** clothes work on the male model. He floated above the window floor after Apply
- **Likely cause (not proven):** `SpawnMannequin` deletes the old model and creates the new one in the same place in the same frame, so the game may push the new one up, and it is then frozen there
- **Fix:** window and preview models are teleported to their exact spot after dressing, 0.2 s before freezing (stage 4), then frozen in stage 5
- **Log:** `Floor <which> before/after: z= wanted= off=`. If `before` already equals `wanted` and he still floats, the cause is the male model or pose, not the position

## 0.9.26: ceiling light by the bathroom (29 Dec, built by Claude on 0.9.25, not yet tested in game)
- `Panel_F3` was 3 m long in a 2.7 m space and went through the dividing wall. Now 1.8 m, centred (y 26.485 to 28.285). The other nine ceiling lights were checked and are clear of the walls

## 0.9.27: tag filter, floating models, toilet seat, mirror, computer, dome light (29 Dec, built by Claude on 0.9.26, not yet tested in game)
- **0.9.26 in game (user, 29 Dec 12:30):** both middle window models float when seen from outside, and are back on the ground after going into the shop. Tap works, mirror does not. Computer screen stands sideways without its frame. Toilet seat too far back
- **Floating models:** the 0.9.25 explanation (old model pushes the new one up) was wrong or not enough. The two that float (y 20.4 and 22.2) stand where the game's terrarium was (y 19.6 to 23.0); the outer two do not. Likely cause, not proven: its invisible box is still there. It was not found in the nearby sectors. Now a frozen model's position is set directly (`PinToFloor`, `SetWorldTransform`), and again every 1.5 s while V is near. Log: `Floor window N pinned: z= wanted= off=`
- **Mirror:** my mistake in 0.9.24. Native Interactions Framework only looks at which way V's body faces, never up or down, so a 25 degree limit to a high point could never be met. The mirror is now its own project (`interactions/FashionHouse_Mirror.json`), and `cet/FashionHouseMirror` switches it off while the camera looks down (more than about 19 degrees) near the basin
- **Toilet:** the game's seat is a physics part. Measured from the screenshot, it stood 22 cm too far back: its offset was applied without the toilet's 180 degree turn. `props_bathroom.py` makes our own `fh_toilet.ent` / `.app` where seat, lid and flush panel are plain mesh parts. **Lesson: check devices with `entPhysicalMeshComponent` parts that have an offset or turn of their own**
- **Computer:** `computer_computer_1` (standard monitor, no turned parts) instead of `computer_computer_4`. Origin is the middle of the screen
- **Dome light:** `fh_dome_light.mesh`, made from the bulb of `kitsch_hanging_lamp_a`: 30 cm dome on a thin metal plate. Same light source as before
- **Tag filter:** `FHCatalog` reads `VisualTags()` and `Tags()`, leaves out game-internal ones, adds the rest to the search text and lists those with 3 or more items (`GetTags()`). `< ALL TAGS >` sits next to the brand selector in the same row, so the list still has 8 rows. CLR now clears search, brand and tag. The base game has no Kitsch, Neokitsch, Entropism or Neomilitarism tags on clothes; the Mox tag is `Moxies`
- Checked: only these pieces changed, scripts give the same known messages as before, the mirror helper was run against a stand-in for the game

## 0.9.28: tags, floating models, headset, icons, monitor stand, dome (29 Dec, built by Claude on 0.9.27, not yet tested in game)
- **0.9.27 in game (user, 29 Dec 13:04):** mirror and tap both work. Toilet seat, lid and flush panel good. Rail colour and shortened light good. Computer better but had no stand. Dome light not in the middle. Middle models still float from outside, then come down. Tag selector shows but does nothing. Headset not showing. Icons first show stretched, then correct themselves
- **Tags:** the log said "0 tags". Very likely `ArrayInsert` does nothing at the end of an array, so the sorted list stayed empty. Now added with `ArrayPush` and moved into place. The log line also gives the number of different tags seen
- **Floating:** the log shows every model exactly on the floor (z 13.42) while it looked raised, so only the drawn body is off. `PinToFloor` could not cure that. `mannequins/fix_floating.py` changed three settings in both mannequin `.ent` files: the skeleton no longer hangs from `visualOffset`, `snapToGround` off, skeleton detail forced to the near version. Not proven. Log: `Head window N: z=` whenever a drawn head's height changes by 2 cm
- **New mannequin archive, md5 `e3e6d981cd921f7204f6861cbc771a93`.** Every build must use it. It replaces `b889b9ea...`
- **Headset:** modded dynamic head and ear items are now worn as a copy of their record (`FashionHouse.Worn_...`, made at run time) that asks for the third-person version from the start (`GetWornID`). Saved outfits keep the real item. Log: `Worn copy of`, `Parts with`
- **Icons** stay hidden until they have their real shape (5 s at most)
- **Monitor stand:** the game's `monitor_arm_l` (foot), `_g` (post), `_s` (bracket). `MX`, `MH` in `layout.py` move the lot
- **Dome light** and its light source are now in the middle of the bathroom ceiling (-2323.32, 30.465)
- Checked: only these pieces changed, scripts give the same known messages as before, monitor stand rendered outside the game

## 0.9.29: the real cause of the floating models (29 Dec, built by Claude on 0.9.28, not yet tested in game)
- **0.9.28 in game (user, 29 Dec 13:28):** the two middle models still float. Measured from the screenshot: about 15 cm, so feet at about z 13.56
- **Cause:** the invisible box of the game's old window terrarium was still there. Its lid tops out at z 13.567 and covers y 19.6 to 23.0, so only the models at y 20.4 and 22.2 stood on it. It is in two other map files, not the one with the visible terrarium: `exterior_-5_0_0_3` (entry 1287, actors 82 to 89 of 93) and `exterior_-19_0_0_1` (entry 929, actors 2 to 4 and 27 to 32 of 33). Both now removed in `FashionHouse.archive.xl` with `actorDeletions`
- **Kept:** actors 15 and 16 in entry 929 are the window floor (top z 13.422)
- The explanations in 0.9.25, 0.9.27 and 0.9.28 were wrong. The mannequin settings changed in 0.9.28 are probably not needed, but stay in for now
- **How to find such boxes:** WolvenKit 9.1.1 cannot open these files. `worldCookedCollisionNode` holds a list of inner nodes (48 bytes each) that point into its `compiledData` buffer: actors (48 bytes, position as int32 / 131072), then shapes. The layout is in RED4ext.SDK, `worldCookedCollisionNode.hpp`. **Rule: when removing a game object, remove its collision too, and look in the larger map files as well**

## 0.9.30: tags, headset, sunk person outside (29 Dec, built by Claude on 0.9.29, not yet tested in game)
- **0.9.28 in game (user, 29 Dec 13:32):** menu icons, monitor stand, dome light, desk chair and sofas all good. Tag selector and headset still not working. A person still stands sunk in the pavement
- **0.9.29's box confirmed by the log:** the heads of models 2 and 3 were drawn at z 15.21 instead of 15.06, then dropped to 15.06
- **Tags:** the log said 89,186 "different" tags, so the hash map lookup never found a repeat and every tag had a count of 1. The 0.9.28 explanation (`ArrayInsert`) was wrong or not enough. Tags are now found again with a plain list of names. Clicking the tag name opens a page with all tags. Log: `Tags:`
- **Headset:** the log shows its parts were never built on the model. The mod has only a `&camera=tpp` version. ArchiveXL's way to ask for it (`+camera=tpp`) cannot work in 1.29: `Dynamic.cpp` calls `FNV1a64(text, length)`, which is really `FNV1a64(text, seed)`. `FHHeadFitter` (`FashionHouse_Slots.reds`) now adds a copy of that version to the loaded `.app` file under the exact name asked for, without conditions. In memory only; V is not affected. Works for any modded dynamic item with only a third-person version. The record copies of 0.9.28 are gone. Log: `Third-person version of`, `Parts with`
- **Person outside:** the standing spot (node 2 in `exterior_-37_0_0_0`) is deleted, so nobody should stand there. Raising it in 0.9.16 did nothing
- Checked: scripts give the same known messages as before
- **In game (user, 29 Dec 13:56): models no longer float, tags work, headset shows.** Keep the collision removal, the plain tag list and `FHHeadFitter`

## 0.9.31: sunk people outside, third try (29 Dec, built by Claude on 0.9.30, not yet tested in game)
- **0.9.30 in game (user, 29 Dec 15:04):** people still come to the spot and stand sunk, although the log shows node 2 was deleted
- **Why:** the game holds the spot in three places: the spot node (`exterior_-37_0_0_0`), a list of all spots (`worldCommunityRegistryNode.workspotsPersistentData` in `always_loaded_1`, 43 MB) and the crowd lanes (`worldTrafficCompiledNode` in `exterior_-10_-1_0_2`). All three say z 12.621; the pavement is at z 12.768
- **Fix:** new `FashionHouse_Street.reds` (`FHStreetService`) works while the map loads: moves the spot 1500 m down, the way the installed mod Crowd Seat Overlap Fix closes seats, and sets `isEnabled` to false in the list. In memory only. The node deletion is gone from `FashionHouse.archive.xl`
- **Log:** `Street spot:` should say `moved (2)` and `list N spots, 1 switched off`
- **Log, 29 Dec 15:15:** `list 123104 spots, 1 switched off moved (2)`, so both changes were made. Whether people still stop there is not reported yet
- **If people still come:** only the crowd lanes are left. That data cannot be reached from script; it would need a patched copy of `exterior_-10_-1_0_2`
- Checked: scripts give the same known messages as before

## 0.9.32: real poses (29 Dec, built by Claude on 0.9.31, not yet tested in game)
- **Who:** user, 29 Dec: Claude takes over Gemini's open tasks (designer menu, dressing, poses, Lookbooks, named characters)
- **Menu:** POSE opens a page with 11 poses (NATURAL plus 10) and the five facing angles, now a separate choice
- **Poses are the game's own**, no other mod needed: photo mode idles (single still pictures, so nothing moves before the freeze) plus `stand__rh_on_hip__01` and `stand__2h_on_hip__01`. Same name can be a different pose for men and women; `FHPosePlayer.GetAnim` sorts that out. Chosen by drawing the skeletons from the game files: upright, both feet on the floor
- **How:** new `FashionHouse_Poses.reds` (`FHPosePlayer`) spawns our invisible `fashion_house\props\fh_poses.ent` on the model's spot, plays `fh_poses.workspot` with `PlayInDeviceSimple`, jumps to the pose with `SendJumpToAnimEnt`, then the model is frozen and pinned to the floor. Method learned from Appearance Menu Mod, files are our own (`build_poses.py`)
- **Not proven yet:** our holder is a plain `gameObject`; Appearance Menu Mod uses a full device. If models stay in NATURAL, look there first
- **Log:** `Pose preview:` / `Pose window N:` should say `holder=true active=true`, with hand positions from the feet
- **Saved** as a sixth field in `mannequins.txt`; older files load as NATURAL. Lookbooks do not keep a pose
- Flat shoes and heels both stand properly on the floor (user's picture, 29 Dec 15:47)
- Checked: scripts give the same known messages as before, a deliberate mistake is caught; the archive differs from 0.9.31 only by the two pose files

## 0.9.33: posed models stand still and turn, coffee corner (29 Dec, built by Claude on 0.9.32, not yet tested in game)
- **0.9.32 in game (user, 29 Dec 16:18):** poses work, so a plain `gameObject` is good enough as pose holder. But a posed model keeps moving, and neither facing nor turning in the preview works
- **Likely cause of both:** while a model uses the holder, the game keeps driving it, whatever its time setting, and puts it back at the holder's angle
- **Fix, moving:** `FHPosePlayer.Freeze` takes the model out of the holder and sets its time to 0.0 in the same moment, so it cannot leave the pose. Appearance Menu Mod freezes posed people the same way
- **Fix, turning:** `FHPosePlayer.Face` turns only the drawn body (the `root` part) of the frozen model, for posed and NATURAL models alike. The old unfreeze-teleport-freeze turning (stages 10, 11) is gone. Window models get their angle from the holder
- **Pose changes** came through more than a second late (log: hands still in the previous pose). The model now leaves the holder first and starts afresh, and is frozen 1.2 s after the last pose command
- **Log:** `Pose preview:` (hands), `Turn: wanted= model= turned by=`
- **Vases** moved in front of the two pillars (y 20.4 and 23.1)
- **Coffee corner** in the showroom's north-east corner: `rich_asian_side_table_b` raised to 1.0 m, the Corpo Plaza apartment's coffee machine and mug (`dlc6_apart_cct_dtn_coffee_machine.ent`, `_coffee_mug.ent`, node refs `$/fashion_house/coffee_machine`, `coffee_mug`), three spare cups, collision box. Needs the free DLC apartments, part of the current game
- **Coffee action:** Native Interactions Framework `interactions/coffee` in `interactions/FashionHouse.json`. Seen from where V stands, the machine must be 0.511 m ahead and the mug 0.192 m ahead and 0.05 m right, on a 1.0 m top (same in two working mods). Move counter, machine, mug and action together (`KX`, `KY` in `layout.py`). V drinks and gets the game's Energized effect
- Checked: packed and read back (269 nodes; only the vases moved, seven pieces added), rendered outside the game, scripts give the same known messages as before. Blender file updated

## 0.9.34: models no longer notice the door (29 Dec, built by Claude on 0.9.33, not yet tested in game)
- **0.9.33 in game (user, 29 Dec 16:53):** a posed model now stays still, but drops its pose when the shop door is opened. Turning not reported yet (the log shows no turn was tried)
- **Likely cause, from the game's scripts:** an opening door sends an `OpeningDoor` signal to everyone nearby (`TriggerMoveDoorStimBroadcaster`), and people look round (`ActivateReactionLookAt`). Mannequins are people to the game
- **Fix:** `FHPosePlayer.StopNoticing` switches off the reaction and senses parts of each mannequin when it is dressed (window and preview)
- **Safety net:** every 1.5 s the script compares the window models' hands with where they were when frozen. More than 6 cm off: the pose is put back, at most 5 times per model. Log: `DROPPED, putting it back`
- **If poses still drop at the door:** the other thing the door does is open its own visibility blocker (`DisableOccluder`), so look at how frozen models behave when they go out of view and come back
- Checked: scripts give the same known messages as before; only three script files changed

## 0.9.35: mouse and arrow keys on the preview (29 Dec, built by Claude on 0.9.34, not yet tested in game)
- **0.9.33 in game (user, 29 Dec 17:09):** turning the model in the preview works. FACING and Apply works. Coffee machine works, counter and vases are in good positions. A posed window model still dropped its pose at the door, as expected: 0.9.34 was not installed yet
- **User, 29 Dec 17:08:** wants mouse and/or key movement on the preview, not only buttons
- **Mouse:** drag on the model's side of the screen to turn it (the near side follows the mouse), up or down to move the view; wheel to zoom. **Arrow keys:** left and right turn, up and down move the view; ignored while the search box is in use. The buttons are still there; user to decide once the mouse is confirmed
- **How:** Codeware's `Input/Key` and `Input/Axis` callbacks in `FashionHousePopup`, only while the menu is open. An invisible area over the model (`fh_drag_area`) tells whether the mouse is meant for the preview. The view moves by shifting the camera part (`LiftPreview`)
- **Not proven:** which way up and down goes with the mouse, and the speeds: 0.35 degrees per mouse step, 0.00006 x zoom metres per step
- **Log:** `Preview drag: first movement`. The `Turn:` lines are gone, there would be too many
- Checked: scripts give the same known messages as before; only three script files changed

## 0.9.37: poses out of view, better preview controls (29 Dec, built by Claude on 0.9.35, not yet tested in game)
- **0.9.36 was withdrawn:** released by mistake with script errors, before the check was read. Its zip is gone from `release`. Rule: package only after the check gives exactly the known messages
- **0.9.35 in game (user, 29 Dec 17:39):** the window model still drops its pose, then is put back; still noticeable. Mouse works, but zooming sends the model out of the frame, and the user wants to move the model
- **Dropped pose:** the log shows two drops within about 5 s of freezing, with reactions switched off, so the door signal (0.9.34) was not the cause, or not the only one
- **Likely cause, not proven:** the game stops working out people who are out of view and starts them afresh when they come back; a frozen model that has left the pose holder then stands in its normal stance
- **Fix:** `GameObject.ToggleForcedVisibilityInAnimSystemEvent` keeps every mannequin worked out as if always in view (`StopNoticing` in `FashionHouse_Poses.reds`)
- **If a pose drops anyway:** it is put back and the model now stays in the holder (`Freeze`, `stayInHolder`), so it should drop once at most, but may move a little. At most 3 repairs. Log: `DROPPED, putting it back`
- **Zoom:** the camera moves sideways as it zooms, so the model keeps its place on the screen (`ApplyView`). Range 9 to 50 degrees, smaller steps when close
- **Mouse:** left drag turns, right (or middle) drag moves the model in the picture, wheel zooms. Arrow keys as before. RESET VIEW puts everything back
- Checked: scripts give the same known messages as before; the framing was worked out for four zoom levels; only four script files changed

## 0.9.38: every stance stays in the holder, motionless (29 Dec, built by Claude on 0.9.37, not yet tested in game)
- **0.9.37 in game (user, 29 Dec 18:54 and 18:57):** turning a NATURAL model with the mouse crossed its legs. Posed window models look good
- **Twisted legs:** NATURAL was the only stance outside the pose holder, so the game's foot planting still worked on it: the body turned, the feet stayed. NATURAL is now a pose like the others (`fh_natural`)
- **Dropped poses:** the log shows 0.9.37 still dropped one 12 s after Apply, so "always in view" was not enough. After it was put back in the holder (17:51:53) no more drops were logged. So the model now always stays in the holder; `Freeze` no longer takes it out
- **No movement:** `build_pose_anims.py` makes motionless copies of three standing animations for women and men (`archive_build/props/fh_woman_*.anims`, `fh_man_*.anims`): each movement key gets the value of the first. The photo mode poses are single pictures already
- **Faster:** changing a garment no longer makes the model take its pose again
- **Animation file format:** movement keys are 10 bytes (time, bone + kind + sign, three packed values), then 16-byte raw keys, 16-byte constant keys (bone first), 8-byte weights
- Checked: the six files read back motionless and drawn as skeletons, feet on the floor; the archive differs only by the pose files; scripts give the same known messages as before

## 0.9.39: feet turn with the model, preview buttons gone (30 Dec, built by Claude on 0.9.38, not yet tested in game)
- **0.9.38 in game (user, 30 Dec 10:09):** mouse controls, zoom and moving the model work. The ankle still twists when a posed model is turned (seen on CASUAL). No dropped poses in the log of that session
- **Cause:** the photo mode poses carry a switch `footSnapIkEnabled`, set to on. It keeps the feet on the ground in their first direction. Appearance Menu Mod has the same clash and turns the game's `SnapToTerrainIk` off while it moves someone. The 0.9.38 explanation was right for NATURAL only
- **Fix:** all poses are now our own copies with that switch, and the three foot weights in the animation, off (`build_pose_anims.py`; photo mode poses in `fh_woman_photo.anims`, `fh_man_photo.anims`, names `fh_stand_01` and so on)
- **Preview buttons removed** (user, 30 Dec 10:10). The instructions stay, in a slim bar at the bottom. RESET VIEW is now the R key, ignored while typing in the search box
- Checked: all 24 poses read back with the switch off, toes 0.5 to 2.7 cm above the floor line as in the originals; the archive differs only by pose files; scripts give the same known messages as before

## 0.9.40: paintings on the walls, goods on the shelves (30 Dec, built by Claude on 0.9.39, not yet tested in game)
- **0.9.39 was never given to the user on its own:** its changes (ankles, preview buttons gone, R resets) are tested with this build
- **Paintings** (user, 30 Dec 10:12): the game's own `rich_painting_a?` in its gold frames. Moon over the right sofa (`ah`), three narrow ones with gold threads over the left sofa (`ak`, `al`, `am`), gold on purple over the coffee machine (`aj`), a tall one with a bird on the side wall next to the right sofa (`aq`). No real fashion posters found in the game that suit the room: its ads are films, fights and guns, or tiny pictures
- **Goods** (user, 30 Dec 10:15): women's shoes in cabinet 1, folded clothes, purses and scents in cabinet 2, men's shoes in cabinet 3, folded clothes under the coffee counter, clothes, shoes and purses in both fitting room cabinets. Decoration only, nothing to pick up
- **Placing:** the frames have a solid back at 4 to 9 mm, so the picture sits 15 mm out. The middle shelves are curved: every item was measured against its shelf and moved to stand on it (`REST` in `layout.py`)
- Checked: 84 new pieces, nothing else changed; every colour name exists in its model; every item 0 to 2 mm above its shelf; no pair of shoes overlaps
- The only changed file since 0.9.39 is `FashionHouse.archive`

## 0.9.41: middle mouse button moves the model (30 Dec, built by Claude on 0.9.40, not yet tested in game)
- **User, 30 Dec 11:27:** right click closes the designer, so moving the model must be on the middle button. The game uses right click as "back"
- **Changed:** only the middle button moves the model. The instructions bar says MIDDLE DRAG: MOVE and RIGHT CLICK: CLOSE. Do not put anything on the right button
- Checked: scripts give the same known messages as before; only `FashionHouse_UI.reds` changed

## 0.9.42: paintings over the sofas raised (30 Dec, built by Claude on 0.9.41, not yet tested in game)
- **0.9.40 room in game (user's screenshots, 30 Dec 11:29):** paintings, shoes, clothes and purses all show and stand properly on their shelves
- **Moved as the user drew it:** moon up 0.385 m, its top level with the gold painting's (z 15.57); the three narrow ones up 0.52 m (middle z 15.24)
- **Purses:** all dark blue in game. The model lists five colours, but they share one material. Other colours would need our own copy of it
- Checked: only these four paintings and their frames moved
- **In game (user, 30 Dec 12:14):** middle drag moves the model and the window stays open; turning a posed model all the way round keeps the ankles right, and R resets. Keep `footSnapIkEnabled` off in every pose

## 0.9.43: designer closes when the window model is ready (30 Dec, built by Claude on 0.9.42, not yet tested in game)
- **User, 30 Dec 12:19:** after Apply, the model was seen in its default stance and took its pose some seconds later
- **Cause:** the designer closed at once, while the new window model still had to be dressed, posed and frozen (about 4 s, longer if garments load slowly)
- **Changed:** after Apply the designer stays open, dimmed, with "DRESSING WINDOW N..." at the top, and closes when `IsWindowReady` is true (15 s at most). ESC still closes it sooner; the outfit is saved already
- **Log:** `Apply: window model ready= after N checks` (one check is 0.1 s)
- Checked: scripts give the same known messages as before; only `_UI`, `_Preview` and `_Mannequins` changed

## 0.9.44: page with all brands (30 Dec, built by Claude on 0.9.43, not yet tested in game)
- **User, 30 Dec 12:22:** clicking the brand should open all brands, as the tag does
- **Changed:** clicking the brand name opens a page with every brand (36 to a page, A to Z). The arrows beside it still step through one at a time. "Uncategorized / Modded" is now "No brand" and comes last: it also held the game's own clothes
- **Where the lists come from:** built from whatever is loaded, on first use in each game session; nothing is fixed in our files. Clothes: every `Items.` clothing record. Brands: the names of the installed Virtual Atelier shops; an item sold in several shops counts for the first one. Without Virtual Atelier everything is "No brand". Tags: the clothes' own tags, minus a fixed list of game-internal ones, with at least 3 items
- **User's game, 30 Dec:** 30,025 clothes, 90 brands counting "No brand", 88 tags
- Checked: scripts give the same known messages as before; only `_UI` and `_Catalog` changed

## 0.9.45: back wall paintings lined up (30 Dec, built by Claude on 0.9.44, not yet tested in game)
- **In game (user, 30 Dec 13:25):** after Apply the model appears to be in its pose when the designer closes (0.9.43)
- **User, 30 Dec 13:25:** right painting the same height as the left one, all middles level with the left one
- **Changed:** moon scaled 0.9 like the gold painting (0.84 m high with frame); moon and the three narrow ones have their middle at z 15.15. The bird on the side wall is unchanged
- Checked: only these four paintings and their frames changed

## 0.9.46: no empty brands or tags (30 Dec, built by Claude on 0.9.45, not yet tested in game)
- **0.9.44 in game (user, 30 Dec 13:30):** the brand page works, but some brands show no clothes
- **Cause (from the code):** the brand is combined with the slot, tag, search and FAV that are on. Every brand has at least one item, but not in every slot
- **Changed, for brands and tags alike:** the page lists only those with clothes under the other filters, each with its number of items, names those filters, and has a SHOW ALL button that switches them off. The arrows skip empty ones. An empty catalog says so and offers CLEAR ALL FILTERS
- One piece of code now does both pages (`BuildChoiceView`, `GetChoices`, `StepChoice` in `_UI`; `CountBrands`, `CountTags` in `_Catalog`)
- Checked: scripts give the same known messages as before; only `_UI` and `_Catalog` changed

## 0.9.47: turtlenecks and balaclavas (30 Dec, built by Claude on 0.9.46, not yet tested in game)
- **User, 30 Dec 13:33:** turtlenecks and balaclavas do not look right (Zenitex by scorpiontank): turtlenecks have no neck, balaclavas are not seen properly
- **Turtlenecks, cause:** the mod has a first-person model (neck cut away) and a third-person one, chosen by the parts `&camera=fpp` and `&camera=tpp`. Our models got the first-person one. Rendered outside the game, it matches the screenshot; the third-person one fits our model well
- **Fix (likely, not proven):** the game looks at the `AttachmentSlots.TppHead` slot; V has her head there, a mannequin nothing. New invisible `Items.FashionHouse_ThirdPerson` goes in that slot before any clothes (`WearThirdPerson`). It should cure every garment with camera versions. `FHHeadFitter` and `ShowHeadgear` stay in
- **Balaclavas, cause:** our head was thicker than V's and stuck out at temples, jaw and crown (up to about 1 cm, worst on the male)
- **Fix:** both heads made slimmer, on average 4 mm, checked against five balaclavas and turtlenecks for each sex (`fit.py`, `fit_heads.py` in `mannequins/source`). The ring that joins the body is unchanged
- **New mannequin archive, md5 `a2a1c1f6674a3ed7a507badd2b8154c1`.** Every build must use it. It replaces `e3e6d981...`
- **Log:** `Third person item:` should say `add=true`. `Parts with` now gives each part's model file as a number: for the female sleeveless turtleneck 5688206823146879888 is right, 4876152728606319570 is the first-person one
- Checked: only the two head models changed in the mannequin archive, and only their shape; scripts give the same known messages as before

## 0.9.48: modded clothes go on one at a time, against a crash (30 Dec, built by Claude on 0.9.47, not yet tested in game)
- **0.9.47 was never given to the user on its own:** its turtleneck and balaclava changes are tested with this build
- **Crash, 30 Dec 13:35:40, with 0.9.44 installed:** 1 s after Apply on window 1, ten items, nine of them modded (see `claude/crash-log.md`)
- **What the log shows:** the model name in ArchiveXL's warning still had its blanks (`turtleneck_{gender}_{body}.mesh`), so the file is not missing or broken; ArchiveXL passed the name on before filling it in. In its code (`OnProcessGarmentMesh`) that happens when it cannot find, or sees no change in, the model's own data while a garment is processed
- **Likely cause, not proven:** all items were put on in the same moment. On the preview they went on one by one, and it never crashed
- **Fix:** `FHDresser` (`FashionHouse_Slots.reds`): the game's own clothes together, modded ones strictly one at a time over all mannequins, each 0.2 s after the last has arrived. Used by the window and the preview. Ten modded items take roughly 8 s (estimate); Apply waits up to 30 s
- **Log:** `Dress item=` per garment, in order. After another crash, the last such line names the garment
- Checked: the order logic run against a stand-in for the game (never two modded items loading, a failing item does not block the rest); scripts give the same known messages as before; only `_Slots`, `_Mannequins`, `_Preview` and `_UI` changed since 0.9.47
- **Confirmed by the same log:** the turtleneck's third-person part was off and its first-person part on (`&camera=tpp(off)`)

## 0.9.49: one gate for modded clothes, crash-loop protection (30 Dec, built by Claude on 0.9.48, not yet tested in game)
- **0.9.48 was checked and had gaps** (user's request, 30 Dec 13:53): a second modded garment could start while one was still loading after its model was deleted (FEM/MASC, ESC, Apply again) or after 5 s; a Lookbook stripped the model mid-load; switching modded headgear bypassed the dresser; clothes went on after 3 s even without the third-person item. 0.9.47 and 0.9.48 were not tested in game
- **One gate (`FHDresser`)** for the preview and all windows: third-person item, each modded garment, each modded headgear switch. It opens 0.3 s after the last one arrived, 1 s after a headgear switch, 2 s after a model vanished mid-load. A model with something loading is deleted only afterwards (`Retire`). Not arrived in 10 s: taken off; still loading at 20 s: no more modded clothes that session
- **Modded** now means anything that does not use the game's own `player_..._item` files, not only ArchiveXL's dynamic items
- **Third-person item** must be in its slot, no longer loading, plus 0.3 s, before the first garment. If it fails twice it is taken off and the model is dressed without it
- **Crash-loop protection (`FHGuard`, `FashionHouse_Storage.reds`):** before each modded garment its name is written to `loading.txt` in `r6\storages\FashionHouse`, and removed once it has settled or the game is left normally. A name still there at the next start goes into `skipped.txt`: that garment is left off everywhere, the rest of the outfit stays, the saved outfit is not changed. The player gets a 10 s message with its name; the designer's header shows it too. Picking it again in the designer gives it another try. The third-person item is guarded the same way
- **Limits:** the game's own clothes are not guarded. Any crash or forced quit during that second blames the garment. A crash later, for example while posing, is not caught
- **Saved outfit:** the turtleneck was taken out of window 1 in `mannequins.txt` on 30 Dec 13:53 (user's request, game closed). Original: `backups\mannequins_2026-12-30_before-removing-turtleneck.txt`
- **Proven (log, files):** the unfilled name in ArchiveXL's warning; the turtleneck's third-person part was off and its first-person part on; the mod's files are there. **Only likely:** that dressing ten items at once caused it; that the TppHead item makes the game choose third person; the waiting times
- Checked: `tests/dressing_sim.py`, a copy of the logic run against a stand-in for the game: 1,500 sessions mixing Apply, four windows, Lookbooks, FEM/MASC, ESC, never two modded garments loading, never a garment before the third-person item. It cannot show how the real game behaves. Scripts give the same known messages as before; only script files changed

## 0.9.50: books under the coffee counter (30 Dec, built by Claude on 0.9.49, not yet tested in game)
- **User, 30 Dec 15:23:** books instead of the folded clothes there. Now two compartments of upright books (`generic_book_e_set_b`, `generic_book_f_set_c`), one stack of cover books (`book_k`, `book_l`, `book_g`) and one plain stack (`generic_book_d_set_a`). Spines and covers face the room. Decoration only. `book()` in `layout.py`
- The game also has fashion magazines (`magazine_c` "Future", `magazine_i` "Passion & Fashion"), not used yet
- **0.9.49 in game (from the logs, 30 Dec 15:13 and 15:21):** two visits, all four windows dressed in full, modded garments one at a time, third-person item arrived on every model, nothing skipped, no ArchiveXL "will crash the game" warning. This was without the turtleneck (test a). Putting it back on (test b) and the restart after that (test c) are still open
- Checked: only the counter's clothes were replaced; no book touches another or the counter

## 0.9.51: height of the shoes (30 Dec, built by Claude on 0.9.50, not yet tested in game)
User: "Heels vs flats still needs work", with a picture of window 2 (Items.CasualShoes_01_old_01, pose ARMS CROSSED 2): flat sneakers that look raised.
- Measured from the model and pose files: these sneakers are within 2 to 3 mm of the floor in that pose. The head heights in the game's log match the calculation exactly, so the body is not lifted. All of the game's own player shoes, heels too, end within about 1 cm of the floor in the female poses. **The cause of the raised look is not found**; a missing contact shadow is only a guess.
- **Possible link, not proven:** feet were right in game on 29 Dec (user), before 0.9.39 switched off the game's own foot planting (`footSnapIkEnabled`) to cure the twisted ankles.
- Worst cases by calculation: male CATWALK (toe 17 to 18 mm in the floor), female pose 8 (6 to 9 mm in the floor), male pose 4 (right heel 7 to 11 mm in the floor). Not corrected.
- Modded shoes were not measured. Heels made for a mod that lifts V (such as BodyLab with DigitalVixenCore) may sink on our models. None of the shoe mods in the user's `r6/tweaks` carries a heel height tag, so the height cannot be read from them.
- New on the POSE page: FEET ON THE FLOOR with DOWN 1 CM, DOWN 2 MM, UP 2 MM, UP 1 CM and RESET. Moves the drawn body only (`root` component, local Z), from -6 to +20 cm. Kept at once in `r6/storages/FashionHouse/shoe_heights.txt` as shoe=mm, for that shoe in every window; CANCEL DRAFT does not undo it. Colours share the height for the game's own shoes and ArchiveXL's shoe!colour names; other mods' colours are set one by one.
- The check for a dropped pose now ignores up and down movement under 27 cm, so a changed height does not trigger it.
- The log has a line `Feet window N` with the heights of both heel bones, to compare with the files.

## 0.9.52: bare heels at a distance (30 Dec, built by Claude on 0.9.50, not yet tested in game)
- **User, 30 Dec 17:17 and 17:23:** the 0.9.51 height buttons do not help. The real fault: from further away the mannequin's white heels stick out of flat boots (`Items.scorpion_combat_boots_kangtao_Rare`, window 1); near by they do not
- **Cause (from the files):** the boots carry the tag `hide_Feet`, with which ArchiveXL hides piece 7 of the body. V's body has 8 pieces, one version for every distance. The mannequin's body, made from an NPC's, had 11 pieces for near by and 33 more for three further distances, so only the near foot was hidden. The female foot has its heel raised about 5 cm, so it shows at the back of a flat boot
- **Fix:** both bodies now have only the near version, used at every distance (`mannequins/source/one_lod.py`). The same fault must have affected every other `hide_...` tag (torso, legs, calves, ankles)
- **New mannequin archive, md5 `f450114aed680a95611947c1636bfb12`.** Every build must use it. It replaces `a2a1c1f6...`
- **0.9.51's height buttons, `shoe_heights.txt` and log line are gone;** the scripts are those of 0.9.50. The sneakers in the first picture (window 2, 15:28) are the game's own and hide nothing by tag; whether they still look wrong is open
- Checked: packed and read back; the near pieces are unchanged, nothing but the two body models differs from 0.9.50
- **Books under the coffee counter (0.9.50) look good in game (user, 30 Dec 17:09)**

## 0.9.53: 20 more poses (30 Dec, built by Claude on 0.9.52, not yet tested in game)
- **User, 30 Dec 17:32:** all poses tried so far work, can there be more? Outfits and poses come back after every restart of the game
- **Now 31.** New: thinking, hand at waist, poised, hand on heart, wide stance, legs crossed, walking, side stride, looking out, vogue, hand to head, hand to temple, arm up, arms overhead, twirl, dancing, pointing, hand up, salute, kneeling. All from the game's photo mode. Same names for women and men; the first three use a different original for each
- **How chosen:** about 80 photo mode poses were drawn on our own mannequin body. Left out: weapons, sitting, lying, leaning on something, and those that stand far off their spot (such as `idle_metal`)
- **Feet:** the shoes' lowest point is now level with the floor in every photo mode pose, the nine older ones too (`LIFT` in `build_pose_anims.py`; up to 17 mm, most for the male CATWALK). Kneeling is within about 1 cm
- **Reach:** POINTING reaches about 0.8 m to the side; the models stand 1.8 m apart, so arms can come close if two neighbours both reach out
- New files `fh_woman_more`, `fh_man_more`, `fh_woman_walk`, `fh_man_walk` (`.anims`). Order in the menu must not change: outfits save a pose by its number
- Checked: packed and read back, every name in the script exists in the files for both sexes; nothing else changed since 0.9.52

## 0.9.54: progress panel after Apply (30 Dec, built by Claude on 0.9.53, not yet tested in game)
- **User, 30 Dec 21:38:** the wait between APPLY TO WINDOW and the designer closing should show that something is happening, so nobody thinks it has crashed. In the log it took about 11 s for nine garments, eight of them modded
- **Changed:** a large panel in the middle of the screen: DRESSING WINDOW N, what is going on (the name of each modded garment, then hats, pose, finishing touches), a bar with a percentage, and a light that keeps running along the bar. It says that the outfit is saved and that the designer closes by itself. ESC still closes it sooner
- The waiting time itself is unchanged. The percentage follows the steps (`GetApplyProgress` in `_Mannequins`), not the clock
- Checked: scripts give the same known messages as before; only `_UI`, `_Mannequins` and `_Slots` changed

## 0.9.55: tags in the clothes list (30 Dec, built by Claude on 0.9.54, not yet tested in game)
- **User, 30 Dec 21:40:** show the tags in the list of clothes
- **Changed:** the second line of each row now reads slot, brand, tags, for example `Head • No brand • Tags: Corpo, Rich`. As many tags as fit; `+2` means two more. Game-internal tags are left out, as on the tag page. Items without a useful tag show none. Tags with fewer than 3 items show here too, though the tag page does not list them; the search box finds them
- Checked: scripts give the same known messages as before; only `_UI` changed

## 0.9.63: pots, radio, collision, changing mirror (31 Dec, built by Claude on 0.9.62, not yet tested in game)
- **0.9.62 in game (user, 31 Dec 20:26 to 20:32):** bamboo too big for its pot, no soil in either plant pot, radio plays but cannot be used and stands too far back, some furniture (folding screens) has no collision, changing mirror should move left and get a lamp
- **Bamboo:** scale 0.225 (was 0.35), about 1.75 m tall, centred on its stems. The pot's neck is only 7.3 cm in radius (times its scale); the stems stand within 27 cm (times theirs)
- **Soil:** new `fh_soil.mesh` / `.mlsetup` (`props_soil.py`), the game's round mound of earth with its dark potting peat, in both pots, 2 cm below the lip
- **Radio:** 22 cm forward, 1 cm behind the shelf's front edge. **Likely reason it could not be used:** it stood inside the cabinet's own collision box, and the game offers the action only if V has a clear line to it. The box now stops just under the top shelf, with only the back solid above. Rule: never let a collision box enclose a device
- **Collision** added for six folding screens, both plant pots, both pillar vases, both glowing vases, the Kimono console, backs and arms of the three sofas, and the base of the window display. `solid` in `build_archive.py` makes these from the layout, so they follow when a piece moves; add new furniture there
- **Changing mirror** 1.04 m to the left, as drawn. `neokitsch_lamp_d` (`gold_on`) above it, with its own soft light (`FH_Light_Mirror`). The mirror is still decoration: it does not reflect
- Checked: packed and read back (411 nodes, 6 devices; only the pieces above changed), rendered outside the game; from 180 eye positions the radio was reachable from 0 before and 180 now. Scripts unchanged
- `ClothingStore.blend` was NOT updated: the PC has uncommitted changes in it
- Zip: `dev\RT-FashionHouse_v0.9.63.zip`

## 0.9.64: purse gone, radio display restart (1 Jan 2027, built by Claude on 0.9.63, not yet tested in game)
- **0.9.63 in game (user, 1 Jan 20:26):** the radio can be used (Turn OFF, Previous, Next, volume). Its floating display (station name, bars, logo) is missing; on 31 Dec with 0.9.62 it showed. Purse on the big fitting room cabinet not wanted
- **Purse** `Goods_W9` removed
- **Display: cause NOT found.** Read in the files: the display is part of the game's radio (`screen` and `radio_ui` in `radio.app`, 12 to 19 cm in front of the radio) and nothing of ours stands in front of it. The kitchen mod's radio script (0.3.31 and later) keeps the radio's state ON, so by the game's code it should not blank the display
- **Attempt:** new `FashionHouse_Radio.reds`: 0.5 s after our radio starts to play, its display part is switched off, on again and refreshed. Found by position (-2335.958, 28.93, 14.925), within 0.5 m: update it if the radio moves
- **Log** (CET `gamelog.log`): `Radio display before:` / `after:` / `drawn:`. `part on=false` or `screen on=false` in `before` = something switched it off. No `drawn` line = the game never makes the display. `drawn: state=` tells the state it was drawn in
- Checked: only the purse left the room (410 nodes); script compiles with redscript 1.0.6 against the game's scripts plus the kitchen's radio script, 0 errors, a deliberate mistake is caught. Not compiled with all installed mods (the checker crashes on the full set)
- Zip: `dev\RT-FashionHouse_v0.9.64.zip`

## 0.9.1: strip lights over the window display removed (28 Dec, built by Claude, not yet tested in game)
- 0.9.0 in game 28 Dec (one screenshot): window display, lowered ceiling, spotlights and front wall show correctly
- User asked for the three strip lamps to go: `entropy_office_lamp_a_wall.ent`, nodes 254, 255, 256 in `exterior_-37_0_0_0`, added to `FashionHouse.archive.xl`. The spotlights stay
- Nothing else changed from 0.9.0. Package: `release\FashionHouse_v0.9.1.zip`

## 0.9.2: bathroom, posher door and light fixes (28 Dec, built by Claude, tested in game; doors replaced by 0.9.3)
- Gemini and Claude both released a "0.9.1". The zip in `release` is Gemini's (it does include the strip light removal). 
- Scripts are Gemini's 0.9.1 scripts. Only `FashionHouse_Door.reds` changed: `IsFashionHouseDoor()` now covers the entrance and the bathroom door. Compiled against the game's scripts plus the mods these scripts use: no errors in Fashion House files
- **Entrance door:** still `single_door_hinged.ent`, node ref unchanged, now with appearance `doors_single_kitsch_h_hinged` (solid, panelled, bar handle, wide frame; was `doors_single_glass`). Real colours not seen yet
- **Gap beside the door closed:** the opening in the inside wall was wider than the door frame. Opening is now y 14.075 to 15.65, top z 15.37 (`DS, DN, DT` in `layout.py`); frame outer edge y 14.031 to 15.693, top z 15.406
- **Wall strips:** `neokitsch_lamp_e` glows only on its local -Y side when seen from over 3 m. All four were back to front; now turned to face the room
- **Desk pendants:** shared one light; each has its own now. Each wall strip also has a soft light
- **Bathroom** in the fitting room's north-east corner: x -2324.92 to -2321.92, y 28.82 to 31.82, ceiling z 15.64. White marble, black marble floor, toilet, basin, tap, mirror, glass shower, towel. Frosted glass door at (-2323.10, 28.93, 12.83), node ref `$/fashion_house/bathroom_door`. Nothing in it works (decoration), apart from the door
- Fitting room: cabinet and one ceiling panel moved, changing screens now in the north-west
- Checked: file packed and read back the same (232 nodes, 2 doors), views rendered outside the game, door swing clears the shower and basin

## 0.9.3: doors swapped, sliding bathroom door, flicker fixed (28 Dec, built by Claude, not yet tested in game)
- 0.9.2 in game 28 Dec (user): "most of the fixes look good". The user wants the glass door on the shop, not the bathroom; the swinging bathroom door blocked the room; wall strips flickered by the bathroom door
- **Shop entrance:** `single_door_hinged.ent`, `doors_single_hinged_e_frosted` (clear glass in game despite the name), moved to y 15.54 so its frame (y 14.11 to 15.61) fills the shopfront's own doorway
- **Bathroom:** `single_door.ent` (sliding type), `doors_single_neokitsch_l`, solid panel. Opens 1.5 m along its own +X, into the bathroom's south wall. Same position and node ref
- **Flicker:** pieces that share the same surface flicker in game. Overlaps removed at the bathroom corner and ceiling edge, the wall corner behind the desk, the opening to the fitting room, the window display's edges and the stage. Rule for new pieces: butt wall ends together, never overlap them
- Seen in game: bathroom toilet and basin are black, not white
- Includes Gemini's 28 Dec 15:23 changes (commit `c47b755`: mannequin turning, menu margins, 8 rows a page). Those were released as a second "0.9.2", so there are two different 0.9.2 builds; ignore both. All scripts compile together with no errors in Fashion House files
- Checked: packed and read back the same (232 nodes, 2 doors), rendered outside the game with the bathroom door shut and open. Version numbers: see `VERSIONS.md`

## 0.9.4: both 0.9.3 builds combined (28 Dec, built by Claude, not yet tested in game)
- Claude and Gemini each released a different 0.9.1, 0.9.2 and 0.9.3. 0.9.4 has Claude's 0.9.3 room and doors and Gemini's 0.9.3 preview model
- One line in `BuildStageOverlays` (`FashionHouse_UI.reds`) rewritten: redscript 0.5.31 rejected `ArraySize()` on a function result. The installed compiler probably accepts it, as it does the same pattern in EquipmentEx
- All scripts compile with no errors in Fashion House files. The preview model has not been seen in game

## 0.9.8: grain, shower and sink (28 Dec, built by Claude, not yet tested in game)
- Built as 0.9.5 but released as 0.9.8, so that it includes Gemini's 0.9.6 and 0.9.7 menu fixes (see `VERSIONS.md`)
- 0.9.4 in game 28 Dec (screenshots): glass shop door and bathroom show; grain over the door did not match, shower drain was against the wall, sink had open ends
- **Shop door wall:** now `wall_door_single_l300_aa`, a panel with a door hole, so the grain is unbroken round the door. Hole matched to the frame with `HX`, `HZ` in `layout.py`
- **Over the bathroom door:** full-size `wall_l300_h200_aa` 1 cm behind the side walls. The narrow strip left of that door is still squeezed, so its grain is steeper
- **Rule:** wood pieces stretched in one direction only get tilted grain. Use a full-size piece and hide the extra behind walls or above the ceiling
- **Sink:** `sink_a_left` + `sink_a_right` joined; `sink_a_l100` is an open-ended middle section
- **Shower tray:** turned round, drain along the open edge
- Checked: packed and read back the same (233 nodes, 2 doors), rendered outside the game

## 0.9.9: shop door frame, bathroom door wall, window slit (28 Dec, built by Claude, not yet tested in game)
- 0.9.8 in game 28 Dec (screenshots): loose metal frame outside the shop door, street visible beside the window column, grey patch on the fitting room floor, shower glass back to front, bathroom door frame doubled and its wall uneven
- **Shop door frame:** the loose frame is the door's own `casing` part (offset -0.68 m along the door). With the door turned 90 degrees the game shows it at the unturned offset, about 1 m out of place. `FashionHouse_Door.reds` hides it (`HideFashionHouseEntranceCasing`) and `layout.py` places a fixed copy (`Front_Door_Casing`). Doors whose casing offset is 0 (`doors_single_glass`) or that are not turned are not affected. The cause is worked out from the photo, not proven
- **Bathroom door wall:** the sliding door is made for a 40 cm wall; the wall was 22 cm. Now 40 cm (faces y 28.73 and 29.13), each face one flat `wall_door_single_l300_aa` panel. Door moved to (-2322.67, 28.93, 12.83). Open leaf reaches x -2321.17, through the back wall and about 0.4 m past the building's outer face on the alley side
- **Window slit:** `Window_Infill`, black marble, between the window column (ends y 25.47) and the side wall
- **Floor patch:** pavement slab `exterior_-19_-1_0_1` node 786 reaches z 12.847 in the fitting room's south-west corner. Fitting room floor raised 12 mm
- **Shower glass:** high end now against the wall
- Checked: packed and read back the same (232 nodes, 2 doors), scripts compile with no errors in Fashion House files, rendered outside the game

## 0.9.12: bathroom moves, clothes rails, sit and mirror actions (28 Dec, built by Claude, not yet tested in game)
- Scripts are Gemini's 0.9.11, unchanged
- **Moved (user, 28 Dec):** toilet centred between the shower glass and the wall (x -2322.695); towel and rack on the west wall between the door and the shower (y 29.79); fitting room cabinet centred on its wall (y 27.385)
- **Clothes rails:** `cloth_display_stand_a_wood.mesh` (1.38 m long, scaled to 1.8 m high) with `clothes_hanging_female_a..e` and `clothes_hanging_male_a..e`. Two in the showroom on the north wall (x -2327.7 and -2325.2, y 25.34), one in the fitting room (x -2326.6, y 26.46), outside the preview camera's view. `rail()` in `layout.py` builds one. Clothes stick out 0.36 m each side: keep a rail 0.42 m from a wall
- **Desk chair:** collision added (seat and back)
- **Actions use Native Interactions Framework**, now required for them: `interactions\FashionHouse.json`, installed to `cyber_engine_tweaks\mods\nativeInteractions\projects`. Edit that file, not the framework
  - Chair: V sits facing the OPPOSITE way to `workspotRotation.yaw` (checked against seats in two other mods and BREW). `z` is the floor, position is the middle of the seat
  - Mirror: V faces the same way as the yaw. It needs two placed pieces with node refs: `smart_mirror.ent` as a plain `worldEntityNode` (`$/fashion_house/bathroom_mirror_device`) and `q000_miror_plane.mesh`, appearance `mirror_clear`, no shadows (`$/fashion_house/bathroom_mirror_mesh`). Not listed in `custom_devices.devices`, same as two working mods
  - The game's smart mirror is 1.3 x 1.0 m, so the frame is now 1.33 x 1.10 m (was 1.30 x 0.52)
- **`pack.py`** (new) builds the archive anywhere: `python pack.py <repo> <WolvenKit.CLI.dll 9.1.1> <work folder>`. It takes its templates from the packed sector, so the old template files on C: are not needed. An unchanged layout gave back the same room
- Checked: packed and read back (258 nodes, 2 doors), only the pieces above changed, rendered outside the game with no clashes. `ClothingStore.blend` matches; its rails and clothes have stand-in colours, real ones not seen yet

## 0.9.13: usable shower, toilet and sink (28 Dec, built by Claude, not yet tested in game)
- Includes 0.9.12, which had not been reported as tested when this was built
- **Toilet:** `toilet.ent`, appearance `toilet_rich`, class `ToiletControllerPS`. Same model and place as before, lid now up. Prompt: Flush. Has its own collision, so our box is gone
- **Tap:** `tap_modern.ent`, also class `ToiletControllerPS`; runs water for 6 seconds. The tap model changed to match it (`kitsch_tap_sink_a`). The game's prompt says "Flush"; `FashionHouse_Bathroom.reds` changes ours to "Use", by position, so update the script if the tap moves
- Both are `worldDeviceNode` with node refs and entries in `custom_devices.devices`, like the doors
- **Shower:** `q203_shower.ent` as a plain `worldEntityNode` (`$/fashion_house/bathroom_shower`), run by Native Interactions Framework. It must be this entity: the framework plays its effect called `shower`. Origin 1.69 m above the shower floor, V placed 11 cm to the side and 6 cm out from it, facing the wall (same as the framework's own preset). The model is now `neokitsch_shower_b`, without the hand shower
- The mirror and tap prompts can both show when V faces the sink
- Checked: packed and read back (255 nodes, 2 doors, 2 bathroom devices), scripts compile with no new kinds of error, rendered outside the game. In `ClothingStore.blend` the toilet, tap and shower are stand-ins for the devices

## 0.9.15: brighter chrome and gold (28 Dec, built by Claude, not yet tested in game)
- In game (28 Dec): chrome looked glossy black in the fitting room. Likely cause: pure metal shows only reflections, and the room has no reflection probe
- Chrome is now (0.92, 0.94, 0.97), metal 0.80, roughness 0.24 (was metal 1.0, roughness 0.09). Gold is now (0.95, 0.68, 0.28), 0.80, 0.26 (was 1.0, 0.16). White and black unchanged
- No probe added: it needs a reflection image made for the room. Try it only if chrome is still too dark
- **Every build must use `mannequins\FashionHouse_Mannequins.archive`** from the repo, not the copy in an older zip
- Package is 0.9.13 plus this; Gemini's 0.9.14 was in progress at the time

## 0.9.16: floor step and the sunk person outside (28 Dec, built by Claude, not yet tested in game)
- Built on Gemini's 0.9.14, so it has everything so far. Scripts unchanged
- **Floor step (user's screenshot, 28 Dec):** the fitting room floor is 12 mm higher since 0.9.9. The showroom's last 3 m of floor (y 22.82 to 25.82) now rise by 12 mm (`TILT` in `layout.py`), so both sides meet. **In game (user, 29 Dec 15:22): line gone**
- **People sunk in the pavement outside:** a base-game `worldAISpotNode` (node 2 in `exterior_-37_0_0_0`, workspot `generic__stand_ground__wait__01`, facing the shop) sits at (-2345.506, 15.287, 12.621); the pavement there is at z 12.768. Raised with `nodeMutations` in `FashionHouse.archive.xl`. The position from the user's screenshot agrees to about 1 m
- The crowd data (`worldTrafficCompiledNode` in `exterior_-10_-1_0_2`) keeps its own copy of the old position. If people still stand sunk, delete node 2 instead
- The lips icon over some of them comes from the mod Night City Delights (`hotscenes`), which marks joytoys already standing there

## Mannequins (built by Claude 27 Dec, seen working in game 28 Dec)
- `release\FashionHouse_Mannequins_v1.zip`: female and male, smooth closed heads, finishes `white`, `black`, `chrome`, `gold`. Notes: `mannequins\MANNEQUINS_README.md`; source in `mannequins\source`
- Records: `Character.FashionHouse_Mannequin_Female` and `Character.FashionHouse_Mannequin_Male`
- The player chooses female or male for display (user, 27 Dec); the menu already has a FEM / MASC switch
- The script must stop hiding body parts by name, or it will hide the new heads
- The game's own `mannequin_real` models have no skeleton, so clothes cannot fit them

## Open
- Test 0.9.55, in this order: progress panel after Apply; tags in the clothes list; boots in window 1 seen from a distance; the new poses; put the turtleneck back on in the designer and Apply; restart and visit again (the visit without it went well in 0.9.49). Then turtlenecks and balaclavas, brand and tag pages without empty ones, painting heights, then pose kept on leaving the shop. Then person outside, modded clothes, outfits saved after a restart, turning the model, ESC
- Dress a mannequin with base-game and modded clothes
- Mannequin feet: heels look right in game (user, 29 Dec 15:22); "still needs work" on 30 Dec 15:28, see 0.9.51
- Test dressing an NPC with NPC Outfit Manager
- Choose who gets dressed: blank model, named characters or both
- Decide the store's boundaries and what to remove
- Choose name, style and layout
- Build the store menu
