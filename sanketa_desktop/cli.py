"""Sanketa Desktop Caster — CLI interface.

Usage:
  python cli.py discover              Scan for Cast devices
  python cli.py cast <url>            Cast a URL to the TV
  python cli.py cast <url> --live     Cast as live stream
  python cli.py file <path>           Cast a local file
  python cli.py stop                  Stop casting
  python cli.py status                Show playback status
  python cli.py volume up|down        Adjust volume
  python cli.py mute                  Toggle mute

Options:
  --host <ip>    TV IP address (default: 192.168.29.12)
"""

from __future__ import annotations

import argparse
import sys

import caster


def main():
    p = argparse.ArgumentParser(description="Sanketa Desktop Caster")
    p.add_argument("--host", default="192.168.29.12", help="TV IP address")
    sub = p.add_subparsers(dest="command")

    sub.add_parser("discover", help="Scan for Cast devices")

    cast_p = sub.add_parser("cast", help="Cast a URL")
    cast_p.add_argument("url")
    cast_p.add_argument("--title", default="Sanketa Cast")
    cast_p.add_argument("--live", action="store_true", help="Treat as live stream")

    file_p = sub.add_parser("file", help="Cast a local file")
    file_p.add_argument("path")
    file_p.add_argument("--title")

    sub.add_parser("stop", help="Stop casting")
    sub.add_parser("status", help="Show playback status")
    sub.add_parser("mute", help="Toggle mute")

    vol_p = sub.add_parser("volume", help="Adjust volume")
    vol_p.add_argument("direction", choices=["up", "down"])

    args = p.parse_args()

    if not args.command:
        p.print_help()
        return

    if args.command == "discover":
        print("Scanning for Cast devices...")
        devices = caster.discover_devices()
        if not devices:
            print("No devices found.")
            return
        for d in devices:
            print(f"  {d['name']:<30} {d['host']}:{d['port']}  ({d['model']})")
        return

    if args.command in ("cast", "file", "stop", "status", "volume", "mute"):
        print(f"Connecting to {args.host}...")
        cc = caster.connect(args.host)
        print(f"Connected to {cc.name}")

    if args.command == "cast":
        print(f"Casting {args.url}")
        caster.cast_url(cc, args.url, title=args.title, live=args.live)
        print("Playing.")

    elif args.command == "file":
        print(f"Casting {args.path}")
        url = caster.cast_file(cc, args.path, title=args.title)
        print(f"Serving at {url}")
        print("Playing. Press Ctrl+C to stop.")
        try:
            import time
            while True:
                time.sleep(1)
        except KeyboardInterrupt:
            caster.stop(cc)
            print("\nStopped.")

    elif args.command == "stop":
        caster.stop(cc)
        print("Stopped.")

    elif args.command == "status":
        s = caster.get_status(cc)
        print(f"  Device:  {s['device']}")
        print(f"  State:   {s['player_state']}")
        print(f"  Title:   {s['title'] or '—'}")
        print(f"  Volume:  {s['volume']}%{'  (muted)' if s['muted'] else ''}")
        if s['duration']:
            cur = int(s['current_time'] or 0)
            dur = int(s['duration'])
            print(f"  Time:    {cur // 60}:{cur % 60:02d} / {dur // 60}:{dur % 60:02d}")

    elif args.command == "volume":
        if args.direction == "up":
            vol = caster.volume_up(cc)
        else:
            vol = caster.volume_down(cc)
        print(f"Volume: {round(vol * 100)}%")

    elif args.command == "mute":
        muted = caster.mute_toggle(cc)
        print(f"{'Muted' if muted else 'Unmuted'}")


if __name__ == "__main__":
    main()
