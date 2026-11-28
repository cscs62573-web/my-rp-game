extends Node

@onready var world := get_parent()

func execute(raw_text: String) -> void:
	var cmd_text := raw_text.strip_edges()
	var parts := cmd_text.split(" ", false)
	if parts.is_empty():
		return
	var cmd := parts[0].to_lower()
	var my_id := multiplayer.get_unique_id()

	match cmd:
		"/help":
			world.chat_history.append_text("[color=yellow]Команды: /id, /me, /do, /try, /pay [ID] [сумма], /report [текст][/color]\n")
		"/ahelp":
			if world.admin_ids.has(my_id):
				world.chat_history.append_text("[color=orange]Админ: /ans [ID] [текст], /tp [ID], /gethere [ID], /givemoney [ID] [сумма], /kick [ID][/color]\n")
		"/id", "/players":
			_rpc_request_ids.rpc_id(1, "all" if cmd == "/players" else (parts[1] if parts.size() >= 2 else ""))
		"/me":
			if parts.size() >= 2:
				_rpc_rp_action.rpc_id(1, "me", cmd_text.substr(4))
		"/do":
			if parts.size() >= 2:
				_rpc_rp_action.rpc_id(1, "do", cmd_text.substr(4))
		"/try":
			if parts.size() >= 2:
				_rpc_rp_action.rpc_id(1, "try", cmd_text.substr(5))
		"/pay":
			if parts.size() >= 3 and parts[1].is_valid_int() and parts[2].is_valid_int():
				_rpc_pay.rpc_id(1, parts[1].to_int(), parts[2].to_int())
		"/report":
			if parts.size() >= 2:
				_rpc_report.rpc_id(1, cmd_text.substr(8))
				world.chat_history.append_text("[color=lime]Репорт отправлен администрации![/color]\n")
		"/ans":
			if parts.size() >= 3 and parts[1].is_valid_int():
				var prefix_len := 5 + parts[1].length() + 1
				_rpc_ans.rpc_id(1, parts[1].to_int(), cmd_text.substr(prefix_len))
		"/tp":
			if parts.size() >= 2 and parts[1].is_valid_int():
				_rpc_tp.rpc_id(1, parts[1].to_int(), false)
		"/gethere":
			if parts.size() >= 2 and parts[1].is_valid_int():
				_rpc_tp.rpc_id(1, parts[1].to_int(), true)
		"/givemoney":
			if parts.size() >= 3 and parts[1].is_valid_int() and parts[2].is_valid_int():
				_rpc_givemoney.rpc_id(1, parts[1].to_int(), parts[2].to_int())
		"/kick":
			if parts.size() >= 2 and parts[1].is_valid_int():
				_rpc_kick.rpc_id(1, parts[1].to_int())
		_:
			world.chat_history.append_text("[color=red]Неизвестная команда. Введите /help[/color]\n")

func _sender() -> int:
	var id := multiplayer.get_remote_sender_id()
	return multiplayer.get_unique_id() if id == 0 else id

func _resolve(raw_id: int) -> int:
	var keys: Array = world.player_names.keys()
	keys.sort()
	if raw_id >= 0 and raw_id < keys.size():
		return keys[raw_id]
	return -1

@rpc("any_peer", "call_local", "reliable")
func _rpc_request_ids(query: String = "") -> void:
	if not multiplayer.is_server(): return
	var sid := _sender()
	var keys: Array = world.player_names.keys()
	keys.sort()
	if query == "":
		var my_short: int = maxi(0, keys.find(sid))
		world.net_client_msg.rpc_id(sid, "[color=cyan]Ваш ID: %d (%s). Список всех: /players[/color]\n" % [my_short, world.player_names.get(sid, "Игрок")])
		return
	var items: Array[String] = []
	for i in range(keys.size()):
		var p_name: String = world.player_names[keys[i]]
		if query == "all" or str(i) == query or p_name.to_lower().contains(query.to_lower()):
			items.append("%s (ID: %d)" % [p_name, i])
	var res := ", ".join(items) if not items.is_empty() else "Игрок не найден"
	world.net_client_msg.rpc_id(sid, "[color=cyan]Онлайн: " + res + "[/color]\n")

@rpc("any_peer", "call_local", "reliable")
func _rpc_rp_action(kind: String, text: String) -> void:
	if not multiplayer.is_server(): return
	var sid := _sender()
	var p_name: String = world.player_names.get(sid, "Игрок")
	var safe := text.strip_edges().replace("[", "")
	var msg := ""
	if kind == "me": msg = "[color=violet]* %s %s[/color]\n" % [p_name, safe]
	elif kind == "do": msg = "[color=violet]%s (( %s ))[/color]\n" % [safe, p_name]
	else:
		var ok := "[color=lime]Удачно[/color]" if randf() > 0.5 else "[color=red]Неудачно[/color]"
		msg = "[color=violet]* %s %s | %s[/color]\n" % [p_name, safe, ok]
	world.net_client_msg.rpc(msg)

@rpc("any_peer", "call_local", "reliable")
func _rpc_pay(raw_target: int, amount: int) -> void:
	if not multiplayer.is_server(): return
	var sid := _sender()
	var tid := _resolve(raw_target)
	if tid == -1 or tid == sid or amount <= 0: return
	if world.player_money.get(sid, 0) < amount:
		world.net_client_msg.rpc_id(sid, "[color=red]Недостаточно денег![/color]\n")
		return
	world.player_money[sid] -= amount
	world.player_money[tid] = world.player_money.get(tid, 0) + amount
	world.update_money_ui.rpc_id(sid, world.player_money[sid])
	world.update_money_ui.rpc_id(tid, world.player_money[tid])
	world.net_client_msg.rpc_id(sid, "[color=lime]Вы передали $%d игроку %s[/color]\n" % [amount, world.player_names[tid]])
	world.net_client_msg.rpc_id(tid, "[color=lime]%s передал вам $%d[/color]\n" % [world.player_names[sid], amount])

@rpc("any_peer", "call_local", "reliable")
func _rpc_report(text: String) -> void:
	if not multiplayer.is_server(): return
	var sid := _sender()
	var safe := text.strip_edges().replace("[", "")
	for aid in world.admin_ids:
		if world.player_names.has(aid):
			world.net_client_msg.rpc_id(aid, "[color=tomato][РЕПОРТ] %s (ID: %d): %s[/color]\n" % [world.player_names[sid], raw_idx(sid), safe])

func raw_idx(pid: int) -> int:
	var keys: Array = world.player_names.keys()
	keys.sort()
	return max(0, keys.find(pid))

@rpc("any_peer", "call_local", "reliable")
func _rpc_ans(raw_target: int, text: String) -> void:
	if not multiplayer.is_server(): return
	var aid := _sender()
	var tid := _resolve(raw_target)
	if not world.admin_ids.has(aid) or tid == -1: return
	var safe := text.strip_edges().replace("[", "")
	world.net_client_msg.rpc_id(tid, "[color=gold][Ответ от %s]: %s[/color]\n" % [world.player_names.get(aid, "Админ"), safe])
	world.net_client_msg.rpc_id(aid, "[color=lime]Ответ отправлен игроку ID %d[/color]\n" % raw_target)

@rpc("any_peer", "call_local", "reliable")
func _rpc_tp(raw_target: int, pull: bool) -> void:
	if not multiplayer.is_server(): return
	var aid := _sender()
	var tid := _resolve(raw_target)
	if not world.admin_ids.has(aid) or tid == -1 or aid == tid: return
	var a_node := world.get_node_or_null(str(aid))
	var t_node := world.get_node_or_null(str(tid))
	if not a_node or not t_node: return
	if pull:
		var dest: Vector3 = a_node.global_position + Vector3(1.5, 0.3, 0)
		t_node.global_position = dest
		world.net_client_teleport.rpc_id(tid, tid, dest)
	else:
		var dest: Vector3 = t_node.global_position + Vector3(1.5, 0.3, 0)
		a_node.global_position = dest
		world.net_client_teleport.rpc_id(aid, aid, dest)
@rpc("any_peer", "call_local", "reliable")
func _rpc_givemoney(raw_target: int, amount: int) -> void:
	if not multiplayer.is_server(): return
	var aid := _sender()
	var tid := _resolve(raw_target)
	if not world.admin_ids.has(aid) or tid == -1: return
	world.player_money[tid] = max(0, world.player_money.get(tid, 0) + amount)
	world.update_money_ui.rpc_id(tid, world.player_money[tid])
	world.net_client_msg.rpc_id(aid, "[color=lime]Вы выдали $%d игроку %s[/color]\n" % [amount, world.player_names[tid]])
	world.net_client_msg.rpc_id(tid, "[color=lime]Администратор выдал вам $%d[/color]\n" % amount)

@rpc("any_peer", "call_local", "reliable")
func _rpc_kick(raw_target: int) -> void:
	if not multiplayer.is_server(): return
	var aid := _sender()
	var tid := _resolve(raw_target)
	if not world.admin_ids.has(aid) or tid == -1 or tid == 1 or tid == aid: return
	var k_name: String = world.player_names[tid]
	world.net_client_kicked.rpc_id(tid)
	world.player_names.erase(tid)
	world.player_money.erase(tid)
	var p := world.get_node_or_null(str(tid))
	if p: p.queue_free()
	world.net_client_msg.rpc_id(aid, "[color=orange]Вы кикнули игрока %s[/color]\n" % k_name)
