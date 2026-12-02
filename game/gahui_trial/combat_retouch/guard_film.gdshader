shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float age;
uniform float opacity;
void fragment(){
 vec2 p=UV*2.0-1.0;
 float r=length(p);
 float theta=atan(p.y,p.x);
 float edge=1.0-r;
 float surge=max(age-.4,0.0);
 float spark=step(.4,age)*exp(-surge*12.);
 float waves=sin(UV2.y*15.+UV2.x*5.-age*5.+1.8*sin(UV2.x*8.+age*3.));
 float veins=pow(.5+.5*waves,14.)*(.4+.6*pow(r,2.));
 float rim=exp(-pow((edge-.045-.014*sin(theta*7.-age*9.))/.024,2.));
 float inner=exp(-pow((edge-.096-.018*cos(theta*4.+age*6.))/.018,2.));
 float d=length((UV2-vec2(.0,.055))*vec2(1.32,1.12));
 float rings=0.;
 for(int i=0;i<3;i++){
  float dt=surge-float(i)*.095;
  float radius=dt*2.85;
  rings+=step(.4,age)*smoothstep(0.,.05,dt)*exp(-pow((d-radius)/(.045+.025*max(dt,0.)),2.))*exp(-max(dt,0.)*2.4);
 }
 float bead=exp(-pow((r-.158)/.025,2.));
 float boss=exp(-28.*r*r);
 float crest=exp(-pow((p.x+.035)/.08,2.)-pow((p.y-.055)/.07,2.));
 float sweep=pow(.5+.5*cos(4.*theta-age*9.),4.);
 float glint=bead*.48+crest*.85+rim*(.35+.58*sweep)+rim*(.55+.45*sin(2.*theta+age*5.))+inner*.34+rings*.87+veins*.21;
 vec3 sea=mix(vec3(.025,.39,.68),vec3(.12,.83,.91),.3+.7*r);
 ALBEDO=mix(sea,vec3(.86,1.,1.),clamp(glint+.64*spark*exp(-d*d*14.),0.,1.));
 ALPHA=opacity*smoothstep(0.,.018,edge)*clamp(.19+.19*boss+.46*bead+.18*sweep*rim+.17*r*r+rim*.60+inner*.30+veins*.12+rings*.73+spark*.27*exp(-d*d*8.),0.,.97);
}
