extends Node
# Review-recording autopilot.
# Completely inert unless the process environment sets ECHOES_AUTOPILOT=1
# (only used by the simulator screen-recording workflow). It presses the same
# UI buttons and emits the same board taps a human would, so a screen
# recording can be produced unattended. It writes a marker file when the
# demo run is complete so the recorder knows when to stop.

const LightEngine := preload("res://scripts/engine.gd")

const TICK := 1.3
const MARKER := "user://autopilot_done"
const LOGPATH := "user://autopilot.log"

var _phase := "boot"
var _acc := 0.0
var _hold := 0.0
var _press_count := 0
var _log_file: FileAccess = null

func _ready() -> void:
    if OS.get_environment("ECHOES_AUTOPILOT") != "1":
        process_mode = Node.PROCESS_MODE_DISABLED
        return
    _log_file = FileAccess.open(LOGPATH, FileAccess.WRITE)
    _log("autopilot start")
    set_process(true)

func _log(msg: String) -> void:
    if _log_file != null:
        _log_file.store_line("%s  %s" % [str(Time.get_ticks_msec()), msg])
        _log_file.flush()

func _find(node: Node, target: String) -> Node:
    if String(node.name) == target:
        return node
    for child in node.get_children():
        var hit := _find(child, target)
        if hit != null:
            return hit
    return null

func _press(button_name: String) -> bool:
    var node := _find(get_tree().root, button_name)
    if node == null:
        return false
    if node is BaseButton and not (node as BaseButton).is_visible_in_tree():
        return false
    if node is BaseButton:
        (node as BaseButton).disabled = false
    node.emit_signal("pressed")
    _log("press " + button_name)
    return true

func _screen() -> String:
    var m := get_tree().current_scene
    if m == null:
        return ""
    return String(m.get("_screen"))

func _state():
    var m := get_tree().current_scene
    if m == null:
        return null
    return m.get("state")

func _tap_one() -> bool:
    var m := get_tree().current_scene
    if m == null:
        return false
    var st = m.get("state")
    var board = m.get("_board")
    if st == null or board == null:
        return false
    var level: Dictionary = st.level
    for piece in level.get("pieces", []):
        if not LightEngine.is_rotatable(piece):
            continue
        var x := int(piece["x"])
        var y := int(piece["y"])
        var key: String = LightEngine.cell_key(x, y)
        var current := int(st.rots.get(key, int(piece.get("start", 0))))
        if current == int(piece.get("sol", current)):
            continue
        board.cell_tapped.emit(x, y)
        _log("tap %d,%d" % [x, y])
        return true
    return false

func _process(delta: float) -> void:
    if _phase == "done":
        return
    if _hold > 0.0:
        _hold -= delta
        return
    _acc += delta
    if _acc < TICK:
        return
    _acc = 0.0
    _step()

func _step() -> void:
    var screen := _screen()
    var st = _state()
    if screen == "" or st == null:
        return

    if _phase == "boot" or _phase == "title":
        if screen == "title":
            if _press_count >= 6:
                return
            _press_count += 1
            if _press("PrimaryButton"):
                _phase = "intro"
                _hold = 2.4

        return

    if _phase == "intro":
        if _press("EnterChapterButton"):
            _phase = "play1"
            _press_count = 0
            _hold = 2.6
        return

    if _phase == "play1":
        if screen != "game":
            return
        if bool(st.solved):
            _phase = "result1"
            _hold = 3.0
            _log("window 1 solved")
            return
        _tap_one()
        return

    if _phase == "result1":
        if _press("NextWindowButton"):
            _phase = "play2"
            _hold = 2.6
        return

    if _phase == "play2":
        if screen != "game":
            return
        if bool(st.solved):
            _log("window 2 solved")
            _hold = 3.2
            _phase = "done"
            var f := FileAccess.open(MARKER, FileAccess.WRITE)
            if f != null:
                f.store_line("done")
                f.close()
            _log("autopilot done")
            return
        _tap_one()
        return