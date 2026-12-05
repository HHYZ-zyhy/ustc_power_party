extends AudioStreamPlayer

## Imported WAVs carry no loop metadata, so enable a full-length forward
## loop on the stream itself before playback starts.
func _ready() -> void:
	var w := stream as AudioStreamWAV
	if w != null:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(w.get_length() * w.mix_rate)
	# 无头测试不需要声音；dummy 音频驱动下 play() 的 playback 会在退出时
	# 挂在 AudioServer 上，造成资源泄漏告警。
	if DisplayServer.get_name() == "headless":
		return
	if not GameStateData.SOUND_ENABLED:
		return
	play()

func _exit_tree() -> void:
	# 场景释放/退出时先停播，避免 AudioServer 清理顺序报 playback 泄漏。
	stop()
