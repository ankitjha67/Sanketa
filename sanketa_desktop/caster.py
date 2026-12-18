"""Sanketa Desktop Caster — cast URLs, files, and screen to Google Cast TVs."""

from __future__ import annotations

import mimetypes
import os
import shutil
import signal
import socket
import subprocess
import tempfile
import threading
from functools import partial
from http.server import HTTPServer, SimpleHTTPRequestHandler
from pathlib import Path
from typing import Any

import pychromecast
from pychromecast.controllers.media import MediaController, MediaStatus

_file_server: _FileServer | None = None
_screen_caster: _ScreenCaster | None = None


def get_lan_ip() -> str:
    """Return this machine's LAN IP by connecting to a public DNS resolver."""
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        s.connect(("8.8.8.8", 80))
        return s.getsockname()[0]
    finally:
        s.close()


# ---------------------------------------------------------------------------
# Device discovery
# ---------------------------------------------------------------------------

def discover_devices(timeout: float = 8.0) -> list[dict[str, Any]]:
    """Return a list of Google Cast devices on the LAN."""
    browser = pychromecast.discovery.CastBrowser(
        pychromecast.discovery.SimpleCastListener(lambda uuid, name: None),
        pychromecast.get_zeroconf(),
    )
    browser.start_discovery()
    import time
    time.sleep(timeout)
    browser.stop_discovery()

    devices = []
    for service in browser.devices.values():
        devices.append({
            "name": service.friendly_name,
            "host": str(service.host),
            "port": service.port,
            "model": service.model_name,
            "uuid": str(service.uuid),
        })
    return devices


def connect(host: str, port: int = 8009) -> pychromecast.Chromecast:
    """Connect to a specific Cast device by IP."""
    chromecasts, browser = pychromecast.get_listed_chromecasts(
        friendly_names=None,
        known_hosts=[host],
    )
    if not chromecasts:
        raise ConnectionError(f"No Cast device found at {host}")
    cc = chromecasts[0]
    cc.wait()
    return cc


# ---------------------------------------------------------------------------
# Local file server — serves files so the TV can fetch them
# ---------------------------------------------------------------------------

class _SilentHandler(SimpleHTTPRequestHandler):
    """HTTP handler that serves from a specific directory, quietly."""

    def __init__(self, *args, directory: str, **kwargs):
        super().__init__(*args, directory=directory, **kwargs)

    def log_message(self, fmt, *args):
        pass  # silence request logs


class _FileServer:
    """Ephemeral HTTP server for serving local files to the TV."""

    def __init__(self, directory: str, port: int = 0):
        handler = partial(_SilentHandler, directory=directory)
        self.server = HTTPServer(("0.0.0.0", port), handler)
        self.port = self.server.server_address[1]
        self.thread = threading.Thread(target=self.server.serve_forever, daemon=True)

    def start(self) -> int:
        self.thread.start()
        return self.port

    def stop(self):
        self.server.shutdown()

    def url_for(self, filename: str, lan_ip: str) -> str:
        from urllib.parse import quote
        return f"http://{lan_ip}:{self.port}/{quote(filename)}"


def _ensure_file_server(directory: str) -> _FileServer:
    global _file_server
    if _file_server is not None:
        _file_server.stop()
    _file_server = _FileServer(directory)
    _file_server.start()
    return _file_server


# ---------------------------------------------------------------------------
# Casting
# ---------------------------------------------------------------------------

def cast_url(
    cc: pychromecast.Chromecast,
    url: str,
    *,
    title: str = "Sanketa Cast",
    mime_type: str | None = None,
    live: bool = False,
) -> None:
    """Cast a URL to the connected device."""
    mc: MediaController = cc.media_controller

    if mime_type is None:
        lower = url.lower()
        if ".m3u8" in lower:
            mime_type = "application/x-mpegurl"
        elif lower.endswith(".mp4"):
            mime_type = "video/mp4"
        elif lower.endswith(".mkv"):
            mime_type = "video/x-matroska"
        elif lower.endswith(".webm"):
            mime_type = "video/webm"
        elif lower.endswith(".mp3"):
            mime_type = "audio/mpeg"
        elif lower.endswith(".flac"):
            mime_type = "audio/flac"
        elif lower.endswith((".jpg", ".jpeg")):
            mime_type = "image/jpeg"
        elif lower.endswith(".png"):
            mime_type = "image/png"

    stream_type = "LIVE" if (live or mime_type == "application/x-mpegurl") else "BUFFERED"

    mc.play_media(
        url,
        content_type=mime_type or "video/mp4",
        title=title,
        stream_type=stream_type,
    )
    mc.block_until_active(timeout=10)


def cast_file(
    cc: pychromecast.Chromecast,
    file_path: str,
    *,
    title: str | None = None,
) -> str:
    """Serve a local file and cast it to the TV. Returns the served URL."""
    path = Path(file_path).resolve()
    if not path.is_file():
        raise FileNotFoundError(f"File not found: {file_path}")

    directory = str(path.parent)
    filename = path.name
    display_title = title or filename

    mime_type, _ = mimetypes.guess_type(filename)

    srv = _ensure_file_server(directory)
    lan_ip = get_lan_ip()
    url = srv.url_for(filename, lan_ip)

    cast_url(cc, url, title=display_title, mime_type=mime_type)
    return url


# ---------------------------------------------------------------------------
# Screen casting — captures desktop via ffmpeg, streams as HLS to the TV
# ---------------------------------------------------------------------------

class _ScreenCaster:
    """Captures the desktop screen, encodes to HLS, serves via HTTP, casts."""

    def __init__(self):
        self._proc: subprocess.Popen | None = None
        self._server: _FileServer | None = None
        self._hls_dir: str | None = None

    @property
    def is_running(self) -> bool:
        return self._proc is not None and self._proc.poll() is None

    def start(self, cc: pychromecast.Chromecast, *, fps: int = 30, quality: str = "medium") -> str:
        self.stop()

        self._hls_dir = tempfile.mkdtemp(prefix="sanketa_screen_")
        playlist = os.path.join(self._hls_dir, "stream.m3u8")

        crf = {"low": "32", "medium": "26", "high": "20"}[quality]

        cmd = [
            "ffmpeg", "-y",
            "-f", "gdigrab",
            "-framerate", str(fps),
            "-i", "desktop",
            "-c:v", "libx264",
            "-preset", "ultrafast",
            "-tune", "zerolatency",
            "-crf", crf,
            "-pix_fmt", "yuv420p",
            "-g", str(fps * 2),
            "-sc_threshold", "0",
            "-f", "hls",
            "-hls_time", "2",
            "-hls_list_size", "5",
            "-hls_flags", "delete_segments+append_list",
            "-hls_segment_filename", os.path.join(self._hls_dir, "seg_%03d.ts"),
            playlist,
        ]

        self._proc = subprocess.Popen(
            cmd,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0),
        )

        import time
        for _ in range(40):
            time.sleep(0.25)
            if os.path.exists(playlist) and os.path.getsize(playlist) > 0:
                break
        else:
            self.stop()
            raise RuntimeError("ffmpeg failed to start screen capture")

        self._server = _FileServer(self._hls_dir)
        self._server.start()

        lan_ip = get_lan_ip()
        hls_url = f"http://{lan_ip}:{self._server.port}/stream.m3u8"

        cast_url(
            cc,
            hls_url,
            title="Screen Mirror",
            mime_type="application/x-mpegurl",
            live=True,
        )

        return hls_url

    def stop(self):
        if self._proc is not None:
            self._proc.terminate()
            try:
                self._proc.wait(timeout=5)
            except subprocess.TimeoutExpired:
                self._proc.kill()
            self._proc = None

        if self._server is not None:
            self._server.stop()
            self._server = None

        if self._hls_dir is not None:
            shutil.rmtree(self._hls_dir, ignore_errors=True)
            self._hls_dir = None


def cast_screen(
    cc: pychromecast.Chromecast,
    *,
    fps: int = 30,
    quality: str = "medium",
) -> str:
    """Capture the desktop screen and cast it to the TV. Returns HLS URL."""
    if shutil.which("ffmpeg") is None:
        raise RuntimeError("ffmpeg is required for screen casting. Install it from ffmpeg.org")

    global _screen_caster
    if _screen_caster is None:
        _screen_caster = _ScreenCaster()
    return _screen_caster.start(cc, fps=fps, quality=quality)


def stop_screen():
    """Stop screen casting."""
    global _screen_caster
    if _screen_caster is not None:
        _screen_caster.stop()
        _screen_caster = None


# ---------------------------------------------------------------------------
# Playback controls
# ---------------------------------------------------------------------------

def pause(cc: pychromecast.Chromecast) -> None:
    cc.media_controller.pause()

def resume(cc: pychromecast.Chromecast) -> None:
    cc.media_controller.play()

def stop(cc: pychromecast.Chromecast) -> None:
    cc.media_controller.stop()
    stop_screen()
    global _file_server
    if _file_server is not None:
        _file_server.stop()
        _file_server = None

def volume_up(cc: pychromecast.Chromecast, step: float = 0.1) -> float:
    new = min(1.0, cc.status.volume_level + step)
    cc.set_volume(new)
    return new

def volume_down(cc: pychromecast.Chromecast, step: float = 0.1) -> float:
    new = max(0.0, cc.status.volume_level - step)
    cc.set_volume(new)
    return new

def mute_toggle(cc: pychromecast.Chromecast) -> bool:
    new_state = not cc.status.volume_muted
    cc.set_volume_muted(new_state)
    return new_state

def get_status(cc: pychromecast.Chromecast) -> dict[str, Any]:
    ms: MediaStatus | None = cc.media_controller.status
    return {
        "device": cc.name,
        "volume": round(cc.status.volume_level * 100),
        "muted": cc.status.volume_muted,
        "player_state": ms.player_state if ms else "IDLE",
        "title": ms.title if ms else None,
        "duration": ms.duration if ms else None,
        "current_time": ms.current_time if ms else None,
        "content_type": ms.content_type if ms else None,
    }
