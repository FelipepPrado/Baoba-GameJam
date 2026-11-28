shader_type canvas_item;

uniform sampler2D cena : hint_screen_texture, repeat_disable, filter_nearest;
uniform float recuo_margem = 37.0;
uniform float intensidade : hint_range(0.0, 1.0) = 0.48;
varying vec2 ponto_no_rio;

void vertex() {
	ponto_no_rio = VERTEX;
}

void fragment() {
	float profundidade = ponto_no_rio.y;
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
