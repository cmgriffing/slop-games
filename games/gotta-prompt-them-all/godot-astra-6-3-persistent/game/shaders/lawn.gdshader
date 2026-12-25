shader_type spatial;

// Worn gravel paths with clover and damp grass at the edges.
uniform float north;
uniform float south;
uniform vec3 lawn : source_color = vec3(0.46,0.71,0.29);
uniform vec3 path : source_color = vec3(0.89,0.74,0.48);
varying vec2 ground;

float hash(vec2 p) {
	vec3 p3 = fract(p.xyx * vec3(0.1031,0.103,0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float noise(vec2 p) {
	vec2 i=floor(p);
	vec2 w=smoothstep(vec2(0),vec2(1),fract(p));
	return mix(mix(hash(i),hash(i+vec2(1,0)),w.x),
		mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),w.x),w.y);
}

void vertex() {
	ground=(MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
}
void fragment() {
	vec2 p = ground;
	float soft = noise(p * 0.87);
	float grain = noise(p * 10.0);
	float middle = abs(p.y+0.57*sin(p.x*0.43))-1.68;
	float cross = abs(p.x-(p.y < 0.0 ? north : south)+1.18*sin(p.y*0.35))-1.53;
	float lower = abs(p.y-12.08+0.48*sin(p.x*0.59))-1.2;
	float upper = abs(p.y+12.06+0.71*cos(p.x*0.42))-1.33;
	float sides = abs(abs(p.x)-19.74+0.7*cos(p.y*0.51))-1.22;
	float banks = min(min(middle,cross),min(min(lower,upper),sides));
	float margin = banks + soft*0.549 + grain*0.261 - 0.276;
	float sand = 1.0-smoothstep(-0.06,0.21,margin);
	vec3 meadow = lawn * (0.66+0.281*soft+0.17*grain+0.22*noise(p*0.21));
	meadow += vec3(0.038,0.055,0.009)*smoothstep(0.74,0.97,grain);
	vec3 gravel = path * (0.77+0.135*grain+soft*0.178);
	gravel *= 0.82 + 0.18*smoothstep(0.0,0.66,-margin);
	ALBEDO = mix(meadow,gravel,sand);
	ROUGHNESS=0.95;
}
