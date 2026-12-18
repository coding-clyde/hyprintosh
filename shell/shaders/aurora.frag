#version 440
// Aurora boreal procedural: cortinas de luz deformadas por ruido fractal (domain warping),
// vetas verticales, cielo nocturno con estrellas. Pensada para el salvapantallas de Hyprintosh.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;        // tamaño del área en px
    float time;       // segundos
    float intensity;  // 0..1, brillo de las cortinas
} ubuf;

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float vnoise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    float a = hash(i), b = hash(i + vec2(1.0, 0.0));
    float c = hash(i + vec2(0.0, 1.0)), d = hash(i + vec2(1.0, 1.0));
    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
    float v = 0.0, a = 0.5;
    for (int i = 0; i < 5; i++) {
        v += a * vnoise(p);
        p = p * 2.03 + vec2(11.7, 5.3);
        a *= 0.5;
    }
    return v;
}

void main() {
    // Coordenadas con y hacia arriba y proporción de pantalla conservada.
    vec2 uv = vec2(qt_TexCoord0.x, 1.0 - qt_TexCoord0.y);
    vec2 p = vec2(uv.x * ubuf.size.x / max(ubuf.size.y, 1.0), uv.y);
    float t = ubuf.time * 0.07;

    // Deformación de dominio: la cortina ondula de forma orgánica.
    vec2 q = vec2(fbm(p * 1.3 + vec2(t, 0.0)), fbm(p * 1.3 + vec2(5.2, 1.3) - vec2(0.0, t)));
    vec2 r = vec2(fbm(p * 1.1 + 2.0 * q + vec2(1.7, 9.2) + 0.12 * t),
                  fbm(p * 1.1 + 2.0 * q + vec2(8.3, 2.8) + 0.10 * t));

    // Línea superior de la cortina y distancia vertical a ella.
    float ridge = 0.50 + 0.20 * (r.x - 0.5) + 0.10 * sin(p.x * 2.1 + 3.0 * r.y + t * 3.0);
    float dy = uv.y - ridge;

    // Banda: intensa en la base, se difumina hacia arriba (como la aurora real).
    float below = exp(-max(-dy, 0.0) * 14.0);
    float above = exp(-max(dy, 0.0) * 2.6);
    float band = dy < 0.0 ? below : above;
    band *= exp(-dy * dy * 9.0) * 0.6 + band * 0.4;

    // Vetas verticales dentro de la cortina.
    float rays = 0.55 + 0.25 * sin(p.x * 23.0 + 14.0 * r.y + ubuf.time * 0.35)
               + 0.20 * sin(p.x * 51.0 - 6.0 * r.x - ubuf.time * 0.5);
    rays *= 0.45 + 0.55 * fbm(vec2(p.x * 5.0 - t * 4.0, uv.y * 2.0));

    // Paleta: verde en la base, azul y violeta arriba.
    vec3 green = vec3(0.10, 0.95, 0.55);
    vec3 blue  = vec3(0.20, 0.55, 1.00);
    vec3 violet = vec3(0.62, 0.32, 0.96);
    vec3 tone = mix(green, blue, smoothstep(0.25, 0.75, r.y));
    tone = mix(tone, violet, smoothstep(0.02, 0.42, dy + 0.25 * (r.x - 0.5)));

    // Cielo nocturno: degradado y estrellas tenues con parpadeo.
    vec3 sky = mix(vec3(0.010, 0.014, 0.040), vec3(0.030, 0.022, 0.075), uv.y);
    vec2 cell = floor(gl_FragCoord.xy / 3.0);
    float star = step(0.9965, hash(cell)) * (0.45 + 0.55 * sin(ubuf.time * 1.7 + hash(cell + 7.0) * 60.0));
    sky += vec3(star * 0.55) * smoothstep(0.2, 0.9, uv.y);

    float glow = exp(-dy * dy * 5.0);
    vec3 col = sky;
    col += tone * band * rays * ubuf.intensity * 1.25;
    col += tone * glow * 0.08 * ubuf.intensity;

    // Compresión suave de luces.
    col = 1.0 - exp(-col * 1.35);
    fragColor = vec4(col, 1.0) * ubuf.qt_Opacity;
}
