#version 440
layout(location=0) in vec2 qt_TexCoord0;
layout(location=0) out vec4 fragColor;
layout(std140, binding=0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float longitude;
    vec3 solar;
    float demo;
    float glow;
} ub;
layout(binding=1) uniform sampler2D daylight;
layout(binding=2) uniform sampler2D night;
const float pi = 3.14159265;
void main(){
    vec2 p=(qt_TexCoord0-.5)/.436;
    float radius=length(p);
    float alt=radius-1.;
    float lon=radians(ub.longitude);
    float c=cos(lon), s=sin(lon);
    float ct=.93969262, st=.34202014;
    // Normal of the visible hemisphere in the same tilted frame as the tracks.
    float z=sqrt(max(0.,1.-dot(p,p)));
    float north=st*z-ct*p.y;
    float equator=ct*z+st*p.y;
    vec3 normal=vec3(c*equator-s*p.x,s*equator+c*p.x,north);
    float incidence=dot(normal,ub.solar);
    float a=1.-smoothstep(-.001,.001,alt);
    float haze=exp(-abs(alt)*43.);
    vec3 tint=vec3(.07,.39,.92);
    vec3 rgb=tint*haze;
    if(alt<.002){
        vec2 uv=vec2(fract(.5+atan(normal.y,normal.x)/(2.*pi)),.5-asin(clamp(north,-1.,1.))/pi);
        vec3 ground=texture(daylight,uv).rgb;
        vec3 lights=texture(night,uv).rgb;
        float cloud=max(0.,min(ground.r,ground.g)-.38);
        vec3 dark=lights*vec3(1.65,1.15,.92)+vec3(.006,.025,.058)+.20*cloud;
        vec3 day=ground*(.7+.52*sqrt(max(0.,incidence)));
        vec3 terrain=mix(dark,day,smoothstep(-.11,.11,incidence));
        float rim=pow(1.-z,3.);
        rgb=mix(rgb,terrain+vec3(.09,.29,.52)*rim,a);
    }
    rgb+=vec3(.36,.60,.75)*exp(-abs(alt)*260.);
    float alpha=max(a,haze);
    if(ub.glow>0.){
        float x=dot(ub.solar.xy,vec2(c,s));
        vec2 sun=vec2(dot(ub.solar.xy,vec2(-s,c)),st*x-ct*ub.solar.z);
        float v=length(sun);
        vec2 q=p-mix(sun/max(.001,v),vec2(-.737394,-.675463),ub.demo);
        float r=length(q);
        float beam=pow(abs(cos(atan(q.y,q.x)*10.)),22.);
        float light=(.45*exp(-r*10.)+.6*exp(-r*38.)+.55*beam*exp(-r*20.)+exp(-r*88.))*mix(v,1.,ub.demo);
        rgb+=vec3(1.65,.95,.41)*light;
        alpha=max(alpha,light);
    }
    fragColor=vec4(min(rgb,vec3(1.)),clamp(alpha,0.,1.))*ub.qt_Opacity;
}
