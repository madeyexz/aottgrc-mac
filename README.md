# AottgRC for macOS (patched)

Attack on Titan Tribute Game, RC mod (Unity 4.7.2, 2016), fixed to run on current macOS and Apple silicon (through Rosetta).

This repository is a personal copy. The game, its assets, the Unity engine and the Photon library belong to their owners.

## Run it

```bash
./setup.sh
open AottgRC.app
```

Keep the app out of `/Applications` (see "Risks").
Do not hold Option when you open the game. Option shows the resolution dialog, and that dialog crashes.

## What was fixed

| Problem | Fix |
| --- | --- |
| The app did not start ("Permission denied") | The zip lost the executable bit. `setup.sh` sets it, removes quarantine and signs the app ad hoc. |
| Crash at launch (SIGSEGV in `NSTableView` while closing the resolution dialog) | `setup.sh` sets `Screenmanager Press alt to display = 1`, so Unity skips the dialog. |
| Launch hangs on "quit unexpectedly – reopen windows?" | `setup.sh` clears the saved window state and sets `ApplePersistenceIgnoreState`. |
| Scroll-wheel reel in does nothing while you hold gas | Engine patch, below. |
| One wheel notch held reel in for only one frame | Game code patch, below. |

### Engine patch (`Contents/MacOS/AottgRC`, x86_64 slice)

Gas is LeftShift. macOS turns Shift + mouse wheel into horizontal scrolling, and Unity 4 only read the vertical delta. So while you held gas, the game never saw the wheel.

In `-[PlayerAppDelegate DidSendEvent:]`, the scroll-wheel branch now adds `deltaX` to the vertical scroll axis.
At file offset `15581184 + 0x70e3a5` (36 bytes):

```
old: f20f589560ffffff f20f5ad2 f30f119390000000 f20f58c8 f20f5ac1 f30f118394000000
new: f20f588d60ffffff f20f58c8 f20f5ac1 f30f118394000000 0f1f840000000000 0f1f4000
```

### Game code patch (`Contents/Data/Managed/Assembly-CSharp.dll`)

`HERO.UpdateReelInput` now holds a wheel reel in for `ReelOutScrollSmoothing` seconds (0.2 s by default), the same as reel out:

```csharp
if (Human.ReelIn.GetKey()) {
    _reelInAxis = -1f;
    if (Input.GetAxis("Mouse ScrollWheel") != 0f) {
        _reelOutAxis = -1f;
        _reelOutScrollTimeLeft = Human.ReelOutScrollSmoothing.Value;
    }
}
```

The new method body is appended to the end of `.text`, and its `MethodDef` row points to it.

### Originals

`original/` has the unpatched files: `AottgRC-engine` (the main program), `Assembly-CSharp.dll` and `Input.json`. To undo a patch, copy the file back into the app and run `./setup.sh` again.

## Risks

- **Auto-updater.** In `/Applications`, the game downloads new files from `http://aottgrc.com/Patch` over plain HTTP, with no signature, and replaces its own code. In any other folder the updater is off.
- **Login.** The Feng Lee login (`fenglee.com`, `aotskins.com`) sends passwords as plain text. Both domains are now parked with ParkLogic and are not the game's servers any more. Do not type a real password into the in-game login.
- **Input Monitoring.** macOS lists the app because Unity uses the HID API for gamepads. The game does not need this permission. Keep it off.

## Multiplayer

Multiplayer → Settings → App ID accepts a custom Photon App ID (a free PUN app from photonengine.com). The LAN popup connects to a self-hosted Photon Server by IP.

## SHA-256

```
0d875250c4167173861b62dbeb6ec63bf6f7c531daef4fff350568539d5fbfa6  AottgRC.app/Contents/MacOS/AottgRC (patched, signed)
7477816fe0e3c99888615175c3dfc2eb59c9138dccd93e882b6a87d89e9ece8c  AottgRC.app/Contents/Data/Managed/Assembly-CSharp.dll (patched)
7ff4fb3ecfeb96c54fd0f46b4ecab1da0db6673a09631da45b33a3d190b352ec  original/AottgRC-engine
e779b23efdd23c33f7fe7fe2510c996b9c4f02dd0b12846a884fc32f28a1c97a  original/Assembly-CSharp.dll
```

An ad-hoc signature is stored inside the main program, so each re-sign changes its hash but not its code.
