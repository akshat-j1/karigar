#!/usr/bin/env python3
"""Local QR endpoint for testing Bol Dukaan on a phone over the same Wi-Fi."""

from __future__ import annotations

import argparse
import html
import io
import json
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlparse

try:
    import qrcode
    from qrcode.image.svg import SvgImage
except ImportError as exc:  # pragma: no cover - exercised on a new developer machine
    raise SystemExit(
        "Missing QR dependency. Install it with: python -m pip install qrcode"
    ) from exc


class PreviewHandler(BaseHTTPRequestHandler):
    server: "PreviewServer"

    def _send(self, status: int, body: bytes, content_type: str) -> None:
        self.send_response(status)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("X-Content-Type-Options", "nosniff")
        self.end_headers()
        self.wfile.write(body)

    def _qr_svg(self, value: str) -> bytes:
        code = qrcode.QRCode(
            version=None,
            error_correction=qrcode.constants.ERROR_CORRECT_M,
            box_size=8,
            border=4,
        )
        code.add_data(value)
        code.make(fit=True)
        output = io.BytesIO()
        code.make_image(image_factory=SvgImage).save(output)
        return output.getvalue()

    def do_GET(self) -> None:  # noqa: N802 - BaseHTTPRequestHandler API
        path = urlparse(self.path).path

        if path == "/health":
            body = json.dumps(
                {"ok": True, "app_url": self.server.app_url, "apk_ready": bool(self.server.apk_path)}
            ).encode("utf-8")
            self._send(200, body, "application/json; charset=utf-8")
            return

        if path == "/qr/web.svg":
            self._send(200, self._qr_svg(self.server.app_url), "image/svg+xml; charset=utf-8")
            return

        if path == "/qr/apk.svg":
            if not self.server.apk_path:
                self._send(404, b"APK not built", "text/plain; charset=utf-8")
                return
            apk_url = f"{self.server.public_base_url}/app-debug.apk"
            self._send(200, self._qr_svg(apk_url), "image/svg+xml; charset=utf-8")
            return

        if path == "/app-debug.apk":
            apk_path = self.server.apk_path
            if not apk_path or not apk_path.is_file():
                self._send(404, b"Debug APK not found. Build it first.", "text/plain; charset=utf-8")
                return
            payload = apk_path.read_bytes()
            self.send_response(200)
            self.send_header("Content-Type", "application/vnd.android.package-archive")
            self.send_header("Content-Length", str(len(payload)))
            self.send_header("Content-Disposition", 'attachment; filename="bol-dukaan-debug.apk"')
            self.send_header("Cache-Control", "no-store")
            self.end_headers()
            self.wfile.write(payload)
            return

        if path in ("/", "/qr"):
            app_url = html.escape(self.server.app_url, quote=True)
            apk_url = html.escape(
                f"{self.server.public_base_url}/app-debug.apk", quote=True
            )
            apk_panel = (
                f'''<section class="card"><img src="/qr/apk.svg" alt="QR code to install the Android debug APK">
                <h2>Install the Android app</h2><p>Scan to download and install the debug APK. Android may ask you to allow this browser to install apps.</p>
                <a href="{apk_url}">Download APK</a></section>'''
                if self.server.apk_path
                else "<section class=card><h2>Android APK</h2><p>APK is not built. Run the preview PowerShell script again with Android SDK configured.</p></section>"
            )
            page = f'''<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Bol Dukaan · Mobile Preview</title>
<style>
:root{{color-scheme:light;--paper:#fffbf6;--cream:#fbf3eb;--rust:#a34425;--ink:#241a16;--muted:#76645a}}
*{{box-sizing:border-box}}body{{margin:0;padding:28px 16px 40px;background:var(--cream);color:var(--ink);font:16px/1.45 system-ui,-apple-system,Segoe UI,sans-serif}}
main{{max-width:760px;margin:auto}}header{{text-align:center;margin-bottom:24px}}header h1{{font-family:Georgia,serif;color:#7f2e18;margin:0 0 4px;font-size:32px}}header p{{margin:0;color:var(--muted)}}
.grid{{display:grid;grid-template-columns:repeat(auto-fit,minmax(260px,1fr));gap:16px}}.card{{background:var(--paper);border:1px solid #ead9cd;border-radius:24px;padding:20px;text-align:center;box-shadow:0 8px 24px #44291a12}}
.card img{{width:220px;max-width:100%;height:auto;display:block;margin:0 auto 12px}}h2{{font-size:19px;margin:4px 0 8px}}.card p{{font-size:14px;color:var(--muted);min-height:60px;margin:0 0 12px}}a{{display:inline-block;background:var(--rust);color:white;text-decoration:none;padding:11px 16px;border-radius:14px;font-weight:700}}
.note{{background:#f4dfd0;border-radius:16px;padding:14px 16px;margin-top:18px;color:#5b392b;font-size:13px}}code{{overflow-wrap:anywhere}}footer{{margin-top:22px;text-align:center;color:var(--muted);font-size:12px}}
</style></head><body><main><header><h1>Bol Dukaan</h1><p>Scan with your Android phone · same Wi-Fi network required</p></header>
<div class="grid"><section class="card"><img src="/qr/web.svg" alt="QR code for the web preview"><h2>Open the web preview</h2><p>Opens the current Flutter web app in your phone browser. Hot reload stays active on the computer.</p><a href="{app_url}">Open web preview</a></section>
{apk_panel}</div>
<div class="note"><strong>For voice testing:</strong> use the installed Android APK. Android Chrome can block microphone access to a local HTTP web preview because it is not a secure origin. Keep the phone and computer on the same private Wi-Fi network.</div>
<div class="note"><strong>Web URL:</strong> <code>{app_url}</code><br><strong>APK URL:</strong> <code>{apk_url if self.server.apk_path else 'not available'}</code></div>
<footer>Development-only local preview · Do not expose this server to a public network.</footer></main></body></html>'''
            self._send(200, page.encode("utf-8"), "text/html; charset=utf-8")
            return

        self._send(404, b"Not found", "text/plain; charset=utf-8")

    def log_message(self, format: str, *args: object) -> None:
        # Keep the terminal concise while still showing requests and status codes.
        print(f"[mobile-preview] {self.address_string()} - {format % args}")


class PreviewServer(ThreadingHTTPServer):
    daemon_threads = True

    def __init__(
        self,
        address: tuple[str, int],
        app_url: str,
        public_base_url: str,
        apk_path: Path | None,
    ) -> None:
        super().__init__(address, PreviewHandler)
        self.app_url = app_url.rstrip("/")
        self.public_base_url = public_base_url.rstrip("/")
        self.apk_path = apk_path if apk_path and apk_path.is_file() else None


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--app-url", required=True, help="LAN URL served by flutter run")
    parser.add_argument("--public-base-url", required=True, help="LAN URL for this QR endpoint")
    parser.add_argument("--host", default="0.0.0.0", help="Interface to bind (default: all LAN interfaces)")
    parser.add_argument("--port", type=int, default=4040, help="QR endpoint port")
    parser.add_argument("--apk", type=Path, help="Optional Android debug APK to serve")
    args = parser.parse_args()

    server = PreviewServer(
        (args.host, args.port),
        app_url=args.app_url,
        public_base_url=args.public_base_url,
        apk_path=args.apk,
    )
    print(f"QR page: {args.public_base_url.rstrip('/')}/qr")
    print(f"Web app: {args.app_url}")
    if server.apk_path:
        print(f"Android APK: {args.public_base_url.rstrip('/')}/app-debug.apk")
    else:
        print("Android APK: not configured")
    print("Press Ctrl+C in the launcher terminal to stop.")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()


if __name__ == "__main__":
    main()
