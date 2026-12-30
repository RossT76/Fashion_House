# Fashion House mannequins v1 (built by Claude, 27 Dec 2026)

Status: files built and read back; NOT yet tested in game.

## What is in the zip
- `archive/pc/mod/FashionHouse_Mannequins.archive`: models, materials, .app and .ent files in `fashion_house\mannequins\`
- `r6/tweaks/FashionHouse/FashionHouse_Mannequins.yaml`: two character records

| Record | Body |
|---|---|
| `Character.FashionHouse_Mannequin_Female` | female average |
| `Character.FashionHouse_Mannequin_Male` | male average |

Finishes (`appearanceName`): `white`, `black`, `chrome`, `gold`. Colours are in the four `.mi` files.

## How they are made
- Body: the game's own average NPC body model with its skeleton, clothing-fit data and distance versions kept; only the materials changed
- Head: new, smooth and featureless; its bottom ring matches the body's neck ring
- No hair, face, eyes or default clothes, so nothing needs hiding
- Components use the names `t0_000_pwa_base__full` / `t0_000_pma_base__full` and `h0_000_pwa_c__basehead` / `h0_000_pma_c__basehead`, so ArchiveXL's hide tags on modded clothes should work on them. Do not rename them

## Changes needed in FashionHouse_Mannequins.reds (0.6.2)
1. In `SpawnMannequin`:
   ```
   spec.recordID = m.isMale ? t"Character.FashionHouse_Mannequin_Male" : t"Character.FashionHouse_Mannequin_Female";
   spec.appearanceName = n"white"; // or the finish the player picked
   ```
   `Character.NightlifeMan`, used for the male now, is not in World Builder's record list, which has `Character.NightlifeMale`. The male option probably never spawned
2. Remove `RecordBaseCompsToHide`, `HideRecordedBaseComps` and `baseHiddenComps`. They would hide the new head, because its name contains "head"
3. Freeze with `SetIndividualTimeDilation` only once the standing idle has settled
4. Changing female/male must despawn and respawn, because it is a different skeleton
5. Optional: save a finish per mannequin and offer it in the menu beside FEM / MASC

## Known limits
- v1 has one foot shape each: the female heel is raised about 5 cm, the male foot is flat. Since 0.9.52 the bodies have one version for every distance (`source/one_lod.py`), so that `hide_Feet` and the like work from afar
- ArchiveXL gives V extra lower legs for shoes tagged `HighHeels` or `FlatShoes` (`l0_000_pwa_base__high_heels`, `l0_000_pwa_base__flat_shoes`) and hides sections 5, 6 and 7 of the body. Plan for v2: add matching lower legs with those names and switch them from the shoe's tag. Male versions of these models still need checking
- Clothes made for a custom V body can still clip
