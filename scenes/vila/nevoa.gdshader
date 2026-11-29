shader_type canvas_item;

// Névoa atmosférica da Grande Árvore: mistura a arte com a cor do ar para ela
// parecer distante e chapada. Um pouco mais de névoa embaixo, subindo do chão
// da floresta. Os valores vêm do grande_arvore.gd (Inspector do nó GrandeArvore).
uniform vec4 cor_nevoa : source_color = vec4(0.66, 0.8, 0.78, 1.0);
uniform float intensidade : hint_range(0.0, 1.0) = 0.35;
uniform float mais_embaixo : hint_range(0.0, 1.0) = 0.25;
// Cor do nó (ciclo do céu × equilíbrio), vinda do grande_arvore.gd.
uniform vec4 tinta : source_color = vec4(1.0);

void fragment() {
	// No Godot 4, COLOR já chega como textura × cor do nó: é a própria arte.
	// A névoa recebe a cor do nó por `tinta` (o script atualiza), para a árvore
	// escurecer junto com o resto da vila à noite.
	vec4 arte = COLOR;
	float nevoa = clamp(intensidade + mais_embaixo * UV.y, 0.0, 1.0);
	COLOR = vec4(mix(arte.rgb, cor_nevoa.rgb * tinta.rgb, nevoa), arte.a);
}
