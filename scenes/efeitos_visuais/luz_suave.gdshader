shader_type canvas_item;
render_mode blend_add;

// Halo de luz radial aditiva quantizado em anéis suaves de pixel art.
// Usado nas lareiras das casas à noite, nas obras, vagalumes e brilhos.
// Desenhado num quadrado de lado 2 * raio centrado na origem do nó.

uniform float raio = 16.0;
uniform vec4 cor : source_color = vec4(1.0, 0.80, 0.42, 1.0);
uniform float energia : hint_range(0.0, 3.0) = 0.85;
uniform float decaimento : hint_range(0.5, 4.0) = 1.85;
uniform float resolucao_grade : hint_range(4.0, 128.0) = 44.0;
uniform int tons : hint_range(2, 12) = 6;
uniform float tremor : hint_range(0.0, 0.4) = 0.08;
uniform float semente = 0.0;

varying vec2 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec2 uv = local / max(raio * 2.0, 0.001) + 0.5;
	vec2 uv_q = (floor(uv * resolucao_grade) + 0.5) / resolucao_grade;
	float dist = length((uv_q - vec2(0.5)) * 2.0);
	float radial = pow(clamp(1.0 - dist, 0.0, 1.0), decaimento);
	radial = floor(radial * float(tons) + 0.35) / float(tons);

	float pulso = 1.0 + tremor * (
		0.65 * sin(TIME * 2.9 + semente)
		+ 0.35 * sin(TIME * 6.7 + semente * 2.3)
	);
	vec3 nucleo = mix(cor.rgb, vec3(1.0, 0.98, 0.92), smoothstep(0.65, 1.0, radial) * 0.45);
	COLOR = vec4(nucleo * radial * energia * pulso * cor.a, 1.0);
}
