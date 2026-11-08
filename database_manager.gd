extends Node

const USERS_COLLECTION := "users"
const SAVE_DEBOUNCE_SECONDS := 1.0
const SESSION_PATH := "user://session.cfg"

signal authentication_failed(message: String)
signal account_profile_ready

var player_uid := ""
var player_email := ""
var player_username := ""
var _is_authenticated := false
var _save_timer: Timer
var _profile_name := ""
var _requested_email := ""
var _profile_sync_pending := false
var _cloud_profile_ready := false
var _auth_generation := 0
var _last_firestore_document_missing := false
var last_auth_error := ""
var last_leaderboard_error := ""

func _ready() -> void:
	_save_timer = Timer.new()
	_save_timer.one_shot = true
	_save_timer.wait_time = SAVE_DEBOUNCE_SECONDS
	_save_timer.timeout.connect(save_player_data)
	add_child(_save_timer)

	if not Firebase.Auth.login_succeeded.is_connected(_on_login_succeeded):
		Firebase.Auth.login_succeeded.connect(_on_login_succeeded)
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
		_profile_sync_pending = true
		call_deferred("_restore_cached_session")
	else:
		_clear_cached_firebase_session()
		_clear_account_identity()
		Global.switch_profile("guest", true)


func _restore_cached_session() -> void:
	await Firebase.Auth._restore_cached_auth()


func sign_up(email: String, password: String, username: String) -> Dictionary:
	_profile_name = username.strip_edges()
	_requested_email = email.strip_edges().to_lower()
	player_email = email.strip_edges().to_lower()
	player_username = _profile_name
	last_auth_error = ""
	_clear_cached_firebase_session()
	return await Firebase.Auth.signup_with_email_and_password(email, password)


func sign_in(email: String, password: String) -> Dictionary:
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
	_clear_account_identity()
	Global.switch_profile("guest", true)
	_save_guest_session()


func sign_out() -> void:
	_stop_cloud_sync()
	_auth_generation += 1
	_profile_sync_pending = false
	_cloud_profile_ready = false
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


func _save_guest_session() -> void:
	var config := ConfigFile.new()
	config.set_value("session", "signed_in", true)
	config.set_value("session", "username", "Guest")
	config.set_value("session", "email", "")
	config.set_value("session", "is_guest", true)
	config.set_value("session", "firebase_authenticated", false)
	config.save(SESSION_PATH)


func _load_saved_session() -> Dictionary:
	var config := ConfigFile.new()
	if config.load(SESSION_PATH) != OK:
		return {}
	return {
		"username": str(config.get_value("session", "username", "")),
		"email": str(config.get_value("session", "email", "")),
	}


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
		account_profile_ready.emit()
		push_warning("Firebase login succeeded but did not provide a user ID.")
		return
	_auth_generation += 1
	var current_generation := _auth_generation
	_stop_cloud_sync()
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
	Global.switch_profile(player_uid, false)
	await _load_player_data(current_generation)
	if current_generation != _auth_generation:
		return
	_profile_sync_pending = false
	await save_player_data()
	account_profile_ready.emit()
	print("Firebase sign-in is ready.")


func _on_login_failed(error_code: Variant, message: String) -> void:
	_auth_generation += 1
	_profile_sync_pending = false
	_stop_cloud_sync()
	_is_authenticated = false
	_cloud_profile_ready = false
	last_auth_error = _friendly_auth_error(str(error_code), message)
	authentication_failed.emit(last_auth_error)
	account_profile_ready.emit()
	push_warning("Firebase sign-in failed (%s): %s" % [str(error_code), message])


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

func save_player_data() -> bool:
	if not _is_authenticated or _profile_sync_pending or not _cloud_profile_ready or player_uid.is_empty():
		return false

	var account_uid := player_uid
	var save_generation := _auth_generation
	var collection: FirestoreCollection = Firebase.Firestore.collection(USERS_COLLECTION)
	var data := _make_cloud_save()
	_last_firestore_document_missing = false
	var document: FirestoreDocument = await collection.get_doc(account_uid)
	if save_generation != _auth_generation or account_uid != player_uid or not _is_authenticated:
		return false
	if document == null:
		if not _last_firestore_document_missing:
			push_warning("Firestore did not return the account document; skipped saving to avoid overwriting cloud data.")
			return false
		# A confirmed missing document can be created with this account's isolated local profile.
		document = await collection.add(account_uid, data)
	else:
		for key in data:
			document.add_or_update_field(key, data[key])
		document = await collection.update(document)

	if document == null and save_generation == _auth_generation and account_uid == player_uid:
		push_warning("Firebase could not save campaign progress.")
		return false
	if save_generation == _auth_generation and account_uid == player_uid and _is_authenticated:
		await _save_public_leaderboard_entry(save_generation, account_uid)
		return true
	return false


func _load_player_data(generation: int) -> void:
	var account_uid := player_uid
	var collection: FirestoreCollection = Firebase.Firestore.collection(USERS_COLLECTION)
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
			await _save_public_leaderboard_entry(generation, account_uid)
		return

	var cloud_data := document.get_unsafe_document()
	var cloud_username := str(cloud_data.get("username", "")).strip_edges()
	if not cloud_username.is_empty():
		player_username = cloud_username
	var cloud_email := str(cloud_data.get("email", "")).strip_edges().to_lower()
	if player_email.is_empty() and not cloud_email.is_empty():
		player_email = cloud_email
	Global.merge_cloud_progress(cloud_data)
	_cloud_profile_ready = true
	await _save_public_leaderboard_entry(generation, account_uid)


func _save_public_leaderboard_entry(generation: int, account_uid: String) -> void:
	if generation != _auth_generation or account_uid != player_uid or not _is_authenticated:
		return
	if player_email.strip_edges().to_lower() == "super@gmail.com" or player_username.strip_edges().to_lower() == "above all":
		return # Developer / Super account is hidden from public leaderboard
	var leaderboard: FirestoreCollection = Firebase.Firestore.collection("leaderboard_public")
	_last_firestore_document_missing = false
	var document: FirestoreDocument = await leaderboard.get_doc(account_uid)
	if generation != _auth_generation or account_uid != player_uid or not _is_authenticated:
		return
	if document == null:
		if not _last_firestore_document_missing:
			push_warning("Public leaderboard entry was not readable; skipped publishing this account's score.")
			return
		document = await leaderboard.add(account_uid, _make_public_leaderboard_entry())
	else:
		for key in _make_public_leaderboard_entry():
			document.add_or_update_field(key, _make_public_leaderboard_entry()[key])
		document = await leaderboard.update(document)
	if document == null:
		push_warning("Firebase could not update the public leaderboard. Check the leaderboard_public Firestore rules.")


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
		"updated_at": Time.get_datetime_string_from_system(true)
	}


func load_public_leaderboard() -> Array[Dictionary]:
	last_leaderboard_error = ""
	var raw_documents: Array = await Firebase.Firestore.list("leaderboard_public", 100)
	var entries: Array[Dictionary] = []
	for item in raw_documents:
		if item is FirestoreDocument:
			var entry := (item as FirestoreDocument).get_unsafe_document()
			var name := str(entry.get("username", "")).strip_edges()
			var email := str(entry.get("email", "")).strip_edges().to_lower()
			if not name.is_empty() and name.to_lower() != "above all" and email != "super@gmail.com":
				entry["uid"] = (item as FirestoreDocument).doc_name
				entries.append(entry)
	if raw_documents.is_empty():
		last_leaderboard_error = "No public leaderboard data was returned. Check internet access and Firestore read rules."
	return entries


func _on_progress_changed() -> void:
	if _is_authenticated and not _profile_sync_pending and _cloud_profile_ready and is_instance_valid(_save_timer):
		_save_timer.start()


func _on_firebase_logged_out() -> void:
	_stop_cloud_sync()
	_auth_generation += 1
	_profile_sync_pending = false
	_clear_account_identity()
	Global.switch_profile("guest", true)


func _on_firestore_error(error_result: Variant) -> void:
	var details: Dictionary = error_result if error_result is Dictionary else {}
	var nested_error: Variant = details.get("error", details)
	if nested_error is Dictionary:
		var error_status := str(nested_error.get("status", ""))
		var error_code := str(nested_error.get("code", ""))
		if error_status == "NOT_FOUND" or error_code == "404" or error_code == "5":
			_last_firestore_document_missing = true
			return # A missing document is normal on a player's first sign-in.
		push_warning("Firestore request failed (%s): %s" % [
			str(nested_error.get("status", nested_error.get("code", "unknown"))),
			str(nested_error.get("message", "Unknown Firestore error."))
		])
	else:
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
		"character": Global.selected_character,
		"character_selected": Global.character_selected
	}
	return data


func _string_key_dictionary(source: Dictionary) -> Dictionary:
	var result := {}
	for key in source:
		result[str(key)] = source[key]
	return result
