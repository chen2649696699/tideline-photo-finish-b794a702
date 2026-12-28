shader_type canvas_item;
render_mode unshaded;

// Soft, slow tidal bands under a quicker wind ripple. No texture dependencies.
void fragment() {
    vec2 p = UV * 12000.0;
    float t = TIME * 0.52;
    float swell = 0.5 + 0.23 * sin(p.y * .006 + t * .54 + sin(.008*p.x))
                    + 0.16 * cos(p.x * .010 + sin(p.y*.013 + t*.31));
    float head = sin(p.x*.025 + p.y*.005 + t) + 0.52*sin(p.x*.039 - t);
    float wave = sin(p.y*.117 + head + 2.7*t) + .36*sin(p.x*.044 - p.y*.045 - t);
    float glint = smoothstep(1.21,1.36,wave) * smoothstep(.18,.94,sin(head + .026*p.y - t));
    vec3 c = mix(vec3(.018,.47,.60),vec3(.015,.74,.73),swell);
    c += vec3(.035,.061,.045) * smoothstep(.73,1.15,wave);
    COLOR = vec4(mix(c,vec3(.80,1.0,.89),glint*.53),1.0);
}
