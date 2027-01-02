/// The replay recorder's library: REPLAY_RECORDER_DLL in DreamDaemon's environment, or the platform's default name in the world's folder
#define REPLAY_RECORDER_DLL _replay_recorder_dll_name()
/// The codebase name replay viewers pick their built-in plane masters by
#define REPLAY_CODEBASE "cmss13"
/// Records into the chat feed everyone can read, which a replay's free camera shows. Builds nothing while not recording.
#define REPLAY_RECORD_GLOBAL_CHAT(html, type) if(GLOB.replay_recording) { replay_recorder_chat(null, type, null, html, TRUE) }
