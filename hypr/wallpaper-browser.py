#!/usr/bin/env python3
"""Browse wallpapers visually and print the selected path."""
import math
import os
import re
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from functools import lru_cache
from pathlib import Path

import cairo
import gi

gi.require_version("Gtk", "3.0")
gi.require_version("Gdk", "3.0")
gi.require_version("GdkPixbuf", "2.0")
gi.require_foreign("cairo")
from gi.repository import Gdk, GdkPixbuf, GLib, Gtk

VISIBLE_THUMBNAILS = 5
EXTENSIONS = {".jpg", ".jpeg", ".png", ".webp"}
STYLE = b"""
@define-color picker_accent #b7c3a2;
window.wallpapers {
    background: #23241f;
    color: #e9e6dc;
    border: 1px solid #404238;
    border-radius: 16px;
}
.wallpapers entry {
    background: #1c1d1a;
    color: #e9e6dc;
    border: 1px solid #404238;
    border-radius: 8px;
    padding: 6px 9px;
}
.wallpapers entry:focus { border-color: @picker_accent; }
.wallpapers entry image { color: #b0b0a1; }
.wallpapers entry selection { background: #353a2e; color: #e9e6dc; }
.wallpapers button {
    background: #2c2e26;
    background-image: none;
    color: #e9e6dc;
    text-shadow: none;
    box-shadow: none;
    border: 1px solid transparent;
    border-radius: 7px;
}
.wallpapers button.tile { padding: 3px; }
.wallpapers button:hover, .wallpapers button:focus {
    border-color: @picker_accent;
    background: #353a2e;
    outline: none;
}
.wallpapers button.tile.selected {
    border-color: @picker_accent;
    background: alpha(@picker_accent, 0.14);
}
.wallpapers button.apply {
    padding: 4px 12px;
    background: alpha(@picker_accent, 0.18);
    border-color: alpha(@picker_accent, 0.4);
}
.wallpapers button.apply:hover, .wallpapers button.apply:focus {
    background: alpha(@picker_accent, 0.26);
    border-color: @picker_accent;
}
.wallpapers button.apply:disabled {
    background: #2c2e26;
    border-color: transparent;
}
.wallpapers .preview { background: #1c1d1a; border-radius: 9px; }
.wallpapers button:disabled { color: #828578; }
.wallpapers .muted { color: #b0b0a1; }
"""


def picker_style(accent_file):
    try:
        color = accent_file.read_text(encoding="utf-8").strip()
    except (OSError, UnicodeError):
        return STYLE
    if not re.fullmatch(r"[0-9a-fA-F]{6}", color):
        return STYLE
    return STYLE + f"\n@define-color picker_accent #{color};\n".encode("ascii")


def collect_images(current, bundled, libraries):
    images = {}

    def add(path, label):
        try:
            if path.is_file() and os.access(path, os.R_OK):
                resolved = path.resolve(strict=True)
                if "\n" not in str(resolved):
                    images.setdefault(resolved, label)
        except OSError:
            pass

    add(current, "Current wallpaper")
    add(bundled, "Bundled Slate")
    for library in libraries:
        for folder, directories, files in os.walk(library):
            directories[:] = sorted(d for d in directories if not d.startswith("."))
            for name in sorted(files):
                path = Path(folder, name)
                if not name.startswith(".") and path.suffix.lower() in EXTENSIONS:
                    add(path, str(path.relative_to(library)))
    return list(images.items())


def load_image(path, width, height):
    _, original_width, original_height = GdkPixbuf.Pixbuf.get_file_info(str(path))
    if not original_width or not original_height:
        return decode_thumbnail(path, width, height)
    try:
        if original_width * height >= original_height * width:
            pixbuf = GdkPixbuf.Pixbuf.new_from_file_at_scale(str(path), -1, height, True)
        else:
            pixbuf = GdkPixbuf.Pixbuf.new_from_file_at_scale(str(path), width, -1, True)
    except GLib.Error:
        return decode_thumbnail(path, width, height)
    # Normalize decoder rounding before taking the centered crop.
    if pixbuf.get_width() < width or pixbuf.get_height() < height:
        pixbuf = pixbuf.scale_simple(
            max(width, pixbuf.get_width()), max(height, pixbuf.get_height()),
            GdkPixbuf.InterpType.BILINEAR,
        )
    x = (pixbuf.get_width() - width) // 2
    y = (pixbuf.get_height() - height) // 2
    return pixbuf.new_subpixbuf(x, y, width, height).copy()


def decode_thumbnail(path, width, height):
    """Fall back if the system image loader cannot decode a local file."""
    dimensions = f"{width}x{height}"
    try:
        rgba = subprocess.check_output(
            ["magick", "-limit", "thread", "1", str(path), "-auto-orient",
             "-thumbnail", dimensions + "^", "-gravity", "center",
             "-extent", dimensions, "-depth", "8", "rgba:-"],
            stderr=subprocess.DEVNULL, timeout=10,
        )
    except (OSError, subprocess.SubprocessError):
        return None
    if len(rgba) != width * height * 4:
        return None
    return GdkPixbuf.Pixbuf.new_from_bytes(
        GLib.Bytes.new(rgba), GdkPixbuf.Colorspace.RGB, True, 8, width, height, width * 4,
    )


@lru_cache(maxsize=24)
def thumbnail(path, width, height):
    return load_image(path, width, height)


def thumbnail_surface(pixbuf, scale):
    width, height = pixbuf.get_width(), pixbuf.get_height()
    surface = cairo.ImageSurface(cairo.FORMAT_ARGB32, width, height)
    context = cairo.Context(surface)
    radius = 5 * scale
    for x, y, angle in ((width-radius, radius, -90),
                        (width-radius, height-radius, 0),
                        (radius, height-radius, 90),
                        (radius, radius, 180)):
        context.arc(x, y, radius, math.radians(angle), math.radians(angle + 90))
    context.close_path()
    context.clip()
    Gdk.cairo_set_source_pixbuf(context, pixbuf, 0, 0)
    context.paint()
    surface.set_device_scale(scale, scale)
    return surface


def filmstrip_start(index, count):
    return max(0, min(index - VISIBLE_THUMBNAILS // 2, count - VISIBLE_THUMBNAILS))


class Browser:
    def __init__(self, images):
        self.images = images
        self.filtered = images
        self.index = 0
        self.result = None
        self.closed = False
        self.preview_revision = 0
        self.strip_revision = 0
        self.strip_state = None
        self.preview_job = None
        self.preview_ready = False
        self.strip_jobs = []
        self.buttons = {}
        self.executor = ThreadPoolExecutor(max_workers=2)

        self.window = Gtk.Window(title="zen-hypr Wallpaper Picker")
        self.window.set_decorated(False)
        self.window.set_resizable(False)
        self.window.get_style_context().add_class("wallpapers")
        self.window.connect("destroy", self.close)
        self.window.connect("key-press-event", self.on_key_press)

        display = Gdk.Display.get_default()
        monitor = display.get_primary_monitor() or display.get_monitor(0)
        bounds = monitor.get_workarea()
        self.preview_width = max(160, min(756, bounds.width - 56, (bounds.height - 185) * 16 // 9))
        self.preview_height = self.preview_width * 9 // 16
        self.thumb_width = (self.preview_width - 4 * 8 - VISIBLE_THUMBNAILS * 8) // VISIBLE_THUMBNAILS
        self.thumb_height = max(1, self.thumb_width * 9 // 16)

        body = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=10, margin=14)
        self.window.add(body)

        self.search_panel = Gtk.Revealer()
        self.search_panel.set_transition_type(Gtk.RevealerTransitionType.NONE)
        self.search = Gtk.SearchEntry(placeholder_text="壁紙")
        self.search.connect("changed", self.filter_images)
        self.search.connect("activate", lambda *_: self.apply_selected())
        self.search_panel.add(self.search)
        self.search_panel.set_no_show_all(True)
        body.pack_start(self.search_panel, False, False, 0)

        self.preview = Gtk.Image()
        self.preview.set_size_request(self.preview_width, self.preview_height)
        self.preview.get_style_context().add_class("preview")
        body.pack_start(self.preview, False, False, 0)

        self.strip = Gtk.Box(spacing=8, halign=Gtk.Align.CENTER)
        self.strip.set_size_request(self.preview_width, self.thumb_height + 8)
        body.pack_start(self.strip, False, False, 0)

        footer = Gtk.Box()
        self.search_button = self.icon_button("system-search-symbolic", "Search (/)", self.toggle_search)
        footer.pack_start(self.search_button, False, False, 0)

        navigation = Gtk.Box(spacing=8, halign=Gtk.Align.CENTER)
        self.previous = self.icon_button("go-previous-symbolic", "Previous wallpaper", lambda: self.move(-1))
        self.next = self.icon_button("go-next-symbolic", "Next wallpaper", lambda: self.move(1))
        self.counter = Gtk.Label(width_chars=13)
        self.counter.get_style_context().add_class("muted")
        for widget in (self.previous, self.counter, self.next):
            navigation.pack_start(widget, False, False, 0)
        footer.set_center_widget(navigation)

        self.apply_button = Gtk.Button(label="適用")
        self.apply_button.get_accessible().set_name("Apply wallpaper")
        self.apply_button.set_tooltip_text("Apply (Enter)")
        self.apply_button.get_style_context().add_class("apply")
        self.apply_button.connect("clicked", lambda *_: self.apply_selected())
        footer.pack_end(self.apply_button, False, False, 0)
        body.pack_start(footer, False, False, 0)

        self.window.show_all()
        self.refresh()
        self.apply_button.grab_focus()

    @staticmethod
    def icon_button(icon, label, callback):
        button = Gtk.Button.new_from_icon_name(icon, Gtk.IconSize.BUTTON)
        button.get_accessible().set_name(label)
        button.set_tooltip_text(label)
        button.connect("clicked", lambda *_: callback())
        return button

    def close(self, *_):
        self.closed = True
        self.executor.shutdown(wait=False, cancel_futures=True)
        Gtk.main_quit()

    def toggle_search(self):
        if self.search_panel.get_visible():
            self.search_panel.hide()
            self.search.set_text("")
            self.apply_button.grab_focus()
        else:
            self.search.show()
            self.search_panel.show()
            self.search_panel.set_reveal_child(True)
            self.search.grab_focus()

    def filter_images(self, entry):
        words = entry.get_text().casefold().split()
        self.filtered = [
            (path, label) for path, label in self.images
            if all(word in f"{label} {path}".casefold() for word in words)
        ]
        self.index = 0
        self.strip_state = None
        self.refresh()

    def select(self, index):
        if 0 <= index < len(self.filtered) and index != self.index:
            self.index = index
            self.refresh()

    def move(self, offset):
        if self.filtered:
            self.select(max(0, min(len(self.filtered) - 1, self.index + offset)))

    def apply_selected(self):
        if self.filtered and self.preview_ready:
            self.result = self.filtered[self.index][0]
            self.window.destroy()

    def on_key_press(self, _window, event):
        if event.keyval == Gdk.KEY_Escape:
            self.window.destroy()
        elif event.keyval in (Gdk.KEY_Return, Gdk.KEY_KP_Enter):
            self.apply_selected()
        elif event.keyval == Gdk.KEY_Page_Up:
            self.move(-VISIBLE_THUMBNAILS)
        elif event.keyval == Gdk.KEY_Page_Down:
            self.move(VISIBLE_THUMBNAILS)
        elif self.search.is_focus():
            return False
        elif event.keyval == Gdk.KEY_slash:
            self.toggle_search()
        elif event.keyval == Gdk.KEY_Left:
            self.move(-1)
        elif event.keyval == Gdk.KEY_Right:
            self.move(1)
        else:
            return False
        return True

    def show_image(self, image, kind, revision, scale, future):
        if self.closed or revision != getattr(self, f"{kind}_revision"):
            return False
        try:
            pixbuf = future.result()
        except (GLib.Error, OSError):
            pixbuf = None
        if kind == "preview":
            self.preview_ready = pixbuf is not None
            self.apply_button.set_sensitive(self.preview_ready)
        if pixbuf is None:
            image.set_from_icon_name("image-missing-symbolic", Gtk.IconSize.DIALOG)
        else:
            image.set_from_surface(thumbnail_surface(pixbuf, scale))
        return False

    def queue_image(self, path, image, width, height, kind, revision):
        scale = self.window.get_scale_factor()
        loader = load_image if kind == "preview" else thumbnail
        job = self.executor.submit(loader, path, width * scale, height * scale)
        job.add_done_callback(
            lambda done: GLib.idle_add(self.show_image, image, kind, revision, scale, done)
        )
        return job

    def refresh_strip(self):
        start = filmstrip_start(self.index, len(self.filtered))
        visible = self.filtered[start:start + VISIBLE_THUMBNAILS]
        state = (start, tuple(path for path, _ in visible))
        if self.strip_state != state:
            focused_index = next((i for i, button in self.buttons.items() if button.is_focus()), None)
            self.strip_state = state
            self.strip_revision += 1
            for job in self.strip_jobs:
                job.cancel()
            self.strip_jobs = []
            self.buttons = {}
            for child in self.strip.get_children():
                self.strip.remove(child)
            for index, (path, label) in enumerate(visible, start):
                button = Gtk.Button()
                button.get_style_context().add_class("tile")
                button.get_accessible().set_name(label)
                button.connect("clicked", lambda _button, i=index: self.select(i))
                image = Gtk.Image()
                image.set_size_request(self.thumb_width, self.thumb_height)
                button.add(image)
                self.strip.pack_start(button, False, False, 0)
                self.buttons[index] = button
                self.strip_jobs.append(self.queue_image(
                    path, image, self.thumb_width, self.thumb_height, "strip", self.strip_revision,
                ))
            self.strip.show_all()
            if focused_index is not None and self.index in self.buttons:
                self.buttons[self.index].grab_focus()

        for index, button in self.buttons.items():
            style = button.get_style_context()
            if index == self.index:
                style.add_class("selected")
            else:
                style.remove_class("selected")

    def refresh(self):
        count = len(self.filtered)
        self.counter.set_text(f"{self.index + 1} / {count}" if count else "検索結果なし")
        self.previous.set_sensitive(self.index > 0)
        self.next.set_sensitive(self.index + 1 < count)
        self.preview_ready = False
        self.apply_button.set_sensitive(False)
        self.preview.clear()
        self.preview_revision += 1
        if self.preview_job:
            self.preview_job.cancel()
        if count:
            path = self.filtered[self.index][0]
            self.preview_job = self.queue_image(
                path, self.preview, self.preview_width, self.preview_height,
                "preview", self.preview_revision,
            )
        self.refresh_strip()


def main():
    if len(sys.argv) < 4:
        return 2
    GLib.set_prgname("org.zenhypr.Wallpapers")
    initialized, _ = Gtk.init_check()
    if not initialized:
        print("Wallpaper picker could not connect to the graphical session.", file=sys.stderr)
        return 2
    current, bundled, *libraries = map(Path, sys.argv[1:])
    provider = Gtk.CssProvider()
    provider.load_from_data(picker_style(current.parent / "wallpaper-accent"))
    Gtk.StyleContext.add_provider_for_screen(
        Gdk.Screen.get_default(), provider, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION,
    )
    browser = Browser(collect_images(current, bundled, libraries))
    Gtk.main()
    if browser.result:
        print(browser.result)
        return 0
    return 10


if __name__ == "__main__":
    sys.exit(main())
