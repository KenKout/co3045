class_name Fx
extends RefCounted
## Floating text feedback ("+25.000đ", "Đổ rồi!").


static func float_text(parent: Node, text: String, pos: Vector3, color: Color, size := 56) -> void:
	var l := Mat.label3d(text, size, color)
	parent.add_child(l)
	l.global_position = pos
	l.scale = Vector3.ONE * 0.4
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "global_position", pos + Vector3(0, 1.4, 0), 1.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	tw.tween_property(l, "modulate:a", 0.0, 0.4).set_delay(0.8)
	tw.chain().tween_callback(l.queue_free)
