// Cursor trail modelled on kitty's cursor_trail: each corner of the cursor
// eases to its new position, leading corners faster than trailing ones.
const float DECAY_FAST = 0.1; // cursor_trail_decay, first value (seconds)
const float DECAY_SLOW = 0.4; // cursor_trail_decay, second value (seconds)
const float THRESHOLD  = 2.0; // cursor_trail_start_threshold (cells)

// Signed distance to a quad (negative inside)
float sdQuad(vec2 p, vec2 v[4]) {
    float d = dot(p - v[0], p - v[0]);
    float s = 1.0;
    for (int i = 0; i < 4; i++) {
        int j = (i + 3) % 4;
        vec2 e = v[j] - v[i];
        vec2 w = p - v[i];
        vec2 b = w - e * clamp(dot(w, e) / max(dot(e, e), 1e-6), 0.0, 1.0);
        d = min(d, dot(b, b));
        bool c1 = p.y >= v[i].y;
        bool c2 = p.y < v[j].y;
        bool c3 = e.x * w.y > e.y * w.x;
        if ((c1 && c2 && c3) || (!c1 && !c2 && !c3)) s = -s;
    }
    return s * sqrt(d);
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    fragColor = texture(iChannel0, fragCoord / iResolution.xy);

    float t = iTime - iTimeCursorChange;
    vec4 cur = iCurrentCursor;
    vec4 prev = iPreviousCursor;
    if (t < 0.0 || t > DECAY_SLOW || iFocus == 0 || cur.z <= 0.0 || prev.z <= 0.0) return;

    // Cell size, estimated from the height when the cursor is a thin bar
    float h = max(cur.w, prev.w);
    vec2 cell = vec2(max(max(cur.z, prev.z), h * 0.4), h);
    vec2 moved = floor(abs(cur.xy - prev.xy) / cell + 0.5);
    if (moved.x <= THRESHOLD && moved.y <= THRESHOLD) return;

    // Corner offsets; a cursor spans x..x+w and y-h..y
    vec2 off[4] = vec2[4](vec2(1.0, 0.0), vec2(1.0, -1.0), vec2(0.0, -1.0), vec2(0.0, 0.0));
    vec2 center = cur.xy + cur.zw * vec2(0.5, -0.5);
    vec2 target[4];
    vec2 delta[4];
    float lead[4];
    float lo = 1e9;
    float hi = -1e9;
    for (int i = 0; i < 4; i++) {
        target[i] = cur.xy + cur.zw * off[i];
        delta[i] = target[i] - (prev.xy + prev.zw * off[i]);
        lead[i] = dot(delta[i], target[i] - center) / max(length(delta[i]), 1e-6);
        lo = min(lo, lead[i]);
        hi = max(hi, lead[i]);
    }
    vec2 quad[4];
    for (int i = 0; i < 4; i++) {
        float k = hi - lo > 1e-6 ? (lead[i] - lo) / (hi - lo) : 0.0;
        float decay = mix(DECAY_SLOW, DECAY_FAST, k);
        quad[i] = target[i] - delta[i] * exp2(-10.0 * t / decay);
    }

    // Leave the real cursor cell alone so its character stays readable
    vec2 q = abs(fragCoord - center) - cur.zw * 0.5;
    if (max(q.x, q.y) <= 0.0) return;

    float a = 1.0 - smoothstep(-0.5, 0.5, sdQuad(fragCoord, quad));
    fragColor = mix(fragColor, vec4(iCurrentCursorColor.rgb, 1.0), a);
}
