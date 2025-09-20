extends RichTextLabel
class_name Objectives

# Turn a colored BBCode line into full grey (overrides inner colors).
func _to_grey(line: String) -> String:
	# Strip any nested color tags, then wrap with grey.
	var s := line
	s = s.replace("[color=yellow]", "")
	s = s.replace("[color=green]", "")
	s = s.replace("[/color]", "")
	return "[color=#888]" + s + "[/color]"

func update_objective(pizza_level: int, ramen_level: int) -> void:
	var lines: Array[String] = []

	# 1) Find pizza
	var line1 := "# [color=yellow]피자[/color]를 찾자"
	if pizza_level >= 1:
		line1 = _to_grey(line1)
	lines.append(line1)

	# 2) Find ramen
	var line2 := "# [color=yellow]라면[/color]을 찾자"
	if ramen_level >= 1:
		line2 = _to_grey(line2)
	lines.append(line2)

	# 3) Find microwave and heat pizza (only after pizza is found)
	if pizza_level >= 1:
		var line3 := "# [color=green]전자레인지[/color]를 찾아 [color=yellow]피자[/color]를 데우자"
		# complete when pizza is heated or already offered
		if pizza_level >= 2:
			line3 = _to_grey(line3)
		lines.append(line3)

	# 4) Find gas burner and boil ramen (only after ramen is found)
	if ramen_level >= 1:
		var line4 := "# [color=green]가스 버너[/color]를 찾아 [color=yellow]라면[/color]을 끓이자"
		# complete when ramen is boiled or already offered
		if ramen_level >= 2:
			line4 = _to_grey(line4)
		lines.append(line4)

	# 5) Find the shrine and offer (shows once either heated pizza or boiled ramen exists)
	if (pizza_level >= 2) or (ramen_level >= 2):
		var line5 := "# [color=green]피자라면 성소[/color]를 찾아 [color=yellow]데워진 피자[/color], [color=yellow]끓인 라면[/color]을 바치자"
		# complete when both items have been offered
		if (pizza_level >= 3) and (ramen_level >= 3):
			line5 = _to_grey(line5)
		lines.append(line5)

	# 6) Escape through the exit (shows only when both items are in the shrine)
	if (pizza_level >= 3) and (ramen_level >= 3):
		var line6 := "# [color=green]출구[/color]로 탈출하자"
		# If you later track exit completion, grey it out there.
		lines.append(line6)

	# Push to UI
	self.text = "\n\n".join(lines)
