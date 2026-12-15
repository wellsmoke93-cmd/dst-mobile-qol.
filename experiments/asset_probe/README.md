# Survivor Toolkit: feasibility probe

This is an isolated experiment based on R72, not an update to R72.
Run mobile_asset_probe.lua in the local console while inside a world. It uses
only native HUD widgets and creates a procedural original compass symbol, a
toggle button, an API presence report and a close button. It automatically
cleans up after 90 seconds. It never writes saves, loads arbitrary external
textures, alters game functions or sends RPCs.

"API+" means the named function is exposed, not that it accepts custom files.
"AtlasContains/OK" proves only the standard square atlas recognizes its entry.
Take a screenshot of the panel and test Toggle icon, then Close. Do not copy
files into the installed game bundle or disable device security to run it.

The companion build_atlas.py creates an original 128x128 PNG, a single-mipmap
premultiplied RGBA KTEX and an XML atlas; it validates dimensions, pitch, byte
count and each decoded pixel. Format reference:
https://github.com/nsimplex/ktools/blob/master/src/common/ktex/specs.cpp
https://github.com/nsimplex/ktools/blob/master/src/common/ktex/ktex.cpp
This is an offline format experiment, NOT a proven mobile texture import.
Official mobile mod support is explicitly absent:
https://playdigious.helpshift.com/hc/en/39-don-t-starve-together/faq/823-can-i-add-mods/

Tests from repository root:
  texluac -p experiments/asset_probe/mobile_asset_probe.lua
  texlua experiments/asset_probe/test_mock.lua
  python3 experiments/asset_probe/build_atlas.py

Mock test validates widget allocation count, toggle states, restart, manual close,
timeout and failure cleanup. It is not a game engine emulator. Native glyph uses
many rectangles to prove the concept; a production fallback needs a smaller
widget budget or lightweight vector-like geometry.
