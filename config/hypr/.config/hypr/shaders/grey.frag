#version 300 es
// Greyscale (Settings > Accessibility > Colour filter)
precision highp float;
in vec2 v_texcoord;
uniform sampler2D tex;
out vec4 fragColor;
void main() {
    vec4 p = texture(tex, v_texcoord);
    vec3 c = p.rgb;
    c = vec3(dot(c, vec3(0.2126, 0.7152, 0.0722)));
    fragColor = vec4(clamp(c, 0.0, 1.0), p.a);
}
