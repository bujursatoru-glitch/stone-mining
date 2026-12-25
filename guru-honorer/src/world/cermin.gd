class_name Cermin
extends SubViewport
## Pantulan planar untuk sungai. Hanya digambar bila sungai dekat dan kamera menghadap ke sana.

var aktif := false
var _air: MeshInstance3D
var _bahan: ShaderMaterial
var _cam := Camera3D.new()
var _menyala := false

func pasang(air: MeshInstance3D, bahan: ShaderMaterial) -> void:
	_air = air; _bahan = bahan; own_world_3d = false; render_target_update_mode = SubViewport.UPDATE_DISABLED; msaa_3d = Viewport.MSAA_DISABLED; size = Vector2i(16, 16)
	_cam.cull_mask = 1; add_child(_cam); _bahan.set_shader_parameter("cermin", get_texture()); _bahan.set_shader_parameter("cermin_on", 0.0)

func _process(_d: float) -> void:
	var c := get_parent().get_viewport().get_camera_3d()
	var hidup := aktif and c != null and not get_parent().get_viewport().disable_3d and absf(c.global_position.x - _air.global_position.x) < 60.0 and _terlihat(c)
	if hidup != _menyala:
		_menyala = hidup; render_target_update_mode = SubViewport.UPDATE_ALWAYS if hidup else SubViewport.UPDATE_DISABLED
		_bahan.set_shader_parameter("cermin_on", 1.0 if hidup else 0.0)
	if not hidup: return
	var layar := Vector2i(get_parent().get_viewport().get_visible_rect().size * .5)
	if size != layar: size = layar
	var y := _air.global_position.y; var t := c.global_transform
	t.origin.y = 2.0 * y - t.origin.y
	# cermin mendatar; sumbu atas dibalik supaya basis tetap tangan kanan, jadi gambarnya terbalik dan dibetulkan di air.gdshader
	var x := t.basis.x; var a := t.basis.y; var z := t.basis.z
	_cam.global_transform = Transform3D(Basis(Vector3(x.x, -x.y, x.z), Vector3(-a.x, a.y, -a.z), Vector3(z.x, -z.y, z.z)), t.origin); _cam.fov = c.fov; _cam.near = maxf(c.near, .2); _cam.far = minf(c.far, 220.0); _cam.keep_aspect = c.keep_aspect

func _terlihat(c: Camera3D) -> bool:
	for z in [-90.0, -50.0, -20.0, 10.0, 40.0]:
		if c.is_position_in_frustum(_air.global_position + Vector3(0, 0, z)): return true
	return false
