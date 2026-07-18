# Godot Accessible Menu Example

Minimal example of screen reader integration in Godot 4. Uses NVDA on Windows, falls back to built-in `DisplayServer.tts` on other platforms.

## Prerequisites

- Godot 4.2+
- Windows (for NVDA support — other OS use system TTS)
- NVDA installed and running (optional, but recommended for testing)

## How to run this example

Open the project folder in Godot and press F5.

## Integration guide

To add screen reader support to your own project:

### 1. Copy the addons

Copy these two folders into your project:

```
addons/godot-screenreader/
addons/nvda_integration/
```

### 2. Copy `nvda.gdextension` to your project root

This file is included in this repository's root. Copy it to the root of your own project (next to `project.godot`). It **must** be at the root, not inside the addons folder. It registers the `NVDA` singleton from the DLL.

### 3. Register the autoload

Go to **Project > Project Settings > Globals** and add:

- Path: `res://addons/godot-screenreader/scripts/AXController.gd`
- Name: `AXController`

### 4. Enable low-processor mode

Add this to an **autoload** `_ready()` so it applies to every scene:

```gdscript
OS.low_processor_usage_mode = true
```

Without this, NVDA rescans the accessibility tree every frame and freezes for 2-3 seconds.

> In this example it is set in `scripts/demo_menu.gd` since there is only one scene. In a real project, place it in an autoload.

### 5. Implement a toggle shortcut

`OS.low_processor_usage_mode = true` disables continuous rendering, which stops animations from playing. A sighted user may want to turn it off to see animations. A blind user will want it on to prevent NVDA from freezing.

Provide a shortcut to toggle it on/off so each user can choose. This demo uses **Ctrl+Shift+F12** — choose whatever shortcut fits your game. See `scripts/demo_menu.gd` for the implementation.

### 6. Follow the three accessibility rules

Every interactive Control must follow these rules:

**Rule 1** — Make it focusable:

```gdscript
button.focus_mode = Control.FOCUS_ALL
```

**Rule 2** — Announce on focus:

```gdscript
button.focus_entered.connect(func() -> void:
    TTS.speak("Button description here.", true)
)
```

**Rule 3** — Announce on scene enter:

```gdscript
func _notification(what: int) -> void:
    if what == NOTIFICATION_VISIBILITY_CHANGED and is_visible():
        first_button.grab_focus()
        TTS.speak("Main menu.", true)
```

See `scripts/demo_menu.gd` and `scenes/demo_menu.tscn` for a complete working example.

## Keyboard controls (this example)

| Key | Action |
|-----|--------|
| Up / Down | Navigate menu options |
| Enter | Select current option |
| Escape | Quit |
| Ctrl+Shift+F12 | Toggle low-processor mode |

## License

This demo's own code is released under the [MIT License](LICENSE). The bundled `godot-screenreader` and `nvda_integration` addons are also MIT licensed (Copyright 2024 badgernested/PunishedFelix). Original NVDA integration by NightBlade.
