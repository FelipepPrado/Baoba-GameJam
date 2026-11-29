shader_type canvas_item;

uniform sampler2D cena : hint_screen_texture, repeat_disable, filter_nearest;
uniform float recuo_margem = 37.0;
uniform float intensidade : hint_range(0.0, 1.0) = 0.48;
// Pixels por segundo que a água anda na linha mais funda (mais perto da câmera).
// Negativo inverte o sentido da correnteza.
uniform float velocidade_correnteza = 7.0;
// Fração da velocidade na linha de cima do rio (mais longe, anda mais devagar).
uniform float velocidade_na_margem : hint_range(0.0, 1.0) = 0.35;
varying vec2 ponto_no_rio;
varying vec4 cor_do_vertice;

void vertex() {
	ponto_no_rio = VERTEX;
	cor_do_vertice = COLOR;
}

void fragment() {
	float profundidade = ponto_no_rio.y;

	// Correnteza: cada linha de pixels desliza em passos inteiros, mais rápido perto da câmera.
	// A região do Sprite2D cobre a largura toda da textura, então fract() dá a volta sem emenda.
	float fator = mix(velocidade_na_margem, 1.0, clamp(profundidade / 55.0, 0.0, 1.0));
	float deslocamento = floor(TIME * velocidade_correnteza * fator);
	vec2 uv_agua = vec2(fract(UV.x - deslocamento * TEXTURE_PIXEL_SIZE.x), UV.y);
	COLOR = texture(TEXTURE, uv_agua) * cor_do_vertice;

	vec2 pixel_do_mundo = SCREEN_PIXEL_SIZE / vec2(
		max(abs(dFdx(ponto_no_rio.x)), 0.0001),
		max(abs(dFdy(profundidade)), 0.0001)
	);
	float ondulacao = sin(TIME * 1.5 + floor(profundidade * 0.5) * 0.9 + ponto_no_rio.x * 0.025);
	vec2 origem = SCREEN_UV + vec2(
		round(ondulacao * 1.5) * pixel_do_mundo.x,
		-(recuo_margem + profundidade * 2.25) * pixel_do_mundo.y
	);
	float alcance = 1.0 - smoothstep(32.0, 58.0, profundidade);
	float dentro_da_tela = smoothstep(0.0, 0.025, origem.y);
	vec3 reflexo = texture(cena, origem).rgb * vec3(0.69, 0.88, 0.83);
	COLOR.rgb = mix(COLOR.rgb, reflexo, intensidade * alcance * dentro_da_tela);
}
