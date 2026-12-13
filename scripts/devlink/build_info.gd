class_name BuildInfo
extends RefCounted
## Versión y commit del build. DevLink los manda en el `hello` y `tools/export.gd` los escribe
## en los JSON: si no coinciden, la doc y el juego están desfasados.
##
## El commit se lee con `git` (solo hay repo al correr desde el editor o desde el código fuente).
## En un build exportado queda "unknown", que es lo esperado: DevLink no existe en release.

static var _commit := ""
static var _dirty := false


## Hash corto del commit actual, o "unknown".
static func commit() -> String:
	_load_git()
	return _commit


## Si hay cambios sin commitear: el juego corre algo distinto del commit que informa.
static func dirty() -> bool:
	_load_git()
	return _dirty


## Versión del proyecto (Project Settings > Application > Config > Version), o "dev".
static func version() -> String:
	var v := str(ProjectSettings.get_setting("application/config/version", ""))
	return v if v != "" else "dev"


static func _load_git() -> void:
	if _commit != "":
		return
	_commit = "unknown"
	var root := ProjectSettings.globalize_path("res://")
	var out := []
	if OS.execute("git", ["-C", root, "rev-parse", "--short", "HEAD"], out) == 0 and out.size() > 0:
		_commit = String(out[0]).strip_edges()
		var status := []
		OS.execute("git", ["-C", root, "status", "--porcelain", "--untracked-files=no"], status)
		_dirty = status.size() > 0 and String(status[0]).strip_edges() != ""
