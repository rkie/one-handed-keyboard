"""Keystroke injection via pynput. Platform-agnostic — pynput handles OS differences."""

from pynput.keyboard import Controller, Key

_SPECIAL_KEYS: dict[str, Key] = {
    "return": Key.enter,
    "enter": Key.enter,
    "tab": Key.tab,
    "space": Key.space,
    "backspace": Key.backspace,
    "delete": Key.delete,
    "escape": Key.esc,
    "esc": Key.esc,
    "up": Key.up,
    "down": Key.down,
    "left": Key.left,
    "right": Key.right,
    "f1": Key.f1,
    "f2": Key.f2,
    "f3": Key.f3,
    "f4": Key.f4,
    "f5": Key.f5,
    "f6": Key.f6,
    "f7": Key.f7,
    "f8": Key.f8,
    "f9": Key.f9,
    "f10": Key.f10,
    "f11": Key.f11,
    "f12": Key.f12,
}

_MODIFIER_KEYS: dict[str, Key] = {
    "cmd": Key.cmd,
    "ctrl": Key.ctrl,
    "alt": Key.alt,
    "shift": Key.shift,
}


class Injector:
    def __init__(self) -> None:
        self._kb = Controller()

    def inject_key(self, key: str, modifiers: list[str]) -> None:
        """Press and release a key, holding any modifiers."""
        resolved = _SPECIAL_KEYS.get(key.lower(), key if len(key) == 1 else None)
        if resolved is None:
            print(f"  [injector] unknown key: {key!r} — skipped")
            return

        mod_keys = [_MODIFIER_KEYS[m] for m in modifiers if m in _MODIFIER_KEYS]

        for mod in mod_keys:
            self._kb.press(mod)
        self._kb.press(resolved)
        self._kb.release(resolved)
        for mod in reversed(mod_keys):
            self._kb.release(mod)

    def inject_text(self, text: str) -> None:
        """Type a string of characters directly."""
        self._kb.type(text)
