## LE TÉLÉPHONE RESTE DEBOUT (Bruno : « sur téléphone, je ne voudrais pas qu'on puisse passer en paysage,
## mais qu'on reste en portrait »). Un navigateur ne laisse pas verrouiller l'orientation — Safari jamais,
## Chrome sur Android seulement en plein écran ou dans l'application installée : on le lui demande quand
## même (`verrouille`). Ailleurs, un téléphone qu'on couche ne passe plus aux écrans de l'ordinateur : cet
## écran le recouvre, et demande de le remettre debout ; en course, la pause s'ouvre. Remis debout, on
## retrouve l'écran tel qu'il était (il n'est pas refait). Les tablettes, elles, tournent toujours.
##
## Un téléphone : un écran tactile dont le petit côté fait moins de 600 points CSS (les plus grands
## téléphones en font 430 ; le plus petit iPad, 744). GRIP_TELEPHONE=1 : les essais (sous xvfb).
class_name Debout
extends CanvasLayer

const COURT_MAX := 600.0

static var _tel = null

var _fond: Control


static func telephone() -> bool:
	if _tel != null: return _tel
	var t := OS.get_environment("GRIP_TELEPHONE") == "1"
	if not t and OS.has_feature("web") and Style.tactile():
		t = float(JavaScriptBridge.eval("Math.min(screen.width, screen.height)", true)) < COURT_MAX
	_tel = t
	return t


## Couché : dans le navigateur, l'orientation de l'écran lui-même (screen.orientation, window.orientation
## sur les iPhone d'avant iOS 16.4), que le clavier qui monte ne change pas — il rétrécit la fenêtre, et
## une fenêtre basse aurait passé pour un téléphone couché ; ailleurs (les essais), la fenêtre plus large
## que haute.
static func couche() -> bool:
	if OS.has_feature("web") and OS.get_environment("GRIP_TELEPHONE") != "1":
		return bool(JavaScriptBridge.eval("(function(){var o=screen.orientation;if(o&&o.type)return o.type.indexOf('landscape')===0;return Math.abs(window.orientation||0)===90;})()", true))
	var boucle := Engine.get_main_loop() as SceneTree
	if boucle == null: return false
	var t := boucle.root.get_visible_rect().size
	return t.x > t.y


## Ce que le navigateur accepte : le portrait verrouillé (Chrome sur Android, en plein écran ou installé).
static func verrouille() -> void:
	if not OS.has_feature("web") or not telephone(): return
	JavaScriptBridge.eval("try{var o=screen.orientation;if(o&&o.lock)o.lock('portrait').catch(function(){});}catch(e){}", true)


func _ready() -> void:
	layer = 128
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fond = Control.new()
	_fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fond.mouse_filter = Control.MOUSE_FILTER_STOP     # rien ne passe dessous
	_fond.draw.connect(_dessine)
	add_child(_fond)
	visible = false


## Montre ou cache l'écran ; true s'il vient d'apparaître.
func montre(oui: bool) -> bool:
	var avant := visible
	visible = oui
	if oui: _fond.queue_redraw()
	return oui and not avant


func _dessine() -> void:
	var r := _fond.get_rect()
	_fond.draw_rect(r, Style.NUIT_PLEINE)
	var k := clampf(minf(r.size.x, r.size.y) / 360.0, 0.6, 3.0)
	var c := r.size / 2.0 - Vector2(0, 40 * k)
	# le téléphone, debout, et la flèche qui le redresse
	var tw := 46.0 * k
	var th := 84.0 * k
	var tel := Rect2(c - Vector2(tw, th) / 2.0, Vector2(tw, th))
	_fond.draw_rect(tel, Style.CREME, false, 5.0 * k)
	_fond.draw_rect(Rect2(tel.position + Vector2(tw * 0.35, th - 12 * k), Vector2(tw * 0.3, 4 * k)), Style.CREME)
	var rayon := 74.0 * k
	_fond.draw_arc(c, rayon, deg_to_rad(-150), deg_to_rad(-40), 24, Style.ROUGE, 6.0 * k, true)
	var bout := c + Vector2.from_angle(deg_to_rad(-40)) * rayon
	var dir := Vector2.from_angle(deg_to_rad(-40) + PI / 2.0)
	var cote := dir.orthogonal()
	_fond.draw_colored_polygon(PackedVector2Array([bout + dir * 16 * k, bout - dir * 4 * k + cote * 11 * k, bout - dir * 4 * k - cote * 11 * k]), Style.ROUGE)
	var y := c.y + th / 2.0 + 62 * k
	var taille := roundi(30 * k)
	var largeur := r.size.x - 32 * k
	Style.texte(_fond, Textes.t("debout"), Vector2(16 * k, y), taille, Style.CREME, HORIZONTAL_ALIGNMENT_CENTER, largeur)
	_fond.draw_string(ThemeDB.fallback_font, Vector2(16 * k, y + 34 * k), Textes.t("deboutTexte"), HORIZONTAL_ALIGNMENT_CENTER, largeur, roundi(17 * k), Style.CREME.darkened(0.15))
