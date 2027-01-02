import * as T from 'three';
T.ColorManagement.enabled=false;
export const hex=h=>[(h>>16&255)/255,(h>>8&255)/255,(h&255)/255];
// world features shared with the ground shader: swamp basin (north-west), highland ridge (south-east)
export const SWAMP=[-66,58,36],HILL=[68,-62,34];
const sm=(a,b,x)=>{const t=Math.min(1,Math.max(0,(x-a)/(b-a)));return t*t*(3-2*t)};
const swampA=(x,z)=>sm(1,.72,Math.hypot(x-SWAMP[0],z-SWAMP[1])/SWAMP[2]+.14*Math.sin(x*.13)*Math.cos(z*.11));
export const hill=(x,z)=>sm(1.05,.35,Math.hypot((x-HILL[0])*.8,z-HILL[1])/HILL[2]+.1*Math.sin(x*.09+z*.07));
// flat-topped mesa for the fortress (the fortress sits on it)
// sheer cliffs all round; one ramp climbs the north side (the only way up)
export const PLAT=[84,-52,42,10],RAMP=[.2,.98];const plat=(x,z)=>sm(1,.95,Math.hypot(x-PLAT[0],z-PLAT[1])/PLAT[2]);
const rampSL=(x,z)=>{const dx=x-PLAT[0],dz=z-PLAT[1];return[dx*RAMP[0]+dz*RAMP[1],Math.abs(-dx*RAMP[1]+dz*RAMP[0])]};
const ramp=(x,z)=>{const[s,l]=rampSL(x,z);if(s<PLAT[2]-10||s>PLAT[2]+32||l>7.5)return null;return[Math.min(1,Math.max(0,(s-PLAT[2]+4)/30)),sm(7.5,5.2,l)]};
const heightA=(x,z)=>{const f=plat(x,z);let h=f>.999?PLAT[3]:base(x,z)*(1-f)+PLAT[3]*f;const r=ramp(x,z);if(r){const rh=PLAT[3]*(1-r[0])+base(x,z)*r[0];h+=(Math.max(h,rh)-h)*r[1]}return h};
// true on the cliff rim anywhere except the ramp lane: nothing may climb through here
const rimA=(x,z)=>{const r=Math.hypot(x-PLAT[0],z-PLAT[1])/PLAT[2];if(r<.9||r>1.04)return false;const[s,l]=rampSL(x,z);return !(s>0&&l<5.4)};
const base=(x,z)=>{const w=swampA(x,z),h=hill(x,z);return (.32*Math.sin(x*.13+1)*Math.cos(z*.11)+.2*Math.sin(x*.27+z*.19))*(1-w*.8)-w*.55+h*(5.5+.8*Math.sin(x*.21)*Math.cos(z*.17))};

// ---- 地圖地形（主人 2026-12-17：分級地圖）：TER.k 決定 height、swamp、rim 用哪一張圖 ----
// ash＝灰燼平原（聯合作戰地圖）；bocage＝等級一 布雷瓦勒樹籬區（參考諾曼第樹籬區：樹籬圍田、低窪小路、石造村莊、河谷）
export const TER={k:'ash',ox:0,oz:0};
// 樹籬區的固定地物：主幹低窪小路（南北）、橫向小路（東西）、北邊的河、東南的果園高地；田埂樹籬在 40 公尺的扭曲格線上
export const BOC={lx:z=>-30+14*Math.sin(z*.018),lz:x=>18+10*Math.sin(x*.021+1),rz:x=>118+9*Math.sin(x*.017+.5),hill:[96,-50,46],
 hx:(k,z)=>40*k-4*Math.sin(z*.045),hz:(k,x)=>40*k-4*Math.sin(x*.05)};
{let z=118,x=0;for(let i=0;i<8;i++){x=BOC.lx(z);z=BOC.rz(x)}BOC.bridge=[x,z]}
const onBr=(x,z)=>BOC.deck!=null&&Math.abs(x-BOC.bridge[0])<3.3&&Math.abs(z-BOC.bridge[1])<11.5;
const swampB=(x,z)=>onBr(x,z)?0:sm(5.5,2.2,Math.abs(z-BOC.rz(x)));
const heightB=(x,z)=>{let h=1.5*Math.sin(x*.021+.3)*Math.cos(z*.017)+.5*Math.sin(x*.06+z*.05)+.22*Math.sin(x*.17)*Math.cos(z*.13);
 h+=sm(1,.25,Math.hypot((x-BOC.hill[0])*.75,z-BOC.hill[1])/BOC.hill[2])*7;
 const dr=Math.abs(z-BOC.rz(x)),v=sm(26,6,dr);h=h*(1-v*.7)-v*.6-sm(7,2.5,dr)*2.2;
 const ln=Math.max(sm(4.6,2.4,Math.abs(x-BOC.lx(z))),sm(4.6,2.4,Math.abs(z-BOC.lz(x))));h-=ln*1.5*(1-v);return onBr(x,z)?Math.max(h,BOC.deck):h};
{const[x,z]=BOC.bridge;BOC.deck=Math.max(heightB(x,z-11.5),heightB(x,z+11.5))+.15}
// 機場跑道等需要整平的區塊（全域座標 [x0,z0,x1,z1,高度]），邊緣 10 公尺內漸變回原地形
BOC.flat=[];export function flatZone(x0,z0,x1,z1){const h=heightB((x0+x1)/2,(z0+z1)/2);BOC.flat.push([x0,z0,x1,z1,h]);return h}
const heightBF=(x,z)=>{let h=heightB(x,z);for(const[a,b,c,d,fh]of BOC.flat){const dx=Math.max(a-x,0,x-c),dz=Math.max(b-z,0,z-d),k=sm(10,0,Math.hypot(dx,dz));if(k>0)h+=(fh-h)*k}return h};
// ---- 等級一戰區 灘頭（主人 2026-12-18「最一開始的登陸艇、海灘，然後一路打進內陸」；地形參考 1944 年諾曼第的灘頭）----
// 南邊是海（淺灘可以涉水，再深就過不去），沙灘、卵石堤，接著一道高約 14 公尺的崖；崖上是台地。
// 三條谷口（draw）是車輛唯一爬得上去的緩坡，其餘崖面太陡，只能往下跳、不能往上爬
export const BCH={shore:x=>-110+6*Math.sin(x*.02+.4),draws:[-120,0,110],cliff:[-52,-30],top:14};
const drawK=x=>Math.max(...BCH.draws.map(d=>sm(20,8,Math.abs(x-d))));
const heightC=(x,z)=>{const u=z-BCH.shore(x);if(u<0)return Math.max(-1.25,-.12+u*.05);
 const sand=Math.min(1.2,u*.028)+.55*sm(42,50,u)*(1-sm(56,64,u)),k=drawK(x),f=sm(BCH.cliff[0],BCH.cliff[1],z)*(1-k)+sm(-64,38,z)*k;
 const top=BCH.top+1.2*Math.sin(x*.03)*Math.cos(z*.025)+.45*Math.sin(x*.11+z*.07)-k*2.5*(1-sm(10,60,z));return sand*(1-f)+top*f};
import {heightW,deepW,swampW,rimW} from './l1ter.js';
const swampC=(x,z)=>sm(2,-3,z-BCH.shore(x));
const rimC=(x,z)=>drawK(x)<.4&&z>BCH.cliff[0]-3&&z<BCH.cliff[1]+3;
// 合併測試圖（主人 2026-12-18「同樣地圖但全部合併、不分區」）：本地座標 x＝樹籬地形全域 x−220；z＜−265 是灘頭（灘頭本地 z＝z＋470），以北是樹籬地形；交界 70 公尺漸變
export const MZ={ox:220,bz:470,seam:-265};
const mw=z=>sm(-300,-230,z);
const heightM=(x,z)=>{const w=mw(z);return w<=0?heightC(x,z+MZ.bz):w>=1?heightBF(x+MZ.ox,z):heightC(x,z+MZ.bz)*(1-w)+heightBF(x+MZ.ox,z)*w};
export const deep=(x,z)=>TER.k=='l1'?deepW(x,z):TER.k=='beach'?z<BCH.shore(x)-18:TER.k=='merge'?z+MZ.bz<BCH.shore(x)-18:false;
// ox、oz：分區地圖是同一片樹籬地形上的不同視窗（東區＝往東平移 360 公尺）
export const swamp=(x,z)=>TER.k=='l1'?swampW(x,z):TER.k=='bocage'?swampB(x+TER.ox,z+TER.oz):TER.k=='beach'?swampC(x,z):TER.k=='merge'?(z<MZ.seam?swampC(x,z+MZ.bz):swampB(x+MZ.ox,z)):swampA(x,z);
export const height=(x,z)=>TER.k=='l1'?heightW(x,z):TER.k=='bocage'?heightBF(x+TER.ox,z+TER.oz):TER.k=='beach'?heightC(x,z):TER.k=='merge'?heightM(x,z):heightA(x,z);
export const rim=(x,z)=>TER.k=='l1'?rimW(x,z):TER.k=='bocage'?false:TER.k=='beach'?rimC(x,z):TER.k=='merge'?z<MZ.seam&&rimC(x,z+MZ.bz):rimA(x,z);
export function setTerrain(k,ox=0,oz=0){TER.k=k;TER.ox=ox;TER.oz=oz;G.uMap.value=k=='l1'?4:k=='bocage'?1:k=='beach'?2:k=='merge'?3:0;G.uOff.value.set(ox,oz)}
export const SUN=new T.Vector3(.55,.95,.42).normalize();
export const G={uTime:{value:0},uShM:{value:new T.Matrix4()},uSh:{value:null},uFlash:{value:new T.Vector4(0,0,0,0)},uDith:{value:1},uBand:{value:1},uSun:{value:SUN},uMap:{value:0},uOff:{value:new T.Vector2()},uGT:{value:null},uMir:{value:1}};
const NOISE=`
float h1(vec3 p){p=fract(p*.3183099+.1);p*=17.;return fract(p.x*p.y*p.z*(p.x+p.y+p.z));}
float ns(vec3 x){vec3 i=floor(x),f=fract(x);f=f*f*(3.-2.*f);
return mix(mix(mix(h1(i),h1(i+vec3(1,0,0)),f.x),mix(h1(i+vec3(0,1,0)),h1(i+vec3(1,1,0)),f.x),f.y),
mix(mix(h1(i+vec3(0,0,1)),h1(i+vec3(1,0,1)),f.x),mix(h1(i+vec3(0,1,1)),h1(i+vec3(1,1,1)),f.x),f.y),f.z);}
float bayer(){ivec2 p=ivec2(gl_FragCoord.xy)&3;int m[16]=int[16](0,8,2,10,12,4,14,6,3,11,1,9,15,7,13,5);return (float(m[p.y*4+p.x])+.5)/16.;}
`;
const SHADE=`
uniform sampler2D uSh;uniform mat4 uShM;uniform vec4 uFlash;uniform float uDith,uBand,uTime;uniform vec3 uSun;
float shadow(vec3 w){vec4 s=uShM*vec4(w,1.);vec3 c=s.xyz*.5+.5;if(c.x<0.||c.y<0.||c.x>1.||c.y>1.||c.z>1.)return 1.;
return texture(uSh,c.xy).r<c.z-.0022?0.:1.;}
vec3 shade(vec3 b,vec3 n,vec3 w){
float d=max(dot(n,uSun),0.);float sh=shadow(w+n*.07);
float L=.27+.13*n.y+.6*d*sh;
if(uBand>.5){L+=(bayer()-.5)*.17*uDith;L=floor(L*6.+.5)/6.;}
vec3 lo=b*vec3(.36,.34,.43),hi=b*1.2+vec3(.07,.055,.01);
vec3 c=L<.5?mix(lo,b,clamp(L/.5,0.,1.)):mix(b,hi,clamp((L-.5)/.4,0.,1.));
vec3 fd=uFlash.xyz-w;float r=max(length(fd),.05);float f=uFlash.w>.002&&r<80.?uFlash.w*(.35+.65*max(dot(n,fd/r),0.))/(1.+r*r*.12):0.;
f=floor(f*5.+mix(.5,bayer(),uDith))/5.;
return c+b*vec3(1.5,.95,.4)*f+vec3(.25,.12,0.)*f*.4;}
`;
const VERT=`
attribute vec3 aCol;attribute vec2 aInf;
#ifdef TINT
attribute vec3 iTint;
#endif
uniform float uTime;
varying vec3 vC,vW,vN,vL,vLN;varying vec2 vI;
#ifdef COAT
attribute vec2 aEdge;varying vec2 vEdge;
#endif
void main(){
#ifdef COAT
vEdge=aEdge;
#endif
vC=aCol;vI=aInf;vL=position;vLN=normal;vec4 p=vec4(position,1.);vec3 n=normal;
#ifdef TINT
vC*=iTint;
#endif
#ifdef USE_INSTANCING
p=instanceMatrix*p;n=mat3(instanceMatrix)*n;
#endif
vec4 w=modelMatrix*p;
#ifdef GRASS
float s=position.y*.28*sin(uTime*1.7+w.x*.6+w.z*.4);w.x+=s;w.z+=s*.5;
#endif
vW=w.xyz;vN=normalize(mat3(modelMatrix)*n);gl_Position=projectionMatrix*viewMatrix*w;}`;
const OUT=`layout(location=0) out vec4 oC;layout(location=1) out vec4 oI;
varying vec3 vC,vW,vN,vL,vLN;varying vec2 vI;uniform float uObj,uFlag,uHit,uBurn;
`;
// 座機的漆面，和 Godot 版 shaders/unit.gdshader 的 worn_paint 同一份（只有工作台用：mat 的 defines 給 COAT、頂點給 aEdge）
const WORN=`uniform float uCoat;uniform vec4 uCamo;varying vec2 vEdge;
vec3 worn_paint(vec3 c, vec3 at, vec3 ln, vec2 uv, float k, bool black, vec2 edge, out vec2 steel) {
	steel = vec2(0.);
	float big = ns(at * 1.9 + 3.), mid = ns(at * 5.7), fine = ns(at * 15. + 9.);
	float side = 1. - smoothstep(.55, .9, abs(ln.y)), ao = edge.y;
	float gloss = ns(at * 3.1 + 20.);
	if (k > 1.5 && k < 2.5) {       
		c *= .78 + .3 * mid + .14 * fine;
		float bare = smoothstep(.45, .7, edge.x * (.5 + .8 * fine));
		steel = vec2(.45 + .55 * bare, .5 + .5 * gloss);
		return mix(c, vec3(.44, .44, .42) * (.8 + .4 * fine), bare * .7);
	}
	if (k > 5.5 && k < 6.5) return c * (.86 + .28 * step(.5, fract(uv.x * 2.2 + big * .8)));
	if (k < .5) return c * (.88 + .14 * big + .1 * fine);
	if (k > 3.5 && k < 5.5) return c * (.84 + .3 * big);
	c *= .8 + .2 * big + .16 * mid + .1 * fine;
	float run = ns(vec3(uv.x * 9., at.y * .8, 2.)), thin = ns(vec3(uv.x * 23., at.y * 1.7, 5.));
	c *= 1. - side * ((black ? .36 : .24) * smoothstep(.5, .82, run) + .2 * smoothstep(.55, .85, thin));
	c *= 1. + side * .14 * smoothstep(.62, .86, ns(vec3(uv.x * 17., at.y * 1.1, 11.)));
	vec3 mud = black ? vec3(.17, .155, .12) : vec3(.34, .25, .16);
	c = mix(c, mud * (.6 + .5 * mid), smoothstep(.75, .35, ao) * (.35 + .4 * big));            
	c = mix(c, (black ? vec3(.36, .34, .27) : vec3(.58, .5, .36)) * (.8 + .3 * fine), smoothstep(.45, .95, ln.y) * (.1 + .22 * mid));
	if (!black) c = mix(c, mix(c, vec3(.42, .25, .14), .5), smoothstep(.66, .74, ns(at * vec3(4.2, 2.6, 4.2) + 31.)) * smoothstep(.3, .6, fine));     // 鏽斑
	float chip = max(smoothstep(.42, .62, edge.x * (.45 + .5 * fine + .4 * mid)), smoothstep(.8, .84, mid * .6 + fine * .45) * .8);
	steel = vec2(chip, .18 + .3 * gloss + .5 * chip);
	return mix(c, vec3(.47, .465, .43) * (.72 + .5 * fine), chip * .85);
}`;
// kinds: 0 plain 1 armour 2 gunmetal 3 glow 4 grille 5 planks/stone 6 canvas
const FRAG=`precision highp float;precision highp int;precision highp sampler2D;
`+OUT+NOISE+SHADE+`
#ifdef XMOD
uniform float uRed;uniform vec3 uCol;
#endif
#ifdef COAT
`+WORN+`
#endif
void main(){
vec3 n=normalize(vN),a=abs(vLN),c=vC;
#ifdef GHOST
{float l=dot(vC,vec3(.3,.5,.2)),f=1.-abs(dot(n,normalize(cameraPosition-vW)));f=.24+.76*f*f;if(bayer()>f)discard;oC=vec4(mix(vec3(.30,.44,.50),vec3(.62,.80,.84),f)*(.75+.5*l),1.);oI=vec4(0.,0.,.5,1.);return;}
#endif
#ifdef GRASS
oC=vec4(shade(c*(.72+.5*vL.y),normalize(vec3(.1,1.,.1)),vW),1.);oI=vec4(0.);return;
#endif
vec2 uv=a.x>a.y&&a.x>a.z?vL.zy:a.y>a.z?vL.xz:vL.xy;
float k=vI.y,g=ns(vL*2.6+vI.x),g2=ns(vL*9.+3.);
if(k<3.5&&k>2.5){oC=vec4(c*1.15,1.);oI=vec4(vI.x/255.,uObj/255.,uFlag,1.);return;}
#ifdef COAT
{vec2 st=vec2(0.),ed=vec2(vEdge.x*mix(1.,.55,smoothstep(.02,.05,length(fwidth(vW)))),vEdge.y);if(uCoat>2.5)c*=(.93+.14*g)*(1.-(k>6.5?.16:0.)*smoothstep(.56,.85,ns(vec3(uv.x*6.,uv.y*.8,vI.x))));else {if(uCamo.w>0.&&((k>.5&&k<1.5)||k>6.5))c=mix(c,min(c,uCamo.rgb*(.42+.58*vEdge.y)),uCamo.w*smoothstep(.49,.53,ns(vL*vec3(2.6,1.9,2.6)+41.)*.7+ns(vL*7.5+7.)*.3));c=worn_paint(c,vL,vLN,uv,k,uCoat<1.5,ed,st);}      // 3＝第 182 版的黑漆，只有比對舊版時用
vec3 V=normalize(cameraPosition-vW);float sh=shadow(vW+n*.07),d=dot(n,uSun);vec3 b=c;
if(uCoat<1.5||uCoat>2.5){bool was=uCoat>2.5;float L=.27+.13*n.y+.6*max(d,0.)*sh;L+=(bayer()-.5)*.17*uDith;L=floor(L*6.+.5)/6.;c=L<.5?mix(b*(was?vec3(.40,.41,.48):vec3(.34,.34,.37)),b,clamp(L/.5,0.,1.)):mix(b,b*1.5+(was?vec3(.016,.022,.034):vec3(.034,.032,.022)),clamp((L-.5)/.4,0.,1.));}
else c=shade(b,n,vW);
float h=max(dot(n,normalize(uSun+V)),0.),shine=mix(pow(h,9.)*.09,pow(h,26.)*.55,st.x)*st.y*min(max(d,0.)*sh*2.,1.);c+=vec3(1.,.97,.88)*floor(shine*16.+.5)/16.;
if(uHit>0.&&uHit>bayer()*.9)c=mix(c,vec3(1.,.96,.82),.85);
oC=vec4(c,1.);oI=vec4(vI.x/255.,uObj/255.,uFlag,1.);return;}
#endif
c*=.84+.3*g;
if(k>.5&&k<1.5){
 float st=ns(vec3(uv.x*7.,uv.y*.9,vI.x));c*=1.-.28*smoothstep(.55,.85,st);
 c=mix(c,vec3(.42,.25,.14),.5*step(.74,g)*step(.4,g2));
 c=mix(c,c*1.5+.1,step(.8,g2)*.6);
 vec2 q=fract(uv/.92+.5)*.92;float e=min(q.x,q.y);
 if(e<.05)c*=.62;else if(e<.1)c*=1.14;
 vec2 r=fract(uv/.23)*.23;if(e>.1&&e<.2&&length(r-.115)<.052)c*=1.32;
}else if(k>1.5&&k<2.5){c*=.82+.36*step(.5,fract(vL.y*1.5+vL.z*1.5));c+=.12*step(.78,g2);}
else if(k>3.5&&k<4.5){c*=fract((uv.x+uv.y*.0)/.15)<.5?.45:1.2;}
else if(k>4.5&&k<5.5){c*=.8+.4*ns(vec3(uv.x*1.5,uv.y*11.,vI.x));c*=1.-.3*step(.76,g2);}
else if(k>6.5){float st=ns(vec3(uv.x*6.,uv.y*.8,vI.x));c*=1.-.24*smoothstep(.56,.85,st);c*=.96+.07*step(.5,ns(vL*15.));c=mix(c,vec3(.42,.25,.14),.5*step(.77,g)*step(.42,g2));c=mix(c,c*1.4+.07,step(.84,g2)*.5);}
else if(k>5.5){c*=.86+.28*step(.5,fract(uv.x*2.2+g*.8));}
float lum=dot(c,vec3(.3,.5,.2));
if(uBurn>0.){float b=uBurn*(.72+.6*g);c=mix(c,vec3(lum)*vec3(.34,.3,.28)+vec3(.02),clamp(b,0.,.96));}
c=shade(c,n,vW);
#ifdef XMOD
c=mix(c,uCol*(.62+.55*lum),uRed);
#endif
if(uHit>0.&&uHit>bayer()*.9)c=mix(c,vec3(1.,.96,.82),.85);
oC=vec4(c,1.);oI=vec4(vI.x/255.,uObj/255.,uFlag,1.);}`;
const mk=(o)=>new T.ShaderMaterial({glslVersion:T.GLSL3,...o});
let objN=1;export const nextObj=()=>{objN=objN%250+1;return objN};
export function mat(obj=nextObj(),flag=0,defines={}){return mk({vertexShader:VERT,fragmentShader:FRAG,defines,
 uniforms:{...G,uObj:{value:obj},uFlag:{value:flag},uHit:{value:0},uBurn:{value:0}}});}
export const depthMat=mk({vertexShader:`void main(){vec4 p=vec4(position,1.);
#ifdef USE_INSTANCING
p=instanceMatrix*p;
#endif
gl_Position=projectionMatrix*modelViewMatrix*p;}`,fragmentShader:`precision mediump float;out vec4 o;void main(){o=vec4(1.);}`,side:T.DoubleSide});
export const groundMat=mk({vertexShader:VERT,fragmentShader:`precision highp float;precision highp int;precision highp sampler2D;
`+OUT+NOISE+SHADE+`
uniform float uMap,uMir;uniform vec2 uOff;uniform sampler2D uGT;
void main(){vec2 p=vW.xz+uOff;
vec2 q=mat2(.86,.5,-.5,.86)*p;
float a=ns(vec3(q.x*.10,q.y*.22,1.))*.6+ns(vec3(q.x*.33,q.y*.8,4.))*.4;
float s=ns(vec3(q.x*.7,q.y*3.,7.)),t=ns(vec3(q.x*1.1,q.y*5.2,2.));
vec3 c0;if(uMap>3.5){
vec2 P=vec2(p.x*uMir,p.y);vec2 jt=vec2(ns(vec3(P*.5,11.)),ns(vec3(P*.5,17.)))-.5;vec2 uv=(P+jt*1.3-vec2(-500.,-750.))/vec2(1000.,1500.);vec4 gt=texture(uGT,uv);float m=floor(gt.a*255.+.5);vec3 c=gt.rgb;
if(m==3.){float u=P.y-(-665.+7.*sin(P.x*.021+.4));float fo=fract((u*.16+uTime*.18)+(s-.5)*.25);c=mix(c,vec3(.80,.82,.78),step(.86,fo)*smoothstep(-26.,-2.,u)*.8);c=mix(c,c*1.12,step(.8,t)*.6);}
else if(m==4.){float fo=fract(P.y*.08-uTime*.25+(s-.5)*.3);c=mix(c,c*1.18+.03,step(.88,fo)*.6);c=mix(c,c*.9,step(.75,t)*.5);}
else{c*=.88+.2*a;c=mix(c,c*.87,step(.72,t));
 if(m==1.){float fur=step(.5,fract((fract(sin(dot(floor(P/40.),vec2(12.9,78.2)))*437.5)>.5?P.x:P.y)*.85+(s-.5)*.15));c*=.92+.12*fur;}
 else if(m==5.){c*=.9+.25*s;}
 else if(m==6.){c*=.75+.4*step(.5,fract(P.x*1.25+P.y*1.25));}
 else if(m==7.){c*=.94+.1*step(.5,ns(vec3(P*.4,2.)));c=mix(c,c*.8,step(.85,ns(vec3(P*1.3,6.)))*.6);}
 else if(m==8.){c*=.8+.25*s;}
 else if(m==11.){c=mix(c,vec3(.30,.36,.22),step(.6,s)*.5);}
 else{c=mix(c,c*.82,step(.83,ns(vec3(P*2.6,9.)))*.5);c=mix(c,vec3(.58,.57,.38),step(.78,s)*.35);}}
c0=c;}else{
float um=uMap;if(um>2.5){if(p.y<-265.){p=vec2(p.x-220.,p.y+470.);um=2.;}else um=1.;}
if(um>1.5){
float u=p.y-(-110.+6.*sin(p.x*.02+.4));float k=0.;for(int i=0;i<3;i++){float d=i==0?-120.:i==1?0.:110.;k=max(k,smoothstep(20.,8.,abs(p.x-d)));}
vec3 c;if(u<0.){float dp=clamp(-u/40.,0.,1.);c=mix(vec3(.40,.53,.52),vec3(.22,.34,.42),dp);float fo=fract((u*.16+uTime*.18)+(s-.5)*.25);c=mix(c,vec3(.80,.82,.78),step(.86,fo)*smoothstep(-26.,-2.,u));c=mix(c,vec3(.84,.86,.80),smoothstep(-1.6,-.2,u));c=mix(c,c*1.12,step(.8,t)*.6);}
else{c=mix(vec3(.55,.50,.38),vec3(.70,.64,.47),smoothstep(2.,9.,u));c=mix(c,c*.9,step(.7,t));
float sh=smoothstep(42.,48.,u)*(1.-smoothstep(58.,66.,u));c=mix(c,mix(vec3(.50,.49,.46),vec3(.62,.60,.56),step(.55,ns(vec3(p*1.7,5.)))),sh);
float gr=smoothstep(-56.,-46.,p.y);vec3 g=mix(vec3(.47,.53,.32),vec3(.41,.48,.29),step(.55,a));g=mix(g,vec3(.58,.57,.38),step(.7,s)*.5);c=mix(c,g,gr);
float tr=1e3;for(int i=0;i<3;i++){float d=i==0?-120.:i==1?0.:110.;tr=min(tr,abs(p.x-d-3.*sin(p.y*.05)));}c=mix(c,vec3(.47,.39,.29)*(.9+.3*s),smoothstep(2.6,1.4,tr+(s-.5)*.8)*step(-70.,p.y)*.85);}
c0=c;}else if(um>.5){
float lx=-30.+14.*sin(p.y*.018),lz=18.+10.*sin(p.x*.021+1.),rz=118.+9.*sin(p.x*.017+.5);
vec2 cid=floor(vec2(p.x+4.*sin(p.y*.045),p.y+4.*sin(p.x*.05))/40.);float hs=fract(sin(dot(cid,vec2(12.9898,78.233)))*43758.5453);
vec3 c=mix(vec3(.45,.54,.31),vec3(.39,.49,.28),step(.55,a));
if(hs<.32){float fur=step(.5,fract((hs>.16?p.x:p.y)*.85+ (s-.5)*.15));c=hs<.1?mix(vec3(.74,.66,.40),vec3(.67,.59,.35),fur):mix(vec3(.58,.50,.34),vec3(.50,.43,.30),fur);}
else if(hs<.5)c=mix(vec3(.52,.60,.34),vec3(.58,.63,.37),step(.5,s));
c=mix(c,c*.87,step(.72,t));c=mix(c,c*.82,step(.83,ns(vec3(p*2.6,9.)))*.5);
float ld=min(abs(p.x-lx),abs(p.y-lz));float m=smoothstep(2.4,1.3,ld+(s-.5)*.9);vec3 mud=vec3(.47,.39,.29);c=mix(c,mud*(.9+.3*s),m*.85);
float rut=min(abs(abs(p.x-lx)-.7),abs(abs(p.y-lz)-.7));c=mix(c,mud*.72,m*smoothstep(.2,.08,rut)*.7);
float dr=abs(p.y-rz);c=mix(c,vec3(.33,.39,.28)*(.9+.2*s),smoothstep(7.5,4.,dr));c=mix(c,vec3(.34,.44,.48)+.06*step(.78,s),smoothstep(3.9,2.7,dr+(s-.5)*.7));
c0=c;}else{vec3 och=vec3(.68,.59,.42),lit=vec3(.76,.68,.50),grs=vec3(.50,.54,.35),dg=vec3(.39,.45,.30),mud=vec3(.50,.40,.30);
vec3 c=mix(och,lit,smoothstep(.5,.75,s));
float gr=smoothstep(.44,.6,a+(s-.5)*.22);c=mix(c,mix(grs,dg,step(.6,t)),gr*.9);
c=mix(c,c*.86,step(.7,t)*(1.-gr));
float road=p.x*.45+p.y*.12-5.+3.*sin(p.y*.07);float rd=abs(road);
float m=smoothstep(2.1,1.2,rd+(s-.5)*1.3);c=mix(c,mud*(.9+.35*s),m*.8);
float rut=min(abs(rd-.62),1.);c=mix(c,mud*.72,m*smoothstep(.2,.08,rut)*.8);
if(m>.5&&rut<.12&&t>.55)c=mix(c,vec3(.50,.55,.60),.6);
c=mix(c,c*.8,step(.83,ns(vec3(p*2.6,9.)))*.6);
float wd=length(p-vec2(-66.,58.))/36.+.14*sin(p.x*.13)*cos(p.y*.11);float w=smoothstep(1.,.72,wd);
vec3 bog=mix(vec3(.36,.31,.23),vec3(.30,.33,.24),smoothstep(.4,.7,a));bog=mix(bog,bog*.8,step(.7,t));
c=mix(c,bog*(.9+.2*s),w);if(w>.6&&ns(vec3(p*.35,3.))>.6)c=mix(c,vec3(.40,.46,.48)+.06*step(.8,s),.85);
float hd=length(vec2((p.x-68.)*.8,p.y+62.))/34.+.1*sin(p.x*.09+p.y*.07);float hh=smoothstep(1.05,.35,hd);
c=mix(c,mix(vec3(.66,.60,.47),vec3(.58,.55,.48),step(.6,t)),hh*smoothstep(.3,.7,a+.3)*.7);
c0=c;}}
vec3 c=c0;
{float st=1.-normalize(vN).y;float bd=fract(vW.y*1.3+ns(vec3(p*.4,3.))*.8);vec3 rk=mix(vec3(.55,.49,.41),vec3(.44,.39,.34),step(.62,bd))*(.88+.24*s);c=mix(c,rk,smoothstep(.32,.5,st));}
c=shade(c*.97,normalize(vN),vW);oC=vec4(c,1.);oI=vec4(0.,0.,0.,1.);}`,uniforms:{...G}});

/* ---- geometry builder ---- */
const V=new T.Vector3(),M=new T.Matrix4(),Q=new T.Quaternion(),Eu=new T.Euler();
export class B{
 constructor(){this.p=[];this.c=[];this.i=[];this.n=0;this.seed=(B.s=(B.s||0)+53)%256}
 add(g,col,x,y,z,o={}){g=g.index?g.toNonIndexed():g;M.compose(V.set(x,y,z),Q.setFromEuler(Eu.set(o.rx||0,o.ry||0,o.rz||0,o.ord||'YXZ')),new T.Vector3(1,1,1));
  g.applyMatrix4(M);if(this.base)g.applyMatrix4(this.base);const a=g.attributes.position.array,c=hex(col);const id=o.id??(this.seed+=61)%256;
  for(let i=0;i<a.length;i+=3){this.p.push(a[i],a[i+1],a[i+2]);this.c.push(...c);this.i.push(id,o.k??1)}return this}
 box(w,h,d,x,y,z,col,o={}){const g=new T.BoxGeometry(w,h,d);if(o.tx||o.tz||o.sz||o.sx){const a=g.attributes.position;for(let i=0;i<a.count;i++)if(a.getY(i)>0){a.setX(i,a.getX(i)*(o.tx??1)+(o.sx||0));a.setZ(i,a.getZ(i)*(o.tz??1)+(o.sz||0))}}return this.add(g,col,x,y,z,o)}
 cyl(r1,r2,h,x,y,z,col,o={}){const g=new T.CylinderGeometry(r1,r2,h,o.seg||10);if(o.ax=='z')g.rotateX(Math.PI/2);if(o.ax=='x')g.rotateZ(Math.PI/2);return this.add(g,col,x,y,z,{k:2,...o})}
 sph(r,x,y,z,col,o={}){const g=new T.SphereGeometry(r,9,6);g.scale(o.ex||1,o.ey||1,o.ez||1);return this.add(g,col,x,y,z,o)}
 rod(x1,y1,z1,x2,y2,z2,r,col,o={}){const a=new T.Vector3(x1,y1,z1),b=new T.Vector3(x2,y2,z2),l=a.distanceTo(b);const g=new T.CylinderGeometry(r,r,l,o.seg||5);
  g.applyQuaternion(new T.Quaternion().setFromUnitVectors(new T.Vector3(0,1,0),b.clone().sub(a).normalize()));a.add(b).multiplyScalar(.5);return this.add(g,col,a.x,a.y,a.z,{k:2,...o})}
 geo(){const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(this.p,3));g.setAttribute('aCol',new T.Float32BufferAttribute(this.c,3));g.setAttribute('aInf',new T.Float32BufferAttribute(this.i,2));g.computeVertexNormals();g.computeBoundingSphere();g.computeBoundingBox();return g}
 mesh(m){const r=new T.Mesh(this.geo(),m);r.layers.enable(1);return r}
}

/* ---- particles ---- */
const PV=`attribute vec4 iPos,iCol,iMis;attribute vec3 iVel;varying vec2 vU;varying vec4 vC,vM;varying vec3 vW;
void main(){vU=position.xy*2.;vC=iCol;vM=iMis;
#ifdef FLAT
float c=cos(iMis.x),s=sin(iMis.x);vec2 q=vec2(position.x*iPos.w,position.y*iPos.w*iMis.w);vec3 w=iPos.xyz+vec3(c*q.x+s*q.y,0.,-s*q.x+c*q.y);vW=w;gl_Position=projectionMatrix*viewMatrix*vec4(w,1.);
#else
vec4 v=viewMatrix*vec4(iPos.xyz,1.);vec2 q=position.xy*iPos.w;
if(iMis.y>1.5&&iMis.y<2.5){vec3 d3=(viewMatrix*vec4(iVel,0.)).xyz;d3/=length(d3)+1e-5;vec2 d=d3.xy;float l=length(d)+1e-4;d/=l;q=d*position.y*iMis.w*iPos.w*max(l,.06)+vec2(-d.y,d.x)*position.x*iPos.w;}
else{float c=cos(iMis.x),s=sin(iMis.x);q=vec2(c*q.x-s*q.y,s*q.x+c*q.y);}
v.xy+=q;vW=iPos.xyz;gl_Position=projectionMatrix*v;
#endif
}`;
const PF=`precision highp float;precision highp int;precision highp sampler2D;
layout(location=0) out vec4 oC;layout(location=1) out vec4 oI;varying vec2 vU;varying vec4 vC,vM;varying vec3 vW;
`+NOISE+SHADE+`
void main(){float d=length(vU),al=vC.a;vec3 c=vC.rgb;
#ifdef FLAT
if(vM.y<.5){if(abs(vU.x)>.8||abs(vU.y)>.9)discard;}
else{float g=ns(vec3(vU*3.2,vM.z));float an=atan(vU.y,vU.x);float ray=ns(vec3(cos(an)*5.,sin(an)*5.,vM.z));d+=(g-.5)*.4+ray*.35;if(d>1.)discard;al*=smoothstep(1.,.35,d);}
if(al<mix(.5,bayer(),uDith))discard;oC=vec4(shade(c,vec3(0.,1.,0.),vW),1.);oI=vec4(0.);
#else
if(vM.y<.5){d+=(ns(vec3(vU*2.1,vM.z))-.5)*.75;if(d>.95)discard;if(al<mix(.5,bayer(),uDith))discard;
 float l=vU.y*.5+vU.x*.35+(ns(vec3(vU*3.,vM.z+5.))-.5)*.8;c*=l>.28?1.35:l<-.22?.68:1.;}
else if(vM.y<1.5){float an=atan(vU.y,vU.x);float s=.45+.55*pow(abs(cos(an*3.+vM.z)),3.)+(ns(vec3(vU*4.,vM.z))-.5)*.5;if(d>s)discard;c=d<s*.45?vec3(1.,.98,.85):d<s*.75?vec3(1.,.82,.36):c;if(al<mix(.5,bayer(),uDith))discard;}
else if(vM.y<2.5){float w=mix(.25,1.,clamp(vU.y*.5+.5,0.,1.));if(abs(vU.x)>w)discard;c=abs(vU.x)<.5*w&&vU.y>-.3?vec3(1.,.96,.74):c;if(al<mix(.5,bayer(),uDith))discard;}
else{d+=(ns(vec3(vU*2.6,vM.z))-.5)*.5;if(d>.95)discard;c=d<.35?vec3(1.,.93,.6):d<.62?vec3(.98,.66,.22):vec3(.78,.3,.12);if(al<mix(.5,bayer(),uDith))discard;}
oC=vec4(c,1.);oI=vec4(0.,0.,.5,1.);
#endif
}`;
export class Parts{
 constructor(n,flat){this.n=n;this.flat=flat;this.l=[];this.w=0;const g=new T.InstancedBufferGeometry(),q=new T.PlaneGeometry(1,1);g.index=q.index;g.setAttribute('position',q.attributes.position);
  this.a={};for(const[k,s]of[['iPos',4],['iCol',4],['iMis',4],['iVel',3]]){const a=new T.InstancedBufferAttribute(new Float32Array(n*s),s);a.setUsage(T.DynamicDrawUsage);g.setAttribute(k,a);this.a[k]=a}
  this.mesh=new T.Mesh(g,mk({vertexShader:PV,fragmentShader:PF,defines:flat?{FLAT:1}:{},uniforms:{...G},side:T.DoubleSide,depthWrite:!flat,polygonOffset:!!flat,polygonOffsetFactor:-2,polygonOffsetUnits:-4}));
  this.mesh.frustumCulled=false;g.instanceCount=0;this.mesh.renderOrder=flat?1:5;this.mesh.raycast=()=>{}}
 put(i,o){const a=this.a;a.iPos.setXYZW(i,o.x,o.y,o.z,o.s);a.iCol.setXYZW(i,o.c[0],o.c[1],o.c[2],o.a);a.iMis.setXYZW(i,o.r||0,o.k||0,o.sd||0,o.st||1);a.iVel.setXYZ(i,o.vx||0,o.vy||0,o.vz||0)}
 dirty(){for(const k in this.a)this.a[k].needsUpdate=true}
 decal(o){const i=this.w++%this.n;this.put(i,o);this.mesh.geometry.instanceCount=Math.min(this.w,this.n);this.dirty()}
 add(o){if(this.l.length>=this.n)this.l.shift();o.t=0;o.sd=Math.random()*50;o.r=o.r??Math.random()*6;o.s0=o.s;o.a0=o.a??1;this.l.push(o)}
 step(dt){const L=this.l;let j=0;for(const o of L){o.t+=dt;if(o.dl){if(o.t<o.dl){o.a=0;L[j++]=o;continue}o.t-=o.dl;o.dl=0}if(o.t>=o.life)continue;const u=o.t/o.life;o.vy+=(o.g||0)*dt;const f=Math.exp(-(o.dr||0)*dt);o.vx*=f;o.vy*=f;o.vz*=f;o.x+=o.vx*dt;o.y+=o.vy*dt;o.z+=o.vz*dt;
   if(o.g<0){const h=height(o.x,o.z);if(o.y<h){o.y=h+.02;o.vy*=-.35;o.vx*=.6;o.vz*=.6}}
   o.s=o.s0*(1+(o.gr||0)*u);o.a=o.a0*(o.fade===0?1:1-u*u);L[j++]=o}
  L.length=j;for(let i=0;i<j;i++)this.put(i,L[i]);this.mesh.geometry.instanceCount=j;this.dirty()}
}

/* ---- renderer ---- */
export class Pipe{
 constructor(cv){const r=this.r=new T.WebGLRenderer({canvas:cv,antialias:false,powerPreference:'high-performance',preserveDrawingBuffer:false});r.autoClear=true;r.setPixelRatio(1);
  this.sh=new T.WebGLRenderTarget(1024,1024,{depthTexture:new T.DepthTexture(1024,1024,T.UnsignedIntType),minFilter:T.NearestFilter,magFilter:T.NearestFilter});G.uSh.value=this.sh.depthTexture;
  this.lc=new T.OrthographicCamera(-24,24,24,-24,1,110);this.lc.layers.set(1);
  this.q=new T.Mesh(new T.PlaneGeometry(2,2),mk({depthTest:false,depthWrite:false,uniforms:{tC:{value:null},tI:{value:null},tD:{value:null},uO:{value:new T.Vector2()},uBg:{value:0},uA:{value:1},uN:{value:1},uF:{value:200},uLine:{value:1},uQ:{value:1},uDith:G.uDith,uPx:{value:1}},
  vertexShader:`void main(){gl_Position=vec4(position.xy,0.,1.);}`,
  fragmentShader:`precision highp float;precision highp int;precision highp sampler2D;out vec4 o;uniform sampler2D tC,tI,tD;uniform float uN,uF,uLine,uQ,uDith,uBg,uA;uniform vec2 uO;
`+NOISE+`
float Z(ivec2 p){float d=texelFetch(tD,p,0).r;return uN*uF/(uF-d*(uF-uN));}
void main(){ivec2 p=ivec2(gl_FragCoord.xy-uO),R=textureSize(tC,0);vec3 c=texelFetch(tC,p,0).rgb;vec4 i=texelFetch(tI,p,0);
bool pt=i.b>.4&&i.b<.6;
if(uLine>.5&&!pt){float z=Z(p);float dk=0.,in1=0.,hi=0.;bool red=false;
 ivec2 D[4]=ivec2[4](ivec2(0,1),ivec2(1,0),ivec2(0,-1),ivec2(-1,0));
 for(int k=0;k<4;k++){ivec2 q=clamp(p+D[k],ivec2(0),R-1);vec4 j=texelFetch(tI,q,0);if(j.b>.4&&j.b<.6)continue;float y=Z(q);
  if(abs(j.g-i.g)>.001){if(y<z){dk=1.;if(j.b>.9&&i.b<.9)red=true;}else if(k==0)hi=1.;}
  else if(i.g>.001){if(abs(j.r-i.r)>.001){if(z-y>.22)in1=max(in1,.8);else if(k==2||k==1)in1=max(in1,.42);else if(k==0)hi=max(hi,.8);}
   else if(z-y>.5)in1=max(in1,.7);}}
 if(dk>0.)c=red?vec3(.86,.12,.10):mix(c*.2,vec3(.15,.115,.09),.75);
 else if(in1>0.)c=mix(c,c*vec3(.34,.30,.32),in1);else if(hi>0.)c=c*(1.+.22*hi)+.03*hi;}
{float dr=texelFetch(tD,p,0).r;vec3 hz=vec3(.80,.56,.38);float y=float(p.y)/float(R.y);
 if(uBg>1.5){if(dr>=.99999&&!pt)discard;}
 else if(uBg>.5){if(dr>=.99999&&!pt){vec2 gq=mod(gl_FragCoord.xy-uO,8.);c=mix(vec3(.10,.12,.13),vec3(.13,.16,.17),y);if(gq.x<1.||gq.y<1.)c+=.035;}}
 else if(dr>=.99999){c=mix(vec3(.93,.62,.36),vec3(.42,.33,.40),smoothstep(.35,1.,y));c=mix(c,vec3(.98,.78,.48),smoothstep(.3,0.,y)*.6);}
 else{float f=smoothstep(uF*.55,uF*.97,Z(p));c=mix(c,hz,floor(f*5.+mix(.5,bayer(),uDith)*.999)/5.);}}
if(uQ>.5){float l=dot(c,vec3(.3,.59,.11));c=mix(vec3(l),c,1.0);c=floor(clamp(c,0.,1.)*20.+.5+(bayer()-.5)*.5*uDith)/20.;}
o=vec4(clamp(c,0.,1.),uBg>1.5?uA:1.);}`}));this.q.frustumCulled=false;this.qs=new T.Scene();this.qs.add(this.q);this.qc=new T.Camera()}
 size(w,h){if(this.rt){this.rt.depthTexture.dispose();this.rt.dispose()}this.rt=new T.WebGLRenderTarget(w,h,{count:2,minFilter:T.NearestFilter,magFilter:T.NearestFilter,depthTexture:new T.DepthTexture(w,h,T.UnsignedIntType)});
  this.r.setSize(w,h,false);const u=this.q.material.uniforms;u.tC.value=this.rt.textures[0];u.tI.value=this.rt.textures[1];u.tD.value=this.rt.depthTexture}
 draw(s,cam,c){const l=this.lc;l.position.copy(c).addScaledVector(SUN,50);l.up.set(0,1,0);l.lookAt(c);l.updateMatrixWorld();
  const iv=l.quaternion.clone().invert(),p=l.position.clone().applyQuaternion(iv),t=48/1024;p.x=Math.round(p.x/t)*t;p.y=Math.round(p.y/t)*t;l.position.copy(p.applyQuaternion(l.quaternion));l.updateMatrixWorld();
  G.uShM.value.multiplyMatrices(l.projectionMatrix,l.matrixWorldInverse);
  const r=this.r;s.overrideMaterial=depthMat;r.setRenderTarget(this.sh);r.render(s,l);s.overrideMaterial=null;
  const u=this.q.material.uniforms;u.uN.value=cam.near;u.uF.value=cam.far;r.setRenderTarget(this.rt);r.render(s,cam);r.setRenderTarget(null);r.render(this.qs,this.qc)}
 // small second view drawn into a corner of the same canvas (x,y from the bottom-left, in canvas pixels); reuses the main frame's shadow map
 inset(s,cam,x,y,w,h,re,bg,slot=''){const r=this.r,K='rt2'+slot;if(!this[K]||this[K].width!=w||this[K].height!=h){if(this[K]){this[K].depthTexture.dispose();this[K].dispose()}this[K]=new T.WebGLRenderTarget(w,h,{count:2,minFilter:T.NearestFilter,magFilter:T.NearestFilter,depthTexture:new T.DepthTexture(w,h,T.UnsignedIntType)})}const rt2=this[K];
  if(!this.q2){const m=this.q.material.clone(),u0=this.q.material.uniforms;m.uniforms.uDith=u0.uDith;m.transparent=true;this.q2=new T.Mesh(this.q.geometry,m);this.q2.frustumCulled=false;this.qs2=new T.Scene();this.qs2.add(this.q2)}
  const u=this.q2.material.uniforms,u0=this.q.material.uniforms;u.tC.value=rt2.textures[0];u.tI.value=rt2.textures[1];u.tD.value=rt2.depthTexture;u.uN.value=cam.near;u.uF.value=cam.far;u.uO.value.set(x,y);u.uBg.value=bg===2?2:bg?1:0;u.uA.value=this.insA??.65;u.uLine.value=u0.uLine.value;u.uQ.value=u0.uQ.value;if(u.uPx)u.uPx.value=u0.uPx.value;
  if(!re){r.setRenderTarget(rt2);r.render(s,cam)}r.setRenderTarget(null);const sz=r.getSize(new T.Vector2());r.autoClear=false;r.setViewport(x,y,w,h);r.setScissor(x,y,w,h);r.setScissorTest(true);r.render(this.qs2,this.qc);r.setScissorTest(false);r.setViewport(0,0,sz.x,sz.y);r.autoClear=true}
}
