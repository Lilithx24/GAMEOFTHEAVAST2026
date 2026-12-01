shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float intensidad : hint_range(0.0, 1.0, 0.05) = 1.0;

vec3 muestra(vec2 uv) {
    return texture(screen_tex, clamp(uv, vec2(0.0), vec2(1.0))).rgb;
}
float luminancia(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }

// Adaptación a la penumbra y halo central de bioluminiscencia.
uniform float ganancia : hint_range(1.0, 2.5, 0.05) = 1.55;

void fragment() {
    vec2 uv = SCREEN_UV;

    vec2 p = (uv - 0.5) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
    float halo = 1.0 - smoothstep(0.12, 0.65, length(p));
    vec3 c = muestra(uv);
    float luz = pow(max(luminancia(c), 0.0), 0.78);
    vec3 vista = mix(c, vec3(luz) * vec3(0.27, 0.87, 1.12), 0.70);
    vista *= mix(0.68, ganancia, halo);
    vista += vec3(0.005,0.025,0.035) * halo;
    COLOR = vec4(mix(muestra(uv), clamp(vista, 0.0, 1.0), intensidad), 1.0);
}
