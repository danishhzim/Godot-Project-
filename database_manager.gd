extends Node

const USERS_COLLECTION := "users"
const SAVE_DEBOUNCE_SECONDS := 1.0
const SYNC_RETRY_INTERVAL_SECONDS := 6.0
const SESSION_PATH := "user://session.cfg"

signal authentication_failed(message: String)
signal account_profile_ready
signal cloud_sync_completed(success: bool)

var player_uid := ""
var player_email := ""
var player_username := ""
var _is_authenticated := false
var _save_timer: Timer
var _sync_retry_timer: Timer
var _profile_name := ""
var _requested_email := ""
var _profile_sync_pending := false
var _cloud_profile_ready := false
var _needs_auth_restore := false
var _needs_cloud_load := false
var _cloud_sync_dirty := false
var _sync_in_flight := false
var _suppress_dirty_marking := false
var _auth_generation := 0
var _last_firestore_document_missing := false
var _last_firestore_error_status := ""
var _last_firestore_error_message := ""
var last_auth_error := ""
var last_leaderboard_error := ""
var _last_token_refresh_unix: float = 0.0
var _token_refresh_in_flight := false

func _ready() -> void:
	_save_timer = Timer.new()
	_save_timer.one_shot = true
	_save_timer.wait_time = SAVE_DEBOUNCE_SECONDS
	_save_timer.timeout.connect(_on_save_timer_timeout)
	add_child(_save_timer)

	_sync_retry_timer = Timer.new()
	_sync_retry_timer.one_shot = false
	_sync_retry_timer.wait_time = SYNC_RETRY_INTERVAL_SECONDS
	_sync_retry_timer.timeout.connect(_on_sync_retry_timeout)
	add_child(_sync_retry_timer)

	if not Firebase.Auth.login_succeeded.is_connected(_on_login_succeeded):
		Firebase.Auth.login_succeeded.connect(_on_login_succeeded)
	if not Firebase.Auth.token_refresh_succeeded.is_connected(_on_token_refresh_succeeded):
		Firebase.Auth.token_refresh_succeeded.connect(_on_token_refresh_succeeded)
	if not Firebase.Auth.login_failed.is_connected(_on_login_failed):
		Firebase.Auth.login_failed.connect(_on_login_failed)
	if not Global.progress_changed.is_connected(_on_progress_changed):
		Global.progress_changed.connect(_on_progress_changed)
	if not Firebase.Auth.logged_out.is_connected(_on_firebase_logged_out):
		Firebase.Auth.logged_out.connect(_on_firebase_logged_out)
	if not Firebase.Firestore.error.is_connected(_on_firestore_error):
		Firebase.Firestore.error.connect(_on_firestore_error)
	if _is_saved_guest_session():
		_clear_cached_firebase_session()
		_clear_account_identity()
		Global.switch_profile("guest", true)
	elif _is_saved_firebase_session() and FileAccess.file_exists("user://user.auth"):
		var session := _load_saved_session()
		player_email = str(session.get("email", ""))
		player_username = str(session.get("username", ""))
		_profile_name = player_username
		var cached_uid := str(session.get("uid", "")).strip_edges()
		if cached_uid.is_empty():
			cached_uid = _read_cached_uid_from_auth_file()
		if not cached_uid.is_empty():
			player_uid = cached_uid
			_switch_profile_preserving_dirty(cached_uid, false)
		_needs_auth_restore = true
		_cloud_sync_dirty = bool(session.get("pending_cloud_sync", false))
		_profile_sync_pending = true
		_update_sync_timer()
		call_deferred("_restore_cached_session")
	else:
		_clear_cached_firebase_session()
		_clear_account_identity()
		Global.switch_profile("guest", true)


func _restore_cached_session() -> void:
	if _sync_in_flight:
		return
	_sync_in_flight = true
	await Firebase.Auth._restore_cached_auth()
	_sync_in_flight = false
	_update_sync_timer()


func sign_up(email: String, password: String, username: String) -> Dictionary:
	_needs_auth_restore = false
	_profile_name = username.strip_edges()
	_requested_email = email.strip_edges().to_lower()
	player_email = email.strip_edges().to_lower()
	player_username = _profile_name
	last_auth_error = ""
	_clear_cached_firebase_session()
	var result: Dictionary = await Firebase.Auth.signup_with_email_and_password(email, password)
	if not result.is_empty():
		call_deferred("send_verification_email")
	return result


func send_verification_email() -> Dictionary:
	var api_key := str(Firebase.Auth._config.get("apiKey", "")).strip_edges()
	var id_token := str(Firebase.Auth.auth.get("idtoken", Firebase.Auth.auth.get("idToken", ""))).strip_edges()
	if api_key.is_empty() or id_token.is_empty():
		return {"ok": false, "message": "No active Firebase session for email verification."}
	return await _send_firebase_oob_request(api_key, {
		"requestType": "VERIFY_EMAIL",
		"idToken": id_token,
	})


func send_password_reset_email(email: String) -> Dictionary:
	var clean_email := email.strip_edges().to_lower()
	var api_key := str(Firebase.Auth._config.get("apiKey", "")).strip_edges()
	if clean_email.is_empty() or api_key.is_empty():
		return {"ok": false, "message": "Enter your Gmail address first."}
	return await _send_firebase_oob_request(api_key, {
		"requestType": "PASSWORD_RESET",
		"email": clean_email,
	})


func _send_firebase_oob_request(api_key: String, payload: Dictionary) -> Dictionary:
	var http := HTTPRequest.new()
	add_child(http)
	var url := "https://identitytoolkit.googleapis.com/v1/accounts:sendOobCode?key=%s" % api_key
	var headers := PackedStringArray(["Content-Type: application/json"])
	var err := http.request(url, headers, HTTPClient.METHOD_POST, JSON.stringify(payload))
	if err != OK:
		http.queue_free()
		return {"ok": false, "message": "Could not connect to Firebase email service."}
	var completed: Array = await http.request_completed
	http.queue_free()
	var response_code := int(completed[1])
	var body_bytes: PackedByteArray = completed[3]
	var parsed: Variant = JSON.parse_string(body_bytes.get_string_from_utf8())
	if response_code == 200:
		return {"ok": true, "message": "Email sent successfully."}
	var raw_err := ""
	if parsed is Dictionary and (parsed as Dictionary).has("error"):
		var err_dict := (parsed as Dictionary)["error"] as Dictionary
		raw_err = str(err_dict.get("message", ""))
	if raw_err.begins_with("EMAIL_NOT_FOUND"):
		return {"ok": false, "message": "No account found with that email address."}
	elif raw_err.begins_with("INVALID_EMAIL"):
		return {"ok": false, "message": "Please enter a valid email address."}
	elif raw_err.begins_with("TOO_MANY_ATTEMPTS"):
		return {"ok": false, "message": "Too many requests. Please wait a moment and try again."}
	return {"ok": false, "message": "Could not send email. Check your internet connection."}


func sign_in(email: String, password: String) -> Dictionary:
	_needs_auth_restore = false
	_profile_name = ""
	_requested_email = email.strip_edges().to_lower()
	player_email = email.strip_edges().to_lower()
	player_username = player_email.get_slice("@", 0)
	last_auth_error = ""
	_clear_cached_firebase_session()
	return await Firebase.Auth.login_with_email_and_password(email, password)


func enter_local_guest_mode() -> void:
	_stop_cloud_sync()
	_profile_name = ""
	_clear_cached_firebase_session()
	_auth_generation += 1
	_profile_sync_pending = false
	_cloud_profile_ready = false
	_needs_auth_restore = false
	_needs_cloud_load = false
	_cloud_sync_dirty = false
	_clear_account_identity()
	Global.switch_profile("guest", true)
	_save_guest_session()


func sign_out() -> void:
	_stop_cloud_sync()
	_auth_generation += 1
	_profile_sync_pending = false
	_cloud_profile_ready = false
	_needs_auth_restore = false
	_needs_cloud_load = false
	_cloud_sync_dirty = false
	if FileAccess.file_exists("user://user.auth") or _is_authenticated or Firebase.Auth.is_logged_in():
		Firebase.Auth.logout()
	_clear_account_identity()
	_profile_name = ""
	Global.switch_profile("guest", true)


func _clear_cached_firebase_session() -> void:
	# Guest sessions are local-only; account authentication starts from a clean state.
	if FileAccess.file_exists("user://user.auth") or _is_authenticated or Firebase.Auth.is_logged_in():
		Firebase.Auth.logout()
	_clear_account_identity()


func _clear_account_identity() -> void:
	player_uid = ""
	player_email = ""
	player_username = ""
	_is_authenticated = false
	_cloud_profile_ready = false


func _stop_cloud_sync() -> void:
	if is_instance_valid(_save_timer):
		_save_timer.stop()
	if is_instance_valid(_sync_retry_timer):
		_sync_retry_timer.stop()


func _save_guest_session() -> void:
	var config := ConfigFile.new()
	config.set_value("session", "signed_in", true)
	config.set_value("session", "username", "Guest")
	config.set_value("session", "email", "")
	config.set_value("session", "uid", "")
	config.set_value("session", "is_guest", true)
	config.set_value("session", "firebase_authenticated", false)
	config.set_value("session", "pending_cloud_sync", false)
	config.save(SESSION_PATH)


func _load_saved_session() -> Dictionary:
	var config := ConfigFile.new()
	if config.load(SESSION_PATH) != OK:
		return {}
	return {
		"username": str(config.get_value("session", "username", "")),
		"email": str(config.get_value("session", "email", "")),
		"uid": str(config.get_value("session", "uid", "")),
		"pending_cloud_sync": bool(config.get_value("session", "pending_cloud_sync", false)),
	}


func _persist_session_metadata(uid: String = player_uid, pending_sync: bool = _cloud_sync_dirty) -> void:
	if not _is_saved_firebase_session():
		return
	var config := ConfigFile.new()
	if config.load(SESSION_PATH) != OK:
		return
	if not uid.is_empty():
		config.set_value("session", "uid", uid)
	config.set_value("session", "pending_cloud_sync", pending_sync)
	config.save(SESSION_PATH)


func _read_cached_uid_from_auth_file() -> String:
	if not FileAccess.file_exists("user://user.auth") or Firebase.Auth._config.is_empty():
		return ""
	var api_key := str(Firebase.Auth._config.get("apiKey", ""))
	if api_key.is_empty():
		return ""
	var encrypted_file := FileAccess.open_encrypted_with_pass("user://user.auth", FileAccess.READ, api_key)
	if encrypted_file == null:
		return ""
	var parsed: Variant = JSON.parse_string(encrypted_file.get_line())
	if parsed is Dictionary:
		var auth_dict := parsed as Dictionary
		return str(auth_dict.get("localid", auth_dict.get("userid", auth_dict.get("localId", auth_dict.get("user_id", ""))))).strip_edges()
	return ""


func _switch_profile_preserving_dirty(uid: String, is_guest: bool) -> void:
	_suppress_dirty_marking = true
	Global.switch_profile(uid, is_guest)
	_suppress_dirty_marking = false


func is_hidden_leaderboard_account(email: String = player_email, username: String = player_username) -> bool:
	return email.strip_edges().to_lower() == "super@gmail.com" or username.strip_edges().to_lower() == "above all"


func _has_pending_cloud_work() -> bool:
	if _needs_auth_restore:
		return true
	if _is_authenticated and not player_uid.is_empty() and (_needs_cloud_load or not _cloud_profile_ready or _cloud_sync_dirty):
		return true
	return false


func _update_sync_timer() -> void:
	if not is_instance_valid(_sync_retry_timer):
		return
	if _has_pending_cloud_work():
		if _sync_retry_timer.is_stopped():
			_sync_retry_timer.start()
	else:
		_sync_retry_timer.stop()


func has_pending_offline_sync() -> bool:
	return _has_pending_cloud_work()


func wait_for_account_profile(timeout_seconds: float = 3.5) -> void:
	if not _profile_sync_pending:
		return
	var tree := get_tree()
	if not tree:
		return
	var timer := tree.create_timer(timeout_seconds)
	var timed_out := false
	timer.timeout.connect(func(): timed_out = true)
	while _profile_sync_pending and not timed_out:
		await tree.process_frame
	if timed_out and _profile_sync_pending:
		push_warning("Profile sync timed out after %s seconds; continuing with local profile." % timeout_seconds)
		_profile_sync_pending = false
		account_profile_ready.emit()


func has_authenticated_profile() -> bool:
	return _is_authenticated and not _profile_sync_pending


func _is_saved_guest_session() -> bool:
	var config := ConfigFile.new()
	if config.load(SESSION_PATH) != OK:
		return false
	var signed_in := bool(config.get_value("session", "signed_in", false))
	var is_guest := bool(config.get_value("session", "is_guest", false))
	return signed_in and is_guest


func _is_saved_firebase_session() -> bool:
	var config := ConfigFile.new()
	if config.load(SESSION_PATH) != OK:
		return false
	var signed_in := bool(config.get_value("session", "signed_in", false))
	var is_guest := bool(config.get_value("session", "is_guest", false))
	var has_firebase_auth := bool(config.get_value("session", "firebase_authenticated", false))
	return signed_in and not is_guest and has_firebase_auth


func _on_login_succeeded(auth_info: Dictionary) -> void:
	player_uid = str(auth_info.get("localid", auth_info.get("userid", "")))
	if player_uid.is_empty():
		_is_authenticated = false
		_profile_sync_pending = false
		_cloud_profile_ready = false
		_needs_auth_restore = false
		account_profile_ready.emit()
		push_warning("Firebase login succeeded but did not provide a user ID.")
		return
	var had_pending_dirty := _cloud_sync_dirty or bool(_load_saved_session().get("pending_cloud_sync", false))
	_last_token_refresh_unix = Time.get_unix_time_from_system()
	_auth_generation += 1
	var current_generation := _auth_generation
	_stop_cloud_sync()
	_needs_auth_restore = false
	_needs_cloud_load = true
	_is_authenticated = true
	_profile_sync_pending = true
	_cloud_profile_ready = false
	player_email = str(auth_info.get("email", player_email)).strip_edges().to_lower()
	if player_email.is_empty():
		player_email = _requested_email
	if player_email.is_empty():
		player_email = str(_load_saved_session().get("email", "")).strip_edges().to_lower()
	var auth_display_name := str(auth_info.get("displayname", "")).strip_edges()
	if not auth_display_name.is_empty():
		player_username = auth_display_name
	elif not _profile_name.is_empty():
		player_username = _profile_name
	elif player_username.is_empty():
		player_username = player_email.get_slice("@", 0) if not player_email.is_empty() else "Player"
	_switch_profile_preserving_dirty(player_uid, false)
	_cloud_sync_dirty = had_pending_dirty
	_persist_session_metadata(player_uid, _cloud_sync_dirty)
	await _load_player_data(current_generation)
	if current_generation != _auth_generation:
		return
	_profile_sync_pending = false
	var synced := false
	if _cloud_profile_ready:
		_needs_cloud_load = false
		synced = await save_player_data()
	else:
		_needs_cloud_load = true
		_cloud_sync_dirty = true
		_persist_session_metadata(player_uid, true)
		_update_sync_timer()
	account_profile_ready.emit()
	if synced:
		print("Firebase sign-in is ready.")


func _on_login_failed(error_code: Variant, message: String) -> void:
	var code_str := str(error_code)
	var is_connection_error := code_str == "Connection error" or message.to_lower().contains("connecting to auth service")
	if _needs_auth_restore and is_connection_error:
		_profile_sync_pending = false
		_is_authenticated = false
		_cloud_profile_ready = false
		_update_sync_timer()
		account_profile_ready.emit()
		push_warning("Offline during session restore; keeping local account profile and retrying automatically when online.")
		return
	_auth_generation += 1
	_profile_sync_pending = false
	_needs_auth_restore = false
	_stop_cloud_sync()
	_is_authenticated = false
	_cloud_profile_ready = false
	last_auth_error = _friendly_auth_error(code_str, message)
	authentication_failed.emit(last_auth_error)
	account_profile_ready.emit()
	push_warning("Firebase sign-in failed (%s): %s" % [code_str, message])


func _friendly_auth_error(error_code: String, fallback_message: String) -> String:
	match error_code:
		"EMAIL_EXISTS":
			return "That email already has an account. Choose Sign In instead."
		"EMAIL_NOT_FOUND", "USER_NOT_FOUND":
			return "No account was found for that email. Check it or choose Sign Up."
		"INVALID_PASSWORD", "INVALID_LOGIN_CREDENTIALS":
			return "The email or password is incorrect. Check both and try again."
		"INVALID_EMAIL":
			return "Enter a valid email address."
		"WEAK_PASSWORD":
			return "Choose a stronger password."
		"OPERATION_NOT_ALLOWED":
			return "Email and password sign-in is disabled in Firebase Authentication settings."
		"TOO_MANY_ATTEMPTS_TRY_LATER":
			return "There have been too many attempts. Wait a little and try again."
		_:
			return fallback_message if not fallback_message.is_empty() else "Firebase sign-in failed. Please try again."

# --- FIRESTORE FUNCTIONS ---

func sync_now() -> bool:
	if _sync_in_flight:
		return false
	if _needs_auth_restore:
		_sync_in_flight = true
		await Firebase.Auth._restore_cached_auth()
		_sync_in_flight = false
		_update_sync_timer()
		return _is_authenticated and _cloud_profile_ready and not _cloud_sync_dirty
	if not _is_authenticated or player_uid.is_empty():
		return false
	_sync_in_flight = true
	var generation := _auth_generation
	var ok := false
	if _needs_cloud_load or not _cloud_profile_ready:
		await _load_player_data(generation)
		if generation == _auth_generation and _cloud_profile_ready:
			_needs_cloud_load = false
			ok = await save_player_data()
	else:
		ok = await save_player_data()
	_sync_in_flight = false
	_update_sync_timer()
	return ok


func _on_save_timer_timeout() -> void:
	await save_player_data()


func _on_sync_retry_timeout() -> void:
	if not _has_pending_cloud_work() or _sync_in_flight or _profile_sync_pending:
		_update_sync_timer()
		return
	await sync_now()


func save_player_data() -> bool:
	if not _is_authenticated or _profile_sync_pending or not _cloud_profile_ready or player_uid.is_empty():
		return false

	var account_uid := player_uid
	var save_generation := _auth_generation
	var collection: FirestoreCollection = Firebase.Firestore.collection(USERS_COLLECTION)
	var data := _make_cloud_save()
	_clear_last_firestore_error()
	_last_firestore_document_missing = false
	var document: FirestoreDocument = await collection.get_doc(account_uid)
	if save_generation != _auth_generation or account_uid != player_uid or not _is_authenticated:
		return false
	if document == null:
		if not _last_firestore_document_missing:
			_cloud_sync_dirty = true
			_persist_session_metadata(player_uid, true)
			_update_sync_timer()
			cloud_sync_completed.emit(false)
			push_warning("Firestore did not return the account document; skipped saving to avoid overwriting cloud data.")
			return false
		# A confirmed missing document can be created with this account's isolated local profile.
		document = await collection.add(account_uid, data)
	else:
		for key in data:
			document.add_or_update_field(key, data[key])
		document = await collection.update(document)

	if document == null and save_generation == _auth_generation and account_uid == player_uid:
		_cloud_sync_dirty = true
		_persist_session_metadata(player_uid, true)
		_update_sync_timer()
		cloud_sync_completed.emit(false)
		push_warning("Firebase could not save campaign progress.")
		return false
	if save_generation == _auth_generation and account_uid == player_uid and _is_authenticated:
		var lb_ok := await _save_public_leaderboard_entry(save_generation, account_uid)
		_cloud_sync_dirty = not lb_ok and not is_hidden_leaderboard_account()
		_persist_session_metadata(player_uid, _cloud_sync_dirty)
		_update_sync_timer()
		cloud_sync_completed.emit(not _cloud_sync_dirty)
		return true
	return false


func _load_player_data(generation: int) -> void:
	var account_uid := player_uid
	var collection: FirestoreCollection = Firebase.Firestore.collection(USERS_COLLECTION)
	_clear_last_firestore_error()
	_last_firestore_document_missing = false
	var document: FirestoreDocument = await collection.get_doc(account_uid)
	if generation != _auth_generation or account_uid != player_uid or not _is_authenticated:
		return
	if document == null:
		if not _last_firestore_document_missing:
			push_warning("Firestore account lookup failed; kept this account's local profile and skipped cloud initialization.")
			return
		# A new UID has a clean profile-specific local save, never the Guest save.
		var new_account_document: FirestoreDocument = await collection.add(account_uid, _make_cloud_save())
		if new_account_document == null:
			push_warning("Firebase could not initialize the new account's progress document.")
		else:
			_cloud_profile_ready = true
			_needs_cloud_load = false
			await _save_public_leaderboard_entry(generation, account_uid)
		return

	var cloud_data := document.get_unsafe_document()
	var cloud_username := str(cloud_data.get("username", "")).strip_edges()
	if not cloud_username.is_empty():
		player_username = cloud_username
	var cloud_email := str(cloud_data.get("email", "")).strip_edges().to_lower()
	if player_email.is_empty() and not cloud_email.is_empty():
		player_email = cloud_email
	_suppress_dirty_marking = true
	Global.merge_cloud_progress(cloud_data)
	_suppress_dirty_marking = false
	_cloud_profile_ready = true
	_needs_cloud_load = false
	await _save_public_leaderboard_entry(generation, account_uid)


func _save_public_leaderboard_entry(generation: int, account_uid: String) -> bool:
	if generation != _auth_generation or account_uid != player_uid or not _is_authenticated:
		return false
	if is_hidden_leaderboard_account():
		return true # Developer / Super account ("Above All") views the board but never appears in it
	var leaderboard: FirestoreCollection = Firebase.Firestore.collection("leaderboard_public")
	_clear_last_firestore_error()
	_last_firestore_document_missing = false
	var document: FirestoreDocument = await leaderboard.get_doc(account_uid)
	if generation != _auth_generation or account_uid != player_uid or not _is_authenticated:
		return false
	var payload := _make_public_leaderboard_entry()
	if document == null:
		if not _last_firestore_document_missing:
			push_warning("Public leaderboard entry was not readable; skipped publishing this account's score.")
			return false
		document = await leaderboard.add(account_uid, payload)
	else:
		for key in payload:
			document.add_or_update_field(key, payload[key])
		document = await leaderboard.update(document)
	if document == null:
		push_warning("Firebase could not update the public leaderboard. Check the leaderboard_public Firestore rules.")
		return false
	return true


func _make_public_leaderboard_entry() -> Dictionary:
	var total_score := Global.get_total_score()
	var fastest_boss := 0.0
	for elapsed in Global.boss_clear_times.values():
		var value := float(elapsed)
		if value > 0.0 and (fastest_boss <= 0.0 or value < fastest_boss):
			fastest_boss = value
	return {
		"username": player_username,
		"total_score": total_score,
		"highest_cleared_stage": Global.highest_cleared_stage,
		"fastest_boss_clear_seconds": fastest_boss,
		"raid_clears": Global.raid_boss_clears,
		"raid_best_score": Global.raid_boss_best_score,
		"raid_best_time_seconds": Global.raid_boss_best_time,
		"updated_at": Time.get_datetime_string_from_system(true)
	}


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED:
		if _is_authenticated and not _token_refresh_in_flight:
			var now := Time.get_unix_time_from_system()
			if _last_token_refresh_unix <= 0.0 or (now - _last_token_refresh_unix) >= 2700.0:
				call_deferred("_try_refresh_auth_token")


func _on_token_refresh_succeeded(auth_data: Dictionary) -> void:
	_last_token_refresh_unix = Time.get_unix_time_from_system()
	if not auth_data.is_empty():
		Firebase.Firestore.auth = auth_data
		_is_authenticated = true


func _try_refresh_auth_token() -> bool:
	if _token_refresh_in_flight:
		var wait_steps := 0
		while _token_refresh_in_flight and wait_steps < 45:
			await get_tree().create_timer(0.1).timeout
			wait_steps += 1
		return _last_token_refresh_unix > 0.0
	_token_refresh_in_flight = true
	var prev_refresh := _last_token_refresh_unix
	var started := false
	if not Firebase.Auth.is_busy:
		if Firebase.Auth.auth is Dictionary and (Firebase.Auth.auth.has("refreshtoken") or Firebase.Auth.auth.has("refresh_token")):
			Firebase.Auth.manual_token_refresh(Firebase.Auth.auth)
			started = true
		elif FileAccess.file_exists("user://user.auth"):
			started = Firebase.Auth.check_auth_file()
	if not started:
		_token_refresh_in_flight = false
		return false
	var steps := 0
	while steps < 45 and _last_token_refresh_unix == prev_refresh:
		await get_tree().create_timer(0.1).timeout
		steps += 1
	_token_refresh_in_flight = false
	return _last_token_refresh_unix > prev_refresh


func load_public_leaderboard() -> Array[Dictionary]:
	last_leaderboard_error = ""
	if _has_pending_cloud_work() and not _sync_in_flight:
		await sync_now()

	var raw_documents: Array = []
	_clear_last_firestore_error()
	if Firebase.Firestore.auth != null and not Firebase.Firestore.auth.is_empty():
		raw_documents = await Firebase.Firestore.list("leaderboard_public", 100)
		if raw_documents.is_empty() and (_last_firestore_error_status == "UNAUTHENTICATED" or _last_firestore_error_status == "401"):
			var refreshed := await _try_refresh_auth_token()
			_clear_last_firestore_error()
			if refreshed and Firebase.Firestore.auth != null and not Firebase.Firestore.auth.is_empty():
				raw_documents = await Firebase.Firestore.list("leaderboard_public", 100)
			if raw_documents.is_empty() and (_last_firestore_error_status == "UNAUTHENTICATED" or _last_firestore_error_status == "401" or not refreshed):
				_clear_last_firestore_error()
				raw_documents = await _fetch_public_leaderboard_unauthenticated()
	else:
		raw_documents = await _fetch_public_leaderboard_unauthenticated()

	var entries: Array[Dictionary] = []
	for item in raw_documents:
		if item is FirestoreDocument:
			var entry := (item as FirestoreDocument).get_unsafe_document()
			var name := str(entry.get("username", "")).strip_edges()
			var email := str(entry.get("email", "")).strip_edges().to_lower()
			if not name.is_empty() and not is_hidden_leaderboard_account(email, name):
				entry["uid"] = (item as FirestoreDocument).doc_name
				entries.append(entry)

	if entries.is_empty() and not _last_firestore_error_status.is_empty():
		if _last_firestore_error_status == "PERMISSION_DENIED":
			last_leaderboard_error = "Firestore rules blocked reading the leaderboard (PERMISSION_DENIED). Update Firebase Console Firestore Rules to allow reading leaderboard_public."
		elif _last_firestore_error_status == "OFFLINE":
			last_leaderboard_error = "No internet connection detected. Reconnect and tap Refresh."
		else:
			last_leaderboard_error = "Could not load online rankings (%s). Tap Refresh to retry." % _last_firestore_error_status
	return entries


func _fetch_public_leaderboard_unauthenticated() -> Array:
	var project_id := str(Firebase.Firestore._config.get("projectId", "mandarin-conquest"))
	if project_id.is_empty():
		project_id = "mandarin-conquest"
	var url := "https://firestore.googleapis.com/v1/projects/%s/databases/(default)/documents/leaderboard_public?pageSize=100" % project_id
	var http := HTTPRequest.new()
	http.timeout = 5.0
	add_child(http)
	var err := http.request(url, PackedStringArray(), HTTPClient.METHOD_GET)
	if err != OK:
		http.queue_free()
		_last_firestore_error_status = "OFFLINE"
		return []
	var response: Array = await http.request_completed
	http.queue_free()
	var result_code := int(response[0])
	var http_code := int(response[1])
	var body_text := (response[3] as PackedByteArray).get_string_from_utf8()
	if result_code != HTTPRequest.RESULT_SUCCESS or http_code == 0:
		_last_firestore_error_status = "OFFLINE"
		return []
	var parsed: Variant = JSON.parse_string(body_text)
	if http_code != 200:
		if parsed is Dictionary and parsed.has("error") and parsed["error"] is Dictionary:
			var err_dict: Dictionary = parsed["error"]
			_last_firestore_error_status = str(err_dict.get("status", str(http_code)))
			_last_firestore_error_message = str(err_dict.get("message", ""))
		else:
			_last_firestore_error_status = str(http_code)
		return []
	var docs: Array = []
	if parsed is Dictionary and parsed.has("documents") and parsed["documents"] is Array:
		for doc_dict in parsed["documents"]:
			if doc_dict is Dictionary:
				docs.append(FirestoreDocument.new(doc_dict))
	return docs


func _on_progress_changed() -> void:
	if _suppress_dirty_marking:
		return
	if _is_authenticated or _needs_auth_restore:
		_cloud_sync_dirty = true
		_persist_session_metadata(player_uid, true)
		_update_sync_timer()
	if _is_authenticated and not _profile_sync_pending and _cloud_profile_ready and is_instance_valid(_save_timer):
		_save_timer.start()


func _on_firebase_logged_out() -> void:
	_stop_cloud_sync()
	_auth_generation += 1
	_profile_sync_pending = false
	_needs_auth_restore = false
	_needs_cloud_load = false
	_cloud_sync_dirty = false
	_clear_account_identity()
	Global.switch_profile("guest", true)


func _clear_last_firestore_error() -> void:
	_last_firestore_error_status = ""
	_last_firestore_error_message = ""


func _on_firestore_error(error_result: Variant) -> void:
	var details: Dictionary = error_result if error_result is Dictionary else {}
	var nested_error: Variant = details.get("error", details)
	if nested_error is Dictionary:
		var error_status := str(nested_error.get("status", ""))
		var error_code := str(nested_error.get("code", ""))
		var error_message := str(nested_error.get("message", "Unknown Firestore error."))
		if error_status == "NOT_FOUND" or error_code == "404" or error_code == "5":
			_last_firestore_document_missing = true
			return # A missing document is normal on a player's first sign-in.
		_last_firestore_error_status = error_status if not error_status.is_empty() else ("OFFLINE" if error_code == "0" else error_code)
		_last_firestore_error_message = error_message
		push_warning("Firestore request failed (%s): %s" % [
			str(nested_error.get("status", nested_error.get("code", "unknown"))),
			error_message
		])
	else:
		_last_firestore_error_status = "UNKNOWN"
		_last_firestore_error_message = str(nested_error)
		push_warning("Firestore request failed: %s" % str(nested_error))


func _make_cloud_save() -> Dictionary:
	var data := {
		"email": player_email,
		"username": player_username,
		"updated_at": Time.get_datetime_string_from_system(true),
		"highest_unlocked_stage": Global.highest_unlocked_stage,
		"highest_cleared_stage": Global.highest_cleared_stage,
		"stages_played": _string_key_dictionary(Global.stages_played),
		"completed_stages": _string_key_dictionary(Global.completed_stages),
		"learned_vocabulary_ids": Global.learned_vocabulary_ids.duplicate(true),
		"stage_learning_complete": _string_key_dictionary(Global.stage_learning_complete),
		"scores_by_stage": _string_key_dictionary(Global.scores_by_stage),
		"unlocked_powerups": Global.unlocked_powerups.duplicate(),
		"equipped_powerups": Global.equipped_powerups.duplicate(),
		"boss_clear_times": _string_key_dictionary(Global.boss_clear_times),
		"raid_boss_clears": Global.raid_boss_clears,
		"raid_boss_best_score": Global.raid_boss_best_score,
		"raid_boss_best_time": Global.raid_boss_best_time,
		"best_combo_streak": Global.best_combo_streak,
		"total_correct_answers": Global.total_correct_answers,
		"total_answered_questions": Global.total_answered_questions,
		"character": Global.selected_character,
		"selected_pfp": Global.selected_pfp,
		"character_selected": Global.character_selected
	}
	return data


func _string_key_dictionary(source: Dictionary) -> Dictionary:
	var result := {}
	for key in source:
		result[str(key)] = source[key]
	return result
