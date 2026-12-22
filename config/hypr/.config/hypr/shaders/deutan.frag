#version 300 es
// For eyes that miss green (deuteranopia) (Settings > Accessibility > Colour filter)
precision highp float;
in vec2 v_texcoord;
uniform sampler2D tex;
out vec4 fragColor;
void main() {
    vec4 p = texture(tex, v_texcoord);
    vec3 c = p.rgb;
    // what the eye gets (Vienot 1999), and the part it misses moved to colours it sees
    float L = dot(c, vec3(17.8824, 43.5161, 4.11935));
    float M = dot(c, vec3(3.45565, 27.1554, 3.86714));
    float S = dot(c, vec3(0.0299566, 0.184309, 1.46709));
    M = 0.494207 * L + 1.24827 * S;
    vec3 seen = vec3(dot(vec3(L, M, S), vec3(0.0809444479, -0.130504409, 0.116721066)),
                     dot(vec3(L, M, S), vec3(-0.0102485335, 0.0540193266, -0.113614708)),
                     dot(vec3(L, M, S), vec3(-0.000365296938, -0.00412161469, 0.693511405)));
    vec3 lost = c - clamp(seen, 0.0, 1.0);
    c += vec3(0.0, 0.7 * lost.r + lost.g, 0.7 * lost.r + lost.b);
    fragColor = vec4(clamp(c, 0.0, 1.0), p.a);
}
