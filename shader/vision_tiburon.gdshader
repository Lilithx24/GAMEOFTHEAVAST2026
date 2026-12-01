shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float intensidad : hint_range(0.0, 1.0, 0.05) = 1.0;

vec3 muestra(vec2 uv) {
    return texture(screen_tex, clamp(uv, vec2(0.0), vec2(1.0))).rgb;
}
float luminancia(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }

// Lente panorámica: comprime la periferia; el recurso amplía también el FOV real.
uniform float curvatura : hint_range(0.0, 0.7, 0.01) = 0.42;

void fragment() {
    vec2 uv = SCREEN_UV;

    vec2 p = uv * 2.0 - 1.0;
    vec2 lente = p;
    lente.x = p.x * (1.0 + curvatura) / (1.0 + curvatura * abs(p.x));
    lente.y = p.y * (1.0 - 0.16 * p.x * p.x);
    vec3 c = muestra(lente * 0.5 + 0.5);
    float luz = luminancia(c);
    vec3 vista = mix(c, vec3(luz) * vec3(0.65, 1.04, 1.19), 0.58);
    // Dos lóbulos suaves sugieren ojos laterales sin tapar la interacción central.
    float centro = exp(-pow(p.x * 8.0, 2.0));
    vista *= 1.0 - 0.08 * centro;
    COLOR = vec4(mix(muestra(uv), clamp(vista, 0.0, 1.0), intensidad), 1.0);
}
