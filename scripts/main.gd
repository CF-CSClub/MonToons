extends Control

@onready var prev_map_button: Button = $RootMargin/Layout/Toolbar/ToolbarPadding/ToolbarRow/PrevMapButton
@onready var map_select: OptionButton = $RootMargin/Layout/Toolbar/ToolbarPadding/ToolbarRow/MapSelect
@onready var next_map_button: Button = $RootMargin/Layout/Toolbar/ToolbarPadding/ToolbarRow/NextMapButton
@onready var open_rules_button: Button = $RootMargin/Layout/Toolbar/ToolbarPadding/ToolbarRow/OpenRulesButton
@onready var refresh_button: Button = $RootMargin/Layout/Toolbar/ToolbarPadding/ToolbarRow/RefreshButton
@onready var current_map_label: Label = $RootMargin/Layout/ContentSplit/BoardPanel/BoardPadding/BoardLayout/CurrentMapLabel
@onready var map_texture: TextureRect = $RootMargin/Layout/ContentSplit/BoardPanel/BoardPadding/BoardLayout/MapTexture
@onready var token_list: ItemList = $RootMargin/Layout/ContentSplit/Sidebar/SidebarPadding/SidebarLayout/TokenList
@onready var selected_token_label: Label = $RootMargin/Layout/ContentSplit/Sidebar/SidebarPadding/SidebarLayout/SelectedTokenLabel
@onready var token_preview: TextureRect = $RootMargin/Layout/ContentSplit/Sidebar/SidebarPadding/SidebarLayout/TokenPreviewFrame/TokenPreview
@onready var status_label: Label = $RootMargin/Layout/FooterPanel/FooterPadding/FooterLabel

var current_map_index := 0


func _ready() -> void:
	DisplayServer.window_set_title("MonToons")
	_configure_controls()
	_connect_signals()
	_refresh_asset_views()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_LEFT:
				_cycle_map(-1)
			KEY_RIGHT:
				_cycle_map(1)
			KEY_R:
				_open_rulesbook()


func _configure_controls() -> void:
	map_texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map_texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	token_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	token_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	token_list.fixed_icon_size = Vector2i(72, 72)
	token_list.max_columns = 1


func _connect_signals() -> void:
	prev_map_button.pressed.connect(func() -> void:
		_cycle_map(-1)
	)
	next_map_button.pressed.connect(func() -> void:
		_cycle_map(1)
	)
	open_rules_button.pressed.connect(_open_rulesbook)
	refresh_button.pressed.connect(_refresh_asset_views)
	map_select.item_selected.connect(_on_map_selected)
	token_list.item_selected.connect(_on_token_selected)


func _refresh_asset_views() -> void:
	AssetCatalog.refresh()
	_populate_map_picker()
	_populate_token_list()
	_update_rulesbook_state()

	if AssetCatalog.battle_maps.is_empty():
		current_map_label.text = "No battle maps found."
		map_texture.texture = null
		status_label.text = "Add PNG battle maps in Battle Maps/ to preview them here."
	else:
		_select_map(clampi(current_map_index, 0, AssetCatalog.battle_maps.size() - 1))

	if AssetCatalog.character_tokens.is_empty():
		selected_token_label.text = "No character tokens found."
		token_preview.texture = null
	elif token_list.item_count > 0:
		token_list.select(0)
		_show_token(0)


func _populate_map_picker() -> void:
	map_select.clear()

	for asset in AssetCatalog.battle_maps:
		map_select.add_item(asset.name)

	prev_map_button.disabled = AssetCatalog.battle_maps.size() <= 1
	next_map_button.disabled = AssetCatalog.battle_maps.size() <= 1
	map_select.disabled = AssetCatalog.battle_maps.is_empty()


func _populate_token_list() -> void:
	token_list.clear()

	for asset in AssetCatalog.character_tokens:
		var texture := load(asset.path) as Texture2D
		token_list.add_item(asset.name, texture, true)


func _update_rulesbook_state() -> void:
	open_rules_button.disabled = not AssetCatalog.has_rulesbook()


func _select_map(index: int) -> void:
	if AssetCatalog.battle_maps.is_empty():
		return

	current_map_index = wrapi(index, 0, AssetCatalog.battle_maps.size())
	map_select.select(current_map_index)

	var asset: Dictionary = AssetCatalog.battle_maps[current_map_index]
	current_map_label.text = asset.name
	map_texture.texture = load(asset.path) as Texture2D
	status_label.text = "Left/Right arrows switch maps. Press R to open the rulesbook."


func _cycle_map(direction: int) -> void:
	if AssetCatalog.battle_maps.is_empty():
		return
	_select_map(current_map_index + direction)


func _show_token(index: int) -> void:
	if index < 0 or index >= AssetCatalog.character_tokens.size():
		return

	var asset: Dictionary = AssetCatalog.character_tokens[index]
	selected_token_label.text = "Selected Token: %s" % asset.name
	token_preview.texture = load(asset.path) as Texture2D


func _open_rulesbook() -> void:
	if not AssetCatalog.has_rulesbook():
		status_label.text = "Rulesbook not found in Reference/Rules."
		return

	var error := OS.shell_open(AssetCatalog.get_rulesbook_global_path())
	if error != OK:
		status_label.text = "Couldn't open the rulesbook from Godot."
	else:
		status_label.text = "Opened rulesbook: %s" % AssetCatalog.get_rulesbook_path()


func _on_map_selected(index: int) -> void:
	_select_map(index)


func _on_token_selected(index: int) -> void:
	_show_token(index)
