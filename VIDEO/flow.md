# Project Flow — Swastik Machinery Reel Automation

```
┌─────────────────────────────────────────────────────────────────┐
│                     NEW PRODUCT ADDED                           │
│          e.g. "Plastic blow moulding automatic" folder          │
│              with raw WhatsApp video clips inside               │
└───────────────────────────┬─────────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────────┐
│                  STEP 1 — INSPECT FOOTAGE                       │
│                                                                 │
│   Run: extract_action_frames.ps1 -Product "product name"        │
│                                                                 │
│   ┌─────────────────────────────────────────────────────┐       │
│   │  ffmpeg extracts 1 frame every 2 seconds            │       │
│   │  Saves to  product_folder/action_frames/            │       │
│   │  frame_0001.jpg = 0s                                │       │
│   │  frame_0002.jpg = 2s                                │       │
│   │  frame_0003.jpg = 4s  ... etc                       │       │
│   └─────────────────────────────────────────────────────┘       │
│                                                                 │
│   You open the frames and note:                                 │
│   "Machine action visible from frame_0013(24s) to frame_0017"  │
└───────────────────────────┬─────────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────────┐
│                  STEP 2 — CONFIG ENTRY                          │
│                                                                 │
│   Open: batch_reel_config.csv                                   │
│                                                                 │
│   Add one line:                                                 │
│   ┌──────────────────────────────────────────────────────────┐  │
│   │ productName  , videoFile , actionStart , actionEnd , ... │  │
│   │ Pipe Cutter  , clip.mp4  ,     8       ,    38      , .. │  │
│   │ Blow Molder  , clip.mp4  ,     5       ,    25      , .. │  │
│   └──────────────────────────────────────────────────────────┘  │
│                                                                 │
│   That's all the human work needed per product.                 │
└───────────────────────────┬─────────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────────┐
│                STEP 3 — BATCH RENDER                            │
│                                                                 │
│   Run: batch_render.ps1                                         │
│                                                                 │
│   Reads CSV → For each product row:                             │
│                                                                 │
│   ┌──────────────┐    ┌───────────────────────────────────┐     │
│   │ Find folder  │───▶│ Auto-select 3 clips               │     │
│   │ by name      │    │  Clip 1 → shortest/first video    │     │
│   └──────────────┘    │  Clip 2 → second video            │     │
│                       │  Clip 3 → action video (longest   │     │
│                       │           or matched by name)     │     │
│                       └────────────────┬──────────────────┘     │
│                                        │                        │
│                                        ▼                        │
│                       ┌───────────────────────────────────┐     │
│                       │ ffmpeg filter_complex pipeline     │     │
│                       │                                   │     │
│                       │  Clip1 [0→3s]   ──────────────┐   │     │
│                       │  Clip2 [1→10s]  ──────────────┤   │     │
│                       │  Clip3 [action] ──────────────┤   │     │
│                       │                               │   │     │
│                       │  Each clip:                   │   │     │
│                       │  ┌─────────────────────────┐  │   │     │
│                       │  │ Scale to 1080x1920       │  │   │     │
│                       │  │ Blurred bg + sharp fg    │  │   │     │
│                       │  │ Overlay centered         │  │   │     │
│                       │  └─────────────────────────┘  │   │     │
│                       │                               ▼   │     │
│                       │         concat(3 clips) ──────────┤   │     │
│                       └────────────────┬──────────────────┘     │
│                                        │                        │
│                         ┌─────────────▼──────────────┐         │
│                         │    TEXT OVERLAYS            │         │
│                         │                             │         │
│                         │  Top-left (always visible): │         │
│                         │   Shop name  (white)        │         │
│                         │   Phone no.  (yellow)       │         │
│                         │                             │         │
│                         │  Centre (timed captions):   │         │
│                         │   t=0-2s  : Hook headline   │         │
│                         │   t=3-9s  : Product name    │         │
│                         │   t=12-18s: Ready caption   │         │
│                         │   t=18-?s : IN ACTION (🟡)  │         │
│                         │   t=?-end : Result caption  │         │
│                         │                             │         │
│                         │  End card (last 3s):        │         │
│                         │   Dark overlay              │         │
│                         │   Shop name centred         │         │
│                         │   Phone (yellow)            │         │
│                         │   "Enquire Now"             │         │
│                         └─────────────┬───────────────┘         │
│                                       │                         │
│                         ┌─────────────▼──────────────┐         │
│                         │    AUDIO MIX                │         │
│                         │                             │         │
│                         │  Original machine audio 70% │         │
│                         │       +                     │         │
│                         │  bg_music.mp3          30%  │         │
│                         │  (looped to match reel      │         │
│                         │   duration if needed)       │         │
│                         └─────────────┬───────────────┘         │
│                                       │                         │
└───────────────────────────────────────┼─────────────────────────┘
                                        │
                                        ▼
┌─────────────────────────────────────────────────────────────────┐
│                     OUTPUT FILE                                 │
│                                                                 │
│   ProductName_Reel_ShopName_v4.mp4                              │
│   saved inside the product folder                               │
│                                                                 │
│   Format : 1080 x 1920  (9:16 vertical)                         │
│   FPS    : 30                                                   │
│   Codec  : H.264 (CRF 20)  |  AAC 160kb/s                      │
│   Flag   : faststart (streams on mobile instantly)             │
└───────────────────────────┬─────────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────────┐
│                STEP 4 — OPTIONAL AUTO POST                      │
│                                                                 │
│   If postEnabled=TRUE in batch_reel_config.csv                  │
│                                                                 │
│   batch_render.ps1 calls post_to_instagram.ps1                  │
│                                                                 │
│   ┌──────────────────────────────────────────────────────────┐  │
│   │ Reuse saved Chrome Instagram session                    │  │
│   │ Upload rendered reel                                    │  │
│   │ Paste caption + hashtags                                │  │
│   │ Record status in .instagram-post-state.json             │  │
│   └──────────────────────────────────────────────────────────┘  │
└───────────────────────────┬─────────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────────┐
│                  REPEAT FOR NEXT PRODUCT                        │
│                                                                 │
│   batch_render.ps1 loops through all CSV rows automatically.    │
│   50 products = 50 reels rendered in one command.               │
│                                                                 │
│   SUMMARY printed at end:                                       │
│   ✅ Render: 2 Success | ❌ 0 Failed                             │
│   ✅ Instagram: 1 Posted | ⏭️ 1 Skipped | ❌ 0 Failed            │
└─────────────────────────────────────────────────────────────────┘
```

---

## Files in This System

```
d:\OneDrive\Bot\VIDEO\
│
├── batch_reel_config.csv          ← One line per product (human edits this)
├── batch_render.ps1               ← Main automation script
├── extract_action_frames.ps1      ← Helper: inspect footage before adding to CSV
├── bg_music.mp3                   ← Background music (royalty-free)
│
├── Pipe Cutter pnematic\
│   ├── WhatsApp Video *.mp4       ← Raw source clips
│   ├── action_frames\             ← Preview frames (generated by helper)
│   └── Pipe_Cutter_Reel_*_v4.mp4 ← Final output reel
│
└── Plastic blow moulding automatic\
    ├── WhatsApp Video *.mp4
    ├── action_frames\
    └── Plastic_blow_*_v4.mp4
```

---

## Workflow Summary (3 steps per new product)

```
  Add video folder
        │
        ▼
  Run extract_action_frames.ps1  →  view frames  →  note timestamps
        │
        ▼
  Add 1 line to batch_reel_config.csv
        │
        ▼
      Run batch_render.ps1  →  reel ready to post or auto-posted
```
