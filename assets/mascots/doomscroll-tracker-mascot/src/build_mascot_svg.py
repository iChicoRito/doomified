#!/usr/bin/env python3
"""
Build script for the Doomscroll Tracker Mascot 16-pose vector sheet.

Rebuilds `svg/doomscroll-tracker-mascot-animated-8s-v2.svg` by injecting
`src/animations.css` into `svg/doomscroll-tracker-mascot-static.svg` and
validating XML well-formedness and unique element IDs.

Also includes the `text_to_svg_path()` helper (via `fontTools`) used to convert
live SVG `<text>` labels into portable vector `<path>` outlines.
"""

from pathlib import Path
import re
import xml.etree.ElementTree as ET

SVG_NS = "http://www.w3.org/2000/svg"
XLINK_NS = "http://www.w3.org/1999/xlink"
ET.register_namespace("", SVG_NS)
ET.register_namespace("xlink", XLINK_NS)


def text_to_svg_path(text: str, cx: float, baseline_y: float, target_cap_height: float,
                     font_path: str, tracking: float = 0.035) -> str:
    """Convert uppercase text into a centered SVG <path> `d` string using fontTools."""
    from fontTools.ttLib import TTFont
    from fontTools.pens.svgPathPen import SVGPathPen
    from fontTools.pens.transformPen import TransformPen

    font = TTFont(font_path)
    glyph_set = font.getGlyphSet()
    cmap = font.getBestCmap()
    hmtx = font["hmtx"]
    upm = font["head"].unitsPerEm
    os2 = font["OS/2"]
    cap_height = getattr(os2, "sCapHeight", None) or int(upm * 0.72)

    scale = target_cap_height / cap_height
    advances = [hmtx[cmap[ord(ch)]][0] if cmap.get(ord(ch)) else upm * 0.3 for ch in text]
    extra_track = upm * tracking
    total_w = sum(advances) + extra_track * max(0, len(text) - 1)
    cur_x = cx - (total_w * scale) / 2.0

    parts = []
    for i, ch in enumerate(text):
        gname = cmap.get(ord(ch))
        if gname is not None and ch != " ":
            pen = SVGPathPen(glyph_set)
            tpen = TransformPen(pen, (scale, 0, 0, -scale, cur_x, baseline_y))
            glyph_set[gname].draw(tpen)
            d = pen.getCommands()
            if d:
                d = re.sub(r"-?\d+\.\d+", lambda m: f"{float(m.group(0)):.1f}", d)
                parts.append(d)
        cur_x += (advances[i] + extra_track) * scale
    return " ".join(parts)


def build_animated_svg(static_svg_path: Path, css_path: Path, output_svg_path: Path) -> None:
    """Inject animations.css into the static SVG and validate XML + unique IDs."""
    root = ET.fromstring(static_svg_path.read_text(encoding="utf-8"))
    defs = root.find(f"{{{SVG_NS}}}defs")
    if defs is None:
        raise ValueError("Missing <defs> element in static SVG.")

    # Remove existing <style> if present
    existing = defs.find(f"{{{SVG_NS}}}style")
    if existing is not None:
        defs.remove(existing)

    style_el = ET.SubElement(defs, f"{{{SVG_NS}}}style", {"type": "text/css"})
    style_el.text = "\n" + css_path.read_text(encoding="utf-8").strip() + "\n"

    for el in root.iter():
        if el.attrib.get("id") == "svg-title":
            el.text = "Doomscroll Tracker Mascot — 8s Seamless Animated 16-Pose SVG"
        elif el.attrib.get("id") == "svg-desc":
            el.text = (
                "Pure-vector 4x4 animated sticker sheet on an 8-second master loop with "
                "smooth CSS animations across all 16 mascot poses, props, effects, and floor shadows."
            )

    svg_text = ET.tostring(root, encoding="unicode")

    # Validate XML and unique IDs
    check_root = ET.fromstring(svg_text)
    ids = [el.attrib["id"] for el in check_root.iter() if "id" in el.attrib]
    dups = sorted({i for i in ids if ids.count(i) > 1})
    if dups:
        raise ValueError(f"Duplicate SVG IDs detected: {dups}")

    output_svg_path.parent.mkdir(parents=True, exist_ok=True)
    output_svg_path.write_text(svg_text, encoding="utf-8")
    print(f"Built {output_svg_path} ({len(svg_text):,} bytes, {len(ids)} unique IDs)")


if __name__ == "__main__":
    base = Path(__file__).resolve().parent.parent
    build_animated_svg(
        static_svg_path=base / "svg" / "doomscroll-tracker-mascot-static.svg",
        css_path=base / "src" / "animations.css",
        output_svg_path=base / "svg" / "doomscroll-tracker-mascot-animated-8s-v2.svg",
    )
