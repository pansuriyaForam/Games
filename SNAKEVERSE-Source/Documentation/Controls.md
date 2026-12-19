# SNAKEVERSE — Controls Reference

## In-Game Controls

| Action | Keyboard | Mouse / Touch |
| :--- | :--- | :--- |
| Move Up | `Up Arrow` or `W` | Swipe Up or On-Screen D-Pad Up |
| Move Down | `Down Arrow` or `S` | Swipe Down or On-Screen D-Pad Down |
| Move Left | `Left Arrow` or `A` | Swipe Left or On-Screen D-Pad Left |
| Move Right | `Right Arrow` or `D` | Swipe Right or On-Screen D-Pad Right |
| Pause / Resume | `P`, `Space`, or `Esc` | Click / Tap Pause button in HUD |
| Quick Restart | `R` | Click / Tap Restart button |
| Mute / Unmute Audio | `M` | Click / Tap Sound button in HUD |
| Toggle Fullscreen | `F11` | Settings menu (Desktop LÖVE2D) |

## Menu & Overlay Navigation

| Action | Keyboard | Mouse / Touch |
| :--- | :--- | :--- |
| Previous Option | `Up Arrow`, `W`, `Left Arrow`, or `A` | Hover / Move pointer |
| Next Option | `Down Arrow`, `S`, `Right Arrow`, `D`, or `Tab` | Hover / Move pointer |
| Activate / Confirm | `Enter` or `Space` | Left Click / Tap |
| Back / Close Overlay | `Esc` | Back button |
| Restart from Pause / Game Over / Victory | `R` | Restart button |

## Input Notes
- **2-Slot Direction Queue**: Rapid two-key turns (for example, pressing `Up` then `Right` within a single grid tick) are buffered and executed sequentially on consecutive ticks, while direct 180-degree reversals are safely ignored.
- **On-Screen D-Pad**: Can be toggled in the Settings menu for touchscreens or mouse-only play.
