shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

// The four tiles share a petal base at pixel 918. Move only the rolled edges.
uniform float progress = 0.0;
uniform float night = 0.0;
varying vec4 layer_tint;

void vertex() {
    layer_tint = COLOR;
}

void fragment() {
    // Pollen and reflected light use a single 128px texture instead of the 2048px petal atlas.
    if (TEXTURE_PIXEL_SIZE.x > 1.0 / 256.0) {
        COLOR = vec4(COLOR.rgb * COLOR.a, COLOR.a * 0.21);
    } else {
        vec2 uv = UV;
        float turn = progress * 7.3 + floor(uv.x * 4.0) * 1.81;
        float t = clamp((0.8965 - uv.y) / 0.8027, 0.0, 1.0);
        float local_x = fract(uv.x * 4.0);
        float bend = sin(t * 3.14159) * sin(9.0 * t - turn);
        float amplitude = smoothstep(0.0, 0.1, min(local_x, 1.0 - local_x));
        uv.x += 0.0042 * bend * amplitude;
        vec4 leaf = texture(TEXTURE, uv);
        float film = sin(t * 13.0 - 1.4 * turn + local_x * 9.0);
        float mist = sin(t * 21.0 + film * 2.1 - turn) * 0.052;
        float disperse = smoothstep(0.65, 1.0, progress);
        float alpha = leaf.a * layer_tint.a * (1.0 - smoothstep(0.70, 1.0, disperse + 0.14 * t + mist));
        vec3 warmth = mix(vec3(1.0, 0.97, 0.84), vec3(1.0), night);
        float amber = max(leaf.r - leaf.b, 0.0);
        leaf.rgb += vec3(-0.032, 0.225, 0.20) * amber;
        float shine = 0.94 + 0.06 * film + 0.11 * smoothstep(0.52, 1.0, bend);
        // Premultiplied emission with less absorption at night keeps the surrounding haze visible.
        float absorption = mix(0.93, 0.76, night);
        COLOR = vec4(leaf.rgb * warmth * layer_tint.rgb * shine * alpha, alpha * absorption);
    }
}
