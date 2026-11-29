shader_type canvas_item;

// Folhas da Grande Árvore caindo sobre a vila.
// A cor vem do folhas.gd e conta o equilíbrio da aldeia.
// Três camadas com tamanhos e velocidades diferentes dão profundidade.

uniform vec4 cor : source_color = vec4(0.62, 0.78, 0.35, 1.0);
uniform float densidade : hint_range(1.0, 24.0) = 10.0;
uniform float velocidade : hint_range(0.0, 1.0) = 0.12;
uniform float tamanho : hint_range(0.01, 0.5) = 0.07;
uniform float balanco : hint_range(0.0, 1.0) = 0.35;
uniform float opacidade : hint_range(0.0, 1.0) = 0.85;
// Fração das células que têm folha. Mais que isso vira chuva.
uniform float chance : hint_range(0.0, 1.0) = 0.07;
// O jogo é pixel art: a folha é desenhada na grade da resolução base, não na da janela.
uniform vec2 resolucao_base = vec2(720.0, 450.0);
// Largura/altura da tela, para a folha não achatar. O script mantém atualizado.
uniform float proporcao = 1.6;

float aleatorio(vec2 celula) {
	return fract(sin(dot(celula, vec2(127.1, 311.7))) * 43758.5453);
}

// Folha: elipse girada, mais estreita que alta, com a ponta puxada.
float folha(vec2 p, float giro) {
	float s = sin(giro);
	float c = cos(giro);
	p = mat2(vec2(c, s), vec2(-s, c)) * p;
	p.x /= 0.5;
	float d = length(p) + 0.25 * p.y;
	// Borda dura, como pixel art: a folha está ou não está no pixel.
	return step(d, 0.8);
}

void fragment() {
	vec2 uv_px = floor(UV * resolucao_base) / resolucao_base;
	vec2 uv = vec2(uv_px.x * proporcao, uv_px.y);
	float massa = 0.0;
	float matiz = 0.5;
	for (int camada = 0; camada < 3; camada++) {
		float f = float(camada);
		// Camadas mais ao fundo: folhas menores, mais lentas.
		float escala = densidade * (1.0 + f * 0.45);
		float vel = velocidade * (1.0 - f * 0.25);
		vec2 g = uv * escala + vec2(f * 3.7, -TIME * vel * escala);
		vec2 celula = floor(g);
		vec2 dentro = fract(g) - 0.5;
		float r1 = aleatorio(celula + f * 19.0);
		float r2 = aleatorio(celula + f * 41.0 + 3.0);
		float r3 = aleatorio(celula + f * 7.0 + 9.0);
		// Nem toda célula tem folha, senão vira grade.
		if (r3 > chance) {
			continue;
		}
		vec2 centro = vec2(r1 - 0.5, r2 - 0.5) * 0.5;
		centro.x += sin(TIME * (0.7 + r1) + r2 * 6.283) * balanco * 0.25;
		float giro = TIME * (0.6 + r2 * 1.2) + r1 * 6.283;
		float forma = folha((dentro - centro) / tamanho, giro);
		matiz = mix(matiz, r1, step(massa, forma) * step(0.001, forma));
		massa = max(massa, forma);
	}
	// Some perto do chão, em vez de cortar na borda da tela.
	massa *= smoothstep(1.0, 0.84, uv_px.y);
	vec3 rgb = cor.rgb * (0.78 + 0.44 * matiz);
	COLOR = vec4(rgb, massa * opacidade * cor.a);
}
