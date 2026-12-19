# SNAKEVERSE v2.2 — itch.io Release Notes

## Highlights
- **Complete Phase 4 Feature Set**: 4 Classic Modes, 5-World Campaign with 2 Boss Encounters (*Prism Warden* & *Neon Overlord*), 5 Challenge Scenarios, Offline Deterministic Daily Challenge, 7 Unlockable Skins, and 12 Achievements.
- **Cross-Platform itch.io Packaging**: Organized into separate platform-ready downloads for Windows, Linux (x86_64), Web (HTML5), and Source.

## Fixes & Packaging Improvements in This Release
1. **Fixed Daily Challenge Seed Overflow in Lua (`src/daily/daily.lua`)**:
   - Previously, `daily.seedFromDate()` multiplied `h * 16777619` in IEEE 754 double-precision arithmetic (Lua 5.1 / LuaJIT), exceeding 53-bit integer precision and causing consecutive dates (e.g., `2026-12-12` vs `2026-12-13`) to collapse to the same seed.
   - Replaced with exact 16-bit split modular arithmetic (`16777619 = 256 * 65536 + 403`), fixing the failing Phase 4 unit test and ensuring LÖVE2D and HTML5 Web Edition generate identical Daily Challenges for every date.
2. **Repaired Linux Launcher & AppDir**:
   - Uncommented and configured `FUSE_PATH="$APPDIR/SNAKEVERSE.love"` in `SNAKEVERSE.AppDir/AppRun` so the launcher starts SNAKEVERSE directly instead of opening the generic LÖVE "No Game" screen.
   - Replaced the bloated 3.4 MB `releases/linux/SNAKEVERSE.love` (which accidentally bundled unused 1024px icon PNGs) with a clean ~260 KB `SNAKEVERSE.love` containing the fixed `daily.lua`.
   - Updated desktop metadata (`snakeverse.desktop`) and AppDir icon (`snakeverse.png` / `.DirIcon`) and added a portable `SNAKEVERSE.sh` launcher.
3. **Cleaned Windows Distribution**:
   - Re-fused `SNAKEVERSE.exe` using the original `love.exe` stub (preserving its embedded icon) and the updated `SNAKEVERSE.love`.
   - Removed duplicate `SNAKEVERSE-backup.exe` and upstream `changes.txt`; retained all 7 required runtime DLLs and `license.txt`.
4. **Validated HTML5 Web Build**:
   - Verified `web/index.html` has zero external network dependencies and valid JavaScript syntax; packaged as `SNAKEVERSE-Web.zip` with `index.html` at the archive root for direct itch.io browser play.
5. **Cleaned Source Package & Updated Documentation**:
   - Excluded binary build artifacts (`releases/`, `squashfs-root/`, empty `build/` and `releases/macos/`).
   - Rewrote `README.md` and added `Documentation/Controls.md` and `Documentation/Known-Issues.md` to accurately reflect the current v2.2 codebase.
