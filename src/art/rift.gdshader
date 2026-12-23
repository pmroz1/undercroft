shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 tint : source_color = vec3(0.1,0.9,1.0);
void fragment() {
	vec2 p = (UV-.5)*2.;
	p.y *= 1.34;
	float r = length(p);
	float a = atan(p.y,p.x);
	float t = TIME * .46;
	float wave = r + .057*sin(4.*a+5.*r-t*2.)+.025*sin(9.*a-3.*r+t);
	float fog = .5+.5*sin(wave*22.-t*3.+sin(a*3.+t)*2.);
	float edge = pow(clamp(max(abs(p.x),p.y-.34),0.,1.),4.);
	float threads = pow(.5+.5*cos(wave*35.-t*3.),12.) * smoothstep(.3,1.,r);
	ALBEDO = vec3(.003,.018,.036)+tint*(.045+.085*fog+.25*threads+1.8*edge+ .4*exp(-r*4.));
}
