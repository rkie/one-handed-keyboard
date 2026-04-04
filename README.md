# One-Hand Keyboard (OHK)

An iPad app + PC companion that turns an iPad into a one-handed,
programmable keyboard over a local network connection.

## Repo layout

```
one-hand-keyboard/
├── ipad/           SwiftUI app (Xcode project)
├── companion/      Python companion app (macOS/Windows)
│   └── layouts/    TOML layout/macro files
├── protocol/       Protocol specification
└── .gitignore
```

## iOS/iPad app setup (first device run)

Open `ipad/OHK/OHK.xcodeproj` in Xcode.

**Signing:** Select the OHK target → Signing & Capabilities → enable "Automatically manage signing" and pick your team (a free Apple ID works for personal use).

**First-time device trust:**
1. Connect your iPhone or iPad via USB.
2. A "Trust This Computer?" prompt will appear on the device — tap **Trust** and enter your passcode.
3. If no prompt appears, unplug and replug the cable to re-trigger it.

**Developer Mode** (iOS 16+ / iPadOS 16+): The first time you deploy, the device will prompt you to enable Developer Mode and restart. Go to **Settings → Privacy & Security → Developer Mode**, enable it, and restart. This is a one-time step.

Select your device in the Xcode toolbar and hit Run.

It can take a few minutes to sync a first-time device. To watch pairing progress:

- Open Xcode > Window > Devices and Simulators (Shift+Cmd+2)
- Your iPhone will appear in the left sidebar — it shows its pairing/provisioning status there in real time
- You may also see a "Preparing debugger support for iPhone" progress indicator under the device name — this can take a few minutes on first connect

Verify that the Developer App certificate for your account is trusted on your device. Open Settings on the device and navigate to General -> VPN & Device Management, then select your Developer App certificate to trust it.                                


## Companion setup (macOS)

Requires Python 3.11+. If you don't have it:
```bash
brew install python@3.11   # or: pyenv install 3.11
```

Then:
```bash
cd companion
python3.11 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
```

Run with the default layout:
```bash
python main.py
```

Run with a specific layout:
```bash
python main.py --layout layouts/coder.toml
```

The companion prints your local IP address on startup — enter it in the iPad app.

> **macOS note:** The first time you run this, macOS will ask you to grant
> Accessibility access to Terminal (or your IDE). This is required for
> keystroke injection. Go to System Settings → Privacy & Security →
> Accessibility and enable it.

## Testing without the iPad

You can test the companion with `nc` (netcat):

```bash
nc 127.0.0.1 61822
{"type": "pair_request", "pin": "0000", "client_version": "1"}
{"type": "key", "key": "a", "modifiers": []}
{"type": "key", "key": "return", "modifiers": []}
{"type": "macro", "name": "arrow_fn"}
```

## Layout format

Layout files are TOML. See `companion/layouts/coder.toml` for an example.
See `protocol/PROTOCOL.md` for the full message specification.
