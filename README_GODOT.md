# Godot Setup

Open [project.godot](/Users/saketh/Developer/MonToons/project.godot) in Godot 4.5+.

What is set up:

- A desktop-first 2D project with a `1600x900` design size.
- `canvas_items` stretch mode with `expand` aspect for monitor-friendly scaling.
- An autoload at [autoloads/asset_catalog.gd](/Users/saketh/Developer/MonToons/autoloads/asset_catalog.gd) that indexes battle maps, character tokens, and the rulesbook.
- A starter scene at [scenes/main.tscn](/Users/saketh/Developer/MonToons/scenes/main.tscn) that lets you browse maps, preview tokens, refresh assets, and open the rules PDF.

The current scene is a prototype shell so we can start building gameplay on top of real assets instead of a blank project.
