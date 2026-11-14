#version 440
// ink to chalk, for the life is strange theme's black cover: whatever was
// drawn, drawn again in white, keeping only its shape.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
};

layout(binding = 1) uniform sampler2D source;

void main()
{
    float alpha = texture(source, qt_TexCoord0).a;
    fragColor = vec4(vec3(0.94, 0.93, 0.9) * alpha, alpha) * qt_Opacity;
}
