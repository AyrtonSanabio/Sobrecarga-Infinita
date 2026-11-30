extends RefCounted

const REVIEW_PATH := "user://validation_reviews.cfg"

var _reviews: Dictionary = {}
var _last_modified := -1

func _init() -> void:
	reload()

func reload() -> void:
	_reviews.clear()
	var config := ConfigFile.new()
	if config.load(REVIEW_PATH) == OK:
		for review_id in config.get_section_keys("reviews"):
			_reviews[str(review_id)] = str(config.get_value("reviews", review_id, "pending"))
	_last_modified = _get_modified_time()

func refresh_if_changed() -> void:
	var modified := _get_modified_time()
	if modified != _last_modified:
		reload()

func status(review_id: String) -> String:
	refresh_if_changed()
	return str(_reviews.get(review_id, "pending"))

func is_approved(review_id: String) -> bool:
	return status(review_id) == "approved"

func is_rejected(review_id: String) -> bool:
	return status(review_id) == "rejected"

func is_allowed(review_id: String) -> bool:
	return not is_rejected(review_id)

func _get_modified_time() -> int:
	var absolute_path := ProjectSettings.globalize_path(REVIEW_PATH)
	return int(FileAccess.get_modified_time(absolute_path)) if FileAccess.file_exists(REVIEW_PATH) else 0
