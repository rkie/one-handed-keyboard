# OHK Protocol Specification

Version: 1

## Overview

The iPad app connects to the PC companion over TCP on a local network.
All messages are newline-delimited JSON (`\n` terminated).

- **Transport:** TCP
- **Port:** 61822
- **Direction:** iPad → PC only (v1)
- **Encoding:** UTF-8

---

## Message Types

### `pair_request`
Sent by the iPad immediately after connecting. The companion displays a PIN
and the user confirms it matches what the iPad shows. In v1 this is a
trust-on-first-use model — the companion auto-accepts in dev mode.

```json
{"type": "pair_request", "pin": "4821", "client_version": "1"}
```

### `pair_ack`
Sent by the companion in response. `ok: false` closes the connection.

```json
{"type": "pair_ack", "ok": true}
```

### `key`
A single keystroke event with optional modifiers.

```json
{"type": "key", "key": "a", "modifiers": []}
{"type": "key", "key": "underscore", "modifiers": []}
{"type": "key", "key": "c", "modifiers": ["cmd"]}
{"type": "key", "key": "return", "modifiers": []}
```

**`key` values:**
- Single printable character: `"a"`, `"_"`, `"5"`, `" "`
- Named special key: `"return"`, `"tab"`, `"backspace"`, `"delete"`,
  `"escape"`, `"up"`, `"down"`, `"left"`, `"right"`,
  `"f1"` … `"f12"`

**`modifiers` values:** `"cmd"`, `"ctrl"`, `"alt"`, `"shift"`

### `macro`
A named text sequence defined in the active layout. The companion
expands and injects the string as individual keystrokes.

```json
{"type": "macro", "name": "arrow_fn"}
```

---

## Connection Lifecycle

```
iPad                         Companion
  |--- TCP connect ------------>|
  |--- pair_request ----------->|
  |<-- pair_ack (ok: true) -----|
  |--- key / macro ------------>|  (repeated)
  |--- TCP close -------------->|
```

---

## Versioning

`client_version` in `pair_request` must match the companion's supported
version or the companion closes the connection with `pair_ack: {ok: false}`.
