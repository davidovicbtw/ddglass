#version 440
layout(location = 0) in vec2 coord;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 itemSize;     // px
    vec2 origin;       // item top-left on the lock surface, px
    vec2 screenSize;   // px
    float refr;     // 0..1
    float glass;       // 0.1..1
    float edgePx;      // bevel width in px
};
layout(binding = 1) uniform sampler2D maskTex;   // white digits on transparent
layout(binding = 2) uniform sampler2D bgTex;     // blurred wallpaper, whole surface

float m(vec2 px) { return texture(maskTex, clamp(px / itemSize, 0.0, 1.0)).a; }

void main() {
    vec2 p = coord * itemSize;
    float a = m(p);
    if (a <= 0.003) { fragColor = vec4(0.0); return; }

    // blurred coverage -> gradient points into the glyph; its length is large only near the border
    vec2 g = vec2(0.0);
    float cov = 0.0;
    for (int i = 0; i < 16; i++) {
        float ang = 6.2831853 * float(i) / 16.0;
        vec2 d = vec2(cos(ang), sin(ang));
        float v1 = m(p + d * edgePx * 0.5);
        float v2 = m(p + d * edgePx);
        g += d * (v1 + v2);
        cov += v1 + v2;
    }
    g /= 32.0;
    cov /= 32.0;
    float e = clamp(length(g) * 2.6, 0.0, 1.0);          // 0 deep inside .. 1 right at the border
    vec2 n = length(g) > 1e-4 ? normalize(g) : vec2(0.0);
    float inner = smoothstep(0.0, 1.0, 1.0 - e);

    // refraction: the border bends the wallpaper outwards like a thick lens, the middle magnifies slightly
    vec2 scr = p + origin;
    vec2 centre = origin + itemSize * 0.5;
    vec2 off = -n * e * refr * edgePx * 3.2 + (scr - centre) * (-0.04 * refr);
    vec2 ab = n * e * refr * 3.0;                      // chromatic split
    vec3 bg;
    bg.r = texture(bgTex, clamp((scr + off + ab) / screenSize, 0.0, 1.0)).r;
    bg.g = texture(bgTex, clamp((scr + off) / screenSize, 0.0, 1.0)).g;
    bg.b = texture(bgTex, clamp((scr + off - ab) / screenSize, 0.0, 1.0)).b;

    // glass body: refracted wallpaper, lifted + a white veil that grows with `glass`, lighter at the top
    float top = 1.0 - clamp(p.y / itemSize.y, 0.0, 1.0);
    vec3 body = bg * (1.0 + 0.25 * (1.0 - glass)) + vec3(0.05);
    body = mix(body, vec3(1.0), glass * (0.30 + 0.30 * top));

    // lit rim: soft inner edge light + specular from the top-left, faint counter light bottom-right
    float rim = pow(e, 1.6);
    float spec = max(dot(n, normalize(vec2(-0.55, -0.85))), 0.0);
    float back = max(dot(n, normalize(vec2(0.55, 0.85))), 0.0);
    vec3 col = body + vec3(1.0) * (rim * 0.30 + pow(spec, 2.0) * e * 0.85 + back * e * 0.25);
    col = mix(col, col * 0.82, (1.0 - e) * 0.0);

    // alpha: digits stay see-through in the middle, the border is more opaque
    float al = clamp(0.55 + glass * 0.35 + rim * 0.35, 0.0, 1.0) * a;
    fragColor = vec4(min(col, vec3(1.0)) * al, al) * qt_Opacity;
}
