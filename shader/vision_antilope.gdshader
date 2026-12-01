shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float intensidad : hint_range(0.0, 1.0, 0.05) = 1.0;

vec3 muestra(vec2 uv) {
    return texture(screen_tex, clamp(uv, vec2(0.0), vec2(1.0))).rgb;
}
float luminancia(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }

// Panorama horizontal y color ocre/azul, con pupila horizontal sugerida.
uniform float panorama : hint_range(0.0, 0.6, 0.01) = 0.28;

void fragment() {
    vec2 uv = SCREEN_UV;

    vec2 p = uv * 2.0 - 1.0;
    vec2 lente = vec2(p.x * (1.0 + panorama) / (1.0 + panorama * abs(p.x)), p.y * 0.90);
    vec3 c = muestra(lente * 0.5 + 0.5);
    float luz = luminancia(c);
    vec3 dicromatico = vec3(luz * 1.10, luz * 1.04, mix(luz * 0.68, c.b, 0.65));
    vec3 vista = mix(c, dicromatico, 0.55);
    vista *= 1.0 - 0.28 * smoothstep(0.55, 1.0, abs(p.y));
    COLOR = vec4(mix(muestra(uv), clamp(vista, 0.0, 1.0), intensidad), 1.0);
}
