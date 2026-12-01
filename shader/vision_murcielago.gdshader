shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float intensidad : hint_range(0.0, 1.0, 0.05) = 1.0;

vec3 muestra(vec2 uv) {
    return texture(screen_tex, clamp(uv, vec2(0.0), vec2(1.0))).rgb;
}
float luminancia(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }

// Eco visual estilizado a partir de contornos de pantalla; no detecta detrás de paredes.
uniform float periodo : hint_range(1.5, 6.0, 0.1) = 3.2;
uniform float fuerza_eco : hint_range(0.0, 2.0, 0.05) = 1.0;

void fragment() {
    vec2 uv = SCREEN_UV;

    vec2 d = SCREEN_PIXEL_SIZE * 2.0;
    float gx = luminancia(muestra(uv + vec2(d.x,0.0))) - luminancia(muestra(uv - vec2(d.x,0.0)));
    float gy = luminancia(muestra(uv + vec2(0.0,d.y))) - luminancia(muestra(uv - vec2(0.0,d.y)));
    float borde = clamp(length(vec2(gx,gy)) * 3.0, 0.0, 1.0);
    vec2 p = (uv - 0.5) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
    float radio = length(p) / length(vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0) * 0.5);
    float fase = fract(TIME / periodo);
    float anillo = 1.0 - smoothstep(0.025, 0.14, abs(radio - fase * 1.3));
    float luz = luminancia(muestra(uv));
    vec3 vista = vec3(luz) * vec3(0.36, 0.43, 0.67);
    vista += vec3(0.28, 0.80, 0.92) * borde * (0.32 + anillo * fuerza_eco);
    vista += vec3(0.03,0.08,0.10) * anillo;
    COLOR = vec4(mix(muestra(uv), clamp(vista, 0.0, 1.0), intensidad), 1.0);
}
