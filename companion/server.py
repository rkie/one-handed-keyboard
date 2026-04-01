"""TCP server. Accepts one client at a time; drops and re-accepts on disconnect."""

import json
import socket
import threading
from typing import Callable


class Server:
    def __init__(self, host: str, port: int, on_message: Callable[[dict, socket.socket], None]) -> None:
        self.host = host
        self.port = port
        self.on_message = on_message
        self._sock: socket.socket | None = None

    def start(self) -> None:
        self._sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        self._sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        self._sock.bind((self.host, self.port))
        self._sock.listen(1)
        print(f"[server] Listening on {self.host}:{self.port}")
        threading.Thread(target=self._accept_loop, daemon=True).start()

    def _accept_loop(self) -> None:
        while True:
            conn, addr = self._sock.accept()
            print(f"[server] Connected: {addr}")
            threading.Thread(target=self._read_loop, args=(conn,), daemon=True).start()

    def _read_loop(self, conn: socket.socket) -> None:
        buf = b""
        with conn:
            while chunk := conn.recv(4096):
                buf += chunk
                while b"\n" in buf:
                    line, buf = buf.split(b"\n", 1)
                    line = line.strip()
                    if not line:
                        continue
                    try:
                        msg = json.loads(line)
                        self.on_message(msg, conn)
                    except json.JSONDecodeError as e:
                        print(f"[server] Bad JSON: {e}")
        print("[server] Client disconnected")

    def send(self, conn: socket.socket, msg: dict) -> None:
        try:
            conn.sendall((json.dumps(msg) + "\n").encode())
        except OSError:
            pass
