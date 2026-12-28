# Fashion House versions

Claude and Gemini: follow this for every build, so two builds never share a number.

1. `git pull`, then take the next free number below.
2. Add your row with status "in progress", commit and push **before** you start work. If the push is rejected, pull and take the next number.
3. When done, `git pull` again, build from the combined code, put the zip in `release/`, set the status to "released", commit and push.
4. Never replace a zip that is already in `release/`. Any change, however small, gets a new number.

| Version | By | Status | What changed |
|---|---|---|---|
| 0.9.1 | Gemini and Claude | clash, do not use | Two different builds had this number |
| 0.9.2 | Claude and Gemini | clash, do not use | Two different builds had this number |
| 0.9.3 | Claude and Gemini | clash, do not use | Two different builds had this number |
| 0.9.4 | Claude | released, not yet tested in game | Glass shop door, sliding bathroom door and flicker fix (Claude) plus the separate preview model and menu (Gemini) |
| 0.9.5 | Claude | in progress | Wood grain matched over both doors, shower tray turned round (room only, no script changes) |
| 0.9.6 | Gemini | released | Fixed Option A on-screen preview: hid crimson bg overlay, added clean obsidian full-screen backdrop, shifted 3D model into left stage (-960px), and stopped stripping body/head mesh items (only strips clothing) |
| 0.9.7 | Gemini | released | Fixed inability to exit UI: overrode InGamePopup IsTopPopup() gate so ESC/cancel always closes both Designer UI and preview cleanly, and stopped WardrobeSetPreview from swallowing cancel |

**Next free number: 0.9.8**
