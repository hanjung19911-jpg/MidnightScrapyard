shader_type canvas_item;
uniform bool monitor;
uniform bool mirror;
void fragment(){
	vec2 d = UV - .5;
	float edge = smoothstep(.22,.68,length(d));
	float grain = fract(sin(dot(floor(FRAGCOORD.xy),vec2(12.9898,78.233))+floor(TIME*14.))*43758.545);
	float alpha = edge*.64+.045*grain;
	if(monitor){
		alpha+=.085*(1.+sin(FRAGCOORD.y*2.1))+.08*grain;
	}
	COLOR=vec4(.005,.009,.015,min(.93,alpha));
	if(mirror){
		vec2 q=abs(d)-vec2(.35,.14);
		float dist=length(max(q,0.))+min(max(q.x,q.y),0.)-.05;
		if(dist>-.006) COLOR=vec4(vec3(dist<0.?.26:.018),1.);
	}
}
