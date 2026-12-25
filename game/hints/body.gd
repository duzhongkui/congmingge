extends RichTextLabel

# Measure before applying links. Some mobile text servers otherwise treat
# an entire stretch of Chinese text between spaces as a single word.
const ATOM := "(?:[A-I][1-9]|[0-9]+)"
const EQUATION := ATOM+"(?: *[+×−÷=] *"+ATOM+")+"
const NOTES := "[A-I][1-9] \\([1-9](?:[、,] ?[1-9])*\\)"
const WORD := "[A-Za-z0-9]+(?:[’'-][A-Za-z]+)*"
const UNIT := "[（(「【\\[]*(?:"+NOTES+"|"+EQUATION+"|[0-9]+[+×−÷]|"+WORD+"|.)[，。；：？！、）)」】,.;:!?\\]]*"
static var units := RegEx.create_from_string(UNIT)
static var coordinates := RegEx.create_from_string("(?<![A-Za-z0-9])([A-I])([1-9])(?![A-Za-z0-9])")

func setup(h, source: String, area: ScrollContainer) -> void:
	name = "HintText"
	fit_content = true
	scroll_active = false
	autowrap_mode = TextServer.AUTOWRAP_OFF
	mouse_filter = Control.MOUSE_FILTER_PASS
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_color_override("default_color",h.colors.ink)
	add_theme_font_override("normal_font",h.theme.default_font)
	meta_underlined = true
	meta_clicked.connect(h.board.point_to)
	area.add_child(self)
	var n: int = h.board.model.n
	for k in n:
		var col := String.chr(65+k)
		if (col+" 列") in source or ("column "+col) in source:
			h.board.named_axes.append(k)
		if ("第 %d 行" % (k+1)) in source or ("row %d" % (k+1)) in source:
			h.board.named_axes.append(n+k)
	var width := int(area.size.x)
	var fs := 26 if h.L.english else 27
	compose(h,source,width,fs,6)
	if get_content_height()>area.size.y:
		compose(h,source,width,fs-2,3)
	if get_content_height()>area.size.y:
		var bar := area.get_v_scroll_bar()
		compose(h,source,width-ceili(bar.get_combined_minimum_size().x)-32,fs-2,3)
		var arrow = h.picture("icons/down.svg",area.position.x+width-30-bar.get_combined_minimum_size().x,area.position.y+area.size.y-32,26,26)
		arrow.modulate = h.colors.key
		bar.value_changed.connect(func(value): arrow.visible = value+bar.page<bar.max_value-1)
	h.board.show_hint_marks(h.growth.p.effects and h.data.effects_strength>0)

func compose(h, source: String, width: int, fs: int, spacing: int) -> void:
	clear()
	size.x = width
	add_theme_font_size_override("normal_font_size",fs)
	add_theme_constant_override("line_separation",spacing)
	var wrapped := wrap_lines(source,get_theme_font("normal_font"),fs,width-4)
	var n: int = h.board.model.n
	var pos := 0
	for hit in coordinates.search_all(wrapped):
		var col := hit.get_string(1).unicode_at(0)-65
		var row := int(hit.get_string(2))-1
		if col>=n or row>=n: continue
		var index := row*n+col
		if not h.board.coordinate_links.has(index): h.board.coordinate_links.append(index)
		add_text(wrapped.substr(pos,hit.get_start()-pos))
		push_meta(index)
		push_color(h.colors.key.lerp(h.colors.ink,.23))
		add_text(hit.get_string())
		pop()
		pop()
		pos = hit.get_end()
	add_text(wrapped.substr(pos))

# Keep explicit paragraphs, short equations, coordinates and punctuation
# intact. Measure complete lines so kerning and fallback fonts are included.
static func wrap_lines(source: String, font: Font, fs: int, width: int) -> String:
	var lines := PackedStringArray()
	for paragraph in source.split("\n"):
		var line := ""
		for hit in units.search_all(paragraph):
			var part := hit.get_string()
			if part==" ":
				if line: line += part
				continue
			if line and font.get_string_size(line+part,0,-1,fs).x>width:
				lines.append(line.strip_edges())
				line = ""
			line += part
		lines.append(line.strip_edges())
	return "\n".join(lines)
