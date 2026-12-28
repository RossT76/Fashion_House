# Clothing store (started 27 Dec 2026)

- **Mod folder:** save everything for this mod in `N:\Mods\Cyberpunk 2077\Fashion House` (user, 27 Dec). A copy of these notes goes there as `clothing-store.md`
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

## 0.8.4: back wall moved in (28 Dec, built by Claude, not yet tested in game)
- A weapon vending kiosk is built into the back of the building, facing the alley (floor z 11.0, x -2322.80 outwards, y about 9.4 to 13.7). Its two machines came through the shop's back corner
- Back wall moved from x -2321.92 to -2323.0; last column of floor, ceiling and side walls trimmed to match, with the collision boxes; back pillars and two vases moved by the same 1.08 m. Keep the room west of x -2323.0
- `worldbuilder\FashionHouse_v1.json`, `build_archive.py` and `archive_build` updated to match; old copies in `backups\before_0.8.4`. `blender\ClothingStore.blend` is now synced to 0.8.4 as well (all 75 static meshes updated + 3 `529` window backdrop panels hidden)

## Mannequins (built by Claude 27 Dec, seen working in game 28 Dec)
- `release\FashionHouse_Mannequins_v1.zip`: female and male, smooth closed heads, finishes `white`, `black`, `chrome`, `gold`. Notes: `mannequins\MANNEQUINS_README.md`; source in `mannequins\source`
- Records: `Character.FashionHouse_Mannequin_Female` and `Character.FashionHouse_Mannequin_Male`
- The player chooses female or male for display (user, 27 Dec); the menu already has a FEM / MASC switch
- The script must stop hiding body parts by name, or it will hide the new heads
- The game's own `mannequin_real` models have no skeleton, so clothes cannot fit them

## Open
- Test 0.8.4: kiosk no longer shows, menu background visible
- Dress a mannequin with base-game and modded clothes
- Mannequin feet for heels and flat shoes
- Test dressing an NPC with NPC Outfit Manager
- Choose who gets dressed: blank model, named characters or both
- Decide the store's boundaries and what to remove
- Choose name, style and layout
- Build the store menu
