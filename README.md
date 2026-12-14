# ROB RUN: Mute the Mini Drill

Makes the Mini Drill's drilling sound in ROB RUN silent, so safes open without the noise. Only that one sound changes.

## Quick start (Windows)

1. **Download** this kit: click the green **Code** button, then **Download ZIP**, and unzip it anywhere.
2. **Close ROB RUN.**
3. Double-click **`Mute Mini Drill.cmd`**.
4. When it says **"Done: the Mini Drill is now silent."**, start the game.

To get the sound back, double-click **`Restore Mini Drill.cmd`**.

**Windows warnings:** Windows may say it protected your PC, or show a security warning, because the file came from the internet. Click **More info**, then **Run anyway** (or **Run**). The kit only uses Windows PowerShell, which comes with Windows, so you don't need to install anything.

---

## Doing it by hand (no scripts)

1. Close ROB RUN.
2. Press **Win + R**, paste the line below, and press **Enter**:
   ```
   %USERPROFILE%\AppData\LocalLow\Kefir\ROB RUN\Media
   ```
3. Find **`343156663.wem`** and copy it somewhere safe. This is your backup.
4. Copy **`silent/343156663.wem`** from this kit into that folder and choose **Replace the file in the destination**.
5. **Leave `343156663.wem.md5` alone.** Don't delete it or replace it.

To undo, copy your backup back into the folder.

The ready-made silent file was made from the game version of December 2026. If a game update changes the Mini Drill sound, use the **Quick start** script instead, because it builds a fresh silent copy from whatever version you have.
