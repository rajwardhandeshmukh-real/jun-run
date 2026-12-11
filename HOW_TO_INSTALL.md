# JUN RUN: play it on your laptop, then on your TI-Nspire CX II-T

Everything here is free. You don't need the paid TI software.

## 1. Preview on your laptop

Double-click **`preview.html`**. It opens in your web browser and runs the same game code as the calculator file.
(It needs internet the first time, to load a small Lua player.)

- arrow keys = run / jump, **Enter** = start or jump, **Esc** = pause, **↓** = stop
- number keys 4 / 6 / 8 / 2 work too, like on the calculator

## 2. Put it on the calculator with n-link (free)

1. Download **`n-link_0.1.6_x64.dmg`** from https://github.com/lights0123/n-link/releases/latest
2. Open the .dmg and drag **n-link** into Applications.
3. Open n-link. The first time:
   - If macOS asks to install **Rosetta**, click Install. n-link is built for Intel Macs, and Rosetta lets it run on yours.
   - If macOS says it "cannot be opened", go to **System Settings → Privacy & Security**, scroll down, and click **Open Anyway**.
4. Turn the calculator on and plug it into the laptop with its USB cable.
5. In n-link, click your calculator to connect.
6. Drag **`JunRun.tns`** (from this folder) into the n-link window. It copies to the calculator.

## 3. Play on the calculator

1. Press **home → 2 (My Documents)**.
2. Open **JunRun**. The title screen appears.

| Action | Keys |
|---|---|
| Run | ◀ ▶ on the touchpad, or **4** / **6** |
| Jump | ▲, **8** or **enter** |
| Stop | ▼ or **2** |
| Pause | **esc** (press esc again to quit to the title) |
| Choose world (title) | ▲ ▼ |

Tip: tapping ◀ ▶ works better than holding them. The calculator only sends repeated presses, so Jun keeps running for a moment after each tap.

## If it won't open on the calculator

If it says the document needs a newer version, update the calculator's OS for free.
Download the OS from TI's website (search "TI-Nspire CX II OS download") and send it with n-link the same way.

## Changing the game

After editing **`jun_run.lua`**, run these commands in Terminal, in this folder (build `tools/luna` first from https://github.com/ndless-nspire/luna with `make`):

    ./tools/luna jun_run.lua JunRun.tns     # rebuild the calculator file
    sh tools/make_preview.sh                # rebuild preview.html
    luajit tests/run_tests.lua              # check every level can still be finished
