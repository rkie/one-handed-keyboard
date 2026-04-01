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
