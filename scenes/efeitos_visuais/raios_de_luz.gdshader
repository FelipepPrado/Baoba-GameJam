shader_type canvas_item;
render_mode blend_add;

// Feixes de luz solar (ou luar à noite) filtrados pela copa da Grande Árvore.
// Quantizados na grade de pixels do mundo para harmonizar com a pixel art,
// com grãos de pólen/poeira iluminados dentro dos feixes.

uniform vec4 cor_luz : source_color = vec4(1.0, 0.94, 0.72, 1.0);
uniform float intensidade : hint_range(0.0, 1.0) = 0.12;
uniform float inclinacao : hint_range(-1.5, 1.5) = 0.44;
uniform float velocidade : hint_range(0.0, 2.0) = 0.26;
uniform float densidade : hint_range(0.2, 3.0) = 1.0;
uniform float topo_y = -65.0;
uniform float base_y = 292.0;
uniform float poeira : hint_range(0.0, 1.0) = 0.35;

varying vec2 pos_mundo;

float hash_px(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

void vertex() {
	pos_mundo = VERTEX;
}

void fragment() {
	vec2 px = floor(pos_mundo);
	float eixo = (px.x + px.y * inclinacao) * densidade;
	float t = TIME * velocidade;

	// Interferência de três ondas cria clareiras irregulares como folhagem ao vento.
	float onda1 = 0.5 + 0.5 * sin(eixo * 0.019 + t * 0.9);
	float onda2 = 0.5 + 0.5 * sin(eixo * 0.047 - t * 0.65 + 1.9);
	float onda3 = 0.5 + 0.5 * sin(eixo * 0.0085 + t * 0.32 + 4.1);
	float feixe = pow(onda1 * onda2, 1.7) * (0.45 + 0.55 * onda3);
	feixe = smoothstep(0.20, 0.80, feixe);
	feixe = floor(feixe * 6.0 + 0.5) / 6.0;

	// Aparece abaixo da copa alta e dissolve ao tocar o chão/grama.
	float entrada = smoothstep(topo_y, topo_y + 110.0, px.y);
	float saida = 1.0 - smoothstep(base_y - 80.0, base_y, px.y);
	float envelope = entrada * saida;

	// Grãos de pólen/poeira que brilham só quando atravessam um feixe de luz.
	vec2 celula = floor((px + vec2(TIME * 5.0, -TIME * 3.2)) / 3.0);
	float r = hash_px(celula);
	float cintilo = step(0.992, r) * (0.5 + 0.5 * sin(TIME * 3.4 + r * 40.0));
	float grao = cintilo * step(0.25, feixe) * poeira;

	float energia = (feixe * intensidade + grao * intensidade * 2.2) * envelope * cor_luz.a;
	COLOR = vec4(cor_luz.rgb * energia, 1.0);
}
