extends Node
# Review-recording autopilot.
# Completely inert unless the process environment sets ECHOES_AUTOPILOT=1
# (only used by the simulator screen-recording workflow). It touches nothing
# in normal play: it just presses the same UI buttons and emits the same
# board taps a human would, so a recording can be produced unattended.

const LightEngine := preload("res://scripts/engine.gd")

func _ready() -> void:
    if OS.get_environment("ECHOES_AUTOPILOT") != "1":
        process_mode = Node.PROCESS_MODE_DISABLED
        return
    _boot.call_deferred()

func _boot() -> void:
    await get_tree().process_frame
    await get_tree().process_frame
    await _run()
    print("AUTOPILOT_DONE")

func _wait(seconds: float) -> void:
    await get_tree().create_timer(seconds).timeout

func _find(node: Node, target: String) -> Node:
    if String(node.name) == target:
        return node
    for child in node.get_children():
        var hit := _find(child, target)
        if hit != null:
            return hit
    return null

func _press(button_name: String) -> void:
    var node := _find(get_tree().root, button_name)
    if node == null:
        print("AUTOPILOT_MISS ", button_name)
        return
    if node is BaseButton:
        (node as BaseButton).disabled = false
    node.emit_signal("pressed")
    print("AUTOPILOT_PRESS ", button_name)

func _solve_current_window() -> void:
    var main := get_tree().current_scene
    if main == null:
        print("AUTOPILOT_NO_MAIN")
        return
    var board = main.get("_board")
    var st = main.get("state")
    if board == null or st == null:
        print("AUTOPILOT_NO_BOARD")
        return
    var level: Dictionary = st.level
    for piece in level.get("pieces", []):
        if not LightEngine.is_rotatable(piece):
            continue
        var x := int(piece["x"])
        var y := int(piece["y"])
        var key: String = LightEngine.cell_key(x, y)
        var states := LightEngine.piece_turn_states(piece)
        var current := int(st.rots.get(key, int(piece.get("start", 0))))
        var target := int(piece.get("sol", current))
        var need := posmod(target - current, states)
        for _i in range(need):
            if bool(st.solved):
                break
            board.cell_tapped.emit(x, y)
            print("AUTOPILOT_TAP ", x, " ", y)
            await _wait(1.25)
    print("AUTOPILOT_SOLVED ", bool(st.solved))

func _run() -> void:
    # Title screen.
    await _wait(3.5)
    _press("PrimaryButton")
    await _wait(2.6)
    # Chapter card.
    _press("EnterChapterButton")
    await _wait(3.2)
    await _wait(1.4)
    # Window 1: play it out tap by tap.
    await _solve_current_window()
    await _wait(3.6)
    # Result card, then the next window.
    _press("NextWindowButton")
    await _wait(3.2)
    await _wait(1.4)
    await _solve_current_window()
    await _wait(4.0)