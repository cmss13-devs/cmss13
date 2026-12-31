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

/// Records a chat message SSchat sent to `ckeys`. SSchat leaves out confidential ones (staff logs, asay, tickets and PMs, anything sent to GLOB.admins).
/proc/replay_record_chat(list/ckeys, list/message)
	replay_recorder_chat(ckeys, message["type"], message["text"], message["html"])

/// Records one copy of a message everyone could read, such as OOC.
/proc/replay_record_global_chat(html, type)
	if(GLOB.replay_recording)
		replay_recorder_chat(null, type, null, html, TRUE)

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

	if(!check_rights(R_DEBUG))
		return
	var/error = replay_start()
	to_chat(src, error ? SPAN_WARNING("Replay recording did not start: [error]") : SPAN_NOTICE("Recording [GLOB.replay_path]."))
	message_admins("[key_name_admin(src)] started replay recording[error ? ", which failed: [error]" : " into [GLOB.replay_path]"].")

/client/proc/replay_stop_verb()
	set category = "Debug"
	set name = "Replay Recording - Stop"

	if(!check_rights(R_DEBUG))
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
