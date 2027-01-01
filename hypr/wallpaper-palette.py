#!/usr/bin/env python3
"""Generate local desktop accent colors from the selected wallpaper."""
import colorsys
import os
from pathlib import Path
import subprocess
import sys
import tempfile

REPO = Path(__file__).resolve().parents[1]
MOSS = (183, 195, 162)


def wallpaper_accent(image):
    pixels = subprocess.check_output(
        ["magick", "-limit", "thread", "1", str(image.resolve()), "-auto-orient",
         "-thumbnail", "64x64!", "-background", "#23241f", "-alpha", "remove",
         "-colorspace", "sRGB", "-depth", "8", "rgb:-"],
        stderr=subprocess.DEVNULL, timeout=12,
    )
    if len(pixels) != 64 * 64 * 3:
        raise ValueError("Could not sample a single wallpaper image.")

    buckets = [[] for _ in range(24)]
    for offset in range(0, len(pixels), 3):
        rgb = tuple(channel / 255 for channel in pixels[offset:offset + 3])
        hue, light, saturation = colorsys.rgb_to_hls(*rgb)
        chroma = max(rgb) - min(rgb)
        # Keep colored shadows, while ignoring near-black noise and grays.
        if saturation >= 0.20 and 0.035 <= light <= 0.96 and chroma >= 0.04:
            weight = chroma * saturation
            buckets[int(hue * 24) % 24].append((hue, saturation, weight))

    dominant = max(buckets, key=lambda bucket: sum(pixel[2] for pixel in bucket))
    if len(dominant) < len(pixels) // 3 * 0.008:
        return (189, 190, 183)

    total = sum(item[2] for item in dominant)
    hue = sum(item[0] * item[2] for item in dominant) / total
    strength = sum(item[1] * item[2] for item in dominant) / total
    saturation = min(0.46, max(0.25, strength * 0.68))
    return tuple(round(channel * 255) for channel in colorsys.hls_to_rgb(hue, 0.74, saturation))


def hex_color(rgb):
    return "".join(f"{channel:02x}" for channel in rgb)


def mix(base, accent, strength):
    return tuple(round(x + (y - x) * strength) for x, y in zip(base, accent))


def atomic_write(path, content):
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(mode="w", encoding="utf-8", dir=path.parent, delete=False) as file:
        temporary = Path(file.name)
        try:
            file.write(content)
            file.close()
            temporary.replace(path)
        finally:
            temporary.unlink(missing_ok=True)


def write_palette(accent, config_dir, theme_dir, wallpaper):
    color = hex_color(accent)
    selection = hex_color(mix((35, 36, 31), accent, 0.15))
    style_uri = (REPO / "waybar" / "style.css").as_uri()
    atomic_write(theme_dir / "waybar.css",
                 f'@import url("{style_uri}");\n@define-color wallpaper_accent #{color};\n')
    atomic_write(config_dir / "rofi" / "zen-wallpaper-colors.rasi",
                 f"* {{ accent: #{color}; selection: #{selection}; }}\n")
    atomic_write(config_dir / "hypr" / "wallpaper-accent", color + "\n")
    dunst_config = (REPO / "dunst" / "dunstrc").read_text()
    frame = hex_color(mix((35, 36, 31), accent, 0.24))
    dunst_config = dunst_config.replace('highlight = "#b7c3a2"', f'highlight = "#{color}"')
    dunst_config = dunst_config.replace('frame_color = "#404238"', f'frame_color = "#{frame}"')
    atomic_write(theme_dir / "dunstrc", dunst_config)
    lock_config = (REPO / "hypr" / "hyprlock.conf").read_text()
    wallpaper = wallpaper.resolve()
    if wallpaper.is_file() and "\n" not in str(wallpaper):
        path = str(wallpaper).replace("#", "##")
        lock_config = lock_config.replace("    # wallpaper-path", f"    path = {path}")
    atomic_write(theme_dir / "hyprlock.conf",
                 lock_config.replace("9ca989aa", color + "aa").replace("b7c3a2", color))


def main():
    if len(sys.argv) != 2:
        print(f"Usage: {sys.argv[0]} WALLPAPER", file=sys.stderr)
        return 2
    home = Path.home()
    config_dir = Path(os.environ.get("XDG_CONFIG_HOME") or home / ".config")
    theme_dir = Path(os.environ.get("XDG_STATE_HOME") or home / ".local" / "state") / "zen-hypr" / "theme"
    wallpaper = Path(sys.argv[1])
    try:
        accent = wallpaper_accent(wallpaper)
    except (OSError, subprocess.SubprocessError, ValueError):
        print("Could not extract wallpaper colors. Using the default moss accent.", file=sys.stderr)
        accent = MOSS
    write_palette(accent, config_dir, theme_dir, wallpaper)
    return 0


if __name__ == "__main__":
    sys.exit(main())
