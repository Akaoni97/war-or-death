extends RefCounted
## BE-068. Filamenti sul piano della lastra e riflessi sui bordi dei frammenti.
## Un materiale per mappa. Il rumore usa un generatore privato, mai il seme partita.
static func materiale(m: Mappa) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled,blend_mix,shadows_disabled;
uniform sampler2D nebbia:filter_linear,repeat_disable,hint_default_white;
uniform vec2 dimensione;
varying vec3 mondo;
void vertex(){mondo=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	float vis=smoothstep(.22,.82,texture(nebbia,mondo.xz/dimensione).r);
	if(vis<.03){discard;}
	float taglio=pow(1.-abs(dot(NORMAL,VIEW)),3.);
	float lampo=pow(abs(dot(reflect(-VIEW,NORMAL),normalize(vec3(.4,.8,.42)))),12.);
	float bordo=1.-smoothstep(.0,.11,min(min(UV.x,UV.y),1.-UV.x-UV.y));
	ALBEDO=mix(vec3(.18,.37,.38),vec3(.76,.91,.94),.25+.49*bordo+.24*taglio);
	EMISSION=vec3(.68,.86,.92)*(.08+.17*bordo+.52*lampo)*vis;
	ALPHA=(.55+.24*bordo+.16*taglio)*vis;
	ROUGHNESS=.12;
	SPECULAR=.72;
}
"""
	mat.shader = sh
	mat.set_shader_parameter("nebbia",m.fog_tex)
	mat.set_shader_parameter("dimensione",Vector2(m.dimensione))
	return mat

static func ragnatela(p: Vector2,seme: int) -> ArrayMesh:
	var rg := RandomNumberGenerator.new()
	rg.seed = seme
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.BACK)
	for i in 12:
		var ang := TAU*(i+rg.randf_range(-0.25,0.25))/12.0
		var via := Vector2.from_angle(ang)
		var a := p
		for j in 6:
			var b := a + via.rotated(rg.randf_range(-0.24,0.24))*rg.randf_range(0.032,0.082)
			_linea(st,a,b,0.0036-j*0.00046)
			if j in [1,3,4] and rg.randf()<0.76:
				_linea(st,b,b+via.rotated(rg.randf_range(0.45,1.15))*0.061,0.0013)
			a = b
	return st.commit()

static func _linea(st: SurfaceTool,a: Vector2,b: Vector2,w: float) -> void:
	var lato := (b-a).orthogonal().normalized()*w
	for v: Vector2 in [a-lato,a+lato,b+lato*0.56,a-lato,b+lato*0.56,b-lato*0.56]:
		var q := v.clamp(Vector2(-0.445,0.329),Vector2(0.445,0.875))
		st.add_vertex(Vector3(q.x,q.y,0.002))

static func cocci(d: Danni,p: Vector3,via: Vector3,quanti: int) -> void:
	for i in quanti:
		var a := i*2.39996
		var u := Vector3(cos(a),0,sin(a))
		var v := via*(0.65+0.16*(i%6))+u*0.76+Vector3.UP*(0.56+0.31*(i%4))
		d.rottami.lancia("coccio",Vector3(0.038+(i%4)*0.019,0.009,0.053),Color("98c4c9"),Transform3D(Basis(Vector3.UP,a),p+u*0.044),v,u*12.0)
