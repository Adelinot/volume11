
shader_type canvas_item;

uniform sampler2D screen_texture :
    hint_screen_texture, repeat_disable, filter_nearest;

uniform float invert_amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
    vec4 screen = texture(screen_texture, SCREEN_UV);
    vec3 inverted = vec3(1.0) - screen.rgb;

    COLOR = vec4(
        mix(screen.rgb, inverted, invert_amount),
        1.0
    );
}