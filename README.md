# AottgRC for macOS (patched)

Attack on Titan Tribute Game, RC mod (Unity 4.7.2, 2016), fixed to run on current macOS and Apple silicon (through Rosetta).
The app is signed with a Developer ID and notarized by Apple.

This repository is a personal copy. The game, its assets, the Unity engine and the Photon library belong to their owners.

## Run it

Download `AottgRC-macOS-v1.1.zip` from the [latest release](https://github.com/madeyexz/aottgrc-mac/releases/latest) and unzip it. In Finder, move `AottgRC.app` out of Downloads, for example to `~/Games`, then open it. macOS asks once if you want to open an app from the internet. Click **Open**.

If you open the app without moving it in Finder first, macOS runs it from a read-only copy, and the game cannot save your settings.

A `git clone` of this repository also works: the app in it is the same notarized build.

Keep the app out of `/Applications` (see "Risks").

The included `UserData` has Reel in = WheelUp and Reel out = WheelDown, which suits natural scrolling. If reeling goes the wrong way, swap them in Settings → Keybinds.

## What was fixed

| Problem | Fix |
| --- | --- |
| The app did not start ("Permission denied") | The executable bit is set again. |
| Crash at launch (SIGSEGV in `NSTableView` while closing the resolution dialog) | Engine patch: the resolution dialog never shows. |
| Scroll-wheel reel in does nothing while you hold gas | Engine patch: horizontal scroll counts as wheel input. |
| One wheel notch held reel in for only one frame | Game code patch. |
| Gatekeeper rejected the notarized app | Build changes for signing, below. |
| No way to change the window size | Engine patch: the window is resizable. Drag its edges; the game saves the size when you quit. |

### Engine patches (`Contents/MacOS/AottgRC`)

Offsets are in the x86_64 binary.

**Shift + wheel.** Gas is LeftShift. macOS turns Shift + mouse wheel into horizontal scrolling, and Unity 4 only read the vertical delta, so while you held gas the game never saw the wheel. In `-[PlayerAppDelegate DidSendEvent:]`, the scroll branch now adds `deltaX` to the vertical scroll axis. At offset `0x70e3a5` (36 bytes):

```
old: f20f589560ffffff f20f5ad2 f30f119390000000 f20f58c8 f20f5ac1 f30f118394000000
new: f20f588d60ffffff f20f58c8 f20f5ac1 f30f118394000000 0f1f840000000000 0f1f4000
```

**No resolution dialog.** In `DisplayScreenSelectorIfNecessary()`, the check for "dialog enabled" (`je` at `0x71407c`) is now an unconditional jump to the "dialog disabled" path: `0f 84` → `90 e9`. Holding Option at launch no longer shows the dialog.

**Resizable window.** `AllowResizeableWindow()` returned the build's `resizableWindow` player setting, which was off. The check (`je` at `0x70ed7e`) is now two `nop`s, so the window gets a resizable style mask. Unity's `windowDidResize:` already applies the new size and saves it as `Screenmanager Resolution Width/Height`.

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

### Build changes for signing

- The i386 slice is removed from the engine and the Mono libraries. Current macOS cannot run 32-bit code.
- The engine and the Mono libraries now say minimum macOS 10.9 and SDK 10.9 (from 10.6 and 10.6/10.8). The notary service requires SDK 10.9 or later. With minimum macOS 10.6, Gatekeeper matched no rule and rejected the app even after notarization.
- `PlatformInfo` and `RCAssets.unity3d` moved to `Contents/Resources/`, with symlinks at their old paths. Files in the `Contents` root are signed as nested code, and Gatekeeper rejected them.
- Signed with Hardened Runtime and these entitlements, which Mono's JIT needs: `com.apple.security.cs.allow-jit`, `com.apple.security.cs.allow-unsigned-executable-memory`, `com.apple.security.cs.disable-library-validation`.

### Originals

`original/` has the unpatched files: `AottgRC-engine` (the main program), `Assembly-CSharp.dll` and `Input.json`.

## Risks

- **Auto-updater.** In `/Applications`, the game downloads new files from `http://aottgrc.com/Patch` over plain HTTP, with no signature, and replaces its own code. In any other folder the updater is off.
- **Login.** The Feng Lee login (`fenglee.com`, `aotskins.com`) sends passwords as plain text. Both domains are now parked with ParkLogic and are not the game's servers any more. Do not type a real password into the in-game login.
- **Input Monitoring.** macOS lists the app because Unity uses the HID API for gamepads. The game does not need this permission. Keep it off.
- **Settings inside the app.** The game saves its settings in `Contents/UserData`. After it saves, `codesign -v` reports a changed file. macOS checks the full signature only on the first launch of a download, so the game still opens.

## Multiplayer

Multiplayer → Settings → App ID accepts a custom Photon App ID (a free PUN app from photonengine.com). The LAN popup connects to a self-hosted Photon Server by IP.

## SHA-256

```
114258878a6f6cd46ddd9bebfd2c287346632f89610e57872a500307c63401d1  AottgRC-macOS-v1.1.zip (release asset)
965749d957cca76af1b9202653e5fcad81fea77891bd2c2ab8cfbb440d698cbb  AottgRC.app/Contents/MacOS/AottgRC (patched, signed)
7477816fe0e3c99888615175c3dfc2eb59c9138dccd93e882b6a87d89e9ece8c  AottgRC.app/Contents/Data/Managed/Assembly-CSharp.dll (patched)
7ff4fb3ecfeb96c54fd0f46b4ecab1da0db6673a09631da45b33a3d190b352ec  original/AottgRC-engine
e779b23efdd23c33f7fe7fe2510c996b9c4f02dd0b12846a884fc32f28a1c97a  original/Assembly-CSharp.dll
```

The original engine was signed ad hoc once. That signature is stored inside the program, so each re-sign changes its hash but not its code.
