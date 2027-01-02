// Records every round to data/replay/ when the replay recorder's library sits beside the world.
// The game calls the replay_record_* procs below; each does nothing while not recording.

GLOBAL_VAR_INIT(replay_recording, FALSE)
GLOBAL_VAR(replay_path)

/proc/replay_library_present()
	var/static/present
	if(isnull(present))
		var/path = REPLAY_RECORDER_DLL
		if(copytext(path, 1, 3) == "./")
			path = copytext(path, 3)
		present = fexists(path)
	return present

/// Starts recording into data/replay/round-<round id>.replay (-2, -3 and on for a restart in the same round). Returns "" or why it failed.
/proc/replay_start()
	if(GLOB.replay_recording)
		return "already recording [GLOB.replay_path]"
	if(!replay_library_present())
		log_world("Replay recorder: [REPLAY_RECORDER_DLL] not found, not recording")
		return "[REPLAY_RECORDER_DLL] not found"
	var/base = "data/replay/[GLOB.round_id ? "round-[GLOB.round_id]" : "[floor(world.realtime / 10) + 946684800]"]"
	var/path = "[base].replay"
	var/attempt = 1
	while(fexists(path))
		attempt++
		path = "[base]-[attempt].replay"
	var/error
	try
		error = replay_recorder_start(path, REPLAY_CODEBASE, "", CONFIG_GET(string/replay_ckey_key))
	catch(var/exception/load_error)
		error = "[load_error]"
	if(error)
		log_world("Replay recorder: could not start [path]: [error]")
		return error
	GLOB.replay_path = path
	GLOB.replay_recording = TRUE
	log_world("Replay recorder: recording [path]")
	for(var/client/client as anything in GLOB.clients)
		replay_record_client("login", client)
		replay_record_client("mob", client, client.mob)
	return ""

/// Finishes the file, blocking until it is written. Returns "" or why it failed.
/proc/replay_stop()
	if(!GLOB.replay_recording)
		return "not recording"
	GLOB.replay_recording = FALSE
	var/error = replay_recorder_stop()
	if(error)
		log_world("Replay recorder: finishing [GLOB.replay_path] failed: [error]")
	else
		log_world("Replay recorder: finished [GLOB.replay_path]")
	return error

/// `event` is "login", "logout" or "mob" (the client now controls `mob`).
/proc/replay_record_client(event, client/client, mob/mob)
	if(GLOB.replay_recording && client)
		replay_recorder_client(event, client.ckey, mob)

/// Tells the recorder which icon a browser asset's URL shows, so chat that shows it keeps its picture. Called whether or not anything records.
/proc/replay_record_asset(url, resource)
	if(replay_library_present())
		replay_recorder_asset(url, resource)

/client/proc/replay_start_verb()
	set category = "Debug"
	set name = "Replay Recording - Start"

	if(!check_rights(R_HOST))
		return
	var/error = replay_start()
	to_chat(src, error ? SPAN_WARNING("Replay recording did not start: [error]") : SPAN_NOTICE("Recording [GLOB.replay_path]."))
	message_admins("[key_name_admin(src)] started replay recording[error ? ", which failed: [error]" : " into [GLOB.replay_path]"].")

/client/proc/replay_stop_verb()
	set category = "Debug"
	set name = "Replay Recording - Stop"

	if(!check_rights(R_HOST))
		return
	var/error = replay_stop()
	to_chat(src, error ? SPAN_WARNING("Replay recording did not stop cleanly: [error]") : SPAN_NOTICE("Finished [GLOB.replay_path]."))
	message_admins("[key_name_admin(src)] stopped replay recording.")

/client/proc/replay_status_verb()
	set category = "Debug"
	set name = "Replay Recording - Status"

	if(!check_rights(R_DEBUG))
		return
	if(!replay_library_present())
		to_chat(src, SPAN_NOTICE("[REPLAY_RECORDER_DLL] is not installed."))
		return
	var/list/status = replay_recorder_status()
	var/list/lines = list()
	for(var/key in status)
		lines += "[key]: [status[key]]"
	to_chat(src, SPAN_NOTICE("<b>Replay recorder</b><br>[jointext(lines, "<br>")]"))

/client/proc/replay_investigate_verb()
	set category = "Admin"
	set name = "Investigate in Replay"

	if(!check_rights(R_MOD|R_DEBUG))
		return
	var/viewer = CONFIG_GET(string/replay_investigate_url)
	if(!viewer)
		to_chat(src, SPAN_WARNING("REPLAY_INVESTIGATE_URL is not configured."))
		return
	if(!GLOB.replay_recording)
		to_chat(src, SPAN_WARNING("Nothing is being recorded."))
		return
	var/seconds = tgui_input_number(src, "How many seconds back?", "Investigate in Replay", 60, 3600, 0)
	if(isnull(seconds) || !GLOB.replay_recording)
		return
	var/list/params = list()
	var/turf/here = get_turf(eye)
	var/choice = tgui_alert(src, "Watch where you are, or follow a player?", "Investigate in Replay", list("Here", "Follow a player"))
	if(!choice)
		return
	if(choice == "Here")
		if(!here)
			to_chat(src, SPAN_WARNING("You are not on the map."))
			return
		var/list/size = getviewsize(view)
		var/half_x = floor(size[1] / 2)
		var/half_y = floor(size[2] / 2)
		params["rect"] = "[max(here.x - 1 - half_x, 0)],[max(here.y - 1 - half_y, 0)],[min(here.x - 1 + half_x, world.maxx - 1)],[min(here.y - 1 + half_y, world.maxy - 1)]"
		params["z"] = "[here.z - 1]"
	else
		var/list/players = list()
		for(var/client/player as anything in GLOB.clients)
			players["[player.ckey] ([player.mob?.real_name || player.mob?.name])"] = player.ckey
		var/picked = tgui_input_list(src, "Whose view?", "Investigate in Replay", sort_list(players))
		if(!picked)
			return
		params["follow"] = players[picked]
	var/list/status = replay_recorder_status()
	params["tick"] = "[max(status["ticks"] - round(DS2TICKS(seconds SECONDS)), 1)]"
	params["paused"] = ""
	var/file = copytext(GLOB.replay_path, findlasttext(GLOB.replay_path, "/") + 1)
	var/url = replacetext(viewer, "$file", url_encode(file))
	src << link("[url][findtext(url, "?") ? "&" : "?"][list2params(params)]")
	log_admin("[key_name(src)] opened the replay [seconds] seconds back, [params["follow"] ? "following [params["follow"]]" : "at [AREACOORD(here)]"].")
