class_name BreachBoard
extends Node3D
## The mission board: a card for every Breach on offer, with the boss standing on it.

const WIDE := 0.84
const TALL := 1.3
const MIDDLE := 2.44
const FACE := -0.33
const SONAR := "
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec4 colour : source_color;
uniform float kind = 0.0;
void fragment() {
	vec2 at = floor(vec2(UV.x * 64.0, UV.y * 36.0)) / vec2(64.0, 36.0);
	vec2 off = (at - 0.5) * vec2(1.78, 1.0);
	float light = 0.05;
	if (kind < 0.5) {
		float far = length(off);
		float turn = fract(atan(off.y, off.x) / 6.28318 - TIME * 0.22);
		light += step(far, 0.47) * (pow(turn, 6.0) * 0.8 + 0.06);
		light += step(abs(fract(far * 6.4) - 0.5), 0.06) * step(far, 0.47) * 0.35;
		float blip = step(0.975, fract(sin(dot(floor(off * 14.0), vec2(12.9, 78.2))) * 43758.5)) * step(far, 0.44);
		light += blip * (0.25 + pow(turn, 3.0) * 1.5);
	} else {
		float wave = 0.5 + 0.17 * sin(at.x * 21.0 + TIME * 3.0) * sin(at.x * 5.0 - TIME) + 0.11 * sin(at.x * 47.0 - TIME * 5.0);
		light += step(abs(at.y - wave), 0.03) * 1.1;
		light += step(abs(fract(at.x * 8.0) - 0.5), 0.03) * 0.12 + step(abs(fract(at.y * 5.0) - 0.5), 0.05) * 0.12;
	}
	ALBEDO = colour.rgb * light * (0.85 + 0.15 * sin(FRAGCOORD.y * 1.6));
}"

var cards: Array[Node3D] = []
var figures: Array[Rig] = []
var lamps: Array[Node3D] = []
var ticker: Label3D
var title: Label3D
var news := ""
var clock := 0.0
## The card being read about, or -1.
var picked := -1

func build() -> void:
	add_child(Models.make("board", Color(1, 0.75, 0.3)))
	# Cork behind the cards, held by a brass edge.
	var cork := Sheet.new()
	cork.box(Vector3(0, 2.37, -0.345), Vector3(5.2, 2.36, 0.03), Color.WHITE, 1.4)
	cork.show(self, Sea.painted("cloth", Color(0.62, 0.40, 0.24)))
	var sign := Sheet.new()
	sign.box(Vector3(0, 3.36, -0.3), Vector3(3.3, 0.36, 0.06), Color.WHITE)
	sign.show(self, Paint.glow(Color(1, 0.35, 0.5), 1.5), false)
	title = words("PICK YOUR POISON", Vector3(0, 3.36, -0.262), 3.1, 0.0042, Color(0.12, 0.02, 0.08))
	for side in [-1, 1]:
		_screen(Vector3(side * 2.2, 3.33, -0.31), Vector2(0.72, 0.42), float(side > 0), Color(0.3, 1, 0.5) if side < 0 else Color(1, 0.6, 0.2))
	var bar := Sheet.new()
	bar.box(Vector3(0, 1.56, -0.3), Vector3(5.1, 0.24, 0.06), Color.WHITE)
	bar.show(self, Sea.painted("plate", Color(0.08, 0.08, 0.1)))
	ticker = words("", Vector3(0, 1.56, -0.262), 5.0, 0.0034, Color(1, 0.75, 0.25))

## After a change of language.
func speak() -> void:
	title.text = Lang.t("PICK YOUR POISON")
	pin(Game.offers)

## Clears the board and pins up what is on offer now.
func pin(offers: Array) -> void:
	for card in cards:
		card.queue_free()
	cards.clear()
	figures.clear()
	lamps.clear()
	news = "      +++      ".join(["TRENCH EXCHANGE: LUNGS UP 4%", "DO NOT FEED THE OWNER", "MARKET ELEVATOR WORKS AGAIN", "LOST: ONE LEFT ARM, SENTIMENTAL", "TODAY'S AIR IS FREE FOR MEMBERS", "THE EEL IS WATCHING"].map(Lang.t)) + "      +++      "
	var gap := minf(0.92, 5.0 / offers.size())
	var strings := Sheet.new()
	for i in offers.size():
		var card := _card(offers[i])
		card.position = Vector3((i - (offers.size() - 1) / 2.0) * gap, MIDDLE + 0.03 * sin(i * 2.4), FACE)
		card.rotation.z = 0.025 * sin(i * 3.7 + 1)
		if gap < WIDE + 0.03:
			card.scale = Vector3.ONE * (gap - 0.03) / WIDE
		add_child(card)
		cards.append(card)

func _card(offer: Dictionary) -> Node3D:
	var card := Node3D.new()
	var hot: bool = offer.elapsed > 0
	var colour := Color(1, 0.3, 0.25) if hot else Color(0.25, 0.9, 0.8)
	var head := "HOT BREACH" if hot else "BREACH"
	if offer.district == "blackwater":
		colour = Color(0.75, 0.35, 1)
		head = "BLACKWATER"
	if offer.get("daily", ""):
		colour = Color(1, 0.75, 0.2)
		head = "DAILY DIVE"
	var boss: Dictionary = Data.BOSSES[offer.boss]
	var paper := Sheet.new()
	paper.box(Vector3.ZERO, Vector3(WIDE, TALL, 0.03), Color.WHITE)
	paper.show(card, Sea.painted("plate", colour.lerp(Color(0.95, 0.9, 0.78), 0.72)))
	var strip := Sheet.new()
	strip.box(Vector3(0, TALL / 2 - 0.1, 0.02), Vector3(WIDE, 0.18, 0.02), Color.WHITE)
	strip.show(card, Paint.glow(colour, 1.3), false)
	_on(card, head, Vector3(0, TALL / 2 - 0.1, 0.034), WIDE - 0.1, 0.0031, Color(0.08, 0.03, 0.08))
	# The boss stands in a lit box cut into the card.
	var box := Sheet.new()
	box.box(Vector3(0, 0.12, 0.02), Vector3(WIDE - 0.12, 0.62, 0.012), Color.WHITE)
	box.show(card, Sea.painted("wall_scales", boss.glow.darkened(0.55)))
	var shelf := Sheet.new()
	shelf.box(Vector3(0, -0.2, 0.09), Vector3(WIDE - 0.08, 0.035, 0.17), Color.WHITE)
	shelf.box(Vector3(0, 0.44, 0.05), Vector3(WIDE - 0.08, 0.03, 0.09), Color.WHITE)
	shelf.show(card, Sea.painted("metal", Color(1, 0.8, 0.4)))
	var figure := Looks.figure("boss_" + offer.boss, boss.glow, boss.glow, 1.0)
	fit(figure, 0.56, 0.66)
	figure.position += Vector3(0, -0.18, 0.09)
	figure.rotation.y = PI
	card.add_child(figure)
	figures.append(figure)
	_on(card, Lang.t(boss.name).to_upper(), Vector3(0, -0.275, 0.02), WIDE - 0.1, 0.0026, Color(0.35, 0.02, 0.08))
	_on(card, Lang.t(Data.OBJECTIVES[offer.objective].name).to_upper(), Vector3(0, -0.375, 0.02), WIDE - 0.1, 0.0021, Color(0.1, 0.1, 0.16))
	var left := Clock.new()
	left.left -= offer.elapsed
	_on(card, Lang.t("%s LEFT") % left.text(), Vector3(-0.19, -0.475, 0.02), 0.36, 0.0021, Color(0.1, 0.1, 0.16))
	# Danger lamps, one for each step.
	for i in 5:
		var lamp := Sheet.new()
		lamp.box(Vector3(0.08 + i * 0.072, -0.475, 0.025), Vector3(0.05, 0.05, 0.03), Color.WHITE)
		lamp.show(card, Paint.glow(Color(1, 0.3, 0.15), 1.6) if i < roundi(left.danger()) else Sea.painted("plate", Color(0.2, 0.16, 0.18)), false)
	var note := ""
	if offer.rivals:
		note = Lang.t("INSIDE: AN INVADER") if offer.rivals.size() == 1 else Lang.t("INSIDE: %d INVADERS") % offer.rivals.size()
	elif offer.event != "calm":
		note = Lang.t(Data.EVENTS[offer.event].name).to_upper()
	else:
		note = "QUIET, FOR NOW"
	_on(card, note, Vector3(0, -0.575, 0.02), WIDE - 0.1, 0.0019, colour.darkened(0.55))
	var pin := MeshInstance3D.new()
	pin.mesh = SphereMesh.new()
	pin.mesh.radius = 0.028
	pin.mesh.height = 0.056
	pin.mesh.radial_segments = 8
	pin.mesh.rings = 4
	pin.material_override = Paint.glow(Color(1, 0.2, 0.25), 1.2)
	pin.position = Vector3(0, TALL / 2 + 0.01, 0.04)
	card.add_child(pin)
	return card

## Makes a figure this tall at most, and this wide.
static func fit(figure: Node3D, tall: float, wide: float) -> void:
	var whole := AABB()
	for part: MeshInstance3D in figure.find_children("*", "MeshInstance3D", true, false):
		var at := part.transform
		var above := part.get_parent()
		while above != figure:
			at = above.transform * at
			above = above.get_parent()
		whole = at * part.get_aabb() if whole.size == Vector3.ZERO else whole.merge(at * part.get_aabb())
	var size := minf(tall / whole.size.y, wide / whole.size.x)
	figure.scale = Vector3.ONE * size
	figure.position = Vector3(whole.get_center().x * size, -whole.position.y * size, 0)

func words(text: String, at: Vector3, wide: float, size: float, colour: Color) -> Label3D:
	return _on(self, text, at, wide, size, colour)

func _on(holder: Node3D, text: String, at: Vector3, wide: float, size: float, colour: Color) -> Label3D:
	text = Lang.t(text)
	var label := Label3D.new()
	label.text = text
	label.font = Menu.the_font()
	label.font_size = 32
	label.outline_size = 0
	label.pixel_size = minf(size, wide / maxf(1, label.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x))
	label.modulate = colour
	label.position = at
	label.double_sided = false
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	holder.add_child(label)
	return label

func _screen(at: Vector3, size: Vector2, kind: float, colour: Color) -> void:
	var edge := Sheet.new()
	edge.box(at, Vector3(size.x + 0.08, size.y + 0.08, 0.06), Color.WHITE)
	edge.show(self, Sea.painted("metal", Color(0.8, 0.65, 0.35)))
	var shown := MeshInstance3D.new()
	shown.mesh = QuadMesh.new()
	shown.mesh.size = size
	shown.position = at + Vector3(0, 0, 0.034)
	var paint := ShaderMaterial.new()
	paint.shader = Shader.new()
	paint.shader.code = SONAR
	paint.set_shader_parameter("kind", kind)
	paint.set_shader_parameter("colour", colour)
	shown.material_override = paint
	add_child(shown)

func tick(delta: float, close: bool) -> void:
	clock += delta
	var from := int(clock * 7) % news.length()
	ticker.text = (news + news).substr(from, 46)
	for i in cards.size():
		var out := 0.14 if i == picked else 0.0
		cards[i].position.z = lerpf(cards[i].position.z, FACE + out, minf(1, delta * 9))
		if close:
			if i == picked:
				figures[i].rotation.y += delta * 0.9
			else:
				figures[i].rotation.y = lerp_angle(figures[i].rotation.y, PI, minf(1, delta * 5))
			figures[i].pose(delta)
