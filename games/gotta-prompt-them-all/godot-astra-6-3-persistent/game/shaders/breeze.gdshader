shader_type spatial;
render_mode cull_disabled, shadows_disabled, specular_disabled;

// One batched set of small folded petals. Each instance has its own tumble and drift.
uniform vec3 tint_a : source_color;
uniform vec3 tint_b : source_color;
uniform bool fireflies;
uniform float clock;
varying vec3 tint;

mat2 spin(float angle) {
	float s=sin(angle), c=cos(angle);
	return mat2(vec2(c,s), vec2(-s,c));
}

void vertex() {
	vec4 seed=INSTANCE_CUSTOM;
	float phase=TAU*seed.x;
	float age=fract(seed.y+clock*(0.081+seed.z*0.076));
	float drift=sin(phase+age*TAU*2.0);
	float fall=1.0-age;
	float f=0.5+0.5*sin(clock*2.4+phase);
	float size=smoothstep(0.0,0.102,age)*smoothstep(0.0,0.154,fall);
	VERTEX*=size*(0.52+seed.w*0.73);
	VERTEX.yz=spin(phase+clock*2.713)*VERTEX.yz;
	VERTEX.xz=spin(phase+drift*1.494)*VERTEX.xz;
	VERTEX.x+=1.09*drift+1.925*age+sin(phase+age*TAU);
	VERTEX.y+=fireflies ? 0.28+2.971*seed.w+f*0.767 : fall*5.54+0.21*drift;
	VERTEX.z+=0.735*cos(clock*1.265+phase);
	tint=mix(tint_a,tint_b,seed.x);
	if(fireflies) tint*=f*f*1.49;
}

void fragment() {
	ALBEDO=tint;
	EMISSION=tint*(fireflies ? 1.729 : 0.28);
	ROUGHNESS=0.86;
}
