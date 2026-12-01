shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float intensidad : hint_range(0.0, 1.0, 0.05) = 1.0;

vec3 muestra(vec2 uv) {
    return texture(screen_tex, clamp(uv, vec2(0.0), vec2(1.0))).rgb;
}
float luminancia(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }

// Visión de rapaz estilizada: detalle acentuado, contraste y centro ligeramente ampliado.
uniform float nitidez : hint_range(0.0, 1.5, 0.05) = 0.65;

void fragment() {
    vec2 uv = SCREEN_UV;

    vec3 c = muestra(uv);
    vec2 d = SCREEN_PIXEL_SIZE * 1.5;
    vec3 vecinos = (muestra(uv + vec2(d.x,0.0)) + muestra(uv - vec2(d.x,0.0)) + muestra(uv + vec2(0.0,d.y)) + muestra(uv - vec2(0.0,d.y))) * 0.25;
    vec3 vista = c + (c - vecinos) * nitidez;
    vista = (vista - 0.5) * 1.10 + 0.5;
    vista = mix(vec3(luminancia(vista)), vista, 1.18);
    vista *= vec3(1.04, 1.02, 0.94);
    COLOR = vec4(mix(muestra(uv), clamp(vista, 0.0, 1.0), intensidad), 1.0);
}
