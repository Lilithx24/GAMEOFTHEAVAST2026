shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float intensidad : hint_range(0.0, 1.0, 0.05) = 1.0;

vec3 muestra(vec2 uv) {
    return texture(screen_tex, clamp(uv, vec2(0.0), vec2(1.0))).rgb;
}
float luminancia(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }

// Referencia natural: corrección cálida muy leve, sin distorsión ni cambios de FOV.
uniform float calidez : hint_range(0.0, 0.15, 0.01) = 0.025;

void fragment() {
    vec2 uv = SCREEN_UV;

    vec3 vista = muestra(uv) * vec3(1.0 + calidez, 1.0, 1.0 - calidez);
    COLOR = vec4(mix(muestra(uv), clamp(vista, 0.0, 1.0), intensidad), 1.0);
}
