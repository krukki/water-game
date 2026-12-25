class_name Stall
## The menu at the counter of the black market.

## shown: gets the menu, and again each time it is made anew. left: when you walk away.
static func open(root: Control, run: Run, shown: Callable, left: Callable, row := -1) -> void:
	var market := run.market
	var menu := [null]
	var rows := market.offers.map(func(offer): return _row(run, offer, func():
		var at: int = menu[0].row_in_focus()
		if market.buy(offer.key):
			menu[0].queue_free()
			Stall.open(root, run, shown, left, at)))
	var about := "%s\n\"%s\"" % [Lang.t("You carry %d salvage. Here it is worth something at once") % run.pot, Lang.t(Market.LINES[int(market.opens) % Market.LINES.size()])]
	menu[0] = Menu.open(root, "Black market", about, rows, "Leave")
	menu[0].keep(row)
	menu[0].closed.connect(left)
	shown.call(menu[0])

static func _row(run: Run, offer: Dictionary, do: Callable) -> Dictionary:
	var no := run.market.refused(offer)
	var row := {text = "", note = "", price = offer.price, off = no != "", do = do}
	match offer.kind:
		"chip":
			row.text = Lang.t(Data.CHIPS[offer.id].name)
			row.note = Lang.t(Data.CHIPS[offer.id].about)
			var black := run.wakes(offer.id)
			if black:
				row.colour = Color(0.85, 0.65, 1)
				row.note += "\n" + Lang.t("Wakes up %s: %s") % [Lang.t(Data.BLACK[black].name), Lang.t(Data.BLACK[black].about)]
		"gun":
			row.text = Lang.t(Data.GUNS[offer.id].name)
			row.note = Lang.t("In place of your %s") % Lang.t(run.player.guns[run.gives_way()].data.name) if run.player.guns.size() >= run.gun_slots() else Lang.t("For your empty slot")
		"heal":
			row.text = Lang.t("Patch yourself up")
			row.note = Lang.t("All of your health, at once")
		"secret":
			row.text = Lang.t("A secret about %s") % Lang.t(Data.BOSSES[offer.id].name)
			row.note = Lang.t("Where it waits, and where it hurts: you hit it %d%% harder") % roundi(Market.SECRET * 100)
	if no and no != Market.POOR:
		row.note = Lang.t(no)
	return row
