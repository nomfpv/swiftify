#version 440
// max's rewind, for the life is strange theme: the window twists about a
// point, ripples out from it and tears in waves, its colours split and drain
// to the game's cold blue, darkening at the edges. `strength` runs 0 to 1 and
// back over the rewind; `time` keeps the waves moving.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float strength;
    float time;
    vec2 center;
    vec2 aspect;
};

layout(binding = 1) uniform sampler2D source;

void main()
{
    vec2 uv = qt_TexCoord0;
    vec2 offset = (uv - center) * aspect;
    float radius = length(offset);

    // twisted about the centre, against the clock, most near it
    float twist = -strength * 1.1 * exp(-radius * 2.4);
    float s = sin(twist);
    float c = cos(twist);
    offset = vec2(c * offset.x - s * offset.y, s * offset.x + c * offset.y);
    // rings running in towards the centre, as time runs back
    offset += normalize(offset + 1e-5) * sin(radius * 46.0 + time * 16.0) * 0.007 * strength;
    uv = center + offset / aspect;
    // and the picture tearing sideways in bands
    uv.x += sin(uv.y * 34.0 - time * 11.0) * 0.005 * strength;

    float split = 0.008 * strength;
    vec4 middle = texture(source, uv);
    vec3 colour = vec3(texture(source, uv + vec2(split, 0.0)).r, middle.g, texture(source, uv - vec2(split, 0.0)).b);

    float grey = dot(colour, vec3(0.299, 0.587, 0.114));
    vec3 drained = vec3(grey) * vec3(0.80, 0.93, 1.15);
    colour = mix(colour, drained, 0.8 * strength);
    colour *= mix(1.0, 0.55 + 0.45 * smoothstep(1.05, 0.25, radius), strength);

    fragColor = vec4(colour * middle.a, middle.a) * qt_Opacity;
}
