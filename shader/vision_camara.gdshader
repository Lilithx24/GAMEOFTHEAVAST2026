shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float intensidad : hint_range(0.0, 1.0, 0.05) = 1.0;

vec3 muestra(vec2 uv) {
    return texture(screen_tex, clamp(uv, vec2(0.0), vec2(1.0))).rgb;
}
float luminancia(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }

// VHS: líneas de exploración, ruido leve y separación horizontal del color.
uniform float lineas : hint_range(80.0, 480.0, 1.0) = 240.0;
uniform float ruido : hint_range(0.0, 0.1, 0.005) = 0.025;
uniform float tracking : hint_range(0.0, 0.015, 0.001) = 0.003;

void fragment() {
    vec2 uv = SCREEN_UV;

    float banda = exp(-pow((fract(uv.y - TIME * 0.055) - 0.5) * 55.0, 2.0));
    vec2 cinta = uv + vec2(tracking * banda * sin(TIME * 12.0), 0.0);
    vec2 desplazamiento = vec2(SCREEN_PIXEL_SIZE.x * 2.0, 0.0);
    vec3 vista = vec3(muestra(cinta + desplazamiento).r, muestra(cinta).g, muestra(cinta - desplazamiento).b);
    vista = mix(vec3(luminancia(vista)), vista, 0.65);
    float scan = 0.5 + 0.5 * cos(uv.y * lineas * 6.283185);
    vista *= 1.0 - 0.13 * scan;
    float grano = fract(sin(dot(floor(uv / SCREEN_PIXEL_SIZE), vec2(12.9898,78.233)) + floor(TIME * 24.0)) * 43758.5453);
    vista += (grano - 0.5) * ruido;
    COLOR = vec4(mix(muestra(uv), clamp(vista, 0.0, 1.0), intensidad), 1.0);
}
