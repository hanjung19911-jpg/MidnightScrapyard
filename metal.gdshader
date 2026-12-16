shader_type spatial;
render_mode cull_disabled;
uniform vec4 tint : source_color;
uniform bool asphalt = false;
varying vec3 p;
void vertex(){p=VERTEX;}
float hash(vec2 v){vec3 a=fract(v.xyx*vec3(.1031,.1030,.0973));a+=dot(a,a.yzx+33.33);return fract((a.x+a.y)*a.z);}
float noise(vec2 v){
 vec2 i=floor(v), f=fract(v); f=f*f*(3.-2.*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void fragment(){
 vec2 uv=p.xz+p.y*vec2(.64,1.);
 float grit=noise(uv*87.);
 float n=noise(uv*1.6)*.42+noise(uv*6.)*.28+noise(uv*24.)*.18+grit*.12;
 if(asphalt){
  float track=1.-smoothstep(.09,.19,abs(abs(p.x)-1.)+grit*.05);
  float wet=1.-smoothstep(.33,.42,n);
  float occlusion=smoothstep(.78,1.27,length(p.xz*vec2(.85,.43)));
  ALBEDO=tint.rgb*(.39+n*.6+grit*.32)*(1.-.32*track)*(1.-.46*wet)*mix(.16,1.,occlusion);
  ROUGHNESS=mix(.78,.17,wet);
 }else{
  float rust=smoothstep(.61,.78,n);
  ALBEDO=mix(tint.rgb,vec3(.18,.046,.013)*grit,rust)*(.74+.3*grit);
  ROUGHNESS=.4+rust*.56; METALLIC=.28;
 }
}
