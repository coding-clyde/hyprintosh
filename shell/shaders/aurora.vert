#version 440
// Vértice de pantalla completa para el salvapantallas aurora (mismo bloque uniforme que el fragmento).
layout(location = 0) in vec4 qt_Vertex;
layout(location = 1) in vec2 qt_MultiTexCoord0;
layout(location = 0) out vec2 qt_TexCoord0;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;        // tamaño del área en px
    float time;       // segundos
    float intensity;  // 0..1, brillo de las cortinas
} ubuf;

void main() {
    qt_TexCoord0 = qt_MultiTexCoord0;
    gl_Position = ubuf.qt_Matrix * qt_Vertex;
}
