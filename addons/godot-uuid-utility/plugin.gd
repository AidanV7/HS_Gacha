@tool
extends EditorPlugin

enum Action {
    UUIDV4_FAST,
    UUIDV4_SECURE,
    UUIDV7_FAST,
    UUIDV7_SECURE,
    UUIDV4_FAST_CURSOR,
    UUIDV4_SECURE_CURSOR,
    UUIDV7_FAST_CURSOR,
    UUIDV7_SECURE_CURSOR,
    VALIDATE_UUID,
}

const MENU_NAME: String = "Godot UUID Utility"
const STRG_ALT_U: Key = KEY_MASK_CTRL | KEY_MASK_ALT | KEY_U
const VALIDATION_DIALOG_SCENE: PackedScene = preload("uid://3qjvudmr748o")

var _submenu: PopupMenu = null
var _validation_dialog: ValidationDialog = null


func _enable_plugin() -> void:
    # Add autoloads here.
    pass


func _disable_plugin() -> void:
    # Remove autoloads here.
    pass


func _enter_tree() -> void:
    _submenu = PopupMenu.new()
    _submenu.add_item("New UUIDv4 to clipboard (fast)", Action.UUIDV4_FAST)
    _submenu.add_item("New UUIDv4 to clipboard (secure)", Action.UUIDV4_SECURE)
    _submenu.add_item("New UUIDv7 to clipboard (fast)", Action.UUIDV7_FAST)
    _submenu.add_item("New UUIDv7 to clipboard (secure)", Action.UUIDV7_SECURE)
    _submenu.add_separator()
    _submenu.add_item("New UUIDv4 at cursor (fast)", Action.UUIDV4_FAST_CURSOR)
    _submenu.add_item("New UUIDv4 at cursor (secure)", Action.UUIDV4_SECURE_CURSOR, STRG_ALT_U)
    _submenu.add_item("New UUIDv7 at cursor (fast)", Action.UUIDV7_FAST_CURSOR)
    _submenu.add_item("New UUIDv7 at cursor (secure)", Action.UUIDV7_SECURE_CURSOR)
    _submenu.add_separator()
    _submenu.add_item("UUID Validation", Action.VALIDATE_UUID)
    _submenu.id_pressed.connect(_on_action_pressed)
    add_tool_submenu_item(MENU_NAME, _submenu)
    _validation_dialog = VALIDATION_DIALOG_SCENE.instantiate()
    _validation_dialog.addon_name = MENU_NAME
    EditorInterface.get_base_control().add_child(_validation_dialog)


func _exit_tree() -> void:
    remove_tool_menu_item(MENU_NAME)
    if is_instance_valid(_submenu):
        _submenu.queue_free()
    _submenu = null
    if is_instance_valid(_validation_dialog):
        _validation_dialog.queue_free()
    _validation_dialog = null


func _on_action_pressed(action: Action) -> void:
    match action:
        Action.UUIDV4_FAST:
            _uuid_string_to_clipboard(UUID.v4())
        Action.UUIDV4_SECURE:
            _uuid_string_to_clipboard(UUID.v4_secure())
        Action.UUIDV7_FAST:
            _uuid_string_to_clipboard(UUID.v7())
        Action.UUIDV7_SECURE:
            _uuid_string_to_clipboard(UUID.v7_secure())
        Action.UUIDV4_FAST_CURSOR:
            _uuid_string_at_cursor(UUID.v4())
        Action.UUIDV4_SECURE_CURSOR:
            _uuid_string_at_cursor(UUID.v4_secure())
        Action.UUIDV7_FAST_CURSOR:
            _uuid_string_at_cursor(UUID.v7())
        Action.UUIDV7_SECURE_CURSOR:
            _uuid_string_at_cursor(UUID.v7_secure())
        Action.VALIDATE_UUID:
            _validation_dialog.open()
        _:
            return


func _uuid_string_to_clipboard(uuid: UUID) -> void:
    var uuid_string: String = uuid.to_string()
    DisplayServer.clipboard_set(uuid_string)
    print("[%s] Copied new UUIDv%s as String to clipboard: %s" % [
        MENU_NAME,
        uuid.get_version(),
        uuid_string,
    ])


func _uuid_string_at_cursor(uuid: UUID) -> void:
    var script_editor: ScriptEditor = EditorInterface.get_script_editor()
    var current_editor: ScriptEditorBase = script_editor.get_current_editor()
    if current_editor == null:
        printerr("[%s] _uuid_string_at_cursor(): current_editor is null" % MENU_NAME)
        return
    var code_editor: CodeEdit = current_editor.get_base_editor() as CodeEdit
    if code_editor == null:
        printerr("[%s] _uuid_string_at_cursor(): code_editor is null" % MENU_NAME)
        return
    var uuid_string: String = uuid.to_string()
    code_editor.insert_text_at_caret(uuid_string)
    code_editor.grab_focus()
    print("[%s] Inserted new UUIDv%s as String at cursor: %s" % [
        MENU_NAME,
        uuid.get_version(),
        uuid_string,
    ])
