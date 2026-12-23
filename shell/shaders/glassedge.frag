#version 440
// Canto del Liquid Glass: se pinta encima de cualquier superficie (no lee lo que hay detrás,
// eso lo desenfoca y refracta el compositor). Línea de luz, resplandor interior y sombra de grosor.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;
    float radius;
    float dark;
    float depthPx;      // ancho del resplandor interior
} ubuf;

float sdRoundBox(vec2 p, vec2 halfSize, float r) {
    vec2 q = abs(p) - halfSize + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void main() {
    vec2 halfSize = ubuf.size * 0.5;
    vec2 p = qt_TexCoord0 * ubuf.size - halfSize;
    float r = min(ubuf.radius, min(halfSize.x, halfSize.y));
    float d = sdRoundBox(p, halfSize, r);
    float mask = 1.0 - smoothstep(-0.6, 0.6, d);
    if (mask <= 0.0) { fragColor = vec4(0.0); return; }

    const float e = 0.75;
    vec2 n = normalize(vec2(
        sdRoundBox(p + vec2(e, 0.0), halfSize, r) - sdRoundBox(p - vec2(e, 0.0), halfSize, r),
        sdRoundBox(p + vec2(0.0, e), halfSize, r) - sdRoundBox(p - vec2(0.0, e), halfSize, r)) + 1e-6);

    float depth = max(-d, 0.0);
    // La luz viene de arriba a la izquierda y sale reflejada abajo a la derecha.
    float facing = dot(n, normalize(vec2(-0.45, -0.89)));
    float front = pow(max(facing, 0.0), 1.5);
    float back = pow(max(-facing, 0.0), 2.0);

    float line = 1.0 - smoothstep(0.3, 1.5, depth);
    float rim = line * mix(0.30, 0.14, ubuf.dark) + line * (front * mix(0.70, 0.45, ubuf.dark) + back * mix(0.55, 0.28, ubuf.dark));

    float band = exp(-depth / max(ubuf.depthPx * 0.45, 1.0));
    float glow = band * (0.25 + front + back * 0.6) * mix(0.22, 0.075, ubuf.dark);

    float light = clamp(rim + glow, 0.0, 1.0);
    float shade = band * back * (1.0 - line) * mix(0.05, 0.14, ubuf.dark);

    // Premultiplicado: luz blanca sobre sombra negra.
    float a = light + shade * (1.0 - light);
    fragColor = vec4(vec3(light), a) * mask * ubuf.qt_Opacity;
}
