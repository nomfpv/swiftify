#version 440
// writing appearing left to right, for the life is strange theme: what lies
// left of `reveal` shows, the edge soft, as if the pen were still moving.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float reveal;
};

layout(binding = 1) uniform sampler2D source;

void main()
{
    float shown = 1.0 - smoothstep(reveal * 1.08 - 0.08, reveal * 1.08, qt_TexCoord0.x);
    fragColor = texture(source, qt_TexCoord0) * shown * qt_Opacity;
}
