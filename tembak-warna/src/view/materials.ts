import * as THREE from 'three';
import { PIG_HEX, type Pig } from '../sim/colors.ts';

export const pigColor = (p: Pig): THREE.Color => new THREE.Color(PIG_HEX[p]);

/** Uniforms shared by every world and character material. */
export const shared = {
  uTime: { value: 0 },
  uPattern: { value: 0 },
  uPaintGlow: { value: 0 },
  uPal: { value: [0, 1, 2, 3, 4, 5, 6, 7].map(i => (i === 0 ? new THREE.Color('#8b8e94') : i === 7 ? new THREE.Color('#5a4a3f') : pigColor(i as Pig))) },
};

export interface AreaUniforms { uMask: { value: THREE.Texture | null }; uWave: { value: THREE.Vector3 } }

const PIG_GLSL = `
  uniform vec3 uPal[8];
  vec3 pigMix(vec3 p){
    vec3 a=mix(mix(uPal[0],uPal[1],p.r),mix(uPal[2],uPal[3],p.r),p.g);
    vec3 b=mix(mix(uPal[4],uPal[5],p.r),mix(uPal[6],uPal[7],p.r),p.g);
    return mix(a,b,p.b);
  }
  float shapeSdf(vec2 q,float k){
    if(k<.5){ q.y+=.06; q.x=abs(q.x); return max(q.x*.866+q.y*.5,-q.y)-.17; }
    if(k<1.5) return length(q)-.27;
    q=abs(q); return max(q.x,q.y)-.235;
  }`;

/** Static world: grey until its area is restored, with the paint mask laid on top. */
export function worldMaterial(area: AreaUniforms, low: boolean): THREE.Material {
  const base = { vertexColors: true, side: THREE.FrontSide } as const;
  const m = low ? new THREE.MeshLambertMaterial(base) : new THREE.MeshStandardMaterial({ ...base, roughness: 0.88, metalness: 0 });
  m.onBeforeCompile = s => {
    Object.assign(s.uniforms, shared, area);
    s.vertexShader = s.vertexShader
      .replace('#include <common>', `#include <common>
        attribute vec2 aMask; attribute float aFx; varying vec2 vMask; varying float vFx; varying vec3 vWp; varying vec3 vWn;`)
      .replace('#include <begin_vertex>', `#include <begin_vertex>
        vMask=aMask; vFx=aFx; vWp=position; vWn=normal;`);
    s.fragmentShader = s.fragmentShader
      .replace('#include <common>', `#include <common>
        varying vec2 vMask; varying float vFx; varying vec3 vWp; varying vec3 vWn;
        uniform sampler2D uMask; uniform vec3 uWave; uniform float uTime, uPattern, uPaintGlow;
        ${PIG_GLSL}
        float h21(vec2 p){ p=fract(p*vec2(123.34,456.21)); p+=dot(p,p+45.32); return fract(p.x*p.y); }
        float gridLine(vec2 g,float w){ vec2 f=abs(fract(g)-.5); vec2 a=fwidth(g); vec2 l=smoothstep(.5-w-a,vec2(.5-w*.3),f); return max(l.x,l.y)*clamp(1.6-max(a.x,a.y)*4.,0.,1.); }
        float gPaint=0.; float gWave=0.; vec3 gNat=vec3(0.); vec3 gPc=vec3(0.);`)
      .replace('#include <color_fragment>', `#include <color_fragment>
        {
          vec3 nat=diffuseColor.rgb;
          vec2 uvw = abs(vWn.y)>.5 ? vWp.xz : (abs(vWn.x)>.5 ? vWp.zy : vWp.xy);
          if(vFx>1.5&&vFx<2.5){ vec2 g=uvw/vec2(1.,.5); g.x+=.5*mod(floor(g.y),2.); nat*=(.93+.13*h21(floor(g)))*(1.-.2*gridLine(g,.035)); }
          else if(vFx>2.5&&vFx<3.5){ vec2 g=uvw/vec2(.62,.24); g.x+=.5*mod(floor(g.y),2.); nat*=(.95+.09*h21(floor(g)))*(1.-.16*gridLine(g,.05)); }
          else if(vFx>3.5&&vFx<4.5){ vec2 g=uvw/2.; nat*=(.95+.08*h21(floor(g)))*(1.-.3*gridLine(g,.018)); vec2 r=abs(fract(uvw/2.)-.5); nat*=1.-.22*(1.-smoothstep(.02,.035,length(r-vec2(.42)))); }
          else if(vFx>4.5&&vFx<5.5){ vec2 g=vec2(uvw.x*.25,uvw.y/.3); g.x+=.37*h21(vec2(floor(g.y),3.)); nat*=(.9+.17*h21(floor(g)))*(1.-.3*gridLine(g,.05)); }
          if(abs(vWn.y)<.5) nat*=.8+.2*smoothstep(0.,1.6,vWp.y);
          float lum=dot(nat,vec3(.26,.62,.12));
          vec3 grey=mix(vec3(.085),vec3(.62),pow(clamp(lum,0.,1.),.62))*vec3(.97,.99,1.04);
          float wd=distance(vWp.xz,uWave.xy)+vWp.y*.35+sin(vWp.x*.9+uTime)*.35+sin(vWp.z*1.1)*.35;
          gWave=1.-smoothstep(uWave.z-1.6,uWave.z,wd);
          float rim=smoothstep(uWave.z-3.4,uWave.z-1.2,wd)*gWave*step(.1,uWave.z)*step(uWave.z,118.);
          vec3 c=mix(grey,nat,gWave)+rim*.45;
          gNat=nat;
          if(vMask.x>=0.){
            vec4 m=texture2D(uMask,vMask);
            float aa=max(fwidth(m.a),.06);
            gPaint=smoothstep(.5-aa,.5+aa,m.a);
            vec3 pc=pigMix(m.rgb);
            pc*=mix(.78,1.,smoothstep(.5,.92,m.a));
            if(uPattern>.5&&gPaint>.01){
              vec2 g=uvw/.72; vec2 id=floor(g); vec2 q=fract(g)-.5; float ck=mod(id.x+id.y,2.);
              float a0=step(.5,m.r), a1=step(.5,m.g), a2=step(.5,m.b);
              float first=a0>.5?0.:(a1>.5?1.:2.), second=a2>.5?2.:(a1>.5?1.:0.);
              float d=shapeSdf(q,ck<.5?first:second); float aw=fwidth(uvw.x)+fwidth(uvw.y);
              pc=mix(pc,pc*.42,(1.-smoothstep(-aw,aw,d))*.8*clamp(1.5-aw*5.,0.,1.));
            }
            gPc=pc;
            c=mix(c,pc,gPaint);
          }
          diffuseColor.rgb=c;
        }`)
      .replace('#include <emissivemap_fragment>', `#include <emissivemap_fragment>
        totalEmissiveRadiance+=gPc*gPaint*uPaintGlow;
        if(vFx>.5&&vFx<1.5) totalEmissiveRadiance+=gNat*gWave*(1.-gPaint)*(.72+.1*sin(uTime*2.+vWp.x*3.+vWp.z*2.));`);
    if (!low) {
      s.fragmentShader = s.fragmentShader
        .replace('#include <roughnessmap_fragment>', `#include <roughnessmap_fragment>
          roughnessFactor=mix(roughnessFactor,.2,gPaint);`)
        .replace('#include <normal_fragment_maps>', `#include <normal_fragment_maps>
          if(vMask.x>=0.&&gPaint>.001){
            // raised, rounded paint edges
            float e=1.4/1024.;
            float gx=texture2D(uMask,vMask+vec2(e,0.)).a-texture2D(uMask,vMask-vec2(e,0.)).a;
            float gy=texture2D(uMask,vMask+vec2(0.,e)).a-texture2D(uMask,vMask-vec2(0.,e)).a;
            vec3 U=abs(vWn.x)>.5?vec3(0.,0.,1.):vec3(1.,0.,0.); vec3 V=abs(vWn.y)>.5?vec3(0.,0.,1.):vec3(0.,1.,0.);
            float rip=sin(vWp.x*2.3+vWp.z*1.7)*sin(vWp.z*2.9-vWp.x*1.1+vWp.y*2.)*.035;
            normal=normalize(normal-(viewMatrix*vec4(U*(gx*.75+rip)+V*(gy*.75-rip),0.)).xyz);
          }`);
    }
  };
  m.customProgramCacheKey = () => `dunia-${low}`;
  return m;
}

/** Block-toy texture: every face is a grid of pixels that differ slightly in brightness. */
const PIXEL_GLSL = `
  float pixelShade(vec3 p){
    vec3 c=floor(p/.0725+.5);
    float h=fract(sin(dot(c,vec3(12.99,78.23,37.72)))*43758.55);
    return .9+.14*floor(h*4.)/3.;
  }`;
/** The same texture for a plain material (the player). */
export function pixelSkin<T extends THREE.Material>(m: T): T {
  m.onBeforeCompile = s => {
    s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nvarying vec3 vOp;').replace('#include <begin_vertex>', '#include <begin_vertex>\nvOp=position-normal*.01;');
    s.fragmentShader = s.fragmentShader.replace('#include <common>', `#include <common>\nvarying vec3 vOp;${PIXEL_GLSL}`).replace('#include <color_fragment>', '#include <color_fragment>\ndiffuseColor.rgb*=pixelShade(vOp);');
  };
  m.customProgramCacheKey = () => 'piksel';
  return m;
}

export interface FillUniforms { uFill: { value: number }; uPig: { value: THREE.Color }; uTop: { value: number }; uBottom: { value: number }; uRage: { value: number }; uFlash: { value: number } }
export const fillUniforms = (bottom: number, top: number): FillUniforms => ({ uFill: { value: 0 }, uPig: { value: new THREE.Color() }, uTop: { value: top }, uBottom: { value: bottom }, uRage: { value: 0 }, uFlash: { value: 0 } });

/** Grey creatures that visibly fill up with paint from the feet to the head. */
export function creatureMaterial(u: FillUniforms, low: boolean): THREE.Material {
  const m = low ? new THREE.MeshLambertMaterial({ vertexColors: true }) : new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.75 });
  m.onBeforeCompile = s => {
    Object.assign(s.uniforms, shared, u);
    s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nvarying vec3 vWp,vOp;')
      .replace('#include <begin_vertex>', '#include <begin_vertex>\nvWp=(modelMatrix*vec4(position,1.)).xyz; vOp=position-normal*.01;');
    s.fragmentShader = s.fragmentShader.replace('#include <common>', `#include <common>\nvarying vec3 vWp,vOp;${PIXEL_GLSL}\n` + 'uniform float uTime,uFill,uTop,uBottom,uRage,uFlash; uniform vec3 uPig; float gF=0.;')
      .replace('#include <color_fragment>', `#include <color_fragment>
        vec3 cell=floor(vOp*8.+.5); // the paint line climbs in little steps, like the blocks themselves
        float lvl=mix(uBottom,uTop,uFill)+floor((sin(cell.x*.9+uTime*3.)+sin(cell.z*1.1-uTime*2.4))*1.5+.5)*.045;
        gF=uFill>.001?1.-smoothstep(lvl-.012,lvl+.012,vWp.y):0.;
        float keep=step(.86,max(diffuseColor.r,max(diffuseColor.g,diffuseColor.b)))+step(max(diffuseColor.r,max(diffuseColor.g,diffuseColor.b)),.012);
        diffuseColor.rgb=mix(diffuseColor.rgb,uPig,gF*(1.-clamp(keep,0.,1.)));
        diffuseColor.rgb*=pixelShade(vOp);
        diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.045),uRage*(.55+.2*sin(vWp.y*9.-uTime*14.)));`)
      .replace('#include <emissivemap_fragment>', '#include <emissivemap_fragment>\ntotalEmissiveRadiance+=uPig*gF*.12+vec3(uFlash*.55);');
  };
  m.customProgramCacheKey = () => `makhluk-${low}`;
  return m;
}
