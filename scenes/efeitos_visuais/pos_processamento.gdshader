shader_type canvas_item;

// Pós-processamento da aldeia (100% compatível com GL Compatibility / Web):
// 1. Bloom multi-anel em 4 raios com filtro bilinear explícito (não depende de
//    mipmaps de SCREEN_TEXTURE, funcionando igual no Desktop e WebGL2) e extração
//    normalizada para SDR com peso cromático (realça janelas acesas, vagalumes,
//    sol/lua, estrelas e o aparelho azul sem lavar o céu).
// 2. Vinheta atmosférica suave e micro-polimento de cor.
// 3. Pulso de aberração cromática quando o aparelho escaneia.

uniform sampler2D tela : hint_screen_texture, repeat_disable, filter_linear;
uniform bool ativo = true;

uniform float bloom_intensidade : hint_range(0.0, 3.0) = 0.72;
uniform float bloom_limiar : hint_range(0.0, 1.2) = 0.72;
uniform float bloom_suavidade : hint_range(0.01, 1.0) = 0.42;
uniform float bloom_raio : hint_range(1.0, 28.0) = 14.0;
uniform float bloom_peso_cor : hint_range(0.0, 1.0) = 0.35;
uniform float bloom_amortecimento : hint_range(0.0, 1.0) = 0.55;
uniform vec4 bloom_tinta : source_color = vec4(1.0, 0.97, 0.90, 1.0);

uniform float vinheta_intensidade : hint_range(0.0, 1.0) = 0.16;
uniform float vinheta_suavidade : hint_range(0.1, 1.5) = 0.70;
uniform vec4 cor_vinheta : source_color = vec4(0.03, 0.06, 0.07, 1.0);

uniform float saturacao : hint_range(0.5, 1.6) = 1.04;
uniform float contraste : hint_range(0.8, 1.3) = 1.01;
uniform float aberracao : hint_range(0.0, 4.0) = 0.0;
uniform vec2 resolucao_base = vec2(720.0, 450.0);

vec3 extrair_brilho(vec3 c) {
	float lum = dot(c, vec3(0.2126, 0.7152, 0.0722));
	float max_c = max(c.r, max(c.g, c.b));
	float min_c = min(c.r, min(c.g, c.b));
	float vibrancia = max_c - min_c;
	float energia = max(lum, max_c * 0.75) + vibrancia * bloom_peso_cor * smoothstep(0.15, 0.60, max_c);
	float joelho = max(bloom_limiar * bloom_suavidade, 0.0001);
	float curva = clamp(energia - bloom_limiar + joelho, 0.0, 2.0 * joelho);
	curva = (curva * curva) / (4.0 * joelho);
	float ganho = max(curva, energia - bloom_limiar);
	// Normaliza para buffer SDR 8-bit, fazendo fontes claras emitirem halo visível.
	float norm_sdr = 1.0 / max(1.06 - bloom_limiar, 0.24);
	return c * clamp(ganho * norm_sdr, 0.0, 1.35);
}

vec3 amostrar_cena(vec2 uv, vec2 passo) {
	if (aberracao <= 0.001) {
		return texture(tela, clamp(uv, vec2(0.001), vec2(0.999))).rgb;
	}
	vec2 dir = (uv - vec2(0.5)) * 2.0;
	vec2 desl = dir * aberracao * passo;
	float r = texture(tela, clamp(uv + desl, vec2(0.001), vec2(0.999))).r;
	float g = texture(tela, clamp(uv, vec2(0.001), vec2(0.999))).g;
	float b = texture(tela, clamp(uv - desl, vec2(0.001), vec2(0.999))).b;
	return vec3(r, g, b);
}

void fragment() {
	float escala_y = 1.0 / max(resolucao_base.y, 1.0);
	vec2 passo = vec2(escala_y * (SCREEN_PIXEL_SIZE.x / max(SCREEN_PIXEL_SIZE.y, 0.00001)), escala_y);
	vec3 base = amostrar_cena(SCREEN_UV, passo);

	if (!ativo) {
		COLOR = vec4(base, 1.0);
	} else {
		vec3 a1 = vec3(0.0);
		vec3 a2 = vec3(0.0);
		vec3 a3 = vec3(0.0);
		vec3 a4 = vec3(0.0);

		vec2 r1 = passo * (bloom_raio * 0.16);
		vec2 r2 = passo * (bloom_raio * 0.36);
		vec2 r3 = passo * (bloom_raio * 0.65);
		vec2 r4 = passo * bloom_raio;

		for (int i = 0; i < 8; i++) {
			float ang1 = float(i) * 0.78539816;
			float ang2 = ang1 + 0.39269908;
			float ang3 = ang1 + 0.19634954;
			float ang4 = ang1 + 0.58904862;

			a1 += extrair_brilho(texture(tela, clamp(SCREEN_UV + vec2(cos(ang1), sin(ang1)) * r1, vec2(0.001), vec2(0.999))).rgb);
			a2 += extrair_brilho(texture(tela, clamp(SCREEN_UV + vec2(cos(ang2), sin(ang2)) * r2, vec2(0.001), vec2(0.999))).rgb);
			a3 += extrair_brilho(texture(tela, clamp(SCREEN_UV + vec2(cos(ang3), sin(ang3)) * r3, vec2(0.001), vec2(0.999))).rgb);
			a4 += extrair_brilho(texture(tela, clamp(SCREEN_UV + vec2(cos(ang4), sin(ang4)) * r4, vec2(0.001), vec2(0.999))).rgb);
		}

		vec3 bloom = extrair_brilho(base) * 0.08
			+ (a1 / 8.0) * 0.34
			+ (a2 / 8.0) * 0.28
			+ (a3 / 8.0) * 0.18
			+ (a4 / 8.0) * 0.12;
		bloom *= bloom_tinta.rgb;

		// Soma suave com proteção nas altas-luzes para manter nuvens/céu sem estourar.
		vec3 amortecedor = clamp(vec3(1.18) - base * bloom_amortecimento, vec3(0.22), vec3(1.0));
		vec3 cor = base + bloom * bloom_intensidade * amortecedor;

		float cinza = dot(cor, vec3(0.2126, 0.7152, 0.0722));
		cor = mix(vec3(cinza), cor, saturacao);
		cor = (cor - 0.5) * contraste + 0.5;

		vec2 centro_uv = (SCREEN_UV - vec2(0.5)) * vec2(1.12, 1.0);
		float dist = length(centro_uv) * 1.42;
		float mascara_vinheta = smoothstep(1.0 - vinheta_suavidade, 1.08, dist);
		cor = mix(cor, cor * mix(vec3(1.0), cor_vinheta.rgb + vec3(0.22), 0.85), mascara_vinheta * vinheta_intensidade);

		COLOR = vec4(clamp(cor, vec3(0.0), vec3(1.0)), 1.0);
	}
}
