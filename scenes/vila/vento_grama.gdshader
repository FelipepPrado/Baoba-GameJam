shader_type canvas_item;

// Brisa suave na grama em primeiro plano: a base continua presa ao chão (UV.y = 1)
// e só as pontas das folhas se deslocam em passos inteiros de pixel.

uniform float amplitude_px : hint_range(0.0, 4.0) = 1.35;
uniform float velocidade : hint_range(0.0, 6.0) = 1.85;
uniform float frequencia_mundo : hint_range(0.005, 0.2) = 0.032;
uniform float brilho_brisa : hint_range(0.0, 0.35) = 0.09;

varying vec2 pos_local;
varying vec4 modulacao;

void vertex() {
	pos_local = VERTEX;
	modulacao = COLOR;
}

void fragment() {
	// Peso quadrático: 0 na raiz (UV.y = 1), 1 no topo da folha (UV.y = 0).
	float topo = clamp(1.0 - UV.y, 0.0, 1.0);
	float flexao = topo * topo;

	float rajada = sin(TIME * velocidade + pos_local.x * frequencia_mundo)
		+ 0.45 * sin(TIME * velocidade * 0.57 - pos_local.x * frequencia_mundo * 0.42 + 1.3);
	float passos = round(rajada * amplitude_px * flexao);

	vec2 uv = vec2(UV.x - passos * TEXTURE_PIXEL_SIZE.x, UV.y);
	vec4 tex = texture(TEXTURE, uv) * modulacao;

	// Leve reflexo de luz quando a rajada inclina o topo das folhas.
	float reflexo = max(rajada, 0.0) * flexao * brilho_brisa;
	tex.rgb += tex.rgb * reflexo;
	COLOR = tex;
}
