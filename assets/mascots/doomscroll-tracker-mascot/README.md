# Doomscroll Tracker Mascot — Complete Vector & Animation Source Bundle

Pure-vector `2000 × 2000` 4×4 sticker sheet (16 poses) with seamless 8-second looping CSS animations, outlined typography paths, and zero external dependencies.

## Package Structure

- `svg/doomscroll-tracker-mascot-animated-8s-v2.svg` — Final standalone animated SVG (open directly in any modern browser).
- `svg/doomscroll-tracker-mascot-static.svg` — Clean static vector version with the exact same fixed geometry, highlights, shoulder roots, and outlined text (no `<style>` block).
- `src/animations.css` — Standalone extracted CSS keyframes and shared timing variables (`--loop: 8s`, `--half: 4s`, `--quarter: 2s`, `--fifth: 1.6s`, `--eighth: 1s`).
- `src/build_mascot_svg.py` — Python build script to re-inject `src/animations.css` into the static SVG and validate XML well-formedness & unique IDs (includes the `fontTools` text-to-path outlining helper).
- `preview/index.html` — Lightweight browser previewer with dark/light backdrop toggle and animation pause/resume controls.

## Rebuilding After Editing CSS

```bash
python src/build_mascot_svg.py
```

## Named SVG Groups

- `#title` — Outlined header (`DOOMSCROLL TRACKER MASCOT`)
- `#pose-01-welcome` through `#pose-16-offline` — Each pose contains organized sub-groups for `shadow`, `body`, `face`, `arms`, `props`, `effects`, and `label`.
- Reusable `<defs>` symbols: `#base-ghost`, `#base-ghost-body`, `#base-ghost-face-patch`, `#head-highlight`, `#eye-standard`, `#sweat-drop`, `#heart-shape`, `#ground-shadow`, `#ground-shadow-wide`.
