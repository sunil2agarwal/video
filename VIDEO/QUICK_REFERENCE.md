# When You Have New Videos: Quick Reference

## What You Tell Me (ONE LINE per product)

```
productName, videoFileName.mp4, actionStartsAt_Xs, actionEndsAt_Xs
```

**Example:**
```
Angle Grinder, angle_grinder_demo.mp4, 8, 26
```

That's it. Everything else is automated.

---

## How to Find actionStart and actionEnd

1. **Open your video** in any player (YouTube, VLC, Windows Media Player, etc.)
2. **Find the main action:**
   - Pause/play and note the second when the main operation **STARTS**
   - Example: At 8 seconds, the blade starts cutting

3. **Find where it ENDS:**
   - Note the second when the operation **FINISHES**
   - Example: At 26 seconds, the cut is complete

4. **Tell me:**
   ```
   Product Name, video_file.mp4, 8, 26
   ```

---

## Visual Timeline Example

```
TIME:  0s━━━━━━5s━━━━━━10s━━━━━━15s━━━━━━20s━━━━━━25s━━━━━━30s━━━━━━35s━━━━━━40s

VIDEO: [Setup] [      Machine ready          ] [CUTTING!!!!!] [Result] [Done]
              actionStart=8                    actionEnd=26
```

**Your CSV entry:**
```
Angle Grinder, angle_grinder_demo.mp4, 8, 26
```

---

## Common Scenarios

### Scenario 1: Short, snappy operation
- Grinding starts: 3s
- Grinding ends: 15s
- **Entry:** `productName, video.mp4, 3, 15`

### Scenario 2: Long demo with setup
- Setup: 0-6s (skip this part)
- Main operation: 7-28s
- Cleanup: 29-40s (skip this too)
- **Entry:** `productName, video.mp4, 7, 28`

### Scenario 3: Single long continuous action
- Action starts: 5s
- Action ends: 35s (full product demo shown)
- **Entry:** `productName, video.mp4, 5, 35`

---

## Steps When You Have a New Product

1. **Create a folder** in `d:\OneDrive\Bot\VIDEO\` named after your product
   - Example: `d:\OneDrive\Bot\VIDEO\Bench Grinder\`

2. **Copy 2 standard clips** into that folder (ask if you need them):
   - `WhatsApp Video 2025-04-01 at 18.10.01.mp4`
   - `WhatsApp Video 2025-04-01 at 18.10.06.mp4`

3. **Add your product video** to the same folder:
   - `bench_grinder_demo.mp4`

4. **Watch the product video** and find when main action starts/ends

5. **Tell me ONE LINE:**
   ```
   Bench Grinder, bench_grinder_demo.mp4, 7, 32
   ```

6. **I add it to the batch config** and run the render

7. **Done!** Your reel is ready in that folder as `Bench_Grinder_Reel_Swastik_Machinery_Copn_v3.mp4`

---

## No Additional Info Needed!

You DON'T need to tell me:
- ✅ Font sizes (locked in)
- ✅ Text color (white + yellow, locked in)
- ✅ Captions (automatic: "Premium Quality", "In action", "Perfect result")
- ✅ Branding placement (top overlay, locked in)
- ✅ Video dimensions (1080x1920, locked in)
- ✅ Your shop name (uses: Swastik Machinery Copn)
- ✅ Phone (uses: 95151 55356)

**Just:** Product name + video file + action window. Done.

---

## Ready?

Once you have videos, send me:
```
Product Name, filename.mp4, startSecond, endSecond
```

I'll handle the rest! 🚀
