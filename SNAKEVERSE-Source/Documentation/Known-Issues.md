# SNAKEVERSE — Known Issues & Testing Status

## Platform Verification Summary

1. **Tested Successfully (Automated & Runtime)**
   - **Lua Syntax (LuaJIT 2.1)**: All 22 Lua source and test files parsed with 0 errors using the bundled `libluajit-5.1.so.2`.
   - **Automated Unit Tests (`phase2_tests.lua`, `phase3_tests.lua`, `phase4_tests.lua`)**: 17/17 tests passed against the bundled LuaJIT 2.1 runtime, including the fixed Daily Challenge deterministic seed test (verified identical to `web/index.html` BigInt output in Node.js).
   - **Linux Portable Bundle Launch Check (`SNAKEVERSE-Linux-x86_64.tar.gz`)**: Extracted into `/tmp` and executed `./SNAKEVERSE.sh`; verified executable permissions, relative path resolution, and that `AppRun` invokes `bin/love --fused "$APPDIR/SNAKEVERSE.love"` with all bundled `.so` libraries loading cleanly (stopped at OpenGL 2.1 window creation because the headless build VM has no X11/OpenGL display).
   - **Web Edition JavaScript Syntax**: `web/index.html` inline script validated with `node --check` (0 syntax errors) and verified to have 0 external URL dependencies.
   - **Archive Integrity**: All ZIP and `.tar.gz` archives verified for integrity, required files, and fused `.exe` ZIP-tail validity.

2. **Inspected but Not Executed Interactively**
   - **Windows (`SNAKEVERSE-Windows.zip`)**: Fused executable (`SNAKEVERSE.exe`) structure, embedded ZIP integrity, and presence of all 7 required DLLs (`love.dll`, `lua51.dll`, `SDL2.dll`, `OpenAL32.dll`, `mpg123.dll`, `msvcp120.dll`, `msvcr120.dll`) were verified on Linux, but the executable was **not** executed on a Windows machine.
   - **Linux Graphical / Audio Gameplay**: Bundled binary and library loading were verified from `/tmp`, but interactive OpenGL rendering and audio playback were not tested on a physical desktop display.
   - **Web (`SNAKEVERSE-Web.zip`)**: Verified HTML structure, zero external assets, and JS syntax, but not interactively played inside a live desktop or mobile browser.

3. **Not Included / Unable to Produce**
   - **macOS Build**: No macOS build existed in the project (`releases/macos/` was empty), so no macOS package is included. macOS users can run the game from `SNAKEVERSE-Source.zip` with LÖVE2D 11.4+.
   - **Single-File Linux `.AppImage`**: `appimagetool` and `mksquashfs` were not available in the build environment. Instead, a verified portable `SNAKEVERSE.AppDir` archive (`SNAKEVERSE-Linux-x86_64.tar.gz`) is provided, along with a 1-line command in `Linux/README-Linux.md` to pack it into a single-file `.AppImage` on any Linux machine with `appimagetool`.

## Known Limitations
- **Linux System Libraries**: While LÖVE 11.5, LuaJIT, SDL2, OpenAL, FreeType, and audio codecs are bundled in `SNAKEVERSE.AppDir/lib/`, standard OS-level graphics/audio libraries (glibc, OpenGL/Mesa, X11/Wayland, PulseAudio/PipeWire/ALSA) are expected on the host Linux system.
- **Web Audio Autoplay Policy**: Modern browsers require a user click or keypress before unlocking Web Audio playback; audio in the Web Edition begins after the first interaction.
- **Independent Save Storage**: The LÖVE2D desktop edition saves to LÖVE's local save directory (`snakeverse`), while the Web Edition saves to browser `localStorage`; saves do not sync between Desktop and Web.
