extends Control

enum Phase {
	RUN,
	COLLAPSE,
	SEED,
	REWIND,
	END
}

@onready var sky: ColorRect = $Sky
@onready var glow: ColorRect = $Glow
@onready var sun: ColorRect = $Sun

@onready var lane_a: ColorRect = $RunnerLayer/LaneA
@onready var lane_b: ColorRect = $RunnerLayer/LaneB
@onready var lane_c: ColorRect = $RunnerLayer/LaneC
@onready var runner_shadow: ColorRect = $RunnerLayer/RunnerShadow
@onready var runner_body: ColorRect = $RunnerLayer/RunnerBody
@onready var runner_head: ColorRect = $RunnerLayer/RunnerHead
@onready var stress_tag: Label = $RunnerLayer/StressTag
@onready var crash_flash: ColorRect = $CrashFlash

@onready var seed_stage: Control = $SeedStage
@onready var seed_rect: ColorRect = $SeedStage/Seed
@onready var stem_rect: ColorRect = $SeedStage/Stem
@onready var leaf_l: ColorRect = $SeedStage/LeafL
@onready var leaf_r: ColorRect = $SeedStage/LeafR
@onready var growth_bar: ProgressBar = $SeedStage/GrowthBar
@onready var water_button: Button = $SeedStage/SeedActions/WaterButton
@onready var sun_button: Button = $SeedStage/SeedActions/SunButton
@onready var talk_button: Button = $SeedStage/SeedActions/TalkButton

@onready var narrative_text: RichTextLabel = $NarrativePanel/NarrativeText
@onready var stage_label: Label = $TopHUD/StageLabel
@onready var hint_label: Label = $TopHUD/HintLabel
@onready var stats_label: Label = $TopHUD/StatsLabel

@onready var primary_button: Button = $DecisionRow/PrimaryButton
@onready var secondary_button: Button = $DecisionRow/SecondaryButton
@onready var restart_button: Button = $DecisionRow/RestartButton

var phase: Phase = Phase.RUN
var run_progress: float = 0.0
var run_speed: float = 42.0
var lane_speed: float = 340.0
var base_runner_y: float = 516.0
var collapse_started: bool = false

var pressure: int = 5
var calmness: int = 0
var self_care: int = 0
var growth: float = 0.0

var rewind_index: int = 0
var rewind_events: Array[Dictionary] = [
	{
		"title": "学生时代：同学都在拼命卷成绩",
		"old": "我不能输，先把睡眠和兴趣都砍掉。",
		"new": "我依然努力，但先守住作息和节奏。",
		"old_effect": "pressure",
		"new_effect": "calm"
	},
	{
		"title": "工作初期：项目突发，所有人都在加班",
		"old": "硬扛到崩溃，谁都不求助。",
		"new": "先拆任务，再向同伴说明我的边界。",
		"old_effect": "pressure",
		"new_effect": "care"
	},
	{
		"title": "重大挫折再次来临",
		"old": "否定自己，觉得人生完了。",
		"new": "允许痛苦存在，但不放弃照顾自己。",
		"old_effect": "pressure",
		"new_effect": "care"
	}
]


func _ready() -> void:
	primary_button.pressed.connect(_on_primary_pressed)
	secondary_button.pressed.connect(_on_secondary_pressed)
	restart_button.pressed.connect(_on_restart_pressed)
	water_button.pressed.connect(_on_water_pressed)
	sun_button.pressed.connect(_on_sun_pressed)
	talk_button.pressed.connect(_on_talk_pressed)
	_reset_to_run()


func _process(delta: float) -> void:
	if phase == Phase.RUN:
		_update_run_animation(delta)
		_update_run_narrative()
		if run_progress >= 100.0:
			_begin_collapse()


func _update_run_animation(delta: float) -> void:
	for lane in [lane_a, lane_b, lane_c]:
		lane.position.x -= lane_speed * delta
		if lane.position.x < -340.0:
			lane.position.x += 1260.0

	var bob := sin(Time.get_ticks_msec() / 120.0) * 7.0
	runner_body.position.y = base_runner_y + bob
	runner_head.position.y = base_runner_y - 40.0 + bob
	runner_shadow.scale.x = 1.0 + abs(bob) * 0.015

	run_progress += delta * (run_speed + pressure * 0.6)
	stress_tag.text = "快点，再快点... %d%%" % int(run_progress)


func _update_run_narrative() -> void:
	if run_progress < 30.0:
		narrative_text.text = "你从不敢慢下来。学生时代、求职、工作，你总在和时间赛跑。"
	elif run_progress < 65.0:
		narrative_text.text = "任务越来越多，呼吸越来越浅。你开始分不清是在追梦，还是在逃离焦虑。"
	else:
		narrative_text.text = "你以为再冲一次就能穿过去，可身体和心已经在报警。"


func _begin_collapse() -> void:
	if collapse_started:
		return
	collapse_started = true
	phase = Phase.COLLAPSE
	stage_label.text = "阶段：撞墙"
	hint_label.text = "挫折降临，先允许自己停下来。"
	primary_button.disabled = true
	secondary_button.disabled = true
	stress_tag.text = "我真的跑不动了..."

	crash_flash.visible = true
	var tween := create_tween()
	tween.tween_property(crash_flash, "color:a", 0.6, 0.18)
	tween.tween_property(crash_flash, "color:a", 0.0, 0.42)
	tween.parallel().tween_property(runner_body, "rotation_degrees", 84.0, 0.6)
	tween.parallel().tween_property(runner_head, "rotation_degrees", 84.0, 0.6)
	tween.parallel().tween_property(runner_body, "position:y", 610.0, 0.6)
	tween.parallel().tween_property(runner_head, "position:y", 588.0, 0.6)
	tween.finished.connect(_enter_seed_phase)


func _enter_seed_phase() -> void:
	phase = Phase.SEED
	seed_stage.visible = true
	$RunnerLayer.visible = false
	sky.color = Color(0.149, 0.188, 0.239, 1)
	glow.color = Color(0.243, 0.305, 0.396, 0.35)
	sun.color = Color(0.82, 0.82, 0.9, 0.35)

	stage_label.text = "阶段：种子重养"
	hint_label.text = "点击“浇水/晒光/温柔对话”，把成长值养到 100。"
	narrative_text.text = "你把自己缩成一颗种子，埋进黑暗。\n这一次，你不再逼迫自己立刻好起来，而是慢慢照顾。"
	primary_button.text = "带着新心态回到过去"
	primary_button.disabled = true
	secondary_button.text = "我还想再养一会"
	secondary_button.disabled = false
	_update_stats()


func _on_water_pressed() -> void:
	if phase != Phase.SEED:
		return
	growth = min(100.0, growth + 12.0)
	self_care += 1
	narrative_text.text = "你给自己加了一点水分：好好吃饭，好好休息，不再拿透支当努力。"
	_refresh_seed_visuals()


func _on_sun_pressed() -> void:
	if phase != Phase.SEED:
		return
	growth = min(100.0, growth + 10.0)
	calmness += 1
	narrative_text.text = "你把自己放到光里：散步、晒太阳、慢一点呼吸。"
	_refresh_seed_visuals()


func _on_talk_pressed() -> void:
	if phase != Phase.SEED:
		return
	growth = min(100.0, growth + 14.0)
	calmness += 1
	self_care += 1
	narrative_text.text = "你开始用温柔语气和自己说话：你已经很努力了，允许你先活下来。"
	_refresh_seed_visuals()


func _refresh_seed_visuals() -> void:
	growth_bar.value = growth
	seed_rect.scale = Vector2.ONE * (1.0 + growth / 250.0)

	if growth >= 30.0:
		stem_rect.visible = true
	if growth >= 60.0:
		leaf_l.visible = true
	if growth >= 80.0:
		leaf_r.visible = true
	if growth >= 100.0:
		primary_button.disabled = false
		hint_label.text = "你已经长出新的根，点击按钮回到过去。"

	_update_stats()


func _enter_rewind_phase() -> void:
	phase = Phase.REWIND
	seed_stage.visible = false
	$RunnerLayer.visible = true
	runner_body.rotation_degrees = 0.0
	runner_head.rotation_degrees = 0.0
	runner_body.position = Vector2(255, 516)
	runner_head.position = Vector2(260, 476)
	stress_tag.text = "这次，我想换一种活法。"

	sky.color = Color(0.639, 0.831, 0.929, 1)
	glow.color = Color(1.0, 0.941, 0.761, 0.2)
	sun.color = Color(1.0, 0.89, 0.408, 0.9)

	stage_label.text = "阶段：回到过去"
	hint_label.text = "面对同样事件，选择“旧反应”或“新心态”。"
	primary_button.text = "沿旧惯性反应"
	secondary_button.text = "用新的心态回应"
	primary_button.disabled = false
	secondary_button.disabled = false
	rewind_index = 0
	_show_rewind_event()


func _show_rewind_event() -> void:
	if rewind_index >= rewind_events.size():
		_enter_end_phase()
		return

	var event: Dictionary = rewind_events[rewind_index]
	narrative_text.text = "%s\n\n旧反应：%s\n新心态：%s" % [event["title"], event["old"], event["new"]]
	stress_tag.text = "回溯 %d/%d" % [rewind_index + 1, rewind_events.size()]


func _enter_end_phase() -> void:
	phase = Phase.END
	stage_label.text = "阶段：新生"
	hint_label.text = "同样的人生，不同的内在姿态。"
	primary_button.visible = false
	secondary_button.visible = false
	restart_button.visible = true

	var ending_text := ""
	if self_care + calmness >= pressure:
		ending_text = "事情还是那些事情：学业、工作、责任、突发挫折。\n\n但你不再靠自我消耗去证明价值。\n你会努力，也会休息；会前进，也会停下照顾自己。\n\n你终于把自己，重新养了一遍。"
	else:
		ending_text = "你看见了旧模式，也看见了新的可能。\n\n改变不是一夜完成，但你已经拥有了暂停、觉察、照顾自己的能力。\n\n这一次，你不会再丢下自己。"

	narrative_text.text = ending_text
	stress_tag.text = "慢一点，也能走很远。"

	var finale := create_tween()
	finale.tween_property(sky, "color", Color(0.764, 0.921, 0.827, 1), 1.6)
	finale.parallel().tween_property(glow, "color", Color(0.98, 0.98, 0.83, 0.34), 1.6)
	finale.parallel().tween_property(sun, "color", Color(1.0, 0.92, 0.52, 1.0), 1.6)


func _on_primary_pressed() -> void:
	match phase:
		Phase.RUN:
			run_progress = min(100.0, run_progress + 12.0)
			pressure += 2
			run_speed += 2.0
			narrative_text.text = "你又逼了自己一把，短期更快了，但内在消耗也更重。"
			_update_stats()
		Phase.SEED:
			if growth >= 100.0:
				_enter_rewind_phase()
		Phase.REWIND:
			_apply_rewind_effect("old_effect")
		_:
			pass


func _on_secondary_pressed() -> void:
	match phase:
		Phase.RUN:
			calmness += 1
			pressure = max(0, pressure - 1)
			run_speed = max(36.0, run_speed - 1.5)
			narrative_text.text = "你放慢半拍，呼吸重新回到身体里。"
			_update_stats()
		Phase.SEED:
			growth = min(100.0, growth + 8.0)
			calmness += 1
			narrative_text.text = "你继续等待，不催促自己开花。"
			_refresh_seed_visuals()
		Phase.REWIND:
			_apply_rewind_effect("new_effect")
		_:
			pass


func _apply_rewind_effect(effect_key: String) -> void:
	if rewind_index >= rewind_events.size():
		return

	var event: Dictionary = rewind_events[rewind_index]
	var effect: String = event[effect_key]
	match effect:
		"pressure":
			pressure += 2
		"calm":
			calmness += 2
		"care":
			self_care += 2
		_:
			pass

	rewind_index += 1
	_update_stats()
	_show_rewind_event()


func _update_stats() -> void:
	stats_label.text = "压力 %d   平静 %d   自我照顾 %d" % [pressure, calmness, self_care]


func _reset_to_run() -> void:
	phase = Phase.RUN
	collapse_started = false
	run_progress = 0.0
	run_speed = 42.0
	lane_speed = 340.0
	pressure = 5
	calmness = 0
	self_care = 0
	growth = 0.0
	rewind_index = 0

	sky.color = Color(0.67451, 0.886275, 0.956863, 1)
	glow.color = Color(1, 0.956863, 0.772549, 0.2)
	sun.color = Color(1, 0.890196, 0.407843, 0.95)
	crash_flash.color.a = 0.05
	crash_flash.visible = false

	$RunnerLayer.visible = true
	seed_stage.visible = false
	runner_body.position = Vector2(255, 516)
	runner_head.position = Vector2(260, 476)
	runner_body.rotation_degrees = 0.0
	runner_head.rotation_degrees = 0.0
	runner_shadow.scale = Vector2.ONE
	stress_tag.text = "快点，再快点..."

	lane_a.position.x = 100
	lane_b.position.x = 520
	lane_c.position.x = 940

	seed_rect.scale = Vector2.ONE
	stem_rect.visible = false
	leaf_l.visible = false
	leaf_r.visible = false
	growth_bar.value = 0.0

	stage_label.text = "阶段：奔跑"
	hint_label.text = "左边按钮继续冲刺，右边按钮短暂停下呼吸。"
	narrative_text.text = "你从没停下来过。\n\n今天，你会如何走完这段路？"
	primary_button.visible = true
	secondary_button.visible = true
	primary_button.text = "继续冲刺"
	secondary_button.text = "深呼吸一下"
	primary_button.disabled = false
	secondary_button.disabled = false
	restart_button.visible = false
	_update_stats()


func _on_restart_pressed() -> void:
	_reset_to_run()
