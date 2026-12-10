# ROB RUN: Mute the Mini Drill

The Mini Drill in ROB RUN plays a loud drilling loop for the whole 60, 90 or 120 seconds it takes to open a safe. This kit makes that one sound silent. Nothing else in the game changes.

- Only one file changes: the Mini Drill sound in the game's sound cache folder.
- The game's install folder is never touched.
- The silent file is the same size and length as the original, so the game treats it as normal.
- Your original sound is backed up, and you can put it back with one click.

> Unofficial fan-made tool. Not affiliated with or endorsed by Kefir. Use at your own risk.

---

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

---

## After a game update

Updates can bring the sound back. If you hear the drill again, run **`Mute Mini Drill.cmd`** again. If the sound is already muted, the script just says so.

---

## FAQ

**Does this get me in trouble with the anti-cheat?**
The kit only changes a file in your user folder (`AppData\LocalLow`). That folder is where the game keeps the sounds it downloads, not where the game is installed. Changing files in the game's install folder does trigger the anti-cheat file repair, which is why this kit only mutes the Mini Drill. Still, use it at your own risk.

**Can it mute the Heavy Drill or the Glass Cutter too?**
No. Those sounds are packed inside the game's install files, and the anti-cheat repairs any changes to those.

**How does it make the sound silent?**
The sound is a Wwise Vorbis file. The script keeps the file's header, codebooks, seek table and every audio packet's size. It only clears the flags that tell the decoder there is sound in each packet. The result is the same size and the same length (29.75 seconds), but it plays as digital silence. Nothing is re-encoded.

**Why leave the `.md5` file alone?**
The game compares that file with what it expects. If it's left as it was, the game keeps treating its copy of the sound as up to date and doesn't download it again.

**It says it can't find the sound file.**
Start the game once and let it load fully, because it downloads its sounds on the first start. Then close it and run the kit again.

**I play on Linux / Steam Deck (Proton).**
The scripts are Windows-only. Use the **by hand** steps, or run the Python version, `python3 tools/silence_wem.py 343156663.wem silent.wem`. Under Proton, the sound folder is usually:
```
~/.local/share/Steam/steamapps/compatdata/4262460/pfx/drive_c/users/steamuser/AppData/LocalLow/Kefir/ROB RUN/Media
```

---

## What's in the kit

| File | What it does |
|---|---|
| `Mute Mini Drill.cmd` | Double-click to mute. It backs up the original into `backup/` first. |
| `Restore Mini Drill.cmd` | Double-click to put the original back from `backup/`. |
| `src/Mute-MiniDrill.ps1` | The script the two `.cmd` files run. |
| `src/Silence-Wem.ps1` | Makes a silent copy of a `.wem` sound file, in PowerShell. |
| `silent/343156663.wem` | The ready-made silent Mini Drill, for doing it by hand. |
| `tools/silence_wem.py` | The same silencer in Python, for other systems. It gives byte-for-byte the same result. |
