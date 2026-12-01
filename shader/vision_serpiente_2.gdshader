shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float intensidad : hint_range(0.0, 1.0, 0.05) = 1.0;

vec3 muestra(vec2 uv) {
    return texture(screen_tex, clamp(uv, vec2(0.0), vec2(1.0))).rgb;
}
float luminancia(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }

// Segunda variante: verde/ámbar y pupila vertical suave; conserva el centro legible.
uniform float pupila : hint_range(0.0, 0.7, 0.05) = 0.38;

void fragment() {
    vec2 uv = SCREEN_UV;

    vec2 p = uv * 2.0 - 1.0;
    vec2 lente = vec2(p.x * 0.92, p.y * (1.0 - 0.07 * p.x * p.x));
    vec3 c = muestra(lente * 0.5 + 0.5);
    float luz = luminancia(c);
    vec3 tinte = mix(vec3(0.12,0.32,0.16), vec3(1.12,1.04,0.44), luz);
    vec3 vista = mix(c, tinte * luz * 1.3, 0.62);
    vista *= 1.0 - pupila * smoothstep(0.35,1.0,abs(p.x));
    COLOR = vec4(mix(muestra(uv), clamp(vista, 0.0, 1.0), intensidad), 1.0);
}
