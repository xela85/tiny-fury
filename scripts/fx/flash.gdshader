shader_type canvas_item;
// Hit flash: mixes the sprite towards a solid colour, keeping its alpha.
// Driven by Fx.flash(); `flash` goes 1 -> 0 in 0.1 s.

uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0);

void fragment() {
	COLOR.rgb = mix(COLOR.rgb, flash_color.rgb, flash);
}
