shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float intensidad : hint_range(0.0, 1.0, 0.05) = 1.0;

vec3 muestra(vec2 uv) {
    return texture(screen_tex, clamp(uv, vec2(0.0), vec2(1.0))).rgb;
}
float luminancia(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }

// Falso color térmico artístico basado en luminancia, no temperatura de los objetos.
uniform float termico : hint_range(0.0, 1.0, 0.05) = 0.70;

void fragment() {
    vec2 uv = SCREEN_UV;

    vec3 c = muestra(uv);
    float calor = pow(clamp(luminancia(c), 0.0, 1.0), 0.72);
    vec3 frio = vec3(0.025,0.055,0.16);
    vec3 medio = vec3(0.72,0.12,0.07);
    vec3 caliente = vec3(1.0,0.89,0.28);
    vec3 mapa = mix(frio, medio, smoothstep(0.03,0.53,calor));
    mapa = mix(mapa, caliente, smoothstep(0.45,0.95,calor));
    vec3 vista = mix(c, mapa, termico);
    COLOR = vec4(mix(muestra(uv), clamp(vista, 0.0, 1.0), intensidad), 1.0);
}
