# Automated Reel Batch Processor

## How It Works

Once you have new product videos, you only need to add ONE LINE to the config file. Everything else is automated.

## Quick Start

### Step 1: Organize Your Video Folder

Create a folder for each product (e.g., `Angle Grinder`, `Drill Press`, etc.) inside `d:\OneDrive\Bot\VIDEO\`

Each folder must contain **three source videos**:
- `WhatsApp Video 2025-04-01 at 18.10.01.mp4` (intro/setup, ~4s)
- `WhatsApp Video 2025-04-01 at 18.10.06.mp4` (operation, ~13s)
- `[Your main product video].mp4` (the new product demo clip)

**Example structure:**
```
d:\OneDrive\Bot\VIDEO\
├── Pipe Cutter pnematic/
│   ├── WhatsApp Video 2025-04-01 at 18.10.01.mp4
│   ├── WhatsApp Video 2025-04-01 at 18.10.06.mp4
│   └── WhatsApp Video 2025-04-22 at 15.48.29.mp4
├── Angle Grinder/
│   ├── WhatsApp Video 2025-04-01 at 18.10.01.mp4
│   ├── WhatsApp Video 2025-04-01 at 18.10.06.mp4
│   └── angle_grinder_demo.mp4
├── batch_reel_config.csv
└── batch_render.ps1
```

### Step 2: Add Product to Config

Edit **`batch_reel_config.csv`** and add ONE line per product:

```csv
productName,videoFile,actionStart,actionEnd,shopName,phoneNumber,postEnabled,instagramCaption,instagramHashtags,instagramAccount
Pipe Cutter,WhatsApp Video 2025-04-22 at 15.48.29.mp4,8,38,Swastik Machinery Copn,95151 55356,TRUE,"Pipe Cutter Pneumatic Machine in action.","#pipecutter #pneumaticmachine",main
Angle Grinder,angle_grinder_demo.mp4,10,25,Swastik Machinery Copn,95151 55356,FALSE,,,main
Drill Press,drill_press_demo.mp4,5,28,Swastik Machinery Copn,95151 55356,FALSE,,,main
```

**Column definitions:**
- `productName`: Folder name inside `d:\OneDrive\Bot\VIDEO\`
- `videoFile`: Your main product video filename (inside the product folder)
- `actionStart`: Main action starts at this second (where cutting/operation begins)
- `actionEnd`: Main action ends at this second (where product is done operating)
- `shopName`: Your shop name (will appear on-screen)
- `phoneNumber`: Your contact number (will appear on-screen)
- `postEnabled`: Set `TRUE` to auto-upload the finished reel to Instagram after rendering
- `instagramCaption`: Optional caption body. If blank, a default sales caption is generated.
- `instagramHashtags`: Optional hashtags appended to the caption
- `instagramAccount`: Label for the target account in the post history file

**How to find actionStart/actionEnd:**
1. Open your video in a player
2. Scrub through and find when the main action (cutting/drilling/operating) starts — note that second
3. Find when it ends — note that second
4. Enter both numbers in the CSV

**Example:**
- Video is 40 seconds long
- Cutting starts at 6 seconds (actionStart=6)
- Cutting finishes at 32 seconds (actionEnd=32)
- Entry: `Pipe Cutter,WhatsApp Video 2025-04-22.mp4,6,32,Swastik Machinery Copn,95151 55356`

### Step 3: Run Batch Render

Open PowerShell and run:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
& "d:\OneDrive\Bot\VIDEO\batch_render.ps1"
```

**What happens:**
- Reads all rows in `batch_reel_config.csv`
- For each product:
  - Finds the folder and video files
  - Validates all source files exist
  - Renders a complete 30-45 second reel with your branding
  - If `postEnabled=TRUE`, uploads the finished reel to Instagram using the saved Chrome session
  - Saves as `[ProductName]_Reel_Swastik_Machinery_Copn_v3.mp4`
- Shows success/failure summary at the end

### Step 3A: Save Instagram Login Once

Before the first auto-post, install dependencies and save an Instagram session:

```powershell
Set-Location "d:\OneDrive\Bot\VIDEO"
npm install
& ".\post_to_instagram.ps1" -SetupLogin
```

This opens Chrome with a dedicated local profile in `.instagram-session`. Sign in to Instagram manually, then close the browser window. Future uploads reuse that saved session.

## Output Files

All output reels are saved **inside each product folder**:
- `Pipe_Cutter_Reel_Swastik_Machinery_Copn_v3.mp4`
- `Angle_Grinder_Reel_Swastik_Machinery_Copn_v3.mp4`
- etc.

## What's Locked In (No Customization Needed)

✅ **Automatic:**
- 9:16 vertical format (Reels/Shorts ready)
- Top-overlay branding (your shop name + number)
- Hinglish-style captions ("Premium Quality", "In action", "Perfect result")
- Fast-cut pacing with 30fps
- Yellow/white text with shadow for readability
- End card CTA (last 3 seconds)
- H.264 compression, 160kb/s audio

## Troubleshooting

**❌ "Folder not found"**
→ Make sure your product folder exists in `d:\OneDrive\Bot\VIDEO\`

**❌ "Missing source files"**
→ Check that all three source videos are in the product folder with exact filenames

**❌ "ffmpeg not found"**
→ Run the main `build_reel.ps1` first (it verifies ffmpeg installation)

**❌ Render is slow**
→ Normal, takes 30-40 seconds per reel (2-minute overall for 3 products)

**❌ Instagram says login required**
→ Run `& ".\post_to_instagram.ps1" -SetupLogin` again to refresh the saved Chrome session

**❌ Reel rendered but did not upload**
→ Check `.instagram-post-state.json` for the last upload state and rerun with `postEnabled=TRUE`

## Example: Adding Angle Grinder

**Folder structure:**
```
d:\OneDrive\Bot\VIDEO\Angle Grinder\
├── WhatsApp Video 2025-04-01 at 18.10.01.mp4
├── WhatsApp Video 2025-04-01 at 18.10.06.mp4
└── angle_grinder_cut.mp4
```

**Config entry:**
```
Angle Grinder,angle_grinder_cut.mp4,8,26,Swastik Machinery Copn,95151 55356
```

**Run:**
```
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass; & "d:\OneDrive\Bot\VIDEO\batch_render.ps1"
```

**Result:**
- `d:\OneDrive\Bot\VIDEO\Angle Grinder\Angle_Grinder_Reel_Swastik_Machinery_Copn_v3.mp4` ✅

---

## Future: Batch Processing 50+ Videos

Once you have all your videos ready:

1. Create folders for each product
2. Copy the two standard clips into **each folder** (or symlink them)
3. Add all product names + filenames + action windows to `batch_reel_config.csv`
4. Run `batch_render.ps1` once
5. **All 50 reels render overnight** — no additional instructions needed!

---

Questions? Just tell me the product name and I'll help debug.
