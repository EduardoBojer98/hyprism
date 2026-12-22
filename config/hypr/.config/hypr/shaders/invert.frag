#version 300 es
// Light and dark swapped, colours kept (Settings > Accessibility > Colour filter)
precision highp float;
in vec2 v_texcoord;
uniform sampler2D tex;
out vec4 fragColor;
void main() {
    vec4 p = texture(tex, v_texcoord);
    vec3 c = p.rgb;
    c = c + 1.0 - max(max(c.r, c.g), c.b) - min(min(c.r, c.g), c.b);
    fragColor = vec4(clamp(c, 0.0, 1.0), p.a);
}
