# Known Issues

## Bugs

### [OHK-1] Auto-reconnect prevents device from locking
**Severity:** Medium  
**Area:** iPad app / ConnectionManager

When the iPad locks, the dropped connection triggers the auto-reconnect loop. Active `NWConnection` attempts hold a network wake assertion, racing against the OS sleep transition and preventing the device from locking.

Related concerns:
- No max attempt count — backoff caps at 30s and retries indefinitely until the user taps Cancel
- **Security:** the companion auto-accepts reconnects based on a client-supplied `"reconnect": true` flag, bypassing the PIN entirely. This is trivially spoofable by any client on the same network.

---

## Features / Improvements

*(none yet)*
