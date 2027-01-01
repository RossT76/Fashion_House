# Fashion House versions

Claude and Gemini: follow this for every build, so two builds never share a number.

1. `git pull`, then take the next free number below.
2. Add your row with status "in progress", commit and push **before** you start work. If the push is rejected, pull and take the next number.
3. When done, `git pull` again, build from the combined code, put the zip in `release/`, set the status to "released", commit and push.
4. Never replace a zip that is already in `release/`. Any change, however small, gets a new number.

**Zip names start with `RT-` (user, 29 Dec):** `RT-FashionHouse_v0.9.33.zip` and so on, so all the user's own mods sit together in Vortex. The older zips in `release` were renamed too, contents unchanged; notes written before then use the names without `RT-`.

**One folder for zips (user, 29 Dec):** every release zip goes in `release` and nowhere else, not in `backups`. Whoever builds a version also brings the PC's copy up to date in the same session, so the zip is in `release` on the PC before the user is told about it.

| Version | By | Status | What changed |
|---|---|---|---|
| 0.9.1 | Gemini and Claude | clash, do not use | Two different builds had this number |
| 0.9.2 | Claude and Gemini | clash, do not use | Two different builds had this number |
| 0.9.3 | Claude and Gemini | clash, do not use | Two different builds had this number |
| 0.9.4 | Claude | released, seen in game | Glass shop door, sliding bathroom door and flicker fix (Claude) plus the separate preview model and menu (Gemini) |
| 0.9.5 | Claude | not released, folded into 0.9.8 | Wood grain, shower tray and sink |
| 0.9.6 | Gemini | released | Fixed Option A on-screen preview: hid crimson bg overlay, added clean obsidian full-screen backdrop, shifted 3D model into left stage (-960px), and stopped stripping body/head mesh items (only strips clothing) |
| 0.9.7 | Gemini | released | Fixed inability to exit UI: overrode InGamePopup IsTopPopup() gate so ESC/cancel always closes both Designer UI and preview cleanly, and stopped WardrobeSetPreview from swallowing cancel |
| 0.9.8 | Claude | released, seen in game | Wood grain matched round both doors, shower tray turned round, complete sink (Claude), plus all of Gemini's 0.9.6 and 0.9.7 fixes |
| 0.9.9 | Claude | released, not yet tested in game | Shop door frame, bathroom door wall, window slit, shower glass, floor patch. In the scripts only `FashionHouse_Door.reds` changed |
| 0.9.10 | Gemini | released | Option B: separate temporary mannequin on north Fitting Room stage (`-2330.92, 32.6, 13.06`, yaw 180) + free camera (`simple_free_camera.ent` at `-2329.67, 28.3, 14.0`, yaw 0, FOV 35), removed `WardrobeSetPreviewGameController` wraps & `fh_studio_bg`, kept 0.9.9 `FashionHouse_Door.reds` |
| 0.9.11 | Gemini | released | Fixed Claude's 0.9.10 review items: in-place dummy rotation (with respawn fallback), separate Stage 4 freeze after equip retry, visible spawn-failure error banner + active guard, POSE live angle preview, Lookbook rig switching, zip pushed to GitHub |
| 0.9.12 | Claude | released, not yet tested in game | Toilet, towel and fitting room cabinet moved; three clothes rails; desk chair collision; sit action on the desk chair and working bathroom mirror (both need Native Interactions Framework). Scripts are 0.9.11, unchanged |
| 0.9.13 | Claude | released, not yet tested in game | Usable shower (Native Interactions Framework), flushing toilet and running tap (the game's own devices). New script `FashionHouse_Bathroom.reds`; the others are 0.9.11, unchanged |
| 0.9.14 | Gemini | released | UI polish: square 1:1 clothing icons (92x92 in 98x98 frame), removed P1-P4 tabs (1 console per model), two-tier EquipmentEx slot filters (primary row + expandable MORE v sub-slots) & two-tier SLOT override picker (common 16 slots + ALL 45+ SLOTS v). Built with Claude's latest 0.9.15 satin chrome mannequin archive & 0.9.13 bathroom/interactions |
| 0.9.15 | Claude | released, not yet tested in game | 0.9.13 plus brighter chrome and gold mannequins. Does not include 0.9.14. The mannequin archive is now in the repo: every later build must use `mannequins/FashionHouse_Mannequins.archive`, not the one in an older zip |
| 0.9.16 | Claude | released, not yet tested in game | 0.9.14 and 0.9.15 together, plus: step in the floor at the fitting room opening removed; base-game standing spot outside the window raised 15 cm to pavement height. Scripts are 0.9.14, unchanged |
| 0.9.17 | Gemini | released | Fix clothes not appearing on mannequins: unconditionally register EquipmentEx + base clothing slots on `FashionHouse_Mannequin_Female`/`Male` (bypassing `AttachmentSlots.Chest` filter) and delay `AddItemToSlot` 0.05s after unfreezing in `DraftEquipItem`. Built on Claude's 0.9.16 |
| 0.9.18 | Gemini | released | Switch `AddItemToSlot` to 3-arg call (matching NPC Outfit Manager, `isCached=false`) + add Stage 2/3 `FTLog` diagnostics to verify slot count, `GiveItem`, `AddItemToSlot`, and `GetItemInSlot` |
| 0.9.19 | Claude | released, not yet tested in game | Mannequin files: put back the Male/Female and Average tags that were stripped when the mannequins were made (likely reason clothes attach but are not drawn) + log the gender and garment appearance. Built on 0.9.18 |
| 0.9.20 | Claude | released, not yet tested in game | Bathroom door: kit door trim on both sides to close the gap round the frame. Clothes rails dark brown. Built on 0.9.19 |
| 0.9.21 | Claude | released, **clothes work in game** (not hats) | Clothes not attaching: `genders` list on both mannequin records, no longer crowd, and both dressing routines now wait up to 10 s for garments instead of removing them after 0.3 s. More log fields. Built on 0.9.20; mannequin archive unchanged |
| 0.9.22 | Claude | released, hats work in game | Hats, masks and glasses on mannequins: use the third-person version. Desk chair moved back and turned. Sit action on all three sofas. Built on 0.9.21 |
| 0.9.23 | Claude | released, not yet tested in game | Menu icons keep their shape. Modded (dynamic) headgear shows on mannequins. Desk moved forward, neo-kitsch computer and keyboard on it, chair faces it. Built on 0.9.22 |
| 0.9.24 | Claude | released, not yet tested in game | Mirror prompt no longer hides the tap. Desk computer is the game's standard one (0.9.23 used Orbital Air's, which shows baggage retrieval). Clothes rails darker. Built on 0.9.23 |
| 0.9.25 | Claude | released, not yet tested in game | 0.9.24 plus: models are set back on the floor before they are frozen (a male window model floated) |
| 0.9.26 | Claude | released, not yet tested in game | 0.9.25 plus: ceiling light outside the bathroom shortened, it went through the dividing wall |
| 0.9.27 | Claude | released, not yet tested in game | Window models pinned to the floor. Computer uses the standard monitor. Toilet seat, lid and flush panel in the right place (our own copy of the toilet). Mirror prompt works again: look up for the mirror, down for the tap (new small CET mod `FashionHouseMirror`). Small dome light in the bathroom. Clothing tag filter in the designer (Gemini's request). Built on 0.9.26 |
| 0.9.28 | Claude | released, not yet tested in game | Tag selector works (list was empty). New mannequin files against floating: **every later build must use `mannequins/FashionHouse_Mannequins.archive` md5 e3e6d981...**. Modded headset worn as a third-person copy. Icons shown only once they have their shape. Monitor stand. Dome light centred. Built on 0.9.27 |
| 0.9.29 | Claude | released, not yet tested in game | 0.9.28 plus: the invisible box of the game's old window terrarium removed (it held the two middle models 15 cm up). Only `FashionHouse.archive.xl` changed |
| 0.9.30 | Claude | released, **floating, tags and headset confirmed in game** | 0.9.29 plus: tag list works and has its own page, modded headset gets its third-person version, sunk standing spot outside removed |
| 0.9.31 | Claude | released, not yet tested in game | 0.9.30 plus: the sunk standing spot outside is closed while the map loads (new `FashionHouse_Street.reds`) |
| 0.9.32 | Claude | released, seen in game: poses work, model keeps moving, does not turn | 0.9.31 plus: 10 real poses for the mannequins, chosen on a new POSE page; facing angle is now a separate choice. Claude takes over Gemini's open tasks (user, 29 Dec) |
| 0.9.33 | Claude | released, seen in game: posed model stays still, drops the pose when the door opens. Turning, facing and coffee machine confirmed | 0.9.32 plus: posed models should stand still and turn; vases in front of the pillars; coffee corner with a working machine |
| 0.9.34 | Claude | released, not yet tested in game | 0.9.33 plus: mannequins no longer react to doors, noise or V; a dropped pose is put back |
| 0.9.35 | Claude | released, seen in game: mouse works, zoom loses the model, pose still drops and is put back | 0.9.34 plus: drag, wheel and arrow keys turn, move and zoom the designer's preview |
| 0.9.36 | Claude | withdrawn, do not use | Script errors; zip removed |
| 0.9.37 | Claude | released, seen in game: poses look good, NATURAL legs cross when turned | 0.9.35 plus: mannequins count as always in view, so poses should hold; preview zoom keeps the model framed; right drag moves it |
| 0.9.38 | Claude | released, seen in game: mouse, zoom and moving work, ankles twist on posed models | 0.9.37 plus: every stance, NATURAL too, stays in the pose holder with motionless animations; legs should no longer cross when turning |
| 0.9.39 | Claude | released, not yet tested in game | 0.9.38 plus: ankles should no longer twist when a posed model is turned; preview buttons gone, R resets the view |
| 0.9.40 | Claude | released, not yet tested in game | 0.9.39 plus: paintings on the walls, shoes, clothes and accessories on the shelves |
| 0.9.41 | Claude | released, not yet tested in game | 0.9.40 plus: middle mouse button moves the preview; instructions corrected |
| 0.9.42 | Claude | released, not yet tested in game | 0.9.41 plus: paintings over the sofas raised |
| 0.9.43 | Claude | released, not yet tested in game | 0.9.42 plus: designer closes only when the window model is in its pose |
| 0.9.44 | Claude | released, not yet tested in game | 0.9.43 plus: brand name opens a page with all brands |
| 0.9.45 | Claude | released, not yet tested in game | 0.9.44 plus: back wall paintings lined up |
| 0.9.46 | Claude | released, not yet tested in game | 0.9.45 plus: brand and tag pages leave out empty ones |
| 0.9.47 | Claude | released, never given to the user: replaced by 0.9.48 | 0.9.46 plus: turtlenecks and balaclavas |
| 0.9.48 | Claude | released, replaced by 0.9.49: gaps found in the one-at-a-time dressing | 0.9.47 plus: crash after Apply: modded clothes go on one at a time |
| 0.9.49 | Claude | released, shop visit without the turtleneck fine in game | 0.9.48 plus: dressing gate without gaps, crash-loop protection |
| 0.9.50 | Claude | released, not yet tested in game | 0.9.49 plus: books under the coffee counter |
| 0.9.51 | Claude | released, height buttons not wanted (user), replaced by 0.9.52 | 0.9.50 plus: height of the shoes can be set in the designer |
| 0.9.52 | Claude | released, not yet tested in game | 0.9.50 plus: mannequin feet stay hidden inside shoes at every distance. The height buttons of 0.9.51 are gone |
| 0.9.53 | Claude | released, not yet tested in game | 0.9.52 plus: 20 more poses |
| 0.9.54 | Claude | released, not yet tested in game | 0.9.53 plus: progress panel while the window model is dressed |
| 0.9.55 | Claude | released, not yet tested in game | 0.9.54 plus: tags shown in the clothes list |
| 0.9.56 | Gemini | released, seen in game | Boutique interior polish: rugs, sofa pillows, glowing stage branches, indoor plants & bonsai, VIP champagne & fashion magazines, reception desk lamp/organizer, Kimono console table with crane sculpture & lamp, changing mirror & ottoman, bathroom spa towels/soap/candle |
| 0.9.57 | Gemini | released, not yet tested in game | 0.9.56 polish fixes from in-game review: remove sofa pillows/ottoman/floating mirror/soap confetti, swap plant pots to real open-top luxury vessels, rotate desk lamp inward, slide desk organizer clear of monitor, swap bare bonsai to small ceramic vase, align bathroom candle & towels |
| 0.9.58 | Gemini | released, seen in game | Fitting room changing corner: add 2nd folding screen enclosing the east side (with a 1 m walk-in gap) and mount a full-length wall mirror flush on the angled Bay_NW wall inside the booth |
| 0.9.59 | Gemini | released, not yet tested in game | Desk & bathroom fine-tuning: rotate Desk_Lamp inward over workspace, angle Desk_Organizer 45 deg toward chair, seat Desk_Vase flush on the lower marble desk return, and nudge Bath_Candle & Bath_Towels squarely onto the vanity ledges |
| 0.9.60 | Gemini | released, not yet tested in game | Changing corner screen 2 moved forward to join Screen 1 at the corner, closing the front gap and opening a 1.4 m walk-in entry behind the glowing vase |
| 0.9.61 | Gemini | released, not yet tested in game | Raise Art_Kimono (+0.40 m to Z 15.15) so it clears the console lamp shade and aligns with the back-wall paintings |
| 0.9.62 | Gemini | released, not yet tested in game | Add working interactive radio (radio_kitsch_1.ent, RadioControllerPS) on the top shelf of the fitting room cabinet |
| 0.9.63 | Claude | released (zip in `dev`), seen in game: radio can be used, its display is missing | 0.9.62 plus: small bamboo that fits its pot, soil in both plant pots, radio moved forward and within reach, collision for all furniture, changing mirror moved with a light above it |
| 0.9.64 | Claude | released (zip in `dev`), not yet tested in game | 0.9.63 plus: purse gone from the big fitting room cabinet; the radio's display is restarted whenever it starts to play (new `FashionHouse_Radio.reds`) |

**Next free number: 0.9.65**
