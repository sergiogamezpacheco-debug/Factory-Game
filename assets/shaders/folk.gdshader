shader_type spatial;
// Mueve brazos y piernas de las personas (y las patas del perro) sin esqueleto:
// cada vértice sabe de qué miembro es por su sitio en el modelo.
uniform float phase = 0.0;   // avance del paso
uniform float walk = 0.0;    // 0 parado, 1 andando
uniform float arms = 1.0;    // 0 si lleva algo en las manos
uniform float work = 0.0;    // manos trabajando
uniform float seed = 0.0;
uniform bool dog = false;
uniform float glow = 0.0;

void turn(inout vec3 v, inout vec3 n, vec2 pivot, float a) {
	float c = cos(a);
	float s = sin(a);
	vec2 p = v.yz - pivot;
	v.yz = pivot + vec2(p.x * c - p.y * s, p.x * s + p.y * c);
	n.yz = vec2(n.y * c - n.z * s, n.y * s + n.z * c);
}

void vertex() {
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	float sw = sin(phase) * walk;
	float side = v.x < 0.0 ? -1.0 : 1.0;
	if (dog) {
		if (v.y < 0.23) {
			float d = side * (v.z < 0.0 ? -1.0 : 1.0);
			turn(v, n, vec2(0.23, v.z < 0.0 ? -0.18 : 0.18), sw * d * 0.75);
		}
		v.y += abs(cos(phase)) * 0.03 * walk;
	} else {
		if (v.y < 0.46 && abs(v.x) < 0.3) {
			turn(v, n, vec2(0.46, 0.0), sw * side * 0.95);
		} else if (abs(v.x) > 0.322 && v.y > 0.3 && v.y < 0.95 && v.z < 0.24) {
			turn(v, n, vec2(0.9, 0.0), -sw * side * 1.0 * arms);
		} else if (work > 0.0 && v.z > 0.2 && v.y > 0.66 && v.y < 1.4 && abs(v.x) > (v.y > 1.0 ? 0.26 : 0.19)) {
			v.y += sin(TIME * 9.0 + seed + (side > 0.0 ? 1.6 : 0.0)) * 0.075 * work;
		}
		if (v.y > 0.46) {
			v.y += (v.y - 0.46) * sin(TIME * 2.3 + seed) * 0.018 * (1.0 - walk);
			v.x += (v.y - 0.46) * cos(phase) * 0.05 * walk;
		}
		v.y += abs(cos(phase)) * 0.07 * walk;
	}
	VERTEX = v;
	NORMAL = n;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.55;
	SPECULAR = 0.4;
	EMISSION = vec3(1.0, 0.8, 0.25) * 0.3 * glow;
}
