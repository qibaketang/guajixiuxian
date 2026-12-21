shader_type canvas_item;
render_mode unshaded;
#include "res://ui/retreat_sky.gdshaderinc"

// The landscape is the only layer sampled by this material.
uniform bool detail_enabled = true;

void fragment() {
	vec2 step_uv = TEXTURE_PIXEL_SIZE;
	vec2 span = fwidth(UV) / step_uv;
	float magnification = 1.0 / max(span.x,span.y);
	vec3 col = texture(TEXTURE,UV).rgb;
	if (detail_enabled && magnification > 0.65) {
		vec3 mid = textureLod(TEXTURE,UV,0.0).rgb;
		vec3 a = textureLod(TEXTURE,UV+vec2(step_uv.x,0.0),0.0).rgb;
		vec3 b = textureLod(TEXTURE,UV-vec2(step_uv.x,0.0),0.0).rgb;
		vec3 c = textureLod(TEXTURE,UV+vec2(0.0,step_uv.y),0.0).rgb;
		vec3 d = textureLod(TEXTURE,UV-vec2(0.0,step_uv.y),0.0).rgb;
		vec3 low = min(min(a,b),min(c,d));
		vec3 high = max(max(a,b),max(c,d));
		float spread = dot(high-low,vec3(.25,.60,.15));
		float response = smoothstep(.019,.12,spread)*(1.-.60*smoothstep(.3,.65,spread));
		vec3 residual = mid - .25*(a+b+c+d);
		col = mid;
		if (magnification > 1.0) {
			// Separable Catmull-Rom. Fold each positive pair into one linear
			// sample and keep the negative lobes separate. No nearest-pixel snap.
			vec2 px = UV / step_uv;
			vec2 base = floor(px-.5)+.5;
			vec2 f = px-base;
			vec2 w0 = f*(-.5+f*(1.-.5*f));
			vec2 w1 = 1.+f*f*(-2.5+1.5*f);
			vec2 w2 = f*(.5+f*(2.-1.5*f));
			vec2 w3 = f*f*(-.5+.5*f);
			vec2 w12 = w1+w2;
			vec2 p0 = (base-1.)*step_uv;
			vec2 p12 = (base+w2/w12)*step_uv;
			vec2 p3 = (base+2.)*step_uv;
			vec3 cubic = textureLod(TEXTURE,p0,0.).rgb*w0.x*w0.y
				+ textureLod(TEXTURE,vec2(p12.x,p0.y),0.).rgb*w12.x*w0.y
				+ textureLod(TEXTURE,vec2(p3.x,p0.y),0.).rgb*w3.x*w0.y
				+ textureLod(TEXTURE,vec2(p0.x,p12.y),0.).rgb*w0.x*w12.y
				+ textureLod(TEXTURE,p12,0.).rgb*w12.x*w12.y
				+ textureLod(TEXTURE,vec2(p3.x,p12.y),0.).rgb*w3.x*w12.y
				+ textureLod(TEXTURE,vec2(p0.x,p3.y),0.).rgb*w0.x*w3.y
				+ textureLod(TEXTURE,vec2(p12.x,p3.y),0.).rgb*w12.x*w3.y
				+ textureLod(TEXTURE,p3,0.).rgb*w3.x*w3.y;
			col = mix(mid,cubic,.93*smoothstep(1.,1.55,magnification));
		}
		col = mid + clamp(col-mid+residual*response*.22,vec3(-.068),vec3(.068));
		col = clamp(col,min(low,mid)-.014,max(high,mid)+.014);
	}
	if (retreat) col=sky_light(col,UV,TEXTURE);
	COLOR = vec4(clamp(col,0.,1.),1.);
}
