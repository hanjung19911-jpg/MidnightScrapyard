shader_type spatial;
render_mode cull_disabled;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
 vec2 uv = p.xz+p.y;
 vec2 q = floor(uv*55.);
 float grit=fract(52.982*fract(dot(q,vec2(.06711,.00584))));
 float seam=smoothstep(.49,.5,abs(fract(uv.y*.125)-.5));
 ALBEDO=COLOR.rgb*(.67+.54*grit-.17*seam);
 ROUGHNESS=.86;
}
