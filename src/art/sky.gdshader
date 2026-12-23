shader_type sky;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void sky() {
	vec3 v = EYEDIR;
	float h = max(0.0, v.y);
	vec3 sky_color = mix(vec3(0.32,0.42,0.52), vec3(0.025,0.095,0.17), smoothstep(0.0,0.42,h));
	sky_color = mix(sky_color, vec3(0.004,0.008,0.04),smoothstep(0.22,0.9,h));
	float a = atan(v.x, -v.z);
	float t = TIME * 0.024;
	float wave = h - .43 - .1*sin(a*5.+t) - .04*cos(a*9.-t);
	float aurora = exp(-abs(wave)*10.) * (.58+.15*sin(a*59.+t)+.19*cos(a*34.-t));
	sky_color += vec3(.012,.19,.15)*aurora;
	vec2 grid = vec2(a, h) * 144.;
	float sparkle = hash(floor(grid));
	float star = smoothstep(.996,1.,sparkle) * (1.-smoothstep(.0,.19,length(fract(grid)-.5)));
	sky_color += vec3(1.,.98,.86)*star*3.*smoothstep(.12,.48,h);
	vec3 moon = normalize(vec3(.205,.51,-1.));
	float d = distance(v,moon);
	sky_color += vec3(.65,.8,1.) * (.23*exp(-d*10.) + .42*exp(-d*32.));
	sky_color += vec3(2.6,2.7,2.4) * (1.-smoothstep(.042,.044,d));
	COLOR = sky_color;
}
