"""Sanketa Desktop Caster — web UI for casting to Google Cast TVs."""

from __future__ import annotations

import json
import os
import tempfile
from pathlib import Path

from flask import Flask, jsonify, request, send_from_directory
from werkzeug.utils import secure_filename

import caster

app = Flask(__name__, static_folder="static", static_url_path="")
app.config["SESSION_COOKIE_HTTPONLY"] = True
app.config["SESSION_COOKIE_SAMESITE"] = "Strict"

UPLOAD_DIR = Path(tempfile.gettempdir()) / "sanketa_caster_uploads"
UPLOAD_DIR.mkdir(exist_ok=True)

_cc = None  # active Chromecast connection


@app.after_request
def _private_headers(response):
    response.headers["Cache-Control"] = "no-store, no-cache, must-revalidate, max-age=0"
    response.headers["Pragma"] = "no-cache"
    response.headers["X-Content-Type-Options"] = "nosniff"
    response.headers.pop("Set-Cookie", None)
    return response


def _get_cc():
    global _cc
    if _cc is None:
        raise RuntimeError("Not connected to any device")
    return _cc


# ---------------------------------------------------------------------------
# Static UI
# ---------------------------------------------------------------------------

@app.route("/")
def index():
    resp = send_from_directory("static", "index.html")
    resp.headers["Content-Type"] = "text/html; charset=utf-8"
    return resp


# ---------------------------------------------------------------------------
# API: Device discovery and connection
# ---------------------------------------------------------------------------

@app.route("/api/discover", methods=["POST"])
def api_discover():
    timeout = request.json.get("timeout", 8) if request.is_json else 8
    devices = caster.discover_devices(timeout=timeout)
    return jsonify({"devices": devices})


@app.route("/api/connect", methods=["POST"])
def api_connect():
    global _cc
    data = request.get_json()
    host = data.get("host")
    if not host:
        return jsonify({"error": "host is required"}), 400
    try:
        _cc = caster.connect(host)
        status = caster.get_status(_cc)
        return jsonify({"ok": True, "status": status})
    except Exception as e:
        return jsonify({"error": str(e)}), 500


@app.route("/api/disconnect", methods=["POST"])
def api_disconnect():
    global _cc
    if _cc is not None:
        _cc.disconnect()
        _cc = None
    return jsonify({"ok": True})


# ---------------------------------------------------------------------------
# API: Casting
# ---------------------------------------------------------------------------

@app.route("/api/cast/url", methods=["POST"])
def api_cast_url():
    data = request.get_json()
    url = data.get("url")
    title = data.get("title", "Sanketa Cast")
    live = data.get("live", False)
    if not url:
        return jsonify({"error": "url is required"}), 400
    try:
        cc = _get_cc()
        caster.cast_url(cc, url, title=title, live=live)
        return jsonify({"ok": True, "url": url})
    except Exception as e:
        return jsonify({"error": str(e)}), 500


@app.route("/api/cast/file", methods=["POST"])
def api_cast_file():
    if "file" not in request.files:
        return jsonify({"error": "No file uploaded"}), 400

    f = request.files["file"]
    if not f.filename:
        return jsonify({"error": "Empty filename"}), 400

    filename = secure_filename(f.filename)
    save_path = UPLOAD_DIR / filename
    f.save(str(save_path))

    title = request.form.get("title", filename)
    try:
        cc = _get_cc()
        url = caster.cast_file(cc, str(save_path), title=title)
        return jsonify({"ok": True, "url": url, "filename": filename})
    except Exception as e:
        return jsonify({"error": str(e)}), 500


@app.route("/api/cast/local", methods=["POST"])
def api_cast_local():
    """Cast a file already on disk (by path)."""
    data = request.get_json()
    path = data.get("path")
    title = data.get("title")
    if not path:
        return jsonify({"error": "path is required"}), 400
    try:
        cc = _get_cc()
        url = caster.cast_file(cc, path, title=title)
        return jsonify({"ok": True, "url": url})
    except Exception as e:
        return jsonify({"error": str(e)}), 500


# ---------------------------------------------------------------------------
# API: Screen casting
# ---------------------------------------------------------------------------

@app.route("/api/cast/screen", methods=["POST"])
def api_cast_screen():
    data = request.get_json() or {}
    fps = data.get("fps", 30)
    quality = data.get("quality", "medium")
    try:
        cc = _get_cc()
        url = caster.cast_screen(cc, fps=fps, quality=quality)
        return jsonify({"ok": True, "url": url})
    except Exception as e:
        return jsonify({"error": str(e)}), 500


@app.route("/api/cast/screen/stop", methods=["POST"])
def api_stop_screen():
    try:
        caster.stop_screen()
        return jsonify({"ok": True})
    except Exception as e:
        return jsonify({"error": str(e)}), 500


# ---------------------------------------------------------------------------
# API: Playback controls
# ---------------------------------------------------------------------------

@app.route("/api/pause", methods=["POST"])
def api_pause():
    try:
        caster.pause(_get_cc())
        return jsonify({"ok": True})
    except Exception as e:
        return jsonify({"error": str(e)}), 500


@app.route("/api/resume", methods=["POST"])
def api_resume():
    try:
        caster.resume(_get_cc())
        return jsonify({"ok": True})
    except Exception as e:
        return jsonify({"error": str(e)}), 500


@app.route("/api/stop", methods=["POST"])
def api_stop():
    try:
        caster.stop(_get_cc())
        return jsonify({"ok": True})
    except Exception as e:
        return jsonify({"error": str(e)}), 500


@app.route("/api/volume/up", methods=["POST"])
def api_volume_up():
    try:
        vol = caster.volume_up(_get_cc())
        return jsonify({"ok": True, "volume": round(vol * 100)})
    except Exception as e:
        return jsonify({"error": str(e)}), 500


@app.route("/api/volume/down", methods=["POST"])
def api_volume_down():
    try:
        vol = caster.volume_down(_get_cc())
        return jsonify({"ok": True, "volume": round(vol * 100)})
    except Exception as e:
        return jsonify({"error": str(e)}), 500


@app.route("/api/mute", methods=["POST"])
def api_mute():
    try:
        muted = caster.mute_toggle(_get_cc())
        return jsonify({"ok": True, "muted": muted})
    except Exception as e:
        return jsonify({"error": str(e)}), 500


@app.route("/api/status", methods=["GET"])
def api_status():
    try:
        status = caster.get_status(_get_cc())
        return jsonify(status)
    except Exception as e:
        return jsonify({"error": str(e)}), 500


# ---------------------------------------------------------------------------

if __name__ == "__main__":
    import caster as _c
    lan = _c.get_lan_ip()
    print(f"\n  Sanketa Desktop Caster")
    print(f"  Laptop : http://localhost:5050")
    print(f"  Mobile : http://{lan}:5050\n")
    app.run(host="0.0.0.0", port=5050, debug=False)
