#version 440
// Liquid Glass de un control: refracta y desenfoca el contenido de `source`
// (la parte del escenario que queda bajo el control) con un perfil de lente convexa.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;          // tamaño del control en px
    vec2 srcSize;       // tamaño de `source` en px
    vec4 region;        // x, y, w, h del control dentro de `source`, en px
    float radius;       // radio de esquina en px (>= min(size)/2 -> cápsula)
    float bezel;        // ancho del borde curvo en px
    float refraction;   // 0..1 intensidad de la deformación
    float dispersion;   // 0..1 aberración cromática
    float blur;         // 0..1 desenfoque del fondo
    float specular;     // 0..1 brillo especular del borde
    float fresnel;      // 0..1 resplandor del borde
    float lightAngle;   // grados, 0 = luz desde arriba, horario
    float dark;         // 1 tema oscuro, 0 claro
    vec4 tint;          // color de tinte; alfa = fuerza
} ubuf;

layout(binding = 1) uniform sampler2D source;

float sdRoundBox(vec2 p, vec2 halfSize, float r) {
    vec2 q = abs(p) - halfSize + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

vec2 sdGrad(vec2 p, vec2 halfSize, float r) {
    const float e = 0.75;
    return normalize(vec2(
        sdRoundBox(p + vec2(e, 0.0), halfSize, r) - sdRoundBox(p - vec2(e, 0.0), halfSize, r),
        sdRoundBox(p + vec2(0.0, e), halfSize, r) - sdRoundBox(p - vec2(0.0, e), halfSize, r)) + 1e-6);
}

vec3 backdrop(vec2 srcPx, float lod) {
    vec2 uv = clamp(srcPx / ubuf.srcSize , vec2(0.001), vec2(0.999));
    return textureLod(source, uv, lod).rgb;
}

void main() {
    vec2 px = qt_TexCoord0 * ubuf.size;
    vec2 halfSize = ubuf.size * 0.5;
    vec2 p = px - halfSize;
    float r = min(ubuf.radius, min(halfSize.x, halfSize.y));

    float d = sdRoundBox(p, halfSize, r);          // < 0 dentro
    float aa = 1.0 - smoothstep(-0.75, 0.75, d);   // máscara con antialiasing
    if (aa <= 0.0) { fragColor = vec4(0.0); return; }

    float depth = -d;
    vec2 n = sdGrad(p, halfSize, r);               // normal hacia fuera

    // Perfil de lente: 0 en el centro plano, 1 en el borde, curva de círculo (squircle suave).
    float bz = max(min(ubuf.bezel, max(r * 0.9, 6.0)), 1.0); // el bisel no puede pasar del radio: evita pellizcos en las esquinas
    float t = clamp(1.0 - depth / bz, 0.0, 1.0);
    float h = sqrt(max(1.0 - (1.0 - t) * (1.0 - t), 0.0));
    float slope = pow(t, 2.2) * (0.35 + 0.65 * h);   // centro plano; la desviación crece con rapidez en el borde

    float shift = ubuf.refraction * bz * 0.85 * slope;  // nunca pasa de bz: no hay espejado
    vec2 base = ubuf.region.xy + px;
    float lod = ubuf.blur * 4.0;

    // La luz se curva hacia dentro: el borde muestra contenido de más cerca del centro (invertido, como cristal real).
    vec2 off = -n * shift;
    float disp = ubuf.dispersion * 0.9;
    vec3 col;
    col.r = backdrop(base + off * (1.0 + disp * 0.16), lod).r;
    col.g = backdrop(base + off, lod).g;
    col.b = backdrop(base + off * (1.0 - disp * 0.16), lod).b;

    // Lupa suave del centro (domo)
    // (sin cambio de escala fuera del bisel para que el texto del fondo no se mueva)

    // Tinte del cristal
    col = mix(col, ubuf.tint.rgb, ubuf.tint.a);

    // Iluminación del borde
    float la = radians(ubuf.lightAngle);
    vec2 L = vec2(sin(la), -cos(la));               // dirección hacia la luz en pantalla
    float facing = dot(n, L);                       // 1 mirando a la luz
    float rim = exp(-depth / 1.15);                 // línea fina en el borde
    float band = exp(-depth / max(bz * 0.55, 1.0));

    float specTop = pow(max(facing, 0.0), 2.2) * rim;
    float specBot = pow(max(-facing, 0.0), 3.0) * rim * 0.55; // reflejo opuesto, más suave
    float spec = (specTop + specBot) * ubuf.specular;

    float fres = band * (0.35 + 0.65 * abs(facing)) * ubuf.fresnel * 0.55;

    // Sombra interior en el lado opuesto a la luz: da volumen
    float inner = band * max(-facing, 0.0) * (ubuf.dark > 0.5 ? 0.30 : 0.16);
    col *= 1.0 - inner;

    vec3 hi = vec3(1.0);
    col = col + hi * (spec * (ubuf.dark > 0.5 ? 0.85 : 0.95) + fres * (ubuf.dark > 0.5 ? 0.30 : 0.45));
    col = clamp(col, 0.0, 1.0);

    fragColor = vec4(col, 1.0) * aa * ubuf.qt_Opacity;
}
