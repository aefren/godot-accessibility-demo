# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Godot 4.6 accessibility demo ("Kingdom Conquest"). Shows how to integrate screen reader support (NVDA on Windows, with `DisplayServer.tts` as fallback) into games for blind or low-vision players. The two addons are the deliverable — `demo_menu.gd` is the example consumer.

## Running the Project

Open the directory in Godot 4.6 and press F5. No build system, external dependencies, or package managers.

- Main scene: `res://scenes/demo_menu.tscn`
- Registered autoload: `AXController` → `res://addons/godot-screenreader/scripts/AXController.gd`
- GDExtension: `nvda.gdextension` (project root, entry symbol `nvda_library_init`)

## Architecture

### Three-layer accessibility stack

```
TTS.gd (static router)
├── Windows + NVDA running → NvdaWrapper.gd → NVDA DLL
└── otherwise             → DisplayServer.tts (built-in Godot TTS)

AXController.gd (autoload node, singleton)
├── Loads user options/events from save files
├── Owns AXMenuManager (in-game accessibility menu)
└── Initializes Screenreader state

Screenreader.gd (static state manager)
├── Maintains a virtual DOM of all accessible Controls
├── Tracks focus, navigation, slider states
└── Calls TTS.speak() to announce changes

ax_*.gd wrappers (22 scripts in object_scripts/)
└── Attach to individual Godot Controls; emit announcements on focus/change
```

### Key files

| File | Purpose |
|------|---------|
| `addons/godot-screenreader/scripts/TTS.gd` | Single entry point for all speech output |
| `addons/godot-screenreader/scripts/Screenreader.gd` | DOM model + navigation state |
| `addons/godot-screenreader/scripts/AXController.gd` | Autoload singleton; initializes the system |
| `addons/nvda_integration/NvdaWrapper.gd` | Bridge to `nvdaControllerClient64.dll` |
| `nvda.gdextension` | Registers the `NVDA` singleton from the DLL |
| `scripts/demo_menu.gd` | Minimal example of the three accessibility rules |

### The three rules (from demo_menu.gd)

Every accessible Control must follow these rules — see `demo_menu.gd` for a canonical example:
1. `focus_mode = FOCUS_ALL` — allow keyboard navigation
2. Call `TTS.speak()` in `focus_entered` — announce the control when focused
3. Call `TTS.speak()` on scene load — orient the user to the current screen

### NVDA integration

`nvda.gdextension` must be at project root (not inside addons). It registers the `NVDA` singleton from the pre-built DLLs in `addons/nvda_integration/bin/`. On non-Windows or when NVDA is not running, `NvdaWrapper.is_using_nvda()` returns false and `TTS.gd` falls back to `DisplayServer.tts`.

## GDScript Style Guide

Follow Godot's official GDScript style conventions strictly:

### Naming

- **Classes**: `PascalCase` (`class_name AccessibleMenuExample`)
- **Nodes and variables**: `snake_case` (`var dom_root`, `var pressed_keys`)
- **Constants and enums**: `SCREAMING_SNAKE_CASE` (`const EVENT_FILE`, `const AX_PATH`)
- **Functions**: `snake_case` (`func _ready()`, `func set_dom_root()`)
- **Signals**: `snake_case` past tense (`signal focus_changed`)
- **Private functions**: `_` prefix (`func _enable_screenreader()`)
- **Files**: `snake_case.gd` (`ax_button.gd`, `demo_menu.gd`)
- **Accessibility wrappers**: `ax_<godot_class_lowercase>.gd`

### Typing

- **Static typing required** on all declarations:
  - Variables: `var name: String = ""`
  - Parameters: `func speak(text: String, interrupt: bool = false) -> void:`
  - Return types: `-> void`, `-> bool`, `-> Control`, etc.
  - Typed arrays: `var items: Array[Control] = []`

### Format

- **Max 100 characters per line**. Break long lines with `\` or implicit parentheses.
- **Max 50 lines per function**. Extract subfunctions if a function grows beyond that.
- **Tabs for indentation** (Godot standard, not spaces).
- **One blank line** between functions. **Two blank lines** between logical sections.
- Group in order: `class_name` → `extends` → `##` docstring → signals → constants → `@export` vars → public vars → private vars (`_prefixed`) → `@onready` vars → lifecycle (`_ready`, `_process`, `_input`) → public methods → private methods.

### Patterns in this project

- `@static_unload` for static utility classes (`Screenreader`, `TTS`, `HCController`, `NvdaWrapper`)
- `AXController` is an autoload singleton — reference it by name, never by `class_name`
- Accessibility signals: connect `focus_entered` → call `TTS.speak(text, true)` where `true` interrupts ongoing speech
