"""OHK Companion — entry point.

Usage (from companion/ with venv active):
    python main.py [--layout layouts/coder.toml]
"""

import argparse
import socket
import time
from pathlib import Path

from injector import Injector
from layout import Layout, load as load_layout
from server import Server

HOST = "0.0.0.0"
PORT = 61822
PROTOCOL_VERSION = "1"

injector = Injector()
active_layout: Layout | None = None
paired = False


def handle_message(msg: dict, conn: socket.socket) -> None:
    global paired
    msg_type = msg.get("type")

    if msg_type == "pair_request":
        client_ver = msg.get("client_version", "?")
        pin = msg.get("pin", "????")
        is_reconnect = msg.get("reconnect", False)

        if paired or is_reconnect:
            server.send(conn, {"type": "pair_ack", "ok": True})
            print("[pair] iPad reconnected.")
        else:
            print(f"\n[pair] iPad requesting connection (protocol v{client_ver})")
            print(f"[pair] PIN shown on iPad: {pin}  — press Enter to accept, or Ctrl+C to quit")
            input()
            server.send(conn, {"type": "pair_ack", "ok": True})
            paired = True
            print("[pair] Paired. Ready to receive keystrokes.\n")

    elif msg_type == "key":
        key = msg.get("key", "")
        modifiers = msg.get("modifiers", [])
        injector.inject_key(key, modifiers)

    elif msg_type == "macro":
        name = msg.get("name", "")
        if active_layout and name in active_layout.macros:
            text = active_layout.macros[name]
            print(f"  macro={name!r} -> {text!r}")
            injector.inject_text(text)
        else:
            print(f"  [main] unknown macro: {name!r}")

    else:
        print(f"[main] Unknown message type: {msg_type!r}")


def main() -> None:
    global active_layout, server

    parser = argparse.ArgumentParser(description="OHK Companion")
    parser.add_argument("--layout", type=Path, default=None, help="Path to a .toml layout file")
    args = parser.parse_args()

    if args.layout:
        active_layout = load_layout(args.layout)
        print(f"[main] Layout loaded: {active_layout.name} (v{active_layout.version})")
        if active_layout.macros:
            print(f"[main] Macros: {', '.join(active_layout.macros)}")
    else:
        print("[main] No layout specified — macros disabled")

    server = Server(HOST, PORT, handle_message)
    server.start()

    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as s:
        s.connect(("8.8.8.8", 80))
        local_ip = s.getsockname()[0]
    print(f"[main] Your IP address: {local_ip}  (enter this on the iPad)")
    print("[main] Waiting for iPad connection... (Ctrl+C to quit)\n")

    try:
        while True:
            time.sleep(1)
    except KeyboardInterrupt:
        print("\n[main] Bye.")


if __name__ == "__main__":
    main()
