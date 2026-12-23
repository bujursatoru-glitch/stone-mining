const __vite__mapDeps=(i,m=__vite__mapDeps,d=(m.f||(m.f=["./taman-BpUBAINp.js","./theme-BDVyasfU.js","./pasar-rLT2dPU2.js","./pabrik-DQj2BhvV.js"])))=>i.map(i=>d[i]);
var e=Object.defineProperty,t=(t,n)=>{let r=Object.setPrototypeOf({},null);for(var i in t)e(r,i,{get:t[i],enumerable:!0});return n&1||e(r,Symbol.toStringTag,{value:`Module`}),n&2?r:Object.preventExtensions(r)};(function(){let e=document.createElement(`link`).relList;if(e&&e.supports&&e.supports(`modulepreload`))return;for(let e of document.querySelectorAll(`link[rel="modulepreload"]`))t(e);new MutationObserver(e=>{for(let n of e)if(n.type===`childList`)for(let e of n.addedNodes)e.tagName===`LINK`&&e.rel===`modulepreload`&&t(e)}).observe(document,{childList:!0,subtree:!0});function t(e){var t;if(e.ep)return;e.ep=!0;let n=(t={},e.integrity&&(t.integrity=e.integrity),e.referrerPolicy&&(t.referrerPolicy=e.referrerPolicy),t.credentials=e.crossOrigin===`use-credentials`?`include`:e.crossOrigin===`anonymous`?`omit`:`same-origin`,t);fetch(e.href,n)}})();var n={1:{bpm:106,root:48,scale:[0,2,4,7,9],prog:[0,3,1,4],seed:5,kick:`x...x...x...x.o.`,snare:`....x.......x...`,hat:`o.x.o.x.o.x.o.xo`,tone:`kayu`},2:{bpm:114,root:45,scale:[0,1,3,7,8],prog:[0,0,3,2],seed:11,kick:`x..x..x.x..x..x.`,snare:`..o.x..o..o.x.oo`,hat:`x.xxx.xxx.xxx.xx`,tone:`gong`},3:{bpm:98,root:41,scale:[0,3,5,7,10],prog:[0,3,0,4],seed:23,kick:`x..o..x...x..o..`,snare:`....x..o....x..x`,hat:`x..x..x.x..x..x.`,tone:`besi`}},r=e=>440*2**((e-69)/12),i=class{ctx=null;master;sfx;music;layers=[];noise;song=null;world=0;step=0;nextT=0;timer=0;boss=!1;tune=[];lastSplat=0;lastStep=0;wind=null;air=0;volMusic=.6;volSfx=.85;unlock(){if(!this.ctx){try{this.ctx=new AudioContext({latencyHint:`interactive`})}catch{return}let e=this.ctx;this.master=e.createDynamicsCompressor(),this.master.threshold.value=-14,this.master.connect(e.destination),this.sfx=e.createGain(),this.music=e.createGain(),this.sfx.connect(this.master),this.music.connect(this.master),this.layers=Array.from({length:5},()=>{let t=e.createGain();return t.gain.value=0,t.connect(this.music),t}),this.noise=e.createBuffer(1,e.sampleRate,e.sampleRate);let t=this.noise.getChannelData(0);for(let e=0;e<t.length;e++)t[e]=Math.random()*2-1;let n=e.createBufferSource(),r=e.createBiquadFilter(),i=e.createGain();n.buffer=this.noise,n.loop=!0,r.type=`lowpass`,r.frequency.value=380,i.gain.value=0,n.connect(r),r.connect(i),i.connect(this.sfx),n.start(),this.wind={gain:i,low:r},this.volumes(),this.timer=window.setInterval(()=>this.schedule(),60),this.world&&this.startSong(this.world)}this.ctx.state!==`running`&&this.ctx.resume().catch(()=>void 0)}suspend(e){this.ctx&&(e?this.ctx.suspend():this.ctx.resume().catch(()=>void 0))}volumes(){if(!this.ctx)return;let e=this.ctx.currentTime;this.sfx.gain.setTargetAtTime(this.volSfx,e,.03),this.music.gain.setTargetAtTime(this.volMusic*.55,e,.05)}startSong(e){if(this.world=e,!this.ctx)return;let t=this.ctx.currentTime;this.wind.gain.gain.setTargetAtTime([0,.022,.012,.03][e],t,1),this.wind.low.frequency.setTargetAtTime([0,420,300,170][e],t,1);let r=(this.song=n[e]).seed,i=()=>(r=r*16807%0x7fffffff)/0x7fffffff,a=()=>Array.from({length:16},(e,t)=>i()<(t%4==0?.85:t%2==0?.5:.18)?Math.floor(i()*6):-1),o=a(),s=a(),c=a();this.tune=[...o,...s,...o,...c],this.step=0,this.nextT=this.ctx.currentTime+.1}setLevel(e,t){if(this.boss=t,!this.ctx)return;let n=this.ctx.currentTime,r=[0,.06,.28,.52,.76];this.layers.forEach((i,a)=>i.gain.setTargetAtTime(t?1:+(e>=r[a]),n,.5))}schedule(){let e=this.ctx,t=this.song;if(!e||!t||e.state!==`running`)return;this.ambient(e.currentTime),this.nextT<e.currentTime-.3&&(this.nextT=e.currentTime+.05);let n=60/(t.bpm*(this.boss?1.16:1))/4;for(;this.nextT<e.currentTime+.18;)this.play(t,this.step,this.nextT,n),this.nextT+=n*(this.step%2?.92:1.08),this.step=(this.step+1)%64}ambient(e){if(e<this.air)return;let t=this.sfx,n=Math.random;if(this.air=e+1.6+n()*4,this.world===1){let r=2300+n()*1100,i=2+Math.floor(n()*3);for(let a=0;a<i;a++)this.tone(t,r*(1+n()*.1),e+a*.11,.07,`sine`,.018,.012,0,r*1.28)}else if(this.world===2)for(let n=0;n<5;n++)this.tone(t,4100,e+n*.055,.03,`sine`,.012,.006);else this.world===3&&(n()<.5?this.hiss(t,e,.03,3400,.7,.5):this.tone(t,190+n()*60,e,.5,`triangle`,.02,.004))}duck(e){if(!this.ctx)return;let t=this.ctx.currentTime,n=this.music.gain,r=this.volMusic*.55;n.setTargetAtTime(r*.25,t,.05),n.setTargetAtTime(r,t+e,.4)}footstep(e,t){if(!this.ctx||this.ctx.state!==`running`)return;let n=this.ctx.currentTime,r=Math.min(1,e/8),i=.9+Math.random()*.2;n-this.lastStep<.07||(this.lastStep=n,t?(this.hiss(this.sfx,n,.03+r*.035,720*i,.075,1.6),this.tone(this.sfx,210*i,n,.05,`sine`,.03+r*.02,.003,0,330)):(this.hiss(this.sfx,n,.025+r*.035,420*i,.05,.8,`lowpass`),this.tone(this.sfx,118*i,n,.05,`sine`,.05+r*.04,.002,0,70)))}play(e,t,n,i){let a=t%16,o=Math.floor(t/16),s=e.prog[o],c=this.layers,l=(t,n)=>{let r=e.scale.length,i=t+s;return e.root+e.scale[(i%r+r)%r]+12*(Math.floor(i/r)+n)};if(a===0)for(let e of[0,2,4])this.tone(c[0],r(l(e,1)),n,i*16,`triangle`,.045,.5);a%8==0&&this.tone(c[0],r(l(0,0)),n,i*6,`sine`,.13,.02);let u=e.kick[a],d=e.snare[a],f=e.hat[a];u!==`.`&&this.drum(c[1],n,u===`x`?.42:.2,130,44,.16),d!==`.`&&(this.hiss(c[1],n,d===`x`?.14:.06,e.tone===`besi`?3200:1800,.12),e.tone===`gong`&&this.drum(c[1],n,.16,320,190,.09)),f!==`.`&&this.hiss(c[2],n,f===`x`?.05:.028,7500,.035),`x..x..x.x..x.x..`[a]===`x`&&this.tone(c[2],r(l(a>8?2:0,0)),n,i*2.2,`sawtooth`,.075,.005,620);let p=this.tune[t];p>=0&&this.mallet(c[3],r(l(p,2)),n,e.tone,.13),a%2==0&&this.mallet(c[4],r(l([0,2,4,5,4,2,3,1][a/2],3)),n,e.tone,.055)}tone(e,t,n,r,i,a,o=.005,s=0,c=0){let l=this.ctx,u=l.createOscillator(),d=l.createGain();if(u.type=i,u.frequency.setValueAtTime(t,n),c&&u.frequency.exponentialRampToValueAtTime(c,n+r),d.gain.setValueAtTime(1e-4,n),d.gain.linearRampToValueAtTime(a,n+Math.min(o,r*.4)),d.gain.exponentialRampToValueAtTime(1e-4,n+r),s){let e=l.createBiquadFilter();e.type=`lowpass`,e.frequency.value=s,u.connect(e),e.connect(d)}else u.connect(d);d.connect(e),u.start(n),u.stop(n+r+.02)}mallet(e,t,n,r,i){let[a,o]=r===`kayu`?[3.93,.32]:r===`gong`?[2.76,.9]:[5.4,.55];this.tone(e,t,n,o,`sine`,i,.002),this.tone(e,t*a,n,o*.35,`sine`,i*.4,.001)}drum(e,t,n,r,i,a){this.tone(e,r,t,a,`sine`,n,.002,0,i)}hiss(e,t,n,r,i,a=.8,o=`bandpass`){let s=this.ctx,c=s.createBufferSource(),l=s.createBiquadFilter(),u=s.createGain();c.buffer=this.noise,l.type=o,l.frequency.value=r,l.Q.value=a,u.gain.setValueAtTime(n,t),u.gain.exponentialRampToValueAtTime(1e-4,t+i),c.connect(l),l.connect(u),u.connect(e),c.start(t,Math.random()*.8,i+.02)}ui(e){if(!this.ctx)return;let t=this.ctx.currentTime;e===`tap`?this.tone(this.sfx,520,t,.08,`triangle`,.16,.002,0,760):e===`back`?this.tone(this.sfx,520,t,.1,`triangle`,.14,.002,0,330):[523,659,784].forEach((e,n)=>this.tone(this.sfx,e,t+n*.06,.18,`triangle`,.14))}handle(e){if(!this.ctx||this.ctx.state!==`running`)return;let t=this.sfx,n=this.ctx.currentTime,i=()=>.94+Math.random()*.12;for(let a of e)switch(a.t){case`shoot`:a.weapon===0?(this.tone(t,420*i(),n,.09,`square`,.055,.002,1800,150),this.hiss(t,n,.07,1500,.05)):a.weapon===1?this.hiss(t,n,.055,2600*i(),.08):(this.tone(t,190,n,.2,`sine`,.34,.004,0,70),this.hiss(t,n,.1,700,.1));break;case`impact`:if(n-this.lastSplat<.045)break;this.lastSplat=n,this.hiss(t,n,Math.min(.22,.07+a.r*.05),900*i(),.08+a.r*.03,1.2,`lowpass`),this.tone(t,260*i(),n,.07,`sine`,.07,.002,0,110);break;case`mix`:(a.mixed?[523,784]:[a.pig===1?523:a.pig===2?587:659]).forEach((e,r)=>this.tone(t,e,n+r*.05,.13,`sine`,.17,.002,0,e*1.25));break;case`match`:this.mallet(t,520+Math.min(1,a.fill)*520,n,`kayu`,.22);break;case`wrong`:this.tone(t,170,n,.32,`sawtooth`,.17,.004,700,90),this.tone(t,121,n,.32,`square`,.09,.004,500,70);break;case`blocked`:this.tone(t,900,n,.05,`square`,.04,.001,2400),this.tone(t,1370,n,.07,`sine`,.05);break;case`melt`:[0,4,7,12].forEach((e,i)=>this.tone(t,r(72+e),n+i*.045,.2,`triangle`,.12)),this.hiss(t,n,.24,600,.35,.7,`lowpass`);break;case`spawn`:this.hiss(t,n,.06,400,.3,1,`lowpass`);break;case`swing`:this.tone(t,200,n,.35,`triangle`,.1,.1,0,320);break;case`leap`:this.tone(t,240,n,.22,`sine`,.13,.004,0,620);break;case`land`:this.drum(t,n,(a.r??1)>2?.6:.2,110,38,(a.r??1)>2?.4:.16);break;case`boom`:this.drum(t,n,.28,150,50,.2),this.hiss(t,n,.1,500,.2,1,`lowpass`);break;case`dash`:this.hiss(t,n,.16,1100,.4,.6);break;case`spit`:this.tone(t,320,n,.16,`sawtooth`,.07,.003,1200,120);break;case`shift`:this.tone(t,880,n,.16,`sine`,.09,.004,0,1320);break;case`hurt`:this.tone(t,300,n,.4,`sawtooth`,.2,.003,900,80),this.drum(t,n,.4,160,50,.25);break;case`jump`:this.tone(t,230*i(),n,.16,`sine`,.1,.004,0,470),this.hiss(t,n,.03,900,.09);break;case`touchdown`:this.drum(t,n,Math.min(.32,.07+a.v*.02),135,48,.12),this.hiss(t,n,.05,500,.08,1,`lowpass`);break;case`roll`:this.hiss(t,n,.12,800,.26,.7),this.tone(t,330,n,.22,`sine`,.05,.02,0,170);break;case`evade`:[880,1320].forEach((e,r)=>this.tone(t,e,n+r*.05,.14,`triangle`,.1));break;case`swipe`:this.hiss(t,n+.05,.15,1300*i(),.16,.9);break;case`parry`:this.mallet(t,740,n,`besi`,.2),this.hiss(t,n,.08,2600,.1);break;case`dry`:this.tone(t,150,n,.06,`square`,.07,.002,900);break;case`refill`:[392,494,587].forEach((e,r)=>this.tone(t,e,n+r*.05,.12,`sine`,.09));break;case`weapon`:this.tone(t,340,n,.06,`square`,.07,.002,1500),this.tone(t,510,n+.06,.07,`square`,.07,.002,1500);break;case`areaDone`:[0,4,7,12,16,19,24].forEach((e,i)=>{this.mallet(t,r(60+e),n+i*.08,`gong`,.2)}),this.hiss(t,n,.16,3e3,1.6,.3);break;case`tutor`:a.step>0&&[0,7,12].forEach((e,i)=>this.mallet(t,r(67+e),n+i*.07,`kayu`,.2));break;case`bossIn`:this.tone(t,55,n,1.6,`sawtooth`,.22,.3,300,41);break;case`bossPhase`:case`bossDown`:[0,5,9,12,17].forEach((e,i)=>this.mallet(t,r(55+e),n+i*.07,`gong`,.22)),this.drum(t,n,.6,140,36,.5);break;case`lose`:this.duck(1.4),[0,-3,-7,-12].forEach((e,i)=>this.tone(t,r(60+e),n+i*.17,.35,`triangle`,.16));break;case`win`:this.duck(2.2),[0,4,7,12,7,12,16].forEach((e,i)=>this.mallet(t,r(64+e),n+i*.11,`kayu`,.24))}}status(){return{state:this.ctx?.state??`mati`,layers:this.layers.filter(e=>e.gain.value>.5).length}}stop(){clearInterval(this.timer),this.wind=null,this.ctx?.close(),this.ctx=null}},a=`modulepreload`,o=function(e,t){return new URL(e,t).href},s={},c={},l=function(e){return e.pathname.endsWith(`.css`)},u=function(e,t,n){if(t in e)return e[t];let r=n();if(!r){e[t]=void 0;return}let i=r.then(()=>{e[t]=void 0},n=>{throw delete e[t],n});return e[t]=i,i},d=function(e,t,n){let r=Promise.resolve();if(t&&t.length>0){let e,i=document.querySelector(`meta[property=csp-nonce]`),d=i?.nonce||i?.getAttribute(`nonce`);r=function(e){return Promise.all(e.map(e=>Promise.resolve(e).then(e=>({status:`fulfilled`,value:e}),e=>({status:`rejected`,reason:e}))))}(t.map(t=>{var r;t=o(t,n);let i=(r=t,import.meta.resolve?new URL(import.meta.resolve(r)):new URL(r,import.meta.url)),f=l(i);return u(s,i.href,()=>{if(e===void 0){e={all:new Set,styles:new Set};let t=document.getElementsByTagName(`link`);for(let n=t.length-1;n>=0;n--){let r=t[n];e.all.add(r.href),r.rel===`stylesheet`&&e.styles.add(r.href)}}let t=f?e.styles:e.all,n=f?c[i.href]:void 0;if(!n&&t.has(i.href))return;let r=document.createElement(`link`);if(r.rel=f?`stylesheet`:a,f||(r.as=`script`),r.crossOrigin=``,r.href=i.href,d&&r.setAttribute(`nonce`,d),n&&delete c[i.href],n?.isConnected?n.replaceWith(r):document.head.appendChild(r),f)return new Promise((e,t)=>{let n=a=>{r.removeEventListener(`load`,n),r.removeEventListener(`error`,n),a.type===`error`?(c[i.href]=r,t(Error(`Unable to preload CSS for ${i}`))):e(a)};r.addEventListener(`load`,n),r.addEventListener(`error`,n)})})}).filter(e=>e!==void 0))}function i(e){let t=new Event(`vite:preloadError`,{cancelable:!0});if(t.payload=e,window.dispatchEvent(t),!t.defaultPrevented)throw e}return r.then(t=>{for(let e of t||[])e.status===`rejected`&&i(e.reason);return e().catch(i)})},f=e=>e<=4?1:e<=8?2:3,p=[{id:1,name:`Taman Kota`,note:`Merah, kuning, biru, oranye`,levels:[{id:1,name:`Gerbang Taman`,boss:!1},{id:2,name:`Air Mancur`,boss:!1},{id:3,name:`Taman Bermain`,boss:!1},{id:4,name:`Sarang Merpati`,boss:!0}]},{id:2,name:`Pasar Malam`,note:`Ditambah hijau`,levels:[{id:5,name:`Lorong Lampu`,boss:!1},{id:6,name:`Kios Kaki Lima`,boss:!1},{id:7,name:`Bianglala`,boss:!1},{id:8,name:`Panggung Lampion`,boss:!0}]},{id:3,name:`Pabrik Abu`,note:`Ditambah ungu`,levels:[{id:9,name:`Gudang Peti`,boss:!1},{id:10,name:`Jalur Pipa`,boss:!1},{id:11,name:`Ruang Tungku`,boss:!1},{id:12,name:`Kantor Mandor`,boss:!0}]}],m={1:()=>d(()=>import(`./world1-CZRrosEB.js`),[],import.meta.url),2:()=>d(()=>import(`./world2-DAj-dK7a.js`),[],import.meta.url),3:()=>d(()=>import(`./world3-CTfCfby3.js`),[],import.meta.url)};async function h(e){if(e===0)return(await d(async()=>{let{TUTORIAL:e}=await Promise.resolve().then(()=>R);return{TUTORIAL:e}},void 0,import.meta.url)).TUTORIAL;let{LEVELS:t}=await m[f(e)](),n=t.find(t=>t.id===e);if(!n)throw Error(`Level ${e} tidak ada`);return n}var g=`tw.data`,_=600,v=[];try{let e=JSON.parse(localStorage.getItem(g)??`[]`);Array.isArray(e)&&(v=e)}catch{v=[]}function y(e,t={}){let n={...t,e,t:Date.now()};v.push(n),v.length>_&&(v=v.slice(-600));try{localStorage.setItem(g,JSON.stringify(v))}catch{}}var b=()=>v.map(e=>JSON.stringify(e)).join(`
`),x=()=>v.length,S=[1,2,4],C=[1,2,4,3,6,5],w={1:`Merah`,2:`Kuning`,4:`Biru`,3:`Oranye`,6:`Hijau`,5:`Ungu`},T={1:`#ff2b45`,2:`#ffd60a`,4:`#1d6bff`,3:`#ff7a00`,6:`#12c25b`,5:`#9b3dff`},E={1:`segitiga`,2:`lingkaran`,4:`persegi`},D=e=>S.filter(t=>(e&t)!==0),O=e=>D(e).map(e=>E[e]),k=e=>D(e).length===2,A={m:1,k:2,b:4,o:3,h:6,u:5},j=e=>A[e]??null;function ee(e){let t=e*0x9e3779b1>>>0||1;return()=>{t=t+0x6d2b79f5>>>0;let e=t;return e=Math.imul(e^e>>>15,e|1),(((e^=e+Math.imul(e^e>>>7,e|61))^e>>>14)>>>0)/4294967296}}var M=1.05,N=.5,te=1024,P=(e,t)=>(e+500)*1e3+(t+500),ne=[[0,-1],[1,0],[0,1],[-1,0]];function re(e){let t=e.split(`
`).map(e=>e.trim()).filter(Boolean),n=t[0]?.length??0;for(let e of t)if(e.length!==n)throw Error(`Baris peta tidak sama lebar: "${e}" (${e.length} ≠ ${n})`);return t}function ie(e,t){for(let n=0;n<e.length;n++){let r=e[n].indexOf(t);if(r>=0)return[r,n]}return null}function ae(e,[t,n]){if(n===0)return[0,-1];if(n===e.length-1)return[0,1];if(t===0)return[-1,0];if(t===e[0].length-1)return[1,0];throw Error(`G/I harus di tepi peta`)}function oe(e){let t=ee(e.id*97+13),n=new Map,r=[],i=[],a=[],o=(e,n,r,i,a,o,s,c)=>({x0:e,y0:n,z0:r,x1:i,y1:a,z1:o,kind:s,area:c,solid:!0,seed:Math.floor(t()*1e6)}),s=0,c=0,l=null,u=e.areas.map(e=>re(e.map));e.areas.forEach((t,r)=>{let d=u[r],f=ie(d,`I`),p=ie(d,`G`);if(!f)throw Error(`Level ${e.id} area ${r+1}: tidak ada pintu masuk (I)`);if(l){let t=ae(d,f);if(t[0]!==-l.d[0]||t[1]!==-l.d[1])throw Error(`Level ${e.id} area ${r+1}: I tidak berhadapan dengan G sebelumnya`);s=l.cx+l.d[0]*2-f[0],c=l.cz+l.d[1]*2-f[1]}let m=d[0].length,h=d.length;for(let t=0;t<h;t++)for(let i=0;i<m;i++){let a=P(s+i,c+t);if(n.has(a))throw Error(`Level ${e.id}: area ${r+1} menimpa area lain`);n.set(a,{ch:d[t][i],area:r,h:0})}let g=l?Math.atan2(-l.d[0],-l.d[1]):0,_=ae(d,f).map(e=>-e),v=0;for(;v<2&&d[f[1]+_[1]*(v+1)]?.[f[0]+_[0]*(v+1)]===`.`;)v++;let y={def:t,index:r,cx0:s,cz0:c,cx1:s+m-1,cz1:c+h-1,entrance:{x:(s+f[0]+.5)*2,z:(c+f[1]+.5)*2,yaw:g},start:{x:0,z:0},exit:null,spawns:[],density:16};if(y.start={x:y.entrance.x+_[0]*v*2,z:y.entrance.z+_[1]*v*2},r<e.areas.length-1){if(!p)throw Error(`Level ${e.id} area ${r+1}: tidak ada pintu keluar (G)`);let t=ae(d,p),a=s+p[0]+t[0],u=c+p[1]+t[1];n.set(P(a,u),{ch:`=`,area:r,h:0}),y.exit={x:(a+.5)*2,z:(u+.5)*2,dx:t[0],dz:t[1]};let f=y.exit.x,m=y.exit.z,h=t[0]===0?o(f-1,0,m-.25,f+1,3.6,m+.25,`gerbang`,r):o(f-.25,0,m-1,f+.25,3.6,m+1,`gerbang`,r);i.push(h),l={cx:s+p[0],cz:c+p[1],d:t}}else l=null;a.push(y)});let d=(e,t)=>n.get(P(e,t)),f={"#":[`gedung`,4.6],b:[`peti`,1.1],B:[`kios`,2.4],O:[`ikon`,1.6],1:[`panggung`,M]};for(let e of a){let n=new Set;for(let i=e.cz0;i<=e.cz1;i++)for(let a=e.cx0;a<=e.cx1;a++){let s=d(a,i),c=a*2,l=i*2;if(s.ch===`x`){e.spawns.push({x:c+1,y:0,z:l+1});continue}if(s.ch===`t`){r.push(o(c+.7,0,l+.7,c+1.3,1.7,l+1.3,`pohon`,e.index)),s.h=9;continue}if(s.ch===`l`){r.push(o(c+.85,0,l+.85,c+1.15,3.4,l+1.15,`lampu`,e.index)),s.h=9;continue}let u=f[s.ch];if(!u||n.has(P(a,i)))continue;let p=1,m=1,h=(t,r)=>d(t,r)?.ch===s.ch&&d(t,r)?.area===e.index&&!n.has(P(t,r));for(;a+p<=e.cx1&&h(a+p,i);)p++;e:for(;i+m<=e.cz1;){for(let e=0;e<p;e++)if(!h(a+e,i+m))break e;m++}let g=u[0]===`gedung`?4.4+Math.floor(t()*3)*.7:u[1];for(let e=0;e<p;e++)for(let t=0;t<m;t++)n.add(P(a+e,i+t)),d(a+e,i+t).h=g;if(r.push(o(c,0,l,c+p*2,g,l+m*2,u[0],e.index)),u[0]===`ikon`){let t=c+p*2/2,n=l+m*2/2;r.push(o(t-.6,g,n-.6,t+.6,g+1.9,n+.6,`tiang`,e.index))}}}for(let[,e]of n)e.ch===`s`&&(e.h=M/2);for(let t of a)for(let n=t.cz0;n<=t.cz1;n++)for(let i=t.cx0;i<=t.cx1;i++){let a=d(i,n);if(a.ch!==`s`)continue;let s=ne.find(([e,t])=>d(i+e,n+t)?.ch===`1`);if(!s)throw Error(`Level ${e.id} area ${t.index+1}: tangga tanpa panggung`);a.stair=s;let c=i*2,l=n*2,u=2/3;for(let e=0;e<3;e++){let n=M/3*(e+1),i=e*u,a=(e+1)*u,d=s[0]>0?c+i:s[0]<0?c+2-a:c,f=s[0]>0?c+a:s[0]<0?c+2-i:c+2,p=s[1]>0?l+i:s[1]<0?l+2-a:l,m=s[1]>0?l+a:s[1]<0?l+2-i:l+2;r.push(o(d,0,p,f,n,m,`tangga`,t.index))}}for(let e of a){let i=(i,a,s,c,l)=>{let u=0;for(;u<l;){if(d(i+s*u,a+c*u)){u++;continue}let f=1,p=2+Math.floor(t()*3);for(;f<p&&u+f<l&&!d(i+s*(u+f),a+c*(u+f));)f++;let m=t()<.22,h=m?3.2:5+Math.floor(t()*5)*.8;for(let t=0;t<f;t++)n.set(P(i+s*(u+t),a+c*(u+t)),{ch:`%`,area:e.index,h});let g=(i+s*u)*2,_=(a+c*u)*2;r.push(o(g,0,_,g+(s?f:1)*2,h,_+(c?f:1)*2,m?`pagar`:`gedung`,e.index)),u+=f}},a=e.cx1-e.cx0+1,s=e.cz1-e.cz0+1;i(e.cx0-1,e.cz0-1,1,0,a+2),i(e.cx0-1,e.cz1+1,1,0,a+2),i(e.cx0-1,e.cz0,0,1,s),i(e.cx1+1,e.cz0,0,1,s)}let p=[],m=(e,t,n,r,i,a,o,s,c=!1,l=0)=>{let u=null;if(c){let e=Math.max(1,Math.round(a/N)),t=Math.max(1,Math.round(o/N));u={cw:e,ch:t,painted:new Uint8Array(e*t),valid:new Uint8Array(e*t).fill(1)}}p.push({area:e,O:t,U:n,V:r,N:i,su:a,sv:o,soft:l,ax:0,ay:0,tw:0,th:0,grid:u,box:s})};for(let e of a){let t=e.cx0*2,n=e.cz0*2,i=(e.cx1-e.cx0+1)*2,a=(e.cz1-e.cz0+1)*2;m(e.index,[t,0,n],[1,0,0],[0,0,1],[0,1,0],i,a,null,!0);let o=p[p.length-1].grid;for(let e=0;e<o.ch;e++)for(let i=0;i<o.cw;i++){let a=t+(i+.5)*N,s=n+(e+.5)*N;r.some(e=>a>e.x0-.05&&a<e.x1+.05&&s>e.z0-.05&&s<e.z1+.05)&&(o.valid[e*o.cw+i]=0)}e.exit&&m(e.index,[e.exit.x-1,0,e.exit.z-1],[1,0,0],[0,0,1],[0,1,0],2,2,null)}for(let e of r){let t=e.x1-e.x0,n=e.y1-e.y0,r=e.z1-e.z0;if(e.kind===`lampu`||e.kind===`tiang`)continue;if(e.kind===`pohon`){let t=1.25,n=(e.x0+e.x1)/2,r=(e.z0+e.z1)/2;h(n-t,1.4,r-t,n+t,4.2,r+t,e,t);continue}let i=e.kind===`panggung`||e.kind===`tangga`;n<4&&m(e.area,[e.x0,e.y1,e.z0],[1,0,0],[0,0,1],[0,1,0],t,r,e,i);let a=(i,a)=>{let o=Math.max(1,Math.round((i?r:t)/2)),s=-1,c=!0;for(let n=0;n<o;n++){let l=(n+.5)/o,u=i?i>0?e.x1+.1:e.x0-.1:e.x0+t*l,f=a?a>0?e.z1+.1:e.z0-.1:e.z0+r*l,p=d(Math.floor(u/2),Math.floor(f/2));p&&((e.kind!==`tangga`||p.ch!==`s`)&&p.h>=e.y1-.01&&p.h<9||(c=!1,p.ch!==`%`&&s<0&&(s=p.area)))}c||s<0||(i>0?m(s,[e.x1,e.y0,e.z0],[0,0,1],[0,1,0],[1,0,0],r,n,e):i<0?m(s,[e.x0,e.y0,e.z0],[0,0,1],[0,1,0],[-1,0,0],r,n,e):a>0?m(s,[e.x0,e.y0,e.z1],[1,0,0],[0,1,0],[0,0,1],t,n,e):m(s,[e.x0,e.y0,e.z0],[1,0,0],[0,1,0],[0,0,-1],t,n,e))};a(1,0),a(-1,0),a(0,1),a(0,-1)}function h(e,t,n,r,i,a,o,s){let c=r-e,l=i-t,u=a-n;m(o.area,[e,i,n],[1,0,0],[0,0,1],[0,1,0],c,u,o,!1,s),m(o.area,[r,t,n],[0,0,1],[0,1,0],[1,0,0],u,l,o,!1,s),m(o.area,[e,t,n],[0,0,1],[0,1,0],[-1,0,0],u,l,o,!1,s),m(o.area,[e,t,a],[1,0,0],[0,1,0],[0,0,1],c,l,o,!1,s),m(o.area,[e,t,n],[1,0,0],[0,1,0],[0,0,-1],c,l,o,!1,s)}for(let e of a)e.density=se(p.filter(t=>t.area===e.index));return{def:e,areas:a,boxes:r,gates:i,faces:p,cells:n}}function se(e){let t=[...e].sort((e,t)=>t.sv-e.sv||t.su-e.su);for(let e=16;e>2;e-=.5){let n=0,r=0,i=0,a=!0;for(let o of t){let t=Math.ceil(o.su*e),s=Math.ceil(o.sv*e);if(n+t+4>1024&&(n=0,r+=i,i=0),t+4>1024||r+s+4>1024){a=!1;break}o.ax=n+2,o.ay=r+2,o.tw=t,o.th=s,n+=t+4,i=Math.max(i,s+4)}if(a)return e}throw Error(`Permukaan area terlalu besar untuk atlas cat`)}function F(e,t,n,r,i,a,o,s){let c=s,l=-1,u=0,d=null;if(a<-1e-6){let e=-n/a;e>=0&&e<c&&(c=e,u=l=1)}let f=i>1e-9||i<-1e-9,p=a>1e-9||a<-1e-9,m=o>1e-9||o<-1e-9,h=f?1/i:0,g=p?1/a:0,_=m?1/o:0;for(let i of e){if(!i.solid)continue;let e=0,a=c,o=-1,s=0;if(f){let n=(i.x0-t)*h,r=(i.x1-t)*h,c=-1;if(n>r){let e=n;n=r,r=e,c=1}if(n>e&&(e=n,o=0,s=c),r<a&&(a=r),e>a)continue}else if(t<i.x0||t>i.x1)continue;if(p){let t=(i.y0-n)*g,r=(i.y1-n)*g,c=-1;if(t>r){let e=t;t=r,r=e,c=1}if(t>e&&(e=t,o=1,s=c),r<a&&(a=r),e>a)continue}else if(n<i.y0||n>i.y1)continue;if(m){let t=(i.z0-r)*_,n=(i.z1-r)*_,c=-1;if(t>n){let e=t;t=n,n=e,c=1}if(t>e&&(e=t,o=2,s=c),n<a&&(a=n),e>a)continue}else if(r<i.z0||r>i.z1)continue;o<0||e>=c||(c=e,l=o,u=s,d=i)}return l<0?null:{t:c,nx:l===0?u:0,ny:l===1?u:0,nz:l===2?u:0,box:d}}function ce(e,t,n,r,i,a=1/0){let o=0;for(let s of e)!s.solid||s.y1<=o||s.y1>i+.45||s.y1>a||t>s.x0-r&&t<s.x1+r&&n>s.z0-r&&n<s.z1+r&&(o=s.y1);return o}function le(e,t,n,r=1/0){t.x+=t.vx*n,t.z+=t.vz*n;for(let n=0;n<2;n++)for(let n of e){if(!n.solid||n.y0>=t.y+t.h||n.y1<=t.y+.45&&n.y1<=r)continue;let e=Math.max(n.x0,Math.min(t.x,n.x1)),i=Math.max(n.z0,Math.min(t.z,n.z1)),a=t.x-e,o=t.z-i,s=a*a+o*o;if(!(s>=t.r*t.r)){if(s>1e-8){let e=Math.sqrt(s),n=(t.r-e)/e;t.x+=a*n,t.z+=o*n}else{let e=t.x-n.x0,r=n.x1-t.x,i=t.z-n.z0,a=n.z1-t.z,o=Math.min(e,r,i,a);o===e?t.x=n.x0-t.r:o===r?t.x=n.x1+t.r:t.z=o===i?n.z0-t.r:n.z1+t.r}}}let i=ce(e,t.x,t.z,t.r*.6,t.y,r);t.vy-=22*n,t.y+=t.vy*n,t.y<=i||t.grounded&&t.vy<=0&&t.y-i<.45?(t.y=i,t.vy=0,t.grounded=!0):t.grounded=!1}var ue={merpati:`Merpati Batu`,lampion:`Nyonya Lampion`,mandor:`Mandor Cerobong`},de={merpati:{r:1.3,h:4,coreY:2,coreR:1.7,speed:1.6,rest:1.7,phases:[{parts:[],core:1},{parts:[],core:4},{parts:[],core:2},{parts:[],core:3}],attacks:[`leap`,`fan`,`leap`,`charge`],minions:[`kelabu`,`kelabu`]},lampion:{r:1.1,h:4.6,coreY:2.6,coreR:1.45,speed:2.2,rest:1.6,phases:[{parts:[1,2,4],core:3},{parts:[6,3,1],core:6}],attacks:[`ring`,`fan`,`mortar`,`ring`],minions:[`kelabu`,`pelompat`]},mandor:{r:1.6,h:4.4,coreY:1.9,coreR:1.8,speed:1.4,rest:1.5,phases:[{parts:[3,6],core:5},{parts:[5,3],core:6},{parts:[6,5,3],core:3,shift:!0}],attacks:[`mortar`,`charge`,`ring`,`mortar`,`leap`],minions:[`kelabu`,`tameng`]}},fe=4,pe=15,me=class{kind;x;y=0;z;vx=0;vy=0;vz=0;r;h;grounded=!0;px;py=0;pz;yaw=0;phase=0;core;fill=0;rage=0;flash=0;parts=[];state=`intro`;st=1.8;attack=`leap`;spin=0;shiftT=6;next;dead=!1;n=0;dx=0;dz=0;jump=null;sim;spec;area;constructor(e,t,n){this.sim=e,this.kind=t,this.spec=de[t],this.area=n,this.r=this.spec.r,this.h=this.spec.h;let r=n.spawns[0]??{x:(n.cx0+n.cx1+1)*2/2,z:(n.cz0+n.cz1+1)*2/2};this.x=this.px=r.x,this.z=this.pz=r.z,this.core=this.next=this.spec.phases[0].core,this.loadPhase()}get phases(){return this.spec.phases.length}get left(){return 1-(this.phase+this.stageFill())/this.phases}get locked(){return this.parts.some(e=>e.alive)}stageFill(){let e=this.parts.length,t=this.parts.reduce((e,t)=>e+(t.alive?t.fill:1),0);return Math.min(.999,(t*fe+this.fill*pe)/(e*fe+pe))}loadPhase(){let e=this.spec.phases[this.phase];this.core=this.next=e.core,this.fill=0,this.shiftT=6,this.parts=e.parts.map(e=>({pig:e,fill:0,alive:!0,x:this.x,y:2,z:this.z,r:.75})),this.placeParts()}placeParts(){let e=this.parts.length;this.parts.forEach((t,n)=>{if(this.kind===`lampion`){let r=this.spin+n/e*Math.PI*2;t.x=this.x+Math.cos(r)*2.7,t.z=this.z+Math.sin(r)*2.7,t.y=this.y+1.9+Math.sin(r*2)*.4}else{let r=(n-(e-1)/2)*1.5,i=Math.cos(this.yaw),a=Math.sin(this.yaw);t.x=this.x+r*i,t.z=this.z-r*a,t.y=this.y+4.3}})}targets(){if(this.dead||this.state===`intro`||this.state===`melt`)return[];let e=[];return this.parts.forEach((t,n)=>{t.alive&&e.push({x:t.x,y:t.y,z:t.z,r:t.r,pig:t.pig,vx:this.vx,vz:this.vz,hidden:!1,ref:this,part:n})}),e.push({x:this.x,y:this.y+this.spec.coreY,z:this.z,r:this.spec.coreR,pig:this.core,vx:this.vx,vz:this.vz,hidden:this.locked,ref:this,part:-1}),e}hit(e,t,n,r,i,a){let o=this.sim;if(this.dead||this.state===`melt`)return;if(this.rage>0||e<0&&this.locked){o.emit({t:`blocked`,x:r,y:i,z:a});return}let s=e>=0?this.parts[e]:void 0;if(e>=0&&!s?.alive)return;let c=s?s.pig:this.core;if(t!==c)o.wrong(this,t,c,r,i,a);else if(this.flash=.12,s)s.fill+=n/fe,o.emit({t:`match`,x:r,y:i,z:a,pig:t,fill:s.fill}),s.fill>=.999&&(s.alive=!1,o.paint.splat(o.area,s.x,0,s.z,2.6,t),o.emit({t:`melt`,x:s.x,y:s.y,z:s.z,pig:t,kind:`kelabu`}));else if(this.fill+=Math.min(n,2.5)/pe,o.emit({t:`match`,x:r,y:i,z:a,pig:t,fill:this.fill}),!(this.fill<.999)){if(o.paint.splat(o.area,this.x,0,this.z,4.6,t),this.phase++,this.jump=null,this.y=0,this.phase>=this.phases){this.state=`melt`,this.st=1.6,this.phase=this.phases-1,this.fill=1,o.ash=[],o.marks=[];for(let e of o.enemies)e.dead||o.melt(e);o.emit({t:`bossDown`,x:this.x,y:this.y+2,z:this.z,pig:t})}else this.loadPhase(),this.state=`stagger`,this.st=1.5,o.emit({t:`bossPhase`,x:this.x,y:this.y+2,z:this.z,pig:t}),this.summon()}}summon(){let e=this.sim;e.enemies.length>2||this.spec.minions.forEach(t=>e.spawn(t,e.randomPig(t)))}step(e){let t=this.sim,n=t.player;this.rage=Math.max(0,this.rage-e),this.flash=Math.max(0,this.flash-e);let r=this.rage>0?1.6:1;this.st-=e*r,this.spin+=e*.9*r;let i=n.x-this.x,a=n.z-this.z,o=Math.hypot(i,a)||.001;if(this.state===`melt`){this.st<=0&&!this.dead&&(this.dead=!0,t.boss=null,t.finishArea());return}if(this.state!==`act`||this.attack!==`charge`){let t=Math.atan2(-i,-a);this.yaw+=Math.atan2(Math.sin(t-this.yaw),Math.cos(t-this.yaw))*(1-Math.exp(-4*e))}if(this.spec.phases[this.phase]?.shift&&!this.locked){if(this.shiftT-=e,this.shiftT<1.2&&this.next===this.core){let e=t.def.colors.filter(e=>k(e)&&e!==this.core);this.next=e[Math.floor(t.rng()*e.length)]}this.shiftT<=0&&(this.core=this.next,this.shiftT=6,t.emit({t:`shift`,x:this.x,y:2,z:this.z}))}let s=0,c=0;switch(this.state){case`intro`:case`stagger`:this.st<=0&&(this.state=`idle`,this.st=1);break;case`idle`:{let e=this.kind===`lampion`,n=this.spec.speed*r,l=o>(e?7:3)?1:e&&o<5?-1:0;s=i/o*n*l+(e?-a/o*n*.7:0),c=a/o*n*l+(e?i/o*n*.7:0),!e&&o<this.r+.6&&t.hurt(this.x,this.z),this.st<=0&&this.begin();break}case`wind`:this.st<=0&&this.act(i/o,a/o);break;case`act`:if(this.attack===`charge`)s=this.dx*9.5,c=this.dz*9.5,o<this.r+.5&&t.hurt(this.x,this.z);else if(this.attack===`leap`&&this.jump){let e=Math.max(0,Math.min(1,1-this.st/1.05)),t=this.jump;this.x=t.x0+(t.x1-t.x0)*e,this.z=t.z0+(t.z1-t.z0)*e,this.y=Math.sin(e*Math.PI)*5}this.st<=0&&(this.state=`idle`,this.st=this.spec.rest,this.jump=null,this.attack===`leap`&&(this.y=0))}if(this.jump)this.vx=this.vz=0;else{let n=1-Math.exp(-8*e);this.vx+=(s-this.vx)*n,this.vz+=(c-this.vz)*n,le(t.near,this,e)}this.placeParts()}begin(){let e=this.spec.attacks;this.attack=e[this.n++%e.length],this.state=`wind`,this.st=this.attack===`charge`?1:this.attack===`leap`?.55:.7,this.sim.emit({t:`swing`,x:this.x,y:2,z:this.z})}act(e,t){let n=this.sim,r=n.player;this.state=`act`;let i=(e,t)=>{n.ash.push({x:this.x+Math.sin(e)*(this.r+.4),y:1,z:this.z+Math.cos(e)*(this.r+.4),vx:Math.sin(e)*t,vy:0,vz:Math.cos(e)*t,life:4,r:.32})},a=Math.atan2(e,t);switch(this.attack){case`charge`:this.st=.95,this.dx=e,this.dz=t,n.emit({t:`dash`,x:this.x,y:1,z:this.z});break;case`leap`:this.st=1.05,this.jump={x0:this.x,z0:this.z,x1:r.x,z1:r.z},n.marks.push({x:r.x,y:0,z:r.z,r:3,t:0,delay:1.05,fall:!1,done:!1}),n.emit({t:`leap`,x:this.x,y:0,z:this.z});break;case`ring`:this.st=.4;for(let e=0;e<10;e++)i(a+e/10*Math.PI*2+.31,5.5);n.emit({t:`spit`,x:this.x,y:2,z:this.z});break;case`fan`:this.st=.4;for(let e=-2;e<=2;e++)i(a+e*.2,8);n.emit({t:`spit`,x:this.x,y:2,z:this.z});break;case`mortar`:this.st=.9;for(let e=0;e<5;e++){let t=n.rng()*6.283,i=e===0?0:2+n.rng()*3.5,a=r.x+Math.cos(t)*i,o=r.z+Math.sin(t)*i,s=this.area;a<s.cx0*2||o<s.cz0*2||a>(s.cx1+1)*2||o>(s.cz1+1)*2||n.marks.push({x:a,y:0,z:o,r:1.7,t:0,delay:1.25+e*.18,fall:!0,done:!1})}n.emit({t:`spit`,x:this.x,y:4,z:this.z});break;case`summon`:this.st=.5,this.summon()}}},he={kelabu:{speed:1.9,r:.5,h:1.5,hitR:.72},pelompat:{speed:0,r:.45,h:1.7,hitR:.72},tameng:{speed:1.5,r:.7,h:1.7,hitR:.95},bunglon:{speed:2.1,r:.55,h:1.3,hitR:.8},papan:{speed:0,r:.6,h:2.2,hitR:.85}};function ge(e,t,n,r,i,a){let o=he[t];return{id:e,kind:t,pig:n,next:n,shiftT:5,fill:0,rage:0,yaw:0,born:t===`papan`?0:.8,state:`move`,st:0,cool:.6+a()*.8,flash:0,guard:0,hitR:o.hitR,dead:!1,jump:null,dx:0,dz:0,side:a()<.5?-1:1,px:r,py:0,pz:i,x:r,y:0,z:i,vx:0,vy:0,vz:0,r:o.r,h:o.h,grounded:!0}}var _e=(e,t,n)=>e+Math.atan2(Math.sin(t-e),Math.cos(t-e))*n;function ve(e,t,n){if(t.rage=Math.max(0,t.rage-n),t.flash=Math.max(0,t.flash-n),t.guard=Math.max(0,t.guard-n),t.born>0){t.born-=n;return}if(t.kind===`papan`)return;let r=e.player,i=he[t.kind],a=r.x-t.x,o=r.z-t.z,s=Math.hypot(a,o)||.001,c=t.rage>0?1.9:1;t.cool-=n*c,t.st-=n*c;let l=0,u=0,d=n=>{let i=s<2.5||Math.abs(r.y-t.y)<.4&&e.visible(t.x,t.y+.7,t.z,r.x,r.y+.7,r.z)?[a/s,o/s]:e.flow.dir(t.x,t.z)??[a/s,o/s];l=i[0]*n,u=i[1]*n},f=n=>{s<n&&Math.abs(r.y-t.y)<1.2&&e.hurt(t.x,t.z)};switch(t.kind){case`kelabu`:t.state===`move`?(d(i.speed*c),s<1.55&&t.cool<=0&&Math.abs(r.y-t.y)<1.2&&(t.state=`wind`,t.st=.5,e.emit({t:`swing`,x:t.x,y:t.y,z:t.z}))):t.state===`wind`?t.st<=0&&(t.state=`act`,t.st=.18,t.dx=a/s,t.dz=o/s):t.state===`act`?(l=t.dx*7,u=t.dz*7,f(1.15),t.st<=0&&(t.state=`rest`,t.st=.7)):t.st<=0&&(t.state=`move`,t.cool=.5);break;case`pelompat`:ye(e,t,n,c,s,a,o);break;case`tameng`:t.state===`move`?(d(i.speed*c),s<7&&s>1.5&&t.cool<=0&&Math.abs(r.y-t.y)<.5&&e.visible(t.x,t.y+.6,t.z,r.x,r.y+.6,r.z)?(t.state=`wind`,t.st=.75,e.emit({t:`swing`,x:t.x,y:t.y,z:t.z})):f(1.2)):t.state===`wind`?t.st<=0&&(t.state=`act`,t.st=.6,t.dx=a/s,t.dz=o/s,e.emit({t:`dash`,x:t.x,y:t.y,z:t.z})):t.state===`act`?(l=t.dx*9.5,u=t.dz*9.5,f(1.3),t.st<=0&&(t.state=`rest`,t.st=1.4)):t.st<=0&&(t.state=`move`,t.cool=1.8);break;case`bunglon`:{if(t.shiftT-=n,t.shiftT<=1.2&&t.next===t.pig){let n=e.def.colors.filter(e=>e!==t.pig);t.next=n[Math.floor(e.rng()*n.length)]}t.shiftT<=0&&(t.pig=t.next,t.shiftT=5,e.emit({t:`shift`,x:t.x,y:t.y,z:t.z}));let f=e.visible(t.x,t.y+.9,t.z,r.x,r.y+1,r.z);if(t.state===`move`){if(!f||s>11)d(i.speed*c);else{let r=s<6?-1:0,d=i.speed*c*.8;l=a/s*r*d-o/s*t.side*d,u=o/s*r*d+a/s*t.side*d,e.rng()<n*.4&&(t.side=-t.side)}f&&s<14&&t.cool<=0&&(t.state=`wind`,t.st=.55)}else if(t.state===`wind`&&t.st<=0){let n=8.5,i=t.y+.9,c=r.y+.9-i,l=Math.hypot(a,c,o)||1;e.ash.push({x:t.x+a/s*.7,y:i,z:t.z+o/s*.7,vx:a/l*n,vy:c/l*n,vz:o/l*n,life:3,r:.28}),e.emit({t:`spit`,x:t.x,y:i,z:t.z}),t.state=`move`,t.cool=2.6}}}if(t.kind===`pelompat`)return;for(let n of e.enemies){if(n===t||n.born>0)continue;let e=t.x-n.x,r=t.z-n.z,i=Math.hypot(e,r),a=t.r+n.r+.25;i<a&&i>.001&&(l+=e/i*(a-i)*6,u+=r/i*(a-i)*6)}let p=1-Math.exp(-10*n);t.vx+=(l-t.vx)*p,t.vz+=(u-t.vz)*p,le(e.near,t,n),t.yaw=_e(t.yaw,Math.atan2(-a,-o),1-Math.exp(-7*n))}function ye(e,t,n,r,i,a,o){let s=e.player;if(t.jump){let i=t.jump;i.t+=n*Math.min(r,1.35);let a=Math.min(1,i.t/i.T),o=i.x0+(i.x1-i.x0)*a,c=i.z0+(i.z1-i.z0)*a;t.vx=(o-t.x)/Math.max(n,1e-4),t.vz=(c-t.z)/Math.max(n,1e-4),t.x=o,t.z=c,t.y=i.y0+(i.y1-i.y0)*a+Math.sin(a*Math.PI)*2.1,a>=1&&(t.jump=null,t.y=i.y1,t.vx=t.vz=0,t.cool=.95,e.emit({t:`land`,x:t.x,y:t.y,z:t.z,r:1.3}),Math.hypot(s.x-t.x,s.z-t.z)<1.45&&Math.abs(s.y-t.y)<1&&e.hurt(t.x,t.z));return}if(t.yaw=_e(t.yaw,Math.atan2(-a,-o),1-Math.exp(-9*n)),t.cool>0)return;let c=Math.min(i,5.5),l=t.x+a/i*c,u=t.z+o/i*c,d=-1/0,f=t.x,p=t.y,m=t.z,h=e.info();for(let n=0;n<14;n++){let r=n===0?l:l+(e.rng()-.5)*7,i=n===0?u:u+(e.rng()-.5)*7;if(r<h.cx0*2+.8||i<h.cz0*2+.8||r>(h.cx1+1)*2-.8||i>(h.cz1+1)*2-.8)continue;let a=Math.hypot(r-t.x,i-t.z);if(a<1.2||a>7)continue;let o=ce(e.near,r,i,.4,1.4);if(e.near.some(e=>e.solid&&e.y1>o+.1&&r>e.x0-.5&&r<e.x1+.5&&i>e.z0-.5&&i<e.z1+.5))continue;let c=Math.hypot(s.x-r,s.z-i),g=(o>.8?2.2:0)-Math.abs(c-1)*.8+e.rng();g>d&&(d=g,f=r,p=o,m=i)}d===-1/0?t.cool=.3:(t.jump={x0:t.x,y0:t.y,z0:t.z,x1:f,y1:p,z1:m,t:0,T:.8},e.emit({t:`leap`,x:t.x,y:t.y,z:t.z}))}var be=.9,xe=class{color=1;last=0;lastAt=-99;held=0;press(e,t){let n=this.last!==0&&this.last!==e&&(t-this.lastAt<=.9||(this.held&this.last)!==0);return this.color=n?e|this.last:e,this.last=e,this.lastAt=t,this.held|=e,this.color}release(e){this.held&=~e}releaseAll(){this.held=0}openness(e){return this.last===0||this.color!==this.last?0:this.held&this.last?1:Math.max(0,1-(e-this.lastAt)/be)}set(e){this.color=e,this.last=0,this.lastAt=-99,this.held=0}},Se=[[1,0],[-1,0],[0,1],[0,-1]],I=e=>!!e&&(e.h===0||e.ch===`1`||e.ch===`s`)&&e.ch!==`%`;function Ce(e,t,n,r){let i=e.ch===`1`?2:+(e.ch===`s`),a=t.ch===`1`?2:+(t.ch===`s`);return i===a?!0:i===0&&a===1?t.stair[0]===n&&t.stair[1]===r:i!==0||a!==2}var we=class{w;h;dist;goal=-1;layout;a;constructor(e,t){this.layout=e,this.a=t,this.w=t.cx1-t.cx0+1,this.h=t.cz1-t.cz0+1,this.dist=new Int16Array(this.w*this.h).fill(-1)}idx(e,t){let n=Math.floor(e/2)-this.a.cx0,r=Math.floor(t/2)-this.a.cz0;return n<0||r<0||n>=this.w||r>=this.h?-1:r*this.w+n}cell(e){return this.layout.cells.get(P(this.a.cx0+e%this.w,this.a.cz0+Math.floor(e/this.w)))}distAt(e,t){let n=this.idx(e,t);return n<0?-1:this.dist[n]}target(e,t){let n=Math.max(this.a.cx0*2+.1,Math.min(e,(this.a.cx1+1)*2-.1)),r=Math.max(this.a.cz0*2+.1,Math.min(t,(this.a.cz1+1)*2-.1)),i=this.idx(n,r);if(i===this.goal||i<0||!I(this.cell(i))&&this.goal>=0)return;this.goal=i,this.dist.fill(-1),this.dist[i]=0;let a=[i];for(let e=0;e<a.length;e++){let t=a[e],n=t%this.w,r=Math.floor(t/this.w),i=this.cell(t);for(let[e,o]of Se){let s=n+e,c=r+o;if(s<0||c<0||s>=this.w||c>=this.h)continue;let l=c*this.w+s,u=this.cell(l);this.dist[l]===-1&&I(u)&&(!I(i)||Ce(u,i,-e,-o))&&(this.dist[l]=this.dist[t]+1,a.push(l))}}}dir(e,t){let n=this.idx(e,t);if(n<0)return null;let r=this.cell(n),i=n%this.w,a=Math.floor(n/this.w),o=this.dist[n]<0?9999:this.dist[n],s=0,c=0;if(o===0)return null;for(let[e,t]of Se){let n=i+e,l=a+t;if(n<0||l<0||n>=this.w||l>=this.h)continue;let u=this.dist[l*this.w+n];u<0||u>=o||(!I(r)||Ce(r,this.cell(l*this.w+n),e,t))&&(o=u,s=e,c=t)}if(!s&&!c)return null;let l=(this.a.cx0+i+s+.5)*2-e,u=(this.a.cz0+a+c+.5)*2-t,d=Math.hypot(l,u)||1;return[l/d,u/d]}};function Te(e,t,n,r,i){let a=Math.sqrt(e*e+t*t+n*n),o=1/Math.max(a,1e-4),s=e*o,c=t*o,l=n*o;return a-r*(.9+(.11*Math.sin(5*s+i)*Math.sin(5*l+1.7*i)+.06*Math.sin(11*s-9*l+2.3*i)+.05*Math.sin(9*c+i)))}function L(e,t,n){let r=t.x-e.O[0],i=t.y-e.O[1],a=t.z-e.O[2],o=r*e.N[0]+i*e.N[1]+a*e.N[2],s=0;if(e.soft>0){if(o<-e.soft*1.6)return!1;o<0&&(s=-o,o=0)}else if(o<-.3)return!1;if(o>t.r)return!1;let c=r*e.U[0]+i*e.U[1]+a*e.U[2],l=r*e.V[0]+i*e.V[1]+a*e.V[2],u=t.r;return c<-u||l<-u||c>e.su+u||l>e.sv+u?!1:(n.x=t.x+e.N[0]*s,n.y=t.y+e.N[1]*s,n.z=t.z+e.N[2]*s,n.u=c,n.v=l,n.n=o,!0)}var Ee=class{byArea;counted;valid;painted;queue=[];log=[];c={x:0,y:0,z:0,u:0,v:0,n:0};n=0;constructor(e){this.byArea=e.areas.map(t=>e.faces.filter(e=>e.area===t.index)),this.counted=this.byArea.map(e=>e.filter(e=>e.grid)),this.valid=this.counted.map(e=>e.reduce((e,t)=>e+t.grid.valid.reduce((e,t)=>e+t,0),0)),this.painted=this.valid.map(()=>0)}splat(e,t,n,r,i,a){if(e<0||e>=this.byArea.length)return;let o={area:e,x:t,y:n,z:r,r:i,pig:a,seed:this.n++*2.399%6.283};this.queue.push(o),this.log.push(o);let s=this.c;for(let t of this.counted[e]){if(!L(t,o,s))continue;let n=t.grid,r=Math.max(0,Math.floor((s.u-i)/N)),c=Math.min(n.cw-1,Math.floor((s.u+i)/N)),l=Math.max(0,Math.floor((s.v-i)/N)),u=Math.min(n.ch-1,Math.floor((s.v+i)/N));for(let t=l;t<=u;t++)for(let l=r;l<=c;l++){let r=t*n.cw+l;n.valid[r]&&Te((l+.5)*.5-s.u,-s.n,(t+.5)*.5-s.v,i,o.seed)<0&&(n.painted[r]||this.painted[e]++,n.painted[r]=a)}}}coverage(e){return this.valid[e]?this.painted[e]/this.valid[e]:0}pigAt(e,t,n,r){for(let i of this.counted[e]??[]){if(Math.abs(i.O[1]-n)>.3)continue;let e=Math.floor((t-i.O[0])/N),a=Math.floor((r-i.O[2])/N),o=i.grid;if(!(e<0||a<0||e>=o.cw||a>=o.ch||!o.valid[a*o.cw+e]))return o.painted[a*o.cw+e]}return 0}isPainted(e,t,n,r){return this.pigAt(e,t,n,r)>0}nearestGray(e,t,n){let r=null,i=1/0;for(let a of this.counted[e]){let e=a.grid;for(let o=0;o<e.ch;o++)for(let s=0;s<e.cw;s++){let c=o*e.cw+s;if(e.painted[c]||!e.valid[c])continue;let l=a.O[0]+(s+.5)*N,u=a.O[2]+(o+.5)*N,d=(l-t)**2+(u-n)**2;d<i&&(i=d,r={x:l,y:a.O[1],z:u})}}return r}},R=t({TUTORIAL:()=>et}),et={id:0,world:1,name:`Halaman Latihan`,colors:[1,2,4,3],hint:`Belajar gerak, tembak, dan racik.`,areas:[{waves:[],map:`
      #########
      #.......#
      .........
      .........
      .........
      .........
      ...b.b...
      .........
      .........
      .........
      ....I....`}]},tt=[{x:9,z:13},{x:9,z:7},{x:4.5,z:6.5},{x:13.5,z:6.5},{x:5,z:5},{x:13,z:5}],nt=[{id:`gerak`,title:`Jalan ke lingkaran`,desk:`Pakai W A S D untuk bergerak dan mouse untuk melihat.`,hp:`Geser jempol kiri untuk bergerak, jempol kanan untuk melihat.`,keys:[`gerak`]},{id:`tembak`,title:`Tembak papan segitiga`,desk:`Arahkan bidikan ke papan, lalu tahan klik kiri.`,hp:`Arahkan bidikan ke papan. Tembakan keluar sendiri.`,keys:[`bidik`]},{id:`lantai`,title:`Warnai lantai, lalu injak`,desk:`Tembak lantai di dekatmu. Berdiri di atas cat mengisi ulang tangki.`,hp:`Lihat ke lantai dan tahan tombol tembak. Berdiri di atas cat mengisi ulang tangki.`,keys:[`bidik`]},{id:`lincah`,title:`Lompat, lalu berguling`,desk:`Tekan Spasi untuk melompat. Tekan C atau klik kanan untuk berguling menghindar.`,hp:`Ketuk tombol panah atas untuk melompat, lalu tombol panah melingkar untuk berguling.`,keys:[`lompat`,`hindar`]},{id:`warna`,title:`Papan persegi butuh biru`,desk:`Simbol di atas papan menunjukkan catnya. Tekan 3, lalu tembak.`,hp:`Simbol di atas papan menunjukkan catnya. Ketuk tombol persegi.`,keys:[`cat3`]},{id:`campur`,title:`Dua simbol, dua cat`,desk:`Tekan 1 lalu 2 dengan cepat untuk meracik oranye.`,hp:`Ketuk segitiga lalu lingkaran dengan cepat untuk meracik oranye.`,keys:[`campur`]},{id:`lawan`,title:`Luluhkan 3 Kelabu`,desk:`Cocokkan simbolnya. Warna yang salah membuat mereka kebal dan lebih cepat 3 detik.`,hp:`Cocokkan simbolnya. Warna yang salah membuat mereka kebal dan lebih cepat 3 detik.`,keys:[]}],rt=class{index=-1;marker=null;sim;t=0;wait=0;board=null;refilled=0;spawned=0;jumped=!1;rolled=!1;constructor(e){this.sim=e}get step_(){return nt[this.index]??null}at(e){return tt[e]}go(e){let t=this.sim;this.index=e,this.t=0,this.marker=null,t.emit({t:`tutor`,step:e});let n=(e,n)=>{this.board=t.spawn(`papan`,n,this.at(e))};switch(nt[e]?.id){case`gerak`:this.marker=this.at(0),n(1,1);break;case`tembak`:break;case`lantai`:t.tanks=[45,45,45],this.refilled=0;break;case`lincah`:this.jumped=this.rolled=!1;break;case`warna`:n(2,4);break;case`campur`:n(3,3);break;case`lawan`:this.spawned=0;break;default:t.finishArea()}}step(e){let t=this.sim,n=t.player;if(t.flow.target(n.x,n.z),this.index>=nt.length)return;if(this.index<0){this.wait+=e,this.wait>.5&&this.go(0);return}this.t+=e;let r=!1;switch(nt[this.index].id){case`gerak`:r=Math.hypot(n.x-this.marker.x,n.z-this.marker.z)<1.5;break;case`tembak`:case`warna`:case`campur`:r=!!this.board?.dead;break;case`lantai`:t.refilling&&(this.refilled+=e),r=this.refilled>.7;break;case`lincah`:!n.grounded&&n.vy>0&&(this.jumped=!0),n.roll>0&&(this.rolled=!0),r=this.jumped&&this.rolled&&n.grounded&&n.roll<=0;break;case`lawan`:this.spawned<3&&t.enemies.length===0&&t.spawn(`kelabu`,[2,1,3][this.spawned++],this.at(4+this.spawned%2)),r=this.spawned===3&&t.enemies.length===0}r&&this.go(this.index+1)}},it=5.6,at=7.2,ot=1.3,st=.36,ct=12,lt=.95,ut=.4,dt=.1,ft=.55,pt=1.45,mt=5,ht=3.4,gt=[{name:`Pistol Cat`,short:`Pistol`,every:.2,cost:2.2,dmg:1,splat:.95,note:`Tepat di jarak menengah, mewarnai area kecil.`,unlockAfter:0},{name:`Semprotan`,short:`Semprot`,every:.07,cost:.9,dmg:.22,splat:1,note:`Mewarnai lantai dengan cepat, jaraknya pendek.`,unlockAfter:4},{name:`Pelontar Balon`,short:`Balon`,every:1.15,cost:13,dmg:3,splat:3.1,note:`Mengenai banyak musuh sekaligus, jeda tembaknya lama.`,unlockAfter:8}],_t=class{def;layout;paint;rng;opts;mixer=new xe;player;time=0;state=`play`;hearts=3;tanks=[100,100,100];weapon=0;area=0;areaDone;enemies=[];boss=null;shots=[];ash=[];marks=[];events=[];tutorial=null;aim={x:0,y:0,z:0,target:null,match:!1,dYaw:0,dPitch:0};cam={x:0,y:0,z:0,px:0,py:0,pz:0,fx:0,fy:0,fz:-1,dist:4};near=[];flow;refilling=!1;stats={wrong:0,deaths:0,shots:0,melted:0};drips=[];nextId=1;cool=0;sinceShot=9;dryCool=0;aimHold=0;wave=0;pending=[];spawnT=1;endT=-1;constructor(e,t={}){this.def=e,this.opts={seed:1,weapons:1,assist:!0,autofire:!1,slowmix:!1,touch:!1,...t},this.rng=ee(this.opts.seed*31+e.id),this.layout=oe(e),this.paint=new Ee(this.layout),this.areaDone=e.areas.map(()=>!1);let n=this.layout.areas[0],r={...n.start,yaw:n.entrance.yaw};this.player={x:r.x,y:0,z:r.z,vx:0,vy:0,vz:0,r:.42,h:1.7,grounded:!0,yaw:r.yaw,inv:0,moving:0,kx:0,kz:0,run:!1,roll:0,rollWait:0,rx:0,rz:-1,coyote:0,early:0,swipe:0,swipeWait:0,swipeHit:-1,lift:0},this.flow=new we(this.layout,this.layout.areas[0]),e.id===0&&(this.tutorial=new rt(this)),this.enterArea(0)}press(e){let t=this.mixer.color,n=this.mixer.press(e,this.time);(n!==t||k(n))&&this.emit({t:`mix`,pig:n,mixed:k(n)})}release(e){this.mixer.release(e)}releaseAll(){this.mixer.releaseAll()}setWeapon(e){e<0||e>=this.opts.weapons||e===this.weapon||(this.weapon=e,this.cool=Math.max(this.cool,.2),this.emit({t:`weapon`,weapon:e}))}cycleWeapon(e){let t=this.opts.weapons;this.setWeapon((this.weapon+e+t)%t)}emit(e){this.events.push(e)}info(){return this.layout.areas[this.area]}coverage(){return this.paint.coverage(this.area)}step(e,t){for(let e of this.enemies)e.px=e.x,e.py=e.y,e.pz=e.z;if(this.boss){let e=this.boss;e.px=e.x,e.py=e.y,e.pz=e.z}if(this.state!==`play`){this.stepDrips(e);return}this.time+=e,this.player.yaw=t.yaw,this.movePlayer(e,t),this.updateCamera(t),this.updateAim(e),this.stepWeapon(e,t),this.stepShots(e),this.stepDrips(e);let n=e*(this.opts.slowmix&&this.mixer.openness(this.time)>0?.35:1);for(let e of this.enemies)ve(this,e,n);this.enemies=this.enemies.filter(e=>!e.dead),this.boss?.step(n),this.stepAsh(n),this.stepMarks(n),this.tutorial?this.tutorial.step(e):this.opts.demo||this.stepArea(e),this.stepEnd(e)}movePlayer(e,t){let n=this.player,r=Math.hypot(t.mx,t.mz),i=r>1?1/r:1,a=Math.sin(t.yaw),o=Math.cos(t.yaw),s=t.mx*i,c=t.mz*i,l=Math.min(1,r);if(n.rollWait-=e,n.coyote-=e,n.early-=e,t.jump&&(n.early=.12),t.dodge&&n.rollWait<=0&&n.roll<=0&&(n.grounded||n.coyote>0)){let e=r>.2?s/l:0,t=r>.2?c/l:-1;n.rx=e*o-t*a,n.rz=-e*a-t*o,n.roll=st,n.rollWait=lt,this.emit({t:`roll`,x:n.x,y:n.y,z:n.z})}n.run=!!t.run&&!t.fire&&c>.5*l&&l>.6&&this.sinceShot>.2&&n.swipe<=0;let u=n.run?8:it,d=(s*o-c*a)*u,f=(-s*a-c*o)*u;if(n.roll>0){let t=ct*(.45+.55*(n.roll/st));n.vx=n.rx*t,n.vz=n.rz*t,n.roll=Math.max(0,n.roll-e)}else{let t=1-Math.exp(-(n.grounded?14:6)*e);n.vx+=(d+n.kx-n.vx)*t,n.vz+=(f+n.kz-n.vz)*t}let p=Math.exp(-6*e);n.kx*=p,n.kz*=p,n.moving=Math.hypot(n.vx,n.vz),n.early>0&&n.coyote>0&&n.roll<=0&&(n.vy=at,n.grounded=!1,n.early=n.coyote=0,this.emit({t:`jump`,x:n.x,y:n.y,z:n.z}));let m=!n.grounded,h=n.y,g=n.vy;if(le(this.near,n,e,ot),n.grounded){n.coyote=.1;let e=n.y-h;m?(g<-2.5&&this.emit({t:`touchdown`,x:n.x,y:n.y,z:n.z,v:-g}),e>.05&&(n.lift-=e)):Math.abs(e)>.05&&(n.lift=Math.max(-1,Math.min(1,n.lift-e)))}n.lift*=Math.exp(-13*e),n.inv=Math.max(0,n.inv-e);let _=n.grounded&&(this.areaDone[this.area]||this.paint.isPainted(this.area,n.x,n.y,n.z));this.sinceShot+=e;let v=this.refilling;this.refilling=_&&this.sinceShot>.35&&this.tanks.some(e=>e<100),this.refilling&&!v&&this.emit({t:`refill`});for(let t=0;t<3;t++){let n=this.tanks[t];this.tanks[t]=Math.min(100,n+(this.refilling?55:n<12?4:0)*e)}let y=this.layout.areas[this.area+1];if(y&&this.areaDone[this.area]){let e=.7;n.x>y.cx0*2+e&&n.x<(y.cx1+1)*2-e&&n.z>y.cz0*2+e&&n.z<(y.cz1+1)*2-e&&this.enterArea(this.area+1)}}updateCamera(e){let t=this.player,n=this.cam,r=Math.cos(e.pitch);n.fx=-Math.sin(e.yaw)*r,n.fy=Math.sin(e.pitch),n.fz=-Math.cos(e.yaw)*r;let i=Math.cos(e.yaw),a=-Math.sin(e.yaw),o=t.y+t.lift+1.62,s=F(this.near,t.x,o,t.z,i,0,a,.85),c=s?Math.max(0,s.t-.25):.6;n.px=t.x+i*c,n.py=o,n.pz=t.z+a*c;let l=F(this.near,n.px,n.py,n.pz,-n.fx,-n.fy,-n.fz,4.3999999999999995);n.dist=l?Math.max(.6,l.t-.3):4.1,n.x=n.px-n.fx*n.dist,n.y=n.py-n.fy*n.dist,n.z=n.pz-n.fz*n.dist}targets(){let e=[];for(let t of this.enemies)t.born<=0&&e.push({x:t.x,y:t.y+t.h*.5,z:t.z,r:t.hitR,pig:t.pig,vx:t.vx,vz:t.vz,hidden:!1,ref:t,part:0});return this.boss&&e.push(...this.boss.targets()),e}visible(e,t,n,r,i,a){let o=r-e,s=i-t,c=a-n,l=Math.hypot(o,s,c)||1;return!F(this.near,e,t,n,o/l,s/l,c/l,l-.05)}updateAim(e){let t=this.cam,n=this.aim,r=F(this.near,t.px,t.py,t.pz,t.fx,t.fy,t.fz,60),i=r?r.t:60;n.x=t.px+t.fx*i,n.y=t.py+t.fy*i,n.z=t.pz+t.fz*i;let a=n.target?.ref;n.target=null,n.match=!1,n.dYaw=0,n.dPitch=0;let o=this.opts.assist?this.opts.touch?.12:.05:0,s=1/0;for(let e of this.targets()){let r=e.x-t.px,a=e.y-t.py,c=e.z-t.pz,l=r*t.fx+a*t.fy+c*t.fz;if(l<.4||l>45)continue;let u=Math.sqrt(Math.max(0,r*r+a*a+c*c-l*l)),d=(u-e.r)/l;if(d>o||d>=s||(u<e.r?l-e.r>i:!this.visible(t.px,t.py,t.pz,e.x,e.y,e.z)))continue;if(s=d,n.target=e,u<e.r*.8||!this.opts.assist)n.x=t.px+t.fx*l,n.y=t.py+t.fy*l,n.z=t.pz+t.fz*l;else{let t=l/42;n.x=e.x+e.vx*t,n.y=e.y,n.z=e.z+e.vz*t}let f=Math.atan2(-r,-c),p=Math.atan2(a,Math.hypot(r,c)),m=Math.atan2(-t.fx,-t.fz);n.dYaw=Math.atan2(Math.sin(f-m),Math.cos(f-m)),n.dPitch=p-Math.asin(t.fy)}n.target&&(n.match=!n.target.hidden&&n.target.pig===this.mixer.color&&n.target.ref.rage<=0),this.aimHold=n.target&&n.target.ref===a?this.aimHold+e:0}stepWeapon(e,t){this.cool-=e,this.dryCool-=e,this.stepSwipe(e,!!t.melee);let n=this.player;if(n.roll>0||n.swipe>.14)return;let r=gt[this.weapon],i=this.weapon!==1||Math.hypot(this.aim.x-this.player.x,this.aim.z-this.player.z)<7,a=this.opts.autofire&&this.aim.match&&i&&this.aimHold>.1&&!n.run;if(!(t.fire||a)||this.cool>0)return;let o=this.mixer.color,s=D(o),c=r.cost/s.length,l=s.map(e=>e===1?0:e===2?1:2);if(l.some(e=>this.tanks[e]<c)){if(this.sinceShot=.36,n.swipeWait<=0&&this.inSwipe().length){this.stepSwipe(0,!0);return}this.dryCool<=0&&(this.dryCool=.6,this.emit({t:`dry`}));return}for(let e of l)this.tanks[e]-=c;this.cool=r.every,this.sinceShot=0,this.stats.shots++;let u=Math.sin(n.yaw),d=Math.cos(n.yaw),f=n.x+.34*d-.62*u,p=n.y+1.18,m=n.z-.34*u-.62*d,h=this.aim.x-f,g=this.aim.y-p,_=this.aim.z-m,v=Math.hypot(h,g,_);if(v<1.2||h*this.cam.fx+g*this.cam.fy+_*this.cam.fz<0?(h=this.cam.fx,g=this.cam.fy,_=this.cam.fz):(h/=v,g/=v,_/=v),this.weapon===0)this.shots.push({kind:0,x:f,y:p,z:m,vx:h*42,vy:g*42,vz:_*42,life:.9,pig:o,g:2});else if(this.weapon===1)for(let e=0;e<2;e++){let e=()=>(this.rng()-.5)*.34,t=13+this.rng()*5;this.shots.push({kind:1,x:f,y:p,z:m,vx:(h+e())*t,vy:(g+e()*.7)*t+.6,vz:(_+e())*t,life:.55,pig:o,g:13})}else{let e=Math.min(v,20),t=Math.max(.35,Math.min(1.15,e/16)),n=e/Math.max(v,.01),r=v<1.2?h*6:(this.aim.x-f)*n,i=v<1.2?0:(this.aim.y-p)*n,a=v<1.2?_*6:(this.aim.z-m)*n;this.shots.push({kind:2,x:f,y:p,z:m,vx:r/t,vy:i/t+9*t,vz:a/t,life:3,pig:o,g:18})}this.emit({t:`shoot`,weapon:this.weapon,pig:o,x:f,y:p,z:m})}inSwipe(){let e=this.player,t=-Math.sin(e.yaw),n=-Math.cos(e.yaw);return this.targets().filter(r=>{let i=r.x-e.x,a=r.z-e.z,o=Math.hypot(i,a)||1;return!r.hidden&&o-r.r<pt&&(i*t+a*n)/o>.3&&r.y-r.r<e.y+2&&r.y+r.r>e.y})}stepSwipe(e,t){let n=this.player;if(n.swipeWait-=e,n.swipe=Math.max(0,n.swipe-e),t&&n.swipeWait<=0&&n.roll<=0&&(n.swipe=ut,n.swipeWait=ft,n.swipeHit=dt,this.emit({t:`swipe`,x:n.x,y:n.y,z:n.z})),n.swipeHit<=0)return;n.swipeHit-=e;let r=-Math.sin(n.yaw),i=-Math.cos(n.yaw),a=this.mixer.color;if(this.ash=this.ash.filter(e=>{let t=e.x-n.x,a=e.z-n.z,o=Math.hypot(t,a)||1;return o>2.4||o>.8&&(t*r+a*i)/o<.1||(this.emit({t:`parry`,x:e.x,y:e.y,z:e.z}),!1)}),n.swipeHit>0)return;for(let e of this.inSwipe()){let t=e.ref;this.hitTarget(e,a,1,e.x-r*e.r*.7,e.y,e.z-i*e.r*.7),t instanceof me||t.dead||t.rage>0||(t.vx+=r*7,t.vz+=i*7,t.state===`wind`&&t.kind!==`tameng`&&(t.state=`rest`,t.st=.35))}let o=n.x+r*1.25,s=n.z+i*1.25;this.visible(n.x,n.y+.6,n.z,o,n.y+.6,s)&&this.floorSplat(o,n.y+.2,s,.75,a)}stepShots(e){let t=this.targets(),n=[];for(let r of this.shots){let i=r.x,a=r.y,o=r.z;r.vy-=r.g*e;let s=r.vx*e,c=r.vy*e,l=r.vz*e,u=Math.hypot(s,c,l)||1e-6,d=s/u,f=c/u,p=l/u,m=F(this.near,i,a,o,d,f,p,u),h=m?m.t:u,g=null;for(let e of t){let t=e.x-i,n=e.y-a,s=e.z-o,c=Math.max(0,Math.min(h,t*d+n*f+s*p)),l=t-d*c,u=n-f*c,m=s-p*c,_=e.r+(r.kind===0?.12:.25);l*l+u*u+m*m<_*_&&(h=c,g=e)}if(r.x=i+d*h,r.y=a+f*h,r.z=o+p*h,r.life-=e,r.kind===2){g||m||r.life<=0?this.burst(r,m):n.push(r);continue}let _=gt[r.kind];g?(this.hitTarget(g,r.pig,_.dmg,r.x,r.y,r.z),r.kind===1&&this.floorSplat(r.x,r.y,r.z,.7,r.pig)):m?this.splatAt(r.x,r.y,r.z,m.nx,m.ny,m.nz,_.splat,r.pig):r.life<=0?r.kind===1&&this.floorSplat(r.x,r.y,r.z,.8,r.pig):n.push(r)}this.shots=n}splatAt(e,t,n,r,i,a,o,s){let c=this.areaAt(e+r*.2,n+a*.2);this.paint.splat(c,e,t,n,o,s);let l=o>2?7:3;for(let a=0;a<l;a++){let a=this.rng()*6.283,l=o*(1+this.rng()*.5),u=.12+this.rng()*.16*Math.min(2,o),d=Math.cos(a)*l,f=Math.sin(a)*l;i>.5?this.paint.splat(c,e+d,t,n+f,u,s):this.paint.splat(c,e+(r?0:d),Math.max(.1,t+f),n+(r?d:0),u,s)}if(i<.5&&i>-.5&&t>.6)for(let i=0;i<2;i++){let i=(this.rng()-.5)*o;this.drips.push({area:c,x:e+(r?0:i),y:t-o*.5,z:n+(r?i:0),end:Math.max(.05,t-o*.8-.4-this.rng()*1.2),next:0,r:.1+this.rng()*.06,pig:s})}this.emit({t:`impact`,x:e,y:t,z:n,nx:r,ny:i,nz:a,pig:s,r:o})}floorSplat(e,t,n,r,i){let a=ce(this.near,e,n,0,t);t-a>3||(this.paint.splat(this.areaAt(e,n),e,a,n,r,i),this.emit({t:`impact`,x:e,y:a,z:n,nx:0,ny:1,nz:0,pig:i,r}))}burst(e,t){let n=gt[2],r=ce(this.near,e.x,e.z,0,e.y+.1);t&&this.splatAt(e.x,e.y,e.z,t.nx,t.ny,t.nz,n.splat,e.pig),(!t||t.ny<.5)&&e.y-r<3&&this.splatAt(e.x,r,e.z,0,1,0,n.splat,e.pig);for(let t of this.targets())Math.hypot(t.x-e.x,t.y-e.y,t.z-e.z)<n.splat+t.r&&this.hitTarget(t,e.pig,n.dmg,t.x,t.y,t.z);this.emit({t:`boom`,x:e.x,y:e.y,z:e.z,r:n.splat})}hitTarget(e,t,n,r,i,a){let o=e.ref;o instanceof me?o.hit(e.part,t,n,r,i,a):o.dead||(o.rage>0?(o.guard=.3,this.emit({t:`blocked`,x:r,y:i,z:a})):t===o.pig?(o.fill+=n/3,o.flash=.12,this.emit({t:`match`,x:r,y:i,z:a,pig:t,fill:o.fill}),o.fill>=.999&&this.melt(o)):this.wrong(o,t,o.pig,r,i,a))}wrong(e,t,n,r,i,a){e.rage=3,this.stats.wrong++,this.emit({t:`wrong`,x:r,y:i,z:a,pig:t,want:n})}melt(e,t=ht){e.dead=!0,this.stats.melted++;let n=ce(this.near,e.x,e.z,0,e.y+.2);this.splatAt(e.x,n,e.z,0,1,0,e.kind===`papan`?2:t,e.pig),this.emit({t:`melt`,x:e.x,y:n,z:e.z,pig:e.pig,kind:e.kind})}areaAt(e,t){let n=(n,r)=>e>n.cx0*2-r&&e<(n.cx1+1)*2+r&&t>n.cz0*2-r&&t<(n.cz1+1)*2+r;if(n(this.info(),.01))return this.area;let r=this.layout.areas.find(e=>n(e,.01));return r?r.index:this.area}stepDrips(e){for(let t of this.drips)t.y-=.9*e,t.next-=.9*e,t.next<=0&&(t.next=t.r*.9,this.paint.splat(t.area,t.x,t.y,t.z,t.r,t.pig));this.drips=this.drips.filter(e=>e.y>e.end)}hurt(e,t){let n=this.player;if(n.inv>0||this.state!==`play`)return;if(n.roll>.05){n.inv=n.roll,this.emit({t:`evade`,x:n.x,y:n.y,z:n.z});return}if(this.tutorial){n.inv=1;return}this.hearts--,n.inv=1.7;let r=n.x-e,i=n.z-t,a=Math.hypot(r,i)||1;n.kx=r/a*9,n.kz=i/a*9,this.emit({t:`hurt`,hearts:this.hearts}),this.hearts<=0&&(this.state=`lost`,this.stats.deaths++,this.emit({t:`lose`}))}stepAsh(e){let t=this.player;this.ash=this.ash.filter(n=>{let r=Math.hypot(n.vx,n.vy,n.vz)||1e-6;if(F(this.near,n.x,n.y,n.z,n.vx/r,n.vy/r,n.vz/r,r*e))return this.emit({t:`boom`,x:n.x,y:n.y,z:n.z,r:.4}),!1;n.x+=n.vx*e,n.y+=n.vy*e,n.z+=n.vz*e,n.life-=e;let i=Math.max(t.y-n.y,0,n.y-(t.y+t.h));return Math.hypot(n.x-t.x,i,n.z-t.z)<n.r+t.r?(this.hurt(n.x,n.z),t.roll>0&&n.life>0):n.life>0})}stepMarks(e){let t=this.player;for(let n of this.marks)n.t+=e,n.t<n.delay||(n.done=!0,Math.hypot(t.x-n.x,t.z-n.z)<n.r+t.r*.5&&t.y-n.y<(n.fall?1.5:.45)&&n.y-t.y<1.5&&this.hurt(n.x,n.z),this.emit({t:n.fall?`boom`:`land`,x:n.x,y:n.y,z:n.z,r:n.r}));this.marks=this.marks.filter(e=>!e.done)}enterArea(e){this.area=e;let t=this.info();e>0&&(this.layout.gates[e-1].solid=!0),this.near=[...this.layout.boxes,...this.layout.gates].filter(e=>e.x1>t.cx0*2-6&&e.x0<(t.cx1+1)*2+6&&e.z1>t.cz0*2-6&&e.z0<(t.cz1+1)*2+6),this.flow=new we(this.layout,t),this.wave=0,this.pending=[],this.spawnT=1.1,this.enemies=[],this.ash=[],this.marks=[],this.shots=[],this.boss=null,t.def.boss&&(this.boss=new me(this,t.def.boss,t)),this.emit({t:`areaEnter`,area:e}),this.boss&&this.emit({t:`bossIn`,x:this.boss.x,y:0,z:this.boss.z,pig:this.boss.core})}retry(){if(this.state!==`lost`)return;this.state=`play`,this.hearts=3,this.tanks=[100,100,100];let e={...this.info().start,yaw:this.info().entrance.yaw},t=this.player;t.x=e.x,t.y=0,t.z=e.z,t.vx=t.vy=t.vz=t.kx=t.kz=0,t.inv=1.5,t.yaw=e.yaw,t.roll=t.rollWait=t.swipe=t.swipeWait=t.early=t.coyote=t.lift=0,t.swipeHit=-1,t.grounded=!0,t.run=!1,this.cool=0,this.mixer.releaseAll(),this.enterArea(this.area)}randomPig(e){let t=C.filter(t=>this.def.colors.includes(t)&&(e!==`tameng`||k(t))),n=this.enemies.map(e=>e.pig),r=t.filter(e=>!n.includes(e)),i=r.length?r:t;return i[Math.floor(this.rng()*i.length)]}spawn(e,t,n){let r=this.info(),i=this.player,a=n;if(!a){let e=r.spawns.filter(e=>Math.hypot(e.x-i.x,e.z-i.z)>6&&!this.enemies.some(t=>Math.hypot(t.x-e.x,t.z-e.z)<1.5)),t=e.length?e:r.spawns;a=t[Math.floor(this.rng()*t.length)]}let o=ge(this.nextId++,e,t,a.x,a.z,this.rng);return o.yaw=Math.atan2(-(i.x-o.x),-(i.z-o.z)),this.enemies.push(o),this.emit({t:`spawn`,x:o.x,y:o.y,z:o.z}),o}stepArea(e){let t=this.info();if(this.flow.target(this.player.x,this.player.z),this.areaDone[this.area]||this.boss)return;if(this.coverage()>=.8){this.finishArea();return}if(this.spawnT-=e,this.spawnT>0)return;let n=this.enemies.length;if(this.pending.length){if(n>=mt)return;let e=this.pending.shift();this.spawn(e.kind,e.pig),this.spawnT=.8}else if(this.wave<t.def.waves.length){if(n>1)return;this.pending=this.parseWave(t.def.waves[this.wave++]),this.spawnT=this.wave===1?.2:1.2}else n<2&&(this.spawn(`kelabu`,this.randomPig(`kelabu`)),this.spawnT=4.5)}parseWave(e){let t={K:`kelabu`,P:`pelompat`,T:`tameng`,B:`bunglon`};return e.trim().split(/\s+/).map(e=>{let n=t[e[0]];if(!n)throw Error(`Gelombang tidak dikenal: ${e}`);return{kind:n,pig:j(e[1])??this.randomPig(n)}})}finishArea(){if(!this.areaDone[this.area]){this.areaDone[this.area]=!0;for(let e of this.enemies)e.dead||this.melt(e);this.enemies=[],this.ash=[],this.marks=[],this.pending=[],this.tanks=[100,100,100],this.hearts=3,this.emit({t:`areaDone`,area:this.area}),this.area<this.layout.areas.length-1?this.layout.gates[this.area].solid=!1:this.endT=2.6}}stepEnd(e){this.endT<0||(this.endT-=e,this.endT<0&&(this.state=`won`,this.emit({t:`win`})))}},vt=(e,t)=>Math.atan2(Math.sin(t-e),Math.cos(t-e)),yt=class{sim;mode=`judul`;spin=0;yaw=0;pitch=0;face=0;t=0;act=0;goal={yaw:0,pitch:0,fire:!1,until:1.5};zoom=0;constructor(e){this.sim=e,e.opts.demo=!0;let t=e.info(),n=e.player,r=(t.cx0+t.cx1+1)*2/2,i=(t.cz0+t.cz1+1)*2/2,a=-1/0;for(let o=t.cx0;o<=t.cx1;o++)for(let s=t.cz0;s<=t.cz1;s++){let t=(o+.5)*2,c=(s+.5)*2;if(!e.near.some(e=>e.solid&&t>e.x0-.9&&t<e.x1+.9&&c>e.z0-.9&&c<e.z1+.9))for(let o=0;o<12;o++){let s=o/12*Math.PI*2,l=(n,r)=>F(e.near,t,r,c,-Math.sin(s+n),0,-Math.cos(s+n),24)?.t??24,u=Math.min(l(0,1.1),l(.35,1.1),l(-.35,1.1)),d=l(Math.PI,1.6),f=Math.min(l(Math.PI+.6,1.6),l(Math.PI-.6,1.6)),p=Math.min(u,6)*2-Math.abs(d-8)*.5-Math.abs(f-9)*.25-Math.hypot(t-r,c-i)*.12;p>a&&(a=p,n.x=t,n.z=c,this.face=s)}}this.yaw=this.face+.35,n.yaw=this.yaw}plan(){let e=this.act++%4,t=Math.random;if(this.goal=e===0?{yaw:this.face+.3,pitch:0,fire:!1,until:this.t+3.6}:{yaw:this.face+(e===2?-1.35:2.2+e*.45)+(t()-.5)*.7,pitch:e===3?.12:-.18-t()*.25,fire:!0,until:this.t+2},this.goal.fire){let e=this.sim.def.colors,n=e[Math.floor(t()*e.length)];this.sim.mixer.set(n),this.sim.tanks=[100,100,100]}}step(e){this.t+=e;let t=this.mode===`lemari`;!t&&this.t>this.goal.until&&this.plan();let n=this.goal,r=t?this.face+this.spin:n.yaw,i=1-Math.exp(-(t?9:5)*e),a=vt(this.yaw,r);this.yaw+=a*i,this.pitch+=((t?0:n.pitch)-this.pitch)*i;let o=!t&&n.fire&&Math.abs(a)<.25&&this.t<n.until-.5&&this.sim.paint.log.length<900,s={mx:0,mz:0,yaw:this.yaw+(o?Math.sin(this.t*3.1)*.22:0),pitch:this.pitch,fire:o};this.sim.step(e,s),this.sim.stats.shots=0,this.zoom+=(+!!t-this.zoom)*(1-Math.exp(-5*e))}view(e,t){let n=this.sim.player,r=this.zoom,i=e<t,a=(i?5.4:4.5)-r*(i?1:1.1),o=this.face+Math.sin(this.t*.11)*.16*(1-r),s=-Math.sin(o),c=-Math.cos(o),l=F(this.sim.near,n.x,1.2,n.z,s,0,c,a+.3),u=Math.max(1.6,Math.min(a,l?l.t-.3:a)),d=1.28+(1-r)*.12,f=i?0:-.26-(1-r)*(e<800?.08:.02),p=i?.15+r*.1:0;return{pitch:this.pitch,aiming:this.goal.fire&&this.mode===`judul`,orbit:{x:n.x+s*u,y:d,z:n.z+c*u,tx:n.x,ty:.98,tz:n.z,sx:f,sy:p}}}},bt=`attached`,xt=1e3,St=1001,Ct=1002,wt=1003,Tt=1004,Et=1005,en=1006,tn=1007,nn=1008,rn=1009,an=1010,on=1011,sn=1012,cn=1013,ln=1014,un=1015,dn=1016,fn=1017,pn=1018,mn=1020,hn=35902,gn=35899,_n=1021,vn=1022,yn=1023,bn=1026,xn=1027,Sn=1028,Cn=1029,wn=1030,Tn=1031,En=1033,er=33776,tr=33777,nr=33778,rr=33779,ir=35840,ar=35841,or=35842,sr=35843,cr=36196,lr=37492,ur=37496,dr=37488,fr=37489,pr=37490,mr=37491,hr=37808,gr=37809,_r=37810,vr=37811,yr=37812,br=37813,xr=37814,Sr=37815,Cr=37816,wr=37817,Tr=37818,Er=37819,ei=37820,ti=37821,ni=36492,ri=36494,ii=36495,ai=36283,oi=36284,si=36285,ci=36286,li=2300,ui=2301,di=2302,fi=2303,pi=2400,mi=2401,hi=2402,gi=3200,_i=3201,vi=`srgb`,yi=`srgb-linear`,bi=`linear`,xi=`srgb`,Si=7680,Ci=35044,wi=35048,Ti=2e3;function Ei(e){for(let t=e.length-1;t>=0;--t)if(e[t]>=65535)return!0;return!1}function ea(e){return ArrayBuffer.isView(e)&&!(e instanceof DataView)}function ta(e){return document.createElementNS(`http://www.w3.org/1999/xhtml`,e)}function na(){let e=ta(`canvas`);return e.style.display=`block`,e}var ra={};function ia(...e){let t=`THREE.`+e.shift();console.log(t,...e)}function aa(e){let t=e[0];if(typeof t==`string`&&t.startsWith(`TSL:`)){let t=e[1];t&&t.isStackTrace?e[0]+=` `+t.getLocation():e[1]=`Stack trace not available. Enable "THREE.Node.captureStackTrace" to capture stack traces.`}return e}function z(...e){e=aa(e);let t=`THREE.`+e.shift();{let n=e[0];n&&n.isStackTrace?console.warn(n.getError(t)):console.warn(t,...e)}}function B(...e){e=aa(e);let t=`THREE.`+e.shift();{let n=e[0];n&&n.isStackTrace?console.error(n.getError(t)):console.error(t,...e)}}function oa(...e){let t=e.join(` `);t in ra||(ra[t]=!0,z(...e))}function sa(e,t,n){return new Promise(function(r,i){function a(){switch(e.clientWaitSync(t,e.SYNC_FLUSH_COMMANDS_BIT,0)){case e.WAIT_FAILED:i();break;case e.TIMEOUT_EXPIRED:setTimeout(a,n);break;default:r()}}setTimeout(a,n)})}var ca={0:0,2:6,4:4,3:5,1:1,6:2,7:7,5:3},la=class{addEventListener(e,t){this._listeners===void 0&&(this._listeners={});let n=this._listeners;n[e]===void 0&&(n[e]=[]),n[e].indexOf(t)===-1&&n[e].push(t)}hasEventListener(e,t){let n=this._listeners;return n!==void 0&&n[e]!==void 0&&n[e].indexOf(t)!==-1}removeEventListener(e,t){let n=this._listeners;if(n===void 0)return;let r=n[e];if(r!==void 0){let e=r.indexOf(t);e!==-1&&r.splice(e,1)}}dispatchEvent(e){let t=this._listeners;if(t===void 0)return;let n=t[e.type];if(n!==void 0){e.target=this;let t=n.slice(0);for(let n=0,r=t.length;n<r;n++)t[n].call(this,e);e.target=null}}},ua=`00.01.02.03.04.05.06.07.08.09.0a.0b.0c.0d.0e.0f.10.11.12.13.14.15.16.17.18.19.1a.1b.1c.1d.1e.1f.20.21.22.23.24.25.26.27.28.29.2a.2b.2c.2d.2e.2f.30.31.32.33.34.35.36.37.38.39.3a.3b.3c.3d.3e.3f.40.41.42.43.44.45.46.47.48.49.4a.4b.4c.4d.4e.4f.50.51.52.53.54.55.56.57.58.59.5a.5b.5c.5d.5e.5f.60.61.62.63.64.65.66.67.68.69.6a.6b.6c.6d.6e.6f.70.71.72.73.74.75.76.77.78.79.7a.7b.7c.7d.7e.7f.80.81.82.83.84.85.86.87.88.89.8a.8b.8c.8d.8e.8f.90.91.92.93.94.95.96.97.98.99.9a.9b.9c.9d.9e.9f.a0.a1.a2.a3.a4.a5.a6.a7.a8.a9.aa.ab.ac.ad.ae.af.b0.b1.b2.b3.b4.b5.b6.b7.b8.b9.ba.bb.bc.bd.be.bf.c0.c1.c2.c3.c4.c5.c6.c7.c8.c9.ca.cb.cc.cd.ce.cf.d0.d1.d2.d3.d4.d5.d6.d7.d8.d9.da.db.dc.dd.de.df.e0.e1.e2.e3.e4.e5.e6.e7.e8.e9.ea.eb.ec.ed.ee.ef.f0.f1.f2.f3.f4.f5.f6.f7.f8.f9.fa.fb.fc.fd.fe.ff`.split(`.`),da=Math.PI/180,fa=180/Math.PI;function pa(){let e=Math.random()*0xffffffff|0,t=Math.random()*0xffffffff|0,n=Math.random()*0xffffffff|0,r=Math.random()*0xffffffff|0;return(ua[e&255]+ua[e>>8&255]+ua[e>>16&255]+ua[e>>24&255]+`-`+ua[t&255]+ua[t>>8&255]+`-`+ua[t>>16&15|64]+ua[t>>24&255]+`-`+ua[n&63|128]+ua[n>>8&255]+`-`+ua[n>>16&255]+ua[n>>24&255]+ua[r&255]+ua[r>>8&255]+ua[r>>16&255]+ua[r>>24&255]).toLowerCase()}function ma(e,t,n){return Math.max(t,Math.min(n,e))}function ha(e,t){return(e%t+t)%t}function ga(e,t,n){return(1-n)*e+n*t}function _a(e){return 2**Math.floor(Math.log2(e))}function va(e){switch(e.constructor){case Uint32Array:return 0xffffffff;case Uint16Array:return 65535;case Uint8Array:case Uint8ClampedArray:return 255;case Int32Array:return 0x7fffffff;case Int16Array:return 32767;case Int8Array:return 127}}function ya(e,t){if(t.constructor===Float32Array||typeof Float16Array<`u`&&t.constructor===Float16Array)return e;let n=va(t);if(n===void 0)throw Error(`THREE.MathUtils: Invalid component type.`);return Math.max(e/n,-1)}function ba(e,t){if(t.constructor===Float32Array||typeof Float16Array<`u`&&t.constructor===Float16Array)return e;let n=va(t);if(n===void 0)throw Error(`THREE.MathUtils: Invalid component type.`);return Math.round(e*n)}var V=class{static{this.prototype.isVector2=!0}constructor(e=0,t=0){this.x=e,this.y=t}get width(){return this.x}set width(e){this.x=e}get height(){return this.y}set height(e){this.y=e}set(e,t){return this.x=e,this.y=t,this}setScalar(e){return this.x=e,this.y=e,this}setX(e){return this.x=e,this}setY(e){return this.y=e,this}setComponent(e,t){switch(e){case 0:this.x=t;break;case 1:this.y=t;break;default:throw Error(`THREE.Vector2: index is out of range: `+e)}return this}getComponent(e){switch(e){case 0:return this.x;case 1:return this.y;default:throw Error(`THREE.Vector2: index is out of range: `+e)}}clone(){return new this.constructor(this.x,this.y)}copy(e){return this.x=e.x,this.y=e.y,this}add(e){return this.x+=e.x,this.y+=e.y,this}addScalar(e){return this.x+=e,this.y+=e,this}addVectors(e,t){return this.x=e.x+t.x,this.y=e.y+t.y,this}addScaledVector(e,t){return this.x+=e.x*t,this.y+=e.y*t,this}sub(e){return this.x-=e.x,this.y-=e.y,this}subScalar(e){return this.x-=e,this.y-=e,this}subVectors(e,t){return this.x=e.x-t.x,this.y=e.y-t.y,this}multiply(e){return this.x*=e.x,this.y*=e.y,this}multiplyScalar(e){return this.x*=e,this.y*=e,this}divide(e){return this.x/=e.x,this.y/=e.y,this}divideScalar(e){return this.multiplyScalar(1/e)}applyMatrix3(e){let t=this.x,n=this.y,r=e.elements;return this.x=r[0]*t+r[3]*n+r[6],this.y=r[1]*t+r[4]*n+r[7],this}min(e){return this.x=Math.min(this.x,e.x),this.y=Math.min(this.y,e.y),this}max(e){return this.x=Math.max(this.x,e.x),this.y=Math.max(this.y,e.y),this}clamp(e,t){return this.x=ma(this.x,e.x,t.x),this.y=ma(this.y,e.y,t.y),this}clampScalar(e,t){return this.x=ma(this.x,e,t),this.y=ma(this.y,e,t),this}clampLength(e,t){let n=this.length();return this.divideScalar(n||1).multiplyScalar(ma(n,e,t))}floor(){return this.x=Math.floor(this.x),this.y=Math.floor(this.y),this}ceil(){return this.x=Math.ceil(this.x),this.y=Math.ceil(this.y),this}round(){return this.x=Math.round(this.x),this.y=Math.round(this.y),this}roundToZero(){return this.x=Math.trunc(this.x),this.y=Math.trunc(this.y),this}negate(){return this.x=-this.x,this.y=-this.y,this}dot(e){return this.x*e.x+this.y*e.y}cross(e){return this.x*e.y-this.y*e.x}lengthSq(){return this.x*this.x+this.y*this.y}length(){return Math.sqrt(this.x*this.x+this.y*this.y)}manhattanLength(){return Math.abs(this.x)+Math.abs(this.y)}normalize(){return this.divideScalar(this.length()||1)}angle(){return Math.atan2(-this.y,-this.x)+Math.PI}angleTo(e){let t=Math.sqrt(this.lengthSq()*e.lengthSq());if(t===0)return Math.PI/2;let n=this.dot(e)/t;return Math.acos(ma(n,-1,1))}distanceTo(e){return Math.sqrt(this.distanceToSquared(e))}distanceToSquared(e){let t=this.x-e.x,n=this.y-e.y;return t*t+n*n}manhattanDistanceTo(e){return Math.abs(this.x-e.x)+Math.abs(this.y-e.y)}setLength(e){return this.normalize().multiplyScalar(e)}lerp(e,t){return this.x+=(e.x-this.x)*t,this.y+=(e.y-this.y)*t,this}lerpVectors(e,t,n){return this.x=e.x+(t.x-e.x)*n,this.y=e.y+(t.y-e.y)*n,this}equals(e){return e.x===this.x&&e.y===this.y}fromArray(e,t=0){return this.x=e[t],this.y=e[t+1],this}toArray(e=[],t=0){return e[t]=this.x,e[t+1]=this.y,e}fromBufferAttribute(e,t){return this.x=e.getX(t),this.y=e.getY(t),this}rotateAround(e,t){let n=Math.cos(t),r=Math.sin(t),i=this.x-e.x,a=this.y-e.y;return this.x=i*n-a*r+e.x,this.y=i*r+a*n+e.y,this}random(){return this.x=Math.random(),this.y=Math.random(),this}*[Symbol.iterator](){yield this.x,yield this.y}},xa=class{constructor(e=0,t=0,n=0,r=1){this.isQuaternion=!0,this._x=e,this._y=t,this._z=n,this._w=r}static slerpFlat(e,t,n,r,i,a,o){let s=n[r+0],c=n[r+1],l=n[r+2],u=n[r+3],d=i[a+0],f=i[a+1],p=i[a+2],m=i[a+3];if(u!==m||s!==d||c!==f||l!==p){let e=s*d+c*f+l*p+u*m;e<0&&(d=-d,f=-f,p=-p,m=-m,e=-e);let t=1-o;if(e<.9995){let n=Math.acos(e),r=Math.sin(n);t=Math.sin(t*n)/r,o=Math.sin(o*n)/r,s=s*t+d*o,c=c*t+f*o,l=l*t+p*o,u=u*t+m*o}else{s=s*t+d*o,c=c*t+f*o,l=l*t+p*o,u=u*t+m*o;let e=1/Math.sqrt(s*s+c*c+l*l+u*u);s*=e,c*=e,l*=e,u*=e}}e[t]=s,e[t+1]=c,e[t+2]=l,e[t+3]=u}static multiplyQuaternionsFlat(e,t,n,r,i,a){let o=n[r],s=n[r+1],c=n[r+2],l=n[r+3],u=i[a],d=i[a+1],f=i[a+2],p=i[a+3];return e[t]=o*p+l*u+s*f-c*d,e[t+1]=s*p+l*d+c*u-o*f,e[t+2]=c*p+l*f+o*d-s*u,e[t+3]=l*p-o*u-s*d-c*f,e}get x(){return this._x}set x(e){this._x=e,this._onChangeCallback()}get y(){return this._y}set y(e){this._y=e,this._onChangeCallback()}get z(){return this._z}set z(e){this._z=e,this._onChangeCallback()}get w(){return this._w}set w(e){this._w=e,this._onChangeCallback()}set(e,t,n,r){return this._x=e,this._y=t,this._z=n,this._w=r,this._onChangeCallback(),this}clone(){return new this.constructor(this._x,this._y,this._z,this._w)}copy(e){return this._x=e.x,this._y=e.y,this._z=e.z,this._w=e.w,this._onChangeCallback(),this}setFromEuler(e,t=!0){let n=e._x,r=e._y,i=e._z,a=e._order,o=Math.cos,s=Math.sin,c=o(n/2),l=o(r/2),u=o(i/2),d=s(n/2),f=s(r/2),p=s(i/2);switch(a){case`XYZ`:this._x=d*l*u+c*f*p,this._y=c*f*u-d*l*p,this._z=c*l*p+d*f*u,this._w=c*l*u-d*f*p;break;case`YXZ`:this._x=d*l*u+c*f*p,this._y=c*f*u-d*l*p,this._z=c*l*p-d*f*u,this._w=c*l*u+d*f*p;break;case`ZXY`:this._x=d*l*u-c*f*p,this._y=c*f*u+d*l*p,this._z=c*l*p+d*f*u,this._w=c*l*u-d*f*p;break;case`ZYX`:this._x=d*l*u-c*f*p,this._y=c*f*u+d*l*p,this._z=c*l*p-d*f*u,this._w=c*l*u+d*f*p;break;case`YZX`:this._x=d*l*u+c*f*p,this._y=c*f*u+d*l*p,this._z=c*l*p-d*f*u,this._w=c*l*u-d*f*p;break;case`XZY`:this._x=d*l*u-c*f*p,this._y=c*f*u-d*l*p,this._z=c*l*p+d*f*u,this._w=c*l*u+d*f*p;break;default:z(`Quaternion: .setFromEuler() encountered an unknown order: `+a)}return t===!0&&this._onChangeCallback(),this}setFromAxisAngle(e,t){let n=t/2,r=Math.sin(n);return this._x=e.x*r,this._y=e.y*r,this._z=e.z*r,this._w=Math.cos(n),this._onChangeCallback(),this}setFromRotationMatrix(e){let t=e.elements,n=t[0],r=t[4],i=t[8],a=t[1],o=t[5],s=t[9],c=t[2],l=t[6],u=t[10],d=n+o+u;if(d>0){let e=.5/Math.sqrt(d+1);this._w=.25/e,this._x=(l-s)*e,this._y=(i-c)*e,this._z=(a-r)*e}else if(n>o&&n>u){let e=2*Math.sqrt(1+n-o-u);this._w=(l-s)/e,this._x=.25*e,this._y=(r+a)/e,this._z=(i+c)/e}else if(o>u){let e=2*Math.sqrt(1+o-n-u);this._w=(i-c)/e,this._x=(r+a)/e,this._y=.25*e,this._z=(s+l)/e}else{let e=2*Math.sqrt(1+u-n-o);this._w=(a-r)/e,this._x=(i+c)/e,this._y=(s+l)/e,this._z=.25*e}return this._onChangeCallback(),this}setFromUnitVectors(e,t){let n=e.dot(t)+1;return n<1e-8?(n=0,Math.abs(e.x)>Math.abs(e.z)?(this._x=-e.y,this._y=e.x,this._z=0,this._w=n):(this._x=0,this._y=-e.z,this._z=e.y,this._w=n)):(this._x=e.y*t.z-e.z*t.y,this._y=e.z*t.x-e.x*t.z,this._z=e.x*t.y-e.y*t.x,this._w=n),this.normalize()}angleTo(e){return 2*Math.acos(Math.abs(ma(this.dot(e),-1,1)))}rotateTowards(e,t){let n=this.angleTo(e);if(n===0)return this;let r=Math.min(1,t/n);return this.slerp(e,r),this}identity(){return this.set(0,0,0,1)}invert(){return this.conjugate()}conjugate(){return this._x*=-1,this._y*=-1,this._z*=-1,this._onChangeCallback(),this}dot(e){return this._x*e._x+this._y*e._y+this._z*e._z+this._w*e._w}lengthSq(){return this._x*this._x+this._y*this._y+this._z*this._z+this._w*this._w}length(){return Math.sqrt(this._x*this._x+this._y*this._y+this._z*this._z+this._w*this._w)}normalize(){let e=this.length();return e===0?(this._x=0,this._y=0,this._z=0,this._w=1):(e=1/e,this._x*=e,this._y*=e,this._z*=e,this._w*=e),this._onChangeCallback(),this}multiply(e){return this.multiplyQuaternions(this,e)}premultiply(e){return this.multiplyQuaternions(e,this)}multiplyQuaternions(e,t){let n=e._x,r=e._y,i=e._z,a=e._w,o=t._x,s=t._y,c=t._z,l=t._w;return this._x=n*l+a*o+r*c-i*s,this._y=r*l+a*s+i*o-n*c,this._z=i*l+a*c+n*s-r*o,this._w=a*l-n*o-r*s-i*c,this._onChangeCallback(),this}slerp(e,t){let n=e._x,r=e._y,i=e._z,a=e._w,o=this.dot(e);o<0&&(n=-n,r=-r,i=-i,a=-a,o=-o);let s=1-t;if(o<.9995){let e=Math.acos(o),c=Math.sin(e);s=Math.sin(s*e)/c,t=Math.sin(t*e)/c,this._x=this._x*s+n*t,this._y=this._y*s+r*t,this._z=this._z*s+i*t,this._w=this._w*s+a*t,this._onChangeCallback()}else this._x=this._x*s+n*t,this._y=this._y*s+r*t,this._z=this._z*s+i*t,this._w=this._w*s+a*t,this.normalize();return this}slerpQuaternions(e,t,n){return this.copy(e).slerp(t,n)}random(){let e=2*Math.PI*Math.random(),t=2*Math.PI*Math.random(),n=Math.random(),r=Math.sqrt(1-n),i=Math.sqrt(n);return this.set(r*Math.sin(e),r*Math.cos(e),i*Math.sin(t),i*Math.cos(t))}equals(e){return e._x===this._x&&e._y===this._y&&e._z===this._z&&e._w===this._w}fromArray(e,t=0){return this._x=e[t],this._y=e[t+1],this._z=e[t+2],this._w=e[t+3],this._onChangeCallback(),this}toArray(e=[],t=0){return e[t]=this._x,e[t+1]=this._y,e[t+2]=this._z,e[t+3]=this._w,e}fromBufferAttribute(e,t){return this._x=e.getX(t),this._y=e.getY(t),this._z=e.getZ(t),this._w=e.getW(t),this._onChangeCallback(),this}toJSON(){return this.toArray()}_onChange(e){return this._onChangeCallback=e,this}_onChangeCallback(){}*[Symbol.iterator](){yield this._x,yield this._y,yield this._z,yield this._w}},H=class{static{this.prototype.isVector3=!0}constructor(e=0,t=0,n=0){this.x=e,this.y=t,this.z=n}set(e,t,n){return n===void 0&&(n=this.z),this.x=e,this.y=t,this.z=n,this}setScalar(e){return this.x=e,this.y=e,this.z=e,this}setX(e){return this.x=e,this}setY(e){return this.y=e,this}setZ(e){return this.z=e,this}setComponent(e,t){switch(e){case 0:this.x=t;break;case 1:this.y=t;break;case 2:this.z=t;break;default:throw Error(`THREE.Vector3: index is out of range: `+e)}return this}getComponent(e){switch(e){case 0:return this.x;case 1:return this.y;case 2:return this.z;default:throw Error(`THREE.Vector3: index is out of range: `+e)}}clone(){return new this.constructor(this.x,this.y,this.z)}copy(e){return this.x=e.x,this.y=e.y,this.z=e.z,this}add(e){return this.x+=e.x,this.y+=e.y,this.z+=e.z,this}addScalar(e){return this.x+=e,this.y+=e,this.z+=e,this}addVectors(e,t){return this.x=e.x+t.x,this.y=e.y+t.y,this.z=e.z+t.z,this}addScaledVector(e,t){return this.x+=e.x*t,this.y+=e.y*t,this.z+=e.z*t,this}sub(e){return this.x-=e.x,this.y-=e.y,this.z-=e.z,this}subScalar(e){return this.x-=e,this.y-=e,this.z-=e,this}subVectors(e,t){return this.x=e.x-t.x,this.y=e.y-t.y,this.z=e.z-t.z,this}multiply(e){return this.x*=e.x,this.y*=e.y,this.z*=e.z,this}multiplyScalar(e){return this.x*=e,this.y*=e,this.z*=e,this}multiplyVectors(e,t){return this.x=e.x*t.x,this.y=e.y*t.y,this.z=e.z*t.z,this}applyEuler(e){return this.applyQuaternion(Ca.setFromEuler(e))}applyAxisAngle(e,t){return this.applyQuaternion(Ca.setFromAxisAngle(e,t))}applyMatrix3(e){let t=this.x,n=this.y,r=this.z,i=e.elements;return this.x=i[0]*t+i[3]*n+i[6]*r,this.y=i[1]*t+i[4]*n+i[7]*r,this.z=i[2]*t+i[5]*n+i[8]*r,this}applyNormalMatrix(e){return this.applyMatrix3(e).normalize()}applyMatrix4(e){let t=this.x,n=this.y,r=this.z,i=e.elements,a=1/(i[3]*t+i[7]*n+i[11]*r+i[15]);return this.x=(i[0]*t+i[4]*n+i[8]*r+i[12])*a,this.y=(i[1]*t+i[5]*n+i[9]*r+i[13])*a,this.z=(i[2]*t+i[6]*n+i[10]*r+i[14])*a,this}applyQuaternion(e){let t=this.x,n=this.y,r=this.z,i=e.x,a=e.y,o=e.z,s=e.w,c=2*(a*r-o*n),l=2*(o*t-i*r),u=2*(i*n-a*t);return this.x=t+s*c+a*u-o*l,this.y=n+s*l+o*c-i*u,this.z=r+s*u+i*l-a*c,this}project(e){return this.applyMatrix4(e.matrixWorldInverse).applyMatrix4(e.projectionMatrix)}unproject(e){return this.applyMatrix4(e.projectionMatrixInverse).applyMatrix4(e.matrixWorld)}transformDirection(e){let t=this.x,n=this.y,r=this.z,i=e.elements;return this.x=i[0]*t+i[4]*n+i[8]*r,this.y=i[1]*t+i[5]*n+i[9]*r,this.z=i[2]*t+i[6]*n+i[10]*r,this.normalize()}divide(e){return this.x/=e.x,this.y/=e.y,this.z/=e.z,this}divideScalar(e){return this.multiplyScalar(1/e)}min(e){return this.x=Math.min(this.x,e.x),this.y=Math.min(this.y,e.y),this.z=Math.min(this.z,e.z),this}max(e){return this.x=Math.max(this.x,e.x),this.y=Math.max(this.y,e.y),this.z=Math.max(this.z,e.z),this}clamp(e,t){return this.x=ma(this.x,e.x,t.x),this.y=ma(this.y,e.y,t.y),this.z=ma(this.z,e.z,t.z),this}clampScalar(e,t){return this.x=ma(this.x,e,t),this.y=ma(this.y,e,t),this.z=ma(this.z,e,t),this}clampLength(e,t){let n=this.length();return this.divideScalar(n||1).multiplyScalar(ma(n,e,t))}floor(){return this.x=Math.floor(this.x),this.y=Math.floor(this.y),this.z=Math.floor(this.z),this}ceil(){return this.x=Math.ceil(this.x),this.y=Math.ceil(this.y),this.z=Math.ceil(this.z),this}round(){return this.x=Math.round(this.x),this.y=Math.round(this.y),this.z=Math.round(this.z),this}roundToZero(){return this.x=Math.trunc(this.x),this.y=Math.trunc(this.y),this.z=Math.trunc(this.z),this}negate(){return this.x=-this.x,this.y=-this.y,this.z=-this.z,this}dot(e){return this.x*e.x+this.y*e.y+this.z*e.z}lengthSq(){return this.x*this.x+this.y*this.y+this.z*this.z}length(){return Math.sqrt(this.x*this.x+this.y*this.y+this.z*this.z)}manhattanLength(){return Math.abs(this.x)+Math.abs(this.y)+Math.abs(this.z)}normalize(){return this.divideScalar(this.length()||1)}setLength(e){return this.normalize().multiplyScalar(e)}lerp(e,t){return this.x+=(e.x-this.x)*t,this.y+=(e.y-this.y)*t,this.z+=(e.z-this.z)*t,this}lerpVectors(e,t,n){return this.x=e.x+(t.x-e.x)*n,this.y=e.y+(t.y-e.y)*n,this.z=e.z+(t.z-e.z)*n,this}cross(e){return this.crossVectors(this,e)}crossVectors(e,t){let n=e.x,r=e.y,i=e.z,a=t.x,o=t.y,s=t.z;return this.x=r*s-i*o,this.y=i*a-n*s,this.z=n*o-r*a,this}projectOnVector(e){let t=e.lengthSq();if(t===0)return this.set(0,0,0);let n=e.dot(this)/t;return this.copy(e).multiplyScalar(n)}projectOnPlane(e){return Sa.copy(this).projectOnVector(e),this.sub(Sa)}reflect(e){return this.sub(Sa.copy(e).multiplyScalar(2*this.dot(e)))}angleTo(e){let t=Math.sqrt(this.lengthSq()*e.lengthSq());if(t===0)return Math.PI/2;let n=this.dot(e)/t;return Math.acos(ma(n,-1,1))}distanceTo(e){return Math.sqrt(this.distanceToSquared(e))}distanceToSquared(e){let t=this.x-e.x,n=this.y-e.y,r=this.z-e.z;return t*t+n*n+r*r}manhattanDistanceTo(e){return Math.abs(this.x-e.x)+Math.abs(this.y-e.y)+Math.abs(this.z-e.z)}setFromSpherical(e){return this.setFromSphericalCoords(e.radius,e.phi,e.theta)}setFromSphericalCoords(e,t,n){let r=Math.sin(t)*e;return this.x=r*Math.sin(n),this.y=Math.cos(t)*e,this.z=r*Math.cos(n),this}setFromCylindrical(e){return this.setFromCylindricalCoords(e.radius,e.theta,e.y)}setFromCylindricalCoords(e,t,n){return this.x=e*Math.sin(t),this.y=n,this.z=e*Math.cos(t),this}setFromMatrixPosition(e){let t=e.elements;return this.x=t[12],this.y=t[13],this.z=t[14],this}setFromMatrixScale(e){let t=this.setFromMatrixColumn(e,0).length(),n=this.setFromMatrixColumn(e,1).length(),r=this.setFromMatrixColumn(e,2).length();return this.x=t,this.y=n,this.z=r,this}setFromMatrixColumn(e,t){return this.fromArray(e.elements,t*4)}setFromMatrix3Column(e,t){return this.fromArray(e.elements,t*3)}setFromEuler(e){return this.x=e._x,this.y=e._y,this.z=e._z,this}setFromColor(e){return this.x=e.r,this.y=e.g,this.z=e.b,this}equals(e){return e.x===this.x&&e.y===this.y&&e.z===this.z}fromArray(e,t=0){return this.x=e[t],this.y=e[t+1],this.z=e[t+2],this}toArray(e=[],t=0){return e[t]=this.x,e[t+1]=this.y,e[t+2]=this.z,e}fromBufferAttribute(e,t){return this.x=e.getX(t),this.y=e.getY(t),this.z=e.getZ(t),this}random(){return this.x=Math.random(),this.y=Math.random(),this.z=Math.random(),this}randomDirection(){let e=Math.random()*Math.PI*2,t=Math.random()*2-1,n=Math.sqrt(1-t*t);return this.x=n*Math.cos(e),this.y=t,this.z=n*Math.sin(e),this}*[Symbol.iterator](){yield this.x,yield this.y,yield this.z}},Sa=new H,Ca=new xa,U=class{static{this.prototype.isMatrix3=!0}constructor(e,t,n,r,i,a,o,s,c){this.elements=[1,0,0,0,1,0,0,0,1],e!==void 0&&this.set(e,t,n,r,i,a,o,s,c)}set(e,t,n,r,i,a,o,s,c){let l=this.elements;return l[0]=e,l[1]=r,l[2]=o,l[3]=t,l[4]=i,l[5]=s,l[6]=n,l[7]=a,l[8]=c,this}identity(){return this.set(1,0,0,0,1,0,0,0,1),this}copy(e){let t=this.elements,n=e.elements;return t[0]=n[0],t[1]=n[1],t[2]=n[2],t[3]=n[3],t[4]=n[4],t[5]=n[5],t[6]=n[6],t[7]=n[7],t[8]=n[8],this}extractBasis(e,t,n){return e.setFromMatrix3Column(this,0),t.setFromMatrix3Column(this,1),n.setFromMatrix3Column(this,2),this}setFromMatrix4(e){let t=e.elements;return this.set(t[0],t[4],t[8],t[1],t[5],t[9],t[2],t[6],t[10]),this}multiply(e){return this.multiplyMatrices(this,e)}premultiply(e){return this.multiplyMatrices(e,this)}multiplyMatrices(e,t){let n=e.elements,r=t.elements,i=this.elements,a=n[0],o=n[3],s=n[6],c=n[1],l=n[4],u=n[7],d=n[2],f=n[5],p=n[8],m=r[0],h=r[3],g=r[6],_=r[1],v=r[4],y=r[7],b=r[2],x=r[5],S=r[8];return i[0]=a*m+o*_+s*b,i[3]=a*h+o*v+s*x,i[6]=a*g+o*y+s*S,i[1]=c*m+l*_+u*b,i[4]=c*h+l*v+u*x,i[7]=c*g+l*y+u*S,i[2]=d*m+f*_+p*b,i[5]=d*h+f*v+p*x,i[8]=d*g+f*y+p*S,this}multiplyScalar(e){let t=this.elements;return t[0]*=e,t[3]*=e,t[6]*=e,t[1]*=e,t[4]*=e,t[7]*=e,t[2]*=e,t[5]*=e,t[8]*=e,this}determinant(){let e=this.elements,t=e[0],n=e[1],r=e[2],i=e[3],a=e[4],o=e[5],s=e[6],c=e[7],l=e[8];return t*a*l-t*o*c-n*i*l+n*o*s+r*i*c-r*a*s}invert(){let e=this.elements,t=e[0],n=e[1],r=e[2],i=e[3],a=e[4],o=e[5],s=e[6],c=e[7],l=e[8],u=l*a-o*c,d=o*s-l*i,f=c*i-a*s,p=t*u+n*d+r*f;if(p===0)return this.set(0,0,0,0,0,0,0,0,0);let m=1/p;return e[0]=u*m,e[1]=(r*c-l*n)*m,e[2]=(o*n-r*a)*m,e[3]=d*m,e[4]=(l*t-r*s)*m,e[5]=(r*i-o*t)*m,e[6]=f*m,e[7]=(n*s-c*t)*m,e[8]=(a*t-n*i)*m,this}transpose(){let e,t=this.elements;return e=t[1],t[1]=t[3],t[3]=e,e=t[2],t[2]=t[6],t[6]=e,e=t[5],t[5]=t[7],t[7]=e,this}getNormalMatrix(e){return this.setFromMatrix4(e).invert().transpose()}transposeIntoArray(e){let t=this.elements;return e[0]=t[0],e[1]=t[3],e[2]=t[6],e[3]=t[1],e[4]=t[4],e[5]=t[7],e[6]=t[2],e[7]=t[5],e[8]=t[8],this}setUvTransform(e,t,n,r,i,a,o){let s=Math.cos(i),c=Math.sin(i);return this.set(n*s,n*c,-n*(s*a+c*o)+a+e,-r*c,r*s,-r*(-c*a+s*o)+o+t,0,0,1),this}scale(e,t){return oa(`Matrix3: .scale() is deprecated. Use .makeScale() instead.`),this.premultiply(wa.makeScale(e,t)),this}rotate(e){return oa(`Matrix3: .rotate() is deprecated. Use .makeRotation() instead.`),this.premultiply(wa.makeRotation(-e)),this}translate(e,t){return oa(`Matrix3: .translate() is deprecated. Use .makeTranslation() instead.`),this.premultiply(wa.makeTranslation(e,t)),this}makeTranslation(e,t){return e.isVector2?this.set(1,0,e.x,0,1,e.y,0,0,1):this.set(1,0,e,0,1,t,0,0,1),this}makeRotation(e){let t=Math.cos(e),n=Math.sin(e);return this.set(t,-n,0,n,t,0,0,0,1),this}makeScale(e,t){return this.set(e,0,0,0,t,0,0,0,1),this}equals(e){let t=this.elements,n=e.elements;for(let e=0;e<9;e++)if(t[e]!==n[e])return!1;return!0}fromArray(e,t=0){for(let n=0;n<9;n++)this.elements[n]=e[n+t];return this}toArray(e=[],t=0){let n=this.elements;return e[t]=n[0],e[t+1]=n[1],e[t+2]=n[2],e[t+3]=n[3],e[t+4]=n[4],e[t+5]=n[5],e[t+6]=n[6],e[t+7]=n[7],e[t+8]=n[8],e}clone(){return new this.constructor().fromArray(this.elements)}},wa=new U,Ta=new U().set(.4123908,.3575843,.1804808,.212639,.7151687,.0721923,.0193308,.1191948,.9505322),Ea=new U().set(3.2409699,-1.5373832,-.4986108,-.9692436,1.8759675,.0415551,.0556301,-.203977,1.0569715),eo=function(){let e={enabled:!0,workingColorSpace:yi,spaces:{},convert:function(e,t,n){return this.enabled===!1||t===n||!t||!n||(this.spaces[t].transfer===`srgb`&&(e.r=to(e.r),e.g=to(e.g),e.b=to(e.b)),this.spaces[t].primaries!==this.spaces[n].primaries&&(e.applyMatrix3(this.spaces[t].toXYZ),e.applyMatrix3(this.spaces[n].fromXYZ)),this.spaces[n].transfer===`srgb`&&(e.r=no(e.r),e.g=no(e.g),e.b=no(e.b))),e},workingToColorSpace:function(e,t){return this.convert(e,this.workingColorSpace,t)},colorSpaceToWorking:function(e,t){return this.convert(e,t,this.workingColorSpace)},getPrimaries:function(e){return this.spaces[e].primaries},getTransfer:function(e){return e===``?bi:this.spaces[e].transfer},getToneMappingMode:function(e){return this.spaces[e].outputColorSpaceConfig.toneMappingMode||`standard`},getLuminanceCoefficients:function(e,t=this.workingColorSpace){return e.fromArray(this.spaces[t].luminanceCoefficients)},define:function(e){Object.assign(this.spaces,e)},_getMatrix:function(e,t,n){return e.copy(this.spaces[n].fromXYZ).multiply(this.spaces[t].toXYZ)},_getDrawingBufferColorSpace:function(e){return this.spaces[e].outputColorSpaceConfig.drawingBufferColorSpace},_getUnpackColorSpace:function(e=this.workingColorSpace){return this.spaces[e].workingColorSpaceConfig.unpackColorSpace}},t=[.64,.33,.3,.6,.15,.06],n=[.2126,.7152,.0722],r=[.3127,.329];return e.define({[yi]:{primaries:t,whitePoint:r,transfer:bi,toXYZ:Ta,fromXYZ:Ea,luminanceCoefficients:n,workingColorSpaceConfig:{unpackColorSpace:vi},outputColorSpaceConfig:{drawingBufferColorSpace:vi}},[vi]:{primaries:t,whitePoint:r,transfer:xi,toXYZ:Ta,fromXYZ:Ea,luminanceCoefficients:n,outputColorSpaceConfig:{drawingBufferColorSpace:vi}}}),e}();function to(e){return e<.04045?e*.0773993808:(e*.9478672986+.0521327014)**2.4}function no(e){return e<.0031308?e*12.92:1.055*e**.41666-.055}var ro,io=class{static getDataURL(e,t=`image/png`){if(/^data:/i.test(e.src)||typeof HTMLCanvasElement>`u`)return e.src;let n;if(e instanceof HTMLCanvasElement)n=e;else{ro===void 0&&(ro=ta(`canvas`)),ro.width=e.width,ro.height=e.height;let t=ro.getContext(`2d`);e instanceof ImageData?t.putImageData(e,0,0):t.drawImage(e,0,0,e.width,e.height),n=ro}return n.toDataURL(t)}static sRGBToLinear(e){if(typeof HTMLImageElement<`u`&&e instanceof HTMLImageElement||typeof HTMLCanvasElement<`u`&&e instanceof HTMLCanvasElement||typeof ImageBitmap<`u`&&e instanceof ImageBitmap){let t=ta(`canvas`);t.width=e.width,t.height=e.height;let n=t.getContext(`2d`);n.drawImage(e,0,0,e.width,e.height);let r=n.getImageData(0,0,e.width,e.height),i=r.data;for(let e=0;e<i.length;e++)i[e]=to(i[e]/255)*255;return n.putImageData(r,0,0),t}if(e.data){let t=e.data.slice(0);for(let e=0;e<t.length;e++)t instanceof Uint8Array||t instanceof Uint8ClampedArray?t[e]=Math.floor(to(t[e]/255)*255):t[e]=to(t[e]);return{data:t,width:e.width,height:e.height}}return z(`ImageUtils.sRGBToLinear(): Unsupported image type. No color space conversion applied.`),e}},ao=0,oo=class{constructor(e=null){this.isTextureSource=!0,Object.defineProperty(this,"id",{value:ao++}),this.uuid=pa(),this.data=e,this.dataReady=!0,this.version=0}getSize(e){let t=this.data;return typeof HTMLVideoElement<`u`&&t instanceof HTMLVideoElement?e.set(t.videoWidth,t.videoHeight,0):typeof VideoFrame<`u`&&t instanceof VideoFrame?e.set(t.displayWidth,t.displayHeight,0):t===null?e.set(0,0,0):e.set(t.width||0,t.height||0,t.depth||0),e}set needsUpdate(e){e===!0&&this.version++}toJSON(e){let t=e===void 0||typeof e==`string`;if(!t&&e.images[this.uuid]!==void 0)return e.images[this.uuid];let n={uuid:this.uuid,url:``},r=this.data;if(r!==null){let e;if(Array.isArray(r)){e=[];for(let t=0,n=r.length;t<n;t++)r[t].isDataTexture?e.push(so(r[t].image)):e.push(so(r[t]))}else e=so(r);n.url=e}return t||(e.images[this.uuid]=n),n}};function so(e){return typeof HTMLImageElement<`u`&&e instanceof HTMLImageElement||typeof HTMLCanvasElement<`u`&&e instanceof HTMLCanvasElement||typeof ImageBitmap<`u`&&e instanceof ImageBitmap?io.getDataURL(e):e.data?{data:Array.from(e.data),width:e.width,height:e.height,type:e.data.constructor.name}:(z(`Texture: Unable to serialize Texture.`),{})}var co=0,lo=new H,uo=class e extends la{constructor(t=e.DEFAULT_IMAGE,n=e.DEFAULT_MAPPING,r=St,i=St,a=en,o=nn,s=yn,c=rn,l=e.DEFAULT_ANISOTROPY,u=``){super(),this.isTexture=!0,Object.defineProperty(this,"id",{value:co++}),this.uuid=pa(),this.name=``,this.source=new oo(t),this.mipmaps=[],this.mapping=n,this.channel=0,this.wrapS=r,this.wrapT=i,this.magFilter=a,this.minFilter=o,this.anisotropy=l,this.format=s,this.internalFormat=null,this.type=c,this.offset=new V(0,0),this.repeat=new V(1,1),this.center=new V(0,0),this.rotation=0,this.matrixAutoUpdate=!0,this.matrix=new U,this.generateMipmaps=!0,this.mipmapsAutoUpdate=!0,this.premultiplyAlpha=!1,this.flipY=!0,this.unpackAlignment=4,this.colorSpace=u,this.userData={},this.updateRanges=[],this.version=0,this.onUpdate=null,this.renderTarget=null,this.isRenderTargetTexture=!1,this.isArrayTexture=!!(t&&t.depth&&t.depth>1),this.pmremVersion=0,this.isPMREMTexture=!1,this.normalized=!1}get width(){return this.source.getSize(lo).x}get height(){return this.source.getSize(lo).y}get depth(){return this.source.getSize(lo).z}get image(){return this.source.data}set image(e){this.source.data=e}updateMatrix(){this.matrix.setUvTransform(this.offset.x,this.offset.y,this.repeat.x,this.repeat.y,this.rotation,this.center.x,this.center.y)}addUpdateRange(e,t){this.updateRanges.push({start:e,count:t})}clearUpdateRanges(){this.updateRanges.length=0}clone(){return new this.constructor().copy(this)}copy(e){return this.name=e.name,this.source=e.source,this.mipmaps=e.mipmaps.slice(0),this.mapping=e.mapping,this.channel=e.channel,this.wrapS=e.wrapS,this.wrapT=e.wrapT,this.magFilter=e.magFilter,this.minFilter=e.minFilter,this.anisotropy=e.anisotropy,this.format=e.format,this.internalFormat=e.internalFormat,this.type=e.type,this.normalized=e.normalized,this.offset.copy(e.offset),this.repeat.copy(e.repeat),this.center.copy(e.center),this.rotation=e.rotation,this.matrixAutoUpdate=e.matrixAutoUpdate,this.matrix.copy(e.matrix),this.generateMipmaps=e.generateMipmaps,this.mipmapsAutoUpdate=e.mipmapsAutoUpdate,this.premultiplyAlpha=e.premultiplyAlpha,this.flipY=e.flipY,this.unpackAlignment=e.unpackAlignment,this.colorSpace=e.colorSpace,this.renderTarget=e.renderTarget,this.isRenderTargetTexture=e.isRenderTargetTexture,this.isPMREMTexture=e.isPMREMTexture,this.isArrayTexture=e.isArrayTexture,this.userData=JSON.parse(JSON.stringify(e.userData)),this.needsUpdate=!0,this}setValues(e){for(let t in e){let n=e[t];if(n===void 0){z(`Texture.setValues(): parameter '${t}' has value of undefined.`);continue}let r=this[t];r===void 0?z(`Texture.setValues(): property '${t}' does not exist.`):r&&n&&r.isVector2&&n.isVector2||r&&n&&r.isVector3&&n.isVector3||r&&n&&r.isMatrix3&&n.isMatrix3?r.copy(n):this[t]=n}}toJSON(e){let t=e===void 0||typeof e==`string`;if(!t&&e.textures[this.uuid]!==void 0)return e.textures[this.uuid];let n={metadata:{version:4.7,type:`Texture`,generator:`Texture.toJSON`},uuid:this.uuid,name:this.name,image:this.source.toJSON(e).uuid,mapping:this.mapping,channel:this.channel,repeat:[this.repeat.x,this.repeat.y],offset:[this.offset.x,this.offset.y],center:[this.center.x,this.center.y],rotation:this.rotation,wrap:[this.wrapS,this.wrapT],format:this.format,internalFormat:this.internalFormat,type:this.type,normalized:this.normalized,colorSpace:this.colorSpace,minFilter:this.minFilter,magFilter:this.magFilter,anisotropy:this.anisotropy,flipY:this.flipY,generateMipmaps:this.generateMipmaps,mipmapsAutoUpdate:this.mipmapsAutoUpdate,premultiplyAlpha:this.premultiplyAlpha,unpackAlignment:this.unpackAlignment};return Object.keys(this.userData).length>0&&(n.userData=this.userData),t||(e.textures[this.uuid]=n),n}dispose(){this.dispatchEvent({type:`dispose`})}transformUv(e){if(this.mapping!==300)return e;if(e.applyMatrix3(this.matrix),e.x<0||e.x>1)switch(this.wrapS){case xt:e.x-=Math.floor(e.x);break;case St:e.x=e.x<0?0:1;break;case Ct:Math.abs(Math.floor(e.x)%2)===1?e.x=Math.ceil(e.x)-e.x:e.x-=Math.floor(e.x)}if(e.y<0||e.y>1)switch(this.wrapT){case xt:e.y-=Math.floor(e.y);break;case St:e.y=e.y<0?0:1;break;case Ct:Math.abs(Math.floor(e.y)%2)===1?e.y=Math.ceil(e.y)-e.y:e.y-=Math.floor(e.y)}return this.flipY&&(e.y=1-e.y),e}set needsUpdate(e){e===!0&&(this.version++,this.source.needsUpdate=!0)}set needsPMREMUpdate(e){e===!0&&this.pmremVersion++}};uo.DEFAULT_IMAGE=null,uo.DEFAULT_MAPPING=300,uo.DEFAULT_ANISOTROPY=1;var fo=class{static{this.prototype.isVector4=!0}constructor(e=0,t=0,n=0,r=1){this.x=e,this.y=t,this.z=n,this.w=r}get width(){return this.z}set width(e){this.z=e}get height(){return this.w}set height(e){this.w=e}set(e,t,n,r){return this.x=e,this.y=t,this.z=n,this.w=r,this}setScalar(e){return this.x=e,this.y=e,this.z=e,this.w=e,this}setX(e){return this.x=e,this}setY(e){return this.y=e,this}setZ(e){return this.z=e,this}setW(e){return this.w=e,this}setComponent(e,t){switch(e){case 0:this.x=t;break;case 1:this.y=t;break;case 2:this.z=t;break;case 3:this.w=t;break;default:throw Error(`THREE.Vector4: index is out of range: `+e)}return this}getComponent(e){switch(e){case 0:return this.x;case 1:return this.y;case 2:return this.z;case 3:return this.w;default:throw Error(`THREE.Vector4: index is out of range: `+e)}}clone(){return new this.constructor(this.x,this.y,this.z,this.w)}copy(e){return this.x=e.x,this.y=e.y,this.z=e.z,this.w=e.w===void 0?1:e.w,this}add(e){return this.x+=e.x,this.y+=e.y,this.z+=e.z,this.w+=e.w,this}addScalar(e){return this.x+=e,this.y+=e,this.z+=e,this.w+=e,this}addVectors(e,t){return this.x=e.x+t.x,this.y=e.y+t.y,this.z=e.z+t.z,this.w=e.w+t.w,this}addScaledVector(e,t){return this.x+=e.x*t,this.y+=e.y*t,this.z+=e.z*t,this.w+=e.w*t,this}sub(e){return this.x-=e.x,this.y-=e.y,this.z-=e.z,this.w-=e.w,this}subScalar(e){return this.x-=e,this.y-=e,this.z-=e,this.w-=e,this}subVectors(e,t){return this.x=e.x-t.x,this.y=e.y-t.y,this.z=e.z-t.z,this.w=e.w-t.w,this}multiply(e){return this.x*=e.x,this.y*=e.y,this.z*=e.z,this.w*=e.w,this}multiplyScalar(e){return this.x*=e,this.y*=e,this.z*=e,this.w*=e,this}applyMatrix4(e){let t=this.x,n=this.y,r=this.z,i=this.w,a=e.elements;return this.x=a[0]*t+a[4]*n+a[8]*r+a[12]*i,this.y=a[1]*t+a[5]*n+a[9]*r+a[13]*i,this.z=a[2]*t+a[6]*n+a[10]*r+a[14]*i,this.w=a[3]*t+a[7]*n+a[11]*r+a[15]*i,this}divide(e){return this.x/=e.x,this.y/=e.y,this.z/=e.z,this.w/=e.w,this}divideScalar(e){return this.multiplyScalar(1/e)}setAxisAngleFromQuaternion(e){let t=ma(e.w,-1,1);this.w=2*Math.acos(t);let n=Math.sqrt(1-t*t);return n<1e-4?(this.x=1,this.y=0,this.z=0):(this.x=e.x/n,this.y=e.y/n,this.z=e.z/n),this}setAxisAngleFromRotationMatrix(e){let t,n,r,i,a=.01,o=.1,s=e.elements,c=s[0],l=s[4],u=s[8],d=s[1],f=s[5],p=s[9],m=s[2],h=s[6],g=s[10];if(Math.abs(l-d)<a&&Math.abs(u-m)<a&&Math.abs(p-h)<a){if(Math.abs(l+d)<o&&Math.abs(u+m)<o&&Math.abs(p+h)<o&&Math.abs(c+f+g-3)<o)return this.set(1,0,0,0),this;t=Math.PI;let e=(c+1)/2,s=(f+1)/2,_=(g+1)/2,v=(l+d)/4,y=(u+m)/4,b=(p+h)/4;return e>s&&e>_?e<a?(n=0,i=r=.707106781):(n=Math.sqrt(e),r=v/n,i=y/n):s>_?s<a?(n=.707106781,r=0,i=.707106781):(r=Math.sqrt(s),n=v/r,i=b/r):_<a?(r=n=.707106781,i=0):(i=Math.sqrt(_),n=y/i,r=b/i),this.set(n,r,i,t),this}let _=Math.sqrt((h-p)*(h-p)+(u-m)*(u-m)+(d-l)*(d-l));return Math.abs(_)<.001&&(_=1),this.x=(h-p)/_,this.y=(u-m)/_,this.z=(d-l)/_,this.w=Math.acos((c+f+g-1)/2),this}setFromMatrixPosition(e){let t=e.elements;return this.x=t[12],this.y=t[13],this.z=t[14],this.w=t[15],this}min(e){return this.x=Math.min(this.x,e.x),this.y=Math.min(this.y,e.y),this.z=Math.min(this.z,e.z),this.w=Math.min(this.w,e.w),this}max(e){return this.x=Math.max(this.x,e.x),this.y=Math.max(this.y,e.y),this.z=Math.max(this.z,e.z),this.w=Math.max(this.w,e.w),this}clamp(e,t){return this.x=ma(this.x,e.x,t.x),this.y=ma(this.y,e.y,t.y),this.z=ma(this.z,e.z,t.z),this.w=ma(this.w,e.w,t.w),this}clampScalar(e,t){return this.x=ma(this.x,e,t),this.y=ma(this.y,e,t),this.z=ma(this.z,e,t),this.w=ma(this.w,e,t),this}clampLength(e,t){let n=this.length();return this.divideScalar(n||1).multiplyScalar(ma(n,e,t))}floor(){return this.x=Math.floor(this.x),this.y=Math.floor(this.y),this.z=Math.floor(this.z),this.w=Math.floor(this.w),this}ceil(){return this.x=Math.ceil(this.x),this.y=Math.ceil(this.y),this.z=Math.ceil(this.z),this.w=Math.ceil(this.w),this}round(){return this.x=Math.round(this.x),this.y=Math.round(this.y),this.z=Math.round(this.z),this.w=Math.round(this.w),this}roundToZero(){return this.x=Math.trunc(this.x),this.y=Math.trunc(this.y),this.z=Math.trunc(this.z),this.w=Math.trunc(this.w),this}negate(){return this.x=-this.x,this.y=-this.y,this.z=-this.z,this.w=-this.w,this}dot(e){return this.x*e.x+this.y*e.y+this.z*e.z+this.w*e.w}lengthSq(){return this.x*this.x+this.y*this.y+this.z*this.z+this.w*this.w}length(){return Math.sqrt(this.x*this.x+this.y*this.y+this.z*this.z+this.w*this.w)}manhattanLength(){return Math.abs(this.x)+Math.abs(this.y)+Math.abs(this.z)+Math.abs(this.w)}normalize(){return this.divideScalar(this.length()||1)}setLength(e){return this.normalize().multiplyScalar(e)}lerp(e,t){return this.x+=(e.x-this.x)*t,this.y+=(e.y-this.y)*t,this.z+=(e.z-this.z)*t,this.w+=(e.w-this.w)*t,this}lerpVectors(e,t,n){return this.x=e.x+(t.x-e.x)*n,this.y=e.y+(t.y-e.y)*n,this.z=e.z+(t.z-e.z)*n,this.w=e.w+(t.w-e.w)*n,this}equals(e){return e.x===this.x&&e.y===this.y&&e.z===this.z&&e.w===this.w}fromArray(e,t=0){return this.x=e[t],this.y=e[t+1],this.z=e[t+2],this.w=e[t+3],this}toArray(e=[],t=0){return e[t]=this.x,e[t+1]=this.y,e[t+2]=this.z,e[t+3]=this.w,e}fromBufferAttribute(e,t){return this.x=e.getX(t),this.y=e.getY(t),this.z=e.getZ(t),this.w=e.getW(t),this}random(){return this.x=Math.random(),this.y=Math.random(),this.z=Math.random(),this.w=Math.random(),this}*[Symbol.iterator](){yield this.x,yield this.y,yield this.z,yield this.w}},po=class extends la{constructor(e=1,t=1,n={}){super(),n=Object.assign({generateMipmaps:!1,internalFormat:null,minFilter:en,depthBuffer:!0,stencilBuffer:!1,resolveColorBuffer:!0,resolveDepthBuffer:!0,resolveStencilBuffer:!0,storeMultisampledColorBuffer:!0,storeMultisampledDepthBuffer:!0,storeMultisampledStencilBuffer:!0,depthTexture:null,samples:0,count:1,depth:1,multiview:!1,useArrayDepthTexture:!1},n),this.isRenderTarget=!0,this.width=e,this.height=t,this.depth=n.depth,this.scissor=new fo(0,0,e,t),this.scissorTest=!1,this.viewport=new fo(0,0,e,t),this.textures=[];let r=n.count;for(let i=0;i<r;i++)this.textures[i]=new uo({width:e,height:t,depth:n.depth}),this.textures[i].isRenderTargetTexture=!0,this.textures[i].renderTarget=this;this._setTextureOptions(n),this.depthBuffer=n.depthBuffer,this.stencilBuffer=n.stencilBuffer,this.resolveColorBuffer=n.resolveColorBuffer,this.resolveDepthBuffer=n.resolveDepthBuffer,this.resolveStencilBuffer=n.resolveStencilBuffer,this.storeMultisampledColorBuffer=n.storeMultisampledColorBuffer,this.storeMultisampledDepthBuffer=n.storeMultisampledDepthBuffer,this.storeMultisampledStencilBuffer=n.storeMultisampledStencilBuffer,this._depthTexture=null,this.depthTexture=n.depthTexture,this.samples=n.samples,this.multiview=n.multiview,this.useArrayDepthTexture=n.useArrayDepthTexture}_setTextureOptions(e={}){let t={minFilter:en,generateMipmaps:!1,flipY:!1,internalFormat:null};e.mapping!==void 0&&(t.mapping=e.mapping),e.wrapS!==void 0&&(t.wrapS=e.wrapS),e.wrapT!==void 0&&(t.wrapT=e.wrapT),e.wrapR!==void 0&&(t.wrapR=e.wrapR),e.magFilter!==void 0&&(t.magFilter=e.magFilter),e.minFilter!==void 0&&(t.minFilter=e.minFilter),e.format!==void 0&&(t.format=e.format),e.type!==void 0&&(t.type=e.type),e.anisotropy!==void 0&&(t.anisotropy=e.anisotropy),e.colorSpace!==void 0&&(t.colorSpace=e.colorSpace),e.flipY!==void 0&&(t.flipY=e.flipY),e.generateMipmaps!==void 0&&(t.generateMipmaps=e.generateMipmaps),e.mipmapsAutoUpdate!==void 0&&(t.mipmapsAutoUpdate=e.mipmapsAutoUpdate),e.internalFormat!==void 0&&(t.internalFormat=e.internalFormat);for(let e=0;e<this.textures.length;e++)this.textures[e].setValues(t)}get texture(){return this.textures[0]}set texture(e){this.textures[0]=e}set depthTexture(e){this._depthTexture!==null&&this._depthTexture.renderTarget===this&&(this._depthTexture.renderTarget=null),e!==null&&e.renderTarget===null&&(e.renderTarget=this),this._depthTexture=e}get depthTexture(){return this._depthTexture}setSize(e,t,n=1){if(this.width!==e||this.height!==t||this.depth!==n){this.width=e,this.height=t,this.depth=n;for(let r=0,i=this.textures.length;r<i;r++){let i=this.textures[r],a=i.images?i.images[0]:i.image;a.width=e,a.height=t,a.depth=n,i.isData3DTexture!==!0&&(i.isArrayTexture=a.depth>1)}let r=this._depthTexture;this.textures.length===0&&r!==null&&r.renderTarget===this&&(r.image.width=e,r.image.height=t,r.image.depth=n),this.dispose()}this.viewport.set(0,0,e,t),this.scissor.set(0,0,e,t)}clone(){return new this.constructor().copy(this)}copy(e){this.width=e.width,this.height=e.height,this.depth=e.depth,this.scissor.copy(e.scissor),this.scissorTest=e.scissorTest,this.viewport.copy(e.viewport),this.textures.length=0;for(let t=0,n=e.textures.length;t<n;t++){this.textures[t]=e.textures[t].clone(),this.textures[t].isRenderTargetTexture=!0,this.textures[t].renderTarget=this;let n=Object.assign({},e.textures[t].image);this.textures[t].source=new oo(n)}if(this.depthBuffer=e.depthBuffer,this.stencilBuffer=e.stencilBuffer,this.resolveColorBuffer=e.resolveColorBuffer,this.resolveDepthBuffer=e.resolveDepthBuffer,this.resolveStencilBuffer=e.resolveStencilBuffer,this.storeMultisampledColorBuffer=e.storeMultisampledColorBuffer,this.storeMultisampledDepthBuffer=e.storeMultisampledDepthBuffer,this.storeMultisampledStencilBuffer=e.storeMultisampledStencilBuffer,e.depthTexture!==null){if(e.depthTexture.renderTarget===e){let t=e.depthTexture.clone();t.renderTarget=null,this.depthTexture=t}else this.depthTexture=e.depthTexture}else this.depthTexture=null;return this.samples=e.samples,this.multiview=e.multiview,this.useArrayDepthTexture=e.useArrayDepthTexture,this}dispose(){this.dispatchEvent({type:`dispose`})}},mo=class extends po{constructor(e=1,t=1,n={}){super(e,t,n),this.isWebGLRenderTarget=!0}},ho=class extends uo{constructor(e=null,t=1,n=1,r=1){super(null),this.isDataArrayTexture=!0,this.image={data:e,width:t,height:n,depth:r},this.magFilter=wt,this.minFilter=wt,this.wrapR=St,this.generateMipmaps=!1,this.flipY=!1,this.unpackAlignment=1,this.layerUpdates=new Set}copy(e){return super.copy(e),this.wrapR=e.wrapR,this}addLayerUpdate(e){this.layerUpdates.add(e)}clearLayerUpdates(){this.layerUpdates.clear()}},go=class extends uo{constructor(e=null,t=1,n=1,r=1){super(null),this.isData3DTexture=!0,this.image={data:e,width:t,height:n,depth:r},this.magFilter=wt,this.minFilter=wt,this.wrapR=St,this.generateMipmaps=!1,this.flipY=!1,this.unpackAlignment=1}copy(e){return super.copy(e),this.wrapR=e.wrapR,this}},W=class e{static{this.prototype.isMatrix4=!0}constructor(e,t,n,r,i,a,o,s,c,l,u,d,f,p,m,h){this.elements=[1,0,0,0,0,1,0,0,0,0,1,0,0,0,0,1],e!==void 0&&this.set(e,t,n,r,i,a,o,s,c,l,u,d,f,p,m,h)}set(e,t,n,r,i,a,o,s,c,l,u,d,f,p,m,h){let g=this.elements;return g[0]=e,g[4]=t,g[8]=n,g[12]=r,g[1]=i,g[5]=a,g[9]=o,g[13]=s,g[2]=c,g[6]=l,g[10]=u,g[14]=d,g[3]=f,g[7]=p,g[11]=m,g[15]=h,this}identity(){return this.set(1,0,0,0,0,1,0,0,0,0,1,0,0,0,0,1),this}clone(){return new e().fromArray(this.elements)}copy(e){let t=this.elements,n=e.elements;return t[0]=n[0],t[1]=n[1],t[2]=n[2],t[3]=n[3],t[4]=n[4],t[5]=n[5],t[6]=n[6],t[7]=n[7],t[8]=n[8],t[9]=n[9],t[10]=n[10],t[11]=n[11],t[12]=n[12],t[13]=n[13],t[14]=n[14],t[15]=n[15],this}copyPosition(e){let t=this.elements,n=e.elements;return t[12]=n[12],t[13]=n[13],t[14]=n[14],this}setFromMatrix3(e){let t=e.elements;return this.set(t[0],t[3],t[6],0,t[1],t[4],t[7],0,t[2],t[5],t[8],0,0,0,0,1),this}extractBasis(e,t,n){return this.determinantAffine()===0?(e.set(1,0,0),t.set(0,1,0),n.set(0,0,1),this):(e.setFromMatrixColumn(this,0),t.setFromMatrixColumn(this,1),n.setFromMatrixColumn(this,2),this)}makeBasis(e,t,n){return this.set(e.x,t.x,n.x,0,e.y,t.y,n.y,0,e.z,t.z,n.z,0,0,0,0,1),this}extractRotation(e){if(e.determinantAffine()===0)return this.identity();let t=this.elements,n=e.elements,r=1/_o.setFromMatrixColumn(e,0).length(),i=1/_o.setFromMatrixColumn(e,1).length(),a=1/_o.setFromMatrixColumn(e,2).length();return t[0]=n[0]*r,t[1]=n[1]*r,t[2]=n[2]*r,t[3]=0,t[4]=n[4]*i,t[5]=n[5]*i,t[6]=n[6]*i,t[7]=0,t[8]=n[8]*a,t[9]=n[9]*a,t[10]=n[10]*a,t[11]=0,t[12]=0,t[13]=0,t[14]=0,t[15]=1,this}makeRotationFromEuler(e){let t=this.elements,n=e.x,r=e.y,i=e.z,a=Math.cos(n),o=Math.sin(n),s=Math.cos(r),c=Math.sin(r),l=Math.cos(i),u=Math.sin(i);if(e.order===`XYZ`){let e=a*l,n=a*u,r=o*l,i=o*u;t[0]=s*l,t[4]=-s*u,t[8]=c,t[1]=n+r*c,t[5]=e-i*c,t[9]=-o*s,t[2]=i-e*c,t[6]=r+n*c,t[10]=a*s}else if(e.order===`YXZ`){let e=s*l,n=s*u,r=c*l,i=c*u;t[0]=e+i*o,t[4]=r*o-n,t[8]=a*c,t[1]=a*u,t[5]=a*l,t[9]=-o,t[2]=n*o-r,t[6]=i+e*o,t[10]=a*s}else if(e.order===`ZXY`){let e=s*l,n=s*u,r=c*l,i=c*u;t[0]=e-i*o,t[4]=-a*u,t[8]=r+n*o,t[1]=n+r*o,t[5]=a*l,t[9]=i-e*o,t[2]=-a*c,t[6]=o,t[10]=a*s}else if(e.order===`ZYX`){let e=a*l,n=a*u,r=o*l,i=o*u;t[0]=s*l,t[4]=r*c-n,t[8]=e*c+i,t[1]=s*u,t[5]=i*c+e,t[9]=n*c-r,t[2]=-c,t[6]=o*s,t[10]=a*s}else if(e.order===`YZX`){let e=a*s,n=a*c,r=o*s,i=o*c;t[0]=s*l,t[4]=i-e*u,t[8]=r*u+n,t[1]=u,t[5]=a*l,t[9]=-o*l,t[2]=-c*l,t[6]=n*u+r,t[10]=e-i*u}else if(e.order===`XZY`){let e=a*s,n=a*c,r=o*s,i=o*c;t[0]=s*l,t[4]=-u,t[8]=c*l,t[1]=e*u+i,t[5]=a*l,t[9]=n*u-r,t[2]=r*u-n,t[6]=o*l,t[10]=i*u+e}return t[3]=0,t[7]=0,t[11]=0,t[12]=0,t[13]=0,t[14]=0,t[15]=1,this}makeRotationFromQuaternion(e){return this.compose(yo,e,bo)}lookAt(e,t,n){let r=this.elements;return Co.subVectors(e,t),Co.lengthSq()===0&&(Co.z=1),Co.normalize(),xo.crossVectors(n,Co),xo.lengthSq()===0&&(Math.abs(n.z)===1?Co.x+=1e-4:Co.z+=1e-4,Co.normalize(),xo.crossVectors(n,Co)),xo.normalize(),So.crossVectors(Co,xo),r[0]=xo.x,r[4]=So.x,r[8]=Co.x,r[1]=xo.y,r[5]=So.y,r[9]=Co.y,r[2]=xo.z,r[6]=So.z,r[10]=Co.z,this}multiply(e){return this.multiplyMatrices(this,e)}premultiply(e){return this.multiplyMatrices(e,this)}multiplyMatrices(e,t){let n=e.elements,r=t.elements,i=this.elements,a=n[0],o=n[4],s=n[8],c=n[12],l=n[1],u=n[5],d=n[9],f=n[13],p=n[2],m=n[6],h=n[10],g=n[14],_=n[3],v=n[7],y=n[11],b=n[15],x=r[0],S=r[4],C=r[8],w=r[12],T=r[1],E=r[5],D=r[9],O=r[13],k=r[2],A=r[6],j=r[10],ee=r[14],M=r[3],N=r[7],te=r[11],P=r[15];return i[0]=a*x+o*T+s*k+c*M,i[4]=a*S+o*E+s*A+c*N,i[8]=a*C+o*D+s*j+c*te,i[12]=a*w+o*O+s*ee+c*P,i[1]=l*x+u*T+d*k+f*M,i[5]=l*S+u*E+d*A+f*N,i[9]=l*C+u*D+d*j+f*te,i[13]=l*w+u*O+d*ee+f*P,i[2]=p*x+m*T+h*k+g*M,i[6]=p*S+m*E+h*A+g*N,i[10]=p*C+m*D+h*j+g*te,i[14]=p*w+m*O+h*ee+g*P,i[3]=_*x+v*T+y*k+b*M,i[7]=_*S+v*E+y*A+b*N,i[11]=_*C+v*D+y*j+b*te,i[15]=_*w+v*O+y*ee+b*P,this}multiplyScalar(e){let t=this.elements;return t[0]*=e,t[4]*=e,t[8]*=e,t[12]*=e,t[1]*=e,t[5]*=e,t[9]*=e,t[13]*=e,t[2]*=e,t[6]*=e,t[10]*=e,t[14]*=e,t[3]*=e,t[7]*=e,t[11]*=e,t[15]*=e,this}determinant(){let e=this.elements,t=e[0],n=e[4],r=e[8],i=e[12],a=e[1],o=e[5],s=e[9],c=e[13],l=e[2],u=e[6],d=e[10],f=e[14],p=e[3],m=e[7],h=e[11],g=e[15],_=s*f-c*d,v=o*f-c*u,y=o*d-s*u,b=a*f-c*l,x=a*d-s*l,S=a*u-o*l;return t*(m*_-h*v+g*y)-n*(p*_-h*b+g*x)+r*(p*v-m*b+g*S)-i*(p*y-m*x+h*S)}determinantAffine(){let e=this.elements,t=e[0],n=e[4],r=e[8],i=e[1],a=e[5],o=e[9],s=e[2],c=e[6],l=e[10];return t*(a*l-o*c)-n*(i*l-o*s)+r*(i*c-a*s)}transpose(){let e=this.elements,t;return t=e[1],e[1]=e[4],e[4]=t,t=e[2],e[2]=e[8],e[8]=t,t=e[6],e[6]=e[9],e[9]=t,t=e[3],e[3]=e[12],e[12]=t,t=e[7],e[7]=e[13],e[13]=t,t=e[11],e[11]=e[14],e[14]=t,this}setPosition(e,t,n){let r=this.elements;return e.isVector3?(r[12]=e.x,r[13]=e.y,r[14]=e.z):(r[12]=e,r[13]=t,r[14]=n),this}invert(){let e=this.elements,t=e[0],n=e[1],r=e[2],i=e[3],a=e[4],o=e[5],s=e[6],c=e[7],l=e[8],u=e[9],d=e[10],f=e[11],p=e[12],m=e[13],h=e[14],g=e[15],_=t*o-n*a,v=t*s-r*a,y=t*c-i*a,b=n*s-r*o,x=n*c-i*o,S=r*c-i*s,C=l*m-u*p,w=l*h-d*p,T=l*g-f*p,E=u*h-d*m,D=u*g-f*m,O=d*g-f*h,k=_*O-v*D+y*E+b*T-x*w+S*C;if(k===0)return this.set(0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0);let A=1/k;return e[0]=(o*O-s*D+c*E)*A,e[1]=(r*D-n*O-i*E)*A,e[2]=(m*S-h*x+g*b)*A,e[3]=(d*x-u*S-f*b)*A,e[4]=(s*T-a*O-c*w)*A,e[5]=(t*O-r*T+i*w)*A,e[6]=(h*y-p*S-g*v)*A,e[7]=(l*S-d*y+f*v)*A,e[8]=(a*D-o*T+c*C)*A,e[9]=(n*T-t*D-i*C)*A,e[10]=(p*x-m*y+g*_)*A,e[11]=(u*y-l*x-f*_)*A,e[12]=(o*w-a*E-s*C)*A,e[13]=(t*E-n*w+r*C)*A,e[14]=(m*v-p*b-h*_)*A,e[15]=(l*b-u*v+d*_)*A,this}scale(e){let t=this.elements,n=e.x,r=e.y,i=e.z;return t[0]*=n,t[4]*=r,t[8]*=i,t[1]*=n,t[5]*=r,t[9]*=i,t[2]*=n,t[6]*=r,t[10]*=i,t[3]*=n,t[7]*=r,t[11]*=i,this}getMaxScaleOnAxis(){let e=this.elements,t=e[0]*e[0]+e[1]*e[1]+e[2]*e[2],n=e[4]*e[4]+e[5]*e[5]+e[6]*e[6],r=e[8]*e[8]+e[9]*e[9]+e[10]*e[10];return Math.sqrt(Math.max(t,n,r))}makeTranslation(e,t,n){return e.isVector3?this.set(1,0,0,e.x,0,1,0,e.y,0,0,1,e.z,0,0,0,1):this.set(1,0,0,e,0,1,0,t,0,0,1,n,0,0,0,1),this}makeRotationX(e){let t=Math.cos(e),n=Math.sin(e);return this.set(1,0,0,0,0,t,-n,0,0,n,t,0,0,0,0,1),this}makeRotationY(e){let t=Math.cos(e),n=Math.sin(e);return this.set(t,0,n,0,0,1,0,0,-n,0,t,0,0,0,0,1),this}makeRotationZ(e){let t=Math.cos(e),n=Math.sin(e);return this.set(t,-n,0,0,n,t,0,0,0,0,1,0,0,0,0,1),this}makeRotationAxis(e,t){let n=Math.cos(t),r=Math.sin(t),i=1-n,a=e.x,o=e.y,s=e.z,c=i*a,l=i*o;return this.set(c*a+n,c*o-r*s,c*s+r*o,0,c*o+r*s,l*o+n,l*s-r*a,0,c*s-r*o,l*s+r*a,i*s*s+n,0,0,0,0,1),this}makeScale(e,t,n){return this.set(e,0,0,0,0,t,0,0,0,0,n,0,0,0,0,1),this}makeShear(e,t,n,r,i,a){return this.set(1,n,i,0,e,1,a,0,t,r,1,0,0,0,0,1),this}compose(e,t,n){let r=this.elements,i=t._x,a=t._y,o=t._z,s=t._w,c=i+i,l=a+a,u=o+o,d=i*c,f=i*l,p=i*u,m=a*l,h=a*u,g=o*u,_=s*c,v=s*l,y=s*u,b=n.x,x=n.y,S=n.z;return r[0]=(1-(m+g))*b,r[1]=(f+y)*b,r[2]=(p-v)*b,r[3]=0,r[4]=(f-y)*x,r[5]=(1-(d+g))*x,r[6]=(h+_)*x,r[7]=0,r[8]=(p+v)*S,r[9]=(h-_)*S,r[10]=(1-(d+m))*S,r[11]=0,r[12]=e.x,r[13]=e.y,r[14]=e.z,r[15]=1,this}decompose(e,t,n){let r=this.elements;e.x=r[12],e.y=r[13],e.z=r[14];let i=this.determinantAffine();if(i===0)return n.set(1,1,1),t.identity(),this;let a=_o.set(r[0],r[1],r[2]).length(),o=_o.set(r[4],r[5],r[6]).length(),s=_o.set(r[8],r[9],r[10]).length();i<0&&(a=-a),vo.copy(this);let c=1/a,l=1/o,u=1/s;return vo.elements[0]*=c,vo.elements[1]*=c,vo.elements[2]*=c,vo.elements[4]*=l,vo.elements[5]*=l,vo.elements[6]*=l,vo.elements[8]*=u,vo.elements[9]*=u,vo.elements[10]*=u,t.setFromRotationMatrix(vo),n.x=a,n.y=o,n.z=s,this}makePerspective(e,t,n,r,i,a,o=Ti,s=!1){let c=this.elements,l=2*i/(t-e),u=2*i/(n-r),d=(t+e)/(t-e),f=(n+r)/(n-r),p,m;if(s)p=i/(a-i),m=a*i/(a-i);else if(o===2e3)p=-(a+i)/(a-i),m=-2*a*i/(a-i);else if(o===2001)p=-a/(a-i),m=-a*i/(a-i);else throw Error(`THREE.Matrix4.makePerspective(): Invalid coordinate system: `+o);return c[0]=l,c[4]=0,c[8]=d,c[12]=0,c[1]=0,c[5]=u,c[9]=f,c[13]=0,c[2]=0,c[6]=0,c[10]=p,c[14]=m,c[3]=0,c[7]=0,c[11]=-1,c[15]=0,this}makeOrthographic(e,t,n,r,i,a,o=Ti,s=!1){let c=this.elements,l=2/(t-e),u=2/(n-r),d=-(t+e)/(t-e),f=-(n+r)/(n-r),p,m;if(s)p=1/(a-i),m=a/(a-i);else if(o===2e3)p=-2/(a-i),m=-(a+i)/(a-i);else if(o===2001)p=-1/(a-i),m=-i/(a-i);else throw Error(`THREE.Matrix4.makeOrthographic(): Invalid coordinate system: `+o);return c[0]=l,c[4]=0,c[8]=0,c[12]=d,c[1]=0,c[5]=u,c[9]=0,c[13]=f,c[2]=0,c[6]=0,c[10]=p,c[14]=m,c[3]=0,c[7]=0,c[11]=0,c[15]=1,this}equals(e){let t=this.elements,n=e.elements;for(let e=0;e<16;e++)if(t[e]!==n[e])return!1;return!0}fromArray(e,t=0){for(let n=0;n<16;n++)this.elements[n]=e[n+t];return this}toArray(e=[],t=0){let n=this.elements;return e[t]=n[0],e[t+1]=n[1],e[t+2]=n[2],e[t+3]=n[3],e[t+4]=n[4],e[t+5]=n[5],e[t+6]=n[6],e[t+7]=n[7],e[t+8]=n[8],e[t+9]=n[9],e[t+10]=n[10],e[t+11]=n[11],e[t+12]=n[12],e[t+13]=n[13],e[t+14]=n[14],e[t+15]=n[15],e}},_o=new H,vo=new W,yo=new H(0,0,0),bo=new H(1,1,1),xo=new H,So=new H,Co=new H,wo=new W,To=new xa,Eo=class e{constructor(t=0,n=0,r=0,i=e.DEFAULT_ORDER){this.isEuler=!0,this._x=t,this._y=n,this._z=r,this._order=i}get x(){return this._x}set x(e){this._x=e,this._onChangeCallback()}get y(){return this._y}set y(e){this._y=e,this._onChangeCallback()}get z(){return this._z}set z(e){this._z=e,this._onChangeCallback()}get order(){return this._order}set order(e){this._order=e,this._onChangeCallback()}set(e,t,n,r=this._order){return this._x=e,this._y=t,this._z=n,this._order=r,this._onChangeCallback(),this}clone(){return new this.constructor(this._x,this._y,this._z,this._order)}copy(e){return this._x=e._x,this._y=e._y,this._z=e._z,this._order=e._order,this._onChangeCallback(),this}setFromRotationMatrix(e,t=this._order,n=!0){let r=e.elements,i=r[0],a=r[4],o=r[8],s=r[1],c=r[5],l=r[9],u=r[2],d=r[6],f=r[10];switch(t){case`XYZ`:this._y=Math.asin(ma(o,-1,1)),Math.abs(o)<.9999999?(this._x=Math.atan2(-l,f),this._z=Math.atan2(-a,i)):(this._x=Math.atan2(d,c),this._z=0);break;case`YXZ`:this._x=Math.asin(-ma(l,-1,1)),Math.abs(l)<.9999999?(this._y=Math.atan2(o,f),this._z=Math.atan2(s,c)):(this._y=Math.atan2(-u,i),this._z=0);break;case`ZXY`:this._x=Math.asin(ma(d,-1,1)),Math.abs(d)<.9999999?(this._y=Math.atan2(-u,f),this._z=Math.atan2(-a,c)):(this._y=0,this._z=Math.atan2(s,i));break;case`ZYX`:this._y=Math.asin(-ma(u,-1,1)),Math.abs(u)<.9999999?(this._x=Math.atan2(d,f),this._z=Math.atan2(s,i)):(this._x=0,this._z=Math.atan2(-a,c));break;case`YZX`:this._z=Math.asin(ma(s,-1,1)),Math.abs(s)<.9999999?(this._x=Math.atan2(-l,c),this._y=Math.atan2(-u,i)):(this._x=0,this._y=Math.atan2(o,f));break;case`XZY`:this._z=Math.asin(-ma(a,-1,1)),Math.abs(a)<.9999999?(this._x=Math.atan2(d,c),this._y=Math.atan2(o,i)):(this._x=Math.atan2(-l,f),this._y=0);break;default:z(`Euler: .setFromRotationMatrix() encountered an unknown order: `+t)}return this._order=t,n===!0&&this._onChangeCallback(),this}setFromQuaternion(e,t,n){return wo.makeRotationFromQuaternion(e),this.setFromRotationMatrix(wo,t,n)}setFromVector3(e,t=this._order){return this.set(e.x,e.y,e.z,t)}reorder(e){return To.setFromEuler(this),this.setFromQuaternion(To,e)}equals(e){return e._x===this._x&&e._y===this._y&&e._z===this._z&&e._order===this._order}fromArray(e){return this._x=e[0],this._y=e[1],this._z=e[2],e[3]!==void 0&&(this._order=e[3]),this._onChangeCallback(),this}toArray(e=[],t=0){return e[t]=this._x,e[t+1]=this._y,e[t+2]=this._z,e[t+3]=this._order,e}_onChange(e){return this._onChangeCallback=e,this}_onChangeCallback(){}*[Symbol.iterator](){yield this._x,yield this._y,yield this._z,yield this._order}};Eo.DEFAULT_ORDER=`XYZ`;var es=class{constructor(){this.mask=1}set(e){this.mask=1<<e>>>0}enable(e){this.mask|=1<<e}enableAll(){this.mask=-1}toggle(e){this.mask^=1<<e}disable(e){this.mask&=~(1<<e)}disableAll(){this.mask=0}test(e){return(this.mask&e.mask)!==0}isEnabled(e){return!!(this.mask&1<<e)}},ts=0,ns=new H,rs=new xa,is=new W,as=new H,os=new H,ss=new H,cs=new xa,ls=new H(1,0,0),us=new H(0,1,0),ds=new H(0,0,1),fs={type:`added`},ps={type:`removed`},ms={type:`childadded`,child:null},hs={type:`childremoved`,child:null},gs=!0,_s=!0,vs=class e extends la{constructor(){super(),this.isObject3D=!0,Object.defineProperty(this,"id",{value:ts++}),this.uuid=pa(),this.name=``,this.type=`Object3D`,this.parent=null,this.children=[],this.up=e.DEFAULT_UP.clone();let t=new H,n=new Eo,r=new xa,i=new H(1,1,1);n._onChange(function(){r.setFromEuler(n,!1)}),r._onChange(function(){n.setFromQuaternion(r,void 0,!1)}),Object.defineProperties(this,{position:{configurable:!0,enumerable:!0,value:t},rotation:{configurable:!0,enumerable:!0,value:n},quaternion:{configurable:!0,enumerable:!0,value:r},scale:{configurable:!0,enumerable:!0,value:i},modelViewMatrix:{value:new W},normalMatrix:{value:new U}}),this.matrix=new W,this.matrixWorld=new W,this.matrixAutoUpdate=gs,this.matrixWorldAutoUpdate=_s,this.matrixWorldNeedsUpdate=!1,this.layers=new es,this.visible=!0,this.castShadow=!1,this.receiveShadow=!1,this.frustumCulled=!0,this.renderOrder=0,this.animations=[],this.customDepthMaterial=void 0,this.customDistanceMaterial=void 0,this.static=!1,this.userData={},this.pivot=null}onBeforeShadow(){}onAfterShadow(){}onBeforeRender(){}onAfterRender(){}applyMatrix4(e){this.matrixAutoUpdate&&this.updateMatrix(),this.matrix.premultiply(e),this.matrix.decompose(this.position,this.quaternion,this.scale),this.pivot!==null&&this.position.copy(this.pivot).applyMatrix4(this.matrix).sub(this.pivot)}applyQuaternion(e){return this.quaternion.premultiply(e),this}setRotationFromAxisAngle(e,t){this.quaternion.setFromAxisAngle(e,t)}setRotationFromEuler(e){this.quaternion.setFromEuler(e,!0)}setRotationFromMatrix(e){this.quaternion.setFromRotationMatrix(e)}setRotationFromQuaternion(e){this.quaternion.copy(e)}rotateOnAxis(e,t){return rs.setFromAxisAngle(e,t),this.quaternion.multiply(rs),this}rotateOnWorldAxis(e,t){return rs.setFromAxisAngle(e,t),this.quaternion.premultiply(rs),this}rotateX(e){return this.rotateOnAxis(ls,e)}rotateY(e){return this.rotateOnAxis(us,e)}rotateZ(e){return this.rotateOnAxis(ds,e)}translateOnAxis(e,t){return ns.copy(e).applyQuaternion(this.quaternion),this.position.add(ns.multiplyScalar(t)),this}translateX(e){return this.translateOnAxis(ls,e)}translateY(e){return this.translateOnAxis(us,e)}translateZ(e){return this.translateOnAxis(ds,e)}localToWorld(e){return this.updateWorldMatrix(!0,!1),e.applyMatrix4(this.matrixWorld)}worldToLocal(e){return this.updateWorldMatrix(!0,!1),e.applyMatrix4(is.copy(this.matrixWorld).invert())}lookAt(e,t,n){e.isVector3?as.copy(e):as.set(e,t,n);let r=this.parent;this.updateWorldMatrix(!0,!1),os.setFromMatrixPosition(this.matrixWorld),this.isCamera||this.isLight?is.lookAt(os,as,this.up):is.lookAt(as,os,this.up),this.quaternion.setFromRotationMatrix(is),r&&(is.extractRotation(r.matrixWorld),rs.setFromRotationMatrix(is),this.quaternion.premultiply(rs.invert()))}add(e){if(arguments.length>1){for(let e=0;e<arguments.length;e++)this.add(arguments[e]);return this}return e===this?(B(`Object3D.add: object can't be added as a child of itself.`,e),this):(e&&e.isObject3D?(e.removeFromParent(),e.parent=this,this.children.push(e),e.dispatchEvent(fs),ms.child=e,this.dispatchEvent(ms),ms.child=null):B(`Object3D.add: object not an instance of THREE.Object3D.`,e),this)}remove(e){if(arguments.length>1){for(let e=0;e<arguments.length;e++)this.remove(arguments[e]);return this}let t=this.children.indexOf(e);return t!==-1&&(e.parent=null,this.children.splice(t,1),e.dispatchEvent(ps),hs.child=e,this.dispatchEvent(hs),hs.child=null),this}removeFromParent(){let e=this.parent;return e!==null&&e.remove(this),this}clear(){return this.remove(...this.children)}attach(e){return this.updateWorldMatrix(!0,!1),is.copy(this.matrixWorld).invert(),e.parent!==null&&(e.parent.updateWorldMatrix(!0,!1),is.multiply(e.parent.matrixWorld)),e.applyMatrix4(is),e.removeFromParent(),e.parent=this,this.children.push(e),e.updateWorldMatrix(!1,!0),e.dispatchEvent(fs),ms.child=e,this.dispatchEvent(ms),ms.child=null,this}getObjectById(e){return this.getObjectByProperty(`id`,e)}getObjectByName(e){return this.getObjectByProperty(`name`,e)}getObjectByProperty(e,t){if(this[e]===t)return this;for(let n=0,r=this.children.length;n<r;n++){let r=this.children[n].getObjectByProperty(e,t);if(r!==void 0)return r}}getObjectsByProperty(e,t,n=[]){this[e]===t&&n.push(this);let r=this.children;for(let i=0,a=r.length;i<a;i++)r[i].getObjectsByProperty(e,t,n);return n}getWorldPosition(e){return this.updateWorldMatrix(!0,!1),e.setFromMatrixPosition(this.matrixWorld)}getWorldQuaternion(e){return this.updateWorldMatrix(!0,!1),this.matrixWorld.decompose(os,e,ss),e}getWorldScale(e){return this.updateWorldMatrix(!0,!1),this.matrixWorld.decompose(os,cs,e),e}getWorldDirection(e){this.updateWorldMatrix(!0,!1);let t=this.matrixWorld.elements;return e.set(t[8],t[9],t[10]).normalize()}raycast(){}intersectsFrustum(){return!0}traverse(e){e(this);let t=this.children;for(let n=0,r=t.length;n<r;n++)t[n].traverse(e)}traverseVisible(e){if(this.visible===!1)return;e(this);let t=this.children;for(let n=0,r=t.length;n<r;n++)t[n].traverseVisible(e)}traverseAncestors(e){let t=this.parent;t!==null&&(e(t),t.traverseAncestors(e))}updateMatrix(){this.matrix.compose(this.position,this.quaternion,this.scale);let e=this.pivot;if(e!==null){let t=e.x,n=e.y,r=e.z,i=this.matrix.elements;i[12]+=t-i[0]*t-i[4]*n-i[8]*r,i[13]+=n-i[1]*t-i[5]*n-i[9]*r,i[14]+=r-i[2]*t-i[6]*n-i[10]*r}this.matrixWorldNeedsUpdate=!0}updateMatrixWorld(e){this.matrixAutoUpdate&&this.updateMatrix(),(this.matrixWorldNeedsUpdate||e)&&(this.matrixWorldAutoUpdate===!0&&(this.parent===null?this.matrixWorld.copy(this.matrix):this.matrixWorld.multiplyMatrices(this.parent.matrixWorld,this.matrix)),this.matrixWorldNeedsUpdate=!1,e=!0);let t=this.children;for(let n=0,r=t.length;n<r;n++)t[n].updateMatrixWorld(e)}updateWorldMatrix(e,t,n=!1){let r=this.parent;if(e===!0&&r!==null&&r.updateWorldMatrix(!0,!1)===!0&&(n=!0),this.matrixAutoUpdate&&this.updateMatrix(),(this.matrixWorldNeedsUpdate||n)&&(this.matrixWorldAutoUpdate===!0&&(this.parent===null?this.matrixWorld.copy(this.matrix):this.matrixWorld.multiplyMatrices(this.parent.matrixWorld,this.matrix)),this.matrixWorldNeedsUpdate=!1,n=!0),t===!0){let e=this.children;for(let t=0,r=e.length;t<r;t++)e[t].updateWorldMatrix(!1,!0,n)}return n}toJSON(e){let t=e===void 0||typeof e==`string`,n={};t&&(e={geometries:{},materials:{},textures:{},images:{},shapes:{},skeletons:{},animations:{},nodes:{}},n.metadata={version:4.7,type:`Object`,generator:`Object3D.toJSON`});let r={};r.uuid=this.uuid,r.type=this.type,r.name=this.name,r.castShadow=this.castShadow,r.receiveShadow=this.receiveShadow,r.visible=this.visible,r.frustumCulled=this.frustumCulled,r.renderOrder=this.renderOrder,r.static=this.static,r.matrixAutoUpdate=this.matrixAutoUpdate,r.matrixWorldAutoUpdate=this.matrixWorldAutoUpdate,Object.keys(this.userData).length>0&&(r.userData=this.userData),r.layers=this.layers.mask,r.matrix=this.matrix.toArray(),r.up=this.up.toArray(),this.pivot!==null&&(r.pivot=this.pivot.toArray()),this.morphTargetDictionary!==void 0&&(r.morphTargetDictionary=Object.assign({},this.morphTargetDictionary)),this.morphTargetInfluences!==void 0&&(r.morphTargetInfluences=this.morphTargetInfluences.slice()),this.isMesh&&(r.count=this.count),this.isInstancedMesh&&(r.type=`InstancedMesh`,r.instanceMatrix=this.instanceMatrix.toJSON(),this.instanceColor!==null&&(r.instanceColor=this.instanceColor.toJSON()),this.morphTexture!==null&&(r.morphTexture=this.morphTexture.toJSON(e))),this.isBatchedMesh&&(r.type=`BatchedMesh`,r.perObjectFrustumCulled=this.perObjectFrustumCulled,r.sortObjects=this.sortObjects,r.drawRanges=this._drawRanges,r.reservedRanges=this._reservedRanges,r.geometryInfo=this._geometryInfo.map(e=>({...e,boundingBox:e.boundingBox?e.boundingBox.toJSON():void 0,boundingSphere:e.boundingSphere?e.boundingSphere.toJSON():void 0})),r.instanceInfo=this._instanceInfo.map(e=>({...e})),r.availableInstanceIds=this._availableInstanceIds.slice(),r.availableGeometryIds=this._availableGeometryIds.slice(),r.nextIndexStart=this._nextIndexStart,r.nextVertexStart=this._nextVertexStart,r.geometryCount=this._geometryCount,r.maxInstanceCount=this._maxInstanceCount,r.maxVertexCount=this._maxVertexCount,r.maxIndexCount=this._maxIndexCount,r.geometryInitialized=this._geometryInitialized,r.matricesTexture=this._matricesTexture.toJSON(e),r.indirectTexture=this._indirectTexture.toJSON(e),this._colorsTexture!==null&&(r.colorsTexture=this._colorsTexture.toJSON(e)),this.boundingSphere!==null&&(r.boundingSphere=this.boundingSphere.toJSON()),this.boundingBox!==null&&(r.boundingBox=this.boundingBox.toJSON()));function i(t,n){return t[n.uuid]===void 0&&(t[n.uuid]=n.toJSON(e)),n.uuid}if(this.isScene)this.background&&(this.background.isColor?r.background=this.background.toJSON():this.background.isTexture&&(r.background=this.background.toJSON(e).uuid)),this.environment&&this.environment.isTexture&&this.environment.isRenderTargetTexture!==!0&&(r.environment=this.environment.toJSON(e).uuid);else if(this.isMesh||this.isLine||this.isPoints){r.geometry=i(e.geometries,this.geometry);let t=this.geometry.parameters;if(t!==void 0&&t.shapes!==void 0){let n=t.shapes;if(Array.isArray(n))for(let t=0,r=n.length;t<r;t++){let r=n[t];i(e.shapes,r)}else i(e.shapes,n)}}if(this.isSkinnedMesh&&(r.bindMode=this.bindMode,r.bindMatrix=this.bindMatrix.toArray(),this.skeleton!==void 0&&(i(e.skeletons,this.skeleton),r.skeleton=this.skeleton.uuid)),this.material!==void 0){if(Array.isArray(this.material)){let t=[];for(let n=0,r=this.material.length;n<r;n++)t.push(i(e.materials,this.material[n]));r.material=t}else r.material=i(e.materials,this.material)}if(this.children.length>0){r.children=[];for(let t=0;t<this.children.length;t++)r.children.push(this.children[t].toJSON(e).object)}if(this.animations.length>0){r.animations=[];for(let t=0;t<this.animations.length;t++){let n=this.animations[t];r.animations.push(i(e.animations,n))}}if(t){let t=a(e.geometries),r=a(e.materials),i=a(e.textures),o=a(e.images),s=a(e.shapes),c=a(e.skeletons),l=a(e.animations),u=a(e.nodes);t.length>0&&(n.geometries=t),r.length>0&&(n.materials=r),i.length>0&&(n.textures=i),o.length>0&&(n.images=o),s.length>0&&(n.shapes=s),c.length>0&&(n.skeletons=c),l.length>0&&(n.animations=l),u.length>0&&(n.nodes=u)}return n.object=r,n;function a(e){let t=[];for(let n in e){let r=e[n];delete r.metadata,t.push(r)}return t}}clone(e){return new this.constructor().copy(this,e)}copy(e,t=!0){if(this.name=e.name,this.up.copy(e.up),this.position.copy(e.position),this.rotation.order=e.rotation.order,this.quaternion.copy(e.quaternion),this.scale.copy(e.scale),this.pivot=e.pivot===null?null:e.pivot.clone(),this.matrix.copy(e.matrix),this.matrixWorld.copy(e.matrixWorld),this.matrixAutoUpdate=e.matrixAutoUpdate,this.matrixWorldAutoUpdate=e.matrixWorldAutoUpdate,this.matrixWorldNeedsUpdate=e.matrixWorldNeedsUpdate,this.layers.mask=e.layers.mask,this.visible=e.visible,this.castShadow=e.castShadow,this.receiveShadow=e.receiveShadow,this.frustumCulled=e.frustumCulled,this.renderOrder=e.renderOrder,this.static=e.static,this.animations=e.animations.slice(),this.userData=JSON.parse(JSON.stringify(e.userData)),t===!0)for(let t=0;t<e.children.length;t++){let n=e.children[t];this.add(n.clone())}return this}dispose(){this.dispatchEvent({type:`dispose`})}static get DEFAULT_MATRIX_AUTO_UPDATE(){return oa(`Object3D: "DEFAULT_MATRIX_AUTO_UPDATE" has been deprecated. Set "matrixAutoUpdate" per object instead.`),gs}static set DEFAULT_MATRIX_AUTO_UPDATE(e){oa(`Object3D: "DEFAULT_MATRIX_AUTO_UPDATE" has been deprecated. Set "matrixAutoUpdate" per object instead.`),gs=e}static get DEFAULT_MATRIX_WORLD_AUTO_UPDATE(){return oa(`Object3D: "DEFAULT_MATRIX_WORLD_AUTO_UPDATE" has been deprecated. Set "matrixWorldAutoUpdate" per object instead.`),_s}static set DEFAULT_MATRIX_WORLD_AUTO_UPDATE(e){oa(`Object3D: "DEFAULT_MATRIX_WORLD_AUTO_UPDATE" has been deprecated. Set "matrixWorldAutoUpdate" per object instead.`),_s=e}};vs.DEFAULT_UP=new H(0,1,0);var ys=class extends vs{constructor(){super(),this.isGroup=!0,this.type=`Group`}},bs={type:`move`},xs=class{constructor(){this._targetRay=null,this._grip=null,this._hand=null}getHandSpace(){return this._hand===null&&(this._hand=new ys,this._hand.matrixAutoUpdate=!1,this._hand.visible=!1,this._hand.joints={},this._hand.inputState={pinching:!1}),this._hand}getTargetRaySpace(){return this._targetRay===null&&(this._targetRay=new ys,this._targetRay.matrixAutoUpdate=!1,this._targetRay.visible=!1,this._targetRay.hasLinearVelocity=!1,this._targetRay.linearVelocity=new H,this._targetRay.hasAngularVelocity=!1,this._targetRay.angularVelocity=new H),this._targetRay}getGripSpace(){return this._grip===null&&(this._grip=new ys,this._grip.matrixAutoUpdate=!1,this._grip.visible=!1,this._grip.hasLinearVelocity=!1,this._grip.linearVelocity=new H,this._grip.hasAngularVelocity=!1,this._grip.angularVelocity=new H,this._grip.eventsEnabled=!1),this._grip}dispatchEvent(e){return this._targetRay!==null&&this._targetRay.dispatchEvent(e),this._grip!==null&&this._grip.dispatchEvent(e),this._hand!==null&&this._hand.dispatchEvent(e),this}connect(e){if(e&&e.hand){let t=this._hand;if(t)for(let n of e.hand.values())this._getHandJoint(t,n)}return this.dispatchEvent({type:`connected`,data:e}),this}disconnect(e){return this.dispatchEvent({type:`disconnected`,data:e}),this._targetRay!==null&&(this._targetRay.visible=!1),this._grip!==null&&(this._grip.visible=!1),this._hand!==null&&(this._hand.visible=!1),this}update(e,t,n){let r=null,i=null,a=null,o=this._targetRay,s=this._grip,c=this._hand;if(e&&t.session.visibilityState!==`visible-blurred`){if(c&&e.hand){a=!0;for(let r of e.hand.values()){let e=t.getJointPose(r,n),i=this._getHandJoint(c,r);e!==null&&(i.matrix.fromArray(e.transform.matrix),i.matrix.decompose(i.position,i.quaternion,i.scale),i.matrixWorldNeedsUpdate=!0,i.jointRadius=e.radius),i.visible=e!==null}let r=c.joints[`index-finger-tip`],i=c.joints[`thumb-tip`],o=r.position.distanceTo(i.position);c.inputState.pinching&&o>.025?(c.inputState.pinching=!1,this.dispatchEvent({type:`pinchend`,handedness:e.handedness,target:this})):!c.inputState.pinching&&o<=.015&&(c.inputState.pinching=!0,this.dispatchEvent({type:`pinchstart`,handedness:e.handedness,target:this}))}else s!==null&&e.gripSpace&&(i=t.getPose(e.gripSpace,n))!==null&&(s.matrix.fromArray(i.transform.matrix),s.matrix.decompose(s.position,s.quaternion,s.scale),s.matrixWorldNeedsUpdate=!0,i.linearVelocity?(s.hasLinearVelocity=!0,s.linearVelocity.copy(i.linearVelocity)):s.hasLinearVelocity=!1,i.angularVelocity?(s.hasAngularVelocity=!0,s.angularVelocity.copy(i.angularVelocity)):s.hasAngularVelocity=!1,s.eventsEnabled&&s.dispatchEvent({type:`gripUpdated`,data:e,target:this}));o!==null&&((r=t.getPose(e.targetRaySpace,n))===null&&i!==null&&(r=i),r!==null&&(o.matrix.fromArray(r.transform.matrix),o.matrix.decompose(o.position,o.quaternion,o.scale),o.matrixWorldNeedsUpdate=!0,r.linearVelocity?(o.hasLinearVelocity=!0,o.linearVelocity.copy(r.linearVelocity)):o.hasLinearVelocity=!1,r.angularVelocity?(o.hasAngularVelocity=!0,o.angularVelocity.copy(r.angularVelocity)):o.hasAngularVelocity=!1,this.dispatchEvent(bs)))}return o!==null&&(o.visible=r!==null),s!==null&&(s.visible=i!==null),c!==null&&(c.visible=a!==null),this}_getHandJoint(e,t){if(e.joints[t.jointName]===void 0){let n=new ys;n.matrixAutoUpdate=!1,n.visible=!1,e.joints[t.jointName]=n,e.add(n)}return e.joints[t.jointName]}},Ss={aliceblue:0xf0f8ff,antiquewhite:0xfaebd7,aqua:65535,aquamarine:8388564,azure:0xf0ffff,beige:0xf5f5dc,bisque:0xffe4c4,black:0,blanchedalmond:0xffebcd,blue:255,blueviolet:9055202,brown:0xa52a2a,burlywood:0xdeb887,cadetblue:6266528,chartreuse:8388352,chocolate:0xd2691e,coral:0xff7f50,cornflowerblue:6591981,cornsilk:0xfff8dc,crimson:0xdc143c,cyan:65535,darkblue:139,darkcyan:35723,darkgoldenrod:0xb8860b,darkgray:0xa9a9a9,darkgreen:25600,darkgrey:0xa9a9a9,darkkhaki:0xbdb76b,darkmagenta:9109643,darkolivegreen:5597999,darkorange:0xff8c00,darkorchid:0x9932cc,darkred:9109504,darksalmon:0xe9967a,darkseagreen:9419919,darkslateblue:4734347,darkslategray:3100495,darkslategrey:3100495,darkturquoise:52945,darkviolet:9699539,deeppink:0xff1493,deepskyblue:49151,dimgray:6908265,dimgrey:6908265,dodgerblue:2003199,firebrick:0xb22222,floralwhite:0xfffaf0,forestgreen:2263842,fuchsia:0xff00ff,gainsboro:0xdcdcdc,ghostwhite:0xf8f8ff,gold:0xffd700,goldenrod:0xdaa520,gray:8421504,green:32768,greenyellow:0xadff2f,grey:8421504,honeydew:0xf0fff0,hotpink:0xff69b4,indianred:0xcd5c5c,indigo:4915330,ivory:0xfffff0,khaki:0xf0e68c,lavender:0xe6e6fa,lavenderblush:0xfff0f5,lawngreen:8190976,lemonchiffon:0xfffacd,lightblue:0xadd8e6,lightcoral:0xf08080,lightcyan:0xe0ffff,lightgoldenrodyellow:0xfafad2,lightgray:0xd3d3d3,lightgreen:9498256,lightgrey:0xd3d3d3,lightpink:0xffb6c1,lightsalmon:0xffa07a,lightseagreen:2142890,lightskyblue:8900346,lightslategray:7833753,lightslategrey:7833753,lightsteelblue:0xb0c4de,lightyellow:0xffffe0,lime:65280,limegreen:3329330,linen:0xfaf0e6,magenta:0xff00ff,maroon:8388608,mediumaquamarine:6737322,mediumblue:205,mediumorchid:0xba55d3,mediumpurple:9662683,mediumseagreen:3978097,mediumslateblue:8087790,mediumspringgreen:64154,mediumturquoise:4772300,mediumvioletred:0xc71585,midnightblue:1644912,mintcream:0xf5fffa,mistyrose:0xffe4e1,moccasin:0xffe4b5,navajowhite:0xffdead,navy:128,oldlace:0xfdf5e6,olive:8421376,olivedrab:7048739,orange:0xffa500,orangered:0xff4500,orchid:0xda70d6,palegoldenrod:0xeee8aa,palegreen:0x98fb98,paleturquoise:0xafeeee,palevioletred:0xdb7093,papayawhip:0xffefd5,peachpuff:0xffdab9,peru:0xcd853f,pink:0xffc0cb,plum:0xdda0dd,powderblue:0xb0e0e6,purple:8388736,rebeccapurple:6697881,red:0xff0000,rosybrown:0xbc8f8f,royalblue:4286945,saddlebrown:9127187,salmon:0xfa8072,sandybrown:0xf4a460,seagreen:3050327,seashell:0xfff5ee,sienna:0xa0522d,silver:0xc0c0c0,skyblue:8900331,slateblue:6970061,slategray:7372944,slategrey:7372944,snow:0xfffafa,springgreen:65407,steelblue:4620980,tan:0xd2b48c,teal:32896,thistle:0xd8bfd8,tomato:0xff6347,turquoise:4251856,violet:0xee82ee,wheat:0xf5deb3,white:0xffffff,whitesmoke:0xf5f5f5,yellow:0xffff00,yellowgreen:0x9acd32},Cs={h:0,s:0,l:0},ws={h:0,s:0,l:0};function Ts(e,t,n){return n<0&&(n+=1),n>1&&--n,n<1/6?e+(t-e)*6*n:n<.5?t:n<2/3?e+(t-e)*6*(2/3-n):e}var G=class{constructor(e,t,n){return this.isColor=!0,this.r=1,this.g=1,this.b=1,this.set(e,t,n)}set(e,t,n){if(t===void 0&&n===void 0){let t=e;t&&t.isColor?this.copy(t):typeof t==`number`?this.setHex(t):typeof t==`string`&&this.setStyle(t)}else this.setRGB(e,t,n);return this}setScalar(e){return this.r=e,this.g=e,this.b=e,this}setHex(e,t=vi){return e=Math.floor(e),this.r=(e>>16&255)/255,this.g=(e>>8&255)/255,this.b=(e&255)/255,eo.colorSpaceToWorking(this,t),this}setRGB(e,t,n,r=eo.workingColorSpace){return this.r=e,this.g=t,this.b=n,eo.colorSpaceToWorking(this,r),this}setHSL(e,t,n,r=eo.workingColorSpace){if(e=ha(e,1),t=ma(t,0,1),n=ma(n,0,1),t===0)this.r=this.g=this.b=n;else{let r=n<=.5?n*(1+t):n+t-n*t,i=2*n-r;this.r=Ts(i,r,e+1/3),this.g=Ts(i,r,e),this.b=Ts(i,r,e-1/3)}return eo.colorSpaceToWorking(this,r),this}setStyle(e,t=vi){function n(t){t!==void 0&&parseFloat(t)<1&&z(`Color: Alpha component of `+e+` will be ignored.`)}let r;if(r=/^(\w+)\(([^\)]*)\)/.exec(e)){let i,a=r[1],o=r[2];switch(a){case`rgb`:case`rgba`:if(i=/^\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*(?:,\s*(\d+(?:\.\d+)?|\.\d+)\s*)?$/.exec(o))return n(i[4]),this.setRGB(Math.min(255,parseInt(i[1],10))/255,Math.min(255,parseInt(i[2],10))/255,Math.min(255,parseInt(i[3],10))/255,t);if(i=/^\s*(\d+(?:\.\d+)?|\.\d+)\%\s*,\s*(\d+(?:\.\d+)?|\.\d+)\%\s*,\s*(\d+(?:\.\d+)?|\.\d+)\%\s*(?:,\s*(\d+(?:\.\d+)?|\.\d+)\s*)?$/.exec(o))return n(i[4]),this.setRGB(Math.min(100,parseFloat(i[1]))/100,Math.min(100,parseFloat(i[2]))/100,Math.min(100,parseFloat(i[3]))/100,t);break;case`hsl`:case`hsla`:if(i=/^\s*([+-]?(?:\d+(?:\.\d+)?|\.\d+))\s*,\s*(\d+(?:\.\d+)?|\.\d+)\%\s*,\s*(\d+(?:\.\d+)?|\.\d+)\%\s*(?:,\s*(\d+(?:\.\d+)?|\.\d+)\s*)?$/.exec(o))return n(i[4]),this.setHSL(parseFloat(i[1])/360,parseFloat(i[2])/100,parseFloat(i[3])/100,t);break;default:z(`Color: Unknown color model `+e)}}else if(r=/^\#([A-Fa-f\d]+)$/.exec(e)){let n=r[1],i=n.length;if(i===3)return this.setRGB(parseInt(n.charAt(0),16)/15,parseInt(n.charAt(1),16)/15,parseInt(n.charAt(2),16)/15,t);if(i===6)return this.setHex(parseInt(n,16),t);z(`Color: Invalid hex color `+e)}else if(e&&e.length>0)return this.setColorName(e,t);return this}setColorName(e,t=vi){let n=Ss[e.toLowerCase()];return n===void 0?z(`Color: Unknown color `+e):this.setHex(n,t),this}clone(){return new this.constructor(this.r,this.g,this.b)}copy(e){return this.r=e.r,this.g=e.g,this.b=e.b,this}copySRGBToLinear(e){return this.r=to(e.r),this.g=to(e.g),this.b=to(e.b),this}copyLinearToSRGB(e){return this.r=no(e.r),this.g=no(e.g),this.b=no(e.b),this}convertSRGBToLinear(){return this.copySRGBToLinear(this),this}convertLinearToSRGB(){return this.copyLinearToSRGB(this),this}getHex(e=vi){return eo.workingToColorSpace(Es.copy(this),e),Math.round(ma(Es.r*255,0,255))*65536+Math.round(ma(Es.g*255,0,255))*256+Math.round(ma(Es.b*255,0,255))}getHexString(e=vi){return(`000000`+this.getHex(e).toString(16)).slice(-6)}getHSL(e,t=eo.workingColorSpace){eo.workingToColorSpace(Es.copy(this),t);let n=Es.r,r=Es.g,i=Es.b,a=Math.max(n,r,i),o=Math.min(n,r,i),s,c,l=(o+a)/2;if(o===a)c=s=0;else{let e=a-o;switch(c=l<=.5?e/(a+o):e/(2-a-o),a){case n:s=(r-i)/e+(r<i?6:0);break;case r:s=(i-n)/e+2;break;case i:s=(n-r)/e+4}s/=6}return e.h=s,e.s=c,e.l=l,e}getRGB(e,t=eo.workingColorSpace){return eo.workingToColorSpace(Es.copy(this),t),e.r=Es.r,e.g=Es.g,e.b=Es.b,e}getStyle(e=vi){eo.workingToColorSpace(Es.copy(this),e);let t=Es.r,n=Es.g,r=Es.b;return e===`srgb`?`rgb(${Math.round(t*255)},${Math.round(n*255)},${Math.round(r*255)})`:`color(${e} ${t.toFixed(3)} ${n.toFixed(3)} ${r.toFixed(3)})`}offsetHSL(e,t,n){return this.getHSL(Cs),this.setHSL(Cs.h+e,Cs.s+t,Cs.l+n)}add(e){return this.r+=e.r,this.g+=e.g,this.b+=e.b,this}addColors(e,t){return this.r=e.r+t.r,this.g=e.g+t.g,this.b=e.b+t.b,this}addScalar(e){return this.r+=e,this.g+=e,this.b+=e,this}sub(e){return this.r=Math.max(0,this.r-e.r),this.g=Math.max(0,this.g-e.g),this.b=Math.max(0,this.b-e.b),this}multiply(e){return this.r*=e.r,this.g*=e.g,this.b*=e.b,this}multiplyScalar(e){return this.r*=e,this.g*=e,this.b*=e,this}lerp(e,t){return this.r+=(e.r-this.r)*t,this.g+=(e.g-this.g)*t,this.b+=(e.b-this.b)*t,this}lerpColors(e,t,n){return this.r=e.r+(t.r-e.r)*n,this.g=e.g+(t.g-e.g)*n,this.b=e.b+(t.b-e.b)*n,this}lerpHSL(e,t){this.getHSL(Cs),e.getHSL(ws),Cs.s===0&&(Cs.h=ws.h),ws.s===0&&(ws.h=Cs.h);let n=ga(Cs.h,ws.h,t),r=ga(Cs.s,ws.s,t),i=ga(Cs.l,ws.l,t);return this.setHSL(n,r,i),this}setFromVector3(e){return this.r=e.x,this.g=e.y,this.b=e.z,this}applyMatrix3(e){let t=this.r,n=this.g,r=this.b,i=e.elements;return this.r=i[0]*t+i[3]*n+i[6]*r,this.g=i[1]*t+i[4]*n+i[7]*r,this.b=i[2]*t+i[5]*n+i[8]*r,this}equals(e){return e.r===this.r&&e.g===this.g&&e.b===this.b}fromArray(e,t=0){return this.r=e[t],this.g=e[t+1],this.b=e[t+2],this}toArray(e=[],t=0){return e[t]=this.r,e[t+1]=this.g,e[t+2]=this.b,e}fromBufferAttribute(e,t){return this.r=e.getX(t),this.g=e.getY(t),this.b=e.getZ(t),this}toJSON(){return this.getHex()}*[Symbol.iterator](){yield this.r,yield this.g,yield this.b}},Es=new G;G.NAMES=Ss;var ec=class e{constructor(e,t=1,n=1e3){this.isFog=!0,this.name=``,this.color=new G(e),this.near=t,this.far=n}clone(){return new e(this.color,this.near,this.far)}toJSON(){return{type:`Fog`,name:this.name,color:this.color.getHex(),near:this.near,far:this.far}}},tc=class extends vs{constructor(){super(),this.isScene=!0,this.type=`Scene`,this.background=null,this.environment=null,this.fog=null,this.backgroundBlurriness=0,this.backgroundIntensity=1,this.backgroundRotation=new Eo,this.environmentIntensity=1,this.environmentRotation=new Eo,this.overrideMaterial=null,typeof __THREE_DEVTOOLS__<`u`&&__THREE_DEVTOOLS__.dispatchEvent(new CustomEvent(`observe`,{detail:this}))}copy(e,t){return super.copy(e,t),this.background=e.background===null?null:e.background.clone(),this.environment=e.environment===null?null:e.environment.clone(),this.fog=e.fog===null?null:e.fog.clone(),this.backgroundBlurriness=e.backgroundBlurriness,this.backgroundIntensity=e.backgroundIntensity,this.backgroundRotation.copy(e.backgroundRotation),this.environmentIntensity=e.environmentIntensity,this.environmentRotation.copy(e.environmentRotation),this.overrideMaterial=e.overrideMaterial===null?null:e.overrideMaterial.clone(),this.matrixAutoUpdate=e.matrixAutoUpdate,this}toJSON(e){let t=super.toJSON(e);return this.fog!==null&&(t.object.fog=this.fog.toJSON()),t.object.backgroundBlurriness=this.backgroundBlurriness,t.object.backgroundIntensity=this.backgroundIntensity,t.object.backgroundRotation=this.backgroundRotation.toArray(),t.object.environmentIntensity=this.environmentIntensity,t.object.environmentRotation=this.environmentRotation.toArray(),t}},nc=new H,rc=new H,ic=new H,ac=new H,oc=new H,sc=new H,cc=new H,lc=new H,uc=new H,dc=new H,fc=new fo,pc=new fo,mc=new fo,hc=class e{constructor(e=new H,t=new H,n=new H){this.a=e,this.b=t,this.c=n}static getNormal(e,t,n,r){r.subVectors(n,t),nc.subVectors(e,t),r.cross(nc);let i=r.lengthSq();return i>0?r.multiplyScalar(1/Math.sqrt(i)):r.set(0,0,0)}static getBarycoord(e,t,n,r,i){nc.subVectors(r,t),rc.subVectors(n,t),ic.subVectors(e,t);let a=nc.dot(nc),o=nc.dot(rc),s=nc.dot(ic),c=rc.dot(rc),l=rc.dot(ic),u=a*c-o*o;if(u===0)return i.set(0,0,0),null;let d=1/u,f=(c*s-o*l)*d,p=(a*l-o*s)*d;return i.set(1-f-p,p,f)}static containsPoint(e,t,n,r){return this.getBarycoord(e,t,n,r,ac)!==null&&ac.x>=0&&ac.y>=0&&ac.x+ac.y<=1}static getInterpolation(e,t,n,r,i,a,o,s){return this.getBarycoord(e,t,n,r,ac)===null?(s.x=0,s.y=0,`z`in s&&(s.z=0),`w`in s&&(s.w=0),null):(s.setScalar(0),s.addScaledVector(i,ac.x),s.addScaledVector(a,ac.y),s.addScaledVector(o,ac.z),s)}static getInterpolatedAttribute(e,t,n,r,i,a){return fc.setScalar(0),pc.setScalar(0),mc.setScalar(0),fc.fromBufferAttribute(e,t),pc.fromBufferAttribute(e,n),mc.fromBufferAttribute(e,r),a.setScalar(0),a.addScaledVector(fc,i.x),a.addScaledVector(pc,i.y),a.addScaledVector(mc,i.z),a}static isFrontFacing(e,t,n,r){return nc.subVectors(n,t),rc.subVectors(e,t),nc.cross(rc).dot(r)<0}set(e,t,n){return this.a.copy(e),this.b.copy(t),this.c.copy(n),this}setFromPointsAndIndices(e,t,n,r){return this.a.copy(e[t]),this.b.copy(e[n]),this.c.copy(e[r]),this}setFromAttributeAndIndices(e,t,n,r){return this.a.fromBufferAttribute(e,t),this.b.fromBufferAttribute(e,n),this.c.fromBufferAttribute(e,r),this}clone(){return new this.constructor().copy(this)}copy(e){return this.a.copy(e.a),this.b.copy(e.b),this.c.copy(e.c),this}getArea(){return nc.subVectors(this.c,this.b),rc.subVectors(this.a,this.b),nc.cross(rc).length()*.5}getMidpoint(e){return e.addVectors(this.a,this.b).add(this.c).multiplyScalar(1/3)}getNormal(t){return e.getNormal(this.a,this.b,this.c,t)}getPlane(e){return e.setFromCoplanarPoints(this.a,this.b,this.c)}getBarycoord(t,n){return e.getBarycoord(t,this.a,this.b,this.c,n)}getInterpolation(t,n,r,i,a){return e.getInterpolation(t,this.a,this.b,this.c,n,r,i,a)}containsPoint(t){return e.containsPoint(t,this.a,this.b,this.c)}isFrontFacing(t){return e.isFrontFacing(this.a,this.b,this.c,t)}intersectsBox(e){return e.intersectsTriangle(this)}closestPointToPoint(e,t){let n=this.a,r=this.b,i=this.c,a,o;oc.subVectors(r,n),sc.subVectors(i,n),lc.subVectors(e,n);let s=oc.dot(lc),c=sc.dot(lc);if(s<=0&&c<=0)return t.copy(n);uc.subVectors(e,r);let l=oc.dot(uc),u=sc.dot(uc);if(l>=0&&u<=l)return t.copy(r);let d=s*u-l*c;if(d<=0&&s>=0&&l<=0&&s-l>0)return a=s/(s-l),t.copy(n).addScaledVector(oc,a);dc.subVectors(e,i);let f=oc.dot(dc),p=sc.dot(dc);if(p>=0&&f<=p)return t.copy(i);let m=f*c-s*p;if(m<=0&&c>=0&&p<=0)return o=c/(c-p),t.copy(n).addScaledVector(sc,o);let h=l*p-f*u;if(h<=0&&u-l>=0&&f-p>=0)return cc.subVectors(i,r),o=(u-l)/(u-l+(f-p)),t.copy(r).addScaledVector(cc,o);let g=1/(h+m+d);return a=m*g,o=d*g,t.copy(n).addScaledVector(oc,a).addScaledVector(sc,o)}equals(e){return e.a.equals(this.a)&&e.b.equals(this.b)&&e.c.equals(this.c)}},gc=class{constructor(e=new H(1/0,1/0,1/0),t=new H(-1/0,-1/0,-1/0)){this.isBox3=!0,this.min=e,this.max=t}set(e,t){return this.min.copy(e),this.max.copy(t),this}setFromArray(e){this.makeEmpty();for(let t=0,n=e.length;t<n;t+=3)this.expandByPoint(vc.fromArray(e,t));return this}setFromBufferAttribute(e){this.makeEmpty();for(let t=0,n=e.count;t<n;t++)this.expandByPoint(vc.fromBufferAttribute(e,t));return this}setFromPoints(e){this.makeEmpty();for(let t=0,n=e.length;t<n;t++)this.expandByPoint(e[t]);return this}setFromCenterAndSize(e,t){let n=vc.copy(t).multiplyScalar(.5);return this.min.copy(e).sub(n),this.max.copy(e).add(n),this}setFromObject(e,t=!1){return this.makeEmpty(),this.expandByObject(e,t)}clone(){return new this.constructor().copy(this)}copy(e){return this.min.copy(e.min),this.max.copy(e.max),this}makeEmpty(){return this.min.x=this.min.y=this.min.z=1/0,this.max.x=this.max.y=this.max.z=-1/0,this}isEmpty(){return this.max.x<this.min.x||this.max.y<this.min.y||this.max.z<this.min.z}getCenter(e){return this.isEmpty()?e.set(0,0,0):e.addVectors(this.min,this.max).multiplyScalar(.5)}getSize(e){return this.isEmpty()?e.set(0,0,0):e.subVectors(this.max,this.min)}expandByPoint(e){return this.min.min(e),this.max.max(e),this}expandByVector(e){return this.min.sub(e),this.max.add(e),this}expandByScalar(e){return this.min.addScalar(-e),this.max.addScalar(e),this}expandByObject(e,t=!1){e.updateWorldMatrix(!1,!1);let n=e.geometry;if(n!==void 0){let r=n.getAttribute(`position`);if(t===!0&&r!==void 0&&e.isInstancedMesh!==!0&&e.isBatchedMesh!==!0)for(let t=0,n=r.count;t<n;t++)e.isMesh===!0?e.getVertexPosition(t,vc):vc.fromBufferAttribute(r,t),vc.applyMatrix4(e.matrixWorld),this.expandByPoint(vc);else e.boundingBox===void 0?(n.boundingBox===null&&n.computeBoundingBox(),yc.copy(n.boundingBox)):(e.boundingBox===null&&e.computeBoundingBox(),yc.copy(e.boundingBox)),yc.applyMatrix4(e.matrixWorld),this.union(yc)}let r=e.children;for(let e=0,n=r.length;e<n;e++)this.expandByObject(r[e],t);return this}containsPoint(e){return e.x>=this.min.x&&e.x<=this.max.x&&e.y>=this.min.y&&e.y<=this.max.y&&e.z>=this.min.z&&e.z<=this.max.z}containsBox(e){return this.min.x<=e.min.x&&e.max.x<=this.max.x&&this.min.y<=e.min.y&&e.max.y<=this.max.y&&this.min.z<=e.min.z&&e.max.z<=this.max.z}getParameter(e,t){return t.set((e.x-this.min.x)/(this.max.x-this.min.x),(e.y-this.min.y)/(this.max.y-this.min.y),(e.z-this.min.z)/(this.max.z-this.min.z))}intersectsBox(e){return e.max.x>=this.min.x&&e.min.x<=this.max.x&&e.max.y>=this.min.y&&e.min.y<=this.max.y&&e.max.z>=this.min.z&&e.min.z<=this.max.z}intersectsSphere(e){return!e.isEmpty()&&(this.clampPoint(e.center,vc),vc.distanceToSquared(e.center)<=e.radius*e.radius)}intersectsPlane(e){let t,n;return e.normal.x>0?(t=e.normal.x*this.min.x,n=e.normal.x*this.max.x):(t=e.normal.x*this.max.x,n=e.normal.x*this.min.x),e.normal.y>0?(t+=e.normal.y*this.min.y,n+=e.normal.y*this.max.y):(t+=e.normal.y*this.max.y,n+=e.normal.y*this.min.y),e.normal.z>0?(t+=e.normal.z*this.min.z,n+=e.normal.z*this.max.z):(t+=e.normal.z*this.max.z,n+=e.normal.z*this.min.z),t<=-e.constant&&n>=-e.constant}intersectsTriangle(e){if(this.isEmpty()||(this.getCenter(Ec),el.subVectors(this.max,Ec),bc.subVectors(e.a,Ec),xc.subVectors(e.b,Ec),Sc.subVectors(e.c,Ec),!il(rl,bc,xc,Sc,el)))return!1;Cc.subVectors(xc,bc),wc.subVectors(Sc,xc),Tc.subVectors(bc,Sc);let t=[0,-Cc.z,Cc.y,0,-wc.z,wc.y,0,-Tc.z,Tc.y,Cc.z,0,-Cc.x,wc.z,0,-wc.x,Tc.z,0,-Tc.x,-Cc.y,Cc.x,0,-wc.y,wc.x,0,-Tc.y,Tc.x,0];return il(t,bc,xc,Sc,el)?(tl.crossVectors(Cc,wc),t=[tl.x,tl.y,tl.z],il(t,bc,xc,Sc,el)):!1}clampPoint(e,t){return t.copy(e).clamp(this.min,this.max)}distanceToPoint(e){return this.clampPoint(e,vc).distanceTo(e)}getBoundingSphere(e){return this.isEmpty()?e.makeEmpty():(this.getCenter(e.center),e.radius=this.getSize(vc).length()*.5),e}intersect(e){return this.min.max(e.min),this.max.min(e.max),this.isEmpty()&&this.makeEmpty(),this}union(e){return this.min.min(e.min),this.max.max(e.max),this}applyMatrix4(e){return this.isEmpty()||(_c[0].set(this.min.x,this.min.y,this.min.z).applyMatrix4(e),_c[1].set(this.min.x,this.min.y,this.max.z).applyMatrix4(e),_c[2].set(this.min.x,this.max.y,this.min.z).applyMatrix4(e),_c[3].set(this.min.x,this.max.y,this.max.z).applyMatrix4(e),_c[4].set(this.max.x,this.min.y,this.min.z).applyMatrix4(e),_c[5].set(this.max.x,this.min.y,this.max.z).applyMatrix4(e),_c[6].set(this.max.x,this.max.y,this.min.z).applyMatrix4(e),_c[7].set(this.max.x,this.max.y,this.max.z).applyMatrix4(e),this.setFromPoints(_c)),this}translate(e){return this.min.add(e),this.max.add(e),this}equals(e){return e.min.equals(this.min)&&e.max.equals(this.max)}toJSON(){return{min:this.min.toArray(),max:this.max.toArray()}}fromJSON(e){return this.min.fromArray(e.min),this.max.fromArray(e.max),this}},_c=[new H,new H,new H,new H,new H,new H,new H,new H],vc=new H,yc=new gc,bc=new H,xc=new H,Sc=new H,Cc=new H,wc=new H,Tc=new H,Ec=new H,el=new H,tl=new H,nl=new H,rl=[1,0,0,0,1,0,0,0,1];function il(e,t,n,r,i){for(let a=0,o=e.length-3;a<=o;a+=3){nl.fromArray(e,a);let o=i.x*Math.abs(nl.x)+i.y*Math.abs(nl.y)+i.z*Math.abs(nl.z),s=t.dot(nl),c=n.dot(nl),l=r.dot(nl);if(Math.max(-Math.max(s,c,l),Math.min(s,c,l))>o)return!1}return!0}var al=new H,ol=new V,sl=0,cl=class extends la{constructor(e,t,n=!1){if(super(),Array.isArray(e))throw TypeError(`THREE.BufferAttribute: array should be a Typed Array.`);this.isBufferAttribute=!0,Object.defineProperty(this,"id",{value:sl++}),this.name=``,this.array=e,this.itemSize=t,this.count=e===void 0?0:e.length/t,this.normalized=n,this.usage=Ci,this.updateRanges=[],this.gpuType=un,this.version=0,this._normalizationScale=e===void 0?void 0:va(e)}onUploadCallback(){}set needsUpdate(e){e===!0&&this.version++}setUsage(e){return this.usage=e,this}addUpdateRange(e,t){this.updateRanges.push({start:e,count:t})}clearUpdateRanges(){this.updateRanges.length=0}copy(e){return this.name=e.name,this.array=new e.array.constructor(e.array),this.itemSize=e.itemSize,this.count=e.count,this.normalized=e.normalized,this.usage=e.usage,this.gpuType=e.gpuType,this._normalizationScale=e._normalizationScale,this}copyAt(e,t,n){e*=this.itemSize,n*=t.itemSize;for(let r=0,i=this.itemSize;r<i;r++)this.array[e+r]=t.array[n+r];return this}copyArray(e){return this.array.set(e),this}applyMatrix3(e){if(this.itemSize===2)for(let t=0,n=this.count;t<n;t++)ol.fromBufferAttribute(this,t),ol.applyMatrix3(e),this.setXY(t,ol.x,ol.y);else if(this.itemSize===3)for(let t=0,n=this.count;t<n;t++)al.fromBufferAttribute(this,t),al.applyMatrix3(e),this.setXYZ(t,al.x,al.y,al.z);return this}applyMatrix4(e){for(let t=0,n=this.count;t<n;t++)al.fromBufferAttribute(this,t),al.applyMatrix4(e),this.setXYZ(t,al.x,al.y,al.z);return this}applyNormalMatrix(e){for(let t=0,n=this.count;t<n;t++)al.fromBufferAttribute(this,t),al.applyNormalMatrix(e),this.setXYZ(t,al.x,al.y,al.z);return this}transformDirection(e){for(let t=0,n=this.count;t<n;t++)al.fromBufferAttribute(this,t),al.transformDirection(e),this.setXYZ(t,al.x,al.y,al.z);return this}set(e,t=0){return this.array.set(e,t),this}getComponent(e,t){let n=this.array[e*this.itemSize+t];return this.normalized&&(n=this._denormalize(n)),n}setComponent(e,t,n){return this.normalized&&(n=this._normalize(n)),this.array[e*this.itemSize+t]=n,this}getX(e){let t=this.array[e*this.itemSize];return this.normalized&&(t=this._denormalize(t)),t}setX(e,t){return this.normalized&&(t=this._normalize(t)),this.array[e*this.itemSize]=t,this}getY(e){let t=this.array[e*this.itemSize+1];return this.normalized&&(t=this._denormalize(t)),t}setY(e,t){return this.normalized&&(t=this._normalize(t)),this.array[e*this.itemSize+1]=t,this}getZ(e){let t=this.array[e*this.itemSize+2];return this.normalized&&(t=this._denormalize(t)),t}setZ(e,t){return this.normalized&&(t=this._normalize(t)),this.array[e*this.itemSize+2]=t,this}getW(e){let t=this.array[e*this.itemSize+3];return this.normalized&&(t=this._denormalize(t)),t}setW(e,t){return this.normalized&&(t=this._normalize(t)),this.array[e*this.itemSize+3]=t,this}setXY(e,t,n){return e*=this.itemSize,this.normalized&&(t=this._normalize(t),n=this._normalize(n)),this.array[e+0]=t,this.array[e+1]=n,this}setXYZ(e,t,n,r){return e*=this.itemSize,this.normalized&&(t=this._normalize(t),n=this._normalize(n),r=this._normalize(r)),this.array[e+0]=t,this.array[e+1]=n,this.array[e+2]=r,this}setXYZW(e,t,n,r,i){return e*=this.itemSize,this.normalized&&(t=this._normalize(t),n=this._normalize(n),r=this._normalize(r),i=this._normalize(i)),this.array[e+0]=t,this.array[e+1]=n,this.array[e+2]=r,this.array[e+3]=i,this}onUpload(e){return this.onUploadCallback=e,this}clone(){return new this.constructor(this.array,this.itemSize).copy(this)}toJSON(){let e={itemSize:this.itemSize,type:this.array.constructor.name,array:Array.from(this.array),normalized:this.normalized};return e.name=this.name,e.usage=this.usage,e.gpuType=this.gpuType,e}dispose(){this.dispatchEvent({type:`dispose`})}_denormalize(e){let t=this._normalizationScale;return t===void 0?ya(e,this.array):Math.max(e/t,-1)}_normalize(e){let t=this._normalizationScale;return t===void 0?ba(e,this.array):Math.round(e*t)}},ll=class extends cl{constructor(e,t,n){super(new Uint8Array(e),t,n)}},ul=class extends cl{constructor(e,t,n){super(new Uint16Array(e),t,n)}},dl=class extends cl{constructor(e,t,n){super(new Uint32Array(e),t,n)}},K=class extends cl{constructor(e,t,n){super(new Float32Array(e),t,n)}},fl=new gc,pl=new H,ml=new H,hl=class{constructor(e=new H,t=-1){this.isSphere=!0,this.center=e,this.radius=t}set(e,t){return this.center.copy(e),this.radius=t,this}setFromPoints(e,t){let n=this.center;t===void 0?fl.setFromPoints(e).getCenter(n):n.copy(t);let r=0;for(let t=0,i=e.length;t<i;t++)r=Math.max(r,n.distanceToSquared(e[t]));return this.radius=Math.sqrt(r),this}copy(e){return this.center.copy(e.center),this.radius=e.radius,this}isEmpty(){return this.radius<0}makeEmpty(){return this.center.set(0,0,0),this.radius=-1,this}containsPoint(e){return this.radius>=0&&e.distanceToSquared(this.center)<=this.radius*this.radius}distanceToPoint(e){return e.distanceTo(this.center)-this.radius}intersectsSphere(e){if(this.isEmpty()||e.isEmpty())return!1;let t=this.radius+e.radius;return e.center.distanceToSquared(this.center)<=t*t}intersectsBox(e){return e.intersectsSphere(this)}intersectsPlane(e){return Math.abs(e.distanceToPoint(this.center))<=this.radius}clampPoint(e,t){let n=this.center.distanceToSquared(e);return t.copy(e),n>this.radius*this.radius&&(t.sub(this.center).normalize(),t.multiplyScalar(this.radius).add(this.center)),t}getBoundingBox(e){return this.isEmpty()?(e.makeEmpty(),e):(e.set(this.center,this.center),e.expandByScalar(this.radius),e)}applyMatrix4(e){return this.center.applyMatrix4(e),this.radius*=e.getMaxScaleOnAxis(),this}translate(e){return this.center.add(e),this}expandByPoint(e){if(this.isEmpty())return this.center.copy(e),this.radius=0,this;pl.subVectors(e,this.center);let t=pl.lengthSq();if(t>this.radius*this.radius){let e=Math.sqrt(t),n=(e-this.radius)*.5;this.center.addScaledVector(pl,n/e),this.radius+=n}return this}union(e){return e.isEmpty()?this:this.isEmpty()?(this.copy(e),this):(this.center.equals(e.center)===!0?this.radius=Math.max(this.radius,e.radius):(ml.subVectors(e.center,this.center).setLength(e.radius),this.expandByPoint(pl.copy(e.center).add(ml)),this.expandByPoint(pl.copy(e.center).sub(ml))),this)}equals(e){return e.center.equals(this.center)&&e.radius===this.radius}clone(){return new this.constructor().copy(this)}toJSON(){return{radius:this.radius,center:this.center.toArray()}}fromJSON(e){return this.radius=e.radius,this.center.fromArray(e.center),this}},gl=0,_l=new W,vl=new vs,yl=new H,bl=new gc,xl=new gc,Sl=new H,Cl=new H,wl=new H,Tl=class e extends la{constructor(){super(),this.isBufferGeometry=!0,Object.defineProperty(this,"id",{value:gl++}),this.uuid=pa(),this.name=``,this.type=`BufferGeometry`,this.index=null,this.indirect=null,this.indirectOffset=0,this.attributes={},this.morphAttributes={},this.morphTargetsRelative=!1,this.groups=[],this.boundingBox=null,this.boundingSphere=null,this.drawRange={start:0,count:1/0},this.userData={},this._transformed=!1}getIndex(){return this.index}setIndex(e){return this.index=Array.isArray(e)?new(Ei(e)?dl:ul)(e,1):e,this}setIndirect(e,t=0){return this.indirect=e,this.indirectOffset=t,this}getIndirect(){return this.indirect}getAttribute(e){return this.attributes[e]}setAttribute(e,t){return this.attributes[e]=t,this}deleteAttribute(e){return delete this.attributes[e],this}hasAttribute(e){return this.attributes[e]!==void 0}addGroup(e,t,n=0){this.groups.push({start:e,count:t,materialIndex:n})}clearGroups(){this.groups=[]}setDrawRange(e,t){this.drawRange.start=e,this.drawRange.count=t}applyMatrix4(e){let t=this.attributes.position;t!==void 0&&(t.applyMatrix4(e),t.needsUpdate=!0);let n=this.attributes.normal;if(n!==void 0){let t=new U().getNormalMatrix(e);n.applyNormalMatrix(t),n.needsUpdate=!0}let r=this.attributes.tangent;return r!==void 0&&(r.transformDirection(e),r.needsUpdate=!0),this.boundingBox!==null&&this.computeBoundingBox(),this.boundingSphere!==null&&this.computeBoundingSphere(),this._transformed=!0,this}applyQuaternion(e){return _l.makeRotationFromQuaternion(e),this.applyMatrix4(_l),this}rotateX(e){return _l.makeRotationX(e),this.applyMatrix4(_l),this}rotateY(e){return _l.makeRotationY(e),this.applyMatrix4(_l),this}rotateZ(e){return _l.makeRotationZ(e),this.applyMatrix4(_l),this}translate(e,t,n){return _l.makeTranslation(e,t,n),this.applyMatrix4(_l),this}scale(e,t,n){return _l.makeScale(e,t,n),this.applyMatrix4(_l),this}lookAt(e){return vl.lookAt(e),vl.updateMatrix(),this.applyMatrix4(vl.matrix),this}center(){return this.computeBoundingBox(),this.boundingBox.getCenter(yl).negate(),this.translate(yl.x,yl.y,yl.z),this}setFromPoints(e){let t=this.getAttribute(`position`);if(t===void 0){let t=[];for(let n=0,r=e.length;n<r;n++){let r=e[n];t.push(r.x,r.y,r.z||0)}this.setAttribute(`position`,new K(t,3))}else{let n=Math.min(e.length,t.count);for(let r=0;r<n;r++){let n=e[r];t.setXYZ(r,n.x,n.y,n.z||0)}e.length>t.count&&z(`BufferGeometry: Buffer size too small for points data. Use .dispose() and create a new geometry.`),t.needsUpdate=!0}return this}computeBoundingBox(){this.boundingBox===null&&(this.boundingBox=new gc);let e=this.attributes.position,t=this.morphAttributes.position;if(e&&e.isGLBufferAttribute)B(`BufferGeometry.computeBoundingBox(): GLBufferAttribute requires a manual bounding box.`,this),this.boundingBox.set(new H(-1/0,-1/0,-1/0),new H(1/0,1/0,1/0));else{if(e!==void 0){if(this.boundingBox.setFromBufferAttribute(e),t)for(let e=0,n=t.length;e<n;e++){let n=t[e];bl.setFromBufferAttribute(n),this.morphTargetsRelative?(Cl.addVectors(this.boundingBox.min,bl.min),wl.addVectors(this.boundingBox.max,bl.max),this.boundingBox.expandByPoint(Cl),this.boundingBox.expandByPoint(wl)):(this.boundingBox.expandByPoint(bl.min),this.boundingBox.expandByPoint(bl.max))}}else this.boundingBox.makeEmpty();(isNaN(this.boundingBox.min.x)||isNaN(this.boundingBox.min.y)||isNaN(this.boundingBox.min.z))&&B(`BufferGeometry.computeBoundingBox(): Computed min/max have NaN values. The "position" attribute is likely to have NaN values.`,this)}}computeBoundingSphere(){this.boundingSphere===null&&(this.boundingSphere=new hl);let e=this.attributes.position,t=this.morphAttributes.position;if(e&&e.isGLBufferAttribute)B(`BufferGeometry.computeBoundingSphere(): GLBufferAttribute requires a manual bounding sphere.`,this),this.boundingSphere.set(new H,1/0);else if(e){let n=this.boundingSphere.center;if(bl.setFromBufferAttribute(e),t)for(let e=0,n=t.length;e<n;e++){let n=t[e];xl.setFromBufferAttribute(n),this.morphTargetsRelative?(Cl.addVectors(bl.min,xl.min),wl.addVectors(bl.max,xl.max),bl.expandByPoint(Cl),bl.expandByPoint(wl)):(bl.expandByPoint(xl.min),bl.expandByPoint(xl.max))}bl.getCenter(n);let r=0;for(let t=0,i=e.count;t<i;t++)Sl.fromBufferAttribute(e,t),r=Math.max(r,n.distanceToSquared(Sl));if(t)for(let i=0,a=t.length;i<a;i++){let a=t[i],o=this.morphTargetsRelative;for(let t=0,i=a.count;t<i;t++)Sl.fromBufferAttribute(a,t),o&&(yl.fromBufferAttribute(e,t),Sl.add(yl)),r=Math.max(r,n.distanceToSquared(Sl))}this.boundingSphere.radius=Math.sqrt(r),isNaN(this.boundingSphere.radius)&&B(`BufferGeometry.computeBoundingSphere(): Computed radius is NaN. The "position" attribute is likely to have NaN values.`,this)}}computeTangents(){let e=this.index,t=this.attributes;if(e===null||t.position===void 0||t.normal===void 0||t.uv===void 0){B(`BufferGeometry: .computeTangents() failed. Missing required attributes (index, position, normal or uv)`);return}let n=t.position,r=t.normal,i=t.uv,a=this.getAttribute(`tangent`);(a===void 0||a.count!==n.count)&&(a=new cl(new Float32Array(4*n.count),4),this.setAttribute(`tangent`,a));let o=[],s=[],c=new Uint8Array(n.count);for(let e=0;e<n.count;e++)o[e]=new H,s[e]=new H;let l=new H,u=new H,d=new H,f=new V,p=new V,m=new V,h=new H,g=new H;function _(e,t,r){c[e]=c[t]=c[r]=1,l.fromBufferAttribute(n,e),u.fromBufferAttribute(n,t),d.fromBufferAttribute(n,r),f.fromBufferAttribute(i,e),p.fromBufferAttribute(i,t),m.fromBufferAttribute(i,r),u.sub(l),d.sub(l),p.sub(f),m.sub(f);let a=1/(p.x*m.y-m.x*p.y);isFinite(a)&&(h.copy(u).multiplyScalar(m.y).addScaledVector(d,-p.y).multiplyScalar(a),g.copy(d).multiplyScalar(p.x).addScaledVector(u,-m.x).multiplyScalar(a),o[e].add(h),o[t].add(h),o[r].add(h),s[e].add(g),s[t].add(g),s[r].add(g))}let v=this.groups;v.length===0&&(v=[{start:0,count:e.count}]);for(let t=0,n=v.length;t<n;++t){let n=v[t],r=n.start,i=n.count;for(let t=r,n=Math.min(e.count,r+i);t<n;t+=3)_(e.getX(t+0),e.getX(t+1),e.getX(t+2))}let y=new H,b=new H,x=new H,S=new H;function C(e){x.fromBufferAttribute(r,e),S.copy(x);let t=o[e];y.copy(t),y.sub(x.multiplyScalar(x.dot(t))).normalize(),y.lengthSq()===0&&(Math.abs(S.x)<.9?y.set(1,0,0):y.set(0,1,0),y.crossVectors(S,y).normalize()),b.crossVectors(S,t);let n=b.dot(s[e])<0?-1:1;a.setXYZW(e,y.x,y.y,y.z,n)}for(let e=0,t=n.count;e<t;++e)c[e]&&C(e);this._transformed=!0}computeVertexNormals(){let e=this.index,t=this.getAttribute(`position`);if(t!==void 0){let n=this.getAttribute(`normal`);if(n===void 0||n.count!==t.count)n=new cl(new Float32Array(t.count*3),3),this.setAttribute(`normal`,n);else for(let e=0,t=n.count;e<t;e++)n.setXYZ(e,0,0,0);let r=new H,i=new H,a=new H,o=new H,s=new H,c=new H,l=new H,u=new H;if(e)for(let d=0,f=e.count;d<f;d+=3){let f=e.getX(d+0),p=e.getX(d+1),m=e.getX(d+2);r.fromBufferAttribute(t,f),i.fromBufferAttribute(t,p),a.fromBufferAttribute(t,m),l.subVectors(a,i),u.subVectors(r,i),l.cross(u),o.fromBufferAttribute(n,f),s.fromBufferAttribute(n,p),c.fromBufferAttribute(n,m),o.add(l),s.add(l),c.add(l),n.setXYZ(f,o.x,o.y,o.z),n.setXYZ(p,s.x,s.y,s.z),n.setXYZ(m,c.x,c.y,c.z)}else for(let e=0,o=t.count;e<o;e+=3)r.fromBufferAttribute(t,e+0),i.fromBufferAttribute(t,e+1),a.fromBufferAttribute(t,e+2),l.subVectors(a,i),u.subVectors(r,i),l.cross(u),n.setXYZ(e+0,l.x,l.y,l.z),n.setXYZ(e+1,l.x,l.y,l.z),n.setXYZ(e+2,l.x,l.y,l.z);this.normalizeNormals(),n.needsUpdate=!0}}normalizeNormals(){let e=this.attributes.normal;for(let t=0,n=e.count;t<n;t++)Sl.fromBufferAttribute(e,t),Sl.normalize(),e.setXYZ(t,Sl.x,Sl.y,Sl.z)}toNonIndexed(){function t(e,t){let n=e.array,r=e.itemSize,i=e.normalized,a=new n.constructor(t.length*r),o=0,s=0;for(let i=0,c=t.length;i<c;i++){o=e.isInterleavedBufferAttribute?t[i]*e.data.stride+e.offset:t[i]*r;for(let e=0;e<r;e++)a[s++]=n[o++]}return new cl(a,r,i)}if(this.index===null)return z(`BufferGeometry.toNonIndexed(): BufferGeometry is already non-indexed.`),this;let n=new e,r=this.index.array,i=this.attributes;for(let e in i){let a=t(i[e],r);n.setAttribute(e,a)}let a=this.morphAttributes;for(let e in a){let i=[],o=a[e];for(let e=0,n=o.length;e<n;e++){let n=t(o[e],r);i.push(n)}n.morphAttributes[e]=i}n.morphTargetsRelative=this.morphTargetsRelative;let o=this.groups;for(let e=0,t=o.length;e<t;e++){let t=o[e];n.addGroup(t.start,t.count,t.materialIndex)}return n}toJSON(){let e={metadata:{version:4.7,type:`BufferGeometry`,generator:`BufferGeometry.toJSON`}};if(e.uuid=this.uuid,e.type=this.parameters!==void 0&&this._transformed===!0?`BufferGeometry`:this.type,e.name=this.name,Object.keys(this.userData).length>0&&(e.userData=this.userData),this.parameters!==void 0&&this._transformed!==!0){let t=this.parameters;for(let n in t)t[n]!==void 0&&(e[n]=t[n]);return e}e.data={attributes:{}};let t=this.index;t!==null&&(e.data.index={type:t.array.constructor.name,array:Array.prototype.slice.call(t.array)});let n=this.attributes;for(let t in n){let r=n[t];e.data.attributes[t]=r.toJSON(e.data)}let r={},i=!1;for(let t in this.morphAttributes){let n=this.morphAttributes[t],a=[];for(let t=0,r=n.length;t<r;t++){let r=n[t];a.push(r.toJSON(e.data))}a.length>0&&(r[t]=a,i=!0)}i&&(e.data.morphAttributes=r,e.data.morphTargetsRelative=this.morphTargetsRelative);let a=this.groups;a.length>0&&(e.data.groups=JSON.parse(JSON.stringify(a)));let o=this.boundingSphere;return o!==null&&(e.data.boundingSphere=o.toJSON()),e}clone(){return new this.constructor().copy(this)}copy(e){this.index=null,this.attributes={},this.morphAttributes={},this.groups=[],this.boundingBox=null,this.boundingSphere=null;let t={};this.name=e.name;let n=e.index;n!==null&&this.setIndex(n.clone());let r=e.attributes;for(let e in r){let n=r[e];this.setAttribute(e,n.clone(t))}let i=e.morphAttributes;for(let e in i){let n=[],r=i[e];for(let e=0,i=r.length;e<i;e++)n.push(r[e].clone(t));this.morphAttributes[e]=n}this.morphTargetsRelative=e.morphTargetsRelative;let a=e.groups;for(let e=0,t=a.length;e<t;e++){let t=a[e];this.addGroup(t.start,t.count,t.materialIndex)}let o=e.boundingBox;o!==null&&(this.boundingBox=o.clone());let s=e.boundingSphere;return s!==null&&(this.boundingSphere=s.clone()),this.drawRange.start=e.drawRange.start,this.drawRange.count=e.drawRange.count,this.userData=e.userData,this._transformed=e._transformed,this}dispose(){this.dispatchEvent({type:`dispose`})}},El=class{constructor(e,t){this.isInterleavedBuffer=!0,this.array=e,this.stride=t,this.count=e===void 0?0:e.length/t,this.usage=Ci,this.updateRanges=[],this.version=0,this.uuid=pa()}onUploadCallback(){}set needsUpdate(e){e===!0&&this.version++}setUsage(e){return this.usage=e,this}addUpdateRange(e,t){this.updateRanges.push({start:e,count:t})}clearUpdateRanges(){this.updateRanges.length=0}copy(e){return this.array=new e.array.constructor(e.array),this.count=e.count,this.stride=e.stride,this.usage=e.usage,this}copyAt(e,t,n){e*=this.stride,n*=t.stride;for(let r=0,i=this.stride;r<i;r++)this.array[e+r]=t.array[n+r];return this}set(e,t=0){return this.array.set(e,t),this}clone(e){e.arrayBuffers===void 0&&(e.arrayBuffers={});let t=eu(this.array);e.arrayBuffers[t]===void 0&&(e.arrayBuffers[t]=this.array.slice(0).buffer);let n=new this.array.constructor(e.arrayBuffers[t]),r=new this.constructor(n,this.stride);return r.setUsage(this.usage),r}onUpload(e){return this.onUploadCallback=e,this}toJSON(e){e.arrayBuffers===void 0&&(e.arrayBuffers={});let t=eu(this.array);e.arrayBuffers[t]===void 0&&(e.arrayBuffers[t]=Array.from(new Uint32Array(this.array.slice(0).buffer)));let n={uuid:this.uuid,buffer:t,type:this.array.constructor.name,stride:this.stride};return n.usage=this.usage,n}};function eu(e){return e.buffer._uuid===void 0&&(e.buffer._uuid=pa()),e.byteOffset===0&&e.byteLength===e.buffer.byteLength?e.buffer._uuid:e.buffer._uuid+`:`+e.byteOffset+`:`+e.byteLength}var tu=new H,nu=class e{constructor(e,t,n,r=!1){this.isInterleavedBufferAttribute=!0,this.name=``,this.data=e,this.itemSize=t,this.offset=n,this.normalized=r,this._normalizationScale=e===void 0?void 0:va(e.array)}get count(){return this.data.count}get array(){return this.data.array}set needsUpdate(e){this.data.needsUpdate=e}applyMatrix4(e){for(let t=0,n=this.data.count;t<n;t++)tu.fromBufferAttribute(this,t),tu.applyMatrix4(e),this.setXYZ(t,tu.x,tu.y,tu.z);return this}applyNormalMatrix(e){for(let t=0,n=this.count;t<n;t++)tu.fromBufferAttribute(this,t),tu.applyNormalMatrix(e),this.setXYZ(t,tu.x,tu.y,tu.z);return this}transformDirection(e){for(let t=0,n=this.count;t<n;t++)tu.fromBufferAttribute(this,t),tu.transformDirection(e),this.setXYZ(t,tu.x,tu.y,tu.z);return this}getComponent(e,t){let n=this.array[e*this.data.stride+this.offset+t];return this.normalized&&(n=this._denormalize(n)),n}setComponent(e,t,n){return this.normalized&&(n=this._normalize(n)),this.data.array[e*this.data.stride+this.offset+t]=n,this}setX(e,t){return this.normalized&&(t=this._normalize(t)),this.data.array[e*this.data.stride+this.offset]=t,this}setY(e,t){return this.normalized&&(t=this._normalize(t)),this.data.array[e*this.data.stride+this.offset+1]=t,this}setZ(e,t){return this.normalized&&(t=this._normalize(t)),this.data.array[e*this.data.stride+this.offset+2]=t,this}setW(e,t){return this.normalized&&(t=this._normalize(t)),this.data.array[e*this.data.stride+this.offset+3]=t,this}getX(e){let t=this.data.array[e*this.data.stride+this.offset];return this.normalized&&(t=this._denormalize(t)),t}getY(e){let t=this.data.array[e*this.data.stride+this.offset+1];return this.normalized&&(t=this._denormalize(t)),t}getZ(e){let t=this.data.array[e*this.data.stride+this.offset+2];return this.normalized&&(t=this._denormalize(t)),t}getW(e){let t=this.data.array[e*this.data.stride+this.offset+3];return this.normalized&&(t=this._denormalize(t)),t}setXY(e,t,n){return e=e*this.data.stride+this.offset,this.normalized&&(t=this._normalize(t),n=this._normalize(n)),this.data.array[e+0]=t,this.data.array[e+1]=n,this}setXYZ(e,t,n,r){return e=e*this.data.stride+this.offset,this.normalized&&(t=this._normalize(t),n=this._normalize(n),r=this._normalize(r)),this.data.array[e+0]=t,this.data.array[e+1]=n,this.data.array[e+2]=r,this}setXYZW(e,t,n,r,i){return e=e*this.data.stride+this.offset,this.normalized&&(t=this._normalize(t),n=this._normalize(n),r=this._normalize(r),i=this._normalize(i)),this.data.array[e+0]=t,this.data.array[e+1]=n,this.data.array[e+2]=r,this.data.array[e+3]=i,this}clone(t){if(t===void 0){ia(`InterleavedBufferAttribute.clone(): Cloning an interleaved buffer attribute will de-interleave buffer data.`);let e=[];for(let t=0;t<this.count;t++){let n=t*this.data.stride+this.offset;for(let t=0;t<this.itemSize;t++)e.push(this.data.array[n+t])}return new cl(new this.array.constructor(e),this.itemSize,this.normalized)}return t.interleavedBuffers===void 0&&(t.interleavedBuffers={}),t.interleavedBuffers[this.data.uuid]===void 0&&(t.interleavedBuffers[this.data.uuid]=this.data.clone(t)),new e(t.interleavedBuffers[this.data.uuid],this.itemSize,this.offset,this.normalized)}toJSON(e){if(e===void 0){ia(`InterleavedBufferAttribute.toJSON(): Serializing an interleaved buffer attribute will de-interleave buffer data.`);let e=[];for(let t=0;t<this.count;t++){let n=t*this.data.stride+this.offset;for(let t=0;t<this.itemSize;t++)e.push(this.data.array[n+t])}return{itemSize:this.itemSize,type:this.array.constructor.name,array:e,normalized:this.normalized}}return e.interleavedBuffers===void 0&&(e.interleavedBuffers={}),e.interleavedBuffers[this.data.uuid]===void 0&&(e.interleavedBuffers[this.data.uuid]=this.data.toJSON(e)),{isInterleavedBufferAttribute:!0,itemSize:this.itemSize,data:this.data.uuid,offset:this.offset,normalized:this.normalized}}_denormalize(e){let t=this._normalizationScale;return t===void 0?ya(e,this.data.array):Math.max(e/t,-1)}_normalize(e){let t=this._normalizationScale;return t===void 0?ba(e,this.data.array):Math.round(e*t)}},ru=new H,iu=new H,au=new U,ou=class{constructor(e=new H(1,0,0),t=0){this.isPlane=!0,this.normal=e,this.constant=t}set(e,t){return this.normal.copy(e),this.constant=t,this}setComponents(e,t,n,r){return this.normal.set(e,t,n),this.constant=r,this}setFromNormalAndCoplanarPoint(e,t){return this.normal.copy(e),this.constant=-t.dot(this.normal),this}setFromCoplanarPoints(e,t,n){let r=ru.subVectors(n,t).cross(iu.subVectors(e,t)).normalize();return this.setFromNormalAndCoplanarPoint(r,e),this}copy(e){return this.normal.copy(e.normal),this.constant=e.constant,this}normalize(){let e=1/this.normal.length();return this.normal.multiplyScalar(e),this.constant*=e,this}negate(){return this.constant*=-1,this.normal.negate(),this}distanceToPoint(e){return this.normal.dot(e)+this.constant}distanceToSphere(e){return this.distanceToPoint(e.center)-e.radius}projectPoint(e,t){return t.copy(e).addScaledVector(this.normal,-this.distanceToPoint(e))}intersectLine(e,t,n=!0){let r=e.delta(ru),i=this.normal.dot(r);if(i===0)return this.distanceToPoint(e.start)===0?t.copy(e.start):null;let a=-(e.start.dot(this.normal)+this.constant)/i;return n===!0&&(a<0||a>1)?null:t.copy(e.start).addScaledVector(r,a)}intersectsLine(e){let t=this.distanceToPoint(e.start),n=this.distanceToPoint(e.end);return t<0&&n>0||n<0&&t>0}intersectsBox(e){return e.intersectsPlane(this)}intersectsSphere(e){return e.intersectsPlane(this)}coplanarPoint(e){return e.copy(this.normal).multiplyScalar(-this.constant)}applyMatrix4(e,t){let n=t||au.getNormalMatrix(e),r=this.coplanarPoint(ru).applyMatrix4(e),i=this.normal.applyMatrix3(n).normalize();return this.constant=-r.dot(i),this}translate(e){return this.constant-=e.dot(this.normal),this}equals(e){return e.normal.equals(this.normal)&&e.constant===this.constant}clone(){return new this.constructor().copy(this)}toJSON(){return{normal:this.normal.toArray(),constant:this.constant}}fromJSON(e){return this.normal.fromArray(e.normal),this.constant=e.constant,this}},su=0,cu=class extends la{constructor(){super(),this.isMaterial=!0,Object.defineProperty(this,"id",{value:su++}),this.uuid=pa(),this.name=``,this.type=`Material`,this.blending=1,this.side=0,this.vertexColors=!1,this.opacity=1,this.transparent=!1,this.alphaHash=!1,this.blendSrc=204,this.blendDst=205,this.blendEquation=100,this.blendSrcAlpha=null,this.blendDstAlpha=null,this.blendEquationAlpha=null,this.blendColor=new G(0,0,0),this.blendAlpha=0,this.depthFunc=3,this.depthTest=!0,this.depthWrite=!0,this.stencilWriteMask=255,this.stencilFunc=519,this.stencilRef=0,this.stencilFuncMask=255,this.stencilFail=Si,this.stencilZFail=Si,this.stencilZPass=Si,this.stencilWrite=!1,this.clippingPlanes=null,this.clipIntersection=!1,this.clipShadows=!1,this.shadowSide=null,this.colorWrite=!0,this.precision=null,this.polygonOffset=!1,this.polygonOffsetFactor=0,this.polygonOffsetUnits=0,this.dithering=!1,this.alphaToCoverage=!1,this.premultipliedAlpha=!1,this.forceSinglePass=!1,this.allowOverride=!0,this.visible=!0,this.toneMapped=!0,this.userData={},this.version=0,this._alphaTest=0}get alphaTest(){return this._alphaTest}set alphaTest(e){this._alphaTest>0!=e>0&&this.version++,this._alphaTest=e}onBeforeRender(){}onBeforeCompile(){}customProgramCacheKey(){return this.onBeforeCompile.toString()}setValues(e){if(e!==void 0)for(let t in e){let n=e[t];if(n===void 0){z(`Material: parameter '${t}' has value of undefined.`);continue}let r=this[t];r===void 0?z(`Material: '${t}' is not a property of THREE.${this.type}.`):r&&r.isColor?r.set(n):r&&r.isVector2&&n&&n.isVector2||r&&r.isEuler&&n&&n.isEuler||r&&r.isVector3&&n&&n.isVector3?r.copy(n):this[t]=n}}toJSON(e){let t=e===void 0||typeof e==`string`;t&&(e={textures:{},images:{}});let n={metadata:{version:4.7,type:`Material`,generator:`Material.toJSON`}};n.uuid=this.uuid,n.type=this.type,n.blending=this.blending,n.side=this.side,n.shadowSide=this.shadowSide,n.vertexColors=this.vertexColors,n.opacity=this.opacity,n.transparent=this.transparent,n.blendSrc=this.blendSrc,n.blendDst=this.blendDst,n.blendEquation=this.blendEquation,n.blendSrcAlpha=this.blendSrcAlpha,n.blendDstAlpha=this.blendDstAlpha,n.blendEquationAlpha=this.blendEquationAlpha,n.blendColor=this.blendColor.getHex(),n.blendAlpha=this.blendAlpha,n.depthFunc=this.depthFunc,n.depthTest=this.depthTest,n.depthWrite=this.depthWrite,n.colorWrite=this.colorWrite,n.clipIntersection=this.clipIntersection,n.clipShadows=this.clipShadows,n.stencilWriteMask=this.stencilWriteMask,n.stencilFunc=this.stencilFunc,n.stencilRef=this.stencilRef,n.stencilFuncMask=this.stencilFuncMask,n.stencilFail=this.stencilFail,n.stencilZFail=this.stencilZFail,n.stencilZPass=this.stencilZPass,n.stencilWrite=this.stencilWrite,n.polygonOffset=this.polygonOffset,n.polygonOffsetFactor=this.polygonOffsetFactor,n.polygonOffsetUnits=this.polygonOffsetUnits,n.dithering=this.dithering,n.alphaTest=this.alphaTest,n.alphaHash=this.alphaHash,n.alphaToCoverage=this.alphaToCoverage,n.premultipliedAlpha=this.premultipliedAlpha,n.forceSinglePass=this.forceSinglePass,n.allowOverride=this.allowOverride,n.visible=this.visible,n.toneMapped=this.toneMapped,n.name=this.name,this.color&&this.color.isColor&&(n.color=this.color.getHex()),this.roughness!==void 0&&(n.roughness=this.roughness),this.metalness!==void 0&&(n.metalness=this.metalness),this.sheen!==void 0&&(n.sheen=this.sheen),this.sheenColor&&this.sheenColor.isColor&&(n.sheenColor=this.sheenColor.getHex()),this.sheenRoughness!==void 0&&(n.sheenRoughness=this.sheenRoughness),this.emissive&&this.emissive.isColor&&(n.emissive=this.emissive.getHex()),this.emissiveIntensity!==void 0&&(n.emissiveIntensity=this.emissiveIntensity),this.specular&&this.specular.isColor&&(n.specular=this.specular.getHex()),this.specularIntensity!==void 0&&(n.specularIntensity=this.specularIntensity),this.specularColor&&this.specularColor.isColor&&(n.specularColor=this.specularColor.getHex()),this.shininess!==void 0&&(n.shininess=this.shininess),this.clearcoat!==void 0&&(n.clearcoat=this.clearcoat),this.clearcoatRoughness!==void 0&&(n.clearcoatRoughness=this.clearcoatRoughness),this.diffuseRoughness!==void 0&&(n.diffuseRoughness=this.diffuseRoughness),this.diffuseRoughnessMap&&this.diffuseRoughnessMap.isTexture&&(n.diffuseRoughnessMap=this.diffuseRoughnessMap.toJSON(e).uuid),this.clearcoatMap&&this.clearcoatMap.isTexture&&(n.clearcoatMap=this.clearcoatMap.toJSON(e).uuid),this.clearcoatRoughnessMap&&this.clearcoatRoughnessMap.isTexture&&(n.clearcoatRoughnessMap=this.clearcoatRoughnessMap.toJSON(e).uuid),this.clearcoatNormalMap&&this.clearcoatNormalMap.isTexture&&(n.clearcoatNormalMap=this.clearcoatNormalMap.toJSON(e).uuid,n.clearcoatNormalScale=this.clearcoatNormalScale.toArray()),this.sheenColorMap&&this.sheenColorMap.isTexture&&(n.sheenColorMap=this.sheenColorMap.toJSON(e).uuid),this.sheenRoughnessMap&&this.sheenRoughnessMap.isTexture&&(n.sheenRoughnessMap=this.sheenRoughnessMap.toJSON(e).uuid),this.dispersion!==void 0&&(n.dispersion=this.dispersion),this.retroreflectivity!==void 0&&(n.retroreflectivity=this.retroreflectivity),this.iridescence!==void 0&&(n.iridescence=this.iridescence),this.iridescenceIOR!==void 0&&(n.iridescenceIOR=this.iridescenceIOR),this.iridescenceThicknessMinimum!==void 0&&(n.iridescenceThicknessMinimum=this.iridescenceThicknessMinimum),this.iridescenceThicknessMaximum!==void 0&&(n.iridescenceThicknessMaximum=this.iridescenceThicknessMaximum),this.iridescenceMap&&this.iridescenceMap.isTexture&&(n.iridescenceMap=this.iridescenceMap.toJSON(e).uuid),this.iridescenceThicknessMap&&this.iridescenceThicknessMap.isTexture&&(n.iridescenceThicknessMap=this.iridescenceThicknessMap.toJSON(e).uuid),this.anisotropy!==void 0&&(n.anisotropy=this.anisotropy),this.anisotropyRotation!==void 0&&(n.anisotropyRotation=this.anisotropyRotation),this.anisotropyMap&&this.anisotropyMap.isTexture&&(n.anisotropyMap=this.anisotropyMap.toJSON(e).uuid),this.map&&this.map.isTexture&&(n.map=this.map.toJSON(e).uuid),this.matcap&&this.matcap.isTexture&&(n.matcap=this.matcap.toJSON(e).uuid),this.alphaMap&&this.alphaMap.isTexture&&(n.alphaMap=this.alphaMap.toJSON(e).uuid),this.lightMap&&this.lightMap.isTexture&&(n.lightMap=this.lightMap.toJSON(e).uuid,n.lightMapIntensity=this.lightMapIntensity),this.aoMap&&this.aoMap.isTexture&&(n.aoMap=this.aoMap.toJSON(e).uuid,n.aoMapIntensity=this.aoMapIntensity),this.bumpMap&&this.bumpMap.isTexture&&(n.bumpMap=this.bumpMap.toJSON(e).uuid,n.bumpScale=this.bumpScale),this.normalMap&&this.normalMap.isTexture&&(n.normalMap=this.normalMap.toJSON(e).uuid,n.normalMapType=this.normalMapType,n.normalScale=this.normalScale.toArray()),this.displacementMap&&this.displacementMap.isTexture&&(n.displacementMap=this.displacementMap.toJSON(e).uuid,n.displacementScale=this.displacementScale,n.displacementBias=this.displacementBias),this.roughnessMap&&this.roughnessMap.isTexture&&(n.roughnessMap=this.roughnessMap.toJSON(e).uuid),this.metalnessMap&&this.metalnessMap.isTexture&&(n.metalnessMap=this.metalnessMap.toJSON(e).uuid),this.emissiveMap&&this.emissiveMap.isTexture&&(n.emissiveMap=this.emissiveMap.toJSON(e).uuid),this.specularMap&&this.specularMap.isTexture&&(n.specularMap=this.specularMap.toJSON(e).uuid),this.specularIntensityMap&&this.specularIntensityMap.isTexture&&(n.specularIntensityMap=this.specularIntensityMap.toJSON(e).uuid),this.specularColorMap&&this.specularColorMap.isTexture&&(n.specularColorMap=this.specularColorMap.toJSON(e).uuid),this.envMap&&this.envMap.isTexture&&(n.envMap=this.envMap.toJSON(e).uuid,this.combine!==void 0&&(n.combine=this.combine)),this.envMapRotation!==void 0&&(n.envMapRotation=this.envMapRotation.toArray()),this.envMapIntensity!==void 0&&(n.envMapIntensity=this.envMapIntensity),this.reflectivity!==void 0&&(n.reflectivity=this.reflectivity),this.refractionRatio!==void 0&&(n.refractionRatio=this.refractionRatio),this.gradientMap&&this.gradientMap.isTexture&&(n.gradientMap=this.gradientMap.toJSON(e).uuid),this.transmission!==void 0&&(n.transmission=this.transmission),this.transmissionMap&&this.transmissionMap.isTexture&&(n.transmissionMap=this.transmissionMap.toJSON(e).uuid),this.thickness!==void 0&&(n.thickness=this.thickness),this.thicknessMap&&this.thicknessMap.isTexture&&(n.thicknessMap=this.thicknessMap.toJSON(e).uuid),this.attenuationDistance!==void 0&&(n.attenuationDistance=this.attenuationDistance),this.attenuationColor!==void 0&&(n.attenuationColor=this.attenuationColor.getHex()),this.size!==void 0&&(n.size=this.size),this.sizeAttenuation!==void 0&&(n.sizeAttenuation=this.sizeAttenuation),Array.isArray(this.clippingPlanes)&&this.clippingPlanes.length>0&&(n.clippingPlanes=this.clippingPlanes.map(e=>e.toJSON())),this.rotation!==void 0&&(n.rotation=this.rotation),this.depthPacking!==void 0&&(n.depthPacking=this.depthPacking),this.linewidth!==void 0&&(n.linewidth=this.linewidth),this.linecap!==void 0&&(n.linecap=this.linecap),this.linejoin!==void 0&&(n.linejoin=this.linejoin),this.dashSize!==void 0&&(n.dashSize=this.dashSize),this.gapSize!==void 0&&(n.gapSize=this.gapSize),this.scale!==void 0&&(n.scale=this.scale),this.wireframe!==void 0&&(n.wireframe=this.wireframe),this.wireframeLinewidth!==void 0&&(n.wireframeLinewidth=this.wireframeLinewidth),this.wireframeLinecap!==void 0&&(n.wireframeLinecap=this.wireframeLinecap),this.wireframeLinejoin!==void 0&&(n.wireframeLinejoin=this.wireframeLinejoin),this.flatShading!==void 0&&(n.flatShading=this.flatShading),this.fog!==void 0&&(n.fog=this.fog),Object.keys(this.userData).length>0&&(n.userData=this.userData);function r(e){let t=[];for(let n in e){let r=e[n];delete r.metadata,t.push(r)}return t}if(t){let t=r(e.textures),i=r(e.images);t.length>0&&(n.textures=t),i.length>0&&(n.images=i)}return n}fromJSON(e,t){if(e.uuid!==void 0&&(this.uuid=e.uuid),e.name!==void 0&&(this.name=e.name),e.color!==void 0&&this.color!==void 0&&this.color.setHex(e.color),e.roughness!==void 0&&(this.roughness=e.roughness),e.metalness!==void 0&&(this.metalness=e.metalness),e.sheen!==void 0&&(this.sheen=e.sheen),e.sheenColor!==void 0&&(this.sheenColor=new G().setHex(e.sheenColor)),e.sheenRoughness!==void 0&&(this.sheenRoughness=e.sheenRoughness),e.emissive!==void 0&&this.emissive!==void 0&&this.emissive.setHex(e.emissive),e.specular!==void 0&&this.specular!==void 0&&this.specular.setHex(e.specular),e.specularIntensity!==void 0&&(this.specularIntensity=e.specularIntensity),e.specularColor!==void 0&&this.specularColor!==void 0&&this.specularColor.setHex(e.specularColor),e.shininess!==void 0&&(this.shininess=e.shininess),e.clearcoat!==void 0&&(this.clearcoat=e.clearcoat),e.clearcoatRoughness!==void 0&&(this.clearcoatRoughness=e.clearcoatRoughness),e.diffuseRoughness!==void 0&&(this.diffuseRoughness=e.diffuseRoughness),e.dispersion!==void 0&&(this.dispersion=e.dispersion),e.retroreflectivity!==void 0&&(this.retroreflectivity=e.retroreflectivity),e.iridescence!==void 0&&(this.iridescence=e.iridescence),e.iridescenceIOR!==void 0&&(this.iridescenceIOR=e.iridescenceIOR),e.iridescenceThicknessMinimum!==void 0&&(this.iridescenceThicknessMinimum=e.iridescenceThicknessMinimum),e.iridescenceThicknessMaximum!==void 0&&(this.iridescenceThicknessMaximum=e.iridescenceThicknessMaximum),e.iridescenceThicknessRange!==void 0&&(this.iridescenceThicknessMinimum=e.iridescenceThicknessRange[0],this.iridescenceThicknessMaximum=e.iridescenceThicknessRange[1]),e.transmission!==void 0&&(this.transmission=e.transmission),e.thickness!==void 0&&(this.thickness=e.thickness),e.attenuationDistance!==void 0&&(this.attenuationDistance=e.attenuationDistance===null?1/0:e.attenuationDistance),e.attenuationColor!==void 0&&this.attenuationColor!==void 0&&this.attenuationColor.setHex(e.attenuationColor),e.anisotropy!==void 0&&(this.anisotropy=e.anisotropy),e.anisotropyRotation!==void 0&&(this.anisotropyRotation=e.anisotropyRotation),e.fog!==void 0&&(this.fog=e.fog),e.flatShading!==void 0&&(this.flatShading=e.flatShading),e.blending!==void 0&&(this.blending=e.blending),e.combine!==void 0&&(this.combine=e.combine),e.side!==void 0&&(this.side=e.side),e.shadowSide!==void 0&&(this.shadowSide=e.shadowSide),e.opacity!==void 0&&(this.opacity=e.opacity),e.transparent!==void 0&&(this.transparent=e.transparent),e.alphaTest!==void 0&&(this.alphaTest=e.alphaTest),e.alphaHash!==void 0&&(this.alphaHash=e.alphaHash),e.depthFunc!==void 0&&(this.depthFunc=e.depthFunc),e.depthTest!==void 0&&(this.depthTest=e.depthTest),e.depthWrite!==void 0&&(this.depthWrite=e.depthWrite),e.colorWrite!==void 0&&(this.colorWrite=e.colorWrite),e.clippingPlanes!==void 0&&(this.clippingPlanes=e.clippingPlanes.map(e=>new ou().fromJSON(e))),e.clipIntersection!==void 0&&(this.clipIntersection=e.clipIntersection),e.clipShadows!==void 0&&(this.clipShadows=e.clipShadows),e.depthPacking!==void 0&&(this.depthPacking=e.depthPacking),e.blendSrc!==void 0&&(this.blendSrc=e.blendSrc),e.blendDst!==void 0&&(this.blendDst=e.blendDst),e.blendEquation!==void 0&&(this.blendEquation=e.blendEquation),e.blendSrcAlpha!==void 0&&(this.blendSrcAlpha=e.blendSrcAlpha),e.blendDstAlpha!==void 0&&(this.blendDstAlpha=e.blendDstAlpha),e.blendEquationAlpha!==void 0&&(this.blendEquationAlpha=e.blendEquationAlpha),e.blendColor!==void 0&&this.blendColor!==void 0&&this.blendColor.setHex(e.blendColor),e.blendAlpha!==void 0&&(this.blendAlpha=e.blendAlpha),e.stencilWriteMask!==void 0&&(this.stencilWriteMask=e.stencilWriteMask),e.stencilFunc!==void 0&&(this.stencilFunc=e.stencilFunc),e.stencilRef!==void 0&&(this.stencilRef=e.stencilRef),e.stencilFuncMask!==void 0&&(this.stencilFuncMask=e.stencilFuncMask),e.stencilFail!==void 0&&(this.stencilFail=e.stencilFail),e.stencilZFail!==void 0&&(this.stencilZFail=e.stencilZFail),e.stencilZPass!==void 0&&(this.stencilZPass=e.stencilZPass),e.stencilWrite!==void 0&&(this.stencilWrite=e.stencilWrite),e.wireframe!==void 0&&(this.wireframe=e.wireframe),e.wireframeLinewidth!==void 0&&(this.wireframeLinewidth=e.wireframeLinewidth),e.wireframeLinecap!==void 0&&(this.wireframeLinecap=e.wireframeLinecap),e.wireframeLinejoin!==void 0&&(this.wireframeLinejoin=e.wireframeLinejoin),e.rotation!==void 0&&(this.rotation=e.rotation),e.linewidth!==void 0&&(this.linewidth=e.linewidth),e.linecap!==void 0&&(this.linecap=e.linecap),e.linejoin!==void 0&&(this.linejoin=e.linejoin),e.dashSize!==void 0&&(this.dashSize=e.dashSize),e.gapSize!==void 0&&(this.gapSize=e.gapSize),e.scale!==void 0&&(this.scale=e.scale),e.polygonOffset!==void 0&&(this.polygonOffset=e.polygonOffset),e.polygonOffsetFactor!==void 0&&(this.polygonOffsetFactor=e.polygonOffsetFactor),e.polygonOffsetUnits!==void 0&&(this.polygonOffsetUnits=e.polygonOffsetUnits),e.dithering!==void 0&&(this.dithering=e.dithering),e.alphaToCoverage!==void 0&&(this.alphaToCoverage=e.alphaToCoverage),e.premultipliedAlpha!==void 0&&(this.premultipliedAlpha=e.premultipliedAlpha),e.forceSinglePass!==void 0&&(this.forceSinglePass=e.forceSinglePass),e.allowOverride!==void 0&&(this.allowOverride=e.allowOverride),e.visible!==void 0&&(this.visible=e.visible),e.toneMapped!==void 0&&(this.toneMapped=e.toneMapped),e.userData!==void 0&&(this.userData=e.userData),e.vertexColors!==void 0&&(this.vertexColors=typeof e.vertexColors==`number`?e.vertexColors>0:e.vertexColors),e.size!==void 0&&(this.size=e.size),e.sizeAttenuation!==void 0&&(this.sizeAttenuation=e.sizeAttenuation),e.map!==void 0&&(this.map=t[e.map]||null),e.matcap!==void 0&&(this.matcap=t[e.matcap]||null),e.alphaMap!==void 0&&(this.alphaMap=t[e.alphaMap]||null),e.bumpMap!==void 0&&(this.bumpMap=t[e.bumpMap]||null),e.bumpScale!==void 0&&(this.bumpScale=e.bumpScale),e.normalMap!==void 0&&(this.normalMap=t[e.normalMap]||null),e.normalMapType!==void 0&&(this.normalMapType=e.normalMapType),e.normalScale!==void 0){let t=e.normalScale;Array.isArray(t)===!1&&(t=[t,t]),this.normalScale=new V().fromArray(t)}return e.displacementMap!==void 0&&(this.displacementMap=t[e.displacementMap]||null),e.displacementScale!==void 0&&(this.displacementScale=e.displacementScale),e.displacementBias!==void 0&&(this.displacementBias=e.displacementBias),e.roughnessMap!==void 0&&(this.roughnessMap=t[e.roughnessMap]||null),e.metalnessMap!==void 0&&(this.metalnessMap=t[e.metalnessMap]||null),e.emissiveMap!==void 0&&(this.emissiveMap=t[e.emissiveMap]||null),e.emissiveIntensity!==void 0&&(this.emissiveIntensity=e.emissiveIntensity),e.specularMap!==void 0&&(this.specularMap=t[e.specularMap]||null),e.specularIntensityMap!==void 0&&(this.specularIntensityMap=t[e.specularIntensityMap]||null),e.specularColorMap!==void 0&&(this.specularColorMap=t[e.specularColorMap]||null),e.envMap!==void 0&&(this.envMap=t[e.envMap]||null),e.envMapRotation!==void 0&&this.envMapRotation.fromArray(e.envMapRotation),e.envMapIntensity!==void 0&&(this.envMapIntensity=e.envMapIntensity),e.reflectivity!==void 0&&(this.reflectivity=e.reflectivity),e.refractionRatio!==void 0&&(this.refractionRatio=e.refractionRatio),e.lightMap!==void 0&&(this.lightMap=t[e.lightMap]||null),e.lightMapIntensity!==void 0&&(this.lightMapIntensity=e.lightMapIntensity),e.aoMap!==void 0&&(this.aoMap=t[e.aoMap]||null),e.aoMapIntensity!==void 0&&(this.aoMapIntensity=e.aoMapIntensity),e.gradientMap!==void 0&&(this.gradientMap=t[e.gradientMap]||null),e.clearcoatMap!==void 0&&(this.clearcoatMap=t[e.clearcoatMap]||null),e.clearcoatRoughnessMap!==void 0&&(this.clearcoatRoughnessMap=t[e.clearcoatRoughnessMap]||null),e.clearcoatNormalMap!==void 0&&(this.clearcoatNormalMap=t[e.clearcoatNormalMap]||null),e.clearcoatNormalScale!==void 0&&(this.clearcoatNormalScale=new V().fromArray(e.clearcoatNormalScale)),e.diffuseRoughnessMap!==void 0&&(this.diffuseRoughnessMap=t[e.diffuseRoughnessMap]||null),e.iridescenceMap!==void 0&&(this.iridescenceMap=t[e.iridescenceMap]||null),e.iridescenceThicknessMap!==void 0&&(this.iridescenceThicknessMap=t[e.iridescenceThicknessMap]||null),e.transmissionMap!==void 0&&(this.transmissionMap=t[e.transmissionMap]||null),e.thicknessMap!==void 0&&(this.thicknessMap=t[e.thicknessMap]||null),e.anisotropyMap!==void 0&&(this.anisotropyMap=t[e.anisotropyMap]||null),e.sheenColorMap!==void 0&&(this.sheenColorMap=t[e.sheenColorMap]||null),e.sheenRoughnessMap!==void 0&&(this.sheenRoughnessMap=t[e.sheenRoughnessMap]||null),this}clone(){return new this.constructor().copy(this)}copy(e){this.name=e.name,this.blending=e.blending,this.side=e.side,this.vertexColors=e.vertexColors,this.opacity=e.opacity,this.transparent=e.transparent,this.blendSrc=e.blendSrc,this.blendDst=e.blendDst,this.blendEquation=e.blendEquation,this.blendSrcAlpha=e.blendSrcAlpha,this.blendDstAlpha=e.blendDstAlpha,this.blendEquationAlpha=e.blendEquationAlpha,this.blendColor.copy(e.blendColor),this.blendAlpha=e.blendAlpha,this.depthFunc=e.depthFunc,this.depthTest=e.depthTest,this.depthWrite=e.depthWrite,this.stencilWriteMask=e.stencilWriteMask,this.stencilFunc=e.stencilFunc,this.stencilRef=e.stencilRef,this.stencilFuncMask=e.stencilFuncMask,this.stencilFail=e.stencilFail,this.stencilZFail=e.stencilZFail,this.stencilZPass=e.stencilZPass,this.stencilWrite=e.stencilWrite;let t=e.clippingPlanes,n=null;if(t!==null){let e=t.length;n=Array(e);for(let r=0;r!==e;++r)n[r]=t[r].clone()}return this.clippingPlanes=n,this.clipIntersection=e.clipIntersection,this.clipShadows=e.clipShadows,this.shadowSide=e.shadowSide,this.colorWrite=e.colorWrite,this.precision=e.precision,this.polygonOffset=e.polygonOffset,this.polygonOffsetFactor=e.polygonOffsetFactor,this.polygonOffsetUnits=e.polygonOffsetUnits,this.dithering=e.dithering,this.alphaTest=e.alphaTest,this.alphaHash=e.alphaHash,this.alphaToCoverage=e.alphaToCoverage,this.premultipliedAlpha=e.premultipliedAlpha,this.forceSinglePass=e.forceSinglePass,this.allowOverride=e.allowOverride,this.visible=e.visible,this.toneMapped=e.toneMapped,this.userData=JSON.parse(JSON.stringify(e.userData)),this}dispose(){this.dispatchEvent({type:`dispose`})}set needsUpdate(e){e===!0&&this.version++}},lu=class extends cu{constructor(e){super(),this.isSpriteMaterial=!0,this.type=`SpriteMaterial`,this.color=new G(0xffffff),this.map=null,this.alphaMap=null,this.rotation=0,this.sizeAttenuation=!0,this.transparent=!0,this.fog=!0,this.setValues(e)}copy(e){return super.copy(e),this.color.copy(e.color),this.map=e.map,this.alphaMap=e.alphaMap,this.rotation=e.rotation,this.sizeAttenuation=e.sizeAttenuation,this.fog=e.fog,this}},uu,du=new H,fu=new H,pu=new H,mu=new V,hu=new V,gu=new W,_u=new H,vu=new H,yu=new H,bu=new V,xu=new V,Su=new V,Cu=class extends vs{constructor(e=new lu){if(super(),this.isSprite=!0,this.type=`Sprite`,uu===void 0){uu=new Tl;let e=new El(new Float32Array([-.5,-.5,0,0,0,.5,-.5,0,1,0,.5,.5,0,1,1,-.5,.5,0,0,1]),5);uu.setIndex([0,1,2,0,2,3]),uu.setAttribute(`position`,new nu(e,3,0,!1)),uu.setAttribute(`uv`,new nu(e,2,3,!1))}this.geometry=uu,this.material=e,this.center=new V(.5,.5),this.count=1}intersectsFrustum(e){return e.intersectsSprite(this)}raycast(e,t){e.camera===null&&B(`Sprite: "Raycaster.camera" needs to be set in order to raycast against sprites.`),fu.setFromMatrixScale(this.matrixWorld),gu.copy(e.camera.matrixWorld),this.modelViewMatrix.multiplyMatrices(e.camera.matrixWorldInverse,this.matrixWorld),pu.setFromMatrixPosition(this.modelViewMatrix),e.camera.isPerspectiveCamera&&this.material.sizeAttenuation===!1&&fu.multiplyScalar(-pu.z);let n=this.material.rotation,r,i;n!==0&&(i=Math.cos(n),r=Math.sin(n));let a=this.center;wu(_u.set(-.5,-.5,0),pu,a,fu,r,i),wu(vu.set(.5,-.5,0),pu,a,fu,r,i),wu(yu.set(.5,.5,0),pu,a,fu,r,i),bu.set(0,0),xu.set(1,0),Su.set(1,1);let o=e.ray.intersectTriangle(_u,vu,yu,!1,du);if(o===null&&(wu(vu.set(-.5,.5,0),pu,a,fu,r,i),xu.set(0,1),(o=e.ray.intersectTriangle(_u,yu,vu,!1,du))===null))return;let s=e.ray.origin.distanceTo(du);s<e.near||s>e.far||t.push({distance:s,point:du.clone(),uv:hc.getInterpolation(du,_u,vu,yu,bu,xu,Su,new V),face:null,object:this})}copy(e,t){return super.copy(e,t),e.center!==void 0&&this.center.copy(e.center),this.material=e.material,this.count=e.count,this}toJSON(e){let t=super.toJSON(e);return t.object.center=this.center.toArray(),t.object.count=this.count,t}};function wu(e,t,n,r,i,a){mu.subVectors(e,n).addScalar(.5).multiply(r),i===void 0?hu.copy(mu):(hu.x=a*mu.x-i*mu.y,hu.y=i*mu.x+a*mu.y),e.copy(t),e.x+=hu.x,e.y+=hu.y,e.applyMatrix4(gu)}var Tu=new H,Eu=new H,ed=new H,td=new H,nd=class{constructor(e=new H,t=new H(0,0,-1)){this.origin=e,this.direction=t}set(e,t){return this.origin.copy(e),this.direction.copy(t),this}copy(e){return this.origin.copy(e.origin),this.direction.copy(e.direction),this}at(e,t){return t.copy(this.origin).addScaledVector(this.direction,e)}lookAt(e){return this.direction.copy(e).sub(this.origin).normalize(),this}recast(e){return this.origin.copy(this.at(e,Tu)),this}closestPointToPoint(e,t){t.subVectors(e,this.origin);let n=t.dot(this.direction);return n<0?t.copy(this.origin):t.copy(this.origin).addScaledVector(this.direction,n)}distanceToPoint(e){return Math.sqrt(this.distanceSqToPoint(e))}distanceSqToPoint(e){let t=Tu.subVectors(e,this.origin).dot(this.direction);return t<0?this.origin.distanceToSquared(e):(Tu.copy(this.origin).addScaledVector(this.direction,t),Tu.distanceToSquared(e))}distanceSqToSegment(e,t,n,r){Eu.copy(e).add(t).multiplyScalar(.5),ed.copy(t).sub(e).normalize(),td.copy(this.origin).sub(Eu);let i=e.distanceTo(t)*.5,a=-this.direction.dot(ed),o=td.dot(this.direction),s=-td.dot(ed),c=td.lengthSq(),l=Math.abs(1-a*a),u,d,f,p;if(l>0){if(u=a*s-o,d=a*o-s,p=i*l,u>=0){if(d>=-p){if(d<=p){let e=1/l;u*=e,d*=e,f=u*(u+a*d+2*o)+d*(a*u+d+2*s)+c}else d=i,u=Math.max(0,-(a*d+o)),f=-u*u+d*(d+2*s)+c}else d=-i,u=Math.max(0,-(a*d+o)),f=-u*u+d*(d+2*s)+c}else d<=-p?(u=Math.max(0,-(-a*i+o)),d=u>0?-i:Math.min(Math.max(-i,-s),i),f=-u*u+d*(d+2*s)+c):d<=p?(u=0,d=Math.min(Math.max(-i,-s),i),f=d*(d+2*s)+c):(u=Math.max(0,-(a*i+o)),d=u>0?i:Math.min(Math.max(-i,-s),i),f=-u*u+d*(d+2*s)+c)}else d=a>0?-i:i,u=Math.max(0,-(a*d+o)),f=-u*u+d*(d+2*s)+c;return n&&n.copy(this.origin).addScaledVector(this.direction,u),r&&r.copy(Eu).addScaledVector(ed,d),f}intersectSphere(e,t){if(e.radius<0)return null;Tu.subVectors(e.center,this.origin);let n=Tu.dot(this.direction),r=Tu.dot(Tu)-n*n,i=e.radius*e.radius;if(r>i)return null;let a=Math.sqrt(i-r),o=n-a,s=n+a;return s<0?null:o<0?this.at(s,t):this.at(o,t)}intersectsSphere(e){return e.radius<0?!1:this.distanceSqToPoint(e.center)<=e.radius*e.radius}distanceToPlane(e){let t=e.normal.dot(this.direction);if(t===0)return e.distanceToPoint(this.origin)===0?0:null;let n=-(this.origin.dot(e.normal)+e.constant)/t;return n>=0?n:null}intersectPlane(e,t){let n=this.distanceToPlane(e);return n===null?null:this.at(n,t)}intersectsPlane(e){let t=e.distanceToPoint(this.origin);return t===0||e.normal.dot(this.direction)*t<0}intersectBox(e,t){let n,r,i,a,o,s,c=1/this.direction.x,l=1/this.direction.y,u=1/this.direction.z,d=this.origin;return c>=0?(n=(e.min.x-d.x)*c,r=(e.max.x-d.x)*c):(n=(e.max.x-d.x)*c,r=(e.min.x-d.x)*c),l>=0?(i=(e.min.y-d.y)*l,a=(e.max.y-d.y)*l):(i=(e.max.y-d.y)*l,a=(e.min.y-d.y)*l),n>a||i>r||((i>n||isNaN(n))&&(n=i),(a<r||isNaN(r))&&(r=a),u>=0?(o=(e.min.z-d.z)*u,s=(e.max.z-d.z)*u):(o=(e.max.z-d.z)*u,s=(e.min.z-d.z)*u),n>s||o>r)||((o>n||n!==n)&&(n=o),(s<r||r!==r)&&(r=s),r<0)?null:this.at(n>=0?n:r,t)}intersectsBox(e){return this.intersectBox(e,Tu)!==null}intersectTriangle(e,t,n,r,i){let a=this.origin,o=this.direction,s=o.x,c=o.y,l=o.z,u=e.x-a.x,d=e.y-a.y,f=e.z-a.z,p=t.x-a.x,m=t.y-a.y,h=t.z-a.z,g=n.x-a.x,_=n.y-a.y,v=n.z-a.z,y=Math.abs(s),b=Math.abs(c),x=Math.abs(l),S,C,w,T,E,D,O,k,A,j,ee,M;if(y>=b&&y>=x?(w=s,D=u,A=p,M=g,s>=0?(S=c,C=l,T=d,E=f,O=m,k=h,j=_,ee=v):(S=l,C=c,T=f,E=d,O=h,k=m,j=v,ee=_)):b>=x?(w=c,D=d,A=m,M=_,c>=0?(S=l,C=s,T=f,E=u,O=h,k=p,j=v,ee=g):(S=s,C=l,T=u,E=f,O=p,k=h,j=g,ee=v)):(w=l,D=f,A=h,M=v,l>=0?(S=s,C=c,T=u,E=d,O=p,k=m,j=g,ee=_):(S=c,C=s,T=d,E=u,O=m,k=p,j=_,ee=g)),w===0)return null;let N=S/w,te=C/w,P=1/w,ne=T-N*D,re=E-te*D,ie=O-N*A,ae=k-te*A,oe=j-N*M,se=ee-te*M,F=oe*ae-se*ie,ce=ne*se-re*oe,le=ie*re-ae*ne;if(r){if(F<0||ce<0||le<0)return null}else if((F<0||ce<0||le<0)&&(F>0||ce>0||le>0))return null;let ue=F+ce+le;if(ue===0)return null;let de=P*(F*D+ce*A+le*M);return(ue>0?de<0:de>0)?null:this.at(de/ue,i)}applyMatrix4(e){return this.origin.applyMatrix4(e),this.direction.transformDirection(e),this}equals(e){return e.origin.equals(this.origin)&&e.direction.equals(this.direction)}clone(){return new this.constructor().copy(this)}},rd=class extends cu{constructor(e){super(),this.isMeshBasicMaterial=!0,this.type=`MeshBasicMaterial`,this.color=new G(0xffffff),this.map=null,this.lightMap=null,this.lightMapIntensity=1,this.aoMap=null,this.aoMapIntensity=1,this.specularMap=null,this.alphaMap=null,this.envMap=null,this.envMapRotation=new Eo,this.combine=0,this.reflectivity=1,this.refractionRatio=.98,this.wireframe=!1,this.wireframeLinewidth=1,this.wireframeLinecap=`round`,this.wireframeLinejoin=`round`,this.fog=!0,this.setValues(e)}copy(e){return super.copy(e),this.color.copy(e.color),this.map=e.map,this.lightMap=e.lightMap,this.lightMapIntensity=e.lightMapIntensity,this.aoMap=e.aoMap,this.aoMapIntensity=e.aoMapIntensity,this.specularMap=e.specularMap,this.alphaMap=e.alphaMap,this.envMap=e.envMap,this.envMapRotation.copy(e.envMapRotation),this.combine=e.combine,this.reflectivity=e.reflectivity,this.refractionRatio=e.refractionRatio,this.wireframe=e.wireframe,this.wireframeLinewidth=e.wireframeLinewidth,this.wireframeLinecap=e.wireframeLinecap,this.wireframeLinejoin=e.wireframeLinejoin,this.fog=e.fog,this}},id=new W,ad=new nd,od=new hl,sd=new H,cd=new H,ld=new H,ud=new H,dd=new H,fd=new H,pd=new H,md=new V,hd=new V,gd=new V,_d=new fo,vd=new fo,yd=new H,bd=new H,xd=class extends vs{constructor(e=new Tl,t=new rd){super(),this.isMesh=!0,this.type=`Mesh`,this.geometry=e,this.material=t,this.morphTargetDictionary=void 0,this.morphTargetInfluences=void 0,this.count=1,this.updateMorphTargets()}copy(e,t){return super.copy(e,t),this.morphTargetInfluences=e.morphTargetInfluences===void 0?void 0:e.morphTargetInfluences.slice(),this.morphTargetDictionary=e.morphTargetDictionary===void 0?void 0:Object.assign({},e.morphTargetDictionary),this.material=Array.isArray(e.material)?e.material.slice():e.material,this.geometry=e.geometry,this.count=e.count,this}updateMorphTargets(){let e=this.geometry.morphAttributes,t=Object.keys(e);if(t.length>0){let n=e[t[0]];if(n!==void 0){this.morphTargetInfluences=[],this.morphTargetDictionary={};for(let e=0,t=n.length;e<t;e++){let t=n[e].name||String(e);this.morphTargetInfluences.push(0),this.morphTargetDictionary[t]=e}}}}getVertexPosition(e,t){return this.getVertexAttribute(`position`,e,t)}getVertexAttribute(e,t,n){let r=this.geometry,i=r.attributes[e],a=r.morphAttributes[e],o=r.morphTargetsRelative;n.fromBufferAttribute(i,t);let s=this.morphTargetInfluences;if(a&&s){vd.setScalar(0);for(let e=0,r=a.length;e<r;e++){let r=s[e];r!==0&&(_d.fromBufferAttribute(a[e],t),o?vd.addScaledVector(_d,r):vd.addScaledVector(_d.sub(n),r))}n.add(vd)}return n}intersectsFrustum(e){return e.intersectsObject(this)}raycast(e,t){let n=this.geometry,r=this.material,i=this.matrixWorld;r!==void 0&&(n.boundingSphere===null&&n.computeBoundingSphere(),od.copy(n.boundingSphere),od.applyMatrix4(i),ad.copy(e.ray).recast(e.near),od.containsPoint(ad.origin)===!1&&(ad.intersectSphere(od,sd)===null||ad.origin.distanceToSquared(sd)>(e.far-e.near)**2)||(id.copy(i).invert(),ad.copy(e.ray).applyMatrix4(id),(n.boundingBox===null||ad.intersectsBox(n.boundingBox)!==!1)&&this._computeIntersections(e,t,ad)))}_computeIntersections(e,t,n){let r,i=this.geometry,a=this.material,o=i.index,s=i.attributes.position,c=i.attributes.uv,l=i.attributes.uv1,u=i.attributes.normal,d=i.groups,f=i.drawRange;if(o!==null){if(Array.isArray(a))for(let i=0,s=d.length;i<s;i++){let s=d[i],p=a[s.materialIndex],m=Math.max(s.start,f.start),h=Math.min(o.count,Math.min(s.start+s.count,f.start+f.count));for(let i=m,a=h;i<a;i+=3){let a=o.getX(i),d=o.getX(i+1),f=o.getX(i+2);(r=Cd(this,p,e,n,c,l,u,a,d,f))&&(r.faceIndex=Math.floor(i/3),r.face.materialIndex=s.materialIndex,t.push(r))}}else{let i=Math.max(0,f.start),s=Math.min(o.count,f.start+f.count);for(let d=i,f=s;d<f;d+=3){let i=o.getX(d),s=o.getX(d+1),f=o.getX(d+2);(r=Cd(this,a,e,n,c,l,u,i,s,f))&&(r.faceIndex=Math.floor(d/3),t.push(r))}}}else if(s!==void 0){if(Array.isArray(a))for(let i=0,o=d.length;i<o;i++){let o=d[i],p=a[o.materialIndex],m=Math.max(o.start,f.start),h=Math.min(s.count,Math.min(o.start+o.count,f.start+f.count));for(let i=m,a=h;i<a;i+=3){let a=i,s=i+1,d=i+2;(r=Cd(this,p,e,n,c,l,u,a,s,d))&&(r.faceIndex=Math.floor(i/3),r.face.materialIndex=o.materialIndex,t.push(r))}}else{let i=Math.max(0,f.start),o=Math.min(s.count,f.start+f.count);for(let s=i,d=o;s<d;s+=3){let i=s,o=s+1,d=s+2;(r=Cd(this,a,e,n,c,l,u,i,o,d))&&(r.faceIndex=Math.floor(s/3),t.push(r))}}}}};function Sd(e,t,n,r,i,a,o,s){if((t.side===1?r.intersectTriangle(o,a,i,!0,s):r.intersectTriangle(i,a,o,t.side===0,s))===null)return null;bd.copy(s),bd.applyMatrix4(e.matrixWorld);let c=n.ray.origin.distanceTo(bd);return c<n.near||c>n.far?null:{distance:c,point:bd.clone(),object:e}}function Cd(e,t,n,r,i,a,o,s,c,l){e.getVertexAttribute(`position`,s,cd),e.getVertexAttribute(`position`,c,ld),e.getVertexAttribute(`position`,l,ud);let u=Sd(e,t,n,r,cd,ld,ud,yd);if(u){let t=new H;hc.getBarycoord(yd,cd,ld,ud,t),i&&(e.getVertexAttribute(`uv`,s,md),e.getVertexAttribute(`uv`,c,hd),e.getVertexAttribute(`uv`,l,gd),u.uv=new V().addScaledVector(md,t.x).addScaledVector(hd,t.y).addScaledVector(gd,t.z)),a&&(e.getVertexAttribute(`uv1`,s,md),e.getVertexAttribute(`uv1`,c,hd),e.getVertexAttribute(`uv1`,l,gd),u.uv1=new V().addScaledVector(md,t.x).addScaledVector(hd,t.y).addScaledVector(gd,t.z)),o&&(e.getVertexAttribute(`normal`,s,dd),e.getVertexAttribute(`normal`,c,fd),e.getVertexAttribute(`normal`,l,pd),u.normal=new H().addScaledVector(dd,t.x).addScaledVector(fd,t.y).addScaledVector(pd,t.z),u.normal.dot(r.direction)>0&&u.normal.multiplyScalar(-1));let n={a:s,b:c,c:l,normal:new H,materialIndex:0};hc.getNormal(cd,ld,ud,n.normal),u.face=n,u.barycoord=t}return u}var wd=new fo,Td=new fo,Ed=new fo,ef=new fo,tf=new fo,nf=new H,rf=new hl,af=new W,of=new nd,sf=class extends xd{constructor(e,t){super(e,t),this.isSkinnedMesh=!0,this.type=`SkinnedMesh`,this.bindMode=bt,this.bindMatrix=new W,this.bindMatrixInverse=new W,this.boundingBox=null,this.boundingSphere=null}computeBoundingBox(){let e=this.geometry;this.boundingBox===null&&(this.boundingBox=new gc),this.boundingBox.makeEmpty();let t=e.getAttribute(`position`);for(let e=0;e<t.count;e++)this.getVertexPosition(e,nf),this.boundingBox.expandByPoint(nf)}computeBoundingSphere(){let e=this.geometry;this.boundingSphere===null&&(this.boundingSphere=new hl),this.boundingSphere.makeEmpty();let t=e.getAttribute(`position`);for(let e=0;e<t.count;e++)this.getVertexPosition(e,nf),this.boundingSphere.expandByPoint(nf)}copy(e,t){return super.copy(e,t),this.bindMode=e.bindMode,this.bindMatrix.copy(e.bindMatrix),this.bindMatrixInverse.copy(e.bindMatrixInverse),this.skeleton=e.skeleton,this.boundingBox=e.boundingBox===null?null:e.boundingBox.clone(),this.boundingSphere=e.boundingSphere===null?null:e.boundingSphere.clone(),this}raycast(e,t){let n=this.material,r=this.matrixWorld;n!==void 0&&(this.boundingSphere===null&&this.computeBoundingSphere(),rf.copy(this.boundingSphere),rf.applyMatrix4(r),e.ray.intersectsSphere(rf)!==!1&&(af.copy(r).invert(),of.copy(e.ray).applyMatrix4(af),this.boundingBox===null||of.intersectsBox(this.boundingBox)!==!1)&&this._computeIntersections(e,t,of))}getVertexAttribute(e,t,n){return super.getVertexAttribute(e,t,n),e===`position`?this.applyBoneTransform(t,n):(e===`normal`||e===`tangent`)&&(tf.set(n.x,n.y,n.z,0),this.applyBoneTransform(t,tf),n.x=tf.x,n.y=tf.y,n.z=tf.z),n}bind(e,t){this.skeleton=e,t===void 0&&(this.updateMatrixWorld(!0),this.skeleton.calculateInverses(),t=this.matrixWorld),this.bindMatrix.copy(t),this.bindMatrixInverse.copy(t).invert()}pose(){this.skeleton.pose()}normalizeSkinWeights(){let e=new fo,t=this.geometry.attributes.skinWeight;for(let n=0,r=t.count;n<r;n++){e.fromBufferAttribute(t,n);let r=1/e.manhattanLength();r===1/0?e.set(1,0,0,0):e.multiplyScalar(r),t.setXYZW(n,e.x,e.y,e.z,e.w)}}updateMatrixWorld(e){super.updateMatrixWorld(e),this.bindMode===`attached`?this.bindMatrixInverse.copy(this.matrixWorld).invert():this.bindMode===`detached`?this.bindMatrixInverse.copy(this.bindMatrix).invert():z(`SkinnedMesh: Unrecognized bindMode: `+this.bindMode)}applyBoneTransform(e,t){let n=this.skeleton,r=this.geometry;Td.fromBufferAttribute(r.attributes.skinIndex,e),Ed.fromBufferAttribute(r.attributes.skinWeight,e),t.isVector4?(wd.copy(t),t.set(0,0,0,0)):(wd.set(t.x,t.y,t.z,1),t.set(0,0,0)),wd.applyMatrix4(this.bindMatrix);for(let e=0;e<4;e++){let r=Ed.getComponent(e);if(r!==0){let i=Td.getComponent(e);ef.copy(wd).applyMatrix4(n.boneInverses[i]).applyMatrix4(n.bones[i].matrixWorld),t.addScaledVector(ef,r)}}return t.isVector4&&(t.w=wd.w),t.applyMatrix4(this.bindMatrixInverse)}},cf=class extends vs{constructor(){super(),this.isBone=!0,this.type=`Bone`}},lf=class extends uo{constructor(e=null,t=1,n=1,r,i,a,o,s,c=wt,l=wt,u,d){super(null,a,o,s,c,l,r,i,u,d),this.isDataTexture=!0,this.image={data:e,width:t,height:n},this.generateMipmaps=!1,this.flipY=!1,this.unpackAlignment=1}},uf=new W,df=new W,ff=class e{constructor(e=[],t=[]){this.uuid=pa(),this.bones=e.slice(0),this.boneInverses=t,this.boneMatrices=null,this.previousBoneMatrices=null,this.boneTexture=null,this.previousBoneTexture=null,this.init()}init(){let e=this.bones,t=this.boneInverses;if(this.boneMatrices=new Float32Array(e.length*16),t.length===0)this.calculateInverses();else if(e.length!==t.length){z(`Skeleton: Number of inverse bone matrices does not match amount of bones.`),this.boneInverses=[];for(let e=0,t=this.bones.length;e<t;e++)this.boneInverses.push(new W)}}calculateInverses(){this.boneInverses.length=0;for(let e=0,t=this.bones.length;e<t;e++){let t=new W;this.bones[e]&&t.copy(this.bones[e].matrixWorld).invert(),this.boneInverses.push(t)}}pose(){for(let e=0,t=this.bones.length;e<t;e++){let t=this.bones[e];t&&t.matrixWorld.copy(this.boneInverses[e]).invert()}for(let e=0,t=this.bones.length;e<t;e++){let t=this.bones[e];t&&(t.parent&&t.parent.isBone?(t.matrix.copy(t.parent.matrixWorld).invert(),t.matrix.multiply(t.matrixWorld)):t.matrix.copy(t.matrixWorld),t.matrix.decompose(t.position,t.quaternion,t.scale))}}update(){let e=this.bones,t=this.boneInverses,n=this.boneMatrices,r=this.boneTexture;for(let r=0,i=e.length;r<i;r++){let i=e[r]?e[r].matrixWorld:df;uf.multiplyMatrices(i,t[r]),uf.toArray(n,r*16)}r!==null&&(r.needsUpdate=!0)}clone(){return new e(this.bones,this.boneInverses)}computeBoneTexture(){let e=Math.sqrt(this.bones.length*4);e=Math.ceil(e/4)*4,e=Math.max(e,4);let t=new Float32Array(e*e*4);t.set(this.boneMatrices);let n=new lf(t,e,e,yn,un);return n.needsUpdate=!0,this.boneMatrices=t,this.boneTexture=n,this}getBoneByName(e){for(let t=0,n=this.bones.length;t<n;t++){let n=this.bones[t];if(n.name===e)return n}}dispose(){this.boneTexture!==null&&(this.boneTexture.dispose(),this.boneTexture=null),this.previousBoneTexture!==null&&(this.previousBoneTexture.dispose(),this.previousBoneTexture=null)}fromJSON(e,t){this.uuid=e.uuid;for(let n=0,r=e.bones.length;n<r;n++){let r=e.bones[n],i=t[r];i===void 0&&(z(`Skeleton: No bone found with UUID:`,r),i=new cf),this.bones.push(i),this.boneInverses.push(new W().fromArray(e.boneInverses[n]))}return this.init(),this}toJSON(){let e={metadata:{version:4.7,type:`Skeleton`,generator:`Skeleton.toJSON`},bones:[],boneInverses:[]};e.uuid=this.uuid;let t=this.bones,n=this.boneInverses;for(let r=0,i=t.length;r<i;r++){let i=t[r];e.bones.push(i.uuid);let a=n[r];e.boneInverses.push(a.toArray())}return e}},pf=class extends cl{constructor(e,t,n,r=1){super(e,t,n),this.isInstancedBufferAttribute=!0,this.meshPerAttribute=r}copy(e){return super.copy(e),this.meshPerAttribute=e.meshPerAttribute,this}toJSON(){let e=super.toJSON();return e.meshPerAttribute=this.meshPerAttribute,e.isInstancedBufferAttribute=!0,e}},mf=new W,hf=new W,gf=[],_f=new gc,vf=new W,yf=new xd,bf=new hl,xf=class extends xd{constructor(e,t,n){super(e,t),this.isInstancedMesh=!0,this.instanceMatrix=new pf(new Float32Array(n*16),16),this.instanceColor=null,this.morphTexture=null,this.previousMorphTexture=null,this.count=n,this.boundingBox=null,this.boundingSphere=null;for(let e=0;e<n;e++)this.setMatrixAt(e,vf)}computeBoundingBox(){let e=this.geometry,t=this.count;this.boundingBox===null&&(this.boundingBox=new gc),e.boundingBox===null&&e.computeBoundingBox(),this.boundingBox.makeEmpty();for(let n=0;n<t;n++)this.getMatrixAt(n,mf),_f.copy(e.boundingBox).applyMatrix4(mf),this.boundingBox.union(_f)}computeBoundingSphere(){let e=this.geometry,t=this.count;this.boundingSphere===null&&(this.boundingSphere=new hl),e.boundingSphere===null&&e.computeBoundingSphere(),this.boundingSphere.makeEmpty();for(let n=0;n<t;n++)this.getMatrixAt(n,mf),bf.copy(e.boundingSphere).applyMatrix4(mf),this.boundingSphere.union(bf)}copy(e,t){return super.copy(e,t),this.instanceMatrix.copy(e.instanceMatrix),this.morphTexture=e.morphTexture===null?null:e.morphTexture.clone(),this.instanceColor=e.instanceColor===null?null:e.instanceColor.clone(),this.count=e.count,this.boundingBox=e.boundingBox===null?null:e.boundingBox.clone(),this.boundingSphere=e.boundingSphere===null?null:e.boundingSphere.clone(),this}getColorAt(e,t){return this.instanceColor===null?t.setRGB(1,1,1):t.fromArray(this.instanceColor.array,e*3)}getMatrixAt(e,t){return t.fromArray(this.instanceMatrix.array,e*16)}getMorphAt(e,t){let n=t.morphTargetInfluences,r=this.morphTexture.source.data.data,i=e*(n.length+1)+1;for(let e=0;e<n.length;e++)n[e]=r[i+e]}raycast(e,t){let n=this.matrixWorld,r=this.count;if(yf.geometry=this.geometry,yf.material=this.material,yf.material!==void 0&&(this.boundingSphere===null&&this.computeBoundingSphere(),bf.copy(this.boundingSphere),bf.applyMatrix4(n),e.ray.intersectsSphere(bf)!==!1))for(let i=0;i<r;i++){this.getMatrixAt(i,mf),hf.multiplyMatrices(n,mf),yf.matrixWorld=hf,yf.raycast(e,gf);for(let e=0,n=gf.length;e<n;e++){let n=gf[e];n.instanceId=i,n.object=this,t.push(n)}gf.length=0}}setColorAt(e,t){return this.instanceColor===null&&(this.instanceColor=new pf(new Float32Array(this.instanceMatrix.count*3).fill(1),3)),t.toArray(this.instanceColor.array,e*3),this}setMatrixAt(e,t){return t.toArray(this.instanceMatrix.array,e*16),this}setMorphAt(e,t){let n=t.morphTargetInfluences,r=n.length+1;this.morphTexture===null&&(this.morphTexture=new lf(new Float32Array(r*this.count),r,this.count,Sn,un));let i=this.morphTexture.source.data.data,a=0;for(let e=0;e<n.length;e++)a+=n[e];let o=this.geometry.morphTargetsRelative?1:1-a,s=r*e;return i[s]=o,i.set(n,s+1),this}updateMorphTargets(){}dispose(){super.dispose(),this.instanceMatrix.dispose(),this.instanceColor!==null&&this.instanceColor.dispose(),this.morphTexture!==null&&(this.morphTexture.dispose(),this.morphTexture=null),this.previousMorphTexture!==null&&(this.previousMorphTexture.dispose(),this.previousMorphTexture=null)}},Sf=new hl,Cf=new V(.5,.5),wf=new H,Tf=class{constructor(e=new ou,t=new ou,n=new ou,r=new ou,i=new ou,a=new ou){this.planes=[e,t,n,r,i,a]}set(e,t,n,r,i,a){let o=this.planes;return o[0].copy(e),o[1].copy(t),o[2].copy(n),o[3].copy(r),o[4].copy(i),o[5].copy(a),this}copy(e){let t=this.planes;for(let n=0;n<6;n++)t[n].copy(e.planes[n]);return this}setFromProjectionMatrix(e,t=Ti,n=!1){let r=this.planes,i=e.elements,a=i[0],o=i[1],s=i[2],c=i[3],l=i[4],u=i[5],d=i[6],f=i[7],p=i[8],m=i[9],h=i[10],g=i[11],_=i[12],v=i[13],y=i[14],b=i[15];if(r[0].setComponents(c-a,f-l,g-p,b-_).normalize(),r[1].setComponents(c+a,f+l,g+p,b+_).normalize(),r[2].setComponents(c+o,f+u,g+m,b+v).normalize(),r[3].setComponents(c-o,f-u,g-m,b-v).normalize(),n)r[4].setComponents(s,d,h,y).normalize(),r[5].setComponents(c-s,f-d,g-h,b-y).normalize();else if(r[4].setComponents(c-s,f-d,g-h,b-y).normalize(),t===2e3)r[5].setComponents(c+s,f+d,g+h,b+y).normalize();else if(t===2001)r[5].setComponents(s,d,h,y).normalize();else throw Error(`THREE.Frustum.setFromProjectionMatrix(): Invalid coordinate system: `+t);return this}intersectsObject(e){if(e.boundingSphere!==void 0)e.boundingSphere===null&&e.computeBoundingSphere(),Sf.copy(e.boundingSphere).applyMatrix4(e.matrixWorld);else{let t=e.geometry;t.boundingSphere===null&&t.computeBoundingSphere(),Sf.copy(t.boundingSphere).applyMatrix4(e.matrixWorld)}return this.intersectsSphere(Sf)}intersectsSprite(e){return Sf.center.set(0,0,0),Sf.radius=.7071067811865476+Cf.distanceTo(e.center),Sf.applyMatrix4(e.matrixWorld),this.intersectsSphere(Sf)}intersectsSphere(e){let t=this.planes,n=e.center,r=-e.radius;for(let e=0;e<6;e++)if(t[e].distanceToPoint(n)<r)return!1;return!0}intersectsBox(e){let t=this.planes;for(let n=0;n<6;n++){let r=t[n];if(wf.x=r.normal.x>0?e.max.x:e.min.x,wf.y=r.normal.y>0?e.max.y:e.min.y,wf.z=r.normal.z>0?e.max.z:e.min.z,r.distanceToPoint(wf)<0)return!1}return!0}containsPoint(e){let t=this.planes;for(let n=0;n<6;n++)if(t[n].distanceToPoint(e)<0)return!1;return!0}clone(){return new this.constructor().copy(this)}},Ef=new W,ep=class e{constructor(){this.coordinateSystem=Ti,this._frustums=[],this._count=0}setFromArrayCamera(e){let t=e.cameras,n=this._frustums;for(let e=0;e<t.length;e++){let r=t[e];Ef.multiplyMatrices(r.projectionMatrix,r.matrixWorldInverse),n[e]===void 0&&(n[e]=new Tf),n[e].setFromProjectionMatrix(Ef,r.coordinateSystem,r.reversedDepth)}return this._count=t.length,this}getFrustum(e){return this._frustums[e]}intersectsObject(e){let t=this._frustums;for(let n=0;n<this._count;n++)if(t[n].intersectsObject(e))return!0;return!1}intersectsSprite(e){let t=this._frustums;for(let n=0;n<this._count;n++)if(t[n].intersectsSprite(e))return!0;return!1}intersectsSphere(e){let t=this._frustums;for(let n=0;n<this._count;n++)if(t[n].intersectsSphere(e))return!0;return!1}intersectsBox(e){let t=this._frustums;for(let n=0;n<this._count;n++)if(t[n].intersectsBox(e))return!0;return!1}containsPoint(e){let t=this._frustums;for(let n=0;n<this._count;n++)if(t[n].containsPoint(e))return!0;return!1}copy(e){this.coordinateSystem=e.coordinateSystem;let t=this._frustums,n=e._frustums;for(let r=0;r<e._count;r++)t[r]===void 0&&(t[r]=new Tf),t[r].copy(n[r]);return this._count=e._count,this}clone(){return new e().copy(this)}},tp=class extends cu{constructor(e){super(),this.isPointsMaterial=!0,this.type=`PointsMaterial`,this.color=new G(0xffffff),this.map=null,this.alphaMap=null,this.size=1,this.sizeAttenuation=!0,this.fog=!0,this.setValues(e)}copy(e){return super.copy(e),this.color.copy(e.color),this.map=e.map,this.alphaMap=e.alphaMap,this.size=e.size,this.sizeAttenuation=e.sizeAttenuation,this.fog=e.fog,this}},np=new W,rp=new nd,ip=new hl,ap=new H,op=class extends vs{constructor(e=new Tl,t=new tp){super(),this.isPoints=!0,this.type=`Points`,this.geometry=e,this.material=t,this.morphTargetDictionary=void 0,this.morphTargetInfluences=void 0,this.updateMorphTargets()}copy(e,t){return super.copy(e,t),this.morphTargetInfluences=e.morphTargetInfluences===void 0?void 0:e.morphTargetInfluences.slice(),this.morphTargetDictionary=e.morphTargetDictionary===void 0?void 0:Object.assign({},e.morphTargetDictionary),this.material=Array.isArray(e.material)?e.material.slice():e.material,this.geometry=e.geometry,this}intersectsFrustum(e){return e.intersectsObject(this)}raycast(e,t){let n=this.geometry,r=this.matrixWorld,i=e.params.Points.threshold,a=n.drawRange;if(n.boundingSphere===null&&n.computeBoundingSphere(),ip.copy(n.boundingSphere),ip.applyMatrix4(r),ip.radius+=i,e.ray.intersectsSphere(ip)===!1)return;np.copy(r).invert(),rp.copy(e.ray).applyMatrix4(np);let o=i/r.getMaxScaleOnAxis(),s=o*o,c=n.index,l=n.attributes.position;if(c!==null){let n=Math.max(0,a.start),i=Math.min(c.count,a.start+a.count);for(let a=n,o=i;a<o;a++){let n=c.getX(a);ap.fromBufferAttribute(l,n),sp(ap,n,s,r,e,t,this)}}else{let n=Math.max(0,a.start),i=Math.min(l.count,a.start+a.count);for(let a=n,o=i;a<o;a++)ap.fromBufferAttribute(l,a),sp(ap,a,s,r,e,t,this)}}updateMorphTargets(){let e=this.geometry.morphAttributes,t=Object.keys(e);if(t.length>0){let n=e[t[0]];if(n!==void 0){this.morphTargetInfluences=[],this.morphTargetDictionary={};for(let e=0,t=n.length;e<t;e++){let t=n[e].name||String(e);this.morphTargetInfluences.push(0),this.morphTargetDictionary[t]=e}}}}};function sp(e,t,n,r,i,a,o){let s=rp.distanceSqToPoint(e);if(s<n){let n=new H;rp.closestPointToPoint(e,n),n.applyMatrix4(r);let c=i.ray.origin.distanceTo(n);if(c<i.near||c>i.far)return;a.push({distance:c,distanceToRay:Math.sqrt(s),point:n,index:t,face:null,faceIndex:null,barycoord:null,object:o})}}var cp=class extends uo{constructor(e=[],t=301,n,r,i,a,o,s,c,l){super(e,t,n,r,i,a,o,s,c,l),this.isCubeTexture=!0,this.flipY=!1}get images(){return this.image}set images(e){this.image=e}},lp=class extends uo{constructor(e,t,n,r,i,a,o,s,c){super(e,t,n,r,i,a,o,s,c),this.isCanvasTexture=!0,this.needsUpdate=!0}},up=class extends uo{constructor(e,t,n=ln,r,i,a,o=wt,s=wt,c,l=bn,u=1){if(l!==1026&&l!==1027)throw Error(`THREE.DepthTexture: format must be either THREE.DepthFormat or THREE.DepthStencilFormat`);super({width:e,height:t,depth:u},r,i,a,o,s,l,n,c),this.isDepthTexture=!0,this.flipY=!1,this.generateMipmaps=!1,this.compareFunction=null}copy(e){return super.copy(e),this.source=new oo(Object.assign({},e.image)),this.compareFunction=e.compareFunction,this}toJSON(e){let t=super.toJSON(e);return t.compareFunction=this.compareFunction,t}},dp=class extends up{constructor(e,t=ln,n=301,r,i,a=wt,o=wt,s,c=bn){let l={width:e,height:e,depth:1},u=[l,l,l,l,l,l];super(e,e,t,n,r,i,a,o,s,c),this.image=u,this.isCubeDepthTexture=!0,this.isCubeTexture=!0}get images(){return this.image}set images(e){this.image=e}},fp=class extends uo{constructor(e=null){super(),this.sourceTexture=e,this.isExternalTexture=!0}copy(e){return super.copy(e),this.sourceTexture=e.sourceTexture,this}},pp=class e extends Tl{constructor(e=1,t=1,n=1,r=1,i=1,a=1){super(),this.type=`BoxGeometry`,this.parameters={width:e,height:t,depth:n,widthSegments:r,heightSegments:i,depthSegments:a};let o=this;r=Math.floor(r),i=Math.floor(i),a=Math.floor(a);let s=[],c=[],l=[],u=[],d=0,f=0;p(`z`,`y`,`x`,-1,-1,n,t,e,a,i,0),p(`z`,`y`,`x`,1,-1,n,t,-e,a,i,1),p(`x`,`z`,`y`,1,1,e,n,t,r,a,2),p(`x`,`z`,`y`,1,-1,e,n,-t,r,a,3),p(`x`,`y`,`z`,1,-1,e,t,n,r,i,4),p(`x`,`y`,`z`,-1,-1,e,t,-n,r,i,5),this.setIndex(s),this.setAttribute(`position`,new K(c,3)),this.setAttribute(`normal`,new K(l,3)),this.setAttribute(`uv`,new K(u,2));function p(e,t,n,r,i,a,p,m,h,g,_){let v=a/h,y=p/g,b=a/2,x=p/2,S=m/2,C=h+1,w=g+1,T=0,E=0,D=new H;for(let a=0;a<w;a++){let o=a*y-x;for(let s=0;s<C;s++)D[e]=(s*v-b)*r,D[t]=o*i,D[n]=S,c.push(D.x,D.y,D.z),D[e]=0,D[t]=0,D[n]=m>0?1:-1,l.push(D.x,D.y,D.z),u.push(s/h),u.push(1-a/g),T+=1}for(let e=0;e<g;e++)for(let t=0;t<h;t++){let n=d+t+C*e,r=d+t+C*(e+1),i=d+(t+1)+C*(e+1),a=d+(t+1)+C*e;s.push(n,r,a),s.push(r,i,a),E+=6}o.addGroup(f,E,_),f+=E,d+=T}}copy(e){return super.copy(e),this.parameters=Object.assign({},e.parameters),this}static fromJSON(t){return new e(t.width,t.height,t.depth,t.widthSegments,t.heightSegments,t.depthSegments)}},mp=class e extends Tl{constructor(e=1,t=32,n=0,r=Math.PI*2){super(),this.type=`CircleGeometry`,this.parameters={radius:e,segments:t,thetaStart:n,thetaLength:r},t=Math.max(3,t);let i=[],a=[],o=[],s=[],c=new H,l=new V;a.push(0,0,0),o.push(0,0,1),s.push(.5,.5);for(let i=0,u=3;i<=t;i++,u+=3){let d=n+i/t*r;c.x=e*Math.cos(d),c.y=e*Math.sin(d),a.push(c.x,c.y,c.z),o.push(0,0,1),l.x=(a[u]/e+1)/2,l.y=(a[u+1]/e+1)/2,s.push(l.x,l.y)}for(let e=1;e<=t;e++)i.push(e,e+1,0);this.setIndex(i),this.setAttribute(`position`,new K(a,3)),this.setAttribute(`normal`,new K(o,3)),this.setAttribute(`uv`,new K(s,2))}copy(e){return super.copy(e),this.parameters=Object.assign({},e.parameters),this}static fromJSON(t){return new e(t.radius,t.segments,t.thetaStart,t.thetaLength)}},hp=class e extends Tl{constructor(e=1,t=1,n=1,r=32,i=1,a=!1,o=0,s=Math.PI*2){super(),this.type=`CylinderGeometry`,this.parameters={radiusTop:e,radiusBottom:t,height:n,radialSegments:r,heightSegments:i,openEnded:a,thetaStart:o,thetaLength:s};let c=this;r=Math.floor(r),i=Math.floor(i);let l=[],u=[],d=[],f=[],p=0,m=[],h=n/2,g=0;(function(){let a=new H,_=new H,v=0,y=(t-e)/n;for(let c=0;c<=i;c++){let l=[],g=c/i,v=g*(t-e)+e;for(let e=0;e<=r;e++){let t=e/r,i=t*s+o,c=Math.sin(i),m=Math.cos(i);_.x=v*c,_.y=-g*n+h,_.z=v*m,u.push(_.x,_.y,_.z),a.set(c,y,m).normalize(),d.push(a.x,a.y,a.z),f.push(t,1-g),l.push(p++)}m.push(l)}for(let n=0;n<r;n++)for(let r=0;r<i;r++){let a=m[r][n],o=m[r+1][n],s=m[r+1][n+1],c=m[r][n+1];(e>0||r!==0)&&(l.push(a,o,c),v+=3),(t>0||r!==i-1)&&(l.push(o,s,c),v+=3)}c.addGroup(g,v,0),g+=v})(),a===!1&&(e>0&&_(!0),t>0&&_(!1)),this.setIndex(l),this.setAttribute(`position`,new K(u,3)),this.setAttribute(`normal`,new K(d,3)),this.setAttribute(`uv`,new K(f,2));function _(n){let i=p,a=new V,m=new H,_=0,v=n===!0?e:t,y=n===!0?1:-1;for(let e=1;e<=r;e++)u.push(0,h*y,0),d.push(0,y,0),f.push(.5,.5),p++;let b=p;for(let e=0;e<=r;e++){let t=e/r*s+o,n=Math.cos(t),i=Math.sin(t);m.x=v*i,m.y=h*y,m.z=v*n,u.push(m.x,m.y,m.z),d.push(0,y,0),a.x=n*.5+.5,a.y=i*.5*y+.5,f.push(a.x,a.y),p++}for(let e=0;e<r;e++){let t=i+e,r=b+e;n===!0?l.push(r,r+1,t):l.push(r+1,r,t),_+=3}c.addGroup(g,_,n===!0?1:2),g+=_}}copy(e){return super.copy(e),this.parameters=Object.assign({},e.parameters),this}static fromJSON(t){return new e(t.radiusTop,t.radiusBottom,t.height,t.radialSegments,t.heightSegments,t.openEnded,t.thetaStart,t.thetaLength)}},gp=class e extends hp{constructor(e=1,t=1,n=32,r=1,i=!1,a=0,o=Math.PI*2){super(0,e,t,n,r,i,a,o),this.type=`ConeGeometry`,this.parameters={radius:e,height:t,radialSegments:n,heightSegments:r,openEnded:i,thetaStart:a,thetaLength:o}}static fromJSON(t){return new e(t.radius,t.height,t.radialSegments,t.heightSegments,t.openEnded,t.thetaStart,t.thetaLength)}},_p=class e extends Tl{constructor(e=[],t=[],n=1,r=0){super(),this.type=`PolyhedronGeometry`,this.parameters={vertices:e,indices:t,radius:n,detail:r};let i=[],a=[];(function(e){let n=new H,r=new H,i=new H;for(let a=0;a<t.length;a+=3)l(t[a+0],n),l(t[a+1],r),l(t[a+2],i),o(n,r,i,e)})(r),function(e){let t=new H;for(let n=0;n<i.length;n+=3)t.x=i[n+0],t.y=i[n+1],t.z=i[n+2],t.normalize().multiplyScalar(e),i[n+0]=t.x,i[n+1]=t.y,i[n+2]=t.z}(n),function(){let e=new H;for(let t=0;t<i.length;t+=3){e.x=i[t+0],e.y=i[t+1],e.z=i[t+2];let n=f(e)/2/Math.PI+.5,r=p(e)/Math.PI+.5;a.push(n,1-r)}u(),s()}(),this.setAttribute(`position`,new K(i,3)),this.setAttribute(`normal`,new K(i.slice(),3)),this.setAttribute(`uv`,new K(a,2)),r===0?this.computeVertexNormals():this.normalizeNormals();function o(e,t,n,r){let i=r+1,a=[];for(let r=0;r<=i;r++){a[r]=[];let o=e.clone().lerp(n,r/i),s=t.clone().lerp(n,r/i),c=i-r;for(let e=0;e<=c;e++)e===0&&r===i?a[r][e]=o:a[r][e]=o.clone().lerp(s,e/c)}for(let e=0;e<i;e++)for(let t=0;t<2*(i-e)-1;t++){let n=Math.floor(t/2);t%2==0?(c(a[e][n+1]),c(a[e+1][n]),c(a[e][n])):(c(a[e][n+1]),c(a[e+1][n+1]),c(a[e+1][n]))}}function s(){for(let e=0;e<a.length;e+=6){let t=a[e+0],n=a[e+2],r=a[e+4];Math.max(t,n,r)>.9&&Math.min(t,n,r)<.1&&(t<.2&&(a[e+0]+=1),n<.2&&(a[e+2]+=1),r<.2&&(a[e+4]+=1))}}function c(e){i.push(e.x,e.y,e.z)}function l(t,n){let r=t*3;n.x=e[r+0],n.y=e[r+1],n.z=e[r+2]}function u(){let e=new H,t=new H,n=new H,r=new H,o=new V,s=new V,c=new V;for(let l=0,u=0;l<i.length;l+=9,u+=6){e.set(i[l+0],i[l+1],i[l+2]),t.set(i[l+3],i[l+4],i[l+5]),n.set(i[l+6],i[l+7],i[l+8]),o.set(a[u+0],a[u+1]),s.set(a[u+2],a[u+3]),c.set(a[u+4],a[u+5]),r.copy(e).add(t).add(n).divideScalar(3);let p=f(r);d(o,u+0,e,p),d(s,u+2,t,p),d(c,u+4,n,p)}}function d(e,t,n,r){r<0&&e.x===1&&(a[t]=e.x-1),n.x===0&&n.z===0&&(a[t]=r/2/Math.PI+.5)}function f(e){return Math.atan2(e.z,-e.x)}function p(e){return Math.atan2(-e.y,Math.sqrt(e.x*e.x+e.z*e.z))}}copy(e){return super.copy(e),this.parameters=Object.assign({},e.parameters),this}static fromJSON(t){return new e(t.vertices,t.indices,t.radius,t.detail)}},vp=class{constructor(){this.type=`Curve`,this.arcLengthDivisions=200,this.needsUpdate=!1,this.cacheArcLengths=null}getPoint(){z(`Curve: .getPoint() not implemented.`)}getPointAt(e,t){let n=this.getUtoTmapping(e);return this.getPoint(n,t)}getPoints(e=5){let t=[];for(let n=0;n<=e;n++)t.push(this.getPoint(n/e));return t}getSpacedPoints(e=5){let t=[];for(let n=0;n<=e;n++)t.push(this.getPointAt(n/e));return t}getLength(){let e=this.getLengths();return e[e.length-1]}getLengths(e=this.arcLengthDivisions){if(this.cacheArcLengths&&this.cacheArcLengths.length===e+1&&!this.needsUpdate)return this.cacheArcLengths;this.needsUpdate=!1;let t=[],n,r=this.getPoint(0),i=0;t.push(0);for(let a=1;a<=e;a++)n=this.getPoint(a/e),i+=n.distanceTo(r),t.push(i),r=n;return this.cacheArcLengths=t,t}updateArcLengths(){this.needsUpdate=!0,this.getLengths()}getUtoTmapping(e,t=null){let n=this.getLengths(),r=0,i=n.length,a;a=t||e*n[i-1];let o=0,s=i-1,c;for(;o<=s;)if(r=Math.floor(o+(s-o)/2),(c=n[r]-a)<0)o=r+1;else if(c>0)s=r-1;else{s=r;break}if(r=s,n[r]===a)return r/(i-1);let l=n[r],u=n[r+1]-l,d=(a-l)/u;return(r+d)/(i-1)}getTangent(e,t){let n=1e-4,r=e-n,i=e+n;r<0&&(r=0),i>1&&(i=1);let a=this.getPoint(r),o=this.getPoint(i),s=t||(a.isVector2?new V:new H);return s.copy(o).sub(a).normalize(),s}getTangentAt(e,t){let n=this.getUtoTmapping(e);return this.getTangent(n,t)}computeFrenetFrames(e,t=!1){let n=new H,r=[],i=[],a=[],o=new H,s=new W;for(let t=0;t<=e;t++){let n=t/e;r[t]=this.getTangentAt(n,new H)}i[0]=new H,a[0]=new H;let c=Number.MAX_VALUE,l=Math.abs(r[0].x),u=Math.abs(r[0].y),d=Math.abs(r[0].z);l<=c&&(c=l,n.set(1,0,0)),u<=c&&(c=u,n.set(0,1,0)),d<=c&&n.set(0,0,1),o.crossVectors(r[0],n).normalize(),i[0].crossVectors(r[0],o),a[0].crossVectors(r[0],i[0]);for(let t=1;t<=e;t++){if(i[t]=i[t-1].clone(),a[t]=a[t-1].clone(),o.crossVectors(r[t-1],r[t]),o.length()>2**-52){o.normalize();let e=Math.acos(ma(r[t-1].dot(r[t]),-1,1));i[t].applyMatrix4(s.makeRotationAxis(o,e))}a[t].crossVectors(r[t],i[t])}if(t===!0){let t=Math.acos(ma(i[0].dot(i[e]),-1,1));t/=e,r[0].dot(o.crossVectors(i[0],i[e]))>0&&(t=-t);for(let n=1;n<=e;n++)i[n].applyMatrix4(s.makeRotationAxis(r[n],t*n)),a[n].crossVectors(r[n],i[n])}return{tangents:r,normals:i,binormals:a}}clone(){return new this.constructor().copy(this)}copy(e){return this.arcLengthDivisions=e.arcLengthDivisions,this.cacheArcLengths=null,this}toJSON(){let e={metadata:{version:4.7,type:`Curve`,generator:`Curve.toJSON`}};return e.arcLengthDivisions=this.arcLengthDivisions,e.type=this.type,e}fromJSON(e){return this.arcLengthDivisions=e.arcLengthDivisions,this.cacheArcLengths=null,this}},yp=class extends vp{constructor(e=0,t=0,n=1,r=1,i=0,a=Math.PI*2,o=!1,s=0){super(),this.isEllipseCurve=!0,this.type=`EllipseCurve`,this.aX=e,this.aY=t,this.xRadius=n,this.yRadius=r,this.aStartAngle=i,this.aEndAngle=a,this.aClockwise=o,this.aRotation=s}getPoint(e,t=new V){let n=t,r=Math.PI*2,i=this.aEndAngle-this.aStartAngle,a=Math.abs(i)<2**-52;for(;i<0;)i+=r;for(;i>r;)i-=r;i<2**-52&&(i=a?0:r),this.aClockwise===!0&&!a&&(i===r?i=-r:i-=r);let o=this.aStartAngle+e*i,s=this.aX+this.xRadius*Math.cos(o),c=this.aY+this.yRadius*Math.sin(o);if(this.aRotation!==0){let e=Math.cos(this.aRotation),t=Math.sin(this.aRotation),n=s-this.aX,r=c-this.aY;s=n*e-r*t+this.aX,c=n*t+r*e+this.aY}return n.set(s,c)}copy(e){return super.copy(e),this.aX=e.aX,this.aY=e.aY,this.xRadius=e.xRadius,this.yRadius=e.yRadius,this.aStartAngle=e.aStartAngle,this.aEndAngle=e.aEndAngle,this.aClockwise=e.aClockwise,this.aRotation=e.aRotation,this}toJSON(){let e=super.toJSON();return e.aX=this.aX,e.aY=this.aY,e.xRadius=this.xRadius,e.yRadius=this.yRadius,e.aStartAngle=this.aStartAngle,e.aEndAngle=this.aEndAngle,e.aClockwise=this.aClockwise,e.aRotation=this.aRotation,e}fromJSON(e){return super.fromJSON(e),this.aX=e.aX,this.aY=e.aY,this.xRadius=e.xRadius,this.yRadius=e.yRadius,this.aStartAngle=e.aStartAngle,this.aEndAngle=e.aEndAngle,this.aClockwise=e.aClockwise,this.aRotation=e.aRotation,this}},bp=class extends yp{constructor(e,t,n,r,i,a){super(e,t,n,n,r,i,a),this.isArcCurve=!0,this.type=`ArcCurve`}};function xp(){let e=0,t=0,n=0,r=0;function i(i,a,o,s){e=i,t=o,n=-3*i+3*a-2*o-s,r=2*i-2*a+o+s}return{initCatmullRom:function(e,t,n,r,a){i(t,n,a*(n-e),a*(r-t))},initNonuniformCatmullRom:function(e,t,n,r,a,o,s){let c=(t-e)/a-(n-e)/(a+o)+(n-t)/o,l=(n-t)/o-(r-t)/(o+s)+(r-n)/s;c*=o,l*=o,i(t,n,c,l)},calc:function(i){let a=i*i,o=a*i;return e+t*i+n*a+r*o}}}var Sp=new H,Cp=new H,wp=new xp,Tp=new xp,Ep=new xp,em=class extends vp{constructor(e=[],t=!1,n=`centripetal`,r=.5){super(),this.isCatmullRomCurve3=!0,this.type=`CatmullRomCurve3`,this.points=e,this.closed=t,this.curveType=n,this.tension=r}getPoint(e,t=new H){let n=t,r=this.points,i=r.length,a=(i-+!this.closed)*e,o=Math.floor(a),s=a-o,c,l;this.closed?o+=o>0?0:(Math.floor(Math.abs(o)/i)+1)*i:s===0&&o===i-1&&(o=i-2,s=1),this.closed||o>0?c=r[(o-1)%i]:(Cp.subVectors(r[0],r[1]).add(r[0]),c=Cp);let u=r[o%i],d=r[(o+1)%i];if(this.closed||o+2<i?l=r[(o+2)%i]:(Sp.subVectors(r[i-1],r[i-2]).add(r[i-1]),l=Sp),this.curveType===`centripetal`||this.curveType===`chordal`){let e=this.curveType===`chordal`?.5:.25,t=c.distanceToSquared(u)**+e,n=u.distanceToSquared(d)**+e,r=d.distanceToSquared(l)**+e;n<1e-4&&(n=1),t<1e-4&&(t=n),r<1e-4&&(r=n),wp.initNonuniformCatmullRom(c.x,u.x,d.x,l.x,t,n,r),Tp.initNonuniformCatmullRom(c.y,u.y,d.y,l.y,t,n,r),Ep.initNonuniformCatmullRom(c.z,u.z,d.z,l.z,t,n,r)}else this.curveType===`catmullrom`&&(wp.initCatmullRom(c.x,u.x,d.x,l.x,this.tension),Tp.initCatmullRom(c.y,u.y,d.y,l.y,this.tension),Ep.initCatmullRom(c.z,u.z,d.z,l.z,this.tension));return n.set(wp.calc(s),Tp.calc(s),Ep.calc(s)),n}copy(e){super.copy(e),this.points=[];for(let t=0,n=e.points.length;t<n;t++){let n=e.points[t];this.points.push(n.clone())}return this.closed=e.closed,this.curveType=e.curveType,this.tension=e.tension,this}toJSON(){let e=super.toJSON();e.points=[];for(let t=0,n=this.points.length;t<n;t++){let n=this.points[t];e.points.push(n.toArray())}return e.closed=this.closed,e.curveType=this.curveType,e.tension=this.tension,e}fromJSON(e){super.fromJSON(e),this.points=[];for(let t=0,n=e.points.length;t<n;t++){let n=e.points[t];this.points.push(new H().fromArray(n))}return this.closed=e.closed,this.curveType=e.curveType,this.tension=e.tension,this}};function tm(e,t,n,r,i){let a=(r-t)*.5,o=(i-n)*.5,s=e*e,c=e*s;return(2*n-2*r+a+o)*c+(-3*n+3*r-2*a-o)*s+a*e+n}function nm(e,t,n,r){return function(e,t){let n=1-e;return n*n*t}(e,t)+function(e,t){return 2*(1-e)*e*t}(e,n)+function(e,t){return e*e*t}(e,r)}function rm(e,t,n,r,i){return function(e,t){let n=1-e;return n*n*n*t}(e,t)+function(e,t){let n=1-e;return 3*n*n*e*t}(e,n)+function(e,t){return 3*(1-e)*e*e*t}(e,r)+function(e,t){return e*e*e*t}(e,i)}var im=class extends vp{constructor(e=new V,t=new V,n=new V,r=new V){super(),this.isCubicBezierCurve=!0,this.type=`CubicBezierCurve`,this.v0=e,this.v1=t,this.v2=n,this.v3=r}getPoint(e,t=new V){let n=t,r=this.v0,i=this.v1,a=this.v2,o=this.v3;return n.set(rm(e,r.x,i.x,a.x,o.x),rm(e,r.y,i.y,a.y,o.y)),n}copy(e){return super.copy(e),this.v0.copy(e.v0),this.v1.copy(e.v1),this.v2.copy(e.v2),this.v3.copy(e.v3),this}toJSON(){let e=super.toJSON();return e.v0=this.v0.toArray(),e.v1=this.v1.toArray(),e.v2=this.v2.toArray(),e.v3=this.v3.toArray(),e}fromJSON(e){return super.fromJSON(e),this.v0.fromArray(e.v0),this.v1.fromArray(e.v1),this.v2.fromArray(e.v2),this.v3.fromArray(e.v3),this}},am=class extends vp{constructor(e=new H,t=new H,n=new H,r=new H){super(),this.isCubicBezierCurve3=!0,this.type=`CubicBezierCurve3`,this.v0=e,this.v1=t,this.v2=n,this.v3=r}getPoint(e,t=new H){let n=t,r=this.v0,i=this.v1,a=this.v2,o=this.v3;return n.set(rm(e,r.x,i.x,a.x,o.x),rm(e,r.y,i.y,a.y,o.y),rm(e,r.z,i.z,a.z,o.z)),n}copy(e){return super.copy(e),this.v0.copy(e.v0),this.v1.copy(e.v1),this.v2.copy(e.v2),this.v3.copy(e.v3),this}toJSON(){let e=super.toJSON();return e.v0=this.v0.toArray(),e.v1=this.v1.toArray(),e.v2=this.v2.toArray(),e.v3=this.v3.toArray(),e}fromJSON(e){return super.fromJSON(e),this.v0.fromArray(e.v0),this.v1.fromArray(e.v1),this.v2.fromArray(e.v2),this.v3.fromArray(e.v3),this}},om=class extends vp{constructor(e=new V,t=new V){super(),this.isLineCurve=!0,this.type=`LineCurve`,this.v1=e,this.v2=t}getPoint(e,t=new V){let n=t;return e===1?n.copy(this.v2):(n.copy(this.v2).sub(this.v1),n.multiplyScalar(e).add(this.v1)),n}getPointAt(e,t){return this.getPoint(e,t)}getTangent(e,t=new V){return t.subVectors(this.v2,this.v1).normalize()}getTangentAt(e,t){return this.getTangent(e,t)}copy(e){return super.copy(e),this.v1.copy(e.v1),this.v2.copy(e.v2),this}toJSON(){let e=super.toJSON();return e.v1=this.v1.toArray(),e.v2=this.v2.toArray(),e}fromJSON(e){return super.fromJSON(e),this.v1.fromArray(e.v1),this.v2.fromArray(e.v2),this}},sm=class extends vp{constructor(e=new H,t=new H){super(),this.isLineCurve3=!0,this.type=`LineCurve3`,this.v1=e,this.v2=t}getPoint(e,t=new H){let n=t;return e===1?n.copy(this.v2):(n.copy(this.v2).sub(this.v1),n.multiplyScalar(e).add(this.v1)),n}getPointAt(e,t){return this.getPoint(e,t)}getTangent(e,t=new H){return t.subVectors(this.v2,this.v1).normalize()}getTangentAt(e,t){return this.getTangent(e,t)}copy(e){return super.copy(e),this.v1.copy(e.v1),this.v2.copy(e.v2),this}toJSON(){let e=super.toJSON();return e.v1=this.v1.toArray(),e.v2=this.v2.toArray(),e}fromJSON(e){return super.fromJSON(e),this.v1.fromArray(e.v1),this.v2.fromArray(e.v2),this}},cm=class extends vp{constructor(e=new V,t=new V,n=new V){super(),this.isQuadraticBezierCurve=!0,this.type=`QuadraticBezierCurve`,this.v0=e,this.v1=t,this.v2=n}getPoint(e,t=new V){let n=t,r=this.v0,i=this.v1,a=this.v2;return n.set(nm(e,r.x,i.x,a.x),nm(e,r.y,i.y,a.y)),n}copy(e){return super.copy(e),this.v0.copy(e.v0),this.v1.copy(e.v1),this.v2.copy(e.v2),this}toJSON(){let e=super.toJSON();return e.v0=this.v0.toArray(),e.v1=this.v1.toArray(),e.v2=this.v2.toArray(),e}fromJSON(e){return super.fromJSON(e),this.v0.fromArray(e.v0),this.v1.fromArray(e.v1),this.v2.fromArray(e.v2),this}},lm=class extends vp{constructor(e=new H,t=new H,n=new H){super(),this.isQuadraticBezierCurve3=!0,this.type=`QuadraticBezierCurve3`,this.v0=e,this.v1=t,this.v2=n}getPoint(e,t=new H){let n=t,r=this.v0,i=this.v1,a=this.v2;return n.set(nm(e,r.x,i.x,a.x),nm(e,r.y,i.y,a.y),nm(e,r.z,i.z,a.z)),n}copy(e){return super.copy(e),this.v0.copy(e.v0),this.v1.copy(e.v1),this.v2.copy(e.v2),this}toJSON(){let e=super.toJSON();return e.v0=this.v0.toArray(),e.v1=this.v1.toArray(),e.v2=this.v2.toArray(),e}fromJSON(e){return super.fromJSON(e),this.v0.fromArray(e.v0),this.v1.fromArray(e.v1),this.v2.fromArray(e.v2),this}},um=class extends vp{constructor(e=[]){super(),this.isSplineCurve=!0,this.type=`SplineCurve`,this.points=e}getPoint(e,t=new V){let n=t,r=this.points,i=(r.length-1)*e,a=Math.floor(i),o=i-a,s=r[a===0?a:a-1],c=r[a],l=r[a>r.length-2?r.length-1:a+1],u=r[a>r.length-3?r.length-1:a+2];return n.set(tm(o,s.x,c.x,l.x,u.x),tm(o,s.y,c.y,l.y,u.y)),n}copy(e){super.copy(e),this.points=[];for(let t=0,n=e.points.length;t<n;t++){let n=e.points[t];this.points.push(n.clone())}return this}toJSON(){let e=super.toJSON();e.points=[];for(let t=0,n=this.points.length;t<n;t++){let n=this.points[t];e.points.push(n.toArray())}return e}fromJSON(e){super.fromJSON(e),this.points=[];for(let t=0,n=e.points.length;t<n;t++){let n=e.points[t];this.points.push(new V().fromArray(n))}return this}},dm=Object.freeze({__proto__:null,ArcCurve:bp,CatmullRomCurve3:em,CubicBezierCurve:im,CubicBezierCurve3:am,EllipseCurve:yp,LineCurve:om,LineCurve3:sm,QuadraticBezierCurve:cm,QuadraticBezierCurve3:lm,SplineCurve:um}),fm=class extends vp{constructor(){super(),this.type=`CurvePath`,this.curves=[],this.autoClose=!1,this.cacheLengths=null}add(e){this.curves.push(e)}closePath(){let e=this.curves[0].getPoint(0),t=this.curves[this.curves.length-1].getPoint(1);if(!e.equals(t)){let n=e.isVector2===!0?`LineCurve`:`LineCurve3`;this.curves.push(new dm[n](t,e))}return this}getPoint(e,t){let n=e*this.getLength(),r=this.getCurveLengths(),i=0;for(;i<r.length;){if(r[i]>=n){let e=r[i]-n,a=this.curves[i],o=a.getLength(),s=o===0?0:1-e/o;return a.getPointAt(s,t)}i++}return null}getLength(){let e=this.getCurveLengths();return e[e.length-1]}updateArcLengths(){this.needsUpdate=!0,this.cacheLengths=null,this.getCurveLengths()}getCurveLengths(){if(this.cacheLengths&&this.cacheLengths.length===this.curves.length)return this.cacheLengths;let e=[],t=0;for(let n=0,r=this.curves.length;n<r;n++)t+=this.curves[n].getLength(),e.push(t);return this.cacheLengths=e,e}getSpacedPoints(e=40){let t=[];for(let n=0;n<=e;n++)t.push(this.getPoint(n/e));return this.autoClose&&t.push(t[0]),t}getPoints(e=12){let t=[],n;for(let r=0,i=this.curves;r<i.length;r++){let a=i[r],o=a.isEllipseCurve?e*2:a.isLineCurve||a.isLineCurve3?1:a.isSplineCurve?e*a.points.length:e,s=a.getPoints(o);for(let e=0;e<s.length;e++){let r=s[e];n&&n.equals(r)||(t.push(r),n=r)}}return this.autoClose&&t.length>1&&!t[t.length-1].equals(t[0])&&t.push(t[0]),t}copy(e){super.copy(e),this.curves=[];for(let t=0,n=e.curves.length;t<n;t++){let n=e.curves[t];this.curves.push(n.clone())}return this.autoClose=e.autoClose,this.cacheLengths=null,this}toJSON(){let e=super.toJSON();e.autoClose=this.autoClose,e.curves=[];for(let t=0,n=this.curves.length;t<n;t++){let n=this.curves[t];e.curves.push(n.toJSON())}return e}fromJSON(e){super.fromJSON(e),this.autoClose=e.autoClose,this.curves=[];for(let t=0,n=e.curves.length;t<n;t++){let n=e.curves[t];this.curves.push(new dm[n.type]().fromJSON(n))}return this.cacheLengths=null,this}},pm=class extends fm{constructor(e){super(),this.type=`Path`,this.currentPoint=new V,e&&this.setFromPoints(e)}setFromPoints(e){this.moveTo(e[0].x,e[0].y);for(let t=1,n=e.length;t<n;t++)this.lineTo(e[t].x,e[t].y);return this}moveTo(e,t){return this.currentPoint.set(e,t),this}lineTo(e,t){let n=new om(this.currentPoint.clone(),new V(e,t));return this.curves.push(n),this.currentPoint.set(e,t),this}quadraticCurveTo(e,t,n,r){let i=new cm(this.currentPoint.clone(),new V(e,t),new V(n,r));return this.curves.push(i),this.currentPoint.set(n,r),this}bezierCurveTo(e,t,n,r,i,a){let o=new im(this.currentPoint.clone(),new V(e,t),new V(n,r),new V(i,a));return this.curves.push(o),this.currentPoint.set(i,a),this}splineThru(e){let t=new um([this.currentPoint.clone()].concat(e));return this.curves.push(t),this.currentPoint.copy(e[e.length-1]),this}arc(e,t,n,r,i,a){let o=this.currentPoint.x,s=this.currentPoint.y;return this.absarc(e+o,t+s,n,r,i,a),this}absarc(e,t,n,r,i,a){return this.absellipse(e,t,n,n,r,i,a),this}ellipse(e,t,n,r,i,a,o,s){let c=this.currentPoint.x,l=this.currentPoint.y;return this.absellipse(e+c,t+l,n,r,i,a,o,s),this}absellipse(e,t,n,r,i,a,o,s){let c=new yp(e,t,n,r,i,a,o,s);if(this.curves.length>0){let e=c.getPoint(0);e.equals(this.currentPoint)||this.lineTo(e.x,e.y)}this.curves.push(c);let l=c.getPoint(1);return this.currentPoint.copy(l),this}copy(e){return super.copy(e),this.currentPoint.copy(e.currentPoint),this}toJSON(){let e=super.toJSON();return e.currentPoint=this.currentPoint.toArray(),e}fromJSON(e){return super.fromJSON(e),this.currentPoint.fromArray(e.currentPoint),this}},mm=class extends pm{constructor(e){super(e),this.uuid=pa(),this.type=`Shape`,this.holes=[]}getPointsHoles(e){let t=[];for(let n=0,r=this.holes.length;n<r;n++)t[n]=this.holes[n].getPoints(e);return t}extractPoints(e){return{shape:this.getPoints(e),holes:this.getPointsHoles(e)}}copy(e){super.copy(e),this.holes=[];for(let t=0,n=e.holes.length;t<n;t++){let n=e.holes[t];this.holes.push(n.clone())}return this}toJSON(){let e=super.toJSON();e.uuid=this.uuid,e.holes=[];for(let t=0,n=this.holes.length;t<n;t++){let n=this.holes[t];e.holes.push(n.toJSON())}return e}fromJSON(e){super.fromJSON(e),this.uuid=e.uuid,this.holes=[];for(let t=0,n=e.holes.length;t<n;t++){let n=e.holes[t];this.holes.push(new pm().fromJSON(n))}return this}};function hm(e,t,n=2){let r=t&&t.length,i=r?t[0]*n:e.length,a=gm(e,0,i,n,!0),o=[],s,c,l;if(!a||a.next===a.prev)return o;if(r&&(a=Cm(e,t,a,n)),e.length>80*n){s=e[0],c=e[1];let t=s,r=c;for(let a=n;a<i;a+=n){let n=e[a],i=e[a+1];n<s&&(s=n),i<c&&(c=i),n>t&&(t=n),i>r&&(r=i)}l=Math.max(t-s,r-c),l=l===0?0:32767/l}return vm(a,o,n,s,c,l,0),o}function gm(e,t,n,r,i){let a;if(i===bh(e,t,n,r)>0)for(let i=t;i<n;i+=r)a=_h(i/r|0,e[i],e[i+1],a);else for(let i=n-r;i>=t;i-=r)a=_h(i/r|0,e[i],e[i+1],a);return a&&lh(a,a.next)&&(vh(a),a=a.next),a}function _m(e,t){if(!e)return e;t||=e;let n=e,r;do if(r=!1,!n.steiner&&(lh(n,n.next)||ch(n.prev,n,n.next)===0)){if(vh(n),(n=t=n.prev)===n.next)break;r=!0}else n=n.next;while(r||n!==t);return t}function vm(e,t,n,r,i,a,o){if(!e)return;!o&&a&&th(e,r,i,a);let s=e;for(;e.prev!==e.next;){let c=e.prev,l=e.next;if(a?bm(e,r,i,a):ym(e))t.push(c.i,e.i,l.i),vh(e),e=l.next,s=l.next;else if((e=l)===s){o?o===1?(e=xm(_m(e),t),vm(e,t,n,r,i,a,2)):o===2&&Sm(e,t,n,r,i,a):vm(_m(e),t,n,r,i,a,1);break}}}function ym(e){let t=e.prev,n=e,r=e.next;if(ch(t,n,r)>=0)return!1;let i=t.x,a=n.x,o=r.x,s=t.y,c=n.y,l=r.y,u=Math.min(i,a,o),d=Math.min(s,c,l),f=Math.max(i,a,o),p=Math.max(s,c,l),m=r.next;for(;m!==t;){if(m.x>=u&&m.x<=f&&m.y>=d&&m.y<=p&&oh(i,s,a,c,o,l,m.x,m.y)&&ch(m.prev,m,m.next)>=0)return!1;m=m.next}return!0}function bm(e,t,n,r){let i=e.prev,a=e,o=e.next;if(ch(i,a,o)>=0)return!1;let s=i.x,c=a.x,l=o.x,u=i.y,d=a.y,f=o.y,p=Math.min(s,c,l),m=Math.min(u,d,f),h=Math.max(s,c,l),g=Math.max(u,d,f),_=rh(p,m,t,n,r),v=rh(h,g,t,n,r),y=e.prevZ,b=e.nextZ;for(;y&&y.z>=_&&b&&b.z<=v;){if(y.x>=p&&y.x<=h&&y.y>=m&&y.y<=g&&y!==i&&y!==o&&oh(s,u,c,d,l,f,y.x,y.y)&&ch(y.prev,y,y.next)>=0||(y=y.prevZ,b.x>=p&&b.x<=h&&b.y>=m&&b.y<=g&&b!==i&&b!==o&&oh(s,u,c,d,l,f,b.x,b.y)&&ch(b.prev,b,b.next)>=0))return!1;b=b.nextZ}for(;y&&y.z>=_;){if(y.x>=p&&y.x<=h&&y.y>=m&&y.y<=g&&y!==i&&y!==o&&oh(s,u,c,d,l,f,y.x,y.y)&&ch(y.prev,y,y.next)>=0)return!1;y=y.prevZ}for(;b&&b.z<=v;){if(b.x>=p&&b.x<=h&&b.y>=m&&b.y<=g&&b!==i&&b!==o&&oh(s,u,c,d,l,f,b.x,b.y)&&ch(b.prev,b,b.next)>=0)return!1;b=b.nextZ}return!0}function xm(e,t){let n=e;do{let r=n.prev,i=n.next.next;!lh(r,i)&&uh(r,n,n.next,i)&&mh(r,i)&&mh(i,r)&&(t.push(r.i,n.i,i.i),vh(n),vh(n.next),n=e=i),n=n.next}while(n!==e);return _m(n)}function Sm(e,t,n,r,i,a){let o=e;do{let e=o.next.next;for(;e!==o.prev;){if(o.i!==e.i&&sh(o,e)){let s=gh(o,e);o=_m(o,o.next),s=_m(s,s.next),vm(o,t,n,r,i,a,0),vm(s,t,n,r,i,a,0);return}e=e.next}o=o.next}while(o!==e)}function Cm(e,t,n,r){let i=[];for(let n=0,a=t.length;n<a;n++){let o=gm(e,t[n]*r,n<a-1?t[n+1]*r:e.length,r,!1);o===o.next&&(o.steiner=!0),i.push(ih(o))}i.sort(wm);for(let e=0;e<i.length;e++)n=Tm(i[e],n);return n}function wm(e,t){let n=e.x-t.x;return n===0&&(n=e.y-t.y)===0&&(n=(e.next.y-e.y)/(e.next.x-e.x)-(t.next.y-t.y)/(t.next.x-t.x)),n}function Tm(e,t){let n=Em(e,t);if(!n)return t;let r=gh(n,e);return _m(r,r.next),_m(n,n.next)}function Em(e,t){let n=t,r=e.x,i=e.y,a=-1/0,o;if(lh(e,n))return n;do{if(lh(e,n.next))return n.next;if(i<=n.y&&i>=n.next.y&&n.next.y!==n.y){let e=n.x+(i-n.y)*(n.next.x-n.x)/(n.next.y-n.y);if(e<=r&&e>a&&(a=e,o=n.x<n.next.x?n:n.next,e===r))return o}n=n.next}while(n!==t);if(!o)return null;let s=o,c=o.x,l=o.y,u=1/0;n=o;do{if(r>=n.x&&n.x>=c&&r!==n.x&&ah(i<l?r:a,i,c,l,i<l?a:r,i,n.x,n.y)){let t=Math.abs(i-n.y)/(r-n.x);mh(n,e)&&(t<u||t===u&&(n.x>o.x||n.x===o.x&&eh(o,n)))&&(o=n,u=t)}n=n.next}while(n!==s);return o}function eh(e,t){return ch(e.prev,e,t.prev)<0&&ch(t.next,e,e.next)<0}function th(e,t,n,r){let i=e;do i.z===0&&(i.z=rh(i.x,i.y,t,n,r)),i.prevZ=i.prev,i.nextZ=i.next,i=i.next;while(i!==e);i.prevZ.nextZ=null,i.prevZ=null,nh(i)}function nh(e){let t,n=1;do{let r=e,i;e=null;let a=null;for(t=0;r;){t++;let o=r,s=0;for(let e=0;e<n&&(s++,o=o.nextZ);e++);let c=n;for(;s>0||c>0&&o;)s!==0&&(c===0||!o||r.z<=o.z)?(i=r,r=r.nextZ,s--):(i=o,o=o.nextZ,c--),a?a.nextZ=i:e=i,i.prevZ=a,a=i;r=o}a.nextZ=null,n*=2}while(t>1);return e}function rh(e,t,n,r,i){return e=(e-n)*i|0,t=(t-r)*i|0,e=(e|e<<8)&0xff00ff,e=(e|e<<4)&0xf0f0f0f,e=(e|e<<2)&858993459,e=(e|e<<1)&0x55555555,t=(t|t<<8)&0xff00ff,t=(t|t<<4)&0xf0f0f0f,t=(t|t<<2)&858993459,t=(t|t<<1)&0x55555555,e|t<<1}function ih(e){let t=e,n=e;do(t.x<n.x||t.x===n.x&&t.y<n.y)&&(n=t),t=t.next;while(t!==e);return n}function ah(e,t,n,r,i,a,o,s){return(i-o)*(t-s)>=(e-o)*(a-s)&&(e-o)*(r-s)>=(n-o)*(t-s)&&(n-o)*(a-s)>=(i-o)*(r-s)}function oh(e,t,n,r,i,a,o,s){return(e!==o||t!==s)&&ah(e,t,n,r,i,a,o,s)}function sh(e,t){return e.next.i!==t.i&&e.prev.i!==t.i&&!ph(e,t)&&(mh(e,t)&&mh(t,e)&&hh(e,t)&&(ch(e.prev,e,t.prev)||ch(e,t.prev,t))||lh(e,t)&&ch(e.prev,e,e.next)>0&&ch(t.prev,t,t.next)>0)}function ch(e,t,n){return(t.y-e.y)*(n.x-t.x)-(t.x-e.x)*(n.y-t.y)}function lh(e,t){return e.x===t.x&&e.y===t.y}function uh(e,t,n,r){let i=fh(ch(e,t,n)),a=fh(ch(e,t,r)),o=fh(ch(n,r,e)),s=fh(ch(n,r,t));return!!(i!==a&&o!==s||i===0&&dh(e,n,t)||a===0&&dh(e,r,t)||o===0&&dh(n,e,r)||s===0&&dh(n,t,r))}function dh(e,t,n){return t.x<=Math.max(e.x,n.x)&&t.x>=Math.min(e.x,n.x)&&t.y<=Math.max(e.y,n.y)&&t.y>=Math.min(e.y,n.y)}function fh(e){return e>0?1:e<0?-1:0}function ph(e,t){let n=e;do{if(n.i!==e.i&&n.next.i!==e.i&&n.i!==t.i&&n.next.i!==t.i&&uh(n,n.next,e,t))return!0;n=n.next}while(n!==e);return!1}function mh(e,t){return ch(e.prev,e,e.next)<0?ch(e,t,e.next)>=0&&ch(e,e.prev,t)>=0:ch(e,t,e.prev)<0||ch(e,e.next,t)<0}function hh(e,t){let n=e,r=!1,i=(e.x+t.x)/2,a=(e.y+t.y)/2;do n.y>a!=n.next.y>a&&n.next.y!==n.y&&i<(n.next.x-n.x)*(a-n.y)/(n.next.y-n.y)+n.x&&(r=!r),n=n.next;while(n!==e);return r}function gh(e,t){let n=yh(e.i,e.x,e.y),r=yh(t.i,t.x,t.y),i=e.next,a=t.prev;return e.next=t,t.prev=e,n.next=i,i.prev=n,r.next=n,n.prev=r,a.next=r,r.prev=a,r}function _h(e,t,n,r){let i=yh(e,t,n);return r?(i.next=r.next,i.prev=r,r.next.prev=i,r.next=i):(i.prev=i,i.next=i),i}function vh(e){e.next.prev=e.prev,e.prev.next=e.next,e.prevZ&&(e.prevZ.nextZ=e.nextZ),e.nextZ&&(e.nextZ.prevZ=e.prevZ)}function yh(e,t,n){return{i:e,x:t,y:n,prev:null,next:null,z:0,prevZ:null,nextZ:null,steiner:!1}}function bh(e,t,n,r){let i=0;for(let a=t,o=n-r;a<n;a+=r)i+=(e[o]-e[a])*(e[a+1]+e[o+1]),o=a;return i}var xh=class{static triangulate(e,t,n=2){return hm(e,t,n)}},Sh=class e{static area(e){let t=e.length,n=0;for(let r=t-1,i=0;i<t;r=i++)n+=e[r].x*e[i].y-e[i].x*e[r].y;return n*.5}static isClockWise(t){return e.area(t)<0}static triangulateShape(e,t){let n=[],r=[],i=[];Ch(e),wh(n,e);let a=e.length;t.forEach(Ch);for(let e=0;e<t.length;e++)r.push(a),a+=t[e].length,wh(n,t[e]);let o=xh.triangulate(n,r);for(let e=0;e<o.length;e+=3)i.push(o.slice(e,e+3));return i}};function Ch(e){let t=e.length;t>2&&e[t-1].equals(e[0])&&e.pop()}function wh(e,t){for(let n=0;n<t.length;n++)e.push(t[n].x),e.push(t[n].y)}var Th=class e extends _p{constructor(e=1,t=0){let n=(1+Math.sqrt(5))/2,r=[-1,n,0,1,n,0,-1,-n,0,1,-n,0,0,-1,n,0,1,n,0,-1,-n,0,1,-n,n,0,-1,n,0,1,-n,0,-1,-n,0,1];super(r,[0,11,5,0,5,1,0,1,7,0,7,10,0,10,11,1,5,9,5,11,4,11,10,2,10,7,6,7,1,8,3,9,4,3,4,2,3,2,6,3,6,8,3,8,9,4,9,5,2,4,11,6,2,10,8,6,7,9,8,1],e,t),this.type=`IcosahedronGeometry`,this.parameters={radius:e,detail:t}}static fromJSON(t){return new e(t.radius,t.detail)}},Eh=class e extends Tl{constructor(e=1,t=1,n=1,r=1){super(),this.type=`PlaneGeometry`,this.parameters={width:e,height:t,widthSegments:n,heightSegments:r};let i=e/2,a=t/2,o=Math.floor(n),s=Math.floor(r),c=o+1,l=s+1,u=e/o,d=t/s,f=[],p=[],m=[],h=[];for(let e=0;e<l;e++){let t=e*d-a;for(let n=0;n<c;n++){let r=n*u-i;p.push(r,-t,0),m.push(0,0,1),h.push(n/o),h.push(1-e/s)}}for(let e=0;e<s;e++)for(let t=0;t<o;t++){let n=t+c*e,r=t+c*(e+1),i=t+1+c*(e+1),a=t+1+c*e;f.push(n,r,a),f.push(r,i,a)}this.setIndex(f),this.setAttribute(`position`,new K(p,3)),this.setAttribute(`normal`,new K(m,3)),this.setAttribute(`uv`,new K(h,2))}copy(e){return super.copy(e),this.parameters=Object.assign({},e.parameters),this}static fromJSON(t){return new e(t.width,t.height,t.widthSegments,t.heightSegments)}},eg=class e extends Tl{constructor(e=.5,t=1,n=32,r=1,i=0,a=Math.PI*2){super(),this.type=`RingGeometry`,this.parameters={innerRadius:e,outerRadius:t,thetaSegments:n,phiSegments:r,thetaStart:i,thetaLength:a},n=Math.max(3,n),r=Math.max(1,r);let o=[],s=[],c=[],l=[],u=e,d=(t-e)/r,f=new H,p=new V;for(let e=0;e<=r;e++){for(let e=0;e<=n;e++){let r=i+e/n*a;f.x=u*Math.cos(r),f.y=u*Math.sin(r),s.push(f.x,f.y,f.z),c.push(0,0,1),p.x=(f.x/t+1)/2,p.y=(f.y/t+1)/2,l.push(p.x,p.y)}u+=d}for(let e=0;e<r;e++){let t=e*(n+1);for(let e=0;e<n;e++){let r=e+t,i=r,a=r+n+1,s=r+n+2,c=r+1;o.push(i,a,c),o.push(a,s,c)}}this.setIndex(o),this.setAttribute(`position`,new K(s,3)),this.setAttribute(`normal`,new K(c,3)),this.setAttribute(`uv`,new K(l,2))}copy(e){return super.copy(e),this.parameters=Object.assign({},e.parameters),this}static fromJSON(t){return new e(t.innerRadius,t.outerRadius,t.thetaSegments,t.phiSegments,t.thetaStart,t.thetaLength)}},tg=class e extends Tl{constructor(e=new mm([new V(0,.5),new V(-.5,-.5),new V(.5,-.5)]),t=12){super(),this.type=`ShapeGeometry`,this.parameters={shapes:e,curveSegments:t};let n=[],r=[],i=[],a=[],o=0,s=0;if(Array.isArray(e)===!1)c(e);else for(let t=0;t<e.length;t++)c(e[t]),this.addGroup(o,s,t),o+=s,s=0;this.setIndex(n),this.setAttribute(`position`,new K(r,3)),this.setAttribute(`normal`,new K(i,3)),this.setAttribute(`uv`,new K(a,2));function c(e){let o=r.length/3,c=e.extractPoints(t),l=c.shape,u=c.holes;Sh.isClockWise(l)===!1&&(l=l.reverse());for(let e=0,t=u.length;e<t;e++){let t=u[e];Sh.isClockWise(t)===!0&&(u[e]=t.reverse())}let d=Sh.triangulateShape(l,u);for(let e=0,t=u.length;e<t;e++){let t=u[e];l=l.concat(t)}for(let e=0,t=l.length;e<t;e++){let t=l[e];r.push(t.x,t.y,0),i.push(0,0,1),a.push(t.x,t.y)}for(let e=0,t=d.length;e<t;e++){let t=d[e],r=t[0]+o,i=t[1]+o,a=t[2]+o;n.push(r,i,a),s+=3}}}copy(e){return super.copy(e),this.parameters=Object.assign({},e.parameters),this}toJSON(){let e=super.toJSON();return ng(this.parameters.shapes,e)}static fromJSON(t,n){let r=[];for(let e=0,i=t.shapes.length;e<i;e++){let i=n[t.shapes[e]];r.push(i)}return new e(r,t.curveSegments)}};function ng(e,t){if(t.shapes=[],Array.isArray(e))for(let n=0,r=e.length;n<r;n++){let r=e[n];t.shapes.push(r.uuid)}else t.shapes.push(e.uuid);return t}var rg=class e extends Tl{constructor(e=1,t=32,n=16,r=0,i=Math.PI*2,a=0,o=Math.PI){super(),this.type=`SphereGeometry`,this.parameters={radius:e,widthSegments:t,heightSegments:n,phiStart:r,phiLength:i,thetaStart:a,thetaLength:o},t=Math.max(3,Math.floor(t)),n=Math.max(2,Math.floor(n));let s=Math.min(a+o,Math.PI),c=0,l=[],u=new H,d=new H,f=[],p=[],m=[],h=[];for(let f=0;f<=n;f++){let g=[],_=f/n,v=a+_*o,y=e*Math.cos(v),b=Math.sqrt(e*e-y*y),x=0;f===0&&a===0?x=.5/t:f===n&&s===Math.PI&&(x=-.5/t);for(let e=0;e<=t;e++){let n=e/t,a=r+n*i;u.x=-b*Math.cos(a),u.y=y,u.z=b*Math.sin(a),p.push(u.x,u.y,u.z),d.copy(u).normalize(),m.push(d.x,d.y,d.z),h.push(n+x,1-_),g.push(c++)}l.push(g)}for(let e=0;e<n;e++)for(let r=0;r<t;r++){let t=l[e][r+1],i=l[e][r],o=l[e+1][r],c=l[e+1][r+1];(e!==0||a>0)&&f.push(t,i,c),(e!==n-1||s<Math.PI)&&f.push(i,o,c)}this.setIndex(f),this.setAttribute(`position`,new K(p,3)),this.setAttribute(`normal`,new K(m,3)),this.setAttribute(`uv`,new K(h,2))}copy(e){return super.copy(e),this.parameters=Object.assign({},e.parameters),this}static fromJSON(t){return new e(t.radius,t.widthSegments,t.heightSegments,t.phiStart,t.phiLength,t.thetaStart,t.thetaLength)}},ig=class e extends Tl{constructor(e=1,t=.4,n=12,r=48,i=Math.PI*2,a=0,o=Math.PI*2){super(),this.type=`TorusGeometry`,this.parameters={radius:e,tube:t,radialSegments:n,tubularSegments:r,arc:i,thetaStart:a,thetaLength:o},n=Math.floor(n),r=Math.floor(r);let s=[],c=[],l=[],u=[],d=new H,f=new H,p=new H;for(let s=0;s<=n;s++){let m=a+s/n*o;for(let a=0;a<=r;a++){let o=a/r*i;f.x=(e+t*Math.cos(m))*Math.cos(o),f.y=(e+t*Math.cos(m))*Math.sin(o),f.z=t*Math.sin(m),c.push(f.x,f.y,f.z),d.x=e*Math.cos(o),d.y=e*Math.sin(o),p.subVectors(f,d).normalize(),l.push(p.x,p.y,p.z),u.push(a/r),u.push(s/n)}}for(let e=1;e<=n;e++)for(let t=1;t<=r;t++){let n=(r+1)*e+t-1,i=(r+1)*(e-1)+t-1,a=(r+1)*(e-1)+t,o=(r+1)*e+t;s.push(n,i,o),s.push(i,a,o)}this.setIndex(s),this.setAttribute(`position`,new K(c,3)),this.setAttribute(`normal`,new K(l,3)),this.setAttribute(`uv`,new K(u,2))}copy(e){return super.copy(e),this.parameters=Object.assign({},e.parameters),this}static fromJSON(t){return new e(t.radius,t.tube,t.radialSegments,t.tubularSegments,t.arc,t.thetaStart,t.thetaLength)}};function ag(e){let t={};for(let n in e){t[n]={};for(let r in e[n]){let i=e[n][r];if(sg(i))i.isRenderTargetTexture?(z(`UniformsUtils: Textures of render targets cannot be cloned via cloneUniforms() or mergeUniforms().`),t[n][r]=null):t[n][r]=i.clone();else if(Array.isArray(i)){if(sg(i[0])){let e=[];for(let t=0,n=i.length;t<n;t++)e[t]=i[t].clone();t[n][r]=e}else t[n][r]=i.slice()}else t[n][r]=i}}return t}function og(e){let t={};for(let n=0;n<e.length;n++){let r=ag(e[n]);for(let e in r)t[e]=r[e]}return t}function sg(e){return e&&(e.isColor||e.isMatrix3||e.isMatrix4||e.isVector2||e.isVector3||e.isVector4||e.isTexture||e.isQuaternion)}function cg(e){let t=[];for(let n=0;n<e.length;n++)t.push(e[n].clone());return t}function lg(e){let t=e.getRenderTarget();return t===null?e.outputColorSpace:t.isXRRenderTarget===!0?t.texture.colorSpace:eo.workingColorSpace}var ug={clone:ag,merge:og},dg=`void main() {
	gl_Position = projectionMatrix * modelViewMatrix * vec4( position, 1.0 );
}`,fg=`void main() {
	gl_FragColor = vec4( 1.0, 0.0, 0.0, 1.0 );
}`,pg=class extends cu{constructor(e){super(),this.isShaderMaterial=!0,this.type=`ShaderMaterial`,this.defines={},this.uniforms={},this.uniformsGroups=[],this.vertexShader=dg,this.fragmentShader=fg,this.linewidth=1,this.wireframe=!1,this.wireframeLinewidth=1,this.fog=!1,this.lights=!1,this.clipping=!1,this.forceSinglePass=!0,this.extensions={clipCullDistance:!1,multiDraw:!1},this.defaultAttributeValues={color:[1,1,1],uv:[0,0],uv1:[0,0]},this.index0AttributeName=void 0,this.uniformsNeedUpdate=!1,this.glslVersion=null,e!==void 0&&this.setValues(e)}copy(e){return super.copy(e),this.fragmentShader=e.fragmentShader,this.vertexShader=e.vertexShader,this.uniforms=ag(e.uniforms),this.uniformsGroups=cg(e.uniformsGroups),this.defines=Object.assign({},e.defines),this.linewidth=e.linewidth,this.wireframe=e.wireframe,this.wireframeLinewidth=e.wireframeLinewidth,this.fog=e.fog,this.lights=e.lights,this.clipping=e.clipping,this.extensions=Object.assign({},e.extensions),this.glslVersion=e.glslVersion,this.defaultAttributeValues=Object.assign({},e.defaultAttributeValues),this.index0AttributeName=e.index0AttributeName,this.uniformsNeedUpdate=e.uniformsNeedUpdate,this}toJSON(e){let t=super.toJSON(e);t.glslVersion=this.glslVersion,t.uniforms={};for(let n in this.uniforms){let r=this.uniforms[n].value;r&&r.isTexture?t.uniforms[n]={type:`t`,value:r.toJSON(e).uuid}:r&&r.isColor?t.uniforms[n]={type:`c`,value:r.getHex()}:r&&r.isVector2?t.uniforms[n]={type:`v2`,value:r.toArray()}:r&&r.isVector3?t.uniforms[n]={type:`v3`,value:r.toArray()}:r&&r.isVector4?t.uniforms[n]={type:`v4`,value:r.toArray()}:r&&r.isMatrix3?t.uniforms[n]={type:`m3`,value:r.toArray()}:r&&r.isMatrix4?t.uniforms[n]={type:`m4`,value:r.toArray()}:t.uniforms[n]={value:r}}Object.keys(this.defines).length>0&&(t.defines=this.defines),t.vertexShader=this.vertexShader,t.fragmentShader=this.fragmentShader,t.lights=this.lights,t.clipping=this.clipping;let n={};for(let e in this.extensions)this.extensions[e]===!0&&(n[e]=!0);return Object.keys(n).length>0&&(t.extensions=n),t}fromJSON(e,t){if(super.fromJSON(e,t),e.uniforms!==void 0)for(let n in e.uniforms){let r=e.uniforms[n];switch(this.uniforms[n]={},r.type){case`t`:this.uniforms[n].value=t[r.value]||null;break;case`c`:this.uniforms[n].value=new G().setHex(r.value);break;case`v2`:this.uniforms[n].value=new V().fromArray(r.value);break;case`v3`:this.uniforms[n].value=new H().fromArray(r.value);break;case`v4`:this.uniforms[n].value=new fo().fromArray(r.value);break;case`m3`:this.uniforms[n].value=new U().fromArray(r.value);break;case`m4`:this.uniforms[n].value=new W().fromArray(r.value);break;default:this.uniforms[n].value=r.value}}if(e.defines!==void 0&&(this.defines=e.defines),e.vertexShader!==void 0&&(this.vertexShader=e.vertexShader),e.fragmentShader!==void 0&&(this.fragmentShader=e.fragmentShader),e.glslVersion!==void 0&&(this.glslVersion=e.glslVersion),e.extensions!==void 0)for(let t in e.extensions)this.extensions[t]=e.extensions[t];return e.lights!==void 0&&(this.lights=e.lights),e.clipping!==void 0&&(this.clipping=e.clipping),this}},mg=class extends pg{constructor(e){super(e),this.isRawShaderMaterial=!0,this.type=`RawShaderMaterial`}},hg=class extends cu{constructor(e){super(),this.isMeshStandardMaterial=!0,this.type=`MeshStandardMaterial`,this.defines={STANDARD:``},this.color=new G(0xffffff),this.roughness=1,this.metalness=0,this.map=null,this.lightMap=null,this.lightMapIntensity=1,this.aoMap=null,this.aoMapIntensity=1,this.emissive=new G(0),this.emissiveIntensity=1,this.emissiveMap=null,this.bumpMap=null,this.bumpScale=1,this.normalMap=null,this.normalMapType=0,this.normalScale=new V(1,1),this.displacementMap=null,this.displacementScale=1,this.displacementBias=0,this.roughnessMap=null,this.metalnessMap=null,this.alphaMap=null,this.envMap=null,this.envMapRotation=new Eo,this.envMapIntensity=1,this.wireframe=!1,this.wireframeLinewidth=1,this.wireframeLinecap=`round`,this.wireframeLinejoin=`round`,this.flatShading=!1,this.fog=!0,this.setValues(e)}copy(e){return super.copy(e),this.defines={STANDARD:``},this.color.copy(e.color),this.roughness=e.roughness,this.metalness=e.metalness,this.map=e.map,this.lightMap=e.lightMap,this.lightMapIntensity=e.lightMapIntensity,this.aoMap=e.aoMap,this.aoMapIntensity=e.aoMapIntensity,this.emissive.copy(e.emissive),this.emissiveMap=e.emissiveMap,this.emissiveIntensity=e.emissiveIntensity,this.bumpMap=e.bumpMap,this.bumpScale=e.bumpScale,this.normalMap=e.normalMap,this.normalMapType=e.normalMapType,this.normalScale.copy(e.normalScale),this.displacementMap=e.displacementMap,this.displacementScale=e.displacementScale,this.displacementBias=e.displacementBias,this.roughnessMap=e.roughnessMap,this.metalnessMap=e.metalnessMap,this.alphaMap=e.alphaMap,this.envMap=e.envMap,this.envMapRotation.copy(e.envMapRotation),this.envMapIntensity=e.envMapIntensity,this.wireframe=e.wireframe,this.wireframeLinewidth=e.wireframeLinewidth,this.wireframeLinecap=e.wireframeLinecap,this.wireframeLinejoin=e.wireframeLinejoin,this.flatShading=e.flatShading,this.fog=e.fog,this}},gg=class extends cu{constructor(e){super(),this.isMeshLambertMaterial=!0,this.type=`MeshLambertMaterial`,this.color=new G(0xffffff),this.map=null,this.lightMap=null,this.lightMapIntensity=1,this.aoMap=null,this.aoMapIntensity=1,this.emissive=new G(0),this.emissiveIntensity=1,this.emissiveMap=null,this.bumpMap=null,this.bumpScale=1,this.normalMap=null,this.normalMapType=0,this.normalScale=new V(1,1),this.displacementMap=null,this.displacementScale=1,this.displacementBias=0,this.specularMap=null,this.alphaMap=null,this.envMap=null,this.envMapRotation=new Eo,this.combine=0,this.reflectivity=1,this.envMapIntensity=1,this.refractionRatio=.98,this.wireframe=!1,this.wireframeLinewidth=1,this.wireframeLinecap=`round`,this.wireframeLinejoin=`round`,this.flatShading=!1,this.fog=!0,this.setValues(e)}copy(e){return super.copy(e),this.color.copy(e.color),this.map=e.map,this.lightMap=e.lightMap,this.lightMapIntensity=e.lightMapIntensity,this.aoMap=e.aoMap,this.aoMapIntensity=e.aoMapIntensity,this.emissive.copy(e.emissive),this.emissiveMap=e.emissiveMap,this.emissiveIntensity=e.emissiveIntensity,this.bumpMap=e.bumpMap,this.bumpScale=e.bumpScale,this.normalMap=e.normalMap,this.normalMapType=e.normalMapType,this.normalScale.copy(e.normalScale),this.displacementMap=e.displacementMap,this.displacementScale=e.displacementScale,this.displacementBias=e.displacementBias,this.specularMap=e.specularMap,this.alphaMap=e.alphaMap,this.envMap=e.envMap,this.envMapRotation.copy(e.envMapRotation),this.combine=e.combine,this.reflectivity=e.reflectivity,this.envMapIntensity=e.envMapIntensity,this.refractionRatio=e.refractionRatio,this.wireframe=e.wireframe,this.wireframeLinewidth=e.wireframeLinewidth,this.wireframeLinecap=e.wireframeLinecap,this.wireframeLinejoin=e.wireframeLinejoin,this.flatShading=e.flatShading,this.fog=e.fog,this}},_g=class extends cu{constructor(e){super(),this.isMeshDepthMaterial=!0,this.type=`MeshDepthMaterial`,this.depthPacking=gi,this.map=null,this.alphaMap=null,this.displacementMap=null,this.displacementScale=1,this.displacementBias=0,this.wireframe=!1,this.wireframeLinewidth=1,this.setValues(e)}copy(e){return super.copy(e),this.depthPacking=e.depthPacking,this.map=e.map,this.alphaMap=e.alphaMap,this.displacementMap=e.displacementMap,this.displacementScale=e.displacementScale,this.displacementBias=e.displacementBias,this.wireframe=e.wireframe,this.wireframeLinewidth=e.wireframeLinewidth,this}},vg=class extends cu{constructor(e){super(),this.isMeshDistanceMaterial=!0,this.type=`MeshDistanceMaterial`,this.map=null,this.alphaMap=null,this.displacementMap=null,this.displacementScale=1,this.displacementBias=0,this.setValues(e)}copy(e){return super.copy(e),this.map=e.map,this.alphaMap=e.alphaMap,this.displacementMap=e.displacementMap,this.displacementScale=e.displacementScale,this.displacementBias=e.displacementBias,this}};function yg(e,t){return!e||e.constructor===t?e:typeof t.BYTES_PER_ELEMENT==`number`?new t(e):Array.prototype.slice.call(e)}function bg(e){return e!==void 0&&e.inTangents!==void 0&&e.outTangents!==void 0}var xg=class{constructor(e,t,n,r){this.parameterPositions=e,this._cachedIndex=0,this.resultBuffer=r===void 0?new t.constructor(n):r,this.sampleValues=t,this.valueSize=n,this.settings=null,this.DefaultSettings_={}}evaluate(e){let t=this.parameterPositions,n=this._cachedIndex,r=t[n],i=t[n-1];e:{t:{let a;n:{r:if(!(e<r)){for(let a=n+2;;){if(r===void 0){if(e<i)break r;return n=t.length,this._cachedIndex=n,this.copySampleValue_(n-1)}if(n===a)break;if(i=r,r=t[++n],e<r)break t}a=t.length;break n}if(!(e>=i)){let o=t[1];e<o&&(n=2,i=o);for(let a=n-2;;){if(i===void 0)return this._cachedIndex=0,this.copySampleValue_(0);if(n===a)break;if(r=i,i=t[--n-1],e>=i)break t}a=n,n=0;break n}break e}for(;n<a;){let r=n+a>>>1;e<t[r]?a=r:n=r+1}if(r=t[n],(i=t[n-1])===void 0)return this._cachedIndex=0,this.copySampleValue_(0);if(r===void 0)return n=t.length,this._cachedIndex=n,this.copySampleValue_(n-1)}this._cachedIndex=n,this.intervalChanged_(n,i,r)}return this.interpolate_(n,i,e,r)}getSettings_(){return this.settings||this.DefaultSettings_}copySampleValue_(e){let t=this.resultBuffer,n=this.sampleValues,r=this.valueSize,i=e*r;for(let e=0;e!==r;++e)t[e]=n[i+e];return t}interpolate_(){throw Error(`THREE.Interpolant: Call to abstract method.`)}intervalChanged_(){}},Sg=class extends xg{constructor(e,t,n,r){super(e,t,n,r),this._weightPrev=-0,this._offsetPrev=-0,this._weightNext=-0,this._offsetNext=-0,this.DefaultSettings_={endingStart:pi,endingEnd:pi}}intervalChanged_(e,t,n){let r=this.parameterPositions,i=e-2,a=e+1,o=r[i],s=r[a];if(o===void 0)switch(this.getSettings_().endingStart){case mi:i=e,o=2*t-n;break;case hi:i=r.length-2,o=t+r[i]-r[i+1];break;default:i=e,o=n}if(s===void 0)switch(this.getSettings_().endingEnd){case mi:a=e,s=2*n-t;break;case hi:a=1,s=n+r[1]-r[0];break;default:a=e-1,s=t}let c=(n-t)*.5,l=this.valueSize;this._weightPrev=c/(t-o),this._weightNext=c/(s-n),this._offsetPrev=i*l,this._offsetNext=a*l}interpolate_(e,t,n,r){let i=this.resultBuffer,a=this.sampleValues,o=this.valueSize,s=e*o,c=s-o,l=this._offsetPrev,u=this._offsetNext,d=this._weightPrev,f=this._weightNext,p=(n-t)/(r-t),m=p*p,h=m*p,g=-d*h+2*d*m-d*p,_=(1+d)*h+(-1.5-2*d)*m+(-.5+d)*p+1,v=(-1-f)*h+(1.5+f)*m+.5*p,y=f*h-f*m;for(let e=0;e!==o;++e)i[e]=g*a[l+e]+_*a[c+e]+v*a[s+e]+y*a[u+e];return i}},Cg=class extends xg{constructor(e,t,n,r){super(e,t,n,r)}interpolate_(e,t,n,r){let i=this.resultBuffer,a=this.sampleValues,o=this.valueSize,s=e*o,c=s-o,l=(n-t)/(r-t),u=1-l;for(let e=0;e!==o;++e)i[e]=a[c+e]*u+a[s+e]*l;return i}},wg=class extends xg{constructor(e,t,n,r){super(e,t,n,r)}interpolate_(e){return this.copySampleValue_(e-1)}},Tg=class extends xg{interpolate_(e,t,n,r){let i=this.resultBuffer,a=this.sampleValues,o=this.valueSize,s=e*o,c=s-o,l=this.inTangents,u=this.outTangents;if(!l||!u){let e=(n-t)/(r-t),l=1-e;for(let t=0;t!==o;++t)i[t]=a[c+t]*l+a[s+t]*e;return i}let d=o*2,f=e-1;for(let p=0;p!==o;++p){let o=a[c+p],m=a[s+p],h=f*d+p*2,g=u[h],_=u[h+1],v=e*d+p*2,y=l[v],b=l[v+1],x=t_(n,t,g,y,r);i[p]=Eg(x,o,_,b,m)}return i}};function Eg(e,t,n,r,i){let a=1-e;return a*a*a*t+3*a*a*e*n+3*a*e*e*r+e*e*e*i}function e_(e,t,n,r,i){let a=1-e;return 3*a*a*(n-t)+6*a*e*(r-n)+3*e*e*(i-r)}function t_(e,t,n,r,i){let a=(e-t)/(i-t);for(let o=0;o<8;o++){let o=Eg(a,t,n,r,i)-e;if(Math.abs(o)<1e-10)break;let s=e_(a,t,n,r,i);if(Math.abs(s)<1e-10)break;a=Math.max(0,Math.min(1,a-o/s))}return a}var n_=class{constructor(e,t,n,r){if(e===void 0)throw Error(`THREE.KeyframeTrack: track name is undefined`);if(t===void 0||t.length===0)throw Error(`THREE.KeyframeTrack: no keyframes in track named `+e);this.name=e,this.times=yg(t,this.TimeBufferType),this.values=yg(n,this.ValueBufferType),this.setInterpolation(r||this.DefaultInterpolation)}static toJSON(e){let t=e.constructor,n;if(t.toJSON!==this.toJSON)n=t.toJSON(e);else{n={name:e.name,times:yg(e.times,Array),values:yg(e.values,Array)};let t=e.getInterpolation();t!==e.DefaultInterpolation&&(n.interpolation=t),bg(e.settings)&&(n.settings={inTangents:yg(e.settings.inTangents,Array),outTangents:yg(e.settings.outTangents,Array)})}return n.type=e.ValueTypeName,n}InterpolantFactoryMethodDiscrete(e){return new wg(this.times,this.values,this.getValueSize(),e)}InterpolantFactoryMethodLinear(e){return new Cg(this.times,this.values,this.getValueSize(),e)}InterpolantFactoryMethodSmooth(e){return new Sg(this.times,this.values,this.getValueSize(),e)}InterpolantFactoryMethodBezier(e){let t=new Tg(this.times,this.values,this.getValueSize(),e);return this.settings&&(t.inTangents=this.settings.inTangents,t.outTangents=this.settings.outTangents),t}setInterpolation(e){let t;switch(e){case li:t=this.InterpolantFactoryMethodDiscrete;break;case ui:t=this.InterpolantFactoryMethodLinear;break;case di:t=this.InterpolantFactoryMethodSmooth;break;case fi:t=this.InterpolantFactoryMethodBezier}if(t===void 0){let t=`unsupported interpolation for `+this.ValueTypeName+` keyframe track named `+this.name;if(this.createInterpolant===void 0){if(e!==this.DefaultInterpolation)this.setInterpolation(this.DefaultInterpolation);else throw Error(t)}return z(`KeyframeTrack:`,t),this}return this.createInterpolant=t,this}getInterpolation(){switch(this.createInterpolant){case this.InterpolantFactoryMethodDiscrete:return li;case this.InterpolantFactoryMethodLinear:return ui;case this.InterpolantFactoryMethodSmooth:return di;case this.InterpolantFactoryMethodBezier:return fi}}getValueSize(){return this.values.length/this.times.length}shift(e){if(e!==0){let t=this.times;for(let n=0,r=t.length;n!==r;++n)t[n]+=e;bg(this.settings)&&(r_(this.settings.inTangents,e),r_(this.settings.outTangents,e))}return this}scale(e){if(e!==1){let t=this.times;for(let n=0,r=t.length;n!==r;++n)t[n]*=e;bg(this.settings)&&(i_(this.settings.inTangents,e),i_(this.settings.outTangents,e))}return this}trim(e,t){let n=this.times,r=n.length,i=0,a=r-1;for(;i!==r&&n[i]<e;)++i;for(;a!==-1&&n[a]>t;)--a;if(++a,i!==0||a!==r){i>=a&&(a=Math.max(a,1),i=a-1);let e=this.getValueSize();this.times=n.slice(i,a),this.values=this.values.slice(i*e,a*e)}return this}validate(){let e=!0,t=this.getValueSize();t-Math.floor(t)!==0&&(B(`KeyframeTrack: Invalid value size in track.`,this),e=!1);let n=this.times,r=this.values,i=n.length;i===0&&(B(`KeyframeTrack: Track is empty.`,this),e=!1);let a=null;for(let t=0;t!==i;t++){let r=n[t];if(typeof r==`number`&&isNaN(r)){B(`KeyframeTrack: Time is not a valid number.`,this,t,r),e=!1;break}if(a!==null&&a>r){B(`KeyframeTrack: Out of order keys.`,this,t,r,a),e=!1;break}a=r}if(r!==void 0&&ea(r))for(let t=0,n=r.length;t!==n;++t){let n=r[t];if(isNaN(n)){B(`KeyframeTrack: Value is not a valid number.`,this,t,n),e=!1;break}}return e}optimize(){let e=this.times.slice(),t=this.values.slice(),n=this.getValueSize(),r=this.getInterpolation()===di,i=e.length-1,a=1;for(let o=1;o<i;++o){let i=!1,s=e[o];if(s!==e[o+1]&&(o!==1||s!==e[0])){if(r)i=!0;else{let e=o*n,r=e-n,a=e+n;for(let o=0;o!==n;++o){let n=t[e+o];if(n!==t[r+o]||n!==t[a+o]){i=!0;break}}}}if(i){if(o!==a){e[a]=e[o];let r=o*n,i=a*n;for(let e=0;e!==n;++e)t[i+e]=t[r+e]}++a}}if(i>0){e[a]=e[i];for(let e=i*n,r=a*n,o=0;o!==n;++o)t[r+o]=t[e+o];++a}return a===e.length?(this.times=e,this.values=t):(this.times=e.slice(0,a),this.values=t.slice(0,a*n)),this}clone(){let e=this.times.slice(),t=this.values.slice(),n=new this.constructor(this.name,e,t);return n.createInterpolant=this.createInterpolant,bg(this.settings)&&(n.settings={inTangents:this.settings.inTangents.slice(),outTangents:this.settings.outTangents.slice()}),n}};function r_(e,t){for(let n=0,r=e.length;n!==r;n+=2)e[n]+=t}function i_(e,t){for(let n=0,r=e.length;n!==r;n+=2)e[n]*=t}n_.prototype.ValueTypeName=``,n_.prototype.TimeBufferType=Float32Array,n_.prototype.ValueBufferType=Float32Array,n_.prototype.DefaultInterpolation=ui;var a_=class extends n_{constructor(e,t,n){super(e,t,n)}};a_.prototype.ValueTypeName=`bool`,a_.prototype.ValueBufferType=Array,a_.prototype.DefaultInterpolation=li,a_.prototype.InterpolantFactoryMethodLinear=void 0,a_.prototype.InterpolantFactoryMethodSmooth=void 0;var o_=class extends n_{constructor(e,t,n,r){super(e,t,n,r)}};o_.prototype.ValueTypeName=`color`;var s_=class extends n_{constructor(e,t,n,r){super(e,t,n,r)}};s_.prototype.ValueTypeName=`number`;var c_=class extends xg{constructor(e,t,n,r){super(e,t,n,r)}interpolate_(e,t,n,r){let i=this.resultBuffer,a=this.sampleValues,o=this.valueSize,s=(n-t)/(r-t),c=e*o;for(let e=c+o;c!==e;c+=4)xa.slerpFlat(i,0,a,c-o,a,c,s);return i}},l_=class extends n_{constructor(e,t,n,r){super(e,t,n,r)}InterpolantFactoryMethodLinear(e){return new c_(this.times,this.values,this.getValueSize(),e)}};l_.prototype.ValueTypeName=`quaternion`,l_.prototype.InterpolantFactoryMethodSmooth=void 0;var u_=class extends n_{constructor(e,t,n){super(e,t,n)}};u_.prototype.ValueTypeName=`string`,u_.prototype.ValueBufferType=Array,u_.prototype.DefaultInterpolation=li,u_.prototype.InterpolantFactoryMethodLinear=void 0,u_.prototype.InterpolantFactoryMethodSmooth=void 0;var d_=class extends n_{constructor(e,t,n,r){super(e,t,n,r)}};d_.prototype.ValueTypeName=`vector`;var f_=class extends vs{static registerNode(e){this.prototype._lightNode=e}constructor(e,t=1){super(),this.isLight=!0,this.type=`Light`,this.color=new G(e),this.intensity=t}copy(e,t){return super.copy(e,t),this.color.copy(e.color),this.intensity=e.intensity,this}toJSON(e){let t=super.toJSON(e);return t.object.color=this.color.getHex(),t.object.intensity=this.intensity,t}},p_=class extends f_{constructor(e,t,n){super(e,n),this.isHemisphereLight=!0,this.type=`HemisphereLight`,this.position.copy(vs.DEFAULT_UP),this.updateMatrix(),this.groundColor=new G(t)}copy(e,t){return super.copy(e,t),this.groundColor.copy(e.groundColor),this}toJSON(e){let t=super.toJSON(e);return t.object.groundColor=this.groundColor.getHex(),t}},m_=new W,h_=new H,g_=new H,__=class{constructor(e){this.camera=e,this.intensity=1,this.bias=0,this.biasNode=null,this.filterNode=null,this.shadowNode=null,this.normalBias=0,this.radius=1,this.blurSamples=8,this.mapSize=new V(512,512),this.mapType=rn,this.map=null,this.mapPass=null,this.matrix=new W,this.autoUpdate=!0,this.needsUpdate=!1,this._frustum=new Tf,this._frameExtents=new V(1,1),this._viewportCount=1,this._viewports=[new fo(0,0,1,1)]}getViewportCount(){return this._viewportCount}getCamera(){return this.camera}getFrustum(){return this._frustum}updateMatrices(e){let t=this.camera;h_.setFromMatrixPosition(e.matrixWorld),t.position.copy(h_),g_.setFromMatrixPosition(e.target.matrixWorld),t.lookAt(g_),t.updateMatrixWorld(),this._updateMatrix(t,this.matrix,this._frustum)}_updateMatrix(e,t,n,r){m_.multiplyMatrices(e.projectionMatrix,e.matrixWorldInverse),n.setFromProjectionMatrix(m_,e.coordinateSystem,e.reversedDepth);let i=this._frameExtents,a=r?r.z/i.x:1,o=r?r.w/i.y:1,s=r?r.x/i.x:0,c=r?r.y/i.y:0;e.coordinateSystem===2001||e.reversedDepth?t.set(.5*a,0,0,.5*a+s,0,.5*o,0,.5*o+c,0,0,1,0,0,0,0,1):t.set(.5*a,0,0,.5*a+s,0,.5*o,0,.5*o+c,0,0,.5,.5,0,0,0,1),t.multiply(m_)}getViewport(e){return this._viewports[e]}getFrameExtents(){return this._frameExtents}dispose(){this.map&&this.map.dispose(),this.mapPass&&this.mapPass.dispose()}copy(e){return this.camera=e.camera.clone(),this.intensity=e.intensity,this.bias=e.bias,this.radius=e.radius,this.autoUpdate=e.autoUpdate,this.needsUpdate=e.needsUpdate,this.normalBias=e.normalBias,this.blurSamples=e.blurSamples,this.mapSize.copy(e.mapSize),this.mapType=e.mapType,this.biasNode=e.biasNode,this.filterNode=e.filterNode,this}clone(){return new this.constructor().copy(this)}toJSON(){let e={};return e.intensity=this.intensity,e.bias=this.bias,e.normalBias=this.normalBias,e.radius=this.radius,e.autoUpdate=this.autoUpdate,e.blurSamples=this.blurSamples,e.mapSize=this.mapSize.toArray(),e.mapType=this.mapType,e.camera=this.camera.toJSON(!1).object,delete e.camera.matrix,e}},v_=new H,y_=new xa,b_=new H,x_=class extends vs{constructor(){super(),this.isCamera=!0,this.type=`Camera`,this.matrixWorldInverse=new W,this.projectionMatrix=new W,this.projectionMatrixInverse=new W,this.coordinateSystem=Ti,this._reversedDepth=!1}get reversedDepth(){return this._reversedDepth}copy(e,t){return super.copy(e,t),this.matrixWorldInverse.copy(e.matrixWorldInverse),this.projectionMatrix.copy(e.projectionMatrix),this.projectionMatrixInverse.copy(e.projectionMatrixInverse),this.coordinateSystem=e.coordinateSystem,this}getWorldDirection(e){return super.getWorldDirection(e).negate()}updateMatrixWorld(e){super.updateMatrixWorld(e),this.matrixWorld.decompose(v_,y_,b_),b_.x===1&&b_.y===1&&b_.z===1?this.matrixWorldInverse.copy(this.matrixWorld).invert():this.matrixWorldInverse.compose(v_,y_,b_.set(1,1,1)).invert()}updateWorldMatrix(e,t,n=!1){let r=super.updateWorldMatrix(e,t,n);return this.matrixWorld.decompose(v_,y_,b_),b_.x===1&&b_.y===1&&b_.z===1?this.matrixWorldInverse.copy(this.matrixWorld).invert():this.matrixWorldInverse.compose(v_,y_,b_.set(1,1,1)).invert(),r}clone(){return new this.constructor().copy(this)}},S_=new H,C_=new V,w_=new V,T_=class extends x_{constructor(e=50,t=1,n=.1,r=2e3){super(),this.isPerspectiveCamera=!0,this.type=`PerspectiveCamera`,this.fov=e,this.zoom=1,this.near=n,this.far=r,this.focus=10,this.aspect=t,this.view=null,this.filmGauge=35,this.filmOffset=0,this.updateProjectionMatrix()}copy(e,t){return super.copy(e,t),this.fov=e.fov,this.zoom=e.zoom,this.near=e.near,this.far=e.far,this.focus=e.focus,this.aspect=e.aspect,this.view=e.view===null?null:Object.assign({},e.view),this.filmGauge=e.filmGauge,this.filmOffset=e.filmOffset,this}setFocalLength(e){let t=.5*this.getFilmHeight()/e;this.fov=fa*2*Math.atan(t),this.updateProjectionMatrix()}getFocalLength(){let e=Math.tan(da*.5*this.fov);return .5*this.getFilmHeight()/e}getEffectiveFOV(){return fa*2*Math.atan(Math.tan(da*.5*this.fov)/this.zoom)}getFilmWidth(){return this.filmGauge*Math.min(this.aspect,1)}getFilmHeight(){return this.filmGauge/Math.max(this.aspect,1)}getViewBounds(e,t,n){S_.set(-1,-1,.5).applyMatrix4(this.projectionMatrixInverse),t.set(S_.x,S_.y).multiplyScalar(-e/S_.z),S_.set(1,1,.5).applyMatrix4(this.projectionMatrixInverse),n.set(S_.x,S_.y).multiplyScalar(-e/S_.z)}getViewSize(e,t){return this.getViewBounds(e,C_,w_),t.subVectors(w_,C_)}setViewOffset(e,t,n,r,i,a){this.aspect=e/t,this.view===null&&(this.view={enabled:!0,fullWidth:1,fullHeight:1,offsetX:0,offsetY:0,width:1,height:1}),this.view.enabled=!0,this.view.fullWidth=e,this.view.fullHeight=t,this.view.offsetX=n,this.view.offsetY=r,this.view.width=i,this.view.height=a,this.updateProjectionMatrix()}clearViewOffset(){this.view!==null&&(this.view.enabled=!1),this.updateProjectionMatrix()}updateProjectionMatrix(){let e=this.near,t=e*Math.tan(da*.5*this.fov)/this.zoom,n=2*t,r=this.aspect*n,i=-.5*r,a=this.view;if(this.view!==null&&this.view.enabled){let e=a.fullWidth,o=a.fullHeight;i+=a.offsetX*r/e,t-=a.offsetY*n/o,r*=a.width/e,n*=a.height/o}let o=this.filmOffset;o!==0&&(i+=e*o/this.getFilmWidth()),this.projectionMatrix.makePerspective(i,i+r,t,t-n,e,this.far,this.coordinateSystem,this.reversedDepth),this.projectionMatrixInverse.copy(this.projectionMatrix).invert()}toJSON(e){let t=super.toJSON(e);return t.object.fov=this.fov,t.object.zoom=this.zoom,t.object.near=this.near,t.object.far=this.far,t.object.focus=this.focus,t.object.aspect=this.aspect,this.view!==null&&(t.object.view=Object.assign({},this.view)),t.object.filmGauge=this.filmGauge,t.object.filmOffset=this.filmOffset,t}},E_=class extends x_{constructor(e=-1,t=1,n=1,r=-1,i=.1,a=2e3){super(),this.isOrthographicCamera=!0,this.type=`OrthographicCamera`,this.zoom=1,this.view=null,this.left=e,this.right=t,this.top=n,this.bottom=r,this.near=i,this.far=a,this.updateProjectionMatrix()}copy(e,t){return super.copy(e,t),this.left=e.left,this.right=e.right,this.top=e.top,this.bottom=e.bottom,this.near=e.near,this.far=e.far,this.zoom=e.zoom,this.view=e.view===null?null:Object.assign({},e.view),this}setViewOffset(e,t,n,r,i,a){this.view===null&&(this.view={enabled:!0,fullWidth:1,fullHeight:1,offsetX:0,offsetY:0,width:1,height:1}),this.view.enabled=!0,this.view.fullWidth=e,this.view.fullHeight=t,this.view.offsetX=n,this.view.offsetY=r,this.view.width=i,this.view.height=a,this.updateProjectionMatrix()}clearViewOffset(){this.view!==null&&(this.view.enabled=!1),this.updateProjectionMatrix()}updateProjectionMatrix(){let e=(this.right-this.left)/(2*this.zoom),t=(this.top-this.bottom)/(2*this.zoom),n=(this.right+this.left)/2,r=(this.top+this.bottom)/2,i=n-e,a=n+e,o=r+t,s=r-t;if(this.view!==null&&this.view.enabled){let e=(this.right-this.left)/this.view.fullWidth/this.zoom,t=(this.top-this.bottom)/this.view.fullHeight/this.zoom;i+=e*this.view.offsetX,a=i+e*this.view.width,o-=t*this.view.offsetY,s=o-t*this.view.height}this.projectionMatrix.makeOrthographic(i,a,o,s,this.near,this.far,this.coordinateSystem,this.reversedDepth),this.projectionMatrixInverse.copy(this.projectionMatrix).invert()}toJSON(e){let t=super.toJSON(e);return t.object.zoom=this.zoom,t.object.left=this.left,t.object.right=this.right,t.object.top=this.top,t.object.bottom=this.bottom,t.object.near=this.near,t.object.far=this.far,this.view!==null&&(t.object.view=Object.assign({},this.view)),t}},e1=class extends __{constructor(){super(new E_(-5,5,5,-5,.5,500)),this.isDirectionalLightShadow=!0}},t1=class extends f_{constructor(e,t){super(e,t),this.isDirectionalLight=!0,this.type=`DirectionalLight`,this.position.copy(vs.DEFAULT_UP),this.updateMatrix(),this.target=new vs,this.shadow=new e1}dispose(){super.dispose(),this.shadow.dispose()}copy(e,t){return super.copy(e,t),this.target=e.target.clone(),this.shadow=e.shadow.clone(),this}toJSON(e){let t=super.toJSON(e);return t.object.shadow=this.shadow.toJSON(),t.object.target=this.target.uuid,t}},n1=-90,r1=1,i1=class extends vs{constructor(e,t,n){super(),this.type=`CubeCamera`,this.renderTarget=n,this.coordinateSystem=null,this.activeMipmapLevel=0;let r=new T_(n1,r1,e,t);r.layers=this.layers,this.add(r);let i=new T_(n1,r1,e,t);i.layers=this.layers,this.add(i);let a=new T_(n1,r1,e,t);a.layers=this.layers,this.add(a);let o=new T_(n1,r1,e,t);o.layers=this.layers,this.add(o);let s=new T_(n1,r1,e,t);s.layers=this.layers,this.add(s);let c=new T_(n1,r1,e,t);c.layers=this.layers,this.add(c)}updateCoordinateSystem(){let e=this.coordinateSystem,t=this.children.concat(),[n,r,i,a,o,s]=t;for(let e of t)this.remove(e);if(e===2e3)n.up.set(0,1,0),n.lookAt(1,0,0),r.up.set(0,1,0),r.lookAt(-1,0,0),i.up.set(0,0,-1),i.lookAt(0,1,0),a.up.set(0,0,1),a.lookAt(0,-1,0),o.up.set(0,1,0),o.lookAt(0,0,1),s.up.set(0,1,0),s.lookAt(0,0,-1);else if(e===2001)n.up.set(0,-1,0),n.lookAt(-1,0,0),r.up.set(0,-1,0),r.lookAt(1,0,0),i.up.set(0,0,1),i.lookAt(0,1,0),a.up.set(0,0,-1),a.lookAt(0,-1,0),o.up.set(0,-1,0),o.lookAt(0,0,1),s.up.set(0,-1,0),s.lookAt(0,0,-1);else throw Error(`THREE.CubeCamera.updateCoordinateSystem(): Invalid coordinate system: `+e);for(let e of t)this.add(e),e.updateMatrixWorld()}update(e,t){this.parent===null&&this.updateMatrixWorld();let{renderTarget:n,activeMipmapLevel:r}=this;this.coordinateSystem!==e.coordinateSystem&&(this.coordinateSystem=e.coordinateSystem,this.updateCoordinateSystem());let[i,a,o,s,c,l]=this.children,u=e.getRenderTarget(),d=e.getActiveCubeFace(),f=e.getActiveMipmapLevel(),p=e.xr.enabled;e.xr.enabled=!1;let m=n.texture.mipmapsAutoUpdate;n.texture.mipmapsAutoUpdate=!1;let h=!1;h=e.isWebGLRenderer===!0?e.state.buffers.depth.getReversed():e.reversedDepthBuffer,e.setRenderTarget(n,0,r),h&&e.autoClear===!1&&e.clearDepth(),e.render(t,i),e.setRenderTarget(n,1,r),h&&e.autoClear===!1&&e.clearDepth(),e.render(t,a),e.setRenderTarget(n,2,r),h&&e.autoClear===!1&&e.clearDepth(),e.render(t,o),e.setRenderTarget(n,3,r),h&&e.autoClear===!1&&e.clearDepth(),e.render(t,s),e.setRenderTarget(n,4,r),h&&e.autoClear===!1&&e.clearDepth(),e.render(t,c),n.texture.mipmapsAutoUpdate=m,e.setRenderTarget(n,5,r),h&&e.autoClear===!1&&e.clearDepth(),e.render(t,l),e.setRenderTarget(u,d,f),e.xr.enabled=p,n.texture.needsPMREMUpdate=!0}},a1=class extends T_{constructor(e=[]){super(),this.isArrayCamera=!0,this.isMultiViewCamera=!1,this.cameras=e,this.perCameraFrustumCulled=!1}},o1=RegExp(`[\\[\\]\\.:\\/]`,`g`),s1=`[^\\[\\]\\.:\\/]`,c1=`((?:WC+[\\/:])*)`.replace(`WC`,s1),l1=`(?:\\.(WC+)(?:\\[(.+)\\])?)?`.replace(`WC`,s1),u1=`\\.(WC+)(?:\\[(.+)\\])?`.replace(`WC`,s1),d1=RegExp(`^`+c1+`([^\\[\\]:\\/]+)?`+l1+u1+`$`),f1=[`material`,`materials`,`bones`,`map`],p1=[`__proto__`,`constructor`,`prototype`],m1=class{constructor(e,t,n){let r=n||h1.parseTrackName(t);this._targetGroup=e,this._bindings=e.subscribe_(t,r)}getValue(e,t){this.bind();let n=this._targetGroup.nCachedObjects_,r=this._bindings[n];r!==void 0&&r.getValue(e,t)}setValue(e,t){let n=this._bindings;for(let r=this._targetGroup.nCachedObjects_,i=n.length;r!==i;++r)n[r].setValue(e,t)}bind(){let e=this._bindings;for(let t=this._targetGroup.nCachedObjects_,n=e.length;t!==n;++t)e[t].bind()}unbind(){let e=this._bindings;for(let t=this._targetGroup.nCachedObjects_,n=e.length;t!==n;++t)e[t].unbind()}},h1=class e{constructor(t,n,r){this.path=n,this.parsedPath=r||e.parseTrackName(n),this.node=e.findNode(t,this.parsedPath.nodeName),this.rootNode=t,this.getValue=this._getValue_unbound,this.setValue=this._setValue_unbound}static create(t,n,r){return t&&t.isAnimationObjectGroup?new e.Composite(t,n,r):new e(t,n,r)}static sanitizeNodeName(e){return e.replace(/\s/g,`_`).replace(o1,``)}static parseTrackName(e){let t=d1.exec(e);if(t===null)throw Error(`THREE.PropertyBinding: Cannot parse trackName: `+e);let n={nodeName:t[2],objectName:t[3],objectIndex:t[4],propertyName:t[5],propertyIndex:t[6]},r=n.nodeName&&n.nodeName.lastIndexOf(`.`);if(r!==void 0&&r!==-1){let e=n.nodeName.substring(r+1);f1.indexOf(e)!==-1&&(n.nodeName=n.nodeName.substring(0,r),n.objectName=e)}if(n.propertyName===null||n.propertyName.length===0)throw Error(`THREE.PropertyBinding: can not parse propertyName from trackName: `+e);return n}static findNode(e,t){if(t===void 0||t===``||t===`.`||t===-1||t===e.name||t===e.uuid)return e;if(e.skeleton){let n=e.skeleton.getBoneByName(t);if(n!==void 0)return n}if(e.children){let n=function(e){for(let r=0;r<e.length;r++){let i=e[r];if(i.name===t||i.uuid===t)return i;let a=n(i.children);if(a)return a}return null},r=n(e.children);if(r)return r}return null}_getValue_unavailable(){}_setValue_unavailable(){}_getValue_direct(e,t){e[t]=this.targetObject[this.propertyName]}_getValue_array(e,t){let n=this.resolvedProperty;for(let r=0,i=n.length;r!==i;++r)e[t++]=n[r]}_getValue_arrayElement(e,t){e[t]=this.resolvedProperty[this.propertyIndex]}_getValue_toArray(e,t){this.resolvedProperty.toArray(e,t)}_setValue_direct(e,t){this.targetObject[this.propertyName]=e[t]}_setValue_direct_setNeedsUpdate(e,t){this.targetObject[this.propertyName]=e[t],this.targetObject.needsUpdate=!0}_setValue_direct_setMatrixWorldNeedsUpdate(e,t){this.targetObject[this.propertyName]=e[t],this.targetObject.matrixWorldNeedsUpdate=!0}_setValue_array(e,t){let n=this.resolvedProperty;for(let r=0,i=n.length;r!==i;++r)n[r]=e[t++]}_setValue_array_setNeedsUpdate(e,t){let n=this.resolvedProperty;for(let r=0,i=n.length;r!==i;++r)n[r]=e[t++];this.targetObject.needsUpdate=!0}_setValue_array_setMatrixWorldNeedsUpdate(e,t){let n=this.resolvedProperty;for(let r=0,i=n.length;r!==i;++r)n[r]=e[t++];this.targetObject.matrixWorldNeedsUpdate=!0}_setValue_arrayElement(e,t){this.resolvedProperty[this.propertyIndex]=e[t]}_setValue_arrayElement_setNeedsUpdate(e,t){this.resolvedProperty[this.propertyIndex]=e[t],this.targetObject.needsUpdate=!0}_setValue_arrayElement_setMatrixWorldNeedsUpdate(e,t){this.resolvedProperty[this.propertyIndex]=e[t],this.targetObject.matrixWorldNeedsUpdate=!0}_setValue_fromArray(e,t){this.resolvedProperty.fromArray(e,t)}_setValue_fromArray_setNeedsUpdate(e,t){this.resolvedProperty.fromArray(e,t),this.targetObject.needsUpdate=!0}_setValue_fromArray_setMatrixWorldNeedsUpdate(e,t){this.resolvedProperty.fromArray(e,t),this.targetObject.matrixWorldNeedsUpdate=!0}_getValue_unbound(e,t){this.bind(),this.getValue(e,t)}_setValue_unbound(e,t){this.bind(),this.setValue(e,t)}bind(){let t=this.node,n=this.parsedPath,r=n.objectName,i=n.propertyName,a=n.propertyIndex;if(t||(t=e.findNode(this.rootNode,n.nodeName),this.node=t),this.getValue=this._getValue_unavailable,this.setValue=this._setValue_unavailable,!t){z(`PropertyBinding: No target node found for track: `+this.path+`.`);return}if(p1.includes(r)||p1.includes(n.objectIndex)||p1.includes(i)||p1.includes(a)){B(`PropertyBinding: Can not bind to unsafe property for track: `+this.path+`.`);return}if(r){let e=n.objectIndex;switch(r){case`materials`:if(!t.material){B(`PropertyBinding: Can not bind to material as node does not have a material.`,this);return}if(!t.material.materials){B(`PropertyBinding: Can not bind to material.materials as node.material does not have a materials array.`,this);return}t=t.material.materials;break;case`bones`:if(!t.skeleton){B(`PropertyBinding: Can not bind to bones as node does not have a skeleton.`,this);return}t=t.skeleton.bones;for(let n=0;n<t.length;n++)if(t[n].name===e){e=n;break}break;case`map`:if(`map`in t){t=t.map;break}if(!t.material){B(`PropertyBinding: Can not bind to material as node does not have a material.`,this);return}if(!t.material.map){B(`PropertyBinding: Can not bind to material.map as node.material does not have a map.`,this);return}t=t.material.map;break;default:if(t[r]===void 0){B(`PropertyBinding: Can not bind to objectName of node undefined.`,this);return}t=t[r]}if(e!==void 0){if(t[e]===void 0){B(`PropertyBinding: Trying to bind to objectIndex of objectName, but is undefined.`,this,t);return}t=t[e]}}let o=t[i];if(o===void 0){B(`PropertyBinding: Trying to update property for track: `+n.nodeName+`.`+i+` but it wasn't found.`,t);return}let s=this.Versioning.None;this.targetObject=t,t.isMaterial===!0?s=this.Versioning.NeedsUpdate:t.isObject3D===!0&&(s=this.Versioning.MatrixWorldNeedsUpdate);let c=this.BindingType.Direct;if(a!==void 0){if(i===`morphTargetInfluences`){if(!t.geometry){B(`PropertyBinding: Can not bind to morphTargetInfluences because node does not have a geometry.`,this);return}if(!t.geometry.morphAttributes){B(`PropertyBinding: Can not bind to morphTargetInfluences because node does not have a geometry.morphAttributes.`,this);return}t.morphTargetDictionary[a]!==void 0&&(a=t.morphTargetDictionary[a])}if(o[a]===void 0){B(`PropertyBinding: Trying to update property index for track: `+this.path+` but it wasn't found.`,t);return}c=this.BindingType.ArrayElement,this.resolvedProperty=o,this.propertyIndex=a}else o.fromArray!==void 0&&o.toArray!==void 0?(c=this.BindingType.HasFromToArray,this.resolvedProperty=o):Array.isArray(o)?(c=this.BindingType.EntireArray,this.resolvedProperty=o):this.propertyName=i;this.getValue=this.GetterByBindingType[c],this.setValue=this.SetterByBindingTypeAndVersioning[c][s]}unbind(){this.node=null,this.getValue=this._getValue_unbound,this.setValue=this._setValue_unbound}};h1.Composite=m1,h1.prototype.BindingType={Direct:0,EntireArray:1,ArrayElement:2,HasFromToArray:3},h1.prototype.Versioning={None:0,NeedsUpdate:1,MatrixWorldNeedsUpdate:2},h1.prototype.GetterByBindingType=[h1.prototype._getValue_direct,h1.prototype._getValue_array,h1.prototype._getValue_arrayElement,h1.prototype._getValue_toArray],h1.prototype.SetterByBindingTypeAndVersioning=[[h1.prototype._setValue_direct,h1.prototype._setValue_direct_setNeedsUpdate,h1.prototype._setValue_direct_setMatrixWorldNeedsUpdate],[h1.prototype._setValue_array,h1.prototype._setValue_array_setNeedsUpdate,h1.prototype._setValue_array_setMatrixWorldNeedsUpdate],[h1.prototype._setValue_arrayElement,h1.prototype._setValue_arrayElement_setNeedsUpdate,h1.prototype._setValue_arrayElement_setMatrixWorldNeedsUpdate],[h1.prototype._setValue_fromArray,h1.prototype._setValue_fromArray_setNeedsUpdate,h1.prototype._setValue_fromArray_setMatrixWorldNeedsUpdate]],class{static{this.prototype.isMatrix2=!0}constructor(e,t,n,r){this.elements=[1,0,0,1],e!==void 0&&this.set(e,t,n,r)}identity(){return this.set(1,0,0,1),this}fromArray(e,t=0){for(let n=0;n<4;n++)this.elements[n]=e[n+t];return this}set(e,t,n,r){let i=this.elements;return i[0]=e,i[2]=t,i[1]=n,i[3]=r,this}};function g1(e,t,n,r){let i=_1(r);switch(n){case _n:return e*t;case Sn:case Cn:return e*t/i.components*i.byteLength;case wn:case Tn:return e*t*2/i.components*i.byteLength;case vn:return e*t*3/i.components*i.byteLength;case yn:case En:return e*t*4/i.components*i.byteLength;case er:case tr:return Math.floor((e+3)/4)*Math.floor((t+3)/4)*8;case nr:case rr:return Math.floor((e+3)/4)*Math.floor((t+3)/4)*16;case ar:case sr:return Math.max(e,16)*Math.max(t,8)/4;case ir:case or:return Math.max(e,8)*Math.max(t,8)/2;case cr:case lr:case dr:case fr:return Math.floor((e+3)/4)*Math.floor((t+3)/4)*8;case ur:case pr:case mr:case hr:return Math.floor((e+3)/4)*Math.floor((t+3)/4)*16;case gr:return Math.floor((e+4)/5)*Math.floor((t+3)/4)*16;case _r:return Math.floor((e+4)/5)*Math.floor((t+4)/5)*16;case vr:return Math.floor((e+5)/6)*Math.floor((t+4)/5)*16;case yr:return Math.floor((e+5)/6)*Math.floor((t+5)/6)*16;case br:return Math.floor((e+7)/8)*Math.floor((t+4)/5)*16;case xr:return Math.floor((e+7)/8)*Math.floor((t+5)/6)*16;case Sr:return Math.floor((e+7)/8)*Math.floor((t+7)/8)*16;case Cr:return Math.floor((e+9)/10)*Math.floor((t+4)/5)*16;case wr:return Math.floor((e+9)/10)*Math.floor((t+5)/6)*16;case Tr:return Math.floor((e+9)/10)*Math.floor((t+7)/8)*16;case Er:return Math.floor((e+9)/10)*Math.floor((t+9)/10)*16;case ei:return Math.floor((e+11)/12)*Math.floor((t+9)/10)*16;case ti:return Math.floor((e+11)/12)*Math.floor((t+11)/12)*16;case ni:case ri:case ii:return Math.ceil(e/4)*Math.ceil(t/4)*16;case ai:case oi:return Math.ceil(e/4)*Math.ceil(t/4)*8;case si:case ci:return Math.ceil(e/4)*Math.ceil(t/4)*16}throw Error(`Unable to determine texture byte length for ${n} format.`)}function _1(e){switch(e){case rn:case an:return{byteLength:1,components:1};case sn:case on:case dn:return{byteLength:2,components:1};case fn:case pn:return{byteLength:2,components:4};case ln:case cn:case un:return{byteLength:4,components:1};case hn:case gn:return{byteLength:4,components:3}}throw Error(`THREE.TextureUtils: Unknown texture type ${e}.`)}typeof __THREE_DEVTOOLS__<`u`&&__THREE_DEVTOOLS__.dispatchEvent(new CustomEvent(`register`,{detail:{revision:`188`}})),typeof window<`u`&&(window.__THREE__?z(`WARNING: Multiple instances of Three.js being imported.`):window.__THREE__=`188`);function v1(){let e=null,t=!1,n=null,r=null;function i(t,a){r=e.requestAnimationFrame(i),n(t,a)}return{start:function(){t!==!0&&n!==null&&e!==null&&(r=e.requestAnimationFrame(i),t=!0)},stop:function(){e!==null&&e.cancelAnimationFrame(r),t=!1},setAnimationLoop:function(e){n=e},setContext:function(t){e=t}}}function y1(e){let t=new WeakMap;function n(t,n){let r=t.array,i=t.usage,a=r.byteLength,o=e.createBuffer(),s;if(e.bindBuffer(n,o),e.bufferData(n,r,i),t.onUploadCallback(),r instanceof Float32Array)s=e.FLOAT;else if(typeof Float16Array<`u`&&r instanceof Float16Array)s=e.HALF_FLOAT;else if(r instanceof Uint16Array)s=e.UNSIGNED_SHORT;else if(r instanceof Int16Array)s=e.SHORT;else if(r instanceof Uint32Array)s=e.UNSIGNED_INT;else if(r instanceof Int32Array)s=e.INT;else if(r instanceof Int8Array)s=e.BYTE;else if(r instanceof Uint8Array)s=e.UNSIGNED_BYTE;else if(r instanceof Uint8ClampedArray)s=e.UNSIGNED_BYTE;else throw Error(`THREE.WebGLAttributes: Unsupported buffer data format: `+r);return{buffer:o,type:s,bytesPerElement:r.BYTES_PER_ELEMENT,version:t.version,size:a}}function r(t,n,r){let a=n.array,o=n.updateRanges;if(e.bindBuffer(r,t),o.length===0)e.bufferSubData(r,0,a);else{o.sort(i);let t=0;for(let e=1;e<o.length;e++){let n=o[t],r=o[e];r.start<=n.start+n.count+1?n.count=Math.max(n.count,r.start+r.count-n.start):(++t,o[t]=r)}o.length=t+1;for(let t=0,n=o.length;t<n;t++){let n=o[t];e.bufferSubData(r,n.start*a.BYTES_PER_ELEMENT,a,n.start,n.count)}n.clearUpdateRanges()}n.onUploadCallback()}function i(e,t){return e.start-t.start}return{get:function(e){return e.isInterleavedBufferAttribute&&(e=e.data),t.get(e)},remove:function(n){n.isInterleavedBufferAttribute&&(n=n.data);let r=t.get(n);r&&(e.deleteBuffer(r.buffer),t.delete(n))},update:function(e,i){if(e.isInterleavedBufferAttribute&&(e=e.data),e.isGLBufferAttribute){let n=t.get(e);(!n||n.version<e.version)&&t.set(e,{buffer:e.buffer,type:e.type,bytesPerElement:e.elementSize,version:e.version});return}let a=t.get(e);if(a===void 0)t.set(e,n(e,i));else if(a.version<e.version){if(a.size!==e.array.byteLength)throw Error(`THREE.WebGLAttributes: The size of the buffer attribute's array buffer does not match the original size. Resizing buffer attributes is not supported.`);r(a.buffer,e,i),a.version=e.version}}}}var q={alphahash_fragment:`#ifdef USE_ALPHAHASH
	if ( diffuseColor.a < getAlphaHashThreshold( vPosition ) ) discard;
#endif`,alphahash_pars_fragment:`#ifdef USE_ALPHAHASH
	const float ALPHA_HASH_SCALE = 0.05;
	float hash2D( vec2 value ) {
		return fract( 1.0e4 * sin( 17.0 * value.x + 0.1 * value.y ) * ( 0.1 + abs( sin( 13.0 * value.y + value.x ) ) ) );
	}
	float hash3D( vec3 value ) {
		return hash2D( vec2( hash2D( value.xy ), value.z ) );
	}
	float getAlphaHashThreshold( vec3 position ) {
		float maxDeriv = max(
			length( dFdx( position.xyz ) ),
			length( dFdy( position.xyz ) )
		);
		float pixScale = 1.0 / ( ALPHA_HASH_SCALE * maxDeriv );
		vec2 pixScales = vec2(
			exp2( floor( log2( pixScale ) ) ),
			exp2( ceil( log2( pixScale ) ) )
		);
		vec2 alpha = vec2(
			hash3D( floor( pixScales.x * position.xyz ) ),
			hash3D( floor( pixScales.y * position.xyz ) )
		);
		float lerpFactor = fract( log2( pixScale ) );
		float x = ( 1.0 - lerpFactor ) * alpha.x + lerpFactor * alpha.y;
		float a = min( lerpFactor, 1.0 - lerpFactor );
		vec3 cases = vec3(
			x * x / ( 2.0 * a * ( 1.0 - a ) ),
			( x - 0.5 * a ) / ( 1.0 - a ),
			1.0 - ( ( 1.0 - x ) * ( 1.0 - x ) / ( 2.0 * a * ( 1.0 - a ) ) )
		);
		float threshold = ( x < ( 1.0 - a ) )
			? ( ( x < a ) ? cases.x : cases.y )
			: cases.z;
		return clamp( threshold , 1.0e-6, 1.0 );
	}
#endif`,alphamap_fragment:`#ifdef USE_ALPHAMAP
	diffuseColor.a *= texture2D( alphaMap, vAlphaMapUv ).g;
#endif`,alphamap_pars_fragment:`#ifdef USE_ALPHAMAP
	uniform sampler2D alphaMap;
#endif`,alphatest_fragment:`#ifdef USE_ALPHATEST
	#ifdef ALPHA_TO_COVERAGE
	diffuseColor.a = smoothstep( alphaTest, alphaTest + fwidth( diffuseColor.a ), diffuseColor.a );
	if ( diffuseColor.a == 0.0 ) discard;
	#else
	if ( diffuseColor.a < alphaTest ) discard;
	#endif
#endif`,alphatest_pars_fragment:`#ifdef USE_ALPHATEST
	uniform float alphaTest;
#endif`,aomap_fragment:`#ifdef USE_AOMAP
	float ambientOcclusion = ( texture2D( aoMap, vAoMapUv ).r - 1.0 ) * aoMapIntensity + 1.0;
	#if defined( STANDARD )
		reflectedLight.indirectDiffuse *= computeMultiBounceOcclusion( ambientOcclusion, material.diffuseContribution );
	#else
		reflectedLight.indirectDiffuse *= ambientOcclusion;
	#endif
	#if defined( USE_CLEARCOAT ) 
		clearcoatSpecularIndirect *= computeSpecularOcclusion( saturate( dot( geometryClearcoatNormal, geometryViewDir ) ), ambientOcclusion, material.clearcoatRoughness );
	#endif
	#if defined( USE_SHEEN ) 
		sheenSpecularIndirect *= ambientOcclusion;
	#endif
	#if defined( STANDARD )
		float dotNV = saturate( dot( geometryNormal, geometryViewDir ) );
		float specularOcclusion = computeSpecularOcclusion( dotNV, ambientOcclusion, material.roughness );
		reflectedLight.indirectSpecular *= computeMultiBounceOcclusion( specularOcclusion, material.specularColorBlended );
	#endif
#endif`,aomap_pars_fragment:`#ifdef USE_AOMAP
	uniform sampler2D aoMap;
	uniform float aoMapIntensity;
#endif`,batching_pars_vertex:`#ifdef USE_BATCHING
	#if ! defined( GL_ANGLE_multi_draw )
	#define gl_DrawID _gl_DrawID
	uniform int _gl_DrawID;
	#endif
	uniform highp sampler2D batchingTexture;
	uniform highp usampler2D batchingIdTexture;
	mat4 getBatchingMatrix( const in float i ) {
		int size = textureSize( batchingTexture, 0 ).x;
		int j = int( i ) * 4;
		int x = j % size;
		int y = j / size;
		vec4 v1 = texelFetch( batchingTexture, ivec2( x, y ), 0 );
		vec4 v2 = texelFetch( batchingTexture, ivec2( x + 1, y ), 0 );
		vec4 v3 = texelFetch( batchingTexture, ivec2( x + 2, y ), 0 );
		vec4 v4 = texelFetch( batchingTexture, ivec2( x + 3, y ), 0 );
		return mat4( v1, v2, v3, v4 );
	}
	float getIndirectIndex( const in int i ) {
		int size = textureSize( batchingIdTexture, 0 ).x;
		int x = i % size;
		int y = i / size;
		return float( texelFetch( batchingIdTexture, ivec2( x, y ), 0 ).r );
	}
#endif
#ifdef USE_BATCHING_COLOR
	uniform sampler2D batchingColorTexture;
	vec4 getBatchingColor( const in float i ) {
		int size = textureSize( batchingColorTexture, 0 ).x;
		int j = int( i );
		int x = j % size;
		int y = j / size;
		return texelFetch( batchingColorTexture, ivec2( x, y ), 0 );
	}
#endif`,batching_vertex:`#ifdef USE_BATCHING
	mat4 batchingMatrix = getBatchingMatrix( getIndirectIndex( gl_DrawID ) );
#endif`,begin_vertex:`vec3 transformed = vec3( position );
#ifdef USE_ALPHAHASH
	vPosition = vec3( position );
#endif`,beginnormal_vertex:`vec3 objectNormal = vec3( normal );
#ifdef USE_TANGENT
	vec3 objectTangent = vec3( tangent.xyz );
#endif`,bsdfs:`float G_BlinnPhong_Implicit( ) {
	return 0.25;
}
float D_BlinnPhong( const in float shininess, const in float dotNH ) {
	return RECIPROCAL_PI * ( shininess * 0.5 + 1.0 ) * pow( dotNH, shininess );
}
vec3 BRDF_BlinnPhong( const in vec3 lightDir, const in vec3 viewDir, const in vec3 normal, const in vec3 specularColor, const in float shininess ) {
	vec3 halfDir = normalize( lightDir + viewDir );
	float dotNH = saturate( dot( normal, halfDir ) );
	float dotVH = saturate( dot( viewDir, halfDir ) );
	vec3 F = F_Schlick( specularColor, 1.0, dotVH );
	float G = G_BlinnPhong_Implicit( );
	float D = D_BlinnPhong( shininess, dotNH );
	return F * ( G * D );
} // validated`,iridescence_fragment:`#ifdef USE_IRIDESCENCE
	const mat3 XYZ_TO_REC709 = mat3(
		 3.2404542, -0.9692660,  0.0556434,
		-1.5371385,  1.8760108, -0.2040259,
		-0.4985314,  0.0415560,  1.0572252
	);
	vec3 Fresnel0ToIor( vec3 fresnel0 ) {
		vec3 sqrtF0 = sqrt( fresnel0 );
		return ( vec3( 1.0 ) + sqrtF0 ) / ( vec3( 1.0 ) - sqrtF0 );
	}
	vec3 IorToFresnel0( vec3 transmittedIor, float incidentIor ) {
		return pow2( ( transmittedIor - vec3( incidentIor ) ) / ( transmittedIor + vec3( incidentIor ) ) );
	}
	float IorToFresnel0( float transmittedIor, float incidentIor ) {
		return pow2( ( transmittedIor - incidentIor ) / ( transmittedIor + incidentIor ));
	}
	vec3 evalSensitivity( float OPD, vec3 shift ) {
		float phase = 2.0 * PI * OPD * 1.0e-9;
		vec3 val = vec3( 5.4856e-13, 4.4201e-13, 5.2481e-13 );
		vec3 pos = vec3( 1.6810e+06, 1.7953e+06, 2.2084e+06 );
		vec3 var = vec3( 4.3278e+09, 9.3046e+09, 6.6121e+09 );
		vec3 xyz = val * sqrt( 2.0 * PI * var ) * cos( pos * phase + shift ) * exp( - pow2( phase ) * var );
		xyz.x += 9.7470e-14 * sqrt( 2.0 * PI * 4.5282e+09 ) * cos( 2.2399e+06 * phase + shift[ 0 ] ) * exp( - 4.5282e+09 * pow2( phase ) );
		xyz /= 1.0685e-7;
		vec3 rgb = XYZ_TO_REC709 * xyz;
		return rgb;
	}
	vec3 evalIridescence( float outsideIOR, float eta2, float cosTheta1, float thinFilmThickness, vec3 baseF0 ) {
		vec3 I;
		float iridescenceIOR = mix( outsideIOR, eta2, smoothstep( 0.0, 0.03, thinFilmThickness ) );
		float sinTheta2Sq = pow2( outsideIOR / iridescenceIOR ) * ( 1.0 - pow2( cosTheta1 ) );
		float cosTheta2Sq = 1.0 - sinTheta2Sq;
		if ( cosTheta2Sq < 0.0 ) {
			return vec3( 1.0 );
		}
		float cosTheta2 = sqrt( cosTheta2Sq );
		float R0 = IorToFresnel0( iridescenceIOR, outsideIOR );
		float R12 = F_Schlick( R0, 1.0, cosTheta1 );
		float T121 = 1.0 - R12;
		float phi12 = 0.0;
		if ( iridescenceIOR < outsideIOR ) phi12 = PI;
		float phi21 = PI - phi12;
		vec3 baseIOR = Fresnel0ToIor( clamp( baseF0, 0.0, 0.9999 ) );		vec3 R1 = IorToFresnel0( baseIOR, iridescenceIOR );
		vec3 R23 = F_Schlick( R1, 1.0, cosTheta2 );
		vec3 phi23 = vec3( 0.0 );
		if ( baseIOR[ 0 ] < iridescenceIOR ) phi23[ 0 ] = PI;
		if ( baseIOR[ 1 ] < iridescenceIOR ) phi23[ 1 ] = PI;
		if ( baseIOR[ 2 ] < iridescenceIOR ) phi23[ 2 ] = PI;
		float OPD = 2.0 * iridescenceIOR * thinFilmThickness * cosTheta2;
		vec3 phi = vec3( phi21 ) + phi23;
		vec3 R123 = clamp( R12 * R23, 1e-5, 0.9999 );
		vec3 r123 = sqrt( R123 );
		vec3 Rs = pow2( T121 ) * R23 / ( vec3( 1.0 ) - R123 );
		vec3 C0 = R12 + Rs;
		I = C0;
		vec3 Cm = Rs - T121;
		for ( int m = 1; m <= 2; ++ m ) {
			Cm *= r123;
			vec3 Sm = 2.0 * evalSensitivity( float( m ) * OPD, float( m ) * phi );
			I += Cm * Sm;
		}
		return max( I, vec3( 0.0 ) );
	}
#endif`,bumpmap_pars_fragment:`#ifdef USE_BUMPMAP
	uniform sampler2D bumpMap;
	uniform float bumpScale;
	vec2 dHdxy_fwd() {
		vec2 dSTdx = dFdx( vBumpMapUv );
		vec2 dSTdy = dFdy( vBumpMapUv );
		float Hll = bumpScale * texture2D( bumpMap, vBumpMapUv ).x;
		float dBx = bumpScale * texture2D( bumpMap, vBumpMapUv + dSTdx ).x - Hll;
		float dBy = bumpScale * texture2D( bumpMap, vBumpMapUv + dSTdy ).x - Hll;
		return vec2( dBx, dBy );
	}
	vec3 perturbNormalArb( vec3 surf_pos, vec3 surf_norm, vec2 dHdxy, float faceDirection ) {
		vec3 vSigmaX = normalize( dFdx( surf_pos.xyz ) );
		vec3 vSigmaY = normalize( dFdy( surf_pos.xyz ) );
		vec3 vN = surf_norm;
		vec3 R1 = cross( vSigmaY, vN );
		vec3 R2 = cross( vN, vSigmaX );
		float fDet = dot( vSigmaX, R1 ) * faceDirection;
		vec3 vGrad = sign( fDet ) * ( dHdxy.x * R1 + dHdxy.y * R2 );
		return normalize( abs( fDet ) * surf_norm - vGrad );
	}
#endif`,clipping_planes_fragment:`#if NUM_CLIPPING_PLANES > 0
	vec4 plane;
	#ifdef ALPHA_TO_COVERAGE
		float distanceToPlane, distanceGradient;
		float clipOpacity = 1.0;
		#pragma unroll_loop_start
		for ( int i = 0; i < UNION_CLIPPING_PLANES; i ++ ) {
			plane = clippingPlanes[ i ];
			distanceToPlane = - dot( vClipPosition, plane.xyz ) + plane.w;
			distanceGradient = fwidth( distanceToPlane ) / 2.0;
			clipOpacity *= smoothstep( - distanceGradient, distanceGradient, distanceToPlane );
			if ( clipOpacity == 0.0 ) discard;
		}
		#pragma unroll_loop_end
		#if UNION_CLIPPING_PLANES < NUM_CLIPPING_PLANES
			float unionClipOpacity = 1.0;
			#pragma unroll_loop_start
			for ( int i = UNION_CLIPPING_PLANES; i < NUM_CLIPPING_PLANES; i ++ ) {
				plane = clippingPlanes[ i ];
				distanceToPlane = - dot( vClipPosition, plane.xyz ) + plane.w;
				distanceGradient = fwidth( distanceToPlane ) / 2.0;
				unionClipOpacity *= 1.0 - smoothstep( - distanceGradient, distanceGradient, distanceToPlane );
			}
			#pragma unroll_loop_end
			clipOpacity *= 1.0 - unionClipOpacity;
		#endif
		diffuseColor.a *= clipOpacity;
		if ( diffuseColor.a == 0.0 ) discard;
	#else
		#pragma unroll_loop_start
		for ( int i = 0; i < UNION_CLIPPING_PLANES; i ++ ) {
			plane = clippingPlanes[ i ];
			if ( dot( vClipPosition, plane.xyz ) > plane.w ) discard;
		}
		#pragma unroll_loop_end
		#if UNION_CLIPPING_PLANES < NUM_CLIPPING_PLANES
			bool clipped = true;
			#pragma unroll_loop_start
			for ( int i = UNION_CLIPPING_PLANES; i < NUM_CLIPPING_PLANES; i ++ ) {
				plane = clippingPlanes[ i ];
				clipped = ( dot( vClipPosition, plane.xyz ) > plane.w ) && clipped;
			}
			#pragma unroll_loop_end
			if ( clipped ) discard;
		#endif
	#endif
#endif`,clipping_planes_pars_fragment:`#if NUM_CLIPPING_PLANES > 0
	varying vec3 vClipPosition;
	uniform vec4 clippingPlanes[ NUM_CLIPPING_PLANES ];
#endif`,clipping_planes_pars_vertex:`#if NUM_CLIPPING_PLANES > 0
	varying vec3 vClipPosition;
#endif`,clipping_planes_vertex:`#if NUM_CLIPPING_PLANES > 0
	vClipPosition = - mvPosition.xyz;
#endif`,color_fragment:`#if defined( USE_COLOR ) || defined( USE_COLOR_ALPHA )
	diffuseColor *= vColor;
#endif`,color_pars_fragment:`#if defined( USE_COLOR ) || defined( USE_COLOR_ALPHA )
	varying vec4 vColor;
#endif`,color_pars_vertex:`#if defined( USE_COLOR ) || defined( USE_COLOR_ALPHA ) || defined( USE_INSTANCING_COLOR ) || defined( USE_BATCHING_COLOR )
	varying vec4 vColor;
#endif`,color_vertex:`#if defined( USE_COLOR ) || defined( USE_COLOR_ALPHA ) || defined( USE_INSTANCING_COLOR ) || defined( USE_BATCHING_COLOR )
	vColor = vec4( 1.0 );
#endif
#ifdef USE_COLOR_ALPHA
	vColor *= color;
#elif defined( USE_COLOR )
	vColor.rgb *= color;
#endif
#ifdef USE_INSTANCING_COLOR
	vColor.rgb *= instanceColor.rgb;
#endif
#ifdef USE_BATCHING_COLOR
	vColor *= getBatchingColor( getIndirectIndex( gl_DrawID ) );
#endif`,common:`#define PI 3.141592653589793
#define PI2 6.283185307179586
#define PI_HALF 1.5707963267948966
#define RECIPROCAL_PI 0.3183098861837907
#define RECIPROCAL_PI2 0.15915494309189535
#define EPSILON 1e-6
#ifndef saturate
#define saturate( a ) clamp( a, 0.0, 1.0 )
#endif
#define whiteComplement( a ) ( 1.0 - saturate( a ) )
float pow2( const in float x ) { return x*x; }
vec3 pow2( const in vec3 x ) { return x*x; }
float pow3( const in float x ) { return x*x*x; }
float pow4( const in float x ) { float x2 = x*x; return x2*x2; }
float max3( const in vec3 v ) { return max( max( v.x, v.y ), v.z ); }
float average( const in vec3 v ) { return dot( v, vec3( 0.3333333 ) ); }
highp float rand( const in vec2 uv ) {
	const highp float a = 12.9898, b = 78.233, c = 43758.5453;
	highp float dt = dot( uv.xy, vec2( a,b ) ), sn = mod( dt, PI );
	return fract( sin( sn ) * c );
}
#ifdef HIGH_PRECISION
	float precisionSafeLength( vec3 v ) { return length( v ); }
#else
	float precisionSafeLength( vec3 v ) {
		float maxComponent = max3( abs( v ) );
		return length( v / maxComponent ) * maxComponent;
	}
#endif
struct IncidentLight {
	vec3 color;
	vec3 direction;
	bool visible;
};
struct ReflectedLight {
	vec3 directDiffuse;
	vec3 directSpecular;
	vec3 indirectDiffuse;
	vec3 indirectSpecular;
};
#ifdef USE_ALPHAHASH
	varying vec3 vPosition;
#endif
vec3 transformDirection( in vec3 dir, in mat4 matrix ) {
	return normalize( ( matrix * vec4( dir, 0.0 ) ).xyz );
}
#define inverseTransformDirection transformDirectionByInverseViewMatrix
vec3 transformNormalByInverseViewMatrix( in vec3 normal, in mat4 viewMatrix ) {
	return normalize( ( vec4( normal, 0.0 ) * viewMatrix ).xyz );
}
vec3 transformDirectionByInverseViewMatrix( in vec3 dir, in mat4 viewMatrix ) {
	return normalize( ( vec4( dir, 0.0 ) * viewMatrix ).xyz );
}
bool isPerspectiveMatrix( mat4 m ) {
	return m[ 2 ][ 3 ] == - 1.0;
}
vec2 equirectUv( in vec3 dir ) {
	float u = atan( dir.z, dir.x ) * RECIPROCAL_PI2 + 0.5;
	float v = asin( clamp( dir.y, - 1.0, 1.0 ) ) * RECIPROCAL_PI + 0.5;
	return vec2( u, v );
}
vec3 BRDF_Lambert( const in vec3 diffuseColor ) {
	return RECIPROCAL_PI * diffuseColor;
}
vec3 F_Schlick( const in vec3 f0, const in float f90, const in float dotVH ) {
	float fresnel = exp2( ( - 5.55473 * dotVH - 6.98316 ) * dotVH );
	return f0 * ( 1.0 - fresnel ) + ( f90 * fresnel );
}
float F_Schlick( const in float f0, const in float f90, const in float dotVH ) {
	float fresnel = exp2( ( - 5.55473 * dotVH - 6.98316 ) * dotVH );
	return f0 * ( 1.0 - fresnel ) + ( f90 * fresnel );
} // validated`,defaultnormal_vertex:`vec3 transformedNormal = objectNormal;
#ifdef USE_TANGENT
	vec3 transformedTangent = objectTangent;
#endif
#ifdef USE_BATCHING
	mat3 bm = mat3( batchingMatrix );
	transformedNormal /= vec3( dot( bm[ 0 ], bm[ 0 ] ), dot( bm[ 1 ], bm[ 1 ] ), dot( bm[ 2 ], bm[ 2 ] ) );
	transformedNormal = bm * transformedNormal;
	#ifdef USE_TANGENT
		transformedTangent = bm * transformedTangent;
	#endif
#endif
#ifdef USE_INSTANCING
	mat3 im = mat3( instanceMatrix );
	transformedNormal /= vec3( dot( im[ 0 ], im[ 0 ] ), dot( im[ 1 ], im[ 1 ] ), dot( im[ 2 ], im[ 2 ] ) );
	transformedNormal = im * transformedNormal;
	#ifdef USE_TANGENT
		transformedTangent = im * transformedTangent;
	#endif
#endif
transformedNormal = normalMatrix * transformedNormal;
#ifdef FLIP_SIDED
	transformedNormal = - transformedNormal;
#endif
#ifdef USE_TANGENT
	transformedTangent = ( modelViewMatrix * vec4( transformedTangent, 0.0 ) ).xyz;
#endif`,displacementmap_pars_vertex:`#ifdef USE_DISPLACEMENTMAP
	uniform sampler2D displacementMap;
	uniform float displacementScale;
	uniform float displacementBias;
#endif`,displacementmap_vertex:`#ifdef USE_DISPLACEMENTMAP
	transformed += normalize( objectNormal ) * ( texture2D( displacementMap, vDisplacementMapUv ).x * displacementScale + displacementBias );
#endif`,emissivemap_fragment:`#ifdef USE_EMISSIVEMAP
	vec4 emissiveColor = texture2D( emissiveMap, vEmissiveMapUv );
	#ifdef DECODE_VIDEO_TEXTURE_EMISSIVE
		emissiveColor = sRGBTransferEOTF( emissiveColor );
	#endif
	totalEmissiveRadiance *= emissiveColor.rgb;
#endif`,emissivemap_pars_fragment:`#ifdef USE_EMISSIVEMAP
	uniform sampler2D emissiveMap;
#endif`,colorspace_fragment:`gl_FragColor = linearToOutputTexel( gl_FragColor );`,colorspace_pars_fragment:`vec4 LinearTransferOETF( in vec4 value ) {
	return value;
}
vec4 sRGBTransferEOTF( in vec4 value ) {
	return vec4( mix( pow( value.rgb * 0.9478672986 + vec3( 0.0521327014 ), vec3( 2.4 ) ), value.rgb * 0.0773993808, vec3( lessThanEqual( value.rgb, vec3( 0.04045 ) ) ) ), value.a );
}
vec4 sRGBTransferOETF( in vec4 value ) {
	return vec4( mix( pow( value.rgb, vec3( 0.41666 ) ) * 1.055 - vec3( 0.055 ), value.rgb * 12.92, vec3( lessThanEqual( value.rgb, vec3( 0.0031308 ) ) ) ), value.a );
}`,envmap_fragment:`#ifdef USE_ENVMAP
	#ifdef ENV_WORLDPOS
		vec3 cameraToFrag;
		if ( isOrthographic ) {
			cameraToFrag = normalize( vec3( - viewMatrix[ 0 ][ 2 ], - viewMatrix[ 1 ][ 2 ], - viewMatrix[ 2 ][ 2 ] ) );
		} else {
			cameraToFrag = normalize( vWorldPosition - cameraPosition );
		}
		vec3 worldNormal = transformNormalByInverseViewMatrix( normal, viewMatrix );
		#ifdef ENVMAP_MODE_REFLECTION
			vec3 reflectVec = reflect( cameraToFrag, worldNormal );
		#else
			vec3 reflectVec = refract( cameraToFrag, worldNormal, refractionRatio );
		#endif
	#else
		vec3 reflectVec = vReflect;
	#endif
	#ifdef ENVMAP_TYPE_CUBE
		vec4 envColor = textureCube( envMap, envMapRotation * reflectVec );
		#ifdef ENVMAP_BLENDING_MULTIPLY
			outgoingLight = mix( outgoingLight, outgoingLight * envColor.xyz, specularStrength * reflectivity );
		#elif defined( ENVMAP_BLENDING_MIX )
			outgoingLight = mix( outgoingLight, envColor.xyz, specularStrength * reflectivity );
		#elif defined( ENVMAP_BLENDING_ADD )
			outgoingLight += envColor.xyz * specularStrength * reflectivity;
		#endif
	#endif
#endif`,envmap_common_pars_fragment:`#ifdef USE_ENVMAP
	uniform float envMapIntensity;
	uniform mat3 envMapRotation;
	uniform samplerCube envMap;
	#ifdef ENVMAP_TYPE_PMREM
		float roughnessToMip( const in float roughness ) {
			float r = clamp( roughness, 0.0, 1.0 );
			return ENVMAP_MAX_LOD * r * ( 2.0 - r );
		}
	#endif
#endif`,envmap_pars_fragment:`#ifdef USE_ENVMAP
	uniform float reflectivity;
	#if defined( USE_BUMPMAP ) || defined( USE_NORMALMAP ) || defined( PHONG ) || defined( LAMBERT )
		#define ENV_WORLDPOS
	#endif
	#ifdef ENV_WORLDPOS
		varying vec3 vWorldPosition;
		uniform float refractionRatio;
	#else
		varying vec3 vReflect;
	#endif
#endif`,envmap_pars_vertex:`#ifdef USE_ENVMAP
	#if defined( USE_BUMPMAP ) || defined( USE_NORMALMAP ) || defined( PHONG ) || defined( LAMBERT )
		#define ENV_WORLDPOS
	#endif
	#ifdef ENV_WORLDPOS
		
		varying vec3 vWorldPosition;
	#else
		varying vec3 vReflect;
		uniform float refractionRatio;
	#endif
#endif`,envmap_physical_pars_fragment:`#ifdef USE_ANISOTROPY
	vec3 getAnisotropyBentNormal( const in vec3 viewDir, const in vec3 normal, const in float roughness, const in vec3 bitangent, const in float anisotropy ) {
		vec3 bentNormal = cross( bitangent, viewDir );
		bentNormal = normalize( cross( bentNormal, bitangent ) );
		return normalize( mix( bentNormal, normal, pow2( pow2( 1.0 - anisotropy * ( 1.0 - roughness ) ) ) ) );
	}
#endif
#ifdef USE_ENVMAP
	vec3 getIBLIrradiance( const in vec3 normal ) {
		#ifdef ENVMAP_TYPE_PMREM
			vec3 worldNormal = transformNormalByInverseViewMatrix( normal, viewMatrix );
			vec4 envMapColor = textureLod( envMap, envMapRotation * worldNormal, ENVMAP_MAX_LOD );
			return PI * envMapColor.rgb * envMapIntensity;
		#else
			return vec3( 0.0 );
		#endif
	}
	vec3 getIBLRadiance( const in vec3 viewDir, const in vec3 normal, const in float roughness ) {
		#ifdef ENVMAP_TYPE_PMREM
			vec3 reflectVec = reflect( - viewDir, normal );
			reflectVec = normalize( mix( reflectVec, normal, pow4( roughness ) ) );
			reflectVec = transformDirectionByInverseViewMatrix( reflectVec, viewMatrix );
			vec4 envMapColor = textureLod( envMap, envMapRotation * reflectVec, roughnessToMip( roughness ) );
			return envMapColor.rgb * envMapIntensity;
		#else
			return vec3( 0.0 );
		#endif
	}
	#ifdef USE_RETROREFLECTION
		vec3 getIBLRetroRadiance( const in vec3 viewDir, const in vec3 normal, const in float roughness ) {
			#ifdef ENVMAP_TYPE_PMREM
				vec3 retroVec = normalize( mix( viewDir, normal, pow4( roughness ) ) );
				retroVec = transformDirectionByInverseViewMatrix( retroVec, viewMatrix );
				vec4 envMapColor = textureLod( envMap, envMapRotation * retroVec, roughnessToMip( roughness ) );
				return envMapColor.rgb * envMapIntensity;
			#else
				return vec3( 0.0 );
			#endif
		}
	#endif
	#ifdef USE_ANISOTROPY
		vec3 getIBLAnisotropyRadiance( const in vec3 viewDir, const in vec3 normal, const in float roughness, const in vec3 bitangent, const in float anisotropy ) {
			#ifdef ENVMAP_TYPE_PMREM
				return getIBLRadiance( viewDir, getAnisotropyBentNormal( viewDir, normal, roughness, bitangent, anisotropy ), roughness );
			#else
				return vec3( 0.0 );
			#endif
		}
		#ifdef USE_RETROREFLECTION
			vec3 getIBLAnisotropyRetroRadiance( const in vec3 viewDir, const in vec3 normal, const in float roughness, const in vec3 bitangent, const in float anisotropy ) {
				#ifdef ENVMAP_TYPE_PMREM
					return getIBLRetroRadiance( viewDir, getAnisotropyBentNormal( viewDir, normal, roughness, bitangent, anisotropy ), roughness );
				#else
					return vec3( 0.0 );
				#endif
			}
		#endif
	#endif
#endif`,envmap_vertex:`#ifdef USE_ENVMAP
	#ifdef ENV_WORLDPOS
		vWorldPosition = worldPosition.xyz;
	#else
		vec3 cameraToVertex;
		if ( isOrthographic ) {
			cameraToVertex = normalize( vec3( - viewMatrix[ 0 ][ 2 ], - viewMatrix[ 1 ][ 2 ], - viewMatrix[ 2 ][ 2 ] ) );
		} else {
			cameraToVertex = normalize( worldPosition.xyz - cameraPosition );
		}
		vec3 worldNormal = transformNormalByInverseViewMatrix( transformedNormal, viewMatrix );
		#ifdef ENVMAP_MODE_REFLECTION
			vReflect = reflect( cameraToVertex, worldNormal );
		#else
			vReflect = refract( cameraToVertex, worldNormal, refractionRatio );
		#endif
	#endif
#endif`,fog_vertex:`#ifdef USE_FOG
	vFogDepth = - mvPosition.z;
#endif`,fog_pars_vertex:`#ifdef USE_FOG
	varying float vFogDepth;
#endif`,fog_fragment:`#ifdef USE_FOG
	#ifdef FOG_EXP2
		float fogFactor = 1.0 - exp( - fogDensity * fogDensity * vFogDepth * vFogDepth );
	#else
		float fogFactor = smoothstep( fogNear, fogFar, vFogDepth );
	#endif
	gl_FragColor.rgb = mix( gl_FragColor.rgb, fogColor, fogFactor );
#endif`,fog_pars_fragment:`#ifdef USE_FOG
	uniform vec3 fogColor;
	varying float vFogDepth;
	#ifdef FOG_EXP2
		uniform float fogDensity;
	#else
		uniform float fogNear;
		uniform float fogFar;
	#endif
#endif`,gradientmap_pars_fragment:`#ifdef USE_GRADIENTMAP
	uniform sampler2D gradientMap;
#endif
vec3 getGradientIrradiance( vec3 normal, vec3 lightDirection ) {
	float dotNL = dot( normal, lightDirection );
	vec2 coord = vec2( dotNL * 0.5 + 0.5, 0.0 );
	#ifdef USE_GRADIENTMAP
		return vec3( textureLod( gradientMap, coord, 0.0 ).r );
	#else
		vec2 fw = fwidth( coord ) * 0.5;
		return mix( vec3( 0.7 ), vec3( 1.0 ), smoothstep( 0.7 - fw.x, 0.7 + fw.x, coord.x ) );
	#endif
}`,lightmap_pars_fragment:`#ifdef USE_LIGHTMAP
	uniform sampler2D lightMap;
	uniform float lightMapIntensity;
#endif`,lights_lambert_fragment:`LambertMaterial material;
material.diffuseColor = diffuseColor.rgb;
material.specularStrength = specularStrength;`,lights_lambert_pars_fragment:`varying vec3 vViewPosition;
struct LambertMaterial {
	vec3 diffuseColor;
	float specularStrength;
};
void RE_Direct_Lambert( const in IncidentLight directLight, const in vec3 geometryPosition, const in vec3 geometryNormal, const in vec3 geometryViewDir, const in vec3 geometryClearcoatNormal, const in LambertMaterial material, inout ReflectedLight reflectedLight ) {
	float dotNL = saturate( dot( geometryNormal, directLight.direction ) );
	vec3 irradiance = dotNL * directLight.color;
	reflectedLight.directDiffuse += irradiance * BRDF_Lambert( material.diffuseColor );
}
void RE_IndirectDiffuse_Lambert( const in vec3 irradiance, const in vec3 geometryPosition, const in vec3 geometryNormal, const in vec3 geometryViewDir, const in vec3 geometryClearcoatNormal, const in LambertMaterial material, inout ReflectedLight reflectedLight ) {
	reflectedLight.indirectDiffuse += irradiance * BRDF_Lambert( material.diffuseColor );
}
#define RE_Direct				RE_Direct_Lambert
#define RE_IndirectDiffuse		RE_IndirectDiffuse_Lambert`,lights_pars_begin:`uniform bool receiveShadow;
uniform vec3 ambientLightColor;
vec3 getAmbientLightIrradiance( const in vec3 ambientLightColor ) {
	vec3 irradiance = ambientLightColor;
	return irradiance;
}
float getDistanceAttenuation( const in float lightDistance, const in float cutoffDistance, const in float decayExponent ) {
	float distanceFalloff = 1.0 / max( pow( lightDistance, decayExponent ), 0.01 );
	if ( cutoffDistance > 0.0 ) {
		distanceFalloff *= pow2( saturate( 1.0 - pow4( lightDistance / cutoffDistance ) ) );
	}
	return distanceFalloff;
}
float getSpotAttenuation( const in float coneCosine, const in float penumbraCosine, const in float angleCosine ) {
	return smoothstep( coneCosine, penumbraCosine, angleCosine );
}
#if NUM_SUN_LIGHTS > 0
	struct SunLight {
		vec3 direction;
		vec3 color;
	};
	uniform SunLight sunLights[ NUM_SUN_LIGHTS ];
	void getSunLightInfo( const in SunLight sunLight, out IncidentLight light ) {
		light.color = sunLight.color;
		light.direction = sunLight.direction;
		light.visible = true;
	}
#endif
#if NUM_DIR_LIGHTS > 0
	struct DirectionalLight {
		vec3 direction;
		vec3 color;
	};
	uniform DirectionalLight directionalLights[ NUM_DIR_LIGHTS ];
	void getDirectionalLightInfo( const in DirectionalLight directionalLight, out IncidentLight light ) {
		light.color = directionalLight.color;
		light.direction = directionalLight.direction;
		light.visible = true;
	}
#endif
#if NUM_POINT_LIGHTS > 0
	struct PointLight {
		vec3 position;
		vec3 color;
		float distance;
		float decay;
	};
	uniform PointLight pointLights[ NUM_POINT_LIGHTS ];
	void getPointLightInfo( const in PointLight pointLight, const in vec3 geometryPosition, out IncidentLight light ) {
		vec3 lVector = pointLight.position - geometryPosition;
		light.direction = normalize( lVector );
		float lightDistance = length( lVector );
		light.color = pointLight.color;
		light.color *= getDistanceAttenuation( lightDistance, pointLight.distance, pointLight.decay );
		light.visible = ( light.color != vec3( 0.0 ) );
	}
#endif
#if NUM_SPOT_LIGHTS > 0
	struct SpotLight {
		vec3 position;
		vec3 direction;
		vec3 color;
		float distance;
		float decay;
		float coneCos;
		float penumbraCos;
	};
	uniform SpotLight spotLights[ NUM_SPOT_LIGHTS ];
	void getSpotLightInfo( const in SpotLight spotLight, const in vec3 geometryPosition, out IncidentLight light ) {
		vec3 lVector = spotLight.position - geometryPosition;
		light.direction = normalize( lVector );
		float angleCos = dot( light.direction, spotLight.direction );
		float spotAttenuation = getSpotAttenuation( spotLight.coneCos, spotLight.penumbraCos, angleCos );
		if ( spotAttenuation > 0.0 ) {
			float lightDistance = length( lVector );
			light.color = spotLight.color * spotAttenuation;
			light.color *= getDistanceAttenuation( lightDistance, spotLight.distance, spotLight.decay );
			light.visible = ( light.color != vec3( 0.0 ) );
		} else {
			light.color = vec3( 0.0 );
			light.visible = false;
		}
	}
#endif
#if NUM_RECT_AREA_LIGHTS > 0
	struct RectAreaLight {
		vec3 color;
		vec3 position;
		vec3 halfWidth;
		vec3 halfHeight;
	};
	uniform sampler2D ltc_1;	uniform sampler2D ltc_2;
	uniform RectAreaLight rectAreaLights[ NUM_RECT_AREA_LIGHTS ];
#endif
#if NUM_HEMI_LIGHTS > 0
	struct HemisphereLight {
		vec3 direction;
		vec3 skyColor;
		vec3 groundColor;
	};
	uniform HemisphereLight hemisphereLights[ NUM_HEMI_LIGHTS ];
	vec3 getHemisphereLightIrradiance( const in HemisphereLight hemiLight, const in vec3 normal ) {
		float dotNL = dot( normal, hemiLight.direction );
		float hemiDiffuseWeight = 0.5 * dotNL + 0.5;
		vec3 irradiance = mix( hemiLight.groundColor, hemiLight.skyColor, hemiDiffuseWeight );
		return irradiance;
	}
	vec3 getHemisphereLightRadiance( const in HemisphereLight hemiLight, const in vec3 radianceVec, const in float roughness ) {
		float alpha = pow2( roughness );
		float t = 2.0 * alpha / ( 1.0 + alpha );
		float dotRL = dot( radianceVec, hemiLight.direction );
		float pixelHalfWidth = 0.5 * length( vec2( dFdx( dotRL ), dFdy( dotRL ) ) );
		float lobeWidth2 = pow2( t ) * ( 1.0 - pow2( dotRL ) );
		float upper = sqrt( pow2( dotRL + pixelHalfWidth ) + lobeWidth2 );
		float lower = sqrt( pow2( dotRL - pixelHalfWidth ) + lobeWidth2 );
		float hemiSpecularWeight = saturate( dotRL / max( upper + lower, 2e-4 ) + 0.5 );
		return mix( hemiLight.groundColor, hemiLight.skyColor, hemiSpecularWeight ) * RECIPROCAL_PI;
	}
#endif
vec3 getIndirectLightRadiance( const in vec3 lookupVec, const in vec3 lookupNormal, const in float roughness ) {
	vec3 radiance = getAmbientLightIrradiance( ambientLightColor ) * RECIPROCAL_PI;
	#if ( NUM_HEMI_LIGHTS > 0 )
		vec3 radianceVec = normalize( mix( lookupVec, lookupNormal, pow4( roughness ) ) );
		#pragma unroll_loop_start
		for ( int i = 0; i < NUM_HEMI_LIGHTS; i ++ ) {
			radiance += getHemisphereLightRadiance( hemisphereLights[ i ], radianceVec, roughness );
		}
		#pragma unroll_loop_end
	#endif
	return radiance;
}
#include <lightprobes_pars_fragment>`,lights_toon_fragment:`ToonMaterial material;
material.diffuseColor = diffuseColor.rgb;`,lights_toon_pars_fragment:`varying vec3 vViewPosition;
struct ToonMaterial {
	vec3 diffuseColor;
};
void RE_Direct_Toon( const in IncidentLight directLight, const in vec3 geometryPosition, const in vec3 geometryNormal, const in vec3 geometryViewDir, const in vec3 geometryClearcoatNormal, const in ToonMaterial material, inout ReflectedLight reflectedLight ) {
	vec3 irradiance = getGradientIrradiance( geometryNormal, directLight.direction ) * directLight.color;
	reflectedLight.directDiffuse += irradiance * BRDF_Lambert( material.diffuseColor );
}
void RE_IndirectDiffuse_Toon( const in vec3 irradiance, const in vec3 geometryPosition, const in vec3 geometryNormal, const in vec3 geometryViewDir, const in vec3 geometryClearcoatNormal, const in ToonMaterial material, inout ReflectedLight reflectedLight ) {
	reflectedLight.indirectDiffuse += irradiance * BRDF_Lambert( material.diffuseColor );
}
#define RE_Direct				RE_Direct_Toon
#define RE_IndirectDiffuse		RE_IndirectDiffuse_Toon`,lights_phong_fragment:`BlinnPhongMaterial material;
material.diffuseColor = diffuseColor.rgb;
material.specularColor = specular;
material.specularShininess = shininess;
material.specularStrength = specularStrength;`,lights_phong_pars_fragment:`varying vec3 vViewPosition;
struct BlinnPhongMaterial {
	vec3 diffuseColor;
	vec3 specularColor;
	float specularShininess;
	float specularStrength;
};
void RE_Direct_BlinnPhong( const in IncidentLight directLight, const in vec3 geometryPosition, const in vec3 geometryNormal, const in vec3 geometryViewDir, const in vec3 geometryClearcoatNormal, const in BlinnPhongMaterial material, inout ReflectedLight reflectedLight ) {
	float dotNL = saturate( dot( geometryNormal, directLight.direction ) );
	vec3 irradiance = dotNL * directLight.color;
	reflectedLight.directDiffuse += irradiance * BRDF_Lambert( material.diffuseColor );
	reflectedLight.directSpecular += irradiance * BRDF_BlinnPhong( directLight.direction, geometryViewDir, geometryNormal, material.specularColor, material.specularShininess ) * material.specularStrength;
}
void RE_IndirectDiffuse_BlinnPhong( const in vec3 irradiance, const in vec3 geometryPosition, const in vec3 geometryNormal, const in vec3 geometryViewDir, const in vec3 geometryClearcoatNormal, const in BlinnPhongMaterial material, inout ReflectedLight reflectedLight ) {
	reflectedLight.indirectDiffuse += irradiance * BRDF_Lambert( material.diffuseColor );
}
#define RE_Direct				RE_Direct_BlinnPhong
#define RE_IndirectDiffuse		RE_IndirectDiffuse_BlinnPhong`,lights_physical_fragment:`PhysicalMaterial material;
material.diffuseColor = diffuseColor.rgb;
material.diffuseContribution = diffuseColor.rgb * ( 1.0 - metalnessFactor );
material.metalness = metalnessFactor;
vec3 dxy = max( abs( dFdx( nonPerturbedNormal ) ), abs( dFdy( nonPerturbedNormal ) ) );
float geometryRoughness = max( max( dxy.x, dxy.y ), dxy.z );
material.roughness = max( roughnessFactor, 0.045 );
material.roughness += geometryRoughness;
material.roughness = min( material.roughness, 1.0 );
#ifdef USE_DIFFUSE_ROUGHNESS
	float diffuseRoughnessFactor = diffuseRoughness;
	#ifdef USE_DIFFUSE_ROUGHNESSMAP
		diffuseRoughnessFactor *= texture2D( diffuseRoughnessMap, vDiffuseRoughnessMapUv ).r;
	#endif
	material.diffuseRoughness = saturate( diffuseRoughnessFactor );
#endif
#ifdef IOR
	material.ior = ior;
	#ifdef USE_SPECULAR
		float specularIntensityFactor = specularIntensity;
		vec3 specularColorFactor = specularColor;
		#ifdef USE_SPECULAR_COLORMAP
			specularColorFactor *= texture2D( specularColorMap, vSpecularColorMapUv ).rgb;
		#endif
		#ifdef USE_SPECULAR_INTENSITYMAP
			specularIntensityFactor *= texture2D( specularIntensityMap, vSpecularIntensityMapUv ).a;
		#endif
		material.specularF90 = mix( specularIntensityFactor, 1.0, metalnessFactor );
	#else
		float specularIntensityFactor = 1.0;
		vec3 specularColorFactor = vec3( 1.0 );
		material.specularF90 = 1.0;
	#endif
	material.specularColor = min( pow2( ( material.ior - 1.0 ) / ( material.ior + 1.0 ) ) * specularColorFactor, vec3( 1.0 ) ) * specularIntensityFactor;
	material.specularColorBlended = mix( material.specularColor, diffuseColor.rgb, metalnessFactor );
#else
	material.specularColor = vec3( 0.04 );
	material.specularColorBlended = mix( material.specularColor, diffuseColor.rgb, metalnessFactor );
	material.specularF90 = 1.0;
#endif
#ifdef USE_CLEARCOAT
	material.clearcoat = clearcoat;
	material.clearcoatRoughness = clearcoatRoughness;
	material.clearcoatF0 = vec3( 0.04 );
	material.clearcoatF90 = 1.0;
	#ifdef USE_CLEARCOATMAP
		material.clearcoat *= texture2D( clearcoatMap, vClearcoatMapUv ).x;
	#endif
	#ifdef USE_CLEARCOAT_ROUGHNESSMAP
		material.clearcoatRoughness *= texture2D( clearcoatRoughnessMap, vClearcoatRoughnessMapUv ).y;
	#endif
	material.clearcoat = saturate( material.clearcoat );	material.clearcoatRoughness = max( material.clearcoatRoughness, 0.045 );
	material.clearcoatRoughness += geometryRoughness;
	material.clearcoatRoughness = min( material.clearcoatRoughness, 1.0 );
#endif
#ifdef USE_DISPERSION
	material.dispersion = dispersion;
#endif
#ifdef USE_RETROREFLECTION
	material.retroreflectivity = retroreflectivity;
#endif
#ifdef USE_IRIDESCENCE
	material.iridescence = iridescence;
	material.iridescenceIOR = iridescenceIOR;
	#ifdef USE_IRIDESCENCEMAP
		material.iridescence *= texture2D( iridescenceMap, vIridescenceMapUv ).r;
	#endif
	#ifdef USE_IRIDESCENCE_THICKNESSMAP
		material.iridescenceThickness = (iridescenceThicknessMaximum - iridescenceThicknessMinimum) * texture2D( iridescenceThicknessMap, vIridescenceThicknessMapUv ).g + iridescenceThicknessMinimum;
	#else
		material.iridescenceThickness = iridescenceThicknessMaximum;
	#endif
#endif
#ifdef USE_SHEEN
	material.sheenColor = sheenColor;
	#ifdef USE_SHEEN_COLORMAP
		material.sheenColor *= texture2D( sheenColorMap, vSheenColorMapUv ).rgb;
	#endif
	material.sheenRoughness = clamp( sheenRoughness, 0.0001, 1.0 );
	#ifdef USE_SHEEN_ROUGHNESSMAP
		material.sheenRoughness *= texture2D( sheenRoughnessMap, vSheenRoughnessMapUv ).a;
	#endif
#endif
#ifdef USE_ANISOTROPY
	#ifdef USE_ANISOTROPYMAP
		mat2 anisotropyMat = mat2( anisotropyVector.x, anisotropyVector.y, - anisotropyVector.y, anisotropyVector.x );
		vec3 anisotropyPolar = texture2D( anisotropyMap, vAnisotropyMapUv ).rgb;
		vec2 anisotropyV = anisotropyMat * normalize( 2.0 * anisotropyPolar.rg - vec2( 1.0 ) ) * anisotropyPolar.b;
	#else
		vec2 anisotropyV = anisotropyVector;
	#endif
	material.anisotropy = length( anisotropyV );
	if( material.anisotropy == 0.0 ) {
		anisotropyV = vec2( 1.0, 0.0 );
	} else {
		anisotropyV /= material.anisotropy;
		material.anisotropy = saturate( material.anisotropy );
	}
	material.alphaT = mix( pow2( material.roughness ), 1.0, pow2( material.anisotropy ) );
	material.anisotropyT = tbn[ 0 ] * anisotropyV.x + tbn[ 1 ] * anisotropyV.y;
	material.anisotropyB = tbn[ 1 ] * anisotropyV.x - tbn[ 0 ] * anisotropyV.y;
#endif`,lights_physical_pars_fragment:`uniform sampler2D dfgLUT;
struct PhysicalMaterial {
	vec3 diffuseColor;
	vec3 diffuseContribution;
	vec3 specularColor;
	vec3 specularColorBlended;
	float roughness;
	float metalness;
	float specularF90;
	float dispersion;
	vec2 dfg;
	vec3 multiScatteringCompensation;
	#ifdef USE_DIFFUSE_ROUGHNESS
		float diffuseRoughness;
	#endif
	#ifdef USE_RETROREFLECTION
		float retroreflectivity;
	#endif
	#ifdef USE_CLEARCOAT
		float clearcoat;
		float clearcoatRoughness;
		vec3 clearcoatF0;
		float clearcoatF90;
	#endif
	#ifdef USE_IRIDESCENCE
		float iridescence;
		float iridescenceIOR;
		float iridescenceThickness;
		vec3 iridescenceFresnel;
		vec3 iridescenceF0Dielectric;
		vec3 iridescenceF0Metallic;
	#endif
	#ifdef USE_SHEEN
		vec3 sheenColor;
		float sheenRoughness;
	#endif
	#ifdef IOR
		float ior;
	#endif
	#ifdef USE_TRANSMISSION
		float transmission;
		float transmissionAlpha;
		float thickness;
		float attenuationDistance;
		vec3 attenuationColor;
	#endif
	#ifdef USE_ANISOTROPY
		float anisotropy;
		float alphaT;
		vec3 anisotropyT;
		vec3 anisotropyB;
	#endif
};
vec3 clearcoatSpecularDirect = vec3( 0.0 );
vec3 clearcoatSpecularIndirect = vec3( 0.0 );
vec3 sheenSpecularDirect = vec3( 0.0 );
vec3 sheenSpecularIndirect = vec3(0.0 );
vec3 Schlick_to_F0( const in vec3 f, const in float f90, const in float dotVH ) {
    float x = clamp( 1.0 - dotVH, 0.0, 1.0 );
    float x2 = x * x;
    float x5 = clamp( x * x2 * x2, 0.0, 0.9999 );
    return ( f - vec3( f90 ) * x5 ) / ( 1.0 - x5 );
}
#ifdef USE_DIFFUSE_ROUGHNESS
	const float EON_EPSILON = 1e-7;
	float FON_DirectionalAlbedo( const in float mu, const in float roughness, const in float A ) {
		float muComp = 1.0 - mu;
		float gOverPi = muComp * ( 0.0571085289 + muComp * ( 0.491881867 + muComp * ( - 0.332181442 + muComp * 0.0714429953 ) ) );
		return A * ( 1.0 + roughness * gOverPi );
	}
	vec3 BRDF_EON( const in vec3 lightDir, const in vec3 viewDir, const in vec3 normal, const in vec3 diffuseColor, const in float roughness ) {
		vec3 rho = saturate( diffuseColor );
		if ( roughness <= EON_EPSILON ) return BRDF_Lambert( rho );
		float dotNL = saturate( dot( normal, lightDir ) );
		float dotNV = saturate( dot( normal, viewDir ) );
		float s = dot( lightDir, viewDir ) - dotNL * dotNV;
		float sOverT = ( s > 0.0 ) ? s / max( max( dotNL, dotNV ), EON_EPSILON ) : s;
		float A = 1.0 / ( 1.0 + ( 0.5 - 2.0 / ( 3.0 * PI ) ) * roughness );
		vec3 singleScatter = rho * RECIPROCAL_PI * A * ( 1.0 + roughness * sOverT );
		float averageAlbedo = A * ( 1.0 + ( 2.0 / 3.0 - 28.0 / ( 15.0 * PI ) ) * roughness );
		float albedoV = FON_DirectionalAlbedo( dotNV, roughness, A );
		float albedoL = FON_DirectionalAlbedo( dotNL, roughness, A );
		vec3 rhoMultiScatter = rho * rho * averageAlbedo / max( vec3( EON_EPSILON ), vec3( 1.0 ) - rho * ( 1.0 - averageAlbedo ) );
		vec3 multiScatter = rhoMultiScatter * RECIPROCAL_PI
			* max( EON_EPSILON, 1.0 - albedoV )
			* max( EON_EPSILON, 1.0 - albedoL )
			/ max( EON_EPSILON, 1.0 - averageAlbedo );
		return singleScatter + multiScatter;
	}
	vec3 EON_DirectionalAlbedo( const in vec3 diffuseColor, const in float roughness, const in float dotNV ) {
		vec3 rho = saturate( diffuseColor );
		if ( roughness <= EON_EPSILON ) return rho;
		float A = 1.0 / ( 1.0 + ( 0.5 - 2.0 / ( 3.0 * PI ) ) * roughness );
		float directionalAlbedo = FON_DirectionalAlbedo( dotNV, roughness, A );
		float averageAlbedo = A * ( 1.0 + ( 2.0 / 3.0 - 28.0 / ( 15.0 * PI ) ) * roughness );
		vec3 rhoMultiScatter = rho * rho * averageAlbedo / max( vec3( EON_EPSILON ), vec3( 1.0 ) - rho * ( 1.0 - averageAlbedo ) );
		return rho * directionalAlbedo + rhoMultiScatter * ( 1.0 - directionalAlbedo );
	}
#endif
float V_GGX_SmithCorrelated( const in float alpha, const in float dotNL, const in float dotNV ) {
	float a2 = pow2( alpha );
	float gv = dotNL * sqrt( a2 + ( 1.0 - a2 ) * pow2( dotNV ) );
	float gl = dotNV * sqrt( a2 + ( 1.0 - a2 ) * pow2( dotNL ) );
	return 0.5 / max( gv + gl, EPSILON );
}
float D_GGX( const in float alpha, const in float dotNH ) {
	float a2 = pow2( alpha );
	float denom = pow2( dotNH ) * ( a2 - 1.0 ) + 1.0;
	return RECIPROCAL_PI * a2 / pow2( denom );
}
#ifdef USE_ANISOTROPY
	float V_GGX_SmithCorrelated_Anisotropic( const in float alphaT, const in float alphaB, const in float dotTV, const in float dotBV, const in float dotTL, const in float dotBL, const in float dotNV, const in float dotNL ) {
		float gv = dotNL * length( vec3( alphaT * dotTV, alphaB * dotBV, dotNV ) );
		float gl = dotNV * length( vec3( alphaT * dotTL, alphaB * dotBL, dotNL ) );
		return 0.5 / max( gv + gl, EPSILON );
	}
	float D_GGX_Anisotropic( const in float alphaT, const in float alphaB, const in float dotNH, const in float dotTH, const in float dotBH ) {
		float a2 = alphaT * alphaB;
		highp vec3 v = vec3( alphaB * dotTH, alphaT * dotBH, a2 * dotNH );
		highp float v2 = dot( v, v );
		float w2 = a2 / v2;
		return RECIPROCAL_PI * a2 * pow2 ( w2 );
	}
#endif
#ifdef USE_CLEARCOAT
	vec3 BRDF_GGX_Clearcoat( const in vec3 lightDir, const in vec3 viewDir, const in vec3 normal, const in PhysicalMaterial material) {
		vec3 f0 = material.clearcoatF0;
		float f90 = material.clearcoatF90;
		float roughness = max( material.clearcoatRoughness, 0.045 );
		float alpha = pow2( roughness );
		vec3 halfDir = normalize( lightDir + viewDir );
		float dotNL = saturate( dot( normal, lightDir ) );
		float dotNV = saturate( dot( normal, viewDir ) );
		float dotNH = saturate( dot( normal, halfDir ) );
		float dotVH = saturate( dot( viewDir, halfDir ) );
		vec3 F = F_Schlick( f0, f90, dotVH );
		float V = V_GGX_SmithCorrelated( alpha, dotNL, dotNV );
		float D = D_GGX( alpha, dotNH );
		return F * ( V * D );
	}
#endif
vec3 BRDF_GGX( const in vec3 lightDir, const in vec3 viewDir, const in vec3 normal, const in PhysicalMaterial material ) {
	vec3 f0 = material.specularColorBlended;
	float f90 = material.specularF90;
	float roughness = max( material.roughness, 0.045 );
	float alpha = pow2( roughness );
	vec3 halfDir = normalize( lightDir + viewDir );
	float dotNL = saturate( dot( normal, lightDir ) );
	float dotNV = saturate( dot( normal, viewDir ) );
	float dotNH = saturate( dot( normal, halfDir ) );
	float dotVH = saturate( dot( viewDir, halfDir ) );
	vec3 F = F_Schlick( f0, f90, dotVH );
	#ifdef USE_IRIDESCENCE
		F = mix( F, material.iridescenceFresnel, material.iridescence );
	#endif
	#ifdef USE_ANISOTROPY
		float dotTL = dot( material.anisotropyT, lightDir );
		float dotTV = dot( material.anisotropyT, viewDir );
		float dotTH = dot( material.anisotropyT, halfDir );
		float dotBL = dot( material.anisotropyB, lightDir );
		float dotBV = dot( material.anisotropyB, viewDir );
		float dotBH = dot( material.anisotropyB, halfDir );
		float alphaT = max( material.alphaT, alpha );
		float V = V_GGX_SmithCorrelated_Anisotropic( alphaT, alpha, dotTV, dotBV, dotTL, dotBL, dotNV, dotNL );
		float D = D_GGX_Anisotropic( alphaT, alpha, dotNH, dotTH, dotBH );
	#else
		float V = V_GGX_SmithCorrelated( alpha, dotNL, dotNV );
		float D = D_GGX( alpha, dotNH );
	#endif
	return F * ( V * D );
}
vec2 LTC_Uv( const in vec3 N, const in vec3 V, const in float roughness ) {
	const float LUT_SIZE = 64.0;
	const float LUT_SCALE = ( LUT_SIZE - 1.0 ) / LUT_SIZE;
	const float LUT_BIAS = 0.5 / LUT_SIZE;
	float dotNV = saturate( dot( N, V ) );
	vec2 uv = vec2( roughness, sqrt( 1.0 - dotNV ) );
	uv = uv * LUT_SCALE + LUT_BIAS;
	return uv;
}
float LTC_ClippedSphereFormFactor( const in vec3 f ) {
	float l = length( f );
	return max( ( l * l + f.z ) / ( l + 1.0 ), 0.0 );
}
vec3 LTC_EdgeVectorFormFactor( const in vec3 v1, const in vec3 v2 ) {
	float x = dot( v1, v2 );
	float y = abs( x );
	float a = 0.8543985 + ( 0.4965155 + 0.0145206 * y ) * y;
	float b = 3.4175940 + ( 4.1616724 + y ) * y;
	float v = a / b;
	float theta_sintheta = ( x > 0.0 ) ? v : 0.5 * inversesqrt( max( 1.0 - x * x, 1e-7 ) ) - v;
	return cross( v1, v2 ) * theta_sintheta;
}
vec3 LTC_Evaluate( const in vec3 N, const in vec3 V, const in vec3 P, const in mat3 mInv, const in vec3 rectCoords[ 4 ] ) {
	vec3 v1 = rectCoords[ 1 ] - rectCoords[ 0 ];
	vec3 v2 = rectCoords[ 3 ] - rectCoords[ 0 ];
	vec3 lightNormal = cross( v1, v2 );
	if( dot( lightNormal, P - rectCoords[ 0 ] ) < 0.0 ) return vec3( 0.0 );
	vec3 T1, T2;
	T1 = normalize( V - N * dot( V, N ) );
	T2 = - cross( N, T1 );
	mat3 mat = mInv * transpose( mat3( T1, T2, N ) );
	vec3 coords[ 4 ];
	coords[ 0 ] = mat * ( rectCoords[ 0 ] - P );
	coords[ 1 ] = mat * ( rectCoords[ 1 ] - P );
	coords[ 2 ] = mat * ( rectCoords[ 2 ] - P );
	coords[ 3 ] = mat * ( rectCoords[ 3 ] - P );
	coords[ 0 ] = normalize( coords[ 0 ] );
	coords[ 1 ] = normalize( coords[ 1 ] );
	coords[ 2 ] = normalize( coords[ 2 ] );
	coords[ 3 ] = normalize( coords[ 3 ] );
	vec3 vectorFormFactor = vec3( 0.0 );
	vectorFormFactor += LTC_EdgeVectorFormFactor( coords[ 0 ], coords[ 1 ] );
	vectorFormFactor += LTC_EdgeVectorFormFactor( coords[ 1 ], coords[ 2 ] );
	vectorFormFactor += LTC_EdgeVectorFormFactor( coords[ 2 ], coords[ 3 ] );
	vectorFormFactor += LTC_EdgeVectorFormFactor( coords[ 3 ], coords[ 0 ] );
	float result = LTC_ClippedSphereFormFactor( vectorFormFactor );
	return vec3( result );
}
#if defined( USE_SHEEN )
float D_Charlie( float roughness, float dotNH ) {
	float alpha = pow2( roughness );
	float invAlpha = 1.0 / alpha;
	float cos2h = dotNH * dotNH;
	float sin2h = max( 1.0 - cos2h, 0.0078125 );
	return ( 2.0 + invAlpha ) * pow( sin2h, invAlpha * 0.5 ) / ( 2.0 * PI );
}
float V_Neubelt( float dotNV, float dotNL ) {
	return saturate( 1.0 / ( 4.0 * ( dotNL + dotNV - dotNL * dotNV ) ) );
}
vec3 BRDF_Sheen( const in vec3 lightDir, const in vec3 viewDir, const in vec3 normal, vec3 sheenColor, const in float sheenRoughness ) {
	vec3 halfDir = normalize( lightDir + viewDir );
	float dotNL = saturate( dot( normal, lightDir ) );
	float dotNV = saturate( dot( normal, viewDir ) );
	float dotNH = saturate( dot( normal, halfDir ) );
	float D = D_Charlie( sheenRoughness, dotNH );
	float V = V_Neubelt( dotNV, dotNL );
	return sheenColor * ( D * V );
}
#endif
float IBLSheenBRDF( const in vec3 normal, const in vec3 viewDir, const in float roughness ) {
	float dotNV = saturate( dot( normal, viewDir ) );
	float r2 = roughness * roughness;
	float rInv = 1.0 / ( roughness + 0.1 );
	float a = -1.9362 + 1.0678 * roughness + 0.4573 * r2 - 0.8469 * rInv;
	float b = -0.6014 + 0.5538 * roughness - 0.4670 * r2 - 0.1255 * rInv;
	float DG = exp( a * dotNV + b );
	return saturate( DG );
}
vec3 EnvironmentBRDF( const in vec3 normal, const in vec3 viewDir, const in vec3 specularColor, const in float specularF90, const in float roughness ) {
	float dotNV = saturate( dot( normal, viewDir ) );
	vec2 fab = textureLod( dfgLUT, vec2( roughness, dotNV ), 0.0 ).rg;
	return specularColor * fab.x + specularF90 * fab.y;
}
#ifdef USE_IRIDESCENCE
void computeMultiscatteringIridescence( const in vec2 fab, const in vec3 specularColor, const in float specularF90, const in float iridescence, const in vec3 iridescenceF0, inout vec3 singleScatter, inout vec3 multiScatter ) {
#else
void computeMultiscattering( const in vec2 fab, const in vec3 specularColor, const in float specularF90, inout vec3 singleScatter, inout vec3 multiScatter ) {
#endif
	#ifdef USE_IRIDESCENCE
		vec3 Fr = mix( specularColor, iridescenceF0, iridescence );
	#else
		vec3 Fr = specularColor;
	#endif
	vec3 FssEss = Fr * fab.x + specularF90 * fab.y;
	float Ess = fab.x + fab.y;
	float Ems = 1.0 - Ess;
	vec3 Favg = Fr + ( 1.0 - Fr ) * 0.047619;	vec3 Fms = FssEss * Favg / ( 1.0 - Ems * Favg );
	singleScatter += FssEss;
	multiScatter += Fms * Ems;
}
#if NUM_RECT_AREA_LIGHTS > 0
	void RE_Direct_RectArea_Physical( const in RectAreaLight rectAreaLight, const in vec3 geometryPosition, const in vec3 geometryNormal, const in vec3 geometryViewDir, const in vec3 geometryClearcoatNormal, const in PhysicalMaterial material, inout ReflectedLight reflectedLight ) {
		vec3 normal = geometryNormal;
		vec3 viewDir = geometryViewDir;
		vec3 position = geometryPosition;
		vec3 lightPos = rectAreaLight.position;
		vec3 halfWidth = rectAreaLight.halfWidth;
		vec3 halfHeight = rectAreaLight.halfHeight;
		vec3 lightColor = rectAreaLight.color;
		float roughness = material.roughness;
		vec3 rectCoords[ 4 ];
		rectCoords[ 0 ] = lightPos + halfWidth - halfHeight;		rectCoords[ 1 ] = lightPos - halfWidth - halfHeight;
		rectCoords[ 2 ] = lightPos - halfWidth + halfHeight;
		rectCoords[ 3 ] = lightPos + halfWidth + halfHeight;
		vec2 uv = LTC_Uv( normal, viewDir, roughness );
		vec4 t1 = textureLod( ltc_1, uv, 0.0 );
		vec4 t2 = textureLod( ltc_2, uv, 0.0 );
		mat3 mInv = mat3(
			vec3( t1.x, 0, t1.y ),
			vec3(    0, 1,    0 ),
			vec3( t1.z, 0, t1.w )
		);
		vec3 fresnel = ( material.specularColorBlended * t2.x + ( material.specularF90 - material.specularColorBlended ) * t2.y );
		reflectedLight.directSpecular += lightColor * fresnel * LTC_Evaluate( normal, viewDir, position, mInv, rectCoords );
		reflectedLight.directDiffuse += lightColor * material.diffuseContribution * LTC_Evaluate( normal, viewDir, position, mat3( 1.0 ), rectCoords );
		#ifdef USE_CLEARCOAT
			vec3 Ncc = geometryClearcoatNormal;
			vec2 uvClearcoat = LTC_Uv( Ncc, viewDir, material.clearcoatRoughness );
			vec4 t1Clearcoat = textureLod( ltc_1, uvClearcoat, 0.0 );
			vec4 t2Clearcoat = textureLod( ltc_2, uvClearcoat, 0.0 );
			mat3 mInvClearcoat = mat3(
				vec3( t1Clearcoat.x, 0, t1Clearcoat.y ),
				vec3(             0, 1,             0 ),
				vec3( t1Clearcoat.z, 0, t1Clearcoat.w )
			);
			vec3 fresnelClearcoat = material.clearcoatF0 * t2Clearcoat.x + ( material.clearcoatF90 - material.clearcoatF0 ) * t2Clearcoat.y;
			clearcoatSpecularDirect += lightColor * fresnelClearcoat * LTC_Evaluate( Ncc, viewDir, position, mInvClearcoat, rectCoords );
		#endif
	}
#endif
void RE_Direct_Physical( const in IncidentLight directLight, const in vec3 geometryPosition, const in vec3 geometryNormal, const in vec3 geometryViewDir, const in vec3 geometryClearcoatNormal, const in PhysicalMaterial material, inout ReflectedLight reflectedLight ) {
	float dotNL = saturate( dot( geometryNormal, directLight.direction ) );
	vec3 irradiance = dotNL * directLight.color;
	#ifdef USE_CLEARCOAT
		float dotNLcc = saturate( dot( geometryClearcoatNormal, directLight.direction ) );
		vec3 ccIrradiance = dotNLcc * directLight.color;
		clearcoatSpecularDirect += ccIrradiance * BRDF_GGX_Clearcoat( directLight.direction, geometryViewDir, geometryClearcoatNormal, material );
	#endif
	#ifdef USE_SHEEN
 
 		sheenSpecularDirect += irradiance * BRDF_Sheen( directLight.direction, geometryViewDir, geometryNormal, material.sheenColor, material.sheenRoughness );
 
 		float sheenAlbedoV = IBLSheenBRDF( geometryNormal, geometryViewDir, material.sheenRoughness );
 		float sheenAlbedoL = IBLSheenBRDF( geometryNormal, directLight.direction, material.sheenRoughness );
 
 		float sheenEnergyComp = 1.0 - max3( material.sheenColor ) * max( sheenAlbedoV, sheenAlbedoL );
 
 		irradiance *= sheenEnergyComp;
 
 	#endif
	vec3 specularBRDF = BRDF_GGX( directLight.direction, geometryViewDir, geometryNormal, material );
	#ifdef USE_RETROREFLECTION
		vec3 retroViewDir = reflect( - geometryViewDir, geometryNormal );
		vec3 retroSpecularBRDF = BRDF_GGX( directLight.direction, retroViewDir, geometryNormal, material );
		specularBRDF = mix( specularBRDF, retroSpecularBRDF, saturate( material.retroreflectivity ) );
	#endif
	reflectedLight.directSpecular += irradiance * specularBRDF * material.multiScatteringCompensation;
	vec3 halfDir = normalize( directLight.direction + geometryViewDir );
	float dotVH = saturate( dot( geometryViewDir, halfDir ) );
	vec3 F = F_Schlick( material.specularColor, material.specularF90, dotVH );
	#ifdef USE_RETROREFLECTION
		vec3 retroHalfDir = normalize( directLight.direction + retroViewDir );
		float dotRetroVH = saturate( dot( retroViewDir, retroHalfDir ) );
		vec3 retroF = F_Schlick( material.specularColor, material.specularF90, dotRetroVH );
		F = mix( F, retroF, saturate( material.retroreflectivity ) );
	#endif
	#ifdef USE_DIFFUSE_ROUGHNESS
		vec3 diffuseBRDF = BRDF_EON( directLight.direction, geometryViewDir, geometryNormal, material.diffuseColor, material.diffuseRoughness ) * ( 1.0 - material.metalness );
	#else
		vec3 diffuseBRDF = BRDF_Lambert( material.diffuseContribution );
	#endif
	reflectedLight.directDiffuse += irradiance * diffuseBRDF * ( 1.0 - F );
}
void RE_IndirectDiffuse_Physical( const in vec3 irradiance, const in vec3 geometryPosition, const in vec3 geometryNormal, const in vec3 geometryViewDir, const in vec3 geometryClearcoatNormal, const in PhysicalMaterial material, inout ReflectedLight reflectedLight ) {
	vec3 singleScattering = vec3( 0.0 );
	vec3 multiScattering = vec3( 0.0 );
	#ifdef USE_IRIDESCENCE
		computeMultiscatteringIridescence( material.dfg, material.specularColor, material.specularF90, material.iridescence, material.iridescenceF0Dielectric, singleScattering, multiScattering );
	#else
		computeMultiscattering( material.dfg, material.specularColor, material.specularF90, singleScattering, multiScattering );
	#endif
	#ifdef USE_DIFFUSE_ROUGHNESS
		float dotNV = saturate( dot( geometryNormal, geometryViewDir ) );
		vec3 diffuseAlbedo = EON_DirectionalAlbedo( material.diffuseColor, material.diffuseRoughness, dotNV ) * ( 1.0 - material.metalness );
		vec3 diffuse = irradiance * RECIPROCAL_PI * diffuseAlbedo * ( 1.0 - singleScattering - multiScattering );
	#else
		vec3 diffuse = irradiance * BRDF_Lambert( material.diffuseContribution ) * ( 1.0 - singleScattering - multiScattering );
	#endif
	#ifdef USE_SHEEN
		float sheenAlbedo = IBLSheenBRDF( geometryNormal, geometryViewDir, material.sheenRoughness );
		sheenSpecularIndirect += irradiance * material.sheenColor * sheenAlbedo * RECIPROCAL_PI;
		float sheenEnergyComp = 1.0 - max3( material.sheenColor ) * sheenAlbedo;
		diffuse *= sheenEnergyComp;
	#endif
	reflectedLight.indirectDiffuse += diffuse;
}
void RE_IndirectSpecular_Physical( const in vec3 radiance, const in vec3 clearcoatRadiance, const in vec3 geometryPosition, const in vec3 geometryNormal, const in vec3 geometryViewDir, const in vec3 geometryClearcoatNormal, const in PhysicalMaterial material, inout ReflectedLight reflectedLight) {
	#ifdef USE_CLEARCOAT
		clearcoatSpecularIndirect += clearcoatRadiance * EnvironmentBRDF( geometryClearcoatNormal, geometryViewDir, material.clearcoatF0, material.clearcoatF90, material.clearcoatRoughness );
	#endif
	vec3 singleScatteringDielectric = vec3( 0.0 );
	vec3 multiScatteringDielectric = vec3( 0.0 );
	vec3 singleScatteringMetallic = vec3( 0.0 );
	vec3 multiScatteringMetallic = vec3( 0.0 );
	#ifdef USE_IRIDESCENCE
		computeMultiscatteringIridescence( material.dfg, material.specularColor, material.specularF90, material.iridescence, material.iridescenceF0Dielectric, singleScatteringDielectric, multiScatteringDielectric );
		computeMultiscatteringIridescence( material.dfg, material.diffuseColor, material.specularF90, material.iridescence, material.iridescenceF0Metallic, singleScatteringMetallic, multiScatteringMetallic );
	#else
		computeMultiscattering( material.dfg, material.specularColor, material.specularF90, singleScatteringDielectric, multiScatteringDielectric );
		computeMultiscattering( material.dfg, material.diffuseColor, material.specularF90, singleScatteringMetallic, multiScatteringMetallic );
	#endif
	vec3 singleScattering = mix( singleScatteringDielectric, singleScatteringMetallic, material.metalness );
	vec3 multiScattering = mix( multiScatteringDielectric, multiScatteringMetallic, material.metalness );
	vec3 indirectSpecular = radiance * ( singleScattering + multiScattering );
	#ifdef USE_SHEEN
		float sheenAlbedo = IBLSheenBRDF( geometryNormal, geometryViewDir, material.sheenRoughness );
		float sheenEnergyComp = 1.0 - max3( material.sheenColor ) * sheenAlbedo;
		indirectSpecular *= sheenEnergyComp;
	#endif
	reflectedLight.indirectSpecular += indirectSpecular;
}
#define RE_Direct				RE_Direct_Physical
#define RE_Direct_RectArea		RE_Direct_RectArea_Physical
#define RE_IndirectDiffuse		RE_IndirectDiffuse_Physical
#define RE_IndirectSpecular		RE_IndirectSpecular_Physical
float computeSpecularOcclusion( const in float dotNV, const in float ambientOcclusion, const in float roughness ) {
	return saturate( pow( dotNV + ambientOcclusion, exp2( - 16.0 * roughness - 1.0 ) ) - 1.0 + ambientOcclusion );
}
vec3 computeMultiBounceOcclusion( const in float visibility, const in vec3 albedo ) {
	vec3 a = 2.0404 * albedo - 0.3324;
	vec3 b = - 4.7951 * albedo + 0.6417;
	vec3 c = 2.7552 * albedo + 0.6903;
	return max( vec3( visibility ), ( ( visibility * a + b ) * visibility + c ) * visibility );
}`,lights_fragment_begin:`
vec3 geometryPosition = - vViewPosition;
vec3 geometryNormal = normal;
vec3 geometryViewDir = ( isOrthographic ) ? vec3( 0, 0, 1 ) : normalize( vViewPosition );
vec3 geometryClearcoatNormal = vec3( 0.0 );
#ifdef USE_CLEARCOAT
	geometryClearcoatNormal = clearcoatNormal;
#endif
#ifdef USE_IRIDESCENCE
	float dotNVi = saturate( dot( normal, geometryViewDir ) );
	if ( material.iridescenceThickness == 0.0 ) {
		material.iridescence = 0.0;
	} else {
		material.iridescence = saturate( material.iridescence );
	}
	if ( material.iridescence > 0.0 ) {
		vec3 iridescenceFresnelDielectric = evalIridescence( 1.0, material.iridescenceIOR, dotNVi, material.iridescenceThickness, material.specularColor );
		vec3 iridescenceFresnelMetallic = evalIridescence( 1.0, material.iridescenceIOR, dotNVi, material.iridescenceThickness, material.diffuseColor );
		material.iridescenceFresnel = mix( iridescenceFresnelDielectric, iridescenceFresnelMetallic, material.metalness );
		material.iridescenceF0Dielectric = Schlick_to_F0( iridescenceFresnelDielectric, 1.0, dotNVi );
		material.iridescenceF0Metallic = Schlick_to_F0( iridescenceFresnelMetallic, 1.0, dotNVi );
	}
#endif
#ifdef STANDARD
	float dotNVms = saturate( dot( geometryNormal, geometryViewDir ) );
	material.dfg = textureLod( dfgLUT, vec2( material.roughness, dotNVms ), 0.0 ).rg;
	#if ( NUM_SUN_LIGHTS > 0 || NUM_DIR_LIGHTS > 0 || NUM_POINT_LIGHTS > 0 || NUM_SPOT_LIGHTS > 0 )
		float EssMs = material.dfg.x + material.dfg.y;
		material.multiScatteringCompensation = 1.0 + material.specularColorBlended * ( 1.0 / EssMs - 1.0 );
	#endif
#endif
IncidentLight directLight;
#if ( NUM_POINT_LIGHTS > 0 ) && defined( RE_Direct )
	PointLight pointLight;
	#if defined( USE_SHADOWMAP ) && NUM_POINT_LIGHT_SHADOWS > 0
	PointLightShadow pointLightShadow;
	#endif
	#pragma unroll_loop_start
	for ( int i = 0; i < NUM_POINT_LIGHTS; i ++ ) {
		pointLight = pointLights[ i ];
		getPointLightInfo( pointLight, geometryPosition, directLight );
		#if defined( USE_SHADOWMAP ) && ( UNROLLED_LOOP_INDEX < NUM_POINT_LIGHT_SHADOWS ) && ( defined( SHADOWMAP_TYPE_PCF ) || defined( SHADOWMAP_TYPE_BASIC ) )
		pointLightShadow = pointLightShadows[ i ];
		directLight.color *= ( directLight.visible && receiveShadow ) ? getPointShadow( pointShadowMap[ i ], pointLightShadow.shadowMapSize, pointLightShadow.shadowIntensity, pointLightShadow.shadowBias, pointLightShadow.shadowRadius, vPointShadowCoord[ i ], pointLightShadow.shadowCameraNear, pointLightShadow.shadowCameraFar ) : 1.0;
		#endif
		RE_Direct( directLight, geometryPosition, geometryNormal, geometryViewDir, geometryClearcoatNormal, material, reflectedLight );
	}
	#pragma unroll_loop_end
#endif
#if ( NUM_SPOT_LIGHTS > 0 ) && defined( RE_Direct )
	SpotLight spotLight;
	vec4 spotColor;
	vec3 spotLightCoord;
	bool inSpotLightMap;
	#if defined( USE_SHADOWMAP ) && NUM_SPOT_LIGHT_SHADOWS > 0
	SpotLightShadow spotLightShadow;
	#endif
	#pragma unroll_loop_start
	for ( int i = 0; i < NUM_SPOT_LIGHTS; i ++ ) {
		spotLight = spotLights[ i ];
		getSpotLightInfo( spotLight, geometryPosition, directLight );
		#if ( UNROLLED_LOOP_INDEX < NUM_SPOT_LIGHT_SHADOWS_WITH_MAPS )
		#define SPOT_LIGHT_MAP_INDEX UNROLLED_LOOP_INDEX
		#elif ( UNROLLED_LOOP_INDEX < NUM_SPOT_LIGHT_SHADOWS )
		#define SPOT_LIGHT_MAP_INDEX NUM_SPOT_LIGHT_MAPS
		#else
		#define SPOT_LIGHT_MAP_INDEX ( UNROLLED_LOOP_INDEX - NUM_SPOT_LIGHT_SHADOWS + NUM_SPOT_LIGHT_SHADOWS_WITH_MAPS )
		#endif
		#if ( SPOT_LIGHT_MAP_INDEX < NUM_SPOT_LIGHT_MAPS )
			spotLightCoord = vSpotLightCoord[ i ].xyz / vSpotLightCoord[ i ].w;
			inSpotLightMap = all( lessThan( abs( spotLightCoord * 2. - 1. ), vec3( 1.0 ) ) );
			spotColor = texture2D( spotLightMap[ SPOT_LIGHT_MAP_INDEX ], spotLightCoord.xy );
			directLight.color = inSpotLightMap ? directLight.color * spotColor.rgb : directLight.color;
		#endif
		#undef SPOT_LIGHT_MAP_INDEX
		#if defined( USE_SHADOWMAP ) && ( UNROLLED_LOOP_INDEX < NUM_SPOT_LIGHT_SHADOWS )
		spotLightShadow = spotLightShadows[ i ];
		directLight.color *= ( directLight.visible && receiveShadow ) ? getShadow( spotShadowMap[ i ], spotLightShadow.shadowMapSize, spotLightShadow.shadowIntensity, spotLightShadow.shadowBias, spotLightShadow.shadowRadius, vSpotLightCoord[ i ] ) : 1.0;
		#endif
		RE_Direct( directLight, geometryPosition, geometryNormal, geometryViewDir, geometryClearcoatNormal, material, reflectedLight );
	}
	#pragma unroll_loop_end
#endif
#if ( NUM_SUN_LIGHTS > 0 ) && defined( RE_Direct )
	SunLight sunLight;
	#if defined( USE_SHADOWMAP ) && NUM_SUN_LIGHT_SHADOWS > 0
	SunLightShadow sunLightShadow;
	#endif
	#pragma unroll_loop_start
	for ( int i = 0; i < NUM_SUN_LIGHTS; i ++ ) {
		sunLight = sunLights[ i ];
		getSunLightInfo( sunLight, directLight );
		#if defined( USE_SHADOWMAP ) && ( UNROLLED_LOOP_INDEX < NUM_SUN_LIGHT_SHADOWS )
		sunLightShadow = sunLightShadows[ i ];
		directLight.color *= ( directLight.visible && receiveShadow ) ? getSunShadow( sunShadowMap[ i ], sunLightShadow, UNROLLED_LOOP_INDEX ) : 1.0;
		#endif
		RE_Direct( directLight, geometryPosition, geometryNormal, geometryViewDir, geometryClearcoatNormal, material, reflectedLight );
	}
	#pragma unroll_loop_end
#endif
#if ( NUM_DIR_LIGHTS > 0 ) && defined( RE_Direct )
	DirectionalLight directionalLight;
	#if defined( USE_SHADOWMAP ) && NUM_DIR_LIGHT_SHADOWS > 0
	DirectionalLightShadow directionalLightShadow;
	#endif
	#pragma unroll_loop_start
	for ( int i = 0; i < NUM_DIR_LIGHTS; i ++ ) {
		directionalLight = directionalLights[ i ];
		getDirectionalLightInfo( directionalLight, directLight );
		#if defined( USE_SHADOWMAP ) && ( UNROLLED_LOOP_INDEX < NUM_DIR_LIGHT_SHADOWS )
		directionalLightShadow = directionalLightShadows[ i ];
		directLight.color *= ( directLight.visible && receiveShadow ) ? getShadow( directionalShadowMap[ i ], directionalLightShadow.shadowMapSize, directionalLightShadow.shadowIntensity, directionalLightShadow.shadowBias, directionalLightShadow.shadowRadius, vDirectionalShadowCoord[ i ] ) : 1.0;
		#endif
		RE_Direct( directLight, geometryPosition, geometryNormal, geometryViewDir, geometryClearcoatNormal, material, reflectedLight );
	}
	#pragma unroll_loop_end
#endif
#if ( NUM_RECT_AREA_LIGHTS > 0 ) && defined( RE_Direct_RectArea )
	RectAreaLight rectAreaLight;
	#pragma unroll_loop_start
	for ( int i = 0; i < NUM_RECT_AREA_LIGHTS; i ++ ) {
		rectAreaLight = rectAreaLights[ i ];
		RE_Direct_RectArea( rectAreaLight, geometryPosition, geometryNormal, geometryViewDir, geometryClearcoatNormal, material, reflectedLight );
	}
	#pragma unroll_loop_end
#endif
#if defined( RE_IndirectDiffuse )
	vec3 irradiance = getAmbientLightIrradiance( ambientLightColor );
	#if ( NUM_HEMI_LIGHTS > 0 )
		#pragma unroll_loop_start
		for ( int i = 0; i < NUM_HEMI_LIGHTS; i ++ ) {
			irradiance += getHemisphereLightIrradiance( hemisphereLights[ i ], geometryNormal );
		}
		#pragma unroll_loop_end
	#endif
	#if NUM_LIGHT_PROBE_GRIDS > 0
		vec3 probeWorldPos = ( ( vec4( geometryPosition, 1.0 ) - viewMatrix[ 3 ] ) * viewMatrix ).xyz;
		vec3 probeWorldNormal = transformNormalByInverseViewMatrix( geometryNormal, viewMatrix );
		int probeGrid = - 1;
		#pragma unroll_loop_start
		for ( int i = 0; i < NUM_LIGHT_PROBE_GRIDS; i ++ ) {
			if ( isInsideLightProbeGrid( probeWorldPos, probeWorldNormal, probesMin[ i ], probesMax[ i ], probesResolution[ i ] ) ) probeGrid = UNROLLED_LOOP_INDEX;
		}
		#pragma unroll_loop_end
		#pragma unroll_loop_start
		for ( int i = 0; i < NUM_LIGHT_PROBE_GRIDS; i ++ ) {
			if ( probeGrid == UNROLLED_LOOP_INDEX ) irradiance += getLightProbeGridIrradiance( probesSH[ i ], probesMin[ i ], probesMax[ i ], probesResolution[ i ], probeWorldPos, probeWorldNormal ) * probesIntensity[ i ];
		}
		#pragma unroll_loop_end
	#endif
#endif
#if defined( RE_IndirectSpecular )
	#ifdef USE_ANISOTROPY
		vec3 radianceNormal = getAnisotropyBentNormal( geometryViewDir, geometryNormal, material.roughness, material.anisotropyB, material.anisotropy );
	#else
		vec3 radianceNormal = geometryNormal;
	#endif
	vec3 radiance = getIndirectLightRadiance( reflect( - geometryViewDir, radianceNormal ), radianceNormal, material.roughness );
	#ifdef USE_RETROREFLECTION
		radiance = mix( radiance, getIndirectLightRadiance( geometryViewDir, radianceNormal, material.roughness ), saturate( material.retroreflectivity ) );
	#endif
	vec3 clearcoatRadiance = vec3( 0.0 );
	#ifdef USE_CLEARCOAT
		clearcoatRadiance += getIndirectLightRadiance( reflect( - geometryViewDir, geometryClearcoatNormal ), geometryClearcoatNormal, material.clearcoatRoughness );
	#endif
#endif`,lights_fragment_maps:`#if defined( RE_IndirectDiffuse )
	#ifdef USE_LIGHTMAP
		vec4 lightMapTexel = texture2D( lightMap, vLightMapUv );
		vec3 lightMapIrradiance = lightMapTexel.rgb * lightMapIntensity;
		irradiance += lightMapIrradiance;
	#endif
	#if defined( USE_ENVMAP ) && defined( ENVMAP_TYPE_PMREM )
		#if defined( STANDARD ) || defined( LAMBERT ) || defined( PHONG )
			irradiance += getIBLIrradiance( geometryNormal );
		#endif
	#endif
#endif
#if defined( USE_ENVMAP ) && defined( RE_IndirectSpecular )
	#ifdef USE_ANISOTROPY
		vec3 iblRadiance = getIBLAnisotropyRadiance( geometryViewDir, geometryNormal, material.roughness, material.anisotropyB, material.anisotropy );
	#else
		vec3 iblRadiance = getIBLRadiance( geometryViewDir, geometryNormal, material.roughness );
	#endif
	#ifdef USE_RETROREFLECTION
		#ifdef USE_ANISOTROPY
			vec3 retroIBLRadiance = getIBLAnisotropyRetroRadiance( geometryViewDir, geometryNormal, material.roughness, material.anisotropyB, material.anisotropy );
		#else
			vec3 retroIBLRadiance = getIBLRetroRadiance( geometryViewDir, geometryNormal, material.roughness );
		#endif
		iblRadiance = mix( iblRadiance, retroIBLRadiance, saturate( material.retroreflectivity ) );
	#endif
	radiance += iblRadiance;
	#ifdef USE_CLEARCOAT
		clearcoatRadiance += getIBLRadiance( geometryViewDir, geometryClearcoatNormal, material.clearcoatRoughness );
	#endif
#endif`,lights_fragment_end:`#if defined( RE_IndirectDiffuse )
	RE_IndirectDiffuse( irradiance, geometryPosition, geometryNormal, geometryViewDir, geometryClearcoatNormal, material, reflectedLight );
#endif
#if defined( RE_IndirectSpecular )
	RE_IndirectSpecular( radiance, clearcoatRadiance, geometryPosition, geometryNormal, geometryViewDir, geometryClearcoatNormal, material, reflectedLight );
#endif`,lightprobes_pars_fragment:`#if NUM_LIGHT_PROBE_GRIDS > 0
uniform highp sampler3D probesSH[ NUM_LIGHT_PROBE_GRIDS ];
uniform vec3 probesMin[ NUM_LIGHT_PROBE_GRIDS ];
uniform vec3 probesMax[ NUM_LIGHT_PROBE_GRIDS ];
uniform vec3 probesResolution[ NUM_LIGHT_PROBE_GRIDS ];
uniform float probesIntensity[ NUM_LIGHT_PROBE_GRIDS ];
bool isInsideLightProbeGrid( vec3 worldPos, vec3 worldNormal, vec3 probesMin, vec3 probesMax, vec3 probesResolution ) {
	vec3 spacing = ( probesMax - probesMin ) / probesResolution;
	vec3 samplePos = worldPos + worldNormal * spacing * 0.5 * step( 1.5, probesResolution );
	vec3 margin = spacing * 0.01;
	return all( greaterThanEqual( samplePos, probesMin - margin ) ) && all( lessThanEqual( samplePos, probesMax + margin ) );
}
vec3 getLightProbeGridIrradiance( highp sampler3D probesSH, vec3 probesMin, vec3 probesMax, vec3 probesResolution, vec3 worldPos, vec3 worldNormal ) {
	vec3 res = probesResolution;
	vec3 gridRange = probesMax - probesMin;
	vec3 probeSpacing = gridRange / res;
	vec3 samplePos = worldPos + worldNormal * probeSpacing * 0.5;
	vec3 uvw = clamp( ( samplePos - probesMin ) / gridRange, 0.5 / res, 1.0 - 0.5 / res );
	float nz          = res.z;
	float paddedSlices = nz + 2.0;
	float atlasDepth  = 7.0 * paddedSlices;
	float uvZBase     = uvw.z * nz + 1.0;
	vec4 s0 = textureLod( probesSH, vec3( uvw.xy, ( uvZBase                       ) / atlasDepth ), 0.0 );
	vec4 s1 = textureLod( probesSH, vec3( uvw.xy, ( uvZBase +       paddedSlices   ) / atlasDepth ), 0.0 );
	vec4 s2 = textureLod( probesSH, vec3( uvw.xy, ( uvZBase + 2.0 * paddedSlices   ) / atlasDepth ), 0.0 );
	vec4 s3 = textureLod( probesSH, vec3( uvw.xy, ( uvZBase + 3.0 * paddedSlices   ) / atlasDepth ), 0.0 );
	vec4 s4 = textureLod( probesSH, vec3( uvw.xy, ( uvZBase + 4.0 * paddedSlices   ) / atlasDepth ), 0.0 );
	vec4 s5 = textureLod( probesSH, vec3( uvw.xy, ( uvZBase + 5.0 * paddedSlices   ) / atlasDepth ), 0.0 );
	vec4 s6 = textureLod( probesSH, vec3( uvw.xy, ( uvZBase + 6.0 * paddedSlices   ) / atlasDepth ), 0.0 );
	vec3 c0 = s0.xyz;
	vec3 c1 = vec3( s0.w, s1.xy );
	vec3 c2 = vec3( s1.zw, s2.x );
	vec3 c3 = s2.yzw;
	vec3 c4 = s3.xyz;
	vec3 c5 = vec3( s3.w, s4.xy );
	vec3 c6 = vec3( s4.zw, s5.x );
	vec3 c7 = s5.yzw;
	vec3 c8 = s6.xyz;
	float x = worldNormal.x, y = worldNormal.y, z = worldNormal.z;
	vec3 result = c0 * 0.886227;
	result += c1 * 2.0 * 0.511664 * y;
	result += c2 * 2.0 * 0.511664 * z;
	result += c3 * 2.0 * 0.511664 * x;
	result += c4 * 2.0 * 0.429043 * x * y;
	result += c5 * 2.0 * 0.429043 * y * z;
	result += c6 * ( 0.743125 * z * z - 0.247708 );
	result += c7 * 2.0 * 0.429043 * x * z;
	result += c8 * 0.429043 * ( x * x - y * y );
	return max( result, vec3( 0.0 ) );
}
#endif`,logdepthbuf_fragment:`#if defined( USE_LOGARITHMIC_DEPTH_BUFFER )
	gl_FragDepth = vIsPerspective == 0.0 ? gl_FragCoord.z : log2( vFragDepth ) * logDepthBufFC * 0.5;
#endif`,logdepthbuf_pars_fragment:`#if defined( USE_LOGARITHMIC_DEPTH_BUFFER )
	uniform float logDepthBufFC;
	varying float vFragDepth;
	varying float vIsPerspective;
#endif`,logdepthbuf_pars_vertex:`#ifdef USE_LOGARITHMIC_DEPTH_BUFFER
	varying float vFragDepth;
	varying float vIsPerspective;
#endif`,logdepthbuf_vertex:`#ifdef USE_LOGARITHMIC_DEPTH_BUFFER
	vFragDepth = 1.0 + gl_Position.w;
	vIsPerspective = float( isPerspectiveMatrix( projectionMatrix ) );
#endif`,map_fragment:`#ifdef USE_MAP
	vec4 sampledDiffuseColor = texture2D( map, vMapUv );
	#ifdef DECODE_VIDEO_TEXTURE
		sampledDiffuseColor = sRGBTransferEOTF( sampledDiffuseColor );
	#endif
	diffuseColor *= sampledDiffuseColor;
#endif`,map_pars_fragment:`#ifdef USE_MAP
	uniform sampler2D map;
#endif`,map_particle_fragment:`#if defined( USE_MAP ) || defined( USE_ALPHAMAP )
	#if defined( USE_POINTS_UV )
		vec2 uv = vUv;
	#else
		vec2 uv = ( uvTransform * vec3( gl_PointCoord.x, 1.0 - gl_PointCoord.y, 1 ) ).xy;
	#endif
#endif
#ifdef USE_MAP
	diffuseColor *= texture2D( map, uv );
#endif
#ifdef USE_ALPHAMAP
	diffuseColor.a *= texture2D( alphaMap, uv ).g;
#endif`,map_particle_pars_fragment:`#if defined( USE_POINTS_UV )
	varying vec2 vUv;
#else
	#if defined( USE_MAP ) || defined( USE_ALPHAMAP )
		uniform mat3 uvTransform;
	#endif
#endif
#ifdef USE_MAP
	uniform sampler2D map;
#endif
#ifdef USE_ALPHAMAP
	uniform sampler2D alphaMap;
#endif`,metalnessmap_fragment:`float metalnessFactor = metalness;
#ifdef USE_METALNESSMAP
	vec4 texelMetalness = texture2D( metalnessMap, vMetalnessMapUv );
	metalnessFactor *= texelMetalness.b;
#endif`,metalnessmap_pars_fragment:`#ifdef USE_METALNESSMAP
	uniform sampler2D metalnessMap;
#endif`,morphinstance_vertex:`#ifdef USE_INSTANCING_MORPH
	float morphTargetInfluences[ MORPHTARGETS_COUNT ];
	float morphTargetBaseInfluence = texelFetch( morphTexture, ivec2( 0, gl_InstanceID ), 0 ).r;
	for ( int i = 0; i < MORPHTARGETS_COUNT; i ++ ) {
		morphTargetInfluences[i] =  texelFetch( morphTexture, ivec2( i + 1, gl_InstanceID ), 0 ).r;
	}
#endif`,morphcolor_vertex:`#if defined( USE_MORPHCOLORS )
	#if defined( USE_COLOR_ALPHA )
		vColor *= morphTargetBaseInfluence;
	#elif defined( USE_COLOR )
		vColor.rgb *= morphTargetBaseInfluence;
	#endif
	for ( int i = 0; i < MORPHTARGETS_COUNT; i ++ ) {
		#if defined( USE_COLOR_ALPHA )
			if ( morphTargetInfluences[ i ] != 0.0 ) vColor += getMorph( gl_VertexID, i, 2 ) * morphTargetInfluences[ i ];
		#elif defined( USE_COLOR )
			if ( morphTargetInfluences[ i ] != 0.0 ) vColor.rgb += getMorph( gl_VertexID, i, 2 ).rgb * morphTargetInfluences[ i ];
		#endif
	}
#endif`,morphnormal_vertex:`#ifdef USE_MORPHNORMALS
	objectNormal *= morphTargetBaseInfluence;
	for ( int i = 0; i < MORPHTARGETS_COUNT; i ++ ) {
		if ( morphTargetInfluences[ i ] != 0.0 ) objectNormal += getMorph( gl_VertexID, i, 1 ).xyz * morphTargetInfluences[ i ];
	}
#endif`,morphtarget_pars_vertex:`#ifdef USE_MORPHTARGETS
	#ifndef USE_INSTANCING_MORPH
		uniform float morphTargetBaseInfluence;
		uniform float morphTargetInfluences[ MORPHTARGETS_COUNT ];
	#endif
	uniform sampler2DArray morphTargetsTexture;
	uniform ivec2 morphTargetsTextureSize;
	vec4 getMorph( const in int vertexIndex, const in int morphTargetIndex, const in int offset ) {
		int texelIndex = vertexIndex * MORPHTARGETS_TEXTURE_STRIDE + offset;
		int y = texelIndex / morphTargetsTextureSize.x;
		int x = texelIndex - y * morphTargetsTextureSize.x;
		ivec3 morphUV = ivec3( x, y, morphTargetIndex );
		return texelFetch( morphTargetsTexture, morphUV, 0 );
	}
#endif`,morphtarget_vertex:`#ifdef USE_MORPHTARGETS
	transformed *= morphTargetBaseInfluence;
	for ( int i = 0; i < MORPHTARGETS_COUNT; i ++ ) {
		if ( morphTargetInfluences[ i ] != 0.0 ) transformed += getMorph( gl_VertexID, i, 0 ).xyz * morphTargetInfluences[ i ];
	}
#endif`,normal_fragment_begin:`float faceDirection = gl_FrontFacing ? 1.0 : - 1.0;
#ifdef FLAT_SHADED
	vec3 fdx = dFdx( vViewPosition );
	vec3 fdy = dFdy( vViewPosition );
	vec3 normal = normalize( cross( fdx, fdy ) );
#else
	vec3 normal = normalize( vNormal );
	#ifdef DOUBLE_SIDED
		normal *= faceDirection;
	#endif
#endif
#if defined( USE_NORMALMAP_TANGENTSPACE ) || defined( USE_CLEARCOAT_NORMALMAP ) || defined( USE_ANISOTROPY )
	#ifdef USE_TANGENT
		mat3 tbn = mat3( normalize( vTangent ), normalize( vBitangent ), normal );
	#else
		mat3 tbn = getTangentFrame( - vViewPosition, normal,
		#if defined( USE_NORMALMAP )
			vNormalMapUv
		#elif defined( USE_CLEARCOAT_NORMALMAP )
			vClearcoatNormalMapUv
		#else
			vUv
		#endif
		);
	#endif
	#ifdef DOUBLE_SIDED
		tbn[0] *= faceDirection;
		tbn[1] *= faceDirection;
	#endif
#endif
#ifdef USE_CLEARCOAT_NORMALMAP
	#ifdef USE_TANGENT
		mat3 tbn2 = mat3( normalize( vTangent ), normalize( vBitangent ), normal );
	#else
		mat3 tbn2 = getTangentFrame( - vViewPosition, normal, vClearcoatNormalMapUv );
	#endif
	#ifdef DOUBLE_SIDED
		tbn2[0] *= faceDirection;
		tbn2[1] *= faceDirection;
	#endif
#endif
vec3 nonPerturbedNormal = normal;`,normal_fragment_maps:`#ifdef USE_NORMALMAP_OBJECTSPACE
	normal = texture2D( normalMap, vNormalMapUv ).xyz * 2.0 - 1.0;
	#ifdef FLIP_SIDED
		normal = - normal;
	#endif
	#ifdef DOUBLE_SIDED
		normal = normal * faceDirection;
	#endif
	normal = normalize( normalMatrix * normal );
#elif defined( USE_NORMALMAP_TANGENTSPACE )
	vec3 mapN = texture2D( normalMap, vNormalMapUv ).xyz * 2.0 - 1.0;
	#if defined( USE_PACKED_NORMALMAP )
		mapN = vec3( mapN.xy, sqrt( saturate( 1.0 - dot( mapN.xy, mapN.xy ) ) ) );
	#endif
	mapN.xy *= normalScale;
	normal = normalize( tbn * mapN );
#elif defined( USE_BUMPMAP )
	normal = perturbNormalArb( - vViewPosition, normal, dHdxy_fwd(), faceDirection );
#endif`,normal_pars_fragment:`#ifndef FLAT_SHADED
	varying vec3 vNormal;
	#ifdef USE_TANGENT
		varying vec3 vTangent;
		varying vec3 vBitangent;
	#endif
#endif`,normal_pars_vertex:`#ifndef FLAT_SHADED
	varying vec3 vNormal;
	#ifdef USE_TANGENT
		varying vec3 vTangent;
		varying vec3 vBitangent;
	#endif
#endif`,normal_vertex:`#ifndef FLAT_SHADED
	vNormal = normalize( transformedNormal );
	#ifdef USE_TANGENT
		vTangent = normalize( transformedTangent );
		vBitangent = normalize( cross( vNormal, vTangent ) * tangent.w );
		#ifdef FLIP_SIDED
			vBitangent = - vBitangent;
		#endif
	#endif
#endif`,normalmap_pars_fragment:`#ifdef USE_NORMALMAP
	uniform sampler2D normalMap;
	uniform vec2 normalScale;
#endif
#ifdef USE_NORMALMAP_OBJECTSPACE
	uniform mat3 normalMatrix;
#endif
#if ! defined ( USE_TANGENT ) && ( defined ( USE_NORMALMAP_TANGENTSPACE ) || defined ( USE_CLEARCOAT_NORMALMAP ) || defined( USE_ANISOTROPY ) )
	mat3 getTangentFrame( vec3 eye_pos, vec3 surf_norm, vec2 uv ) {
		vec3 q0 = dFdx( eye_pos.xyz );
		vec3 q1 = dFdy( eye_pos.xyz );
		vec2 st0 = dFdx( uv.st );
		vec2 st1 = dFdy( uv.st );
		vec3 N = surf_norm;
		vec3 q1perp = cross( q1, N );
		vec3 q0perp = cross( N, q0 );
		vec3 T = q1perp * st0.x + q0perp * st1.x;
		vec3 B = q1perp * st0.y + q0perp * st1.y;
		float det = max( dot( T, T ), dot( B, B ) );
		float scale = ( det == 0.0 ) ? 0.0 : inversesqrt( det );
		return mat3( T * scale, B * scale, N );
	}
#endif`,clearcoat_normal_fragment_begin:`#ifdef USE_CLEARCOAT
	vec3 clearcoatNormal = nonPerturbedNormal;
#endif`,clearcoat_normal_fragment_maps:`#ifdef USE_CLEARCOAT_NORMALMAP
	vec3 clearcoatMapN = texture2D( clearcoatNormalMap, vClearcoatNormalMapUv ).xyz * 2.0 - 1.0;
	clearcoatMapN.xy *= clearcoatNormalScale;
	clearcoatNormal = normalize( tbn2 * clearcoatMapN );
#endif`,clearcoat_pars_fragment:`#ifdef USE_CLEARCOATMAP
	uniform sampler2D clearcoatMap;
#endif
#ifdef USE_CLEARCOAT_NORMALMAP
	uniform sampler2D clearcoatNormalMap;
	uniform vec2 clearcoatNormalScale;
#endif
#ifdef USE_CLEARCOAT_ROUGHNESSMAP
	uniform sampler2D clearcoatRoughnessMap;
#endif`,iridescence_pars_fragment:`#ifdef USE_IRIDESCENCEMAP
	uniform sampler2D iridescenceMap;
#endif
#ifdef USE_IRIDESCENCE_THICKNESSMAP
	uniform sampler2D iridescenceThicknessMap;
#endif`,opaque_fragment:`#ifdef OPAQUE
diffuseColor.a = 1.0;
#endif
#ifdef USE_TRANSMISSION
diffuseColor.a *= material.transmissionAlpha;
#endif
gl_FragColor = vec4( outgoingLight, diffuseColor.a );`,packing:`vec3 packNormalToRGB( const in vec3 normal ) {
	return normalize( normal ) * 0.5 + 0.5;
}
vec3 unpackRGBToNormal( const in vec3 rgb ) {
	return 2.0 * rgb.xyz - 1.0;
}
const float PackUpscale = 256. / 255.;const float UnpackDownscale = 255. / 256.;const float ShiftRight8 = 1. / 256.;
const float Inv255 = 1. / 255.;
const vec4 PackFactors = vec4( 1.0, 256.0, 256.0 * 256.0, 256.0 * 256.0 * 256.0 );
const vec2 UnpackFactors2 = vec2( UnpackDownscale, 1.0 / PackFactors.g );
const vec3 UnpackFactors3 = vec3( UnpackDownscale / PackFactors.rg, 1.0 / PackFactors.b );
const vec4 UnpackFactors4 = vec4( UnpackDownscale / PackFactors.rgb, 1.0 / PackFactors.a );
vec4 packDepthToRGBA( const in float v ) {
	if( v <= 0.0 )
		return vec4( 0., 0., 0., 0. );
	if( v >= 1.0 )
		return vec4( 1., 1., 1., 1. );
	float vuf;
	float af = modf( v * PackFactors.a, vuf );
	float bf = modf( vuf * ShiftRight8, vuf );
	float gf = modf( vuf * ShiftRight8, vuf );
	return vec4( vuf * Inv255, gf * PackUpscale, bf * PackUpscale, af );
}
vec3 packDepthToRGB( const in float v ) {
	if( v <= 0.0 )
		return vec3( 0., 0., 0. );
	if( v >= 1.0 )
		return vec3( 1., 1., 1. );
	float vuf;
	float bf = modf( v * PackFactors.b, vuf );
	float gf = modf( vuf * ShiftRight8, vuf );
	return vec3( vuf * Inv255, gf * PackUpscale, bf );
}
vec2 packDepthToRG( const in float v ) {
	if( v <= 0.0 )
		return vec2( 0., 0. );
	if( v >= 1.0 )
		return vec2( 1., 1. );
	float vuf;
	float gf = modf( v * 256., vuf );
	return vec2( vuf * Inv255, gf );
}
float unpackRGBAToDepth( const in vec4 v ) {
	return dot( v, UnpackFactors4 );
}
float unpackRGBToDepth( const in vec3 v ) {
	return dot( v, UnpackFactors3 );
}
float unpackRGToDepth( const in vec2 v ) {
	return v.r * UnpackFactors2.r + v.g * UnpackFactors2.g;
}
vec4 pack2HalfToRGBA( const in vec2 v ) {
	vec4 r = vec4( v.x, fract( v.x * 255.0 ), v.y, fract( v.y * 255.0 ) );
	return vec4( r.x - r.y / 255.0, r.y, r.z - r.w / 255.0, r.w );
}
vec2 unpackRGBATo2Half( const in vec4 v ) {
	return vec2( v.x + ( v.y / 255.0 ), v.z + ( v.w / 255.0 ) );
}
float viewZToOrthographicDepth( const in float viewZ, const in float near, const in float far ) {
	return ( viewZ + near ) / ( near - far );
}
float orthographicDepthToViewZ( const in float depth, const in float near, const in float far ) {
	#ifdef USE_REVERSED_DEPTH_BUFFER
	
		return depth * ( far - near ) - far;
	#else
		return depth * ( near - far ) - near;
	#endif
}
float viewZToPerspectiveDepth( const in float viewZ, const in float near, const in float far ) {
	return ( ( near + viewZ ) * far ) / ( ( far - near ) * viewZ );
}
float perspectiveDepthToViewZ( const in float depth, const in float near, const in float far ) {
	
	#ifdef USE_REVERSED_DEPTH_BUFFER
		return ( near * far ) / ( ( near - far ) * depth - near );
	#else
		return ( near * far ) / ( ( far - near ) * depth - far );
	#endif
}`,premultiplied_alpha_fragment:`#ifdef PREMULTIPLIED_ALPHA
	gl_FragColor.rgb *= gl_FragColor.a;
#endif`,project_vertex:`vec4 mvPosition = vec4( transformed, 1.0 );
#ifdef USE_BATCHING
	mvPosition = batchingMatrix * mvPosition;
#endif
#ifdef USE_INSTANCING
	mvPosition = instanceMatrix * mvPosition;
#endif
mvPosition = modelViewMatrix * mvPosition;
gl_Position = projectionMatrix * mvPosition;`,dithering_fragment:`#ifdef DITHERING
	gl_FragColor.rgb = dithering( gl_FragColor.rgb );
#endif`,dithering_pars_fragment:`#ifdef DITHERING
	vec3 dithering( vec3 color ) {
		float grid_position = rand( gl_FragCoord.xy );
		vec3 dither_shift_RGB = vec3( 0.25 / 255.0, -0.25 / 255.0, 0.25 / 255.0 );
		dither_shift_RGB = mix( 2.0 * dither_shift_RGB, -2.0 * dither_shift_RGB, grid_position );
		return color + dither_shift_RGB;
	}
#endif`,roughnessmap_fragment:`float roughnessFactor = roughness;
#ifdef USE_ROUGHNESSMAP
	vec4 texelRoughness = texture2D( roughnessMap, vRoughnessMapUv );
	roughnessFactor *= texelRoughness.g;
#endif`,roughnessmap_pars_fragment:`#ifdef USE_ROUGHNESSMAP
	uniform sampler2D roughnessMap;
#endif`,shadowmap_pars_fragment:`#if NUM_SPOT_LIGHT_COORDS > 0
	varying vec4 vSpotLightCoord[ NUM_SPOT_LIGHT_COORDS ];
#endif
#if NUM_SPOT_LIGHT_MAPS > 0
	uniform sampler2D spotLightMap[ NUM_SPOT_LIGHT_MAPS ];
#endif
#ifdef USE_SHADOWMAP
	#if NUM_SUN_LIGHT_SHADOWS > 0
		#define SUN_LIGHT_CASCADES 2
		#if defined( SHADOWMAP_TYPE_PCF )
			uniform sampler2DShadow sunShadowMap[ NUM_SUN_LIGHT_SHADOWS ];
		#else
			uniform sampler2D sunShadowMap[ NUM_SUN_LIGHT_SHADOWS ];
		#endif
		uniform mat4 sunShadowMatrix[ NUM_SUN_LIGHT_SHADOWS * SUN_LIGHT_CASCADES ];
		uniform vec4 sunShadowCascade[ NUM_SUN_LIGHT_SHADOWS * SUN_LIGHT_CASCADES ];
		varying vec4 vSunShadowWorldPosition;
		varying vec3 vSunShadowWorldNormal;
		struct SunLightShadow {
			float shadowIntensity;
			float shadowBias;
			float shadowNormalBias;
			float shadowRadius;
			vec2 shadowMapSize;
		};
		uniform SunLightShadow sunLightShadows[ NUM_SUN_LIGHT_SHADOWS ];
	#endif
	#if NUM_DIR_LIGHT_SHADOWS > 0
		#if defined( SHADOWMAP_TYPE_PCF )
			uniform sampler2DShadow directionalShadowMap[ NUM_DIR_LIGHT_SHADOWS ];
		#else
			uniform sampler2D directionalShadowMap[ NUM_DIR_LIGHT_SHADOWS ];
		#endif
		varying vec4 vDirectionalShadowCoord[ NUM_DIR_LIGHT_SHADOWS ];
		struct DirectionalLightShadow {
			float shadowIntensity;
			float shadowBias;
			float shadowNormalBias;
			float shadowRadius;
			vec2 shadowMapSize;
		};
		uniform DirectionalLightShadow directionalLightShadows[ NUM_DIR_LIGHT_SHADOWS ];
	#endif
	#if NUM_SPOT_LIGHT_SHADOWS > 0
		#if defined( SHADOWMAP_TYPE_PCF )
			uniform sampler2DShadow spotShadowMap[ NUM_SPOT_LIGHT_SHADOWS ];
		#else
			uniform sampler2D spotShadowMap[ NUM_SPOT_LIGHT_SHADOWS ];
		#endif
		struct SpotLightShadow {
			float shadowIntensity;
			float shadowBias;
			float shadowNormalBias;
			float shadowRadius;
			vec2 shadowMapSize;
		};
		uniform SpotLightShadow spotLightShadows[ NUM_SPOT_LIGHT_SHADOWS ];
	#endif
	#if NUM_POINT_LIGHT_SHADOWS > 0
		#if defined( SHADOWMAP_TYPE_PCF )
			uniform samplerCubeShadow pointShadowMap[ NUM_POINT_LIGHT_SHADOWS ];
		#elif defined( SHADOWMAP_TYPE_BASIC )
			uniform samplerCube pointShadowMap[ NUM_POINT_LIGHT_SHADOWS ];
		#endif
		varying vec4 vPointShadowCoord[ NUM_POINT_LIGHT_SHADOWS ];
		struct PointLightShadow {
			float shadowIntensity;
			float shadowBias;
			float shadowNormalBias;
			float shadowRadius;
			vec2 shadowMapSize;
			float shadowCameraNear;
			float shadowCameraFar;
		};
		uniform PointLightShadow pointLightShadows[ NUM_POINT_LIGHT_SHADOWS ];
	#endif
	#if defined( SHADOWMAP_TYPE_PCF )
		float interleavedGradientNoise( vec2 position ) {
			return fract( 52.9829189 * fract( dot( position, vec2( 0.06711056, 0.00583715 ) ) ) );
		}
		vec2 vogelDiskSample( int sampleIndex, int samplesCount, float phi ) {
			const float goldenAngle = 2.399963229728653;
			float r = sqrt( ( float( sampleIndex ) + 0.5 ) / float( samplesCount ) );
			float theta = float( sampleIndex ) * goldenAngle + phi;
			return vec2( cos( theta ), sin( theta ) ) * r;
		}
	#endif
	#if defined( SHADOWMAP_TYPE_PCF )
		float getShadow( sampler2DShadow shadowMap, vec2 shadowMapSize, float shadowIntensity, float shadowBias, float shadowRadius, vec4 shadowCoord ) {
			float shadow = 1.0;
			shadowCoord.xyz /= shadowCoord.w;
			#ifdef USE_REVERSED_DEPTH_BUFFER
				shadowCoord.z -= shadowBias;
			#else
				shadowCoord.z += shadowBias;
			#endif
			bool inFrustum = shadowCoord.x >= 0.0 && shadowCoord.x <= 1.0 && shadowCoord.y >= 0.0 && shadowCoord.y <= 1.0;
			bool frustumTest = inFrustum && shadowCoord.z <= 1.0;
			if ( frustumTest ) {
				vec2 texelSize = vec2( 1.0 ) / shadowMapSize;
				vec2 radius = shadowRadius * texelSize;
				float phi = interleavedGradientNoise( gl_FragCoord.xy ) * PI2;
				shadow = (
					texture( shadowMap, vec3( shadowCoord.xy + vogelDiskSample( 0, 5, phi ) * radius, shadowCoord.z ) ) +
					texture( shadowMap, vec3( shadowCoord.xy + vogelDiskSample( 1, 5, phi ) * radius, shadowCoord.z ) ) +
					texture( shadowMap, vec3( shadowCoord.xy + vogelDiskSample( 2, 5, phi ) * radius, shadowCoord.z ) ) +
					texture( shadowMap, vec3( shadowCoord.xy + vogelDiskSample( 3, 5, phi ) * radius, shadowCoord.z ) ) +
					texture( shadowMap, vec3( shadowCoord.xy + vogelDiskSample( 4, 5, phi ) * radius, shadowCoord.z ) )
				) * 0.2;
			}
			return mix( 1.0, shadow, shadowIntensity );
		}
	#elif defined( SHADOWMAP_TYPE_VSM )
		float getShadow( sampler2D shadowMap, vec2 shadowMapSize, float shadowIntensity, float shadowBias, float shadowRadius, vec4 shadowCoord ) {
			float shadow = 1.0;
			shadowCoord.xyz /= shadowCoord.w;
			#ifdef USE_REVERSED_DEPTH_BUFFER
				shadowCoord.z -= shadowBias;
			#else
				shadowCoord.z += shadowBias;
			#endif
			bool inFrustum = shadowCoord.x >= 0.0 && shadowCoord.x <= 1.0 && shadowCoord.y >= 0.0 && shadowCoord.y <= 1.0;
			bool frustumTest = inFrustum && shadowCoord.z <= 1.0;
			if ( frustumTest ) {
				vec2 distribution = textureLod( shadowMap, shadowCoord.xy, 0.0 ).rg;
				float mean = distribution.x;
				float variance = distribution.y * distribution.y;
				#ifdef USE_REVERSED_DEPTH_BUFFER
					float hard_shadow = step( mean, shadowCoord.z );
				#else
					float hard_shadow = step( shadowCoord.z, mean );
				#endif
				
				if ( hard_shadow == 1.0 ) {
					shadow = 1.0;
				} else {
					variance = max( variance, 0.0000001 );
					float d = shadowCoord.z - mean;
					float p_max = variance / ( variance + d * d );
					p_max = clamp( ( p_max - 0.3 ) / 0.65, 0.0, 1.0 );
					shadow = max( hard_shadow, p_max );
				}
			}
			return mix( 1.0, shadow, shadowIntensity );
		}
	#else
		float getShadow( sampler2D shadowMap, vec2 shadowMapSize, float shadowIntensity, float shadowBias, float shadowRadius, vec4 shadowCoord ) {
			float shadow = 1.0;
			shadowCoord.xyz /= shadowCoord.w;
			#ifdef USE_REVERSED_DEPTH_BUFFER
				shadowCoord.z -= shadowBias;
			#else
				shadowCoord.z += shadowBias;
			#endif
			bool inFrustum = shadowCoord.x >= 0.0 && shadowCoord.x <= 1.0 && shadowCoord.y >= 0.0 && shadowCoord.y <= 1.0;
			bool frustumTest = inFrustum && shadowCoord.z <= 1.0;
			if ( frustumTest ) {
				float depth = textureLod( shadowMap, shadowCoord.xy, 0.0 ).r;
				#ifdef USE_REVERSED_DEPTH_BUFFER
					shadow = step( depth, shadowCoord.z );
				#else
					shadow = step( shadowCoord.z, depth );
				#endif
			}
			return mix( 1.0, shadow, shadowIntensity );
		}
	#endif
	#if NUM_SUN_LIGHT_SHADOWS > 0
		float getSunShadow(
			#if defined( SHADOWMAP_TYPE_PCF )
				sampler2DShadow shadowMap,
			#else
				sampler2D shadowMap,
			#endif
			SunLightShadow sunLightShadow,
			int shadowIndex
		) {
			vec4 shadowWorldPosition = vec4( vSunShadowWorldPosition.xyz + vSunShadowWorldNormal * sunLightShadow.shadowNormalBias, 1.0 );
			float viewDepth = vSunShadowWorldPosition.w;
			int cascadeOffset = shadowIndex * SUN_LIGHT_CASCADES;
			float shadow = 1.0;
			for ( int i = SUN_LIGHT_CASCADES - 1; i >= 0; i -- ) {
				vec4 cascade = sunShadowCascade[ cascadeOffset + i ];
				if ( viewDepth >= cascade.x && viewDepth < cascade.y ) {
					float cascadeShadow = getShadow(
						shadowMap,
						sunLightShadow.shadowMapSize,
						sunLightShadow.shadowIntensity,
						sunLightShadow.shadowBias,
						sunLightShadow.shadowRadius,
						sunShadowMatrix[ cascadeOffset + i ] * shadowWorldPosition
					);
					shadow = mix( cascadeShadow, shadow, smoothstep( cascade.z, cascade.y, viewDepth ) );
				}
			}
			return shadow;
		}
	#endif
	#if NUM_POINT_LIGHT_SHADOWS > 0
	#if defined( SHADOWMAP_TYPE_PCF )
	float getPointShadow( samplerCubeShadow shadowMap, vec2 shadowMapSize, float shadowIntensity, float shadowBias, float shadowRadius, vec4 shadowCoord, float shadowCameraNear, float shadowCameraFar ) {
		float shadow = 1.0;
		vec3 lightToPosition = shadowCoord.xyz;
		vec3 bd3D = normalize( lightToPosition );
		vec3 absVec = abs( lightToPosition );
		float viewSpaceZ = max( max( absVec.x, absVec.y ), absVec.z );
		if ( viewSpaceZ - shadowCameraFar <= 0.0 && viewSpaceZ - shadowCameraNear >= 0.0 ) {
			float lightDistance = length( lightToPosition );
			float depthRange = shadowCameraFar - shadowCameraNear;
			#ifdef USE_REVERSED_DEPTH_BUFFER
				float depthA = - shadowCameraNear / depthRange - shadowBias;
				float depthB = shadowCameraNear * shadowCameraFar / ( depthRange * lightDistance );
			#else
				float depthA = shadowCameraFar / depthRange + shadowBias;
				float depthB = - shadowCameraNear * shadowCameraFar / ( depthRange * lightDistance );
			#endif
			float texelSize = shadowRadius / shadowMapSize.x;
			vec3 absDir = abs( bd3D );
			vec3 tangent = absDir.x > absDir.z ? vec3( 0.0, 1.0, 0.0 ) : vec3( 1.0, 0.0, 0.0 );
			tangent = normalize( cross( bd3D, tangent ) );
			vec3 bitangent = cross( bd3D, tangent );
			float phi = interleavedGradientNoise( gl_FragCoord.xy ) * PI2;
			shadow = 0.0;
			for ( int i = 0; i < 5; i ++ ) {
				vec2 offset = vogelDiskSample( i, 5, phi );
				vec3 direction = bd3D + ( tangent * offset.x + bitangent * offset.y ) * texelSize;
				vec3 absDirection = abs( direction );
				float dp = depthA + depthB / max( max( absDirection.x, absDirection.y ), absDirection.z );
				shadow += texture( shadowMap, vec4( direction, dp ) );
			}
			shadow *= 0.2;
		}
		return mix( 1.0, shadow, shadowIntensity );
	}
	#elif defined( SHADOWMAP_TYPE_BASIC )
	float getPointShadow( samplerCube shadowMap, vec2 shadowMapSize, float shadowIntensity, float shadowBias, float shadowRadius, vec4 shadowCoord, float shadowCameraNear, float shadowCameraFar ) {
		float shadow = 1.0;
		vec3 lightToPosition = shadowCoord.xyz;
		vec3 absVec = abs( lightToPosition );
		float viewSpaceZ = max( max( absVec.x, absVec.y ), absVec.z );
		if ( viewSpaceZ - shadowCameraFar <= 0.0 && viewSpaceZ - shadowCameraNear >= 0.0 ) {
			float dp = ( shadowCameraFar * ( viewSpaceZ - shadowCameraNear ) ) / ( viewSpaceZ * ( shadowCameraFar - shadowCameraNear ) );
			dp += shadowBias;
			vec3 bd3D = normalize( lightToPosition );
			float depth = textureLod( shadowMap, bd3D, 0.0 ).r;
			#ifdef USE_REVERSED_DEPTH_BUFFER
				depth = 1.0 - depth;
			#endif
			shadow = step( dp, depth );
		}
		return mix( 1.0, shadow, shadowIntensity );
	}
	#endif
	#endif
#endif`,shadowmap_pars_vertex:`#if NUM_SPOT_LIGHT_COORDS > 0
	uniform mat4 spotLightMatrix[ NUM_SPOT_LIGHT_COORDS ];
	varying vec4 vSpotLightCoord[ NUM_SPOT_LIGHT_COORDS ];
#endif
#ifdef USE_SHADOWMAP
	#if NUM_SUN_LIGHT_SHADOWS > 0
		varying vec4 vSunShadowWorldPosition;
		varying vec3 vSunShadowWorldNormal;
	#endif
	#if NUM_DIR_LIGHT_SHADOWS > 0
		uniform mat4 directionalShadowMatrix[ NUM_DIR_LIGHT_SHADOWS ];
		varying vec4 vDirectionalShadowCoord[ NUM_DIR_LIGHT_SHADOWS ];
		struct DirectionalLightShadow {
			float shadowIntensity;
			float shadowBias;
			float shadowNormalBias;
			float shadowRadius;
			vec2 shadowMapSize;
		};
		uniform DirectionalLightShadow directionalLightShadows[ NUM_DIR_LIGHT_SHADOWS ];
	#endif
	#if NUM_SPOT_LIGHT_SHADOWS > 0
		struct SpotLightShadow {
			float shadowIntensity;
			float shadowBias;
			float shadowNormalBias;
			float shadowRadius;
			vec2 shadowMapSize;
		};
		uniform SpotLightShadow spotLightShadows[ NUM_SPOT_LIGHT_SHADOWS ];
	#endif
	#if NUM_POINT_LIGHT_SHADOWS > 0
		uniform mat4 pointShadowMatrix[ NUM_POINT_LIGHT_SHADOWS ];
		varying vec4 vPointShadowCoord[ NUM_POINT_LIGHT_SHADOWS ];
		struct PointLightShadow {
			float shadowIntensity;
			float shadowBias;
			float shadowNormalBias;
			float shadowRadius;
			vec2 shadowMapSize;
			float shadowCameraNear;
			float shadowCameraFar;
		};
		uniform PointLightShadow pointLightShadows[ NUM_POINT_LIGHT_SHADOWS ];
	#endif
#endif`,shadowmap_vertex:`#if ( defined( USE_SHADOWMAP ) && ( NUM_DIR_LIGHT_SHADOWS > 0 || NUM_SUN_LIGHT_SHADOWS > 0 || NUM_POINT_LIGHT_SHADOWS > 0 ) ) || ( NUM_SPOT_LIGHT_COORDS > 0 )
	#ifdef HAS_NORMAL
		vec3 shadowWorldNormal = transformNormalByInverseViewMatrix( transformedNormal, viewMatrix );
	#else
		vec3 shadowWorldNormal = vec3( 0.0 );
	#endif
	vec4 shadowWorldPosition;
#endif
#if defined( USE_SHADOWMAP )
	#if NUM_SUN_LIGHT_SHADOWS > 0
		vSunShadowWorldPosition = vec4( worldPosition.xyz, - mvPosition.z );
		vSunShadowWorldNormal = shadowWorldNormal;
	#endif
	#if NUM_DIR_LIGHT_SHADOWS > 0
		#pragma unroll_loop_start
		for ( int i = 0; i < NUM_DIR_LIGHT_SHADOWS; i ++ ) {
			shadowWorldPosition = worldPosition + vec4( shadowWorldNormal * directionalLightShadows[ i ].shadowNormalBias, 0 );
			vDirectionalShadowCoord[ i ] = directionalShadowMatrix[ i ] * shadowWorldPosition;
		}
		#pragma unroll_loop_end
	#endif
	#if NUM_POINT_LIGHT_SHADOWS > 0
		#pragma unroll_loop_start
		for ( int i = 0; i < NUM_POINT_LIGHT_SHADOWS; i ++ ) {
			shadowWorldPosition = worldPosition + vec4( shadowWorldNormal * pointLightShadows[ i ].shadowNormalBias, 0 );
			vPointShadowCoord[ i ] = pointShadowMatrix[ i ] * shadowWorldPosition;
		}
		#pragma unroll_loop_end
	#endif
#endif
#if NUM_SPOT_LIGHT_COORDS > 0
	#pragma unroll_loop_start
	for ( int i = 0; i < NUM_SPOT_LIGHT_COORDS; i ++ ) {
		shadowWorldPosition = worldPosition;
		#if ( defined( USE_SHADOWMAP ) && UNROLLED_LOOP_INDEX < NUM_SPOT_LIGHT_SHADOWS )
			shadowWorldPosition.xyz += shadowWorldNormal * spotLightShadows[ i ].shadowNormalBias;
		#endif
		vSpotLightCoord[ i ] = spotLightMatrix[ i ] * shadowWorldPosition;
	}
	#pragma unroll_loop_end
#endif`,shadowmask_pars_fragment:`float getShadowMask() {
	float shadow = 1.0;
	#ifdef USE_SHADOWMAP
	#if NUM_SUN_LIGHT_SHADOWS > 0
	SunLightShadow sunLight;
	#pragma unroll_loop_start
	for ( int i = 0; i < NUM_SUN_LIGHT_SHADOWS; i ++ ) {
		sunLight = sunLightShadows[ i ];
		shadow *= receiveShadow ? getSunShadow( sunShadowMap[ i ], sunLight, UNROLLED_LOOP_INDEX ) : 1.0;
	}
	#pragma unroll_loop_end
	#endif
	#if NUM_DIR_LIGHT_SHADOWS > 0
	DirectionalLightShadow directionalLight;
	#pragma unroll_loop_start
	for ( int i = 0; i < NUM_DIR_LIGHT_SHADOWS; i ++ ) {
		directionalLight = directionalLightShadows[ i ];
		shadow *= receiveShadow ? getShadow( directionalShadowMap[ i ], directionalLight.shadowMapSize, directionalLight.shadowIntensity, directionalLight.shadowBias, directionalLight.shadowRadius, vDirectionalShadowCoord[ i ] ) : 1.0;
	}
	#pragma unroll_loop_end
	#endif
	#if NUM_SPOT_LIGHT_SHADOWS > 0
	SpotLightShadow spotLight;
	#pragma unroll_loop_start
	for ( int i = 0; i < NUM_SPOT_LIGHT_SHADOWS; i ++ ) {
		spotLight = spotLightShadows[ i ];
		shadow *= receiveShadow ? getShadow( spotShadowMap[ i ], spotLight.shadowMapSize, spotLight.shadowIntensity, spotLight.shadowBias, spotLight.shadowRadius, vSpotLightCoord[ i ] ) : 1.0;
	}
	#pragma unroll_loop_end
	#endif
	#if NUM_POINT_LIGHT_SHADOWS > 0 && ( defined( SHADOWMAP_TYPE_PCF ) || defined( SHADOWMAP_TYPE_BASIC ) )
	PointLightShadow pointLight;
	#pragma unroll_loop_start
	for ( int i = 0; i < NUM_POINT_LIGHT_SHADOWS; i ++ ) {
		pointLight = pointLightShadows[ i ];
		shadow *= receiveShadow ? getPointShadow( pointShadowMap[ i ], pointLight.shadowMapSize, pointLight.shadowIntensity, pointLight.shadowBias, pointLight.shadowRadius, vPointShadowCoord[ i ], pointLight.shadowCameraNear, pointLight.shadowCameraFar ) : 1.0;
	}
	#pragma unroll_loop_end
	#endif
	#endif
	return shadow;
}`,skinbase_vertex:`#ifdef USE_SKINNING
	mat4 boneMatX = getBoneMatrix( skinIndex.x );
	mat4 boneMatY = getBoneMatrix( skinIndex.y );
	mat4 boneMatZ = getBoneMatrix( skinIndex.z );
	mat4 boneMatW = getBoneMatrix( skinIndex.w );
#endif`,skinning_pars_vertex:`#ifdef USE_SKINNING
	uniform mat4 bindMatrix;
	uniform mat4 bindMatrixInverse;
	uniform highp sampler2D boneTexture;
	mat4 getBoneMatrix( const in float i ) {
		int size = textureSize( boneTexture, 0 ).x;
		int j = int( i ) * 4;
		int x = j % size;
		int y = j / size;
		vec4 v1 = texelFetch( boneTexture, ivec2( x, y ), 0 );
		vec4 v2 = texelFetch( boneTexture, ivec2( x + 1, y ), 0 );
		vec4 v3 = texelFetch( boneTexture, ivec2( x + 2, y ), 0 );
		vec4 v4 = texelFetch( boneTexture, ivec2( x + 3, y ), 0 );
		return mat4( v1, v2, v3, v4 );
	}
#endif`,skinning_vertex:`#ifdef USE_SKINNING
	vec4 skinVertex = bindMatrix * vec4( transformed, 1.0 );
	vec4 skinned = vec4( 0.0 );
	skinned += boneMatX * skinVertex * skinWeight.x;
	skinned += boneMatY * skinVertex * skinWeight.y;
	skinned += boneMatZ * skinVertex * skinWeight.z;
	skinned += boneMatW * skinVertex * skinWeight.w;
	transformed = ( bindMatrixInverse * skinned ).xyz;
#endif`,skinnormal_vertex:`#ifdef USE_SKINNING
	mat4 skinMatrix = mat4( 0.0 );
	skinMatrix += skinWeight.x * boneMatX;
	skinMatrix += skinWeight.y * boneMatY;
	skinMatrix += skinWeight.z * boneMatZ;
	skinMatrix += skinWeight.w * boneMatW;
	skinMatrix = bindMatrixInverse * skinMatrix * bindMatrix;
	objectNormal = vec4( skinMatrix * vec4( objectNormal, 0.0 ) ).xyz;
	#ifdef USE_TANGENT
		objectTangent = vec4( skinMatrix * vec4( objectTangent, 0.0 ) ).xyz;
	#endif
#endif`,specularmap_fragment:`float specularStrength;
#ifdef USE_SPECULARMAP
	vec4 texelSpecular = texture2D( specularMap, vSpecularMapUv );
	specularStrength = texelSpecular.r;
#else
	specularStrength = 1.0;
#endif`,specularmap_pars_fragment:`#ifdef USE_SPECULARMAP
	uniform sampler2D specularMap;
#endif`,tonemapping_fragment:`#if defined( TONE_MAPPING )
	gl_FragColor.rgb = toneMapping( gl_FragColor.rgb );
#endif`,tonemapping_pars_fragment:`#ifndef saturate
#define saturate( a ) clamp( a, 0.0, 1.0 )
#endif
uniform float toneMappingExposure;
vec3 LinearToneMapping( vec3 color ) {
	return saturate( toneMappingExposure * color );
}
vec3 ReinhardToneMapping( vec3 color ) {
	color *= toneMappingExposure;
	return saturate( color / ( vec3( 1.0 ) + color ) );
}
vec3 CineonToneMapping( vec3 color ) {
	color *= toneMappingExposure;
	color = max( vec3( 0.0 ), color - 0.004 );
	return pow( ( color * ( 6.2 * color + 0.5 ) ) / ( color * ( 6.2 * color + 1.7 ) + 0.06 ), vec3( 2.2 ) );
}
vec3 RRTAndODTFit( vec3 v ) {
	vec3 a = v * ( v + 0.0245786 ) - 0.000090537;
	vec3 b = v * ( 0.983729 * v + 0.4329510 ) + 0.238081;
	return a / b;
}
vec3 ACESFilmicToneMapping( vec3 color ) {
	const mat3 ACESInputMat = mat3(
		vec3( 0.59719, 0.07600, 0.02840 ),		vec3( 0.35458, 0.90834, 0.13383 ),
		vec3( 0.04823, 0.01566, 0.83777 )
	);
	const mat3 ACESOutputMat = mat3(
		vec3(  1.60475, -0.10208, -0.00327 ),		vec3( -0.53108,  1.10813, -0.07276 ),
		vec3( -0.07367, -0.00605,  1.07602 )
	);
	color *= toneMappingExposure / 0.6;
	color = ACESInputMat * color;
	color = RRTAndODTFit( color );
	color = ACESOutputMat * color;
	return saturate( color );
}
const mat3 LINEAR_REC2020_TO_LINEAR_SRGB = mat3(
	vec3( 1.6605, - 0.1246, - 0.0182 ),
	vec3( - 0.5876, 1.1329, - 0.1006 ),
	vec3( - 0.0728, - 0.0083, 1.1187 )
);
const mat3 LINEAR_SRGB_TO_LINEAR_REC2020 = mat3(
	vec3( 0.6274, 0.0691, 0.0164 ),
	vec3( 0.3293, 0.9195, 0.0880 ),
	vec3( 0.0433, 0.0113, 0.8956 )
);
vec3 agxDefaultContrastApprox( vec3 x ) {
	vec3 x2 = x * x;
	vec3 x4 = x2 * x2;
	return + 15.5 * x4 * x2
		- 40.14 * x4 * x
		+ 31.96 * x4
		- 6.868 * x2 * x
		+ 0.4298 * x2
		+ 0.1191 * x
		- 0.00232;
}
vec3 AgXToneMapping( vec3 color ) {
	const mat3 AgXInsetMatrix = mat3(
		vec3( 0.856627153315983, 0.137318972929847, 0.11189821299995 ),
		vec3( 0.0951212405381588, 0.761241990602591, 0.0767994186031903 ),
		vec3( 0.0482516061458583, 0.101439036467562, 0.811302368396859 )
	);
	const mat3 AgXOutsetMatrix = mat3(
		vec3( 1.1271005818144368, - 0.1413297634984383, - 0.14132976349843826 ),
		vec3( - 0.11060664309660323, 1.157823702216272, - 0.11060664309660294 ),
		vec3( - 0.016493938717834573, - 0.016493938717834257, 1.2519364065950405 )
	);
	const float AgxMinEv = - 12.47393;	const float AgxMaxEv = 4.026069;
	color *= toneMappingExposure;
	color = LINEAR_SRGB_TO_LINEAR_REC2020 * color;
	color = AgXInsetMatrix * color;
	color = max( color, 1e-10 );	color = log2( color );
	color = ( color - AgxMinEv ) / ( AgxMaxEv - AgxMinEv );
	color = clamp( color, 0.0, 1.0 );
	color = agxDefaultContrastApprox( color );
	color = AgXOutsetMatrix * color;
	color = pow( max( vec3( 0.0 ), color ), vec3( 2.2 ) );
	color = LINEAR_REC2020_TO_LINEAR_SRGB * color;
	color = clamp( color, 0.0, 1.0 );
	return color;
}
vec3 NeutralToneMapping( vec3 color ) {
	const float StartCompression = 0.8 - 0.04;
	const float Desaturation = 0.15;
	color *= toneMappingExposure;
	float x = min( color.r, min( color.g, color.b ) );
	float offset = x < 0.08 ? x - 6.25 * x * x : 0.04;
	color -= offset;
	float peak = max( color.r, max( color.g, color.b ) );
	if ( peak < StartCompression ) return color;
	float d = 1. - StartCompression;
	float newPeak = 1. - d * d / ( peak + d - StartCompression );
	color *= newPeak / peak;
	float g = 1. - 1. / ( Desaturation * ( peak - newPeak ) + 1. );
	return mix( color, vec3( newPeak ), g );
}
vec3 CustomToneMapping( vec3 color ) { return color; }`,transmission_fragment:`#ifdef USE_TRANSMISSION
	material.transmission = transmission;
	material.transmissionAlpha = 1.0;
	material.thickness = thickness;
	material.attenuationDistance = attenuationDistance;
	material.attenuationColor = attenuationColor;
	#ifdef USE_TRANSMISSIONMAP
		material.transmission *= texture2D( transmissionMap, vTransmissionMapUv ).r;
	#endif
	#ifdef USE_THICKNESSMAP
		material.thickness *= texture2D( thicknessMap, vThicknessMapUv ).g;
	#endif
	vec3 pos = vWorldPosition;
	vec3 v = normalize( cameraPosition - pos );
	vec3 n = transformNormalByInverseViewMatrix( normal, viewMatrix );
	vec4 transmitted = getIBLVolumeRefraction(
		n, v, material.roughness, material.diffuseContribution, material.specularColorBlended, material.specularF90,
		pos, modelMatrix, viewMatrix, projectionMatrix, material.dispersion, material.ior, material.thickness,
		material.attenuationColor, material.attenuationDistance );
	material.transmissionAlpha = mix( material.transmissionAlpha, transmitted.a, material.transmission );
	totalDiffuse = mix( totalDiffuse, transmitted.rgb, material.transmission );
#endif`,transmission_pars_fragment:`#ifdef USE_TRANSMISSION
	uniform float transmission;
	uniform float thickness;
	uniform float attenuationDistance;
	uniform vec3 attenuationColor;
	#ifdef USE_TRANSMISSIONMAP
		uniform sampler2D transmissionMap;
	#endif
	#ifdef USE_THICKNESSMAP
		uniform sampler2D thicknessMap;
	#endif
	uniform vec2 transmissionSamplerSize;
	uniform sampler2D transmissionSamplerMap;
	uniform mat4 modelMatrix;
	uniform mat4 projectionMatrix;
	varying vec3 vWorldPosition;
	float w0( float a ) {
		return ( 1.0 / 6.0 ) * ( a * ( a * ( - a + 3.0 ) - 3.0 ) + 1.0 );
	}
	float w1( float a ) {
		return ( 1.0 / 6.0 ) * ( a *  a * ( 3.0 * a - 6.0 ) + 4.0 );
	}
	float w2( float a ){
		return ( 1.0 / 6.0 ) * ( a * ( a * ( - 3.0 * a + 3.0 ) + 3.0 ) + 1.0 );
	}
	float w3( float a ) {
		return ( 1.0 / 6.0 ) * ( a * a * a );
	}
	float g0( float a ) {
		return w0( a ) + w1( a );
	}
	float g1( float a ) {
		return w2( a ) + w3( a );
	}
	float h0( float a ) {
		return - 1.0 + w1( a ) / ( w0( a ) + w1( a ) );
	}
	float h1( float a ) {
		return 1.0 + w3( a ) / ( w2( a ) + w3( a ) );
	}
	vec4 bicubic( sampler2D tex, vec2 uv, vec4 texelSize, float lod ) {
		uv = uv * texelSize.zw + 0.5;
		vec2 iuv = floor( uv );
		vec2 fuv = fract( uv );
		float g0x = g0( fuv.x );
		float g1x = g1( fuv.x );
		float h0x = h0( fuv.x );
		float h1x = h1( fuv.x );
		float h0y = h0( fuv.y );
		float h1y = h1( fuv.y );
		vec2 p0 = ( vec2( iuv.x + h0x, iuv.y + h0y ) - 0.5 ) * texelSize.xy;
		vec2 p1 = ( vec2( iuv.x + h1x, iuv.y + h0y ) - 0.5 ) * texelSize.xy;
		vec2 p2 = ( vec2( iuv.x + h0x, iuv.y + h1y ) - 0.5 ) * texelSize.xy;
		vec2 p3 = ( vec2( iuv.x + h1x, iuv.y + h1y ) - 0.5 ) * texelSize.xy;
		return g0( fuv.y ) * ( g0x * textureLod( tex, p0, lod ) + g1x * textureLod( tex, p1, lod ) ) +
			g1( fuv.y ) * ( g0x * textureLod( tex, p2, lod ) + g1x * textureLod( tex, p3, lod ) );
	}
	vec4 textureBicubic( sampler2D sampler, vec2 uv, float lod ) {
		vec2 fLodSize = vec2( textureSize( sampler, int( lod ) ) );
		vec2 cLodSize = vec2( textureSize( sampler, int( lod + 1.0 ) ) );
		vec2 fLodSizeInv = 1.0 / fLodSize;
		vec2 cLodSizeInv = 1.0 / cLodSize;
		vec4 fSample = bicubic( sampler, uv, vec4( fLodSizeInv, fLodSize ), floor( lod ) );
		vec4 cSample = bicubic( sampler, uv, vec4( cLodSizeInv, cLodSize ), ceil( lod ) );
		return mix( fSample, cSample, fract( lod ) );
	}
	vec3 getVolumeTransmissionRay( const in vec3 n, const in vec3 v, const in float thickness, const in float ior, const in mat4 modelMatrix ) {
		vec3 refractionVector = refract( - v, normalize( n ), 1.0 / ior );
		vec3 modelScale;
		modelScale.x = length( vec3( modelMatrix[ 0 ].xyz ) );
		modelScale.y = length( vec3( modelMatrix[ 1 ].xyz ) );
		modelScale.z = length( vec3( modelMatrix[ 2 ].xyz ) );
		return normalize( refractionVector ) * thickness * modelScale;
	}
	float applyIorToRoughness( const in float roughness, const in float ior ) {
		return roughness * clamp( ior * 2.0 - 2.0, 0.0, 1.0 );
	}
	vec4 getTransmissionSample( const in vec2 fragCoord, const in float roughness, const in float ior ) {
		float lod = log2( transmissionSamplerSize.x ) * applyIorToRoughness( roughness, ior );
		return textureBicubic( transmissionSamplerMap, fragCoord.xy, lod );
	}
	vec3 volumeAttenuation( const in float transmissionDistance, const in vec3 attenuationColor, const in float attenuationDistance ) {
		if ( isinf( attenuationDistance ) ) {
			return vec3( 1.0 );
		} else {
			vec3 attenuationCoefficient = -log( attenuationColor ) / attenuationDistance;
			vec3 transmittance = exp( - attenuationCoefficient * transmissionDistance );			return transmittance;
		}
	}
	vec4 getIBLVolumeRefraction( const in vec3 n, const in vec3 v, const in float roughness, const in vec3 diffuseColor,
		const in vec3 specularColor, const in float specularF90, const in vec3 position, const in mat4 modelMatrix,
		const in mat4 viewMatrix, const in mat4 projMatrix, const in float dispersion, const in float ior, const in float thickness,
		const in vec3 attenuationColor, const in float attenuationDistance ) {
		vec4 transmittedLight;
		vec3 transmittance;
		#ifdef USE_DISPERSION
			float halfSpread = ( ior - 1.0 ) * 0.025 * dispersion;
			vec3 iors = vec3( ior - halfSpread, ior, ior + halfSpread );
			for ( int i = 0; i < 3; i ++ ) {
				vec3 transmissionRay = getVolumeTransmissionRay( n, v, thickness, iors[ i ], modelMatrix );
				vec3 refractedRayExit = position + transmissionRay;
				vec4 ndcPos = projMatrix * viewMatrix * vec4( refractedRayExit, 1.0 );
				vec2 refractionCoords = ndcPos.xy / ndcPos.w;
				refractionCoords += 1.0;
				refractionCoords /= 2.0;
				vec4 transmissionSample = getTransmissionSample( refractionCoords, roughness, iors[ i ] );
				transmittedLight[ i ] = transmissionSample[ i ];
				transmittedLight.a += transmissionSample.a;
				transmittance[ i ] = diffuseColor[ i ] * volumeAttenuation( length( transmissionRay ), attenuationColor, attenuationDistance )[ i ];
			}
			transmittedLight.a /= 3.0;
		#else
			vec3 transmissionRay = getVolumeTransmissionRay( n, v, thickness, ior, modelMatrix );
			vec3 refractedRayExit = position + transmissionRay;
			vec4 ndcPos = projMatrix * viewMatrix * vec4( refractedRayExit, 1.0 );
			vec2 refractionCoords = ndcPos.xy / ndcPos.w;
			refractionCoords += 1.0;
			refractionCoords /= 2.0;
			transmittedLight = getTransmissionSample( refractionCoords, roughness, ior );
			transmittance = diffuseColor * volumeAttenuation( length( transmissionRay ), attenuationColor, attenuationDistance );
		#endif
		vec3 attenuatedColor = transmittance * transmittedLight.rgb;
		vec3 F = EnvironmentBRDF( n, v, specularColor, specularF90, roughness );
		float transmittanceFactor = ( transmittance.r + transmittance.g + transmittance.b ) / 3.0;
		return vec4( ( 1.0 - F ) * attenuatedColor, 1.0 - ( 1.0 - transmittedLight.a ) * transmittanceFactor );
	}
#endif`,uv_pars_fragment:`#if defined( USE_UV ) || defined( USE_ANISOTROPY )
	varying vec2 vUv;
#endif
#ifdef USE_MAP
	varying vec2 vMapUv;
#endif
#ifdef USE_ALPHAMAP
	varying vec2 vAlphaMapUv;
#endif
#ifdef USE_LIGHTMAP
	varying vec2 vLightMapUv;
#endif
#ifdef USE_AOMAP
	varying vec2 vAoMapUv;
#endif
#ifdef USE_BUMPMAP
	varying vec2 vBumpMapUv;
#endif
#ifdef USE_NORMALMAP
	varying vec2 vNormalMapUv;
#endif
#ifdef USE_EMISSIVEMAP
	varying vec2 vEmissiveMapUv;
#endif
#ifdef USE_METALNESSMAP
	varying vec2 vMetalnessMapUv;
#endif
#ifdef USE_ROUGHNESSMAP
	varying vec2 vRoughnessMapUv;
#endif
#ifdef USE_DIFFUSE_ROUGHNESSMAP
	varying vec2 vDiffuseRoughnessMapUv;
#endif
#ifdef USE_ANISOTROPYMAP
	varying vec2 vAnisotropyMapUv;
#endif
#ifdef USE_CLEARCOATMAP
	varying vec2 vClearcoatMapUv;
#endif
#ifdef USE_CLEARCOAT_NORMALMAP
	varying vec2 vClearcoatNormalMapUv;
#endif
#ifdef USE_CLEARCOAT_ROUGHNESSMAP
	varying vec2 vClearcoatRoughnessMapUv;
#endif
#ifdef USE_IRIDESCENCEMAP
	varying vec2 vIridescenceMapUv;
#endif
#ifdef USE_IRIDESCENCE_THICKNESSMAP
	varying vec2 vIridescenceThicknessMapUv;
#endif
#ifdef USE_SHEEN_COLORMAP
	varying vec2 vSheenColorMapUv;
#endif
#ifdef USE_SHEEN_ROUGHNESSMAP
	varying vec2 vSheenRoughnessMapUv;
#endif
#ifdef USE_SPECULARMAP
	varying vec2 vSpecularMapUv;
#endif
#ifdef USE_SPECULAR_COLORMAP
	varying vec2 vSpecularColorMapUv;
#endif
#ifdef USE_SPECULAR_INTENSITYMAP
	varying vec2 vSpecularIntensityMapUv;
#endif
#ifdef USE_TRANSMISSIONMAP
	uniform mat3 transmissionMapTransform;
	varying vec2 vTransmissionMapUv;
#endif
#ifdef USE_THICKNESSMAP
	uniform mat3 thicknessMapTransform;
	varying vec2 vThicknessMapUv;
#endif`,uv_pars_vertex:`#if defined( USE_UV ) || defined( USE_ANISOTROPY )
	varying vec2 vUv;
#endif
#ifdef USE_MAP
	uniform mat3 mapTransform;
	varying vec2 vMapUv;
#endif
#ifdef USE_ALPHAMAP
	uniform mat3 alphaMapTransform;
	varying vec2 vAlphaMapUv;
#endif
#ifdef USE_LIGHTMAP
	uniform mat3 lightMapTransform;
	varying vec2 vLightMapUv;
#endif
#ifdef USE_AOMAP
	uniform mat3 aoMapTransform;
	varying vec2 vAoMapUv;
#endif
#ifdef USE_BUMPMAP
	uniform mat3 bumpMapTransform;
	varying vec2 vBumpMapUv;
#endif
#ifdef USE_NORMALMAP
	uniform mat3 normalMapTransform;
	varying vec2 vNormalMapUv;
#endif
#ifdef USE_DISPLACEMENTMAP
	uniform mat3 displacementMapTransform;
	varying vec2 vDisplacementMapUv;
#endif
#ifdef USE_EMISSIVEMAP
	uniform mat3 emissiveMapTransform;
	varying vec2 vEmissiveMapUv;
#endif
#ifdef USE_METALNESSMAP
	uniform mat3 metalnessMapTransform;
	varying vec2 vMetalnessMapUv;
#endif
#ifdef USE_ROUGHNESSMAP
	uniform mat3 roughnessMapTransform;
	varying vec2 vRoughnessMapUv;
#endif
#ifdef USE_DIFFUSE_ROUGHNESSMAP
	uniform mat3 diffuseRoughnessMapTransform;
	varying vec2 vDiffuseRoughnessMapUv;
#endif
#ifdef USE_ANISOTROPYMAP
	uniform mat3 anisotropyMapTransform;
	varying vec2 vAnisotropyMapUv;
#endif
#ifdef USE_CLEARCOATMAP
	uniform mat3 clearcoatMapTransform;
	varying vec2 vClearcoatMapUv;
#endif
#ifdef USE_CLEARCOAT_NORMALMAP
	uniform mat3 clearcoatNormalMapTransform;
	varying vec2 vClearcoatNormalMapUv;
#endif
#ifdef USE_CLEARCOAT_ROUGHNESSMAP
	uniform mat3 clearcoatRoughnessMapTransform;
	varying vec2 vClearcoatRoughnessMapUv;
#endif
#ifdef USE_SHEEN_COLORMAP
	uniform mat3 sheenColorMapTransform;
	varying vec2 vSheenColorMapUv;
#endif
#ifdef USE_SHEEN_ROUGHNESSMAP
	uniform mat3 sheenRoughnessMapTransform;
	varying vec2 vSheenRoughnessMapUv;
#endif
#ifdef USE_IRIDESCENCEMAP
	uniform mat3 iridescenceMapTransform;
	varying vec2 vIridescenceMapUv;
#endif
#ifdef USE_IRIDESCENCE_THICKNESSMAP
	uniform mat3 iridescenceThicknessMapTransform;
	varying vec2 vIridescenceThicknessMapUv;
#endif
#ifdef USE_SPECULARMAP
	uniform mat3 specularMapTransform;
	varying vec2 vSpecularMapUv;
#endif
#ifdef USE_SPECULAR_COLORMAP
	uniform mat3 specularColorMapTransform;
	varying vec2 vSpecularColorMapUv;
#endif
#ifdef USE_SPECULAR_INTENSITYMAP
	uniform mat3 specularIntensityMapTransform;
	varying vec2 vSpecularIntensityMapUv;
#endif
#ifdef USE_TRANSMISSIONMAP
	uniform mat3 transmissionMapTransform;
	varying vec2 vTransmissionMapUv;
#endif
#ifdef USE_THICKNESSMAP
	uniform mat3 thicknessMapTransform;
	varying vec2 vThicknessMapUv;
#endif`,uv_vertex:`#if defined( USE_UV ) || defined( USE_ANISOTROPY )
	vUv = vec3( uv, 1 ).xy;
#endif
#ifdef USE_MAP
	vMapUv = ( mapTransform * vec3( MAP_UV, 1 ) ).xy;
#endif
#ifdef USE_ALPHAMAP
	vAlphaMapUv = ( alphaMapTransform * vec3( ALPHAMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_LIGHTMAP
	vLightMapUv = ( lightMapTransform * vec3( LIGHTMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_AOMAP
	vAoMapUv = ( aoMapTransform * vec3( AOMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_BUMPMAP
	vBumpMapUv = ( bumpMapTransform * vec3( BUMPMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_NORMALMAP
	vNormalMapUv = ( normalMapTransform * vec3( NORMALMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_DISPLACEMENTMAP
	vDisplacementMapUv = ( displacementMapTransform * vec3( DISPLACEMENTMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_EMISSIVEMAP
	vEmissiveMapUv = ( emissiveMapTransform * vec3( EMISSIVEMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_METALNESSMAP
	vMetalnessMapUv = ( metalnessMapTransform * vec3( METALNESSMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_ROUGHNESSMAP
	vRoughnessMapUv = ( roughnessMapTransform * vec3( ROUGHNESSMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_DIFFUSE_ROUGHNESSMAP
	vDiffuseRoughnessMapUv = ( diffuseRoughnessMapTransform * vec3( DIFFUSE_ROUGHNESSMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_ANISOTROPYMAP
	vAnisotropyMapUv = ( anisotropyMapTransform * vec3( ANISOTROPYMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_CLEARCOATMAP
	vClearcoatMapUv = ( clearcoatMapTransform * vec3( CLEARCOATMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_CLEARCOAT_NORMALMAP
	vClearcoatNormalMapUv = ( clearcoatNormalMapTransform * vec3( CLEARCOAT_NORMALMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_CLEARCOAT_ROUGHNESSMAP
	vClearcoatRoughnessMapUv = ( clearcoatRoughnessMapTransform * vec3( CLEARCOAT_ROUGHNESSMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_IRIDESCENCEMAP
	vIridescenceMapUv = ( iridescenceMapTransform * vec3( IRIDESCENCEMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_IRIDESCENCE_THICKNESSMAP
	vIridescenceThicknessMapUv = ( iridescenceThicknessMapTransform * vec3( IRIDESCENCE_THICKNESSMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_SHEEN_COLORMAP
	vSheenColorMapUv = ( sheenColorMapTransform * vec3( SHEEN_COLORMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_SHEEN_ROUGHNESSMAP
	vSheenRoughnessMapUv = ( sheenRoughnessMapTransform * vec3( SHEEN_ROUGHNESSMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_SPECULARMAP
	vSpecularMapUv = ( specularMapTransform * vec3( SPECULARMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_SPECULAR_COLORMAP
	vSpecularColorMapUv = ( specularColorMapTransform * vec3( SPECULAR_COLORMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_SPECULAR_INTENSITYMAP
	vSpecularIntensityMapUv = ( specularIntensityMapTransform * vec3( SPECULAR_INTENSITYMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_TRANSMISSIONMAP
	vTransmissionMapUv = ( transmissionMapTransform * vec3( TRANSMISSIONMAP_UV, 1 ) ).xy;
#endif
#ifdef USE_THICKNESSMAP
	vThicknessMapUv = ( thicknessMapTransform * vec3( THICKNESSMAP_UV, 1 ) ).xy;
#endif`,worldpos_vertex:`#if defined( USE_ENVMAP ) || defined( DISTANCE ) || defined ( USE_SHADOWMAP ) || defined ( USE_TRANSMISSION ) || NUM_SPOT_LIGHT_COORDS > 0
	vec4 worldPosition = vec4( transformed, 1.0 );
	#ifdef USE_BATCHING
		worldPosition = batchingMatrix * worldPosition;
	#endif
	#ifdef USE_INSTANCING
		worldPosition = instanceMatrix * worldPosition;
	#endif
	worldPosition = modelMatrix * worldPosition;
#endif`,background_vert:`varying vec2 vUv;
uniform mat3 uvTransform;
void main() {
	vUv = ( uvTransform * vec3( uv, 1 ) ).xy;
	gl_Position = vec4( position.xy, 1.0, 1.0 );
}`,background_frag:`uniform sampler2D t2D;
uniform float backgroundIntensity;
varying vec2 vUv;
void main() {
	vec4 texColor = texture2D( t2D, vUv );
	#ifdef DECODE_VIDEO_TEXTURE
		texColor = vec4( mix( pow( texColor.rgb * 0.9478672986 + vec3( 0.0521327014 ), vec3( 2.4 ) ), texColor.rgb * 0.0773993808, vec3( lessThanEqual( texColor.rgb, vec3( 0.04045 ) ) ) ), texColor.w );
	#endif
	texColor.rgb *= backgroundIntensity;
	gl_FragColor = texColor;
	#include <tonemapping_fragment>
	#include <colorspace_fragment>
}`,backgroundCube_vert:`varying vec3 vWorldDirection;
#include <common>
void main() {
	vWorldDirection = transformDirection( position, modelMatrix );
	#include <begin_vertex>
	#include <project_vertex>
	gl_Position.z = gl_Position.w;
}`,backgroundCube_frag:`uniform float backgroundBlurriness;
uniform float backgroundIntensity;
uniform mat3 backgroundRotation;
varying vec3 vWorldDirection;
#include <envmap_common_pars_fragment>
#ifndef ENVMAP_TYPE_PMREM
vec3 cubeDirection( int axis, float side, vec2 uv ) {
	vec3 d = vec3( 2.0 * uv - 1.0, side );
	return axis == 0 ? d.zxy : axis == 1 ? d.yzx : d;
}
vec4 sampleBlurred( vec3 direction ) {
	vec3 a = abs( direction );
	int axis = a.x > a.z && a.x > a.y ? 0 : a.z > a.y ? 2 : 1;
	vec3 d = direction / max( max( a.x, a.y ), a.z );
	float side = d[ axis ];
	vec2 uv = 0.5 * ( axis == 0 ? d.yz : axis == 1 ? d.zx : d.xy ) + 0.5;
	float size = float( textureSize( envMap, 0 ).x );
	vec2 p = uv * size - 0.5;
	vec2 i = floor( p );
	vec2 f = p - i;
	vec2 s1 = ( 1.0 + f * ( 3.0 + f * ( 3.0 - 2.0 * f ) ) ) / 6.0;
	vec2 s0 = 1.0 - s1;
	vec2 q = 1.0 - f;
	vec2 t0 = ( i + 0.5 - q * q * q / ( 6.0 * s0 ) ) / size;
	vec2 t1 = ( i + 1.5 + f * f * f / ( 6.0 * s1 ) ) / size;
	return mix(
		mix( textureCube( envMap, cubeDirection( axis, side, t0 ) ), textureCube( envMap, cubeDirection( axis, side, vec2( t1.x, t0.y ) ) ), s1.x ),
		mix( textureCube( envMap, cubeDirection( axis, side, vec2( t0.x, t1.y ) ) ), textureCube( envMap, cubeDirection( axis, side, t1 ) ), s1.x ),
		s1.y
	);
}
#endif
void main() {
	#ifdef ENVMAP_TYPE_PMREM
		vec4 texColor = textureLod( envMap, backgroundRotation * vWorldDirection, roughnessToMip( backgroundBlurriness ) );
	#else
		vec3 direction = backgroundRotation * vWorldDirection;
		vec4 texColor;
		if ( backgroundBlurriness > 0.0 ) {
			texColor = sampleBlurred( direction );
		} else {
			texColor = textureCube( envMap, direction );
		}
	#endif
	texColor.rgb *= backgroundIntensity;
	gl_FragColor = texColor;
	#include <tonemapping_fragment>
	#include <colorspace_fragment>
}`,cube_vert:`varying vec3 vWorldDirection;
#include <common>
void main() {
	vWorldDirection = transformDirection( position, modelMatrix );
	#include <begin_vertex>
	#include <project_vertex>
	gl_Position.z = gl_Position.w;
}`,cube_frag:`uniform samplerCube tCube;
uniform float tFlip;
uniform float opacity;
varying vec3 vWorldDirection;
void main() {
	vec4 texColor = textureCube( tCube, vec3( tFlip * vWorldDirection.x, vWorldDirection.yz ) );
	gl_FragColor = texColor;
	gl_FragColor.a *= opacity;
	#include <tonemapping_fragment>
	#include <colorspace_fragment>
}`,depth_vert:`#include <common>
#include <batching_pars_vertex>
#include <uv_pars_vertex>
#include <displacementmap_pars_vertex>
#include <morphtarget_pars_vertex>
#include <skinning_pars_vertex>
#include <logdepthbuf_pars_vertex>
#include <clipping_planes_pars_vertex>
varying vec2 vHighPrecisionZW;
void main() {
	#include <uv_vertex>
	#include <batching_vertex>
	#include <skinbase_vertex>
	#include <morphinstance_vertex>
	#ifdef USE_DISPLACEMENTMAP
		#include <beginnormal_vertex>
		#include <morphnormal_vertex>
		#include <skinnormal_vertex>
	#endif
	#include <begin_vertex>
	#include <morphtarget_vertex>
	#include <skinning_vertex>
	#include <displacementmap_vertex>
	#include <project_vertex>
	#include <logdepthbuf_vertex>
	#include <clipping_planes_vertex>
	vHighPrecisionZW = gl_Position.zw;
}`,depth_frag:`#if DEPTH_PACKING == 3200
	uniform float opacity;
#endif
#include <common>
#include <packing>
#include <uv_pars_fragment>
#include <map_pars_fragment>
#include <alphamap_pars_fragment>
#include <alphatest_pars_fragment>
#include <alphahash_pars_fragment>
#include <logdepthbuf_pars_fragment>
#include <clipping_planes_pars_fragment>
varying vec2 vHighPrecisionZW;
void main() {
	vec4 diffuseColor = vec4( 1.0 );
	#include <clipping_planes_fragment>
	#if DEPTH_PACKING == 3200
		diffuseColor.a = opacity;
	#endif
	#include <map_fragment>
	#include <alphamap_fragment>
	#include <alphatest_fragment>
	#include <alphahash_fragment>
	#include <logdepthbuf_fragment>
	#ifdef USE_REVERSED_DEPTH_BUFFER
		float fragCoordZ = vHighPrecisionZW[ 0 ] / vHighPrecisionZW[ 1 ];
	#else
		float fragCoordZ = 0.5 * vHighPrecisionZW[ 0 ] / vHighPrecisionZW[ 1 ] + 0.5;
	#endif
	#if DEPTH_PACKING == 3200
		gl_FragColor = vec4( vec3( 1.0 - fragCoordZ ), opacity );
	#elif DEPTH_PACKING == 3201
		gl_FragColor = packDepthToRGBA( fragCoordZ );
	#elif DEPTH_PACKING == 3202
		gl_FragColor = vec4( packDepthToRGB( fragCoordZ ), 1.0 );
	#elif DEPTH_PACKING == 3203
		gl_FragColor = vec4( packDepthToRG( fragCoordZ ), 0.0, 1.0 );
	#endif
}`,distance_vert:`#define DISTANCE
varying vec3 vWorldPosition;
#include <common>
#include <batching_pars_vertex>
#include <uv_pars_vertex>
#include <displacementmap_pars_vertex>
#include <morphtarget_pars_vertex>
#include <skinning_pars_vertex>
#include <clipping_planes_pars_vertex>
void main() {
	#include <uv_vertex>
	#include <batching_vertex>
	#include <skinbase_vertex>
	#include <morphinstance_vertex>
	#ifdef USE_DISPLACEMENTMAP
		#include <beginnormal_vertex>
		#include <morphnormal_vertex>
		#include <skinnormal_vertex>
	#endif
	#include <begin_vertex>
	#include <morphtarget_vertex>
	#include <skinning_vertex>
	#include <displacementmap_vertex>
	#include <project_vertex>
	#include <worldpos_vertex>
	#include <clipping_planes_vertex>
	vWorldPosition = worldPosition.xyz;
}`,distance_frag:`#define DISTANCE
uniform vec3 referencePosition;
uniform float nearDistance;
uniform float farDistance;
varying vec3 vWorldPosition;
#include <common>
#include <uv_pars_fragment>
#include <map_pars_fragment>
#include <alphamap_pars_fragment>
#include <alphatest_pars_fragment>
#include <alphahash_pars_fragment>
#include <clipping_planes_pars_fragment>
void main() {
	vec4 diffuseColor = vec4( 1.0 );
	#include <clipping_planes_fragment>
	#include <map_fragment>
	#include <alphamap_fragment>
	#include <alphatest_fragment>
	#include <alphahash_fragment>
	float dist = length( vWorldPosition - referencePosition );
	dist = ( dist - nearDistance ) / ( farDistance - nearDistance );
	dist = saturate( dist );
	gl_FragColor = vec4( dist, 0.0, 0.0, 1.0 );
}`,equirect_vert:`varying vec3 vWorldDirection;
#include <common>
void main() {
	vWorldDirection = transformDirection( position, modelMatrix );
	#include <begin_vertex>
	#include <project_vertex>
}`,equirect_frag:`uniform sampler2D tEquirect;
varying vec3 vWorldDirection;
#include <common>
void main() {
	vec3 direction = normalize( vWorldDirection );
	vec2 sampleUV = equirectUv( direction );
	gl_FragColor = texture2D( tEquirect, sampleUV );
	#include <tonemapping_fragment>
	#include <colorspace_fragment>
}`,linedashed_vert:`uniform float scale;
attribute float lineDistance;
varying float vLineDistance;
#include <common>
#include <uv_pars_vertex>
#include <color_pars_vertex>
#include <fog_pars_vertex>
#include <morphtarget_pars_vertex>
#include <logdepthbuf_pars_vertex>
#include <clipping_planes_pars_vertex>
void main() {
	vLineDistance = scale * lineDistance;
	#include <uv_vertex>
	#include <color_vertex>
	#include <morphinstance_vertex>
	#include <morphcolor_vertex>
	#include <begin_vertex>
	#include <morphtarget_vertex>
	#include <project_vertex>
	#include <logdepthbuf_vertex>
	#include <clipping_planes_vertex>
	#include <fog_vertex>
}`,linedashed_frag:`uniform vec3 diffuse;
uniform float opacity;
uniform float dashSize;
uniform float totalSize;
varying float vLineDistance;
#include <common>
#include <color_pars_fragment>
#include <uv_pars_fragment>
#include <map_pars_fragment>
#include <fog_pars_fragment>
#include <logdepthbuf_pars_fragment>
#include <clipping_planes_pars_fragment>
void main() {
	vec4 diffuseColor = vec4( diffuse, opacity );
	#include <clipping_planes_fragment>
	if ( mod( vLineDistance, totalSize ) > dashSize ) {
		discard;
	}
	vec3 outgoingLight = vec3( 0.0 );
	#include <logdepthbuf_fragment>
	#include <map_fragment>
	#include <color_fragment>
	outgoingLight = diffuseColor.rgb;
	#include <opaque_fragment>
	#include <tonemapping_fragment>
	#include <colorspace_fragment>
	#include <fog_fragment>
	#include <premultiplied_alpha_fragment>
}`,meshbasic_vert:`#include <common>
#include <batching_pars_vertex>
#include <uv_pars_vertex>
#include <envmap_pars_vertex>
#include <color_pars_vertex>
#include <fog_pars_vertex>
#include <morphtarget_pars_vertex>
#include <skinning_pars_vertex>
#include <logdepthbuf_pars_vertex>
#include <clipping_planes_pars_vertex>
void main() {
	#include <uv_vertex>
	#include <color_vertex>
	#include <morphinstance_vertex>
	#include <morphcolor_vertex>
	#include <batching_vertex>
	#if defined ( USE_ENVMAP ) || defined ( USE_SKINNING )
		#include <beginnormal_vertex>
		#include <morphnormal_vertex>
		#include <skinbase_vertex>
		#include <skinnormal_vertex>
		#include <defaultnormal_vertex>
	#endif
	#include <begin_vertex>
	#include <morphtarget_vertex>
	#include <skinning_vertex>
	#include <project_vertex>
	#include <logdepthbuf_vertex>
	#include <clipping_planes_vertex>
	#include <worldpos_vertex>
	#include <envmap_vertex>
	#include <fog_vertex>
}`,meshbasic_frag:`uniform vec3 diffuse;
uniform float opacity;
#ifndef FLAT_SHADED
	varying vec3 vNormal;
#endif
#include <common>
#include <dithering_pars_fragment>
#include <color_pars_fragment>
#include <uv_pars_fragment>
#include <map_pars_fragment>
#include <alphamap_pars_fragment>
#include <alphatest_pars_fragment>
#include <alphahash_pars_fragment>
#include <aomap_pars_fragment>
#include <lightmap_pars_fragment>
#include <envmap_common_pars_fragment>
#include <envmap_pars_fragment>
#include <fog_pars_fragment>
#include <specularmap_pars_fragment>
#include <logdepthbuf_pars_fragment>
#include <clipping_planes_pars_fragment>
void main() {
	vec4 diffuseColor = vec4( diffuse, opacity );
	#include <clipping_planes_fragment>
	#include <logdepthbuf_fragment>
	#include <map_fragment>
	#include <color_fragment>
	#include <alphamap_fragment>
	#include <alphatest_fragment>
	#include <alphahash_fragment>
	#include <specularmap_fragment>
	ReflectedLight reflectedLight = ReflectedLight( vec3( 0.0 ), vec3( 0.0 ), vec3( 0.0 ), vec3( 0.0 ) );
	#ifdef USE_LIGHTMAP
		vec4 lightMapTexel = texture2D( lightMap, vLightMapUv );
		reflectedLight.indirectDiffuse += lightMapTexel.rgb * lightMapIntensity * RECIPROCAL_PI;
	#else
		reflectedLight.indirectDiffuse += vec3( 1.0 );
	#endif
	#include <aomap_fragment>
	reflectedLight.indirectDiffuse *= diffuseColor.rgb;
	vec3 outgoingLight = reflectedLight.indirectDiffuse;
	#include <envmap_fragment>
	#include <opaque_fragment>
	#include <tonemapping_fragment>
	#include <colorspace_fragment>
	#include <fog_fragment>
	#include <premultiplied_alpha_fragment>
	#include <dithering_fragment>
}`,meshlambert_vert:`#define LAMBERT
varying vec3 vViewPosition;
#include <common>
#include <batching_pars_vertex>
#include <uv_pars_vertex>
#include <displacementmap_pars_vertex>
#include <envmap_pars_vertex>
#include <color_pars_vertex>
#include <fog_pars_vertex>
#include <normal_pars_vertex>
#include <morphtarget_pars_vertex>
#include <skinning_pars_vertex>
#include <shadowmap_pars_vertex>
#include <logdepthbuf_pars_vertex>
#include <clipping_planes_pars_vertex>
void main() {
	#include <uv_vertex>
	#include <color_vertex>
	#include <morphinstance_vertex>
	#include <morphcolor_vertex>
	#include <batching_vertex>
	#include <beginnormal_vertex>
	#include <morphnormal_vertex>
	#include <skinbase_vertex>
	#include <skinnormal_vertex>
	#include <defaultnormal_vertex>
	#include <normal_vertex>
	#include <begin_vertex>
	#include <morphtarget_vertex>
	#include <skinning_vertex>
	#include <displacementmap_vertex>
	#include <project_vertex>
	#include <logdepthbuf_vertex>
	#include <clipping_planes_vertex>
	vViewPosition = - mvPosition.xyz;
	#include <worldpos_vertex>
	#include <envmap_vertex>
	#include <shadowmap_vertex>
	#include <fog_vertex>
}`,meshlambert_frag:`#define LAMBERT
uniform vec3 diffuse;
uniform vec3 emissive;
uniform float opacity;
#include <common>
#include <dithering_pars_fragment>
#include <color_pars_fragment>
#include <uv_pars_fragment>
#include <map_pars_fragment>
#include <alphamap_pars_fragment>
#include <alphatest_pars_fragment>
#include <alphahash_pars_fragment>
#include <aomap_pars_fragment>
#include <lightmap_pars_fragment>
#include <emissivemap_pars_fragment>
#include <envmap_common_pars_fragment>
#include <envmap_pars_fragment>
#include <envmap_physical_pars_fragment>
#include <fog_pars_fragment>
#include <bsdfs>
#include <lights_pars_begin>
#include <normal_pars_fragment>
#include <lights_lambert_pars_fragment>
#include <shadowmap_pars_fragment>
#include <bumpmap_pars_fragment>
#include <normalmap_pars_fragment>
#include <specularmap_pars_fragment>
#include <logdepthbuf_pars_fragment>
#include <clipping_planes_pars_fragment>
void main() {
	vec4 diffuseColor = vec4( diffuse, opacity );
	#include <clipping_planes_fragment>
	ReflectedLight reflectedLight = ReflectedLight( vec3( 0.0 ), vec3( 0.0 ), vec3( 0.0 ), vec3( 0.0 ) );
	vec3 totalEmissiveRadiance = emissive;
	#include <logdepthbuf_fragment>
	#include <map_fragment>
	#include <color_fragment>
	#include <alphamap_fragment>
	#include <alphatest_fragment>
	#include <alphahash_fragment>
	#include <specularmap_fragment>
	#include <normal_fragment_begin>
	#include <normal_fragment_maps>
	#include <emissivemap_fragment>
	#include <lights_lambert_fragment>
	#include <lights_fragment_begin>
	#include <lights_fragment_maps>
	#include <lights_fragment_end>
	#include <aomap_fragment>
	vec3 outgoingLight = reflectedLight.directDiffuse + reflectedLight.indirectDiffuse + totalEmissiveRadiance;
	#include <envmap_fragment>
	#include <opaque_fragment>
	#include <tonemapping_fragment>
	#include <colorspace_fragment>
	#include <fog_fragment>
	#include <premultiplied_alpha_fragment>
	#include <dithering_fragment>
}`,meshmatcap_vert:`#define MATCAP
varying vec3 vViewPosition;
#include <common>
#include <batching_pars_vertex>
#include <uv_pars_vertex>
#include <color_pars_vertex>
#include <displacementmap_pars_vertex>
#include <fog_pars_vertex>
#include <normal_pars_vertex>
#include <morphtarget_pars_vertex>
#include <skinning_pars_vertex>
#include <logdepthbuf_pars_vertex>
#include <clipping_planes_pars_vertex>
void main() {
	#include <uv_vertex>
	#include <color_vertex>
	#include <morphinstance_vertex>
	#include <morphcolor_vertex>
	#include <batching_vertex>
	#include <beginnormal_vertex>
	#include <morphnormal_vertex>
	#include <skinbase_vertex>
	#include <skinnormal_vertex>
	#include <defaultnormal_vertex>
	#include <normal_vertex>
	#include <begin_vertex>
	#include <morphtarget_vertex>
	#include <skinning_vertex>
	#include <displacementmap_vertex>
	#include <project_vertex>
	#include <logdepthbuf_vertex>
	#include <clipping_planes_vertex>
	#include <fog_vertex>
	vViewPosition = - mvPosition.xyz;
}`,meshmatcap_frag:`#define MATCAP
uniform vec3 diffuse;
uniform float opacity;
uniform sampler2D matcap;
varying vec3 vViewPosition;
#include <common>
#include <dithering_pars_fragment>
#include <color_pars_fragment>
#include <uv_pars_fragment>
#include <map_pars_fragment>
#include <alphamap_pars_fragment>
#include <alphatest_pars_fragment>
#include <alphahash_pars_fragment>
#include <fog_pars_fragment>
#include <normal_pars_fragment>
#include <bumpmap_pars_fragment>
#include <normalmap_pars_fragment>
#include <logdepthbuf_pars_fragment>
#include <clipping_planes_pars_fragment>
void main() {
	vec4 diffuseColor = vec4( diffuse, opacity );
	#include <clipping_planes_fragment>
	#include <logdepthbuf_fragment>
	#include <map_fragment>
	#include <color_fragment>
	#include <alphamap_fragment>
	#include <alphatest_fragment>
	#include <alphahash_fragment>
	#include <normal_fragment_begin>
	#include <normal_fragment_maps>
	vec3 viewDir = normalize( vViewPosition );
	vec3 x = normalize( vec3( viewDir.z, 0.0, - viewDir.x ) );
	vec3 y = cross( viewDir, x );
	vec2 uv = vec2( dot( x, normal ), dot( y, normal ) ) * 0.495 + 0.5;
	#ifdef USE_MATCAP
		vec4 matcapColor = texture2D( matcap, uv );
	#else
		vec4 matcapColor = vec4( vec3( mix( 0.2, 0.8, uv.y ) ), 1.0 );
	#endif
	vec3 outgoingLight = diffuseColor.rgb * matcapColor.rgb;
	#include <opaque_fragment>
	#include <tonemapping_fragment>
	#include <colorspace_fragment>
	#include <fog_fragment>
	#include <premultiplied_alpha_fragment>
	#include <dithering_fragment>
}`,meshnormal_vert:`#define NORMAL
#if defined( FLAT_SHADED ) || defined( USE_BUMPMAP ) || defined( USE_NORMALMAP_TANGENTSPACE )
	varying vec3 vViewPosition;
#endif
#include <common>
#include <batching_pars_vertex>
#include <uv_pars_vertex>
#include <displacementmap_pars_vertex>
#include <normal_pars_vertex>
#include <morphtarget_pars_vertex>
#include <skinning_pars_vertex>
#include <logdepthbuf_pars_vertex>
#include <clipping_planes_pars_vertex>
void main() {
	#include <uv_vertex>
	#include <batching_vertex>
	#include <beginnormal_vertex>
	#include <morphinstance_vertex>
	#include <morphnormal_vertex>
	#include <skinbase_vertex>
	#include <skinnormal_vertex>
	#include <defaultnormal_vertex>
	#include <normal_vertex>
	#include <begin_vertex>
	#include <morphtarget_vertex>
	#include <skinning_vertex>
	#include <displacementmap_vertex>
	#include <project_vertex>
	#include <logdepthbuf_vertex>
	#include <clipping_planes_vertex>
#if defined( FLAT_SHADED ) || defined( USE_BUMPMAP ) || defined( USE_NORMALMAP_TANGENTSPACE )
	vViewPosition = - mvPosition.xyz;
#endif
}`,meshnormal_frag:`#define NORMAL
uniform float opacity;
#if defined( FLAT_SHADED ) || defined( USE_BUMPMAP ) || defined( USE_NORMALMAP_TANGENTSPACE )
	varying vec3 vViewPosition;
#endif
#include <uv_pars_fragment>
#include <normal_pars_fragment>
#include <bumpmap_pars_fragment>
#include <normalmap_pars_fragment>
#include <logdepthbuf_pars_fragment>
#include <clipping_planes_pars_fragment>
void main() {
	vec4 diffuseColor = vec4( 0.0, 0.0, 0.0, opacity );
	#include <clipping_planes_fragment>
	#include <logdepthbuf_fragment>
	#include <normal_fragment_begin>
	#include <normal_fragment_maps>
	gl_FragColor = vec4( normalize( normal ) * 0.5 + 0.5, diffuseColor.a );
	#ifdef OPAQUE
		gl_FragColor.a = 1.0;
	#endif
}`,meshphong_vert:`#define PHONG
varying vec3 vViewPosition;
#include <common>
#include <batching_pars_vertex>
#include <uv_pars_vertex>
#include <displacementmap_pars_vertex>
#include <envmap_pars_vertex>
#include <color_pars_vertex>
#include <fog_pars_vertex>
#include <normal_pars_vertex>
#include <morphtarget_pars_vertex>
#include <skinning_pars_vertex>
#include <shadowmap_pars_vertex>
#include <logdepthbuf_pars_vertex>
#include <clipping_planes_pars_vertex>
void main() {
	#include <uv_vertex>
	#include <color_vertex>
	#include <morphcolor_vertex>
	#include <batching_vertex>
	#include <beginnormal_vertex>
	#include <morphinstance_vertex>
	#include <morphnormal_vertex>
	#include <skinbase_vertex>
	#include <skinnormal_vertex>
	#include <defaultnormal_vertex>
	#include <normal_vertex>
	#include <begin_vertex>
	#include <morphtarget_vertex>
	#include <skinning_vertex>
	#include <displacementmap_vertex>
	#include <project_vertex>
	#include <logdepthbuf_vertex>
	#include <clipping_planes_vertex>
	vViewPosition = - mvPosition.xyz;
	#include <worldpos_vertex>
	#include <envmap_vertex>
	#include <shadowmap_vertex>
	#include <fog_vertex>
}`,meshphong_frag:`#define PHONG
uniform vec3 diffuse;
uniform vec3 emissive;
uniform vec3 specular;
uniform float shininess;
uniform float opacity;
#include <common>
#include <dithering_pars_fragment>
#include <color_pars_fragment>
#include <uv_pars_fragment>
#include <map_pars_fragment>
#include <alphamap_pars_fragment>
#include <alphatest_pars_fragment>
#include <alphahash_pars_fragment>
#include <aomap_pars_fragment>
#include <lightmap_pars_fragment>
#include <emissivemap_pars_fragment>
#include <envmap_common_pars_fragment>
#include <envmap_pars_fragment>
#include <envmap_physical_pars_fragment>
#include <fog_pars_fragment>
#include <bsdfs>
#include <lights_pars_begin>
#include <normal_pars_fragment>
#include <lights_phong_pars_fragment>
#include <shadowmap_pars_fragment>
#include <bumpmap_pars_fragment>
#include <normalmap_pars_fragment>
#include <specularmap_pars_fragment>
#include <logdepthbuf_pars_fragment>
#include <clipping_planes_pars_fragment>
void main() {
	vec4 diffuseColor = vec4( diffuse, opacity );
	#include <clipping_planes_fragment>
	ReflectedLight reflectedLight = ReflectedLight( vec3( 0.0 ), vec3( 0.0 ), vec3( 0.0 ), vec3( 0.0 ) );
	vec3 totalEmissiveRadiance = emissive;
	#include <logdepthbuf_fragment>
	#include <map_fragment>
	#include <color_fragment>
	#include <alphamap_fragment>
	#include <alphatest_fragment>
	#include <alphahash_fragment>
	#include <specularmap_fragment>
	#include <normal_fragment_begin>
	#include <normal_fragment_maps>
	#include <emissivemap_fragment>
	#include <lights_phong_fragment>
	#include <lights_fragment_begin>
	#include <lights_fragment_maps>
	#include <lights_fragment_end>
	#include <aomap_fragment>
	vec3 outgoingLight = reflectedLight.directDiffuse + reflectedLight.indirectDiffuse + reflectedLight.directSpecular + reflectedLight.indirectSpecular + totalEmissiveRadiance;
	#include <envmap_fragment>
	#include <opaque_fragment>
	#include <tonemapping_fragment>
	#include <colorspace_fragment>
	#include <fog_fragment>
	#include <premultiplied_alpha_fragment>
	#include <dithering_fragment>
}`,meshphysical_vert:`#define STANDARD
varying vec3 vViewPosition;
#ifdef USE_TRANSMISSION
	varying vec3 vWorldPosition;
#endif
#include <common>
#include <batching_pars_vertex>
#include <uv_pars_vertex>
#include <displacementmap_pars_vertex>
#include <color_pars_vertex>
#include <fog_pars_vertex>
#include <normal_pars_vertex>
#include <morphtarget_pars_vertex>
#include <skinning_pars_vertex>
#include <shadowmap_pars_vertex>
#include <logdepthbuf_pars_vertex>
#include <clipping_planes_pars_vertex>
void main() {
	#include <uv_vertex>
	#include <color_vertex>
	#include <morphinstance_vertex>
	#include <morphcolor_vertex>
	#include <batching_vertex>
	#include <beginnormal_vertex>
	#include <morphnormal_vertex>
	#include <skinbase_vertex>
	#include <skinnormal_vertex>
	#include <defaultnormal_vertex>
	#include <normal_vertex>
	#include <begin_vertex>
	#include <morphtarget_vertex>
	#include <skinning_vertex>
	#include <displacementmap_vertex>
	#include <project_vertex>
	#include <logdepthbuf_vertex>
	#include <clipping_planes_vertex>
	vViewPosition = - mvPosition.xyz;
	#include <worldpos_vertex>
	#include <shadowmap_vertex>
	#include <fog_vertex>
#ifdef USE_TRANSMISSION
	vWorldPosition = worldPosition.xyz;
#endif
}`,meshphysical_frag:`#define STANDARD
#ifdef PHYSICAL
	#define IOR
	#define USE_SPECULAR
#endif
uniform vec3 diffuse;
uniform vec3 emissive;
uniform float roughness;
uniform float metalness;
uniform float opacity;
#ifdef IOR
	uniform float ior;
#endif
#ifdef USE_SPECULAR
	uniform float specularIntensity;
	uniform vec3 specularColor;
	#ifdef USE_SPECULAR_COLORMAP
		uniform sampler2D specularColorMap;
	#endif
	#ifdef USE_SPECULAR_INTENSITYMAP
		uniform sampler2D specularIntensityMap;
	#endif
#endif
#ifdef USE_CLEARCOAT
	uniform float clearcoat;
	uniform float clearcoatRoughness;
#endif
#ifdef USE_DIFFUSE_ROUGHNESS
	uniform float diffuseRoughness;
	#ifdef USE_DIFFUSE_ROUGHNESSMAP
		uniform sampler2D diffuseRoughnessMap;
	#endif
#endif
#ifdef USE_DISPERSION
	uniform float dispersion;
#endif
#ifdef USE_RETROREFLECTION
	uniform float retroreflectivity;
#endif
#ifdef USE_IRIDESCENCE
	uniform float iridescence;
	uniform float iridescenceIOR;
	uniform float iridescenceThicknessMinimum;
	uniform float iridescenceThicknessMaximum;
#endif
#ifdef USE_SHEEN
	uniform vec3 sheenColor;
	uniform float sheenRoughness;
	#ifdef USE_SHEEN_COLORMAP
		uniform sampler2D sheenColorMap;
	#endif
	#ifdef USE_SHEEN_ROUGHNESSMAP
		uniform sampler2D sheenRoughnessMap;
	#endif
#endif
#ifdef USE_ANISOTROPY
	uniform vec2 anisotropyVector;
	#ifdef USE_ANISOTROPYMAP
		uniform sampler2D anisotropyMap;
	#endif
#endif
varying vec3 vViewPosition;
#include <common>
#include <dithering_pars_fragment>
#include <color_pars_fragment>
#include <uv_pars_fragment>
#include <map_pars_fragment>
#include <alphamap_pars_fragment>
#include <alphatest_pars_fragment>
#include <alphahash_pars_fragment>
#include <aomap_pars_fragment>
#include <lightmap_pars_fragment>
#include <emissivemap_pars_fragment>
#include <iridescence_fragment>
#include <envmap_common_pars_fragment>
#include <envmap_physical_pars_fragment>
#include <fog_pars_fragment>
#include <lights_pars_begin>
#include <normal_pars_fragment>
#include <lights_physical_pars_fragment>
#include <transmission_pars_fragment>
#include <shadowmap_pars_fragment>
#include <bumpmap_pars_fragment>
#include <normalmap_pars_fragment>
#include <clearcoat_pars_fragment>
#include <iridescence_pars_fragment>
#include <roughnessmap_pars_fragment>
#include <metalnessmap_pars_fragment>
#include <logdepthbuf_pars_fragment>
#include <clipping_planes_pars_fragment>
void main() {
	vec4 diffuseColor = vec4( diffuse, opacity );
	#include <clipping_planes_fragment>
	ReflectedLight reflectedLight = ReflectedLight( vec3( 0.0 ), vec3( 0.0 ), vec3( 0.0 ), vec3( 0.0 ) );
	vec3 totalEmissiveRadiance = emissive;
	#include <logdepthbuf_fragment>
	#include <map_fragment>
	#include <color_fragment>
	#include <alphamap_fragment>
	#include <alphatest_fragment>
	#include <alphahash_fragment>
	#include <roughnessmap_fragment>
	#include <metalnessmap_fragment>
	#include <normal_fragment_begin>
	#include <normal_fragment_maps>
	#include <clearcoat_normal_fragment_begin>
	#include <clearcoat_normal_fragment_maps>
	#include <emissivemap_fragment>
	#include <lights_physical_fragment>
	#include <lights_fragment_begin>
	#include <lights_fragment_maps>
	#include <lights_fragment_end>
	#include <aomap_fragment>
	vec3 totalDiffuse = reflectedLight.directDiffuse + reflectedLight.indirectDiffuse;
	vec3 totalSpecular = reflectedLight.directSpecular + reflectedLight.indirectSpecular;
	#include <transmission_fragment>
	vec3 outgoingLight = totalDiffuse + totalSpecular + totalEmissiveRadiance;
	#ifdef USE_SHEEN
 
		outgoingLight = outgoingLight + sheenSpecularDirect + sheenSpecularIndirect;
 
 	#endif
	#ifdef USE_CLEARCOAT
		float dotNVcc = saturate( dot( geometryClearcoatNormal, geometryViewDir ) );
		vec3 Fcc = F_Schlick( material.clearcoatF0, material.clearcoatF90, dotNVcc );
		outgoingLight = outgoingLight * ( 1.0 - material.clearcoat * Fcc ) + ( clearcoatSpecularDirect + clearcoatSpecularIndirect ) * material.clearcoat;
	#endif
	#include <opaque_fragment>
	#include <tonemapping_fragment>
	#include <colorspace_fragment>
	#include <fog_fragment>
	#include <premultiplied_alpha_fragment>
	#include <dithering_fragment>
}`,meshtoon_vert:`#define TOON
varying vec3 vViewPosition;
#include <common>
#include <batching_pars_vertex>
#include <uv_pars_vertex>
#include <displacementmap_pars_vertex>
#include <color_pars_vertex>
#include <fog_pars_vertex>
#include <normal_pars_vertex>
#include <morphtarget_pars_vertex>
#include <skinning_pars_vertex>
#include <shadowmap_pars_vertex>
#include <logdepthbuf_pars_vertex>
#include <clipping_planes_pars_vertex>
void main() {
	#include <uv_vertex>
	#include <color_vertex>
	#include <morphinstance_vertex>
	#include <morphcolor_vertex>
	#include <batching_vertex>
	#include <beginnormal_vertex>
	#include <morphnormal_vertex>
	#include <skinbase_vertex>
	#include <skinnormal_vertex>
	#include <defaultnormal_vertex>
	#include <normal_vertex>
	#include <begin_vertex>
	#include <morphtarget_vertex>
	#include <skinning_vertex>
	#include <displacementmap_vertex>
	#include <project_vertex>
	#include <logdepthbuf_vertex>
	#include <clipping_planes_vertex>
	vViewPosition = - mvPosition.xyz;
	#include <worldpos_vertex>
	#include <shadowmap_vertex>
	#include <fog_vertex>
}`,meshtoon_frag:`#define TOON
uniform vec3 diffuse;
uniform vec3 emissive;
uniform float opacity;
#include <common>
#include <dithering_pars_fragment>
#include <color_pars_fragment>
#include <uv_pars_fragment>
#include <map_pars_fragment>
#include <alphamap_pars_fragment>
#include <alphatest_pars_fragment>
#include <alphahash_pars_fragment>
#include <aomap_pars_fragment>
#include <lightmap_pars_fragment>
#include <emissivemap_pars_fragment>
#include <gradientmap_pars_fragment>
#include <fog_pars_fragment>
#include <bsdfs>
#include <lights_pars_begin>
#include <normal_pars_fragment>
#include <lights_toon_pars_fragment>
#include <shadowmap_pars_fragment>
#include <bumpmap_pars_fragment>
#include <normalmap_pars_fragment>
#include <logdepthbuf_pars_fragment>
#include <clipping_planes_pars_fragment>
void main() {
	vec4 diffuseColor = vec4( diffuse, opacity );
	#include <clipping_planes_fragment>
	ReflectedLight reflectedLight = ReflectedLight( vec3( 0.0 ), vec3( 0.0 ), vec3( 0.0 ), vec3( 0.0 ) );
	vec3 totalEmissiveRadiance = emissive;
	#include <logdepthbuf_fragment>
	#include <map_fragment>
	#include <color_fragment>
	#include <alphamap_fragment>
	#include <alphatest_fragment>
	#include <alphahash_fragment>
	#include <normal_fragment_begin>
	#include <normal_fragment_maps>
	#include <emissivemap_fragment>
	#include <lights_toon_fragment>
	#include <lights_fragment_begin>
	#include <lights_fragment_maps>
	#include <lights_fragment_end>
	#include <aomap_fragment>
	vec3 outgoingLight = reflectedLight.directDiffuse + reflectedLight.indirectDiffuse + totalEmissiveRadiance;
	#include <opaque_fragment>
	#include <tonemapping_fragment>
	#include <colorspace_fragment>
	#include <fog_fragment>
	#include <premultiplied_alpha_fragment>
	#include <dithering_fragment>
}`,points_vert:`uniform float size;
uniform float scale;
#include <common>
#include <color_pars_vertex>
#include <fog_pars_vertex>
#include <morphtarget_pars_vertex>
#include <logdepthbuf_pars_vertex>
#include <clipping_planes_pars_vertex>
#ifdef USE_POINTS_UV
	varying vec2 vUv;
	uniform mat3 uvTransform;
#endif
void main() {
	#ifdef USE_POINTS_UV
		vUv = ( uvTransform * vec3( uv, 1 ) ).xy;
	#endif
	#include <color_vertex>
	#include <morphinstance_vertex>
	#include <morphcolor_vertex>
	#include <begin_vertex>
	#include <morphtarget_vertex>
	#include <project_vertex>
	gl_PointSize = size;
	#ifdef USE_SIZEATTENUATION
		bool isPerspective = isPerspectiveMatrix( projectionMatrix );
		if ( isPerspective ) gl_PointSize *= ( scale / - mvPosition.z );
	#endif
	#include <logdepthbuf_vertex>
	#include <clipping_planes_vertex>
	#include <worldpos_vertex>
	#include <fog_vertex>
}`,points_frag:`uniform vec3 diffuse;
uniform float opacity;
#include <common>
#include <color_pars_fragment>
#include <map_particle_pars_fragment>
#include <alphatest_pars_fragment>
#include <alphahash_pars_fragment>
#include <fog_pars_fragment>
#include <logdepthbuf_pars_fragment>
#include <clipping_planes_pars_fragment>
void main() {
	vec4 diffuseColor = vec4( diffuse, opacity );
	#include <clipping_planes_fragment>
	vec3 outgoingLight = vec3( 0.0 );
	#include <logdepthbuf_fragment>
	#include <map_particle_fragment>
	#include <color_fragment>
	#include <alphatest_fragment>
	#include <alphahash_fragment>
	outgoingLight = diffuseColor.rgb;
	#include <opaque_fragment>
	#include <tonemapping_fragment>
	#include <colorspace_fragment>
	#include <fog_fragment>
	#include <premultiplied_alpha_fragment>
}`,shadow_vert:`#include <common>
#include <batching_pars_vertex>
#include <fog_pars_vertex>
#include <morphtarget_pars_vertex>
#include <skinning_pars_vertex>
#include <logdepthbuf_pars_vertex>
#include <shadowmap_pars_vertex>
void main() {
	#include <batching_vertex>
	#include <beginnormal_vertex>
	#include <morphinstance_vertex>
	#include <morphnormal_vertex>
	#include <skinbase_vertex>
	#include <skinnormal_vertex>
	#include <defaultnormal_vertex>
	#include <begin_vertex>
	#include <morphtarget_vertex>
	#include <skinning_vertex>
	#include <project_vertex>
	#include <logdepthbuf_vertex>
	#include <worldpos_vertex>
	#include <shadowmap_vertex>
	#include <fog_vertex>
}`,shadow_frag:`uniform vec3 color;
uniform float opacity;
#include <common>
#include <fog_pars_fragment>
#include <bsdfs>
#include <lights_pars_begin>
#include <logdepthbuf_pars_fragment>
#include <shadowmap_pars_fragment>
#include <shadowmask_pars_fragment>
void main() {
	#include <logdepthbuf_fragment>
	gl_FragColor = vec4( color, opacity * ( 1.0 - getShadowMask() ) );
	#include <tonemapping_fragment>
	#include <colorspace_fragment>
	#include <fog_fragment>
	#include <premultiplied_alpha_fragment>
}`,sprite_vert:`uniform float rotation;
uniform vec2 center;
#include <common>
#include <uv_pars_vertex>
#include <fog_pars_vertex>
#include <logdepthbuf_pars_vertex>
#include <clipping_planes_pars_vertex>
void main() {
	#include <uv_vertex>
	vec4 mvPosition = modelViewMatrix[ 3 ];
	vec2 scale = vec2( length( modelMatrix[ 0 ].xyz ), length( modelMatrix[ 1 ].xyz ) );
	#ifndef USE_SIZEATTENUATION
		bool isPerspective = isPerspectiveMatrix( projectionMatrix );
		if ( isPerspective ) scale *= - mvPosition.z;
	#endif
	vec2 alignedPosition = ( position.xy - ( center - vec2( 0.5 ) ) ) * scale;
	vec2 rotatedPosition;
	rotatedPosition.x = cos( rotation ) * alignedPosition.x - sin( rotation ) * alignedPosition.y;
	rotatedPosition.y = sin( rotation ) * alignedPosition.x + cos( rotation ) * alignedPosition.y;
	mvPosition.xy += rotatedPosition;
	gl_Position = projectionMatrix * mvPosition;
	#include <logdepthbuf_vertex>
	#include <clipping_planes_vertex>
	#include <fog_vertex>
}`,sprite_frag:`uniform vec3 diffuse;
uniform float opacity;
#include <common>
#include <uv_pars_fragment>
#include <map_pars_fragment>
#include <alphamap_pars_fragment>
#include <alphatest_pars_fragment>
#include <alphahash_pars_fragment>
#include <fog_pars_fragment>
#include <logdepthbuf_pars_fragment>
#include <clipping_planes_pars_fragment>
void main() {
	vec4 diffuseColor = vec4( diffuse, opacity );
	#include <clipping_planes_fragment>
	vec3 outgoingLight = vec3( 0.0 );
	#include <logdepthbuf_fragment>
	#include <map_fragment>
	#include <alphamap_fragment>
	#include <alphatest_fragment>
	#include <alphahash_fragment>
	outgoingLight = diffuseColor.rgb;
	#include <opaque_fragment>
	#include <tonemapping_fragment>
	#include <colorspace_fragment>
	#include <fog_fragment>
}`},b1=class extends mo{constructor(e=1,t={}){super(e,e,t),this.isWebGLCubeRenderTarget=!0;let n={width:e,height:e,depth:1},r=[n,n,n,n,n,n];this.texture=new cp(r),this._setTextureOptions(t),this.texture.isRenderTargetTexture=!0}fromEquirectangularTexture(e,t){this.texture.type=t.type,this.texture.colorSpace=t.colorSpace,this.texture.generateMipmaps=t.generateMipmaps,this.texture.minFilter=t.minFilter,this.texture.magFilter=t.magFilter;let n={uniforms:{tEquirect:{value:null}},vertexShader:`

				varying vec3 vWorldDirection;

				vec3 transformDirection( in vec3 dir, in mat4 matrix ) {

					return normalize( ( matrix * vec4( dir, 0.0 ) ).xyz );

				}

				void main() {

					vWorldDirection = transformDirection( position, modelMatrix );

					#include <begin_vertex>
					#include <project_vertex>

				}
			`,fragmentShader:`

				uniform sampler2D tEquirect;

				varying vec3 vWorldDirection;

				#include <common>

				void main() {

					vec3 direction = normalize( vWorldDirection );

					vec2 sampleUV = equirectUv( direction );

					gl_FragColor = texture2D( tEquirect, sampleUV );

				}
			`},r=new pp(5,5,5),i=new pg({name:`CubemapFromEquirect`,uniforms:ag(n.uniforms),vertexShader:n.vertexShader,fragmentShader:n.fragmentShader,side:1,blending:0});i.uniforms.tEquirect.value=t;let a=new xd(r,i),o=t.minFilter;return t.minFilter===1008&&(t.minFilter=en),new i1(1,10,this).update(e,a),t.minFilter=o,a.geometry.dispose(),a.material.dispose(),this}clear(e,t=!0,n=!0,r=!0){let i=e.getRenderTarget();for(let i=0;i<6;i++)e.setRenderTarget(this,i),e.clear(t,n,r);e.setRenderTarget(i)}},x1=class{constructor(e,t){this._renderer=e,this._name=t,this._cubeCamera=new i1(1,10,null),this._boxMesh=new xd(new pp(5,5,5),null),this._cubemapMaterial=null,this._equirectMaterial=null}fromTexture(e,t){let n;return e.mapping===301||e.mapping===302?(this._cubemapMaterial===null&&(this._cubemapMaterial=T1(this._name)),n=this._cubemapMaterial,n.uniforms.flipEnvMap.value=e.isRenderTargetTexture===!1?-1:1):(this._equirectMaterial===null&&(this._equirectMaterial=w1(this._name)),n=this._equirectMaterial),n.uniforms.envMap.value=e,this.render(t,0,n),t}render(e,t,n){let r=this._boxMesh,i=this._cubeCamera;r.material=n,i.renderTarget=e,i.activeMipmapLevel=t;let a=e.width>>t;e.viewport.set(0,0,a,a),i.update(this._renderer,r),e.viewport.set(0,0,e.width,e.height)}compileCubemapShader(){this._cubemapMaterial===null&&(this._cubemapMaterial=T1(this._name),this._compileMaterial(this._cubemapMaterial))}compileEquirectangularShader(){this._equirectMaterial===null&&(this._equirectMaterial=w1(this._name),this._compileMaterial(this._equirectMaterial))}dispose(){this._cubemapMaterial!==null&&this._cubemapMaterial.dispose(),this._equirectMaterial!==null&&this._equirectMaterial.dispose(),this._boxMesh.geometry.dispose()}_compileMaterial(e){this._boxMesh.material=e,this._renderer.compile(this._boxMesh,this._cubeCamera.children[0])}};function S1(e,t,n){return new b1(e,{minFilter:nn,generateMipmaps:t,type:dn,colorSpace:yi,depthBuffer:n})}function C1(e,t,n){return new pg({name:e,uniforms:t,vertexShader:q.cube_vert,fragmentShader:n,side:1,blending:0,depthTest:!1,depthWrite:!1})}function w1(e){return C1(e+`EquirectangularToCubemap`,{envMap:{value:null}},`

		varying vec3 vWorldDirection;

		uniform sampler2D envMap;

		#include <common>

		void main() {

			// Average four subpixel samples to preserve small, bright features.
			vec3 direction = normalize( vWorldDirection );
			vec3 dx = dFdx( direction ) * 0.25;
			vec3 dy = dFdy( direction ) * 0.25;

			vec3 color = textureLod( envMap, equirectUv( normalize( direction - dx - dy ) ), 0.0 ).rgb;
			color += textureLod( envMap, equirectUv( normalize( direction + dx - dy ) ), 0.0 ).rgb;
			color += textureLod( envMap, equirectUv( normalize( direction - dx + dy ) ), 0.0 ).rgb;
			color += textureLod( envMap, equirectUv( normalize( direction + dx + dy ) ), 0.0 ).rgb;
			gl_FragColor = vec4( color * 0.25, 1.0 );

		}
	`)}function T1(e){return C1(e+`CubemapToCubemap`,{envMap:{value:null},flipEnvMap:{value:-1}},`

		varying vec3 vWorldDirection;

		uniform samplerCube envMap;
		uniform float flipEnvMap;

		void main() {

			gl_FragColor = vec4( textureLod( envMap, vec3( flipEnvMap * vWorldDirection.x, vWorldDirection.yz ), 0.0 ).rgb, 1.0 );

		}
	`)}var E1=256,e0=256,t0=512,n0=class{constructor(e){this._cubeMapGenerator=new x1(e,`BackgroundBlur`),this._sourceTarget=null,this._blurMaterial=null}fromTexture(e,t,n=null){let r=t*9-1,i=(r<0?Math.max(r+1,0):2**r)/64,a=Math.min(Math.max(_a(6/i),16),E1),o=Math.min(2*a,e0),s=2/o,c=2/a,l=Math.max(Math.sqrt(Math.max(i*i-c*c/3-s*s/6,0)),.25*c);n!==null&&n.width!==a&&(n.dispose(),n=null),n===null&&(n=S1(a,!1,!1),n.texture.minFilter=en);let u=this._getSourceTarget(e);this._blurMaterial===null&&(this._blurMaterial=r0());let d=this._blurMaterial.uniforms;return d.envMap.value=u.texture,d.falloff.value=-.5/(l*l),d.level.value=Math.log2(u.width/o),d.sourceSize.value=o,d.radius.value=a>16?Math.ceil(4*l/s):0,this._cubeMapGenerator.render(n,0,this._blurMaterial),n}dispose(){this._sourceTarget!==null&&this._sourceTarget.dispose(),this._blurMaterial!==null&&this._blurMaterial.dispose(),this._cubeMapGenerator.dispose()}_getSourceTarget(e){let t=e.image,n=e.mapping===301||e.mapping===302?t[0].width||t[0].image.width:t.width/8,r=Math.min(Math.max(_a(n),e0),t0);return this._sourceTarget!==null&&this._sourceTarget.width!==r&&(this._sourceTarget.dispose(),this._sourceTarget=null),this._sourceTarget===null&&(this._sourceTarget=S1(r,!0,!1)),this._cubeMapGenerator.fromTexture(e,this._sourceTarget),this._sourceTarget}};function r0(){return C1(`BackgroundBlur`,{envMap:{value:null},falloff:{value:0},level:{value:0},sourceSize:{value:0},radius:{value:0}},`

		#include <common>

		uniform samplerCube envMap;
		uniform float falloff;
		uniform float level;
		uniform int sourceSize;
		uniform int radius;

		varying vec3 vWorldDirection;

		// The texels of a cube map get smaller towards the edges of a face.
		// Taps read a coarser level there, so that they do not skip texels.
		vec3 sampleSource( vec3 tap ) {

			vec3 a = abs( tap );

			float m = max( a.x, max( a.y, a.z ) );

			return textureLod( envMap, tap, m < 1.0 ? level - 2.0 * log2( m ) : level ).rgb;

		}

		void main() {

			vec3 direction = normalize( vWorldDirection );
			float spacing = 2.0 / float( sourceSize );
			vec3 color = vec3( 0.0 );
			float weightSum = 0.0;

			if ( radius > 0 ) {

				vec3 up = abs( direction.z ) < 0.999 ? vec3( 0.0, 0.0, 1.0 ) : vec3( 1.0, 0.0, 0.0 );
				vec3 tangent = normalize( cross( up, direction ) );
				vec3 bitangent = cross( direction, tangent );

				// Weight tangent-plane taps by angular Gaussian and solid angle.
				// Uniform bounds prevent loop unrolling.
				int radius2 = radius * radius;

				for ( int i = - radius; i <= radius; i ++ ) {

					int jMax = int( sqrt( float( radius2 - i * i ) + 0.5 ) );
					float ox = float( i ) * spacing;
					vec3 row = direction + ox * tangent;

					for ( int j = 0; j <= jMax; j ++ ) {

						float oy = float( j ) * spacing;
						float r2 = ox * ox + oy * oy;
						float theta = atan( sqrt( r2 ) );
						float invR = inversesqrt( 1.0 + r2 );
						float weight = exp( falloff * theta * theta ) * invR * invR * invR;
						vec3 dy = oy * bitangent;

						color += weight * sampleSource( row + dy );
						weightSum += weight;

						// Mirrored taps share Gaussian and solid angle weights.
						if ( j > 0 ) {

							color += weight * sampleSource( row - dy );
							weightSum += weight;

						}

					}

				}

			} else {

				// Wide blurs pair every texel of the source with its antipode.
				for ( int axis = 0; axis < 3; axis ++ ) {

					for ( int y = 0; y < sourceSize; y ++ ) {

						for ( int x = 0; x < sourceSize; x ++ ) {

							vec2 st = ( vec2( float( x ), float( y ) ) + 0.5 ) * spacing - 1.0;

							vec3 d = axis == 0 ? vec3( 1.0, st ) : axis == 1 ? vec3( st.x, 1.0, st.y ) : vec3( st, 1.0 );
							float r2 = dot( d, d );
							float solidAngle = inversesqrt( r2 * r2 * r2 );
							float theta = acos( clamp( dot( direction, d * inversesqrt( r2 ) ), - 1.0, 1.0 ) );
							float weight = exp( falloff * theta * theta ) * solidAngle;

							color += weight * textureLod( envMap, d, level ).rgb;
							weightSum += weight;

							theta = PI - theta;
							weight = exp( falloff * theta * theta ) * solidAngle;

							color += weight * textureLod( envMap, - d, level ).rgb;
							weightSum += weight;

						}

					}

				}

			}

			gl_FragColor = vec4( color / weightSum, 1.0 );

		}
	`)}var J={common:{diffuse:{value:new G(0xffffff)},opacity:{value:1},map:{value:null},mapTransform:{value:new U},alphaMap:{value:null},alphaMapTransform:{value:new U},alphaTest:{value:0}},specularmap:{specularMap:{value:null},specularMapTransform:{value:new U}},envmap:{envMap:{value:null},envMapRotation:{value:new U},reflectivity:{value:1},ior:{value:1.5},refractionRatio:{value:.98},dfgLUT:{value:null}},aomap:{aoMap:{value:null},aoMapIntensity:{value:1},aoMapTransform:{value:new U}},lightmap:{lightMap:{value:null},lightMapIntensity:{value:1},lightMapTransform:{value:new U}},bumpmap:{bumpMap:{value:null},bumpMapTransform:{value:new U},bumpScale:{value:1}},normalmap:{normalMap:{value:null},normalMapTransform:{value:new U},normalScale:{value:new V(1,1)}},displacementmap:{displacementMap:{value:null},displacementMapTransform:{value:new U},displacementScale:{value:1},displacementBias:{value:0}},emissivemap:{emissiveMap:{value:null},emissiveMapTransform:{value:new U}},metalnessmap:{metalnessMap:{value:null},metalnessMapTransform:{value:new U}},roughnessmap:{roughnessMap:{value:null},roughnessMapTransform:{value:new U}},gradientmap:{gradientMap:{value:null}},fog:{fogDensity:{value:25e-5},fogNear:{value:1},fogFar:{value:2e3},fogColor:{value:new G(0xffffff)}},lights:{ambientLightColor:{value:[]},sunLights:{value:[],properties:{direction:{},color:{}}},sunLightShadows:{value:[],properties:{shadowIntensity:1,shadowBias:{},shadowNormalBias:{},shadowRadius:{},shadowMapSize:{}}},sunShadowMatrix:{value:[]},sunShadowCascade:{value:[]},directionalLights:{value:[],properties:{direction:{},color:{}}},directionalLightShadows:{value:[],properties:{shadowIntensity:1,shadowBias:{},shadowNormalBias:{},shadowRadius:{},shadowMapSize:{}}},directionalShadowMatrix:{value:[]},spotLights:{value:[],properties:{color:{},position:{},direction:{},distance:{},coneCos:{},penumbraCos:{},decay:{}}},spotLightShadows:{value:[],properties:{shadowIntensity:1,shadowBias:{},shadowNormalBias:{},shadowRadius:{},shadowMapSize:{}}},spotLightMap:{value:[]},spotLightMatrix:{value:[]},pointLights:{value:[],properties:{color:{},position:{},decay:{},distance:{}}},pointLightShadows:{value:[],properties:{shadowIntensity:1,shadowBias:{},shadowNormalBias:{},shadowRadius:{},shadowMapSize:{},shadowCameraNear:{},shadowCameraFar:{}}},pointShadowMatrix:{value:[]},hemisphereLights:{value:[],properties:{direction:{},skyColor:{},groundColor:{}}},rectAreaLights:{value:[],properties:{color:{},position:{},width:{},height:{}}},ltc_1:{value:null},ltc_2:{value:null},probesSH:{value:[]},probesMin:{value:[]},probesMax:{value:[]},probesResolution:{value:[]},probesIntensity:{value:[]}},points:{diffuse:{value:new G(0xffffff)},opacity:{value:1},size:{value:1},scale:{value:1},map:{value:null},alphaMap:{value:null},alphaMapTransform:{value:new U},alphaTest:{value:0},uvTransform:{value:new U}},sprite:{diffuse:{value:new G(0xffffff)},opacity:{value:1},center:{value:new V(.5,.5)},rotation:{value:0},map:{value:null},mapTransform:{value:new U},alphaMap:{value:null},alphaMapTransform:{value:new U},alphaTest:{value:0}}},i0={basic:{uniforms:og([J.common,J.specularmap,J.envmap,J.aomap,J.lightmap,J.fog]),vertexShader:q.meshbasic_vert,fragmentShader:q.meshbasic_frag},lambert:{uniforms:og([J.common,J.specularmap,J.envmap,J.aomap,J.lightmap,J.emissivemap,J.bumpmap,J.normalmap,J.displacementmap,J.fog,J.lights,{emissive:{value:new G(0)},envMapIntensity:{value:1}}]),vertexShader:q.meshlambert_vert,fragmentShader:q.meshlambert_frag},phong:{uniforms:og([J.common,J.specularmap,J.envmap,J.aomap,J.lightmap,J.emissivemap,J.bumpmap,J.normalmap,J.displacementmap,J.fog,J.lights,{emissive:{value:new G(0)},specular:{value:new G(1118481)},shininess:{value:30},envMapIntensity:{value:1}}]),vertexShader:q.meshphong_vert,fragmentShader:q.meshphong_frag},standard:{uniforms:og([J.common,J.envmap,J.aomap,J.lightmap,J.emissivemap,J.bumpmap,J.normalmap,J.displacementmap,J.roughnessmap,J.metalnessmap,J.fog,J.lights,{emissive:{value:new G(0)},roughness:{value:1},metalness:{value:0},envMapIntensity:{value:1}}]),vertexShader:q.meshphysical_vert,fragmentShader:q.meshphysical_frag},toon:{uniforms:og([J.common,J.aomap,J.lightmap,J.emissivemap,J.bumpmap,J.normalmap,J.displacementmap,J.gradientmap,J.fog,J.lights,{emissive:{value:new G(0)}}]),vertexShader:q.meshtoon_vert,fragmentShader:q.meshtoon_frag},matcap:{uniforms:og([J.common,J.bumpmap,J.normalmap,J.displacementmap,J.fog,{matcap:{value:null}}]),vertexShader:q.meshmatcap_vert,fragmentShader:q.meshmatcap_frag},points:{uniforms:og([J.points,J.fog]),vertexShader:q.points_vert,fragmentShader:q.points_frag},dashed:{uniforms:og([J.common,J.fog,{scale:{value:1},dashSize:{value:1},totalSize:{value:2}}]),vertexShader:q.linedashed_vert,fragmentShader:q.linedashed_frag},depth:{uniforms:og([J.common,J.displacementmap]),vertexShader:q.depth_vert,fragmentShader:q.depth_frag},normal:{uniforms:og([J.common,J.bumpmap,J.normalmap,J.displacementmap,{opacity:{value:1}}]),vertexShader:q.meshnormal_vert,fragmentShader:q.meshnormal_frag},sprite:{uniforms:og([J.sprite,J.fog]),vertexShader:q.sprite_vert,fragmentShader:q.sprite_frag},background:{uniforms:{uvTransform:{value:new U},t2D:{value:null},backgroundIntensity:{value:1}},vertexShader:q.background_vert,fragmentShader:q.background_frag},backgroundCube:{uniforms:{envMap:{value:null},backgroundBlurriness:{value:0},backgroundIntensity:{value:1},backgroundRotation:{value:new U}},vertexShader:q.backgroundCube_vert,fragmentShader:q.backgroundCube_frag},cube:{uniforms:{tCube:{value:null},tFlip:{value:-1},opacity:{value:1}},vertexShader:q.cube_vert,fragmentShader:q.cube_frag},equirect:{uniforms:{tEquirect:{value:null}},vertexShader:q.equirect_vert,fragmentShader:q.equirect_frag},distance:{uniforms:og([J.common,J.displacementmap,{referencePosition:{value:new H},nearDistance:{value:1},farDistance:{value:1e3}}]),vertexShader:q.distance_vert,fragmentShader:q.distance_frag},shadow:{uniforms:og([J.lights,J.fog,{color:{value:new G(0)},opacity:{value:1}}]),vertexShader:q.shadow_vert,fragmentShader:q.shadow_frag}};i0.physical={uniforms:og([i0.standard.uniforms,{clearcoat:{value:0},clearcoatMap:{value:null},clearcoatMapTransform:{value:new U},clearcoatNormalMap:{value:null},clearcoatNormalMapTransform:{value:new U},clearcoatNormalScale:{value:new V(1,1)},clearcoatRoughness:{value:0},clearcoatRoughnessMap:{value:null},clearcoatRoughnessMapTransform:{value:new U},diffuseRoughness:{value:0},diffuseRoughnessMap:{value:null},diffuseRoughnessMapTransform:{value:new U},dispersion:{value:0},retroreflectivity:{value:0},iridescence:{value:0},iridescenceMap:{value:null},iridescenceMapTransform:{value:new U},iridescenceIOR:{value:1.3},iridescenceThicknessMinimum:{value:100},iridescenceThicknessMaximum:{value:400},iridescenceThicknessMap:{value:null},iridescenceThicknessMapTransform:{value:new U},sheen:{value:0},sheenColor:{value:new G(0)},sheenColorMap:{value:null},sheenColorMapTransform:{value:new U},sheenRoughness:{value:1},sheenRoughnessMap:{value:null},sheenRoughnessMapTransform:{value:new U},transmission:{value:0},transmissionMap:{value:null},transmissionMapTransform:{value:new U},transmissionSamplerSize:{value:new V},transmissionSamplerMap:{value:null},thickness:{value:0},thicknessMap:{value:null},thicknessMapTransform:{value:new U},attenuationDistance:{value:0},attenuationColor:{value:new G(0)},specularColor:{value:new G(1,1,1)},specularColorMap:{value:null},specularColorMapTransform:{value:new U},specularIntensity:{value:1},specularIntensityMap:{value:null},specularIntensityMapTransform:{value:new U},anisotropyVector:{value:new V},anisotropyMap:{value:null},anisotropyMapTransform:{value:new U}}]),vertexShader:q.meshphysical_vert,fragmentShader:q.meshphysical_frag};var a0={r:0,b:0,g:0},o0=new W,s0=new U;s0.set(-1,0,0,0,1,0,0,0,1);function c0(e,t,n,r,i,a){let o=new G(0),s=i===!0?0:1,c,l,u=null,d=0,f=null,p=new WeakMap,m=null;function h(e){let n=e.isScene===!0?e.background:null;if(n&&n.isTexture){let r=n.mapping;n=(r===301||r===302||r===303||r===304)&&e.backgroundBlurriness>0&&n.isPMREMTexture===!1?g(e):t.get(n)}return n}function g(t){let n=t.background,r=p.get(t);r===void 0&&(r={texture:null,version:0,blurriness:0,renderTarget:null,onTextureDispose:function(){r.texture.removeEventListener(`dispose`,r.onTextureDispose),r.texture=null,r.renderTarget.dispose(),r.renderTarget=null}},p.set(t,r));let i=t.backgroundBlurriness;if(r.texture!==n||r.version!==n.pmremVersion||r.blurriness!==i){let t=n.image;if(!(t&&(n.isCubeTexture===!0?t.length===6&&t.includes(void 0)===!1:t.height>0)))return null;m===null&&(m=new n0(e)),r.renderTarget=m.fromTexture(n,i,r.renderTarget),r.texture!==n&&(r.texture!==null&&r.texture.removeEventListener(`dispose`,r.onTextureDispose),n.addEventListener(`dispose`,r.onTextureDispose),r.texture=n),r.version=n.pmremVersion,r.blurriness=i}return r.renderTarget.texture}function _(t,r){t.getRGB(a0,lg(e)),n.buffers.color.setClear(a0.r,a0.g,a0.b,r,a)}return{getClearColor:function(){return o},setClearColor:function(e,t=1){o.set(e),s=t,_(o,s)},getClearAlpha:function(){return s},setClearAlpha:function(e){s=e,_(o,s)},render:function(t){let r=!1,i=h(t);i===null?_(o,s):i&&i.isColor&&(_(i,1),r=!0);let c=e.xr.getEnvironmentBlendMode();c===`additive`?n.buffers.color.setClear(0,0,0,1,a):c===`alpha-blend`&&n.buffers.color.setClear(0,0,0,0,a),(e.autoClear||r)&&(n.buffers.depth.setTest(!0),n.buffers.depth.setMask(!0),n.buffers.color.setMask(!0),e.clear(e.autoClearColor,e.autoClearDepth,e.autoClearStencil))},addToRenderList:function(t,n){let i=h(n);i&&i.isCubeTexture?(l===void 0&&(l=new xd(new pp(1,1,1),new pg({name:`BackgroundCubeMaterial`,uniforms:ag(i0.backgroundCube.uniforms),vertexShader:i0.backgroundCube.vertexShader,fragmentShader:i0.backgroundCube.fragmentShader,side:1,depthTest:!1,depthWrite:!1,fog:!1,allowOverride:!1})),l.geometry.deleteAttribute(`normal`),l.geometry.deleteAttribute(`uv`),l.onBeforeRender=function(e,t,n){this.matrixWorld.copyPosition(n.matrixWorld)},Object.defineProperty(l.material,"envMap",{get:function(){return this.uniforms.envMap.value}}),r.update(l)),l.material.uniforms.envMap.value=i,l.material.uniforms.backgroundBlurriness.value=n.backgroundBlurriness,l.material.uniforms.backgroundIntensity.value=n.backgroundIntensity,l.material.uniforms.backgroundRotation.value.setFromMatrix4(o0.makeRotationFromEuler(n.backgroundRotation)).transpose(),i.isRenderTargetTexture===!1&&l.material.uniforms.backgroundRotation.value.premultiply(s0),l.material.toneMapped=eo.getTransfer(i.colorSpace)!==xi,(u!==i||d!==i.version||f!==e.toneMapping)&&(l.material.needsUpdate=!0,u=i,d=i.version,f=e.toneMapping),l.layers.enableAll(),t.unshift(l,l.geometry,l.material,0,0,null)):i&&i.isTexture&&(c===void 0&&(c=new xd(new Eh(2,2),new pg({name:`BackgroundMaterial`,uniforms:ag(i0.background.uniforms),vertexShader:i0.background.vertexShader,fragmentShader:i0.background.fragmentShader,side:0,depthTest:!1,depthWrite:!1,fog:!1,allowOverride:!1})),c.geometry.deleteAttribute(`normal`),Object.defineProperty(c.material,"map",{get:function(){return this.uniforms.t2D.value}}),r.update(c)),c.material.uniforms.t2D.value=i,c.material.uniforms.backgroundIntensity.value=n.backgroundIntensity,c.material.toneMapped=eo.getTransfer(i.colorSpace)!==xi,i.matrixAutoUpdate===!0&&i.updateMatrix(),c.material.uniforms.uvTransform.value.copy(i.matrix),(u!==i||d!==i.version||f!==e.toneMapping)&&(c.material.needsUpdate=!0,u=i,d=i.version,f=e.toneMapping),c.layers.enableAll(),t.unshift(c,c.geometry,c.material,0,0,null))},dispose:function(){l!==void 0&&(l.geometry.dispose(),l.material.dispose(),l=void 0),c!==void 0&&(c.geometry.dispose(),c.material.dispose(),c=void 0),p=new WeakMap,m!==null&&(m.dispose(),m=null)}}}function l0(e,t){let n=e.getParameter(e.MAX_VERTEX_ATTRIBS),r={},i=u(null),a=i,o=!1;function s(t){return e.bindVertexArray(t)}function c(t){return e.deleteVertexArray(t)}function l(t,n,i,a){let o=a.wireframe===!0,s=r[n.id];s===void 0&&(s={},r[n.id]=s);let c=t.isInstancedMesh===!0?t.id:0,l=s[c];l===void 0&&(l={},s[c]=l);let d=l[i.id];d===void 0&&(d={},l[i.id]=d);let f=d[o];return f===void 0&&(f=u(e.createVertexArray()),d[o]=f),f}function u(e){let t=[],r=[],i=[];for(let e=0;e<n;e++)t[e]=0,r[e]=0,i[e]=0;return{geometry:null,program:null,wireframe:!1,newAttributes:t,enabledAttributes:r,attributeDivisors:i,object:e,attributes:{},index:null}}function d(e,t,n,r){let i=a.attributes,o=t.attributes,s=0,c=n.getAttributes();for(let t in c)if(c[t].location>=0){let n=i[t],r=o[t];if(r===void 0&&(t===`instanceMatrix`&&e.instanceMatrix&&(r=e.instanceMatrix),t===`instanceColor`&&e.instanceColor&&(r=e.instanceColor)),n===void 0||n.attribute!==r||r&&n.data!==r.data)return!0;s++}return a.attributesNum!==s||a.index!==r}function f(e,t,n,r){let i={},o=t.attributes,s=0,c=n.getAttributes();for(let t in c)if(c[t].location>=0){let n=o[t];n===void 0&&(t===`instanceMatrix`&&e.instanceMatrix&&(n=e.instanceMatrix),t===`instanceColor`&&e.instanceColor&&(n=e.instanceColor));let r={};r.attribute=n,n&&n.data&&(r.data=n.data),i[t]=r,s++}a.attributes=i,a.attributesNum=s,a.index=r}function p(){let e=a.newAttributes;for(let t=0,n=e.length;t<n;t++)e[t]=0}function m(e){h(e,0)}function h(t,n){let r=a.newAttributes,i=a.enabledAttributes,o=a.attributeDivisors;r[t]=1,i[t]===0&&(e.enableVertexAttribArray(t),i[t]=1),o[t]!==n&&(e.vertexAttribDivisor(t,n),o[t]=n)}function g(){let t=a.newAttributes,n=a.enabledAttributes;for(let r=0,i=n.length;r<i;r++)n[r]!==t[r]&&(e.disableVertexAttribArray(r),n[r]=0)}function _(t,n,r,i,a,o,s){s===!0?e.vertexAttribIPointer(t,n,r,a,o):e.vertexAttribPointer(t,n,r,i,a,o)}function v(n,r,i,a){p();let o=a.attributes,s=i.getAttributes(),c=r.defaultAttributeValues;for(let r in s){let i=s[r];if(i.location>=0){let s=o[r];if(s===void 0&&(r===`instanceMatrix`&&n.instanceMatrix&&(s=n.instanceMatrix),r===`instanceColor`&&n.instanceColor&&(s=n.instanceColor)),s!==void 0){let r=s.normalized,o=s.itemSize,c=t.get(s);if(c===void 0)continue;let l=c.buffer,u=c.type,d=c.bytesPerElement,f=u===e.INT||u===e.UNSIGNED_INT||s.gpuType===1013;if(s.isInterleavedBufferAttribute){let t=s.data,c=t.isInterleavedBuffer===!0?t.stride:t.itemSize,p=s.offset;if(t.isInstancedInterleavedBuffer||t.isInstancedBufferAttribute){for(let e=0;e<i.locationSize;e++)h(i.location+e,t.meshPerAttribute);n.isInstancedMesh!==!0&&a._maxInstanceCount===void 0&&(a._maxInstanceCount=t.meshPerAttribute*t.count)}else for(let e=0;e<i.locationSize;e++)m(i.location+e);e.bindBuffer(e.ARRAY_BUFFER,l);for(let e=0;e<i.locationSize;e++)_(i.location+e,o/i.locationSize,u,r,c*d,(p+o/i.locationSize*e)*d,f)}else{if(s.isInstancedBufferAttribute){for(let e=0;e<i.locationSize;e++)h(i.location+e,s.meshPerAttribute);n.isInstancedMesh!==!0&&a._maxInstanceCount===void 0&&(a._maxInstanceCount=s.meshPerAttribute*s.count)}else for(let e=0;e<i.locationSize;e++)m(i.location+e);e.bindBuffer(e.ARRAY_BUFFER,l);for(let e=0;e<i.locationSize;e++)_(i.location+e,o/i.locationSize,u,r,o*d,o/i.locationSize*e*d,f)}}else if(c!==void 0){let t=c[r];if(t!==void 0)switch(t.length){case 2:e.vertexAttrib2fv(i.location,t);break;case 3:e.vertexAttrib3fv(i.location,t);break;case 4:e.vertexAttrib4fv(i.location,t);break;default:e.vertexAttrib1fv(i.location,t)}}}}g()}function y(){b(),o=!0,a!==i&&(a=i,s(a.object))}function b(){i.geometry=null,i.program=null,i.wireframe=!1}return{setup:function(n,r,i,c,u){let p=!1,m=l(n,c,i,r);a!==m&&(a=m,s(a.object)),(p=d(n,c,i,u))&&f(n,c,i,u),u!==null&&t.update(u,e.ELEMENT_ARRAY_BUFFER),(p||o)&&(o=!1,v(n,r,i,c),u!==null&&e.bindBuffer(e.ELEMENT_ARRAY_BUFFER,t.get(u).buffer))},reset:y,resetDefaultState:b,dispose:function(){y();for(let e in r){let t=r[e];for(let e in t){let n=t[e];for(let e in n){let t=n[e];for(let e in t)c(t[e].object),delete t[e];delete n[e]}}delete r[e]}},releaseStatesOfGeometry:function(e){if(r[e.id]===void 0)return;let t=r[e.id];for(let e in t){let n=t[e];for(let e in n){let t=n[e];for(let e in t)c(t[e].object),delete t[e];delete n[e]}}delete r[e.id]},releaseStatesOfObject:function(e){for(let t in r){let n=r[t],i=e.isInstancedMesh===!0?e.id:0,a=n[i];if(a!==void 0){for(let e in a){let t=a[e];for(let e in t)c(t[e].object),delete t[e];delete a[e]}delete n[i],Object.keys(n).length===0&&delete r[t]}}},releaseStatesOfProgram:function(e){for(let t in r){let n=r[t];for(let t in n){let r=n[t];if(r[e.id]===void 0)continue;let i=r[e.id];for(let e in i)c(i[e].object),delete i[e];delete r[e.id]}}},initAttributes:p,enableAttribute:m,disableUnusedAttributes:g}}function u0(e,t,n){let r;this.setMode=function(e){r=e},this.render=function(t,i){e.drawArrays(r,t,i),n.update(i,r,1)},this.renderInstances=function(t,i,a){a!==0&&(e.drawArraysInstanced(r,t,i,a),n.update(i,r,a))},this.renderMultiDraw=function(e,i,a){if(a===0)return;t.get(`WEBGL_multi_draw`).multiDrawArraysWEBGL(r,e,0,i,0,a);let o=0;for(let e=0;e<a;e++)o+=i[e];n.update(o,r,1)}}function d0(e,t,n,r){let i;function a(t){if(t===`highp`){if(e.getShaderPrecisionFormat(e.VERTEX_SHADER,e.HIGH_FLOAT).precision>0&&e.getShaderPrecisionFormat(e.FRAGMENT_SHADER,e.HIGH_FLOAT).precision>0)return`highp`;t=`mediump`}return t===`mediump`&&e.getShaderPrecisionFormat(e.VERTEX_SHADER,e.MEDIUM_FLOAT).precision>0&&e.getShaderPrecisionFormat(e.FRAGMENT_SHADER,e.MEDIUM_FLOAT).precision>0?`mediump`:`lowp`}let o=n.precision===void 0?`highp`:n.precision,s=a(o);s!==o&&(z(`WebGLRenderer:`,o,`not supported, using`,s,`instead.`),o=s);let c=n.reversedDepthBuffer===!0&&t.has(`EXT_clip_control`),l=n.logarithmicDepthBuffer===!0&&c===!1;n.reversedDepthBuffer===!0&&c===!1&&z(`WebGLRenderer: Unable to use reversed depth buffer due to missing EXT_clip_control extension. Fallback to default depth buffer.`),n.logarithmicDepthBuffer===!0&&c===!0&&z(`WebGLRenderer: Logarithmic depth buffer is ignored when reversed depth buffer is enabled.`);let u=e.getParameter(e.MAX_TEXTURE_IMAGE_UNITS),d=e.getParameter(e.MAX_VERTEX_TEXTURE_IMAGE_UNITS),f=e.getParameter(e.MAX_TEXTURE_SIZE),p=e.getParameter(e.MAX_CUBE_MAP_TEXTURE_SIZE),m=e.getParameter(e.MAX_VERTEX_ATTRIBS),h=e.getParameter(e.MAX_VERTEX_UNIFORM_VECTORS),g=e.getParameter(e.MAX_VARYING_VECTORS),_=e.getParameter(e.MAX_FRAGMENT_UNIFORM_VECTORS),v=e.getParameter(e.MAX_SAMPLES),y=e.getParameter(e.SAMPLES);return{isWebGL2:!0,getMaxAnisotropy:function(){if(i!==void 0)return i;if(t.has(`EXT_texture_filter_anisotropic`)===!0){let n=t.get(`EXT_texture_filter_anisotropic`);i=e.getParameter(n.MAX_TEXTURE_MAX_ANISOTROPY_EXT)}else i=0;return i},getMaxPrecision:a,textureFormatReadable:function(t){return t===1023||r.convert(t)===e.getParameter(e.IMPLEMENTATION_COLOR_READ_FORMAT)},textureTypeReadable:function(n){let i=n===1016&&(t.has(`EXT_color_buffer_half_float`)||t.has(`EXT_color_buffer_float`));return!(n!==1009&&n!==1015&&!i&&r.convert(n)!==e.getParameter(e.IMPLEMENTATION_COLOR_READ_TYPE))},precision:o,logarithmicDepthBuffer:l,reversedDepthBuffer:c,maxTextures:u,maxVertexTextures:d,maxTextureSize:f,maxCubemapSize:p,maxAttributes:m,maxVertexUniforms:h,maxVaryings:g,maxFragmentUniforms:_,maxSamples:v,samples:y}}function f0(e){let t=this,n=null,r=0,i=!1,a=!1,o=new ou,s=new U,c={value:null,needsUpdate:!1};this.uniform=c,this.numPlanes=0,this.numIntersection=0,this.init=function(e,t){let n=e.length!==0||t||r!==0||i;return i=t,r=e.length,n},this.beginShadows=function(){a=!0,l(null)},this.endShadows=function(){a=!1},this.setGlobalState=function(e,t){n=l(e,t,0)},this.setState=function(o,s,u){let d=o.clippingPlanes,f=o.clipIntersection,p=o.clipShadows,m=e.get(o);if(!i||d===null||d.length===0||a&&!p)a?l(null):(c.value!==n&&(c.value=n,c.needsUpdate=r>0),t.numPlanes=r,t.numIntersection=0);else{let e=a?0:r,t=e*4,i=m.clippingState||null;c.value=i,i=l(d,s,t,u);for(let e=0;e!==t;++e)i[e]=n[e];m.clippingState=i,this.numIntersection=f?this.numPlanes:0,this.numPlanes+=e}};function l(e,n,r,i){let a=e===null?0:e.length,l=null;if(a!==0){if(l=c.value,i!==!0||l===null){let t=r+a*4,i=n.matrixWorldInverse;s.getNormalMatrix(i),(l===null||l.length<t)&&(l=new Float32Array(t));for(let t=0,n=r;t!==a;++t,n+=4)o.copy(e[t]).applyMatrix4(i,s),o.normal.toArray(l,n),l[n+3]=o.constant}c.value=l,c.needsUpdate=!0}return t.numPlanes=a,t.numIntersection=0,l}}var p0=256,m0=3,h0=20,g0=256,_0=16,v0=3,y0=new H,b0=new G,x0=class e{constructor(e){this._renderer=e,this._cubeSize=0,this._sourceTarget=null,this._cubeMapGenerator=new x1(e,`PMREM`),this._blurMaterial=null,this._ggxMaterial=null,this._integrationMaterial=null}fromScene(e,t=0,n=.1,r=100,i={}){let{size:a=256,position:o=y0}=i,s=this._renderer;this._setSize(a);let c=this._allocateTarget(),l=this._getSourceTarget(!0);t>0&&(l.texture.mipmapsAutoUpdate=!1);let u=s.autoClear,d=s.autoClearColor,f=s.autoClearDepth,p=s.autoClearStencil,m=e.background;s.autoClear=!0,s.autoClearColor=!0,s.autoClearDepth=!0,s.autoClearStencil=!0,m===null&&(e.background=s.getClearColor(b0));let h=new i1(n,r,l);return h.position.copy(o),h.update(s,e),s.autoClear=u,s.autoClearColor=d,s.autoClearDepth=f,s.autoClearStencil=p,e.background=m,t>0&&(l.texture.mipmapsAutoUpdate=!0,this._blur(c,t)),this._applyPMREM(c),c}fromEquirectangular(e,t=null){return this._fromTexture(e,t)}fromCubemap(e,t=null){return this._fromTexture(e,t)}compileCubemapShader(){this._cubeMapGenerator.compileCubemapShader()}compileEquirectangularShader(){this._cubeMapGenerator.compileEquirectangularShader()}dispose(){this._sourceTarget!==null&&this._sourceTarget.dispose(),this._blurMaterial!==null&&this._blurMaterial.dispose(),this._ggxMaterial!==null&&this._ggxMaterial.dispose(),this._integrationMaterial!==null&&this._integrationMaterial.dispose(),this._cubeMapGenerator.dispose()}static lodToRoughness(e,t){return t>0?1-Math.sqrt(1-e/t):0}_setSize(e){this._cubeSize=Math.max(p0,_a(e))}_fromTexture(e,t){e.mapping===301||e.mapping===302?this._setSize(e.image.length===0?p0:e.image[0].width||e.image[0].image.width):this._setSize(e.image.width/4);let n=t||this._allocateTarget();return this._cubeMapGenerator.fromTexture(e,this._getSourceTarget()),this._applyPMREM(n),n}_allocateTarget(){let e=this._cubeSize,t=S1(e,!1,!1),n=Math.log2(e)-m0;for(let r=0;r<=n;r++)t.texture.mipmaps.push({width:e>>r,height:e>>r});return t.texture.name=`PMREM`,t.texture.isPMREMTexture=!0,t}_getSourceTarget(e=!1){let t=this._cubeSize,n=this._sourceTarget;return(n===null||n.width!==t||e&&n.depthBuffer===!1)&&(n!==null&&n.dispose(),this._sourceTarget=S1(t,!0,e)),this._sourceTarget}_applyPMREM(t){this._ggxMaterial===null&&(this._ggxMaterial=S0(),this._integrationMaterial=C0());let n=this._cubeSize,r=t.texture.mipmaps.length-1,i=this._ggxMaterial.uniforms;i.envMap.value=this._sourceTarget.texture;let a=this._integrationMaterial.uniforms;a.envMap.value=this._sourceTarget.texture,a.sourceLod.value=Math.log2(n/_0);for(let o=0;o<=r;o++){let s=e.lodToRoughness(o,r);if(o>r-v0)a.roughness.value=s,this._cubeMapGenerator.render(t,o,this._integrationMaterial);else{let e=s>0?Math.log2(n)+.5*Math.log2(6/(g0*s**4))+.5:0;i.roughness.value=s,i.lodBias.value=e,this._cubeMapGenerator.render(t,o,this._ggxMaterial)}}}_blur(e,t){this._blurMaterial===null&&(this._blurMaterial=w0());let n=this._blurMaterial,r=n.uniforms,i=this._sourceTarget;r.sigma.value=Math.min(t,Math.PI)/Math.SQRT2,r.envMap.value=i.texture,this._cubeMapGenerator.render(e,0,n),r.envMap.value=e.texture,this._cubeMapGenerator.render(i,0,n)}};function S0(){return C1(`PMREMGGXConvolution`,{envMap:{value:null},roughness:{value:0},lodBias:{value:0}},`

		#define GGX_SAMPLES ${g0}u

		varying vec3 vWorldDirection;

		uniform samplerCube envMap;
		uniform float roughness;
		uniform float lodBias;

		#include <common>

		// Van der Corput radical inverse
		float radicalInverse_VdC( uint bits ) {

			bits = ( bits << 16u ) | ( bits >> 16u );
			bits = ( ( bits & 0x55555555u ) << 1u ) | ( ( bits & 0xAAAAAAAAu ) >> 1u );
			bits = ( ( bits & 0x33333333u ) << 2u ) | ( ( bits & 0xCCCCCCCCu ) >> 2u );
			bits = ( ( bits & 0x0F0F0F0Fu ) << 4u ) | ( ( bits & 0xF0F0F0F0u ) >> 4u );
			bits = ( ( bits & 0x00FF00FFu ) << 8u ) | ( ( bits & 0xFF00FF00u ) >> 8u );
			return float( bits ) * 2.3283064365386963e-10; // / 0x100000000

		}

		// Hammersley sequence
		vec2 hammersley( uint i, uint N ) {

			return vec2( float( i ) / float( N ), radicalInverse_VdC( i ) );

		}

		void main() {

			vec3 N = normalize( vWorldDirection );

			// For very low roughness, just sample the environment directly
			if ( roughness < 0.001 ) {

				gl_FragColor = vec4( textureLod( envMap, N, 0.0 ).rgb, 1.0 );
				return;

			}

			float alpha = roughness * roughness;
			float alpha2 = alpha * alpha;

			// Tangent space basis for VNDF sampling
			vec3 up = abs( N.z ) < 0.999 ? vec3( 0.0, 0.0, 1.0 ) : vec3( 1.0, 0.0, 0.0 );
			vec3 tangent = normalize( cross( up, N ) );
			vec3 bitangent = cross( N, tangent );

			vec3 prefilteredColor = vec3( 0.0 );
			float totalWeight = 0.0;

			for ( uint i = 0u; i < GGX_SAMPLES; i ++ ) {

				vec2 Xi = hammersley( i, GGX_SAMPLES );

				// With V = N, sample the reflected direction directly.
				float invQ = 1.0 / ( 1.0 - Xi.x + alpha2 * Xi.x );
				float NdotL = ( 1.0 - Xi.x - alpha2 * Xi.x ) * invQ;

				if ( NdotL > 0.0 ) {

					float phi = 2.0 * PI * Xi.y;
					float sinTheta = 2.0 * alpha * sqrt( Xi.x * ( 1.0 - Xi.x ) ) * invQ;
					vec3 L = N * NdotL + ( tangent * cos( phi ) + bitangent * sin( phi ) ) * sinTheta;

					// Match the source mip to the sample's solid angle. The terms
					// independent of the sample are precomputed in lodBias.
					float d = alpha2 * invQ;
					float lod = max( log2( d ) + lodBias, 0.0 );

					// Weight by NdotL for the split-sum approximation
					prefilteredColor += textureLod( envMap, L, lod ).rgb * NdotL;
					totalWeight += NdotL;

				}

			}

			gl_FragColor = vec4( prefilteredColor / totalWeight, 1.0 );

		}
	`)}function C0(){return C1(`PMREMGGXIntegration`,{envMap:{value:null},roughness:{value:0},sourceLod:{value:0},sourceSize:{value:_0}},`

		varying vec3 vWorldDirection;

		uniform samplerCube envMap;
		uniform float roughness;
		uniform float sourceLod;
		uniform int sourceSize;

		void main() {

			vec3 N = normalize( vWorldDirection );

			float alpha = roughness * roughness;
			float alpha2 = alpha * alpha;

			float texelSize = 2.0 / float( sourceSize );

			vec3 prefilteredColor = vec3( 0.0 );
			float totalWeight = 0.0;

			// Pair opposite texels: only the one in N's hemisphere contributes.
			for ( int face = 0; face < 3; face ++ ) {

				for ( int y = 0; y < sourceSize; y ++ ) {

					for ( int x = 0; x < sourceSize; x ++ ) {

						vec2 uv = ( vec2( x, y ) + 0.5 ) * texelSize - 1.0;
						vec3 texelDirection = face == 0 ? vec3( 1.0, uv ) : ( face == 1 ? vec3( uv.x, 1.0, uv.y ) : vec3( uv, 1.0 ) );

						float invDistance = inversesqrt( 1.0 + dot( uv, uv ) );
						float NdotL = dot( N, texelDirection );
						texelDirection *= NdotL < 0.0 ? - 1.0 : 1.0;
						NdotL = abs( NdotL ) * invDistance;

						// With V = N, NdotH squared is ( 1 + NdotL ) / 2. Common factors
						// in the GGX distribution and texel solid angle cancel when normalized.
						float d = 1.0 + alpha2 + ( alpha2 - 1.0 ) * NdotL;
						float weight = NdotL * invDistance * invDistance * invDistance / ( d * d );

						prefilteredColor += textureLod( envMap, texelDirection, sourceLod ).rgb * weight;
						totalWeight += weight;

					}

				}

			}

			gl_FragColor = vec4( prefilteredColor / totalWeight, 1.0 );

		}
	`)}function w0(){return C1(`PMREMSphericalGaussianBlur`,{envMap:{value:null},sigma:{value:0}},`

		#define SAMPLES ${h0}
		#define GOLDEN_ANGLE 2.39996322973

		varying vec3 vWorldDirection;

		uniform samplerCube envMap;
		uniform float sigma;

		#include <common>

		void main() {

			vec3 outputDirection = normalize( vWorldDirection );

			vec3 up = abs( outputDirection.z ) < 0.999 ? vec3( 0.0, 0.0, 1.0 ) : vec3( 1.0, 0.0, 0.0 );
			vec3 tangent = normalize( cross( up, outputDirection ) );
			vec3 bitangent = cross( outputDirection, tangent );

			// Truncate the kernel at three standard deviations or at the antipode.
			float thetaMax = min( 3.0 * sigma, PI );
			float truncation = 1.0 - exp( - 0.5 * thetaMax * thetaMax / ( sigma * sigma ) );

			vec3 accumColor = vec3( 0.0 );
			float accumWeight = 0.0;

			for ( int i = 0; i < SAMPLES; i ++ ) {

				// Stratified inverse-CDF sampling of the Gaussian, placed on a golden-angle spiral.
				float stratum = ( float( i ) + 0.5 ) / float( SAMPLES );
				float theta = sigma * sqrt( - 2.0 * log( 1.0 - stratum * truncation ) );
				float phi = float( i ) * GOLDEN_ANGLE;

				vec3 offset = cos( phi ) * tangent + sin( phi ) * bitangent;
				vec3 sampleDirection = cos( theta ) * outputDirection + sin( theta ) * offset;

				// Correct the planar sample density to solid angle.
				float weight = sin( theta ) / theta;

				accumColor += weight * textureLod( envMap, sampleDirection, 0.0 ).rgb;
				accumWeight += weight;

			}

			gl_FragColor = vec4( accumColor / accumWeight, 1.0 );

		}
	`)}function T0(e){let t=new WeakMap,n=new WeakMap,r=null;function i(n){if(n&&n.isTexture){let r=n.mapping;if(r===303||r===304){if(t.has(n))return o(t.get(n).texture,n.mapping);{let r=n.image;if(r&&r.height>0){let i=new b1(r.height);return i.fromEquirectangularTexture(e,n),t.set(n,i),n.addEventListener(`dispose`,c),o(i.texture,n.mapping)}return null}}}return n}function a(t){if(t&&t.isTexture&&t.isPMREMTexture!==!0){let i=t.mapping,a=i===303||i===304,o=i===301||i===302;if(a||o){let i=n.get(t),c=i===void 0?0:i.texture.pmremVersion;if(t.isRenderTargetTexture&&t.pmremVersion!==c)return r===null&&(r=new x0(e)),i=a?r.fromEquirectangular(t,i):r.fromCubemap(t,i),i.texture.pmremVersion=t.pmremVersion,n.set(t,i),i.texture;if(i!==void 0)return i.texture;{let c=t.image;return a&&c&&c.height>0||o&&c&&s(c)?(r===null&&(r=new x0(e)),i=a?r.fromEquirectangular(t):r.fromCubemap(t),i.texture.pmremVersion=t.pmremVersion,n.set(t,i),t.addEventListener(`dispose`,l),i.texture):null}}}return t}function o(e,t){return t===303?e.mapping=301:t===304&&(e.mapping=302),e}function s(e){let t=0;for(let n=0;n<6;n++)e[n]!==void 0&&t++;return t===6}function c(e){let n=e.target;n.removeEventListener(`dispose`,c);let r=t.get(n);r!==void 0&&(t.delete(n),r.dispose())}function l(e){let t=e.target;t.removeEventListener(`dispose`,l);let r=n.get(t);r!==void 0&&(n.delete(t),r.dispose())}return{get:function(e,t=!1){return e==null?null:t?a(e):i(e)},dispose:function(){t=new WeakMap,n=new WeakMap,r!==null&&(r.dispose(),r=null)}}}function E0(e){let t={};function n(n){if(t[n]!==void 0)return t[n];let r=e.getExtension(n);return t[n]=r,r}return{has:function(e){return n(e)!==null},init:function(){n(`EXT_color_buffer_float`),n(`WEBGL_clip_cull_distance`),n(`OES_texture_float_linear`),n(`EXT_color_buffer_half_float`),n(`WEBGL_multisampled_render_to_texture`),n(`WEBGL_render_shared_exponent`)},get:function(e){let t=n(e);return t===null&&oa(`WebGLRenderer: `+e+` extension not supported.`),t}}}function ev(e,t,n,r){let i={},a=new WeakMap,o=new FinalizationRegistry(e=>delete i[e]);function s(e){c(e.target)}function c(e){e.index!==null&&t.remove(e.index);for(let n in e.attributes)t.remove(e.attributes[n]);e.removeEventListener(`dispose`,s),delete i[e.id],o.unregister(e);let c=a.get(e);c&&(t.remove(c),a.delete(e)),r.releaseStatesOfGeometry(e),e.isInstancedBufferGeometry===!0&&delete e._maxInstanceCount,n.memory.geometries--}function l(e){let n=e.index,r=e.attributes.position,i=0;if(r===void 0)return;let o=n===null?r.count-1:n.count,s=new(r.count>=65535?dl:ul)(Math.ceil(o/3)*6,1),c=s.array;if(n!==null){let e=n.array;i=n.version;for(let t=0,n=0;t<o;t+=3){let r=e[t+0],i=e[t+1],a=e[t+2];c[n++]=r,c[n++]=i,c[n++]=i,c[n++]=a,c[n++]=a,c[n++]=r}}else{i=r.version;for(let e=0,t=0;e<o;e+=3){let n=e+0,r=e+1,i=e+2;c[t++]=n,c[t++]=r,c[t++]=r,c[t++]=i,c[t++]=i,c[t++]=n}}s.version=i;let l=a.get(e);l&&t.remove(l),a.set(e,s)}return{get:function(e,t){return i[t.id]===void 0&&(t.addEventListener(`dispose`,s),i[t.id]=new WeakRef(t),o.register(t,t.id,t),n.memory.geometries++),t},update:function(n){let r=n.attributes;for(let n in r)t.update(r[n],e.ARRAY_BUFFER)},getWireframeAttribute:function(e){let t=a.get(e);if(t){let n=e.index;n!==null&&t.version<n.version&&l(e)}else l(e);return a.get(e)},dispose:function(){for(let e in i){let t=i[e].deref();t!==void 0&&c(t)}}}}function tv(e,t,n){let r,i,a;this.setMode=function(e){r=e},this.setIndex=function(e){i=e.type,a=e.bytesPerElement},this.render=function(t,o){e.drawElements(r,o,i,t*a),n.update(o,r,1)},this.renderInstances=function(t,o,s){s!==0&&(e.drawElementsInstanced(r,o,i,t*a,s),n.update(o,r,s))},this.renderMultiDraw=function(e,a,o){if(o===0)return;t.get(`WEBGL_multi_draw`).multiDrawElementsWEBGL(r,a,0,i,e,0,o);let s=0;for(let e=0;e<o;e++)s+=a[e];n.update(s,r,1)}}function nv(e){let t={geometries:0,textures:0},n={frame:0,calls:0,triangles:0,points:0,lines:0};return{memory:t,render:n,programs:null,autoReset:!0,reset:function(){n.calls=0,n.triangles=0,n.points=0,n.lines=0},update:function(t,r,i){switch(n.calls++,r){case e.TRIANGLES:n.triangles+=t/3*i;break;case e.LINES:n.lines+=t/2*i;break;case e.LINE_STRIP:n.lines+=i*(t-1);break;case e.LINE_LOOP:n.lines+=i*t;break;case e.POINTS:n.points+=i*t;break;default:B(`WebGLInfo: Unknown draw mode:`,r)}}}}function rv(e,t,n){let r=new WeakMap,i=new fo;return{update:function(a,o,s){let c=a.morphTargetInfluences,l=o.morphAttributes.position||o.morphAttributes.normal||o.morphAttributes.color,u=l===void 0?0:l.length,d=r.get(o);if(d===void 0||d.count!==u){d!==void 0&&d.texture.dispose();let e=o.morphAttributes.position!==void 0,n=o.morphAttributes.normal!==void 0,a=o.morphAttributes.color!==void 0,s=o.morphAttributes.position||[],c=o.morphAttributes.normal||[],l=o.morphAttributes.color||[],f=0;e===!0&&(f=1),n===!0&&(f=2),a===!0&&(f=3);let p=o.attributes.position.count*f,m=1;p>t.maxTextureSize&&(m=Math.ceil(p/t.maxTextureSize),p=t.maxTextureSize);let h=new Float32Array(p*m*4*u),g=new ho(h,p,m,u);g.type=un,g.needsUpdate=!0;let _=f*4;for(let t=0;t<u;t++){let r=s[t],o=c[t],u=l[t],d=p*m*4*t;for(let t=0;t<r.count;t++){let s=t*_;e===!0&&(i.fromBufferAttribute(r,t),h[d+s+0]=i.x,h[d+s+1]=i.y,h[d+s+2]=i.z,h[d+s+3]=0),n===!0&&(i.fromBufferAttribute(o,t),h[d+s+4]=i.x,h[d+s+5]=i.y,h[d+s+6]=i.z,h[d+s+7]=0),a===!0&&(i.fromBufferAttribute(u,t),h[d+s+8]=i.x,h[d+s+9]=i.y,h[d+s+10]=i.z,h[d+s+11]=u.itemSize===4?i.w:1)}}d={count:u,texture:g,size:new V(p,m)},r.set(o,d);function v(){g.dispose(),r.delete(o),o.removeEventListener(`dispose`,v)}o.addEventListener(`dispose`,v)}if(a.isInstancedMesh===!0&&a.morphTexture!==null)s.getUniforms().setValue(e,`morphTexture`,a.morphTexture,n);else{let t=0;for(let e=0;e<c.length;e++)t+=c[e];let n=o.morphTargetsRelative?1:1-t;s.getUniforms().setValue(e,`morphTargetBaseInfluence`,n),s.getUniforms().setValue(e,`morphTargetInfluences`,c)}s.getUniforms().setValue(e,`morphTargetsTexture`,d.texture,n),s.getUniforms().setValue(e,`morphTargetsTextureSize`,d.size)}}}function iv(e,t,n,r,i){let a=new WeakMap;function o(e){let t=e.target;t.removeEventListener(`dispose`,o),r.releaseStatesOfObject(t),n.remove(t.instanceMatrix),t.instanceColor!==null&&n.remove(t.instanceColor)}return{update:function(r){let s=i.render.frame,c=r.geometry,l=t.get(r,c);if(a.get(l)!==s&&(t.update(l),a.set(l,s)),r.isInstancedMesh&&(r.hasEventListener(`dispose`,o)===!1&&r.addEventListener(`dispose`,o),a.get(r)!==s&&(n.update(r.instanceMatrix,e.ARRAY_BUFFER),r.instanceColor!==null&&n.update(r.instanceColor,e.ARRAY_BUFFER),a.set(r,s))),r.isSkinnedMesh){let e=r.skeleton;a.get(e)!==s&&(e.update(),a.set(e,s))}return l},dispose:function(){a=new WeakMap}}}var av={1:`LINEAR_TONE_MAPPING`,2:`REINHARD_TONE_MAPPING`,3:`CINEON_TONE_MAPPING`,4:`ACES_FILMIC_TONE_MAPPING`,6:`AGX_TONE_MAPPING`,7:`NEUTRAL_TONE_MAPPING`,5:`CUSTOM_TONE_MAPPING`};function ov(e,t,n,r,i,a){let o=new mo(t,n,{type:e,depthBuffer:i,stencilBuffer:a,samples:r?4:0,storeMultisampledDepthBuffer:!1,storeMultisampledStencilBuffer:!1,resolveDepthBuffer:!1,resolveStencilBuffer:!1}),s=null,c=null,l=null,u=new Tl;u.setAttribute(`position`,new K([-1,3,0,-1,-1,0,3,-1,0],3)),u.setAttribute(`uv`,new K([0,2,0,0,2,0],2));let d=new mg({uniforms:{tDiffuse:{value:null}},vertexShader:`
			precision highp float;

			uniform mat4 modelViewMatrix;
			uniform mat4 projectionMatrix;

			attribute vec3 position;
			attribute vec2 uv;

			varying vec2 vUv;

			void main() {
				vUv = uv;
				gl_Position = projectionMatrix * modelViewMatrix * vec4( position, 1.0 );
			}`,fragmentShader:`
			precision highp float;

			uniform sampler2D tDiffuse;

			varying vec2 vUv;

			#include <tonemapping_pars_fragment>
			#include <colorspace_pars_fragment>

			void main() {
				gl_FragColor = texture2D( tDiffuse, vUv );

				#ifdef LINEAR_TONE_MAPPING
					gl_FragColor.rgb = LinearToneMapping( gl_FragColor.rgb );
				#elif defined( REINHARD_TONE_MAPPING )
					gl_FragColor.rgb = ReinhardToneMapping( gl_FragColor.rgb );
				#elif defined( CINEON_TONE_MAPPING )
					gl_FragColor.rgb = CineonToneMapping( gl_FragColor.rgb );
				#elif defined( ACES_FILMIC_TONE_MAPPING )
					gl_FragColor.rgb = ACESFilmicToneMapping( gl_FragColor.rgb );
				#elif defined( AGX_TONE_MAPPING )
					gl_FragColor.rgb = AgXToneMapping( gl_FragColor.rgb );
				#elif defined( NEUTRAL_TONE_MAPPING )
					gl_FragColor.rgb = NeutralToneMapping( gl_FragColor.rgb );
				#elif defined( CUSTOM_TONE_MAPPING )
					gl_FragColor.rgb = CustomToneMapping( gl_FragColor.rgb );
				#endif

				#ifdef SRGB_TRANSFER
					gl_FragColor = sRGBTransferOETF( gl_FragColor );
				#endif
			}`,depthTest:!1,depthWrite:!1}),f=new xd(u,d),p=new E_(-1,1,1,-1,0,1),m=null,h=null,g=!1,_,v=null,y=[],b=!1,x=performance.now();this.setSize=function(e,t){o.setSize(e,t),s!==null&&s.setSize(e,t),c!==null&&c.setSize(e,t);for(let n=0;n<y.length;n++){let r=y[n];r.setSize&&r.setSize(e,t)}},this.setEffects=function(e){y=e,b=y.length>0&&y[0].isRenderPass===!0;let t=o.width,n=o.height;y.length>0&&s===null&&(s=new mo(t,n,{type:dn,depthBuffer:!1,stencilBuffer:!1}),c=new mo(t,n,{type:dn,depthBuffer:!1,stencilBuffer:!1}));let r=i===!0&&y.some(e=>e.needsDepthTexture===!0);r!==(o.depthTexture!==null)&&(r===!0&&l===null&&(l=new up(t,n),a===!0&&(l.format=xn,l.type=mn)),o.dispose(),o.depthTexture=r?l:null,o.resolveDepthBuffer=r,o.storeMultisampledDepthBuffer=r);for(let e=0;e<y.length;e++){let i=y[e];i.setSize&&i.setSize(t,n),r&&i.needsDepthTexture===!0&&i.setDepthTexture&&i.setDepthTexture(l)}},this.begin=function(e,t){if(g||e.toneMapping===0&&y.length===0)return!1;if(v=t,t!==null){let e=t.width,n=t.height;(o.width!==e||o.height!==n)&&this.setSize(e,n)}return b===!1&&e.setRenderTarget(o),_=e.toneMapping,e.toneMapping=0,!0},this.hasRenderPass=function(){return b},this.end=function(e){e.toneMapping=_,g=!0;let t=performance.now(),n=(t-x)/1e3;x=t;let r=o,i=s;for(let t=0;t<y.length;t++){let a=y[t];a.enabled!==!1&&(a.render(e,i,r,n),a.needsSwap!==!1&&(r=i,i=i===s?c:s))}if(m!==e.outputColorSpace||h!==e.toneMapping){m=e.outputColorSpace,h=e.toneMapping,d.defines={},eo.getTransfer(m)===`srgb`&&(d.defines.SRGB_TRANSFER=``);let t=av[h];t&&(d.defines[t]=``),d.needsUpdate=!0}d.uniforms.tDiffuse.value=r.texture,e.setRenderTarget(v),e.render(f,p),v=null,g=!1},this.isCompositing=function(){return g},this.dispose=function(){o.dispose(),s!==null&&s.dispose(),c!==null&&c.dispose(),l!==null&&l.dispose(),u.dispose(),d.dispose()}}var sv=new uo,cv=new up(1,1),lv=new dp(1),uv=new ho,dv=new go,fv=new cp,pv=[],mv=[],hv=new Float32Array(16),gv=new Float32Array(9),_v=new Float32Array(4);function vv(e,t,n){let r=e[0];if(r<=0||r>0)return e;let i=t*n,a=pv[i];if(a===void 0&&(a=new Float32Array(i),pv[i]=a),t!==0){r.toArray(a,0);for(let r=1,i=0;r!==t;++r)i+=n,e[r].toArray(a,i)}return a}function yv(e,t){if(e.length!==t.length)return!1;for(let n=0,r=e.length;n<r;n++)if(e[n]!==t[n])return!1;return!0}function bv(e,t){for(let n=0,r=t.length;n<r;n++)e[n]=t[n]}function xv(e,t){let n=mv[t];n===void 0&&(n=new Int32Array(t),mv[t]=n);for(let r=0;r!==t;++r)n[r]=e.allocateTextureUnit();return n}function Sv(e,t){let n=this.cache;n[0]!==t&&(e.uniform1f(this.addr,t),n[0]=t)}function Cv(e,t){let n=this.cache;if(t.x!==void 0)(n[0]!==t.x||n[1]!==t.y)&&(e.uniform2f(this.addr,t.x,t.y),n[0]=t.x,n[1]=t.y);else{if(yv(n,t))return;e.uniform2fv(this.addr,t),bv(n,t)}}function wv(e,t){let n=this.cache;if(t.x!==void 0)(n[0]!==t.x||n[1]!==t.y||n[2]!==t.z)&&(e.uniform3f(this.addr,t.x,t.y,t.z),n[0]=t.x,n[1]=t.y,n[2]=t.z);else if(t.r!==void 0)(n[0]!==t.r||n[1]!==t.g||n[2]!==t.b)&&(e.uniform3f(this.addr,t.r,t.g,t.b),n[0]=t.r,n[1]=t.g,n[2]=t.b);else{if(yv(n,t))return;e.uniform3fv(this.addr,t),bv(n,t)}}function Tv(e,t){let n=this.cache;if(t.x!==void 0)(n[0]!==t.x||n[1]!==t.y||n[2]!==t.z||n[3]!==t.w)&&(e.uniform4f(this.addr,t.x,t.y,t.z,t.w),n[0]=t.x,n[1]=t.y,n[2]=t.z,n[3]=t.w);else{if(yv(n,t))return;e.uniform4fv(this.addr,t),bv(n,t)}}function Ev(e,t){let n=this.cache,r=t.elements;if(r===void 0){if(yv(n,t))return;e.uniformMatrix2fv(this.addr,!1,t),bv(n,t)}else{if(yv(n,r))return;_v.set(r),e.uniformMatrix2fv(this.addr,!1,_v),bv(n,r)}}function ey(e,t){let n=this.cache,r=t.elements;if(r===void 0){if(yv(n,t))return;e.uniformMatrix3fv(this.addr,!1,t),bv(n,t)}else{if(yv(n,r))return;gv.set(r),e.uniformMatrix3fv(this.addr,!1,gv),bv(n,r)}}function ty(e,t){let n=this.cache,r=t.elements;if(r===void 0){if(yv(n,t))return;e.uniformMatrix4fv(this.addr,!1,t),bv(n,t)}else{if(yv(n,r))return;hv.set(r),e.uniformMatrix4fv(this.addr,!1,hv),bv(n,r)}}function ny(e,t){let n=this.cache;t=Number(t),n[0]!==t&&(e.uniform1i(this.addr,t),n[0]=t)}function ry(e,t){let n=this.cache;if(t.x!==void 0)(n[0]!==t.x||n[1]!==t.y)&&(e.uniform2i(this.addr,t.x,t.y),n[0]=t.x,n[1]=t.y);else{if(yv(n,t))return;e.uniform2iv(this.addr,t),bv(n,t)}}function iy(e,t){let n=this.cache;if(t.x!==void 0)(n[0]!==t.x||n[1]!==t.y||n[2]!==t.z)&&(e.uniform3i(this.addr,t.x,t.y,t.z),n[0]=t.x,n[1]=t.y,n[2]=t.z);else{if(yv(n,t))return;e.uniform3iv(this.addr,t),bv(n,t)}}function ay(e,t){let n=this.cache;if(t.x!==void 0)(n[0]!==t.x||n[1]!==t.y||n[2]!==t.z||n[3]!==t.w)&&(e.uniform4i(this.addr,t.x,t.y,t.z,t.w),n[0]=t.x,n[1]=t.y,n[2]=t.z,n[3]=t.w);else{if(yv(n,t))return;e.uniform4iv(this.addr,t),bv(n,t)}}function oy(e,t){let n=this.cache;n[0]!==t&&(e.uniform1ui(this.addr,t),n[0]=t)}function sy(e,t){let n=this.cache;if(t.x!==void 0)(n[0]!==t.x||n[1]!==t.y)&&(e.uniform2ui(this.addr,t.x,t.y),n[0]=t.x,n[1]=t.y);else{if(yv(n,t))return;e.uniform2uiv(this.addr,t),bv(n,t)}}function cy(e,t){let n=this.cache;if(t.x!==void 0)(n[0]!==t.x||n[1]!==t.y||n[2]!==t.z)&&(e.uniform3ui(this.addr,t.x,t.y,t.z),n[0]=t.x,n[1]=t.y,n[2]=t.z);else{if(yv(n,t))return;e.uniform3uiv(this.addr,t),bv(n,t)}}function ly(e,t){let n=this.cache;if(t.x!==void 0)(n[0]!==t.x||n[1]!==t.y||n[2]!==t.z||n[3]!==t.w)&&(e.uniform4ui(this.addr,t.x,t.y,t.z,t.w),n[0]=t.x,n[1]=t.y,n[2]=t.z,n[3]=t.w);else{if(yv(n,t))return;e.uniform4uiv(this.addr,t),bv(n,t)}}function uy(e){return e.version===0&&(e.compareFunction=519,e.needsUpdate=!0),e}function dy(e,t,n){let r=this.cache,i=n.allocateTextureUnit(),a;r[0]!==i&&(e.uniform1i(this.addr,i),r[0]=i),a=this.type===e.SAMPLER_2D_SHADOW?uy(cv):sv,n.setTexture2D(t||a,i)}function fy(e,t,n){let r=this.cache,i=n.allocateTextureUnit();r[0]!==i&&(e.uniform1i(this.addr,i),r[0]=i),n.setTexture3D(t||dv,i)}function py(e,t,n){let r=this.cache,i=n.allocateTextureUnit(),a;r[0]!==i&&(e.uniform1i(this.addr,i),r[0]=i),a=this.type===e.SAMPLER_CUBE_SHADOW?uy(lv):fv,n.setTextureCube(t||a,i)}function my(e,t,n){let r=this.cache,i=n.allocateTextureUnit();r[0]!==i&&(e.uniform1i(this.addr,i),r[0]=i),n.setTexture2DArray(t||uv,i)}function hy(e){switch(e){case 5126:return Sv;case 35664:return Cv;case 35665:return wv;case 35666:return Tv;case 35674:return Ev;case 35675:return ey;case 35676:return ty;case 5124:case 35670:return ny;case 35667:case 35671:return ry;case 35668:case 35672:return iy;case 35669:case 35673:return ay;case 5125:return oy;case 36294:return sy;case 36295:return cy;case 36296:return ly;case 35678:case 36198:case 36298:case 36306:case 35682:return dy;case 35679:case 36299:case 36307:return fy;case 35680:case 36300:case 36308:case 36293:return py;case 36289:case 36303:case 36311:case 36292:return my}}function gy(e,t){e.uniform1fv(this.addr,t)}function _y(e,t){let n=vv(t,this.size,2);e.uniform2fv(this.addr,n)}function vy(e,t){let n=vv(t,this.size,3);e.uniform3fv(this.addr,n)}function yy(e,t){let n=vv(t,this.size,4);e.uniform4fv(this.addr,n)}function by(e,t){let n=vv(t,this.size,4);e.uniformMatrix2fv(this.addr,!1,n)}function xy(e,t){let n=vv(t,this.size,9);e.uniformMatrix3fv(this.addr,!1,n)}function Sy(e,t){let n=vv(t,this.size,16);e.uniformMatrix4fv(this.addr,!1,n)}function Cy(e,t){e.uniform1iv(this.addr,t)}function wy(e,t){e.uniform2iv(this.addr,t)}function Ty(e,t){e.uniform3iv(this.addr,t)}function Ey(e,t){e.uniform4iv(this.addr,t)}function e2(e,t){e.uniform1uiv(this.addr,t)}function t2(e,t){e.uniform2uiv(this.addr,t)}function n2(e,t){e.uniform3uiv(this.addr,t)}function r2(e,t){e.uniform4uiv(this.addr,t)}function i2(e,t,n){let r=this.cache,i=t.length,a=xv(n,i),o;yv(r,a)||(e.uniform1iv(this.addr,a),bv(r,a)),o=this.type===e.SAMPLER_2D_SHADOW?uy(cv):sv;for(let e=0;e!==i;++e)n.setTexture2D(t[e]||o,a[e])}function a2(e,t,n){let r=this.cache,i=t.length,a=xv(n,i);yv(r,a)||(e.uniform1iv(this.addr,a),bv(r,a));for(let e=0;e!==i;++e)n.setTexture3D(t[e]||dv,a[e])}function o2(e,t,n){let r=this.cache,i=t.length,a=xv(n,i),o;yv(r,a)||(e.uniform1iv(this.addr,a),bv(r,a)),o=this.type===e.SAMPLER_CUBE_SHADOW?uy(lv):fv;for(let e=0;e!==i;++e)n.setTextureCube(t[e]||o,a[e])}function s2(e,t,n){let r=this.cache,i=t.length,a=xv(n,i);yv(r,a)||(e.uniform1iv(this.addr,a),bv(r,a));for(let e=0;e!==i;++e)n.setTexture2DArray(t[e]||uv,a[e])}function c2(e){switch(e){case 5126:return gy;case 35664:return _y;case 35665:return vy;case 35666:return yy;case 35674:return by;case 35675:return xy;case 35676:return Sy;case 5124:case 35670:return Cy;case 35667:case 35671:return wy;case 35668:case 35672:return Ty;case 35669:case 35673:return Ey;case 5125:return e2;case 36294:return t2;case 36295:return n2;case 36296:return r2;case 35678:case 36198:case 36298:case 36306:case 35682:return i2;case 35679:case 36299:case 36307:return a2;case 35680:case 36300:case 36308:case 36293:return o2;case 36289:case 36303:case 36311:case 36292:return s2}}var l2=class{constructor(e,t,n){this.id=e,this.addr=n,this.cache=[],this.type=t.type,this.setValue=hy(t.type)}},u2=class{constructor(e,t,n){this.id=e,this.addr=n,this.cache=[],this.type=t.type,this.size=t.size,this.setValue=c2(t.type)}},d2=class{constructor(e){this.id=e,this.seq=[],this.map={}}setValue(e,t,n){let r=this.seq;for(let i=0,a=r.length;i!==a;++i){let a=r[i];a.setValue(e,t[a.id],n)}}},f2=/(\w+)(\])?(\[|\.)?/g;function p2(e,t){e.seq.push(t),e.map[t.id]=t}function m2(e,t,n){let r=e.name,i=r.length;for(f2.lastIndex=0;;){let a=f2.exec(r),o=f2.lastIndex,s=a[1],c=a[2]===`]`,l=a[3];if(c&&(s|=0),l===void 0||l===`[`&&o+2===i){p2(n,l===void 0?new l2(s,e,t):new u2(s,e,t));break}{let e=n.map[s];e===void 0&&(e=new d2(s),p2(n,e)),n=e}}}var h2=class{constructor(e,t){this.seq=[],this.map={};let n=e.getProgramParameter(t,e.ACTIVE_UNIFORMS);for(let r=0;r<n;++r){let n=e.getActiveUniform(t,r);m2(n,e.getUniformLocation(t,n.name),this)}let r=[],i=[];for(let t of this.seq)t.type===e.SAMPLER_2D_SHADOW||t.type===e.SAMPLER_CUBE_SHADOW||t.type===e.SAMPLER_2D_ARRAY_SHADOW?r.push(t):i.push(t);r.length>0&&(this.seq=r.concat(i))}setValue(e,t,n,r){let i=this.map[t];i!==void 0&&i.setValue(e,n,r)}setOptional(e,t,n){let r=t[n];r!==void 0&&this.setValue(e,n,r)}static upload(e,t,n,r){for(let i=0,a=t.length;i!==a;++i){let a=t[i],o=n[a.id];o.needsUpdate!==!1&&a.setValue(e,o.value,r)}}static seqWithValue(e,t){let n=[];for(let r=0,i=e.length;r!==i;++r){let i=e[r];i.id in t&&n.push(i)}return n}};function g2(e,t,n){let r=e.createShader(t);return e.shaderSource(r,n),e.compileShader(r),r}var _2=37297,v2=0;function y2(e,t){let n=e.split(`
`),r=[],i=Math.max(t-6,0),a=Math.min(t+6,n.length);for(let e=i;e<a;e++){let i=e+1;r.push(`${i===t?`>`:` `} ${i}: ${n[e]}`)}return r.join(`
`)}var b2=new U;function x2(e){eo._getMatrix(b2,eo.workingColorSpace,e);let t=`mat3( ${b2.elements.map(e=>e.toFixed(4))} )`;switch(eo.getTransfer(e)){case bi:return[t,`LinearTransferOETF`];case xi:return[t,`sRGBTransferOETF`];default:return z(`WebGLProgram: Unsupported color space: `,e),[t,`LinearTransferOETF`]}}function S2(e,t,n){let r=e.getShaderParameter(t,e.COMPILE_STATUS),i=(e.getShaderInfoLog(t)||``).trim();if(r&&i===``)return``;let a=/ERROR: 0:(\d+)/.exec(i);if(a){let r=parseInt(a[1]);return n.toUpperCase()+`

`+i+`

`+y2(e.getShaderSource(t),r)}return i}var C2={1:`Linear`,2:`Reinhard`,3:`Cineon`,4:`ACESFilmic`,6:`AgX`,7:`Neutral`,5:`Custom`},w2=new H;function T2(e){let t=[];for(let n in e){let r=e[n];r!==!1&&t.push(`#define `+n+` `+r)}return t.join(`
`)}function E2(e,t){let n={},r=e.getProgramParameter(t,e.ACTIVE_ATTRIBUTES);for(let i=0;i<r;i++){let r=e.getActiveAttrib(t,i),a=r.name,o=1;r.type===e.FLOAT_MAT2&&(o=2),r.type===e.FLOAT_MAT3&&(o=3),r.type===e.FLOAT_MAT4&&(o=4),n[a]={type:r.type,location:e.getAttribLocation(t,a),locationSize:o}}return n}function e4(e){return e!==``}function t4(e,t){let n=t.numSpotLightShadows+t.numSpotLightMaps-t.numSpotLightShadowsWithMaps;return e.replace(/NUM_SUN_LIGHTS/g,t.numSunLights).replace(/NUM_DIR_LIGHTS/g,t.numDirLights).replace(/NUM_SPOT_LIGHTS/g,t.numSpotLights).replace(/NUM_SPOT_LIGHT_MAPS/g,t.numSpotLightMaps).replace(/NUM_SPOT_LIGHT_COORDS/g,n).replace(/NUM_RECT_AREA_LIGHTS/g,t.numRectAreaLights).replace(/NUM_POINT_LIGHTS/g,t.numPointLights).replace(/NUM_HEMI_LIGHTS/g,t.numHemiLights).replace(/NUM_SUN_LIGHT_SHADOWS/g,t.numSunLightShadows).replace(/NUM_DIR_LIGHT_SHADOWS/g,t.numDirLightShadows).replace(/NUM_SPOT_LIGHT_SHADOWS_WITH_MAPS/g,t.numSpotLightShadowsWithMaps).replace(/NUM_SPOT_LIGHT_SHADOWS/g,t.numSpotLightShadows).replace(/NUM_POINT_LIGHT_SHADOWS/g,t.numPointLightShadows).replace(/NUM_LIGHT_PROBE_GRIDS/g,t.numLightProbeGrids)}function n4(e,t){return e.replace(/NUM_CLIPPING_PLANES/g,t.numClippingPlanes).replace(/UNION_CLIPPING_PLANES/g,t.numClippingPlanes-t.numClipIntersection)}var r4=/^[ \t]*#include +<([\w\d./]+)>/gm;function i4(e){return e.replace(r4,a4)}function a4(e,t){let n=q[t];if(n===void 0)throw Error(`THREE.WebGLProgram: Can not resolve #include <`+t+`>`);return i4(n)}var o4=/#pragma unroll_loop_start\s+for\s*\(\s*int\s+i\s*=\s*(\d+)\s*;\s*i\s*<\s*(\d+)\s*;\s*i\s*\+\+\s*\)\s*{([\s\S]+?)}\s+#pragma unroll_loop_end/g;function s4(e){return e.replace(o4,c4)}function c4(e,t,n,r){let i=``;for(let e=parseInt(t);e<parseInt(n);e++)i+=r.replace(/\[\s*i\s*\]/g,`[ `+e+` ]`).replace(/UNROLLED_LOOP_INDEX/g,e);return i}function l4(e){let t=`precision ${e.precision} float;
	precision ${e.precision} int;
	precision ${e.precision} sampler2D;
	precision ${e.precision} samplerCube;
	precision ${e.precision} sampler3D;
	precision ${e.precision} sampler2DArray;
	precision ${e.precision} sampler2DShadow;
	precision ${e.precision} samplerCubeShadow;
	precision ${e.precision} sampler2DArrayShadow;
	precision ${e.precision} isampler2D;
	precision ${e.precision} isampler3D;
	precision ${e.precision} isamplerCube;
	precision ${e.precision} isampler2DArray;
	precision ${e.precision} usampler2D;
	precision ${e.precision} usampler3D;
	precision ${e.precision} usamplerCube;
	precision ${e.precision} usampler2DArray;
	`;return e.precision===`highp`?t+=`
#define HIGH_PRECISION`:e.precision===`mediump`?t+=`
#define MEDIUM_PRECISION`:e.precision===`lowp`&&(t+=`
#define LOW_PRECISION`),t}var u4={1:`SHADOWMAP_TYPE_PCF`,3:`SHADOWMAP_TYPE_VSM`},d4={302:`ENVMAP_MODE_REFRACTION`},f4={0:`ENVMAP_BLENDING_MULTIPLY`,1:`ENVMAP_BLENDING_MIX`,2:`ENVMAP_BLENDING_ADD`};function p4(e,t,n,r){let i=e.getContext(),a=n.defines,o=n.vertexShader,s=n.fragmentShader,c=function(e){return u4[e.shadowMapType]||`SHADOWMAP_TYPE_BASIC`}(n),l=n.envMapPMREM===!0?`ENVMAP_TYPE_PMREM`:`ENVMAP_TYPE_CUBE`,u=n.envMap===!1?`ENVMAP_MODE_REFLECTION`:d4[n.envMapMode]||`ENVMAP_MODE_REFLECTION`,d=n.envMap===!1?`ENVMAP_BLENDING_NONE`:f4[n.combine]||`ENVMAP_BLENDING_NONE`,f=[n.extensionClipCullDistance?`#extension GL_ANGLE_clip_cull_distance : require`:``,n.extensionMultiDraw?`#extension GL_ANGLE_multi_draw : require`:``].filter(e4).join(`
`),p=T2(a),m=i.createProgram(),h,g,_=n.glslVersion?`#version `+n.glslVersion+`
`:``;n.isRawShaderMaterial?((h=[`#define SHADER_TYPE `+n.shaderType,`#define SHADER_NAME `+n.shaderName,p].filter(e4).join(`
`)).length>0&&(h+=`
`),(g=[`#define SHADER_TYPE `+n.shaderType,`#define SHADER_NAME `+n.shaderName,p].filter(e4).join(`
`)).length>0&&(g+=`
`)):(h=[l4(n),`#define SHADER_TYPE `+n.shaderType,`#define SHADER_NAME `+n.shaderName,p,n.extensionClipCullDistance?`#define USE_CLIP_DISTANCE`:``,n.batching?`#define USE_BATCHING`:``,n.batchingColor?`#define USE_BATCHING_COLOR`:``,n.instancing?`#define USE_INSTANCING`:``,n.instancingColor?`#define USE_INSTANCING_COLOR`:``,n.instancingMorph?`#define USE_INSTANCING_MORPH`:``,n.useFog&&n.fog?`#define USE_FOG`:``,n.useFog&&n.fogExp2?`#define FOG_EXP2`:``,n.map?`#define USE_MAP`:``,n.envMap?`#define USE_ENVMAP`:``,n.envMap?`#define `+u:``,n.lightMap?`#define USE_LIGHTMAP`:``,n.aoMap?`#define USE_AOMAP`:``,n.bumpMap?`#define USE_BUMPMAP`:``,n.normalMap?`#define USE_NORMALMAP`:``,n.normalMapObjectSpace?`#define USE_NORMALMAP_OBJECTSPACE`:``,n.normalMapTangentSpace?`#define USE_NORMALMAP_TANGENTSPACE`:``,n.displacementMap?`#define USE_DISPLACEMENTMAP`:``,n.emissiveMap?`#define USE_EMISSIVEMAP`:``,n.anisotropy?`#define USE_ANISOTROPY`:``,n.anisotropyMap?`#define USE_ANISOTROPYMAP`:``,n.clearcoatMap?`#define USE_CLEARCOATMAP`:``,n.clearcoatRoughnessMap?`#define USE_CLEARCOAT_ROUGHNESSMAP`:``,n.clearcoatNormalMap?`#define USE_CLEARCOAT_NORMALMAP`:``,n.diffuseRoughnessMap?`#define USE_DIFFUSE_ROUGHNESSMAP`:``,n.iridescenceMap?`#define USE_IRIDESCENCEMAP`:``,n.iridescenceThicknessMap?`#define USE_IRIDESCENCE_THICKNESSMAP`:``,n.specularMap?`#define USE_SPECULARMAP`:``,n.specularColorMap?`#define USE_SPECULAR_COLORMAP`:``,n.specularIntensityMap?`#define USE_SPECULAR_INTENSITYMAP`:``,n.roughnessMap?`#define USE_ROUGHNESSMAP`:``,n.metalnessMap?`#define USE_METALNESSMAP`:``,n.alphaMap?`#define USE_ALPHAMAP`:``,n.alphaHash?`#define USE_ALPHAHASH`:``,n.transmission?`#define USE_TRANSMISSION`:``,n.transmissionMap?`#define USE_TRANSMISSIONMAP`:``,n.thicknessMap?`#define USE_THICKNESSMAP`:``,n.sheenColorMap?`#define USE_SHEEN_COLORMAP`:``,n.sheenRoughnessMap?`#define USE_SHEEN_ROUGHNESSMAP`:``,n.mapUv?`#define MAP_UV `+n.mapUv:``,n.alphaMapUv?`#define ALPHAMAP_UV `+n.alphaMapUv:``,n.lightMapUv?`#define LIGHTMAP_UV `+n.lightMapUv:``,n.aoMapUv?`#define AOMAP_UV `+n.aoMapUv:``,n.emissiveMapUv?`#define EMISSIVEMAP_UV `+n.emissiveMapUv:``,n.bumpMapUv?`#define BUMPMAP_UV `+n.bumpMapUv:``,n.normalMapUv?`#define NORMALMAP_UV `+n.normalMapUv:``,n.displacementMapUv?`#define DISPLACEMENTMAP_UV `+n.displacementMapUv:``,n.metalnessMapUv?`#define METALNESSMAP_UV `+n.metalnessMapUv:``,n.roughnessMapUv?`#define ROUGHNESSMAP_UV `+n.roughnessMapUv:``,n.anisotropyMapUv?`#define ANISOTROPYMAP_UV `+n.anisotropyMapUv:``,n.clearcoatMapUv?`#define CLEARCOATMAP_UV `+n.clearcoatMapUv:``,n.clearcoatNormalMapUv?`#define CLEARCOAT_NORMALMAP_UV `+n.clearcoatNormalMapUv:``,n.clearcoatRoughnessMapUv?`#define CLEARCOAT_ROUGHNESSMAP_UV `+n.clearcoatRoughnessMapUv:``,n.diffuseRoughnessMapUv?`#define DIFFUSE_ROUGHNESSMAP_UV `+n.diffuseRoughnessMapUv:``,n.iridescenceMapUv?`#define IRIDESCENCEMAP_UV `+n.iridescenceMapUv:``,n.iridescenceThicknessMapUv?`#define IRIDESCENCE_THICKNESSMAP_UV `+n.iridescenceThicknessMapUv:``,n.sheenColorMapUv?`#define SHEEN_COLORMAP_UV `+n.sheenColorMapUv:``,n.sheenRoughnessMapUv?`#define SHEEN_ROUGHNESSMAP_UV `+n.sheenRoughnessMapUv:``,n.specularMapUv?`#define SPECULARMAP_UV `+n.specularMapUv:``,n.specularColorMapUv?`#define SPECULAR_COLORMAP_UV `+n.specularColorMapUv:``,n.specularIntensityMapUv?`#define SPECULAR_INTENSITYMAP_UV `+n.specularIntensityMapUv:``,n.transmissionMapUv?`#define TRANSMISSIONMAP_UV `+n.transmissionMapUv:``,n.thicknessMapUv?`#define THICKNESSMAP_UV `+n.thicknessMapUv:``,n.vertexTangents&&n.flatShading===!1?`#define USE_TANGENT`:``,n.vertexNormals?`#define HAS_NORMAL`:``,n.vertexColors?`#define USE_COLOR`:``,n.vertexAlphas?`#define USE_COLOR_ALPHA`:``,n.vertexUv1s?`#define USE_UV1`:``,n.vertexUv2s?`#define USE_UV2`:``,n.vertexUv3s?`#define USE_UV3`:``,n.pointsUvs?`#define USE_POINTS_UV`:``,n.flatShading?`#define FLAT_SHADED`:``,n.skinning?`#define USE_SKINNING`:``,n.morphTargets?`#define USE_MORPHTARGETS`:``,n.morphNormals&&n.flatShading===!1?`#define USE_MORPHNORMALS`:``,n.morphColors?`#define USE_MORPHCOLORS`:``,n.morphTargetsCount>0?`#define MORPHTARGETS_TEXTURE_STRIDE `+n.morphTextureStride:``,n.morphTargetsCount>0?`#define MORPHTARGETS_COUNT `+n.morphTargetsCount:``,n.doubleSided?`#define DOUBLE_SIDED`:``,n.flipSided?`#define FLIP_SIDED`:``,n.shadowMapEnabled?`#define USE_SHADOWMAP`:``,n.shadowMapEnabled?`#define `+c:``,n.sizeAttenuation?`#define USE_SIZEATTENUATION`:``,n.logarithmicDepthBuffer?`#define USE_LOGARITHMIC_DEPTH_BUFFER`:``,n.reversedDepthBuffer?`#define USE_REVERSED_DEPTH_BUFFER`:``,`uniform mat4 modelMatrix;`,`uniform mat4 modelViewMatrix;`,`uniform mat4 projectionMatrix;`,`uniform mat4 viewMatrix;`,`uniform mat3 normalMatrix;`,`uniform vec3 cameraPosition;`,`uniform bool isOrthographic;`,`#ifdef USE_INSTANCING`,`	attribute mat4 instanceMatrix;`,`#endif`,`#ifdef USE_INSTANCING_COLOR`,`	attribute vec3 instanceColor;`,`#endif`,`#ifdef USE_INSTANCING_MORPH`,`	uniform sampler2D morphTexture;`,`#endif`,`attribute vec3 position;`,`attribute vec3 normal;`,`attribute vec2 uv;`,`#ifdef USE_UV1`,`	attribute vec2 uv1;`,`#endif`,`#ifdef USE_UV2`,`	attribute vec2 uv2;`,`#endif`,`#ifdef USE_UV3`,`	attribute vec2 uv3;`,`#endif`,`#ifdef USE_TANGENT`,`	attribute vec4 tangent;`,`#endif`,`#if defined( USE_COLOR_ALPHA )`,`	attribute vec4 color;`,`#elif defined( USE_COLOR )`,`	attribute vec3 color;`,`#endif`,`#ifdef USE_SKINNING`,`	attribute vec4 skinIndex;`,`	attribute vec4 skinWeight;`,`#endif`,`
`].filter(e4).join(`
`),g=[l4(n),`#define SHADER_TYPE `+n.shaderType,`#define SHADER_NAME `+n.shaderName,p,n.useFog&&n.fog?`#define USE_FOG`:``,n.useFog&&n.fogExp2?`#define FOG_EXP2`:``,n.alphaToCoverage?`#define ALPHA_TO_COVERAGE`:``,n.map?`#define USE_MAP`:``,n.matcap?`#define USE_MATCAP`:``,n.envMap?`#define USE_ENVMAP`:``,n.envMap?`#define `+l:``,n.envMap?`#define `+u:``,n.envMap?`#define `+d:``,n.envMapPMREM?`#define ENVMAP_MAX_LOD `+n.envMapMaxLod+`.0`:``,n.envMapPMREM?`#define ENVMAP_SIZE `+n.envMapSize+`.0`:``,n.lightMap?`#define USE_LIGHTMAP`:``,n.aoMap?`#define USE_AOMAP`:``,n.bumpMap?`#define USE_BUMPMAP`:``,n.normalMap?`#define USE_NORMALMAP`:``,n.normalMapObjectSpace?`#define USE_NORMALMAP_OBJECTSPACE`:``,n.normalMapTangentSpace?`#define USE_NORMALMAP_TANGENTSPACE`:``,n.packedNormalMap?`#define USE_PACKED_NORMALMAP`:``,n.emissiveMap?`#define USE_EMISSIVEMAP`:``,n.anisotropy?`#define USE_ANISOTROPY`:``,n.anisotropyMap?`#define USE_ANISOTROPYMAP`:``,n.clearcoat?`#define USE_CLEARCOAT`:``,n.clearcoatMap?`#define USE_CLEARCOATMAP`:``,n.clearcoatRoughnessMap?`#define USE_CLEARCOAT_ROUGHNESSMAP`:``,n.clearcoatNormalMap?`#define USE_CLEARCOAT_NORMALMAP`:``,n.diffuseRoughness?`#define USE_DIFFUSE_ROUGHNESS`:``,n.diffuseRoughnessMap?`#define USE_DIFFUSE_ROUGHNESSMAP`:``,n.dispersion?`#define USE_DISPERSION`:``,n.retroreflection?`#define USE_RETROREFLECTION`:``,n.iridescence?`#define USE_IRIDESCENCE`:``,n.iridescenceMap?`#define USE_IRIDESCENCEMAP`:``,n.iridescenceThicknessMap?`#define USE_IRIDESCENCE_THICKNESSMAP`:``,n.specularMap?`#define USE_SPECULARMAP`:``,n.specularColorMap?`#define USE_SPECULAR_COLORMAP`:``,n.specularIntensityMap?`#define USE_SPECULAR_INTENSITYMAP`:``,n.roughnessMap?`#define USE_ROUGHNESSMAP`:``,n.metalnessMap?`#define USE_METALNESSMAP`:``,n.alphaMap?`#define USE_ALPHAMAP`:``,n.alphaTest?`#define USE_ALPHATEST`:``,n.alphaHash?`#define USE_ALPHAHASH`:``,n.sheen?`#define USE_SHEEN`:``,n.sheenColorMap?`#define USE_SHEEN_COLORMAP`:``,n.sheenRoughnessMap?`#define USE_SHEEN_ROUGHNESSMAP`:``,n.transmission?`#define USE_TRANSMISSION`:``,n.transmissionMap?`#define USE_TRANSMISSIONMAP`:``,n.thicknessMap?`#define USE_THICKNESSMAP`:``,n.vertexTangents&&n.flatShading===!1?`#define USE_TANGENT`:``,n.vertexColors||n.instancingColor?`#define USE_COLOR`:``,n.vertexAlphas||n.batchingColor?`#define USE_COLOR_ALPHA`:``,n.vertexUv1s?`#define USE_UV1`:``,n.vertexUv2s?`#define USE_UV2`:``,n.vertexUv3s?`#define USE_UV3`:``,n.pointsUvs?`#define USE_POINTS_UV`:``,n.gradientMap?`#define USE_GRADIENTMAP`:``,n.flatShading?`#define FLAT_SHADED`:``,n.doubleSided?`#define DOUBLE_SIDED`:``,n.flipSided?`#define FLIP_SIDED`:``,n.shadowMapEnabled?`#define USE_SHADOWMAP`:``,n.shadowMapEnabled?`#define `+c:``,n.premultipliedAlpha?`#define PREMULTIPLIED_ALPHA`:``,n.decodeVideoTexture?`#define DECODE_VIDEO_TEXTURE`:``,n.decodeVideoTextureEmissive?`#define DECODE_VIDEO_TEXTURE_EMISSIVE`:``,n.logarithmicDepthBuffer?`#define USE_LOGARITHMIC_DEPTH_BUFFER`:``,n.reversedDepthBuffer?`#define USE_REVERSED_DEPTH_BUFFER`:``,`uniform mat4 viewMatrix;`,`uniform vec3 cameraPosition;`,`uniform bool isOrthographic;`,n.toneMapping===0?``:`#define TONE_MAPPING`,n.toneMapping===0?``:q.tonemapping_pars_fragment,n.toneMapping===0?``:function(e,t){let n=C2[t];return n===void 0?(z(`WebGLProgram: Unsupported toneMapping:`,t),`vec3 toneMapping( vec3 color ) { return LinearToneMapping( color ); }`):`vec3 toneMapping( vec3 color ) { return `+n+`ToneMapping( color ); }`}(`toneMapping`,n.toneMapping),n.dithering?`#define DITHERING`:``,n.opaque?`#define OPAQUE`:``,q.colorspace_pars_fragment,function(e,t){let n=x2(t);return[`vec4 ${e}( vec4 value ) {`,`	return ${n[1]}( vec4( ${n[0]} * value.rgb, value.a ) );`,`}`].join(`
`)}(`linearToOutputTexel`,n.outputColorSpace),(eo.getLuminanceCoefficients(w2),[`float luminance( const in vec3 rgb ) {`,`	const vec3 weights = vec3( ${w2.x.toFixed(4)}, ${w2.y.toFixed(4)}, ${w2.z.toFixed(4)} );`,`	return dot( weights, rgb );`,`}`].join(`
`)),n.useDepthPacking?`#define DEPTH_PACKING `+n.depthPacking:``,`
`].filter(e4).join(`
`)),o=i4(o),o=t4(o,n),o=n4(o,n),s=i4(s),s=t4(s,n),s=n4(s,n),o=s4(o),s=s4(s),n.isRawShaderMaterial!==!0&&(_=`#version 300 es
`,h=[f,`#define attribute in`,`#define varying out`,`#define texture2D texture`].join(`
`)+`
`+h,g=[`#define varying in`,n.glslVersion===`300 es`?``:`layout(location = 0) out highp vec4 pc_fragColor;`,n.glslVersion===`300 es`?``:`#define gl_FragColor pc_fragColor`,`#define gl_FragDepthEXT gl_FragDepth`,`#define texture2D texture`,`#define textureCube texture`,`#define texture2DProj textureProj`,`#define texture2DLodEXT textureLod`,`#define texture2DProjLodEXT textureProjLod`,`#define textureCubeLodEXT textureLod`,`#define texture2DGradEXT textureGrad`,`#define texture2DProjGradEXT textureProjGrad`,`#define textureCubeGradEXT textureGrad`].join(`
`)+`
`+g);let v=_+h+o,y=_+g+s,b=g2(i,i.VERTEX_SHADER,v),x=g2(i,i.FRAGMENT_SHADER,y);i.attachShader(m,b),i.attachShader(m,x),n.index0AttributeName===void 0?n.hasPositionAttribute===!0&&i.bindAttribLocation(m,0,`position`):i.bindAttribLocation(m,0,n.index0AttributeName),i.linkProgram(m);function S(t){if(e.debug.checkShaderErrors){let n=i.getProgramInfoLog(m)||``,r=i.getShaderInfoLog(b)||``,a=i.getShaderInfoLog(x)||``,o=n.trim(),s=r.trim(),c=a.trim(),l=!0,u=!0;if(i.getProgramParameter(m,i.LINK_STATUS)===!1){if(l=!1,typeof e.debug.onShaderError==`function`)e.debug.onShaderError(i,m,b,x);else{let e=S2(i,b,`vertex`),n=S2(i,x,`fragment`);B(`WebGLProgram: Shader Error `+i.getError()+` - VALIDATE_STATUS `+i.getProgramParameter(m,i.VALIDATE_STATUS)+`

Material Name: `+t.name+`
Material Type: `+t.type+`

Program Info Log: `+o+`
`+e+`
`+n)}}else o===``?(s===``||c===``)&&(u=!1):z(`WebGLProgram: Program Info Log:`,o);u&&(t.diagnostics={runnable:l,programLog:o,vertexShader:{log:s,prefix:h},fragmentShader:{log:c,prefix:g}})}i.deleteShader(b),i.deleteShader(x),C=new h2(i,m),w=E2(i,m)}let C;this.getUniforms=function(){return C===void 0&&S(this),C};let w;this.getAttributes=function(){return w===void 0&&S(this),w};let T=n.rendererExtensionParallelShaderCompile===!1;return this.isReady=function(){return T===!1&&(T=i.getProgramParameter(m,_2)),T},this.destroy=function(){r.releaseStatesOfProgram(this),i.deleteProgram(m),this.program=void 0},this.type=n.shaderType,this.name=n.shaderName,this.id=v2++,this.cacheKey=t,this.usedTimes=1,this.program=m,this.vertexShader=b,this.fragmentShader=x,this}var m4=0,h4=class{constructor(){this.shaderCache=new Map,this.materialCache=new Map}update(e,t,n){let r=this._getShaderCacheForMaterial(e);return r.has(t)===!1&&(r.add(t),t.usedTimes++),r.has(n)===!1&&(r.add(n),n.usedTimes++),this}remove(e){let t=this.materialCache.get(e);for(let e of t)e.usedTimes--,e.usedTimes===0&&this.shaderCache.delete(e.code);return this.materialCache.delete(e),this}getVertexShaderStage(e){return this._getShaderStage(e.vertexShader)}getFragmentShaderStage(e){return this._getShaderStage(e.fragmentShader)}dispose(){this.shaderCache.clear(),this.materialCache.clear()}_getShaderCacheForMaterial(e){let t=this.materialCache,n=t.get(e);return n===void 0&&(n=new Set,t.set(e,n)),n}_getShaderStage(e){let t=this.shaderCache,n=t.get(e);return n===void 0&&(n=new g4(e),t.set(e,n)),n}},g4=class{constructor(e){this.id=m4++,this.code=e,this.usedTimes=0}};function _4(e,t,n,r,i,a){let o=new es,s=new h4,c=new Set,l=[],u=new Map,d=r.logarithmicDepthBuffer,f={MeshDepthMaterial:`depth`,MeshDistanceMaterial:`distance`,MeshNormalMaterial:`normal`,MeshBasicMaterial:`basic`,MeshLambertMaterial:`lambert`,MeshPhongMaterial:`phong`,MeshToonMaterial:`toon`,MeshStandardMaterial:`physical`,MeshPhysicalMaterial:`physical`,MeshMatcapMaterial:`matcap`,LineBasicMaterial:`basic`,LineDashedMaterial:`dashed`,PointsMaterial:`points`,ShadowMaterial:`shadow`,SpriteMaterial:`sprite`};function p(e){return c.add(e),e===0?`uv`:`uv${e}`}function m(e,t){e.push(t.precision),e.push(t.outputColorSpace),e.push(t.envMapMode),e.push(t.envMapPMREM),e.push(t.envMapMaxLod),e.push(t.envMapSize),e.push(t.mapUv),e.push(t.alphaMapUv),e.push(t.lightMapUv),e.push(t.aoMapUv),e.push(t.bumpMapUv),e.push(t.normalMapUv),e.push(t.displacementMapUv),e.push(t.emissiveMapUv),e.push(t.metalnessMapUv),e.push(t.roughnessMapUv),e.push(t.anisotropyMapUv),e.push(t.clearcoatMapUv),e.push(t.clearcoatNormalMapUv),e.push(t.clearcoatRoughnessMapUv),e.push(t.diffuseRoughnessMapUv),e.push(t.iridescenceMapUv),e.push(t.iridescenceThicknessMapUv),e.push(t.sheenColorMapUv),e.push(t.sheenRoughnessMapUv),e.push(t.specularMapUv),e.push(t.specularColorMapUv),e.push(t.specularIntensityMapUv),e.push(t.transmissionMapUv),e.push(t.thicknessMapUv),e.push(t.combine),e.push(t.fogExp2),e.push(t.sizeAttenuation),e.push(t.morphTargetsCount),e.push(t.numSunLights),e.push(t.numDirLights),e.push(t.numPointLights),e.push(t.numSpotLights),e.push(t.numSpotLightMaps),e.push(t.numHemiLights),e.push(t.numRectAreaLights),e.push(t.numSunLightShadows),e.push(t.numDirLightShadows),e.push(t.numPointLightShadows),e.push(t.numSpotLightShadows),e.push(t.numSpotLightShadowsWithMaps),e.push(t.numLightProbeGrids),e.push(t.shadowMapType),e.push(t.toneMapping),e.push(t.numClippingPlanes),e.push(t.numClipIntersection),e.push(t.depthPacking)}function h(e,t){o.disableAll(),t.instancing&&o.enable(0),t.instancingColor&&o.enable(1),t.instancingMorph&&o.enable(2),t.matcap&&o.enable(3),t.envMap&&o.enable(4),t.normalMapObjectSpace&&o.enable(5),t.normalMapTangentSpace&&o.enable(6),t.clearcoat&&o.enable(7),t.iridescence&&o.enable(8),t.alphaTest&&o.enable(9),t.vertexColors&&o.enable(10),t.vertexAlphas&&o.enable(11),t.vertexUv1s&&o.enable(12),t.vertexUv2s&&o.enable(13),t.vertexUv3s&&o.enable(14),t.vertexTangents&&o.enable(15),t.anisotropy&&o.enable(16),t.alphaHash&&o.enable(17),t.batching&&o.enable(18),t.dispersion&&o.enable(19),t.retroreflection&&o.enable(24),t.diffuseRoughness&&o.enable(25),t.batchingColor&&o.enable(20),t.gradientMap&&o.enable(21),t.packedNormalMap&&o.enable(22),t.vertexNormals&&o.enable(23),e.push(o.mask),o.disableAll(),t.fog&&o.enable(0),t.useFog&&o.enable(1),t.flatShading&&o.enable(2),t.logarithmicDepthBuffer&&o.enable(3),t.reversedDepthBuffer&&o.enable(4),t.skinning&&o.enable(5),t.morphTargets&&o.enable(6),t.morphNormals&&o.enable(7),t.morphColors&&o.enable(8),t.premultipliedAlpha&&o.enable(9),t.shadowMapEnabled&&o.enable(10),t.doubleSided&&o.enable(11),t.flipSided&&o.enable(12),t.useDepthPacking&&o.enable(13),t.dithering&&o.enable(14),t.transmission&&o.enable(15),t.sheen&&o.enable(16),t.opaque&&o.enable(17),t.pointsUvs&&o.enable(18),t.decodeVideoTexture&&o.enable(19),t.decodeVideoTextureEmissive&&o.enable(20),t.alphaToCoverage&&o.enable(21),t.numLightProbeGrids>0&&o.enable(22),t.hasPositionAttribute&&o.enable(23),e.push(o.mask)}return{getParameters:function(i,o,l,u,m,h){var g;let _=u.fog,v=m.geometry,y=i.isMeshStandardMaterial||i.isMeshLambertMaterial||i.isMeshPhongMaterial?u.environment:null,b=i.isMeshStandardMaterial||i.isMeshLambertMaterial&&!i.envMap||i.isMeshPhongMaterial&&!i.envMap,x=t.get(i.envMap||y,b),S=f[i.type],C=r.precision;i.precision!==null&&(C=r.getMaxPrecision(i.precision))!==i.precision&&z(`WebGLProgram.getParameters:`,i.precision,`not supported, using`,C,`instead.`);let w=v.morphAttributes.position||v.morphAttributes.normal||v.morphAttributes.color,T=w===void 0?0:w.length,E=0,D,O,k,A;if(v.morphAttributes.position!==void 0&&(E=1),v.morphAttributes.normal!==void 0&&(E=2),v.morphAttributes.color!==void 0&&(E=3),S){let e=i0[S];D=e.vertexShader,O=e.fragmentShader}else{D=i.vertexShader,O=i.fragmentShader;let e=s.getVertexShaderStage(i),t=s.getFragmentShaderStage(i);s.update(i,e,t),k=e.id,A=t.id}let j=e.getRenderTarget(),ee=e.state.buffers.depth.getReversed(),M=m.isInstancedMesh===!0,N=m.isBatchedMesh===!0,te=!!i.map,P=!!i.matcap,ne=!!x,re=ne&&x.isPMREMTexture===!0,ie=!!i.aoMap,ae=!!i.lightMap,oe=!!i.bumpMap&&i.wireframe===!1,se=!!i.normalMap,F=!!i.displacementMap,ce=!!i.emissiveMap,le=!!i.metalnessMap,ue=!!i.roughnessMap,de=i.anisotropy>0,fe=i.clearcoat>0,pe=i.diffuseRoughness>0,me=i.dispersion>0,he=i.retroreflectivity>0,ge=i.iridescence>0,_e=i.sheen>0,ve=i.transmission>0,ye=de&&!!i.anisotropyMap,be=fe&&!!i.clearcoatMap,xe=fe&&!!i.clearcoatNormalMap,Se=fe&&!!i.clearcoatRoughnessMap,I=pe&&!!i.diffuseRoughnessMap,Ce=ge&&!!i.iridescenceMap,we=ge&&!!i.iridescenceThicknessMap,Te=_e&&!!i.sheenColorMap,L=_e&&!!i.sheenRoughnessMap,Ee=!!i.specularMap,R=!!i.specularColorMap,et=!!i.specularIntensityMap,tt=ve&&!!i.transmissionMap,nt=ve&&!!i.thicknessMap,rt=!!i.gradientMap,it=!!i.alphaMap,at=i.alphaTest>0,ot=!!i.alphaHash,st=!!i.extensions,ct=0;i.toneMapped&&(j===null||j.isXRRenderTarget===!0)&&(ct=e.toneMapping);let lt=re?x.isCompressedCubeTexture?x.image[0].mipmaps:x.mipmaps:null,ut={shaderID:S,shaderType:i.type,shaderName:i.name,vertexShader:D,fragmentShader:O,defines:i.defines,customVertexShaderID:k,customFragmentShaderID:A,isRawShaderMaterial:i.isRawShaderMaterial===!0,glslVersion:i.glslVersion,precision:C,batching:N,batchingColor:N&&m._colorsTexture!==null,instancing:M,instancingColor:M&&m.instanceColor!==null,instancingMorph:M&&m.morphTexture!==null,outputColorSpace:j===null?e.outputColorSpace:j.isXRRenderTarget===!0?j.texture.colorSpace:eo.workingColorSpace,alphaToCoverage:!!i.alphaToCoverage,map:te,matcap:P,envMap:ne,envMapMode:ne&&x.mapping,envMapPMREM:re,envMapMaxLod:re?lt.length-1:null,envMapSize:re?lt[0].width:null,aoMap:ie,lightMap:ae,bumpMap:oe,normalMap:se,displacementMap:F,emissiveMap:ce,normalMapObjectSpace:se&&i.normalMapType===1,normalMapTangentSpace:se&&i.normalMapType===0,packedNormalMap:se&&i.normalMapType===0&&((g=i.normalMap.format)===1030||g===37490||g===36285),metalnessMap:le,roughnessMap:ue,anisotropy:de,anisotropyMap:ye,clearcoat:fe,clearcoatMap:be,clearcoatNormalMap:xe,clearcoatRoughnessMap:Se,diffuseRoughness:pe,diffuseRoughnessMap:I,dispersion:me,retroreflection:he,iridescence:ge,iridescenceMap:Ce,iridescenceThicknessMap:we,sheen:_e,sheenColorMap:Te,sheenRoughnessMap:L,specularMap:Ee,specularColorMap:R,specularIntensityMap:et,transmission:ve,transmissionMap:tt,thicknessMap:nt,gradientMap:rt,opaque:i.transparent===!1&&i.blending===1&&i.alphaToCoverage===!1,alphaMap:it,alphaTest:at,alphaHash:ot,combine:i.combine,mapUv:te&&p(i.map.channel),aoMapUv:ie&&p(i.aoMap.channel),lightMapUv:ae&&p(i.lightMap.channel),bumpMapUv:oe&&p(i.bumpMap.channel),normalMapUv:se&&p(i.normalMap.channel),displacementMapUv:F&&p(i.displacementMap.channel),emissiveMapUv:ce&&p(i.emissiveMap.channel),metalnessMapUv:le&&p(i.metalnessMap.channel),roughnessMapUv:ue&&p(i.roughnessMap.channel),anisotropyMapUv:ye&&p(i.anisotropyMap.channel),clearcoatMapUv:be&&p(i.clearcoatMap.channel),clearcoatNormalMapUv:xe&&p(i.clearcoatNormalMap.channel),clearcoatRoughnessMapUv:Se&&p(i.clearcoatRoughnessMap.channel),diffuseRoughnessMapUv:I&&p(i.diffuseRoughnessMap.channel),iridescenceMapUv:Ce&&p(i.iridescenceMap.channel),iridescenceThicknessMapUv:we&&p(i.iridescenceThicknessMap.channel),sheenColorMapUv:Te&&p(i.sheenColorMap.channel),sheenRoughnessMapUv:L&&p(i.sheenRoughnessMap.channel),specularMapUv:Ee&&p(i.specularMap.channel),specularColorMapUv:R&&p(i.specularColorMap.channel),specularIntensityMapUv:et&&p(i.specularIntensityMap.channel),transmissionMapUv:tt&&p(i.transmissionMap.channel),thicknessMapUv:nt&&p(i.thicknessMap.channel),alphaMapUv:it&&p(i.alphaMap.channel),vertexTangents:!!v.attributes.tangent&&(se||de),vertexNormals:!!v.attributes.normal,vertexColors:i.vertexColors,vertexAlphas:i.vertexColors===!0&&!!v.attributes.color&&v.attributes.color.itemSize===4,pointsUvs:m.isPoints===!0&&!!v.attributes.uv&&(te||it),fog:!!_,useFog:i.fog===!0,fogExp2:!!_&&_.isFogExp2,flatShading:i.wireframe===!1&&(i.flatShading===!0||v.attributes.normal===void 0&&se===!1&&(i.isMeshLambertMaterial||i.isMeshPhongMaterial||i.isMeshStandardMaterial||i.isMeshPhysicalMaterial)),sizeAttenuation:i.sizeAttenuation===!0,logarithmicDepthBuffer:d,reversedDepthBuffer:ee,skinning:m.isSkinnedMesh===!0,hasPositionAttribute:v.attributes.position!==void 0,morphTargets:v.morphAttributes.position!==void 0,morphNormals:v.morphAttributes.normal!==void 0,morphColors:v.morphAttributes.color!==void 0,morphTargetsCount:T,morphTextureStride:E,numSunLights:o.sun.length,numDirLights:o.directional.length,numPointLights:o.point.length,numSpotLights:o.spot.length,numSpotLightMaps:o.spotLightMap.length,numRectAreaLights:o.rectArea.length,numHemiLights:o.hemi.length,numSunLightShadows:o.sunShadowMap.length,numDirLightShadows:o.directionalShadowMap.length,numPointLightShadows:o.pointShadowMap.length,numSpotLightShadows:o.spotShadowMap.length,numSpotLightShadowsWithMaps:o.numSpotLightShadowsWithMaps,numLightProbeGrids:h.filter(e=>e.texture!==null).length,numClippingPlanes:a.numPlanes,numClipIntersection:a.numIntersection,dithering:i.dithering,shadowMapEnabled:e.shadowMap.enabled&&l.length>0,shadowMapType:e.shadowMap.type,toneMapping:ct,decodeVideoTexture:te&&i.map.isVideoTexture===!0&&eo.getTransfer(i.map.colorSpace)===`srgb`,decodeVideoTextureEmissive:ce&&i.emissiveMap.isVideoTexture===!0&&eo.getTransfer(i.emissiveMap.colorSpace)===`srgb`,premultipliedAlpha:i.premultipliedAlpha,doubleSided:i.side===2,flipSided:i.side===1,useDepthPacking:i.depthPacking>=0,depthPacking:i.depthPacking||0,index0AttributeName:i.index0AttributeName,extensionClipCullDistance:st&&i.extensions.clipCullDistance===!0&&n.has(`WEBGL_clip_cull_distance`),extensionMultiDraw:(st&&i.extensions.multiDraw===!0||N)&&n.has(`WEBGL_multi_draw`),rendererExtensionParallelShaderCompile:n.has(`KHR_parallel_shader_compile`),customProgramCacheKey:i.customProgramCacheKey()};return ut.vertexUv1s=c.has(1),ut.vertexUv2s=c.has(2),ut.vertexUv3s=c.has(3),c.clear(),ut},getProgramCacheKey:function(e){let t=[];if(e.shaderID?t.push(e.shaderID):(t.push(e.customVertexShaderID),t.push(e.customFragmentShaderID)),e.defines!==void 0)for(let n in e.defines)t.push(n),t.push(e.defines[n]);return e.isRawShaderMaterial===!1&&(m(t,e),h(t,e)),t.push(e.customProgramCacheKey),t.join()},getUniforms:function(e){let t=f[e.type],n;if(t){let e=i0[t];n=ug.clone(e.uniforms)}else n=e.uniforms;return n},acquireProgram:function(t,n){let r=u.get(n);return r===void 0?(r=new p4(e,n,t,i),l.push(r),u.set(n,r)):++r.usedTimes,r},releaseProgram:function(e){if(--e.usedTimes===0){let t=l.indexOf(e);l[t]=l[l.length-1],l.pop(),u.delete(e.cacheKey),e.destroy()}},releaseShaderCache:function(e){s.remove(e)},programs:l,dispose:function(){s.dispose()}}}function v4(){let e=new WeakMap;return{has:function(t){return e.has(t)},get:function(t){let n=e.get(t);return n===void 0&&(n={},e.set(t,n)),n},remove:function(t){e.delete(t)},update:function(t,n,r){e.get(t)[n]=r},dispose:function(){e=new WeakMap}}}function y4(e,t){return e.groupOrder===t.groupOrder?e.renderOrder===t.renderOrder?e.material.id===t.material.id?e.materialVariant===t.materialVariant?e.z===t.z?e.id-t.id:e.z-t.z:e.materialVariant-t.materialVariant:e.material.id-t.material.id:e.renderOrder-t.renderOrder:e.groupOrder-t.groupOrder}function b4(e,t){return e.groupOrder===t.groupOrder?e.renderOrder===t.renderOrder?e.z===t.z?e.id-t.id:t.z-e.z:e.renderOrder-t.renderOrder:e.groupOrder-t.groupOrder}function x4(){let e=[],t=0,n=[],r=[],i=[];function a(e){let t=0;return e.isInstancedMesh&&(t+=2),e.isSkinnedMesh&&(t+=1),t}function o(n,r,i,o,s,c){let l=e[t];return l===void 0?(l={id:n.id,object:n,geometry:r,material:i,materialVariant:a(n),groupOrder:o,renderOrder:n.renderOrder,z:s,group:c},e[t]=l):(l.id=n.id,l.object=n,l.geometry=r,l.material=i,l.materialVariant=a(n),l.groupOrder=o,l.renderOrder=n.renderOrder,l.z=s,l.group=c),t++,l}return{opaque:n,transmissive:r,transparent:i,init:function(){t=0,n.length=0,r.length=0,i.length=0},push:function(e,t,a,s,c,l,u){u.reversedDepth===!0&&(c=-c);let d=o(e,t,a,s,c,l);a.transmission>0?r.push(d):a.transparent===!0?i.push(d):n.push(d)},unshift:function(e,t,a,s,c,l){let u=o(e,t,a,s,c,l);a.transmission>0?r.unshift(u):a.transparent===!0?i.unshift(u):n.unshift(u)},finish:function(){for(let n=t,r=e.length;n<r;n++){let t=e[n];if(t.id===null)break;t.id=null,t.object=null,t.geometry=null,t.material=null,t.group=null}},sort:function(e,t){n.length>1&&n.sort(e||y4),r.length>1&&r.sort(t||b4),i.length>1&&i.sort(t||b4)}}}function S4(){let e=new WeakMap;return{get:function(t,n){let r=e.get(t),i;return r===void 0?(i=new x4,e.set(t,[i])):n>=r.length?(i=new x4,r.push(i)):i=r[n],i},dispose:function(){e=new WeakMap}}}function C4(){let e={};return{get:function(t){if(e[t.id]!==void 0)return e[t.id];let n;switch(t.type){case`SunLight`:case`DirectionalLight`:n={direction:new H,color:new G};break;case`SpotLight`:n={position:new H,direction:new H,color:new G,distance:0,coneCos:0,penumbraCos:0,decay:0};break;case`PointLight`:n={position:new H,color:new G,distance:0,decay:0};break;case`HemisphereLight`:n={direction:new H,skyColor:new G,groundColor:new G};break;case`RectAreaLight`:n={color:new G,position:new H,halfWidth:new H,halfHeight:new H}}return e[t.id]=n,n}}}function w4(){let e={};return{get:function(t){if(e[t.id]!==void 0)return e[t.id];let n;switch(t.type){case`SunLight`:case`DirectionalLight`:case`SpotLight`:n={shadowIntensity:1,shadowBias:0,shadowNormalBias:0,shadowRadius:1,shadowMapSize:new V};break;case`PointLight`:n={shadowIntensity:1,shadowBias:0,shadowNormalBias:0,shadowRadius:1,shadowMapSize:new V,shadowCameraNear:1,shadowCameraFar:1e3}}return e[t.id]=n,n}}}var T4=0;function E4(e,t){return(t.castShadow?2:0)-(e.castShadow?2:0)+ +!!t.map-!!e.map}function e3(e){let t=new C4,n=w4(),r={version:0,hash:{sunLength:-1,directionalLength:-1,pointLength:-1,spotLength:-1,rectAreaLength:-1,hemiLength:-1,numSunShadows:-1,numDirectionalShadows:-1,numPointShadows:-1,numSpotShadows:-1,numSpotMaps:-1},ambient:[0,0,0],sun:[],sunShadow:[],sunShadowMap:[],sunShadowMatrix:[],sunShadowCascade:[],directional:[],directionalShadow:[],directionalShadowMap:[],directionalShadowMatrix:[],spot:[],spotLightMap:[],spotShadow:[],spotShadowMap:[],spotLightMatrix:[],rectArea:[],rectAreaLTC1:null,rectAreaLTC2:null,point:[],pointShadow:[],pointShadowMap:[],pointShadowMatrix:[],hemi:[],numSpotLightShadowsWithMaps:0},i=new H,a=new W,o=new W;return{setup:function(i){let a=0,o=0,s=0,c=0,l=0,u=0,d=0,f=0,p=0,m=0,h=0,g=0,_=0,v=0,y=0,b=0;i.sort(E4);for(let e=0,x=i.length;e<x;e++){let x=i[e],S=x.color,C=x.intensity,w=x.distance,T=null;if(x.shadow&&x.shadow.map&&(T=x.shadow.map.texture.format===1030?x.shadow.map.texture:x.shadow.map.depthTexture||x.shadow.map.texture),x.isAmbientLight)a+=S.r*C,o+=S.g*C,s+=S.b*C;else if(x.isSunLight){let e=t.get(x);if(e.color.copy(x.color).multiplyScalar(x.intensity),x.castShadow){let e=x.shadow,t=n.get(x);t.shadowIntensity=e.intensity,t.shadowBias=e.bias,t.shadowNormalBias=e.normalBias,t.shadowRadius=e.radius,t.shadowMapSize.copy(e.mapSize).multiply(e.getFrameExtents()),r.sunShadow[l]=t,r.sunShadowMap[l]=T;let i=e.getViewportCount();for(let t=0;t<i;t++)r.sunShadowMatrix[u+t]=e.getMatrix(t),r.sunShadowCascade[u+t]=e._cascadeData[t];u+=i,l++}r.sun[c]=e,c++}else if(x.isDirectionalLight){let e=t.get(x);if(e.color.copy(x.color).multiplyScalar(x.intensity),x.castShadow){let e=x.shadow,t=n.get(x);t.shadowIntensity=e.intensity,t.shadowBias=e.bias,t.shadowNormalBias=e.normalBias,t.shadowRadius=e.radius,t.shadowMapSize=e.mapSize,r.directionalShadow[d]=t,r.directionalShadowMap[d]=T,r.directionalShadowMatrix[d]=x.shadow.matrix,g++}r.directional[d]=e,d++}else if(x.isSpotLight){let e=t.get(x);e.position.setFromMatrixPosition(x.matrixWorld),e.color.copy(S).multiplyScalar(C),e.distance=w,e.coneCos=Math.cos(x.angle),e.penumbraCos=Math.cos(x.angle*(1-x.penumbra)),e.decay=x.decay,r.spot[p]=e;let i=x.shadow;if(x.map&&(r.spotLightMap[y]=x.map,y++,i.updateMatrices(x),x.castShadow&&b++),r.spotLightMatrix[p]=i.matrix,x.castShadow){let e=n.get(x);e.shadowIntensity=i.intensity,e.shadowBias=i.bias,e.shadowNormalBias=i.normalBias,e.shadowRadius=i.radius,e.shadowMapSize=i.mapSize,r.spotShadow[p]=e,r.spotShadowMap[p]=T,v++}p++}else if(x.isRectAreaLight){let e=t.get(x);e.color.copy(S).multiplyScalar(C),e.halfWidth.set(x.width*.5,0,0),e.halfHeight.set(0,x.height*.5,0),r.rectArea[m]=e,m++}else if(x.isPointLight){let e=t.get(x);if(e.color.copy(x.color).multiplyScalar(x.intensity),e.distance=x.distance,e.decay=x.decay,x.castShadow){let e=x.shadow,t=n.get(x);t.shadowIntensity=e.intensity,t.shadowBias=e.bias,t.shadowNormalBias=e.normalBias,t.shadowRadius=e.radius,t.shadowMapSize=e.mapSize,t.shadowCameraNear=e.camera.near,t.shadowCameraFar=e.camera.far,r.pointShadow[f]=t,r.pointShadowMap[f]=T,r.pointShadowMatrix[f]=x.shadow.matrix,_++}r.point[f]=e,f++}else if(x.isHemisphereLight){let e=t.get(x);e.skyColor.copy(x.color).multiplyScalar(C),e.groundColor.copy(x.groundColor).multiplyScalar(C),r.hemi[h]=e,h++}}m>0&&(e.has(`OES_texture_float_linear`)===!0?(r.rectAreaLTC1=J.LTC_FLOAT_1,r.rectAreaLTC2=J.LTC_FLOAT_2):(r.rectAreaLTC1=J.LTC_HALF_1,r.rectAreaLTC2=J.LTC_HALF_2)),r.ambient[0]=a,r.ambient[1]=o,r.ambient[2]=s;let x=r.hash;(x.sunLength!==c||x.directionalLength!==d||x.pointLength!==f||x.spotLength!==p||x.rectAreaLength!==m||x.hemiLength!==h||x.numSunShadows!==l||x.numDirectionalShadows!==g||x.numPointShadows!==_||x.numSpotShadows!==v||x.numSpotMaps!==y)&&(r.sun.length=c,r.directional.length=d,r.spot.length=p,r.rectArea.length=m,r.point.length=f,r.hemi.length=h,r.sunShadow.length=l,r.sunShadowMap.length=l,r.sunShadowMatrix.length=u,r.sunShadowCascade.length=u,r.directionalShadow.length=g,r.directionalShadowMap.length=g,r.directionalShadowMatrix.length=g,r.pointShadow.length=_,r.pointShadowMap.length=_,r.pointShadowMatrix.length=_,r.spotShadow.length=v,r.spotShadowMap.length=v,r.spotLightMatrix.length=v+y-b,r.spotLightMap.length=y,r.numSpotLightShadowsWithMaps=b,x.sunLength=c,x.directionalLength=d,x.pointLength=f,x.spotLength=p,x.rectAreaLength=m,x.hemiLength=h,x.numSunShadows=l,x.numDirectionalShadows=g,x.numPointShadows=_,x.numSpotShadows=v,x.numSpotMaps=y,r.version=T4++)},setupView:function(e,t){let n=0,s=0,c=0,l=0,u=0,d=0,f=t.matrixWorldInverse;for(let t=0,p=e.length;t<p;t++){let p=e[t];if(p.isSunLight){let e=r.sun[n];e.direction.setFromMatrixPosition(p.matrixWorld),e.direction.transformDirection(f),n++}else if(p.isDirectionalLight){let e=r.directional[s];e.direction.setFromMatrixPosition(p.matrixWorld),i.setFromMatrixPosition(p.target.matrixWorld),e.direction.sub(i),e.direction.transformDirection(f),s++}else if(p.isSpotLight){let e=r.spot[l];e.position.setFromMatrixPosition(p.matrixWorld),e.position.applyMatrix4(f),e.direction.setFromMatrixPosition(p.matrixWorld),i.setFromMatrixPosition(p.target.matrixWorld),e.direction.sub(i),e.direction.transformDirection(f),l++}else if(p.isRectAreaLight){let e=r.rectArea[u];e.position.setFromMatrixPosition(p.matrixWorld),e.position.applyMatrix4(f),o.identity(),a.copy(p.matrixWorld),a.premultiply(f),o.extractRotation(a),e.halfWidth.set(p.width*.5,0,0),e.halfHeight.set(0,p.height*.5,0),e.halfWidth.applyMatrix4(o),e.halfHeight.applyMatrix4(o),u++}else if(p.isPointLight){let e=r.point[c];e.position.setFromMatrixPosition(p.matrixWorld),e.position.applyMatrix4(f),c++}else if(p.isHemisphereLight){let e=r.hemi[d];e.direction.setFromMatrixPosition(p.matrixWorld),e.direction.transformDirection(f),d++}}},state:r}}function t3(e){let t=new e3(e),n=[],r=[],i=[],a={lightsArray:n,shadowsArray:r,lightProbeGridArray:i,camera:null,lights:t,transmissionRenderTarget:{},textureUnits:0};return{init:function(e){a.camera=e,n.length=0,r.length=0,i.length=0},state:a,setupLights:function(){t.setup(n),i.sort((e,t)=>e.priority-t.priority||e.id-t.id)},setupLightsView:function(e){t.setupView(n,e)},pushLight:function(e){e.isLightProbeGrid?i.push(e):n.push(e)},pushShadow:function(e){r.push(e)}}}function n3(e){let t=new WeakMap;return{get:function(n,r=0){let i=t.get(n),a;return i===void 0?(a=new t3(e),t.set(n,[a])):r>=i.length?(a=new t3(e),i.push(a)):a=i[r],a},dispose:function(){t=new WeakMap}}}var r3=`void main() {
	gl_Position = vec4( position, 1.0 );
}`,i3=`uniform sampler2D shadow_pass;
uniform vec2 resolution;
uniform float radius;
void main() {
	const float samples = float( VSM_SAMPLES );
	float mean = 0.0;
	float squared_mean = 0.0;
	float uvStride = samples <= 1.0 ? 0.0 : 2.0 / ( samples - 1.0 );
	float uvStart = samples <= 1.0 ? 0.0 : - 1.0;
	for ( float i = 0.0; i < samples; i ++ ) {
		float uvOffset = uvStart + i * uvStride;
		#ifdef HORIZONTAL_PASS
			vec2 distribution = textureLod( shadow_pass, ( gl_FragCoord.xy + vec2( uvOffset, 0.0 ) * radius ) / resolution, 0.0 ).rg;
			mean += distribution.x;
			squared_mean += distribution.y * distribution.y + distribution.x * distribution.x;
		#else
			float depth = textureLod( shadow_pass, ( gl_FragCoord.xy + vec2( 0.0, uvOffset ) * radius ) / resolution, 0.0 ).r;
			mean += depth;
			squared_mean += depth * depth;
		#endif
	}
	mean = mean / samples;
	squared_mean = squared_mean / samples;
	float std_dev = sqrt( max( 0.0, squared_mean - mean * mean ) );
	gl_FragColor = vec4( mean, std_dev, 0.0, 1.0 );
}`,a3=[new H(1,0,0),new H(-1,0,0),new H(0,1,0),new H(0,-1,0),new H(0,0,1),new H(0,0,-1)],o3=[new H(0,-1,0),new H(0,-1,0),new H(0,0,1),new H(0,0,-1),new H(0,-1,0),new H(0,-1,0)],s3=new W,c3=new H,l3=new H;function u3(e,t,n){let r=new Tf,i=new V,a=new V,o=new fo,s=new _g,c=new vg,l={},u=n.maxTextureSize,d={0:1,1:0,2:2},f=new pg({defines:{VSM_SAMPLES:8},uniforms:{shadow_pass:{value:null},resolution:{value:new V},radius:{value:4}},vertexShader:r3,fragmentShader:i3}),p=f.clone();p.defines.HORIZONTAL_PASS=1;let m=new Tl;m.setAttribute(`position`,new cl(new Float32Array([-1,-1,.5,3,-1,.5,-1,3,.5]),3));let h=new xd(m,f),g=this;this.enabled=!1,this.autoUpdate=!0,this.needsUpdate=!1,this.type=1;let _=this.type;this.render=function(t,n,s){if(g.enabled===!1||g.autoUpdate===!1&&g.needsUpdate===!1||t.length===0)return;this.type===2&&(z(`WebGLShadowMap: PCFSoftShadowMap has been removed. Using PCFShadowMap instead.`),this.type=1);let c=e.getRenderTarget(),l=e.getActiveCubeFace(),d=e.getActiveMipmapLevel(),f=e.state;f.setBlending(0),f.buffers.depth.getReversed()===!0?f.buffers.color.setClear(0,0,0,0):f.buffers.color.setClear(1,1,1,1),f.buffers.depth.setTest(!0),f.setScissorTest(!1);let p=_!==this.type;p&&n.traverse(function(e){e.material&&(Array.isArray(e.material)?e.material.forEach(e=>e.needsUpdate=!0):e.material.needsUpdate=!0)});for(let c=0,l=t.length;c<l;c++){let l=t[c],d=l.shadow;if(d===void 0){z(`WebGLShadowMap:`,l,`has no shadow.`);continue}if(d.autoUpdate===!1&&d.needsUpdate===!1)continue;i.copy(d.mapSize);let m=d.getFrameExtents();i.multiply(m),a.copy(d.mapSize),(i.x>u||i.y>u)&&(i.x>u&&(a.x=Math.floor(u/m.x),i.x=a.x*m.x,d.mapSize.x=a.x),i.y>u&&(a.y=Math.floor(u/m.y),i.y=a.y*m.y,d.mapSize.y=a.y));let h=e.state.buffers.depth.getReversed();if(d.camera._reversedDepth=h,d.map===null||p===!0){if(d.map!==null&&(d.map.depthTexture!==null&&(d.map.depthTexture.dispose(),d.map.depthTexture=null),d.map.dispose()),this.type===3){if(l.isPointLight){z(`WebGLShadowMap: VSM shadow maps are not supported for PointLights. Use PCF or BasicShadowMap instead.`);continue}d.map=new mo(i.x,i.y,{format:wn,type:dn,minFilter:en,magFilter:en,generateMipmaps:!1}),d.map.texture.name=l.name+`.shadowMap`,d.map.depthTexture=new up(i.x,i.y,un),d.map.depthTexture.name=l.name+`.shadowMapDepth`,d.map.depthTexture.format=bn,d.map.depthTexture.compareFunction=null,d.map.depthTexture.minFilter=wt,d.map.depthTexture.magFilter=wt}else l.isPointLight?(d.map=new b1(i.x),d.map.depthTexture=new dp(i.x,ln)):(d.map=new mo(i.x,i.y),d.map.depthTexture=new up(i.x,i.y,ln)),d.map.depthTexture.name=l.name+`.shadowMap`,d.map.depthTexture.format=bn,this.type===1?(d.map.depthTexture.compareFunction=h?518:515,d.map.depthTexture.minFilter=en,d.map.depthTexture.magFilter=en):(d.map.depthTexture.compareFunction=null,d.map.depthTexture.minFilter=wt,d.map.depthTexture.magFilter=wt);d.camera.updateProjectionMatrix()}d.map.isWebGLCubeRenderTarget!==!0&&(d.map.width!==i.x||d.map.height!==i.y)&&d.map.setSize(i.x,i.y);let g=d.map.isWebGLCubeRenderTarget?6:d.getViewportCount();l.isPointLight!==!0&&d.updateMatrices(l,s);let _=d.camera.layers.mask&0xfffffffe?d.camera.layers:s.layers;for(let t=0;t<g;t++){let i=d.getCamera(t);if(l.isPointLight){let e=d.camera,n=d.matrix,r=l.distance||e.far;r!==e.far&&(e.far=r,e.updateProjectionMatrix()),c3.setFromMatrixPosition(l.matrixWorld),e.position.copy(c3),l3.copy(e.position),l3.add(a3[t]),e.up.copy(o3[t]),e.lookAt(l3),e.updateMatrixWorld(),n.makeTranslation(-c3.x,-c3.y,-c3.z),s3.multiplyMatrices(e.projectionMatrix,e.matrixWorldInverse),d._frustum.setFromProjectionMatrix(s3,e.coordinateSystem,e.reversedDepth)}if(d.map.isWebGLCubeRenderTarget)e.setRenderTarget(d.map,t),e.clear();else{t===0&&(e.setRenderTarget(d.map),e.clear());let n=d.getViewport(t);o.set(a.x*n.x,a.y*n.y,a.x*n.z,a.y*n.w),f.viewport(o)}r=d.getFrustum(t),b(n,s,i,l,_,this.type)}d.isPointLightShadow!==!0&&this.type===3&&v(d,s),d.needsUpdate=!1}_=this.type,g.needsUpdate=!1,e.setRenderTarget(c,l,d)};function v(n,r){let a=t.update(h);f.defines.VSM_SAMPLES!==n.blurSamples&&(f.defines.VSM_SAMPLES=n.blurSamples,p.defines.VSM_SAMPLES=n.blurSamples,f.needsUpdate=!0,p.needsUpdate=!0),n.mapPass===null?n.mapPass=new mo(i.x,i.y,{format:wn,type:dn}):(n.mapPass.width!==n.map.width||n.mapPass.height!==n.map.height)&&n.mapPass.setSize(n.map.width,n.map.height),f.uniforms.shadow_pass.value=n.map.depthTexture,f.uniforms.resolution.value.set(n.map.width,n.map.height),f.uniforms.radius.value=n.radius,e.setRenderTarget(n.mapPass),e.clear(),e.renderBufferDirect(r,null,a,f,h,null),p.uniforms.shadow_pass.value=n.mapPass.texture,p.uniforms.resolution.value.set(n.map.width,n.map.height),p.uniforms.radius.value=n.radius,e.setRenderTarget(n.map),e.clear(),e.renderBufferDirect(r,null,a,p,h,null)}function y(t,n,r,i){let a=null,o=r.isPointLight===!0?t.customDistanceMaterial:t.customDepthMaterial;if(o!==void 0)a=o;else if(a=r.isPointLight===!0?c:s,e.localClippingEnabled&&n.clipShadows===!0&&Array.isArray(n.clippingPlanes)&&n.clippingPlanes.length!==0||n.displacementMap&&n.displacementScale!==0||n.alphaMap&&n.alphaTest>0||n.map&&n.alphaTest>0||n.alphaToCoverage===!0){let e=a.uuid,t=n.uuid,r=l[e];r===void 0&&(r={},l[e]=r);let i=r[t];i===void 0&&(i=a.clone(),r[t]=i,n.addEventListener(`dispose`,x)),a=i}if(a.visible=n.visible,a.wireframe=n.wireframe,i===3?a.side=n.shadowSide===null?n.side:n.shadowSide:a.side=n.shadowSide===null?d[n.side]:n.shadowSide,a.alphaMap=n.alphaMap,a.alphaTest=n.alphaToCoverage===!0?.5:n.alphaTest,a.map=n.map,a.clipShadows=n.clipShadows,a.clippingPlanes=n.clippingPlanes,a.clipIntersection=n.clipIntersection,a.displacementMap=n.displacementMap,a.displacementScale=n.displacementScale,a.displacementBias=n.displacementBias,a.wireframeLinewidth=n.wireframeLinewidth,a.linewidth=n.linewidth,r.isPointLight===!0&&a.isMeshDistanceMaterial===!0){let t=e.properties.get(a);t.light=r}return a}function b(n,i,a,o,s,c){if(n.visible===!1)return;if(n.layers.test(s)&&(n.isMesh||n.isLine||n.isPoints)&&(n.castShadow||n.receiveShadow&&c===3)&&(!n.frustumCulled||n.intersectsFrustum(r))){n.modelViewMatrix.multiplyMatrices(a.matrixWorldInverse,n.matrixWorld);let r=t.update(n),s=n.material;if(Array.isArray(s)){let t=r.groups;for(let l=0,u=t.length;l<u;l++){let u=t[l],d=s[u.materialIndex];if(d&&d.visible){let t=y(n,d,o,c);n.onBeforeShadow(e,n,i,a,r,t,u),e.renderBufferDirect(a,null,r,t,n,u),n.onAfterShadow(e,n,i,a,r,t,u)}}}else if(s.visible){let t=y(n,s,o,c);n.onBeforeShadow(e,n,i,a,r,t,null),e.renderBufferDirect(a,null,r,t,n,null),n.onAfterShadow(e,n,i,a,r,t,null)}}let l=n.children;for(let e=0,t=l.length;e<t;e++)b(l[e],i,a,o,s,c)}function x(e){e.target.removeEventListener(`dispose`,x);for(let t in l){let n=l[t],r=e.target.uuid;r in n&&(n[r].dispose(),delete n[r])}}}function d3(e,t){let n=new function(){let t=!1,n=new fo,r=null,i=new fo(0,0,0,0);return{setMask:function(n){r!==n&&!t&&(e.colorMask(n,n,n,n),r=n)},setLocked:function(e){t=e},setClear:function(t,r,a,o,s){s===!0&&(t*=o,r*=o,a*=o),n.set(t,r,a,o),i.equals(n)===!1&&(e.clearColor(t,r,a,o),i.copy(n))},reset:function(){t=!1,r=null,i.set(-1,0,0,0)}}},r=new function(){let n=!1,r=!1,i=null,a=null,o=null;return{setReversed:function(e){if(r!==e){let n=t.get(`EXT_clip_control`);e?n.clipControlEXT(n.LOWER_LEFT_EXT,n.ZERO_TO_ONE_EXT):n.clipControlEXT(n.LOWER_LEFT_EXT,n.NEGATIVE_ONE_TO_ONE_EXT),r=e;let i=o;o=null,this.setClear(i)}},getReversed:function(){return r},setTest:function(t){t?oe(e.DEPTH_TEST):se(e.DEPTH_TEST)},setMask:function(t){i!==t&&!n&&(e.depthMask(t),i=t)},setFunc:function(t){if(r&&(t=ca[t]),a!==t){switch(t){case 0:e.depthFunc(e.NEVER);break;case 1:e.depthFunc(e.ALWAYS);break;case 2:e.depthFunc(e.LESS);break;case 3:e.depthFunc(e.LEQUAL);break;case 4:e.depthFunc(e.EQUAL);break;case 5:e.depthFunc(e.GEQUAL);break;case 6:e.depthFunc(e.GREATER);break;case 7:e.depthFunc(e.NOTEQUAL);break;default:e.depthFunc(e.LEQUAL)}a=t}},setLocked:function(e){n=e},setClear:function(t){o!==t&&(o=t,r&&(t=1-t),e.clearDepth(t))},reset:function(){n=!1,i=null,a=null,o=null,r=!1}}},i=new function(){let t=!1,n=null,r=null,i=null,a=null,o=null,s=null,c=null,l=null;return{setTest:function(n){t||(n?oe(e.STENCIL_TEST):se(e.STENCIL_TEST))},setMask:function(r){n!==r&&!t&&(e.stencilMask(r),n=r)},setFunc:function(t,n,o){(r!==t||i!==n||a!==o)&&(e.stencilFunc(t,n,o),r=t,i=n,a=o)},setOp:function(t,n,r){(o!==t||s!==n||c!==r)&&(e.stencilOp(t,n,r),o=t,s=n,c=r)},setLocked:function(e){t=e},setClear:function(t){l!==t&&(e.clearStencil(t),l=t)},reset:function(){t=!1,n=null,r=null,i=null,a=null,o=null,s=null,c=null,l=null}}},a={},o=new WeakMap,s={},c={},l={},u=new WeakMap,d=[],f=null,p=!1,m=null,h=null,g=null,_=null,v=null,y=null,b=null,x=new G(0,0,0),S=0,C=!1,w=null,T=null,E=null,D=null,O=null,k=e.getParameter(e.MAX_COMBINED_TEXTURE_IMAGE_UNITS),A=!1,j=0,ee=e.getParameter(e.VERSION);ee.indexOf(`WebGL`)===-1?ee.indexOf(`OpenGL ES`)!==-1&&(j=parseFloat(/^OpenGL ES (\d)/.exec(ee)[1]),A=j>=2):(j=parseFloat(/^WebGL (\d)/.exec(ee)[1]),A=j>=1);let M=null,N={},te=e.getParameter(e.SCISSOR_BOX),P=e.getParameter(e.VIEWPORT),ne=new fo().fromArray(te),re=new fo().fromArray(P);function ie(t,n,r,i){let a=new Uint8Array(4),o=e.createTexture();e.bindTexture(t,o),e.texParameteri(t,e.TEXTURE_MIN_FILTER,e.NEAREST),e.texParameteri(t,e.TEXTURE_MAG_FILTER,e.NEAREST);for(let o=0;o<r;o++)t===e.TEXTURE_3D||t===e.TEXTURE_2D_ARRAY?e.texImage3D(n,0,e.RGBA,1,1,i,0,e.RGBA,e.UNSIGNED_BYTE,a):e.texImage2D(n+o,0,e.RGBA,1,1,0,e.RGBA,e.UNSIGNED_BYTE,a);return o}let ae={};ae[e.TEXTURE_2D]=ie(e.TEXTURE_2D,e.TEXTURE_2D,1),ae[e.TEXTURE_CUBE_MAP]=ie(e.TEXTURE_CUBE_MAP,e.TEXTURE_CUBE_MAP_POSITIVE_X,6),ae[e.TEXTURE_2D_ARRAY]=ie(e.TEXTURE_2D_ARRAY,e.TEXTURE_2D_ARRAY,1,1),ae[e.TEXTURE_3D]=ie(e.TEXTURE_3D,e.TEXTURE_3D,1,1),n.setClear(0,0,0,1),r.setClear(1),i.setClear(0),oe(e.DEPTH_TEST),r.setFunc(3),ue(!1),de(1),oe(e.CULL_FACE),le(0);function oe(t){s[t]!==!0&&(e.enable(t),s[t]=!0)}function se(t){s[t]!==!1&&(e.disable(t),s[t]=!1)}let F={100:e.FUNC_ADD,101:e.FUNC_SUBTRACT,102:e.FUNC_REVERSE_SUBTRACT};F[103]=e.MIN,F[104]=e.MAX;let ce={200:e.ZERO,201:e.ONE,202:e.SRC_COLOR,204:e.SRC_ALPHA,210:e.SRC_ALPHA_SATURATE,208:e.DST_COLOR,206:e.DST_ALPHA,203:e.ONE_MINUS_SRC_COLOR,205:e.ONE_MINUS_SRC_ALPHA,209:e.ONE_MINUS_DST_COLOR,207:e.ONE_MINUS_DST_ALPHA,211:e.CONSTANT_COLOR,212:e.ONE_MINUS_CONSTANT_COLOR,213:e.CONSTANT_ALPHA,214:e.ONE_MINUS_CONSTANT_ALPHA};function le(t,n,r,i,a,o,s,c,l,u){if(t===0)p===!0&&(se(e.BLEND),p=!1);else if(p===!1&&(oe(e.BLEND),p=!0),t!==5){if(t!==m||u!==C){if((h!==100||v!==100)&&(e.blendEquation(e.FUNC_ADD),h=100,v=100),u)switch(t){case 1:e.blendFuncSeparate(e.ONE,e.ONE_MINUS_SRC_ALPHA,e.ONE,e.ONE_MINUS_SRC_ALPHA);break;case 2:e.blendFunc(e.ONE,e.ONE);break;case 3:e.blendFuncSeparate(e.ZERO,e.ONE_MINUS_SRC_COLOR,e.ZERO,e.ONE);break;case 4:e.blendFuncSeparate(e.DST_COLOR,e.ONE_MINUS_SRC_ALPHA,e.ZERO,e.ONE);break;default:B(`WebGLState: Invalid blending: `,t)}else switch(t){case 1:e.blendFuncSeparate(e.SRC_ALPHA,e.ONE_MINUS_SRC_ALPHA,e.ONE,e.ONE_MINUS_SRC_ALPHA);break;case 2:e.blendFuncSeparate(e.SRC_ALPHA,e.ONE,e.ONE,e.ONE);break;case 3:B(`WebGLState: SubtractiveBlending requires material.premultipliedAlpha = true`);break;case 4:B(`WebGLState: MultiplyBlending requires material.premultipliedAlpha = true`);break;default:B(`WebGLState: Invalid blending: `,t)}g=null,_=null,y=null,b=null,x.set(0,0,0),S=0,m=t,C=u}}else a||=n,o||=r,s||=i,(n!==h||a!==v)&&(e.blendEquationSeparate(F[n],F[a]),h=n,v=a),(r!==g||i!==_||o!==y||s!==b)&&(e.blendFuncSeparate(ce[r],ce[i],ce[o],ce[s]),g=r,_=i,y=o,b=s),(c.equals(x)===!1||l!==S)&&(e.blendColor(c.r,c.g,c.b,l),x.copy(c),S=l),m=t,C=!1}function ue(t){w!==t&&(t?e.frontFace(e.CW):e.frontFace(e.CCW),w=t)}function de(t){t===0?se(e.CULL_FACE):(oe(e.CULL_FACE),t!==T&&(t===1?e.cullFace(e.BACK):t===2?e.cullFace(e.FRONT):e.cullFace(e.FRONT_AND_BACK))),T=t}function fe(t,n,i){t?(oe(e.POLYGON_OFFSET_FILL),(D!==n||O!==i)&&(D=n,O=i,r.getReversed()&&(n=-n,i=-i),e.polygonOffset(n,i))):se(e.POLYGON_OFFSET_FILL)}return{buffers:{color:n,depth:r,stencil:i},enable:oe,disable:se,bindFramebuffer:function(t,n){return t===e.FRAMEBUFFER?l[e.DRAW_FRAMEBUFFER]===n&&l[e.READ_FRAMEBUFFER]===n?!1:(e.bindFramebuffer(e.FRAMEBUFFER,n),l[e.DRAW_FRAMEBUFFER]=n,l[e.READ_FRAMEBUFFER]=n,!0):l[t]!==n&&(e.bindFramebuffer(t,n),l[t]=n,!0)},getBoundFramebuffer:function(t){return t===e.FRAMEBUFFER&&(t=e.DRAW_FRAMEBUFFER),l[t]||null},drawBuffers:function(t,n){let r=d,i=!1;if(t){(r=u.get(n))===void 0&&(r=[],u.set(n,r));let a=t.textures;if(r.length!==a.length||r[0]!==e.COLOR_ATTACHMENT0){for(let t=0,n=a.length;t<n;t++)r[t]=e.COLOR_ATTACHMENT0+t;r.length=a.length,i=!0}}else r[0]!==e.BACK&&(r[0]=e.BACK,i=!0);i&&e.drawBuffers(r)},useProgram:function(t){return f!==t&&(e.useProgram(t),f=t,!0)},setBlending:le,setMaterial:function(t,a){t.side===2?se(e.CULL_FACE):oe(e.CULL_FACE);let o=t.side===1;a&&(o=!o),ue(o),t.blending===1&&t.transparent===!1?le(0):le(t.blending,t.blendEquation,t.blendSrc,t.blendDst,t.blendEquationAlpha,t.blendSrcAlpha,t.blendDstAlpha,t.blendColor,t.blendAlpha,t.premultipliedAlpha),r.setFunc(t.depthFunc),r.setTest(t.depthTest),r.setMask(t.depthWrite),n.setMask(t.colorWrite);let s=t.stencilWrite;i.setTest(s),s&&(i.setMask(t.stencilWriteMask),i.setFunc(t.stencilFunc,t.stencilRef,t.stencilFuncMask),i.setOp(t.stencilFail,t.stencilZFail,t.stencilZPass)),fe(t.polygonOffset,t.polygonOffsetFactor,t.polygonOffsetUnits),t.alphaToCoverage===!0?oe(e.SAMPLE_ALPHA_TO_COVERAGE):se(e.SAMPLE_ALPHA_TO_COVERAGE)},setFlipSided:ue,setCullFace:de,setLineWidth:function(t){t!==E&&(A&&e.lineWidth(t),E=t)},setPolygonOffset:fe,setScissorTest:function(t){t?oe(e.SCISSOR_TEST):se(e.SCISSOR_TEST)},activeTexture:function(t){t===void 0&&(t=e.TEXTURE0+k-1),M!==t&&(e.activeTexture(t),M=t)},bindTexture:function(t,n,r){r===void 0&&(r=M===null?e.TEXTURE0+k-1:M);let i=N[r];i===void 0&&(i={type:void 0,texture:void 0},N[r]=i),(i.type!==t||i.texture!==n)&&(M!==r&&(e.activeTexture(r),M=r),e.bindTexture(t,n||ae[t]),i.type=t,i.texture=n)},unbindTexture:function(){let t=N[M];t!==void 0&&t.type!==void 0&&(e.bindTexture(t.type,null),t.type=void 0,t.texture=void 0)},compressedTexImage2D:function(){try{e.compressedTexImage2D(...arguments)}catch(e){B(`WebGLState:`,e)}},compressedTexImage3D:function(){try{e.compressedTexImage3D(...arguments)}catch(e){B(`WebGLState:`,e)}},texImage2D:function(){try{e.texImage2D(...arguments)}catch(e){B(`WebGLState:`,e)}},texImage3D:function(){try{e.texImage3D(...arguments)}catch(e){B(`WebGLState:`,e)}},pixelStorei:function(t,n){c[t]!==n&&(e.pixelStorei(t,n),c[t]=n)},getParameter:function(t){return c[t]===void 0?e.getParameter(t):c[t]},updateUBOMapping:function(t,n){let r=o.get(n);r===void 0&&(r=new WeakMap,o.set(n,r));let i=r.get(t);i===void 0&&(i=e.getUniformBlockIndex(n,t.name),e.uniformBlockBinding(n,i,i),r.set(t,i))},uniformBlockBinding:function(t,n,r){let i=o.get(n).get(t);a[i]!==r&&(e.bindBufferBase(e.UNIFORM_BUFFER,i,r),a[i]=r)},texStorage2D:function(){try{e.texStorage2D(...arguments)}catch(e){B(`WebGLState:`,e)}},texStorage3D:function(){try{e.texStorage3D(...arguments)}catch(e){B(`WebGLState:`,e)}},texSubImage2D:function(){try{e.texSubImage2D(...arguments)}catch(e){B(`WebGLState:`,e)}},texSubImage3D:function(){try{e.texSubImage3D(...arguments)}catch(e){B(`WebGLState:`,e)}},compressedTexSubImage2D:function(){try{e.compressedTexSubImage2D(...arguments)}catch(e){B(`WebGLState:`,e)}},compressedTexSubImage3D:function(){try{e.compressedTexSubImage3D(...arguments)}catch(e){B(`WebGLState:`,e)}},scissor:function(t){ne.equals(t)===!1&&(e.scissor(t.x,t.y,t.z,t.w),ne.copy(t))},viewport:function(t){re.equals(t)===!1&&(e.viewport(t.x,t.y,t.z,t.w),re.copy(t))},reset:function(){e.disable(e.BLEND),e.disable(e.CULL_FACE),e.disable(e.DEPTH_TEST),e.disable(e.POLYGON_OFFSET_FILL),e.disable(e.SCISSOR_TEST),e.disable(e.STENCIL_TEST),e.disable(e.SAMPLE_ALPHA_TO_COVERAGE),e.blendEquation(e.FUNC_ADD),e.blendFunc(e.ONE,e.ZERO),e.blendFuncSeparate(e.ONE,e.ZERO,e.ONE,e.ZERO),e.blendColor(0,0,0,0),e.colorMask(!0,!0,!0,!0),e.clearColor(0,0,0,0),e.depthMask(!0),e.depthFunc(e.LESS),r.setReversed(!1),e.clearDepth(1),e.stencilMask(0xffffffff),e.stencilFunc(e.ALWAYS,0,0xffffffff),e.stencilOp(e.KEEP,e.KEEP,e.KEEP),e.clearStencil(0),e.cullFace(e.BACK),e.frontFace(e.CCW),e.polygonOffset(0,0),e.activeTexture(e.TEXTURE0),e.bindFramebuffer(e.FRAMEBUFFER,null),e.bindFramebuffer(e.DRAW_FRAMEBUFFER,null),e.bindFramebuffer(e.READ_FRAMEBUFFER,null),e.useProgram(null),e.lineWidth(1),e.scissor(0,0,e.canvas.width,e.canvas.height),e.viewport(0,0,e.canvas.width,e.canvas.height),e.pixelStorei(e.PACK_ALIGNMENT,4),e.pixelStorei(e.UNPACK_ALIGNMENT,4),e.pixelStorei(e.UNPACK_FLIP_Y_WEBGL,!1),e.pixelStorei(e.UNPACK_PREMULTIPLY_ALPHA_WEBGL,!1),e.pixelStorei(e.UNPACK_COLORSPACE_CONVERSION_WEBGL,e.BROWSER_DEFAULT_WEBGL),e.pixelStorei(e.PACK_ROW_LENGTH,0),e.pixelStorei(e.PACK_SKIP_PIXELS,0),e.pixelStorei(e.PACK_SKIP_ROWS,0),e.pixelStorei(e.UNPACK_ROW_LENGTH,0),e.pixelStorei(e.UNPACK_IMAGE_HEIGHT,0),e.pixelStorei(e.UNPACK_SKIP_PIXELS,0),e.pixelStorei(e.UNPACK_SKIP_ROWS,0),e.pixelStorei(e.UNPACK_SKIP_IMAGES,0),s={},c={},M=null,N={},l={},a={},u=new WeakMap,d=[],f=null,p=!1,m=null,h=null,g=null,_=null,v=null,y=null,b=null,x=new G(0,0,0),S=0,C=!1,w=null,T=null,E=null,D=null,O=null,ne.set(0,0,e.canvas.width,e.canvas.height),re.set(0,0,e.canvas.width,e.canvas.height),n.reset(),r.reset(),i.reset()}}}function f3(e,t,n,r,i,a,o){let s=t.has(`WEBGL_multisampled_render_to_texture`)?t.get(`WEBGL_multisampled_render_to_texture`):null,c=typeof navigator>`u`?!1:/OculusBrowser/g.test(navigator.userAgent),l=new V,u=new WeakMap,d=new Set,f,p=new WeakMap,m=new Set,h=new FinalizationRegistry(e=>m.delete(e)),g=!1;try{g=typeof OffscreenCanvas<`u`&&new OffscreenCanvas(1,1).getContext(`2d`)!==null}catch{}function _(e,t){return g?new OffscreenCanvas(e,t):ta(`canvas`)}function v(e,t,n){let r=1,i=ye(e);if((i.width>n||i.height>n)&&(r=n/Math.max(i.width,i.height)),r<1){if(typeof HTMLImageElement<`u`&&e instanceof HTMLImageElement||typeof HTMLCanvasElement<`u`&&e instanceof HTMLCanvasElement||typeof ImageBitmap<`u`&&e instanceof ImageBitmap||typeof VideoFrame<`u`&&e instanceof VideoFrame){let n=Math.floor(r*i.width),a=Math.floor(r*i.height);f===void 0&&(f=_(n,a));let o=t?_(n,a):f;return o.width=n,o.height=a,o.getContext(`2d`).drawImage(e,0,0,n,a),z(`WebGLRenderer: Texture has been resized from (`+i.width+`x`+i.height+`) to (`+n+`x`+a+`).`),o}return`data`in e&&z(`WebGLRenderer: Image in DataTexture is too big (`+i.width+`x`+i.height+`).`),e}return e}function y(e){return e.type===1015&&(t.has(`OES_texture_float_linear`)===!1||t.has(`EXT_color_buffer_float`)===!1)?!1:e.generateMipmaps}function b(t){e.generateMipmap(t)}function x(t){return t.isWebGLCubeRenderTarget?e.TEXTURE_CUBE_MAP:t.isWebGL3DRenderTarget?e.TEXTURE_3D:t.isWebGLArrayRenderTarget||t.isCompressedArrayTexture?e.TEXTURE_2D_ARRAY:e.TEXTURE_2D}function S(n,r,i,a,o,s=!1){if(n!==null){if(e[n]!==void 0)return e[n];z(`WebGLRenderer: Attempt to use non-existing WebGL internal format '`+n+`'`)}let c;a&&((c=t.get(`EXT_texture_norm16`))||z(`WebGLRenderer: Unable to use normalized textures without EXT_texture_norm16 extension`));let l=r;if(r===e.RED&&(i===e.FLOAT&&(l=e.R32F),i===e.HALF_FLOAT&&(l=e.R16F),i===e.UNSIGNED_BYTE&&(l=e.R8),i===e.UNSIGNED_SHORT&&c&&(l=c.R16_EXT),i===e.SHORT&&c&&(l=c.R16_SNORM_EXT)),r===e.RED_INTEGER&&(i===e.UNSIGNED_BYTE&&(l=e.R8UI),i===e.UNSIGNED_SHORT&&(l=e.R16UI),i===e.UNSIGNED_INT&&(l=e.R32UI),i===e.BYTE&&(l=e.R8I),i===e.SHORT&&(l=e.R16I),i===e.INT&&(l=e.R32I)),r===e.RG&&(i===e.FLOAT&&(l=e.RG32F),i===e.HALF_FLOAT&&(l=e.RG16F),i===e.UNSIGNED_BYTE&&(l=e.RG8),i===e.UNSIGNED_SHORT&&c&&(l=c.RG16_EXT),i===e.SHORT&&c&&(l=c.RG16_SNORM_EXT)),r===e.RG_INTEGER&&(i===e.UNSIGNED_BYTE&&(l=e.RG8UI),i===e.UNSIGNED_SHORT&&(l=e.RG16UI),i===e.UNSIGNED_INT&&(l=e.RG32UI),i===e.BYTE&&(l=e.RG8I),i===e.SHORT&&(l=e.RG16I),i===e.INT&&(l=e.RG32I)),r===e.RGB_INTEGER&&(i===e.UNSIGNED_BYTE&&(l=e.RGB8UI),i===e.UNSIGNED_SHORT&&(l=e.RGB16UI),i===e.UNSIGNED_INT&&(l=e.RGB32UI),i===e.BYTE&&(l=e.RGB8I),i===e.SHORT&&(l=e.RGB16I),i===e.INT&&(l=e.RGB32I)),r===e.RGBA_INTEGER&&(i===e.UNSIGNED_BYTE&&(l=e.RGBA8UI),i===e.UNSIGNED_SHORT&&(l=e.RGBA16UI),i===e.UNSIGNED_INT&&(l=e.RGBA32UI),i===e.BYTE&&(l=e.RGBA8I),i===e.SHORT&&(l=e.RGBA16I),i===e.INT&&(l=e.RGBA32I)),r===e.RGB&&(i===e.UNSIGNED_SHORT&&c&&(l=c.RGB16_EXT),i===e.SHORT&&c&&(l=c.RGB16_SNORM_EXT),i===e.UNSIGNED_INT_5_9_9_9_REV&&(l=e.RGB9_E5),i===e.UNSIGNED_INT_10F_11F_11F_REV&&(l=e.R11F_G11F_B10F)),r===e.RGBA){let t=s?bi:eo.getTransfer(o);i===e.FLOAT&&(l=e.RGBA32F),i===e.HALF_FLOAT&&(l=e.RGBA16F),i===e.UNSIGNED_BYTE&&(l=t===`srgb`?e.SRGB8_ALPHA8:e.RGBA8),i===e.UNSIGNED_SHORT&&c&&(l=c.RGBA16_EXT),i===e.SHORT&&c&&(l=c.RGBA16_SNORM_EXT),i===e.UNSIGNED_SHORT_4_4_4_4&&(l=e.RGBA4),i===e.UNSIGNED_SHORT_5_5_5_1&&(l=e.RGB5_A1)}return(l===e.R16F||l===e.R32F||l===e.RG16F||l===e.RG32F||l===e.RGBA16F||l===e.RGBA32F)&&t.get(`EXT_color_buffer_float`),l}function C(t,n){let r;return t?n===null||n===1014||n===1020?r=e.DEPTH24_STENCIL8:n===1015?r=e.DEPTH32F_STENCIL8:n===1012&&(r=e.DEPTH24_STENCIL8,z(`DepthTexture: 16 bit depth attachment is not supported with stencil. Using 24-bit attachment.`)):n===null||n===1014||n===1020?r=e.DEPTH_COMPONENT24:n===1015?r=e.DEPTH_COMPONENT32F:n===1012&&(r=e.DEPTH_COMPONENT16),r}function w(e,t){return y(e)===!0||e.isFramebufferTexture&&e.minFilter!==1003&&e.minFilter!==1006?Math.log2(Math.max(t.width,t.height))+1:e.mipmaps.length>0?e.mipmaps.length:e.isCompressedTexture&&Array.isArray(e.image)?t.mipmaps.length:1}function T(e){let t=new WeakRef(e);r.get(e).__ref=t,m.add(t),h.register(e,t,t)}function E(e){let t=r.get(e).__ref;t!==void 0&&(m.delete(t),h.unregister(t))}function D(e){k(e.target)}function O(e){A(e.target)}function k(e){e.removeEventListener(`dispose`,D),E(e),j(e),e.isVideoTexture&&u.delete(e),e.isHTMLTexture&&d.delete(e)}function A(e){e.removeEventListener(`dispose`,O),E(e),M(e)}function j(e){let t=r.get(e);if(t.__webglInit===void 0)return;let n=e.source,i=p.get(n);if(i){let r=i[t.__cacheKey];r.usedTimes--,r.usedTimes===0&&ee(e),Object.keys(i).length===0&&p.delete(n)}r.remove(e)}function ee(t){let n=r.get(t);e.deleteTexture(n.__webglTexture);let i=t.source,a=p.get(i);delete a[n.__cacheKey],o.memory.textures--}function M(t){let n=r.get(t);n.__depthDisposeCallback&&n.__depthDisposeCallback();let i=t.depthTexture;if(i&&i.renderTarget===t&&k(i),t.isWebGLCubeRenderTarget)for(let t=0;t<6;t++){if(Array.isArray(n.__webglFramebuffer[t]))for(let r=0;r<n.__webglFramebuffer[t].length;r++)e.deleteFramebuffer(n.__webglFramebuffer[t][r]);else e.deleteFramebuffer(n.__webglFramebuffer[t]);n.__webglDepthbuffer&&e.deleteRenderbuffer(n.__webglDepthbuffer[t])}else{if(Array.isArray(n.__webglFramebuffer))for(let t=0;t<n.__webglFramebuffer.length;t++)e.deleteFramebuffer(n.__webglFramebuffer[t]);else e.deleteFramebuffer(n.__webglFramebuffer);if(n.__webglDepthbuffer&&e.deleteRenderbuffer(n.__webglDepthbuffer),n.__webglMultisampledFramebuffer&&e.deleteFramebuffer(n.__webglMultisampledFramebuffer),n.__webglColorRenderbuffer)for(let t=0;t<n.__webglColorRenderbuffer.length;t++)n.__webglColorRenderbuffer[t]&&e.deleteRenderbuffer(n.__webglColorRenderbuffer[t]);n.__webglDepthRenderbuffer&&e.deleteRenderbuffer(n.__webglDepthRenderbuffer)}let a=t.textures;for(let t=0,n=a.length;t<n;t++){let n=r.get(a[t]);n.__webglTexture&&(e.deleteTexture(n.__webglTexture),o.memory.textures--),r.remove(a[t])}r.remove(t)}let N=0;function te(e){let t=[];return t.push(e.wrapS),t.push(e.wrapT),t.push(e.wrapR||0),t.push(e.magFilter),t.push(e.minFilter),t.push(e.anisotropy),t.push(e.internalFormat),t.push(e.format),t.push(e.type),t.push(e.generateMipmaps),t.push(e.mipmapsAutoUpdate),t.push(e.premultiplyAlpha),t.push(e.flipY),t.push(e.unpackAlignment),t.push(e.colorSpace),t.join()}function P(t,i){let a=r.get(t);if(t.isVideoTexture&&function(e){let t=o.render.frame;u.get(e)!==t&&(u.set(e,t),e.update())}(t),t.isRenderTargetTexture===!1&&t.isExternalTexture!==!0&&t.version>0&&a.__version!==t.version){let e=t.image;if(e===null)z(`WebGLRenderer: Texture marked for update but no image data found.`);else if(e.complete===!1)z(`WebGLRenderer: Texture marked for update but image is incomplete`);else{le(a,t,i);return}}else t.isExternalTexture&&(a.__webglTexture=t.sourceTexture?t.sourceTexture:null);n.bindTexture(e.TEXTURE_2D,a.__webglTexture,e.TEXTURE0+i)}function ne(t,i){let a=r.get(t);t.version>0&&a.__version!==t.version?ue(a,t,i):n.bindTexture(e.TEXTURE_CUBE_MAP,a.__webglTexture,e.TEXTURE0+i)}let re={[xt]:e.REPEAT,[St]:e.CLAMP_TO_EDGE,[Ct]:e.MIRRORED_REPEAT},ie={[wt]:e.NEAREST,[Tt]:e.NEAREST_MIPMAP_NEAREST,[Et]:e.NEAREST_MIPMAP_LINEAR,[en]:e.LINEAR,[tn]:e.LINEAR_MIPMAP_NEAREST,[nn]:e.LINEAR_MIPMAP_LINEAR},ae={512:e.NEVER,519:e.ALWAYS,513:e.LESS,515:e.LEQUAL,514:e.EQUAL,518:e.GEQUAL,516:e.GREATER,517:e.NOTEQUAL};function oe(n,a){let o=a.magFilter,s=a.minFilter;if(a.type===1015&&a.format!==1026&&a.format!==1027&&t.has(`OES_texture_float_linear`)===!1&&((o!==1003||s!==1003&&s!==1004)&&oa(`WebGLRenderer: Unable to use linear filtering with floating point textures. OES_texture_float_linear not supported on this device. Falling back to nearest filtering.`),o=wt,s=s!==1003&&s!==1006&&a.mipmaps.length>0?Tt:wt),e.texParameteri(n,e.TEXTURE_WRAP_S,re[a.wrapS]),e.texParameteri(n,e.TEXTURE_WRAP_T,re[a.wrapT]),(n===e.TEXTURE_3D||n===e.TEXTURE_2D_ARRAY)&&e.texParameteri(n,e.TEXTURE_WRAP_R,re[a.wrapR]),e.texParameteri(n,e.TEXTURE_MAG_FILTER,ie[o]),e.texParameteri(n,e.TEXTURE_MIN_FILTER,ie[s]),a.compareFunction&&(e.texParameteri(n,e.TEXTURE_COMPARE_MODE,e.COMPARE_REF_TO_TEXTURE),e.texParameteri(n,e.TEXTURE_COMPARE_FUNC,ae[a.compareFunction])),t.has(`EXT_texture_filter_anisotropic`)===!0){if(a.magFilter===1003||a.minFilter!==1005&&a.minFilter!==1008||a.type===1015&&t.has(`OES_texture_float_linear`)===!1)return;if(a.anisotropy>1||r.get(a).__currentAnisotropy){let o=t.get(`EXT_texture_filter_anisotropic`);e.texParameterf(n,o.TEXTURE_MAX_ANISOTROPY_EXT,Math.min(a.anisotropy,i.getMaxAnisotropy())),r.get(a).__currentAnisotropy=a.anisotropy}}}function se(t,n){let r=!1;t.__webglInit===void 0&&(t.__webglInit=!0,n.addEventListener(`dispose`,D),T(n));let i=n.source,a=p.get(i);a===void 0&&(a={},p.set(i,a));let s=te(n);if(s!==t.__cacheKey){a[s]===void 0&&(a[s]={texture:e.createTexture(),usedTimes:0},o.memory.textures++,r=!0),a[s].usedTimes++;let i=a[t.__cacheKey];i!==void 0&&(a[t.__cacheKey].usedTimes--,i.usedTimes===0&&ee(n)),t.__cacheKey=s,t.__webglTexture=a[s].texture}return r}function F(e,t,n){return Math.floor(Math.floor(e/n)/t)}function ce(t,r,i,a){let o=t.updateRanges;if(o.length===0)n.texSubImage2D(e.TEXTURE_2D,0,0,0,r.width,r.height,i,a,r.data);else{o.sort((e,t)=>e.start-t.start);let s=0;for(let e=1;e<o.length;e++){let t=o[s],n=o[e],i=t.start+t.count,a=F(n.start,r.width,4),c=F(t.start,r.width,4);n.start<=i+1&&a===c&&F(n.start+n.count-1,r.width,4)===a?t.count=Math.max(t.count,n.start+n.count-t.start):(++s,o[s]=n)}o.length=s+1;let c=n.getParameter(e.UNPACK_ROW_LENGTH),l=n.getParameter(e.UNPACK_SKIP_PIXELS),u=n.getParameter(e.UNPACK_SKIP_ROWS);n.pixelStorei(e.UNPACK_ROW_LENGTH,r.width);for(let t=0,s=o.length;t<s;t++){let s=o[t],c=Math.floor(s.start/4),l=Math.ceil(s.count/4),u=c%r.width,d=Math.floor(c/r.width),f=l;n.pixelStorei(e.UNPACK_SKIP_PIXELS,u),n.pixelStorei(e.UNPACK_SKIP_ROWS,d),n.texSubImage2D(e.TEXTURE_2D,0,u,d,f,1,i,a,r.data)}t.clearUpdateRanges(),n.pixelStorei(e.UNPACK_ROW_LENGTH,c),n.pixelStorei(e.UNPACK_SKIP_PIXELS,l),n.pixelStorei(e.UNPACK_SKIP_ROWS,u)}}function le(t,o,s){let c=e.TEXTURE_2D;(o.isDataArrayTexture||o.isCompressedArrayTexture)&&(c=e.TEXTURE_2D_ARRAY),o.isData3DTexture&&(c=e.TEXTURE_3D);let l=se(t,o),u=o.source;n.bindTexture(c,t.__webglTexture,e.TEXTURE0+s);let f=r.get(u);if(u.version!==f.__version||l===!0){if(n.activeTexture(e.TEXTURE0+s),!(typeof ImageBitmap<`u`&&o.image instanceof ImageBitmap)){let t=eo.getPrimaries(eo.workingColorSpace),r=o.colorSpace===``?null:eo.getPrimaries(o.colorSpace),i=o.colorSpace===``||t===r?e.NONE:e.BROWSER_DEFAULT_WEBGL;n.pixelStorei(e.UNPACK_FLIP_Y_WEBGL,o.flipY),n.pixelStorei(e.UNPACK_PREMULTIPLY_ALPHA_WEBGL,o.premultiplyAlpha),n.pixelStorei(e.UNPACK_COLORSPACE_CONVERSION_WEBGL,i)}n.pixelStorei(e.UNPACK_ALIGNMENT,o.unpackAlignment);let r=v(o.image,!1,i.maxTextureSize);r=ve(o,r);let p=a.convert(o.format,o.colorSpace),m=a.convert(o.type),h=S(o.internalFormat,p,m,o.normalized,o.colorSpace,o.isVideoTexture);oe(c,o);let g,_=o.mipmaps,x=o.isVideoTexture!==!0,T=f.__version===void 0||l===!0,E=u.dataReady,D=w(o,r);if(o.isDepthTexture)h=C(o.format===xn,o.type),T&&(x?n.texStorage2D(e.TEXTURE_2D,1,h,r.width,r.height):n.texImage2D(e.TEXTURE_2D,0,h,r.width,r.height,0,p,m,null));else if(o.isDataTexture){if(_.length>0){x&&T&&n.texStorage2D(e.TEXTURE_2D,D,h,_[0].width,_[0].height);for(let t=0,r=_.length;t<r;t++)g=_[t],x?E&&n.texSubImage2D(e.TEXTURE_2D,t,0,0,g.width,g.height,p,m,g.data):n.texImage2D(e.TEXTURE_2D,t,h,g.width,g.height,0,p,m,g.data);o.generateMipmaps=!1}else x?(T&&n.texStorage2D(e.TEXTURE_2D,D,h,r.width,r.height),E&&ce(o,r,p,m)):n.texImage2D(e.TEXTURE_2D,0,h,r.width,r.height,0,p,m,r.data)}else if(o.isCompressedTexture){if(o.isCompressedArrayTexture){x&&T&&n.texStorage3D(e.TEXTURE_2D_ARRAY,D,h,_[0].width,_[0].height,r.depth);for(let t=0,i=_.length;t<i;t++)if(g=_[t],o.format!==1023){if(p!==null){if(x){if(E){if(o.layerUpdates.size>0){let r=g1(g.width,g.height,o.format,o.type);for(let i of o.layerUpdates){let a=g.data.subarray(i*r/g.data.BYTES_PER_ELEMENT,(i+1)*r/g.data.BYTES_PER_ELEMENT);n.compressedTexSubImage3D(e.TEXTURE_2D_ARRAY,t,0,0,i,g.width,g.height,1,p,a)}}else n.compressedTexSubImage3D(e.TEXTURE_2D_ARRAY,t,0,0,0,g.width,g.height,r.depth,p,g.data)}}else n.compressedTexImage3D(e.TEXTURE_2D_ARRAY,t,h,g.width,g.height,r.depth,0,g.data,0,0)}else z(`WebGLRenderer: Attempt to load unsupported compressed texture format in .uploadTexture()`)}else x?E&&n.texSubImage3D(e.TEXTURE_2D_ARRAY,t,0,0,0,g.width,g.height,r.depth,p,m,g.data):n.texImage3D(e.TEXTURE_2D_ARRAY,t,h,g.width,g.height,r.depth,0,p,m,g.data);o.layerUpdates.size>0&&o.clearLayerUpdates()}else{x&&T&&n.texStorage2D(e.TEXTURE_2D,D,h,_[0].width,_[0].height);for(let t=0,r=_.length;t<r;t++)g=_[t],o.format===1023?x?E&&n.texSubImage2D(e.TEXTURE_2D,t,0,0,g.width,g.height,p,m,g.data):n.texImage2D(e.TEXTURE_2D,t,h,g.width,g.height,0,p,m,g.data):p===null?z(`WebGLRenderer: Attempt to load unsupported compressed texture format in .uploadTexture()`):x?E&&n.compressedTexSubImage2D(e.TEXTURE_2D,t,0,0,g.width,g.height,p,g.data):n.compressedTexImage2D(e.TEXTURE_2D,t,h,g.width,g.height,0,g.data)}}else if(o.isDataArrayTexture){if(x){if(T&&n.texStorage3D(e.TEXTURE_2D_ARRAY,D,h,r.width,r.height,r.depth),E){if(o.layerUpdates.size>0){let t=g1(r.width,r.height,o.format,o.type);for(let i of o.layerUpdates){let a=r.data.subarray(i*t/r.data.BYTES_PER_ELEMENT,(i+1)*t/r.data.BYTES_PER_ELEMENT);n.texSubImage3D(e.TEXTURE_2D_ARRAY,0,0,0,i,r.width,r.height,1,p,m,a)}o.clearLayerUpdates()}else n.texSubImage3D(e.TEXTURE_2D_ARRAY,0,0,0,0,r.width,r.height,r.depth,p,m,r.data)}}else n.texImage3D(e.TEXTURE_2D_ARRAY,0,h,r.width,r.height,r.depth,0,p,m,r.data)}else if(o.isData3DTexture)x?(T&&n.texStorage3D(e.TEXTURE_3D,D,h,r.width,r.height,r.depth),E&&n.texSubImage3D(e.TEXTURE_3D,0,0,0,0,r.width,r.height,r.depth,p,m,r.data)):n.texImage3D(e.TEXTURE_3D,0,h,r.width,r.height,r.depth,0,p,m,r.data);else if(o.isFramebufferTexture){if(T){if(x)n.texStorage2D(e.TEXTURE_2D,D,h,r.width,r.height);else{let t=r.width,i=r.height;for(let r=0;r<D;r++)n.texImage2D(e.TEXTURE_2D,r,h,t,i,0,p,m,null),t>>=1,i>>=1}}}else if(o.isHTMLTexture){if(typeof e.texElementSubImage2D==`function`){let i=e.canvas,a;if(i.getAttribute(`content`)!==`drawable`&&i.setAttribute(`content`,`drawable`),r.hasAttribute(`drawable`)||r.setAttribute(`drawable`,``),r.parentNode!==i){i.appendChild(r),d.add(o),i.onpaint=e=>{let t=e.changedElements;for(let e of d)t.includes(e.image)&&(e.needsUpdate=!0)},i.requestPaint();return}try{a=i.getElementImageDefaultSize(r)}catch(e){if(e.name!==`InvalidStateError`)throw e;i.requestPaint();return}let s=Math.ceil(a.width),c=Math.ceil(a.height);if(s===0||c===0)return;(T||t.__width!==s||t.__height!==c)&&(n.texImage2D(e.TEXTURE_2D,0,e.RGBA8,s,c,0,e.RGBA,e.UNSIGNED_BYTE,null),t.__width=s,t.__height=c),e.texElementSubImage2D(e.TEXTURE_2D,0,0,0,r,{width:s,height:c}),e.texParameteri(e.TEXTURE_2D,e.TEXTURE_MIN_FILTER,e.LINEAR),e.texParameteri(e.TEXTURE_2D,e.TEXTURE_WRAP_S,e.CLAMP_TO_EDGE),e.texParameteri(e.TEXTURE_2D,e.TEXTURE_WRAP_T,e.CLAMP_TO_EDGE)}}else if(_.length>0){if(x&&T){let t=ye(_[0]);n.texStorage2D(e.TEXTURE_2D,D,h,t.width,t.height)}for(let t=0,r=_.length;t<r;t++)g=_[t],x?E&&n.texSubImage2D(e.TEXTURE_2D,t,0,0,p,m,g):n.texImage2D(e.TEXTURE_2D,t,h,p,m,g);o.generateMipmaps=!1}else if(x){if(T){let t=ye(r);n.texStorage2D(e.TEXTURE_2D,D,h,t.width,t.height)}E&&n.texSubImage2D(e.TEXTURE_2D,0,0,0,p,m,r)}else n.texImage2D(e.TEXTURE_2D,0,h,p,m,r);y(o)&&o.mipmapsAutoUpdate===!0&&b(c),f.__version=u.version,o.onUpdate&&o.onUpdate(o)}t.__version=o.version}function ue(t,o,s){if(o.image.length!==6)return;let c=se(t,o),l=o.source;n.bindTexture(e.TEXTURE_CUBE_MAP,t.__webglTexture,e.TEXTURE0+s);let u=r.get(l);if(l.version!==u.__version||c===!0){n.activeTexture(e.TEXTURE0+s);let t=eo.getPrimaries(eo.workingColorSpace),r=o.colorSpace===``?null:eo.getPrimaries(o.colorSpace),d=o.colorSpace===``||t===r?e.NONE:e.BROWSER_DEFAULT_WEBGL;n.pixelStorei(e.UNPACK_FLIP_Y_WEBGL,o.flipY),n.pixelStorei(e.UNPACK_PREMULTIPLY_ALPHA_WEBGL,o.premultiplyAlpha),n.pixelStorei(e.UNPACK_ALIGNMENT,o.unpackAlignment),n.pixelStorei(e.UNPACK_COLORSPACE_CONVERSION_WEBGL,d);let f=o.isCompressedTexture||o.image[0].isCompressedTexture,p=o.image[0]&&o.image[0].isDataTexture,m=[];for(let e=0;e<6;e++)!f&&!p?m[e]=v(o.image[e],!0,i.maxCubemapSize):m[e]=p?o.image[e].image:o.image[e],m[e]=ve(o,m[e]);let h=m[0],g=a.convert(o.format,o.colorSpace),_=a.convert(o.type),x=S(o.internalFormat,g,_,o.normalized,o.colorSpace),T=o.isVideoTexture!==!0,E=u.__version===void 0||c===!0,D=l.dataReady,O=w(o,h),k;if(oe(e.TEXTURE_CUBE_MAP,o),o.isDepthTexture){if(x=C(o.format===xn,o.type),E){if(T)n.texStorage2D(e.TEXTURE_CUBE_MAP,1,x,h.width,h.height);else for(let t=0;t<6;t++)n.texImage2D(e.TEXTURE_CUBE_MAP_POSITIVE_X+t,0,x,h.width,h.height,0,g,_,null)}}else if(f){T&&E&&n.texStorage2D(e.TEXTURE_CUBE_MAP,O,x,h.width,h.height);for(let t=0;t<6;t++){k=m[t].mipmaps;for(let r=0;r<k.length;r++){let i=k[r];o.format===1023?T?D&&n.texSubImage2D(e.TEXTURE_CUBE_MAP_POSITIVE_X+t,r,0,0,i.width,i.height,g,_,i.data):n.texImage2D(e.TEXTURE_CUBE_MAP_POSITIVE_X+t,r,x,i.width,i.height,0,g,_,i.data):g===null?z(`WebGLRenderer: Attempt to load unsupported compressed texture format in .setTextureCube()`):T?D&&n.compressedTexSubImage2D(e.TEXTURE_CUBE_MAP_POSITIVE_X+t,r,0,0,i.width,i.height,g,i.data):n.compressedTexImage2D(e.TEXTURE_CUBE_MAP_POSITIVE_X+t,r,x,i.width,i.height,0,i.data)}}}else{if(k=o.mipmaps,T&&E){k.length>0&&O++;let t=ye(m[0]);n.texStorage2D(e.TEXTURE_CUBE_MAP,O,x,t.width,t.height)}for(let t=0;t<6;t++)if(p){T?D&&n.texSubImage2D(e.TEXTURE_CUBE_MAP_POSITIVE_X+t,0,0,0,m[t].width,m[t].height,g,_,m[t].data):n.texImage2D(e.TEXTURE_CUBE_MAP_POSITIVE_X+t,0,x,m[t].width,m[t].height,0,g,_,m[t].data);for(let r=0;r<k.length;r++){let i=k[r].image[t].image;T?D&&n.texSubImage2D(e.TEXTURE_CUBE_MAP_POSITIVE_X+t,r+1,0,0,i.width,i.height,g,_,i.data):n.texImage2D(e.TEXTURE_CUBE_MAP_POSITIVE_X+t,r+1,x,i.width,i.height,0,g,_,i.data)}}else{T?D&&n.texSubImage2D(e.TEXTURE_CUBE_MAP_POSITIVE_X+t,0,0,0,g,_,m[t]):n.texImage2D(e.TEXTURE_CUBE_MAP_POSITIVE_X+t,0,x,g,_,m[t]);for(let r=0;r<k.length;r++){let i=k[r];T?D&&n.texSubImage2D(e.TEXTURE_CUBE_MAP_POSITIVE_X+t,r+1,0,0,g,_,i.image[t]):n.texImage2D(e.TEXTURE_CUBE_MAP_POSITIVE_X+t,r+1,x,g,_,i.image[t])}}}y(o)&&o.mipmapsAutoUpdate===!0&&b(e.TEXTURE_CUBE_MAP),u.__version=l.version,o.onUpdate&&o.onUpdate(o)}t.__version=o.version}function de(t,i,o,c,l,u){let d=a.convert(o.format,o.colorSpace),f=a.convert(o.type),p=S(o.internalFormat,d,f,o.normalized,o.colorSpace),m=r.get(i),h=r.get(o);if(h.__renderTarget=i,!m.__hasExternalTextures){let t=Math.max(1,i.width>>u),r=Math.max(1,i.height>>u);l===e.TEXTURE_3D||l===e.TEXTURE_2D_ARRAY?n.texImage3D(l,u,p,t,r,i.depth,0,d,f,null):n.texImage2D(l,u,p,t,r,0,d,f,null)}n.bindFramebuffer(e.FRAMEBUFFER,t),_e(i)?s.framebufferTexture2DMultisampleEXT(e.FRAMEBUFFER,c,l,h.__webglTexture,0,ge(i)):(l===e.TEXTURE_2D||l>=e.TEXTURE_CUBE_MAP_POSITIVE_X&&l<=e.TEXTURE_CUBE_MAP_NEGATIVE_Z)&&e.framebufferTexture2D(e.FRAMEBUFFER,c,l,h.__webglTexture,u),n.bindFramebuffer(e.FRAMEBUFFER,null)}function fe(t,n,r){if(e.bindRenderbuffer(e.RENDERBUFFER,t),n.depthBuffer){let i=n.depthTexture,a=i&&i.isDepthTexture?i.type:null,o=C(n.stencilBuffer,a),c=n.stencilBuffer?e.DEPTH_STENCIL_ATTACHMENT:e.DEPTH_ATTACHMENT;_e(n)?s.renderbufferStorageMultisampleEXT(e.RENDERBUFFER,ge(n),o,n.width,n.height):r?e.renderbufferStorageMultisample(e.RENDERBUFFER,ge(n),o,n.width,n.height):e.renderbufferStorage(e.RENDERBUFFER,o,n.width,n.height),e.framebufferRenderbuffer(e.FRAMEBUFFER,c,e.RENDERBUFFER,t)}else{let t=n.textures;for(let i=0;i<t.length;i++){let o=t[i],c=a.convert(o.format,o.colorSpace),l=a.convert(o.type),u=S(o.internalFormat,c,l,o.normalized,o.colorSpace);_e(n)?s.renderbufferStorageMultisampleEXT(e.RENDERBUFFER,ge(n),u,n.width,n.height):r?e.renderbufferStorageMultisample(e.RENDERBUFFER,ge(n),u,n.width,n.height):e.renderbufferStorage(e.RENDERBUFFER,u,n.width,n.height)}}e.bindRenderbuffer(e.RENDERBUFFER,null)}function pe(t,i,a){let o=i.isWebGLCubeRenderTarget===!0;if(n.bindFramebuffer(e.FRAMEBUFFER,t),!(i.depthTexture&&i.depthTexture.isDepthTexture))throw Error(`THREE.WebGLTextures: renderTarget.depthTexture must be an instance of THREE.DepthTexture.`);let c=r.get(i.depthTexture);c.__renderTarget=i;let l=o?i.depthTexture.image[0]:i.depthTexture.image;c.__webglTexture&&l.width===i.width&&l.height===i.height||(l.width=i.width,l.height=i.height,i.depthTexture.needsUpdate=!0),o?ne(i.depthTexture,0):P(i.depthTexture,0);let u=c.__webglTexture,d=ge(i),f=o?e.TEXTURE_CUBE_MAP_POSITIVE_X+a:e.TEXTURE_2D,p=i.depthTexture.format===1027?e.DEPTH_STENCIL_ATTACHMENT:e.DEPTH_ATTACHMENT;if(i.depthTexture.format===1026)_e(i)?s.framebufferTexture2DMultisampleEXT(e.FRAMEBUFFER,p,f,u,0,d):e.framebufferTexture2D(e.FRAMEBUFFER,p,f,u,0);else if(i.depthTexture.format===1027)_e(i)?s.framebufferTexture2DMultisampleEXT(e.FRAMEBUFFER,p,f,u,0,d):e.framebufferTexture2D(e.FRAMEBUFFER,p,f,u,0);else throw Error(`THREE.WebGLTextures: Unknown depthTexture format.`)}function me(t){let i=r.get(t),a=t.isWebGLCubeRenderTarget===!0;if(i.__boundDepthTexture!==t.depthTexture){let e=t.depthTexture;if(i.__depthDisposeCallback&&i.__depthDisposeCallback(),e){let t=()=>{delete i.__boundDepthTexture,delete i.__depthDisposeCallback,e.removeEventListener(`dispose`,t)};e.addEventListener(`dispose`,t),i.__depthDisposeCallback=t}i.__boundDepthTexture=e}if(t.depthTexture&&!i.__autoAllocateDepthBuffer){if(a)for(let e=0;e<6;e++)pe(i.__webglFramebuffer[e],t,e);else t.texture.mipmaps.length>0?pe(i.__webglFramebuffer[0],t,0):pe(i.__webglFramebuffer,t,0)}else if(a){i.__webglDepthbuffer=[];for(let r=0;r<6;r++)if(n.bindFramebuffer(e.FRAMEBUFFER,i.__webglFramebuffer[r]),i.__webglDepthbuffer[r]===void 0)i.__webglDepthbuffer[r]=e.createRenderbuffer(),fe(i.__webglDepthbuffer[r],t,!1);else{let n=t.stencilBuffer?e.DEPTH_STENCIL_ATTACHMENT:e.DEPTH_ATTACHMENT,a=i.__webglDepthbuffer[r];e.bindRenderbuffer(e.RENDERBUFFER,a),e.framebufferRenderbuffer(e.FRAMEBUFFER,n,e.RENDERBUFFER,a)}}else if(t.texture.mipmaps.length>0?n.bindFramebuffer(e.FRAMEBUFFER,i.__webglFramebuffer[0]):n.bindFramebuffer(e.FRAMEBUFFER,i.__webglFramebuffer),i.__webglDepthbuffer===void 0)i.__webglDepthbuffer=e.createRenderbuffer(),fe(i.__webglDepthbuffer,t,!1);else{let n=t.stencilBuffer?e.DEPTH_STENCIL_ATTACHMENT:e.DEPTH_ATTACHMENT,r=i.__webglDepthbuffer;e.bindRenderbuffer(e.RENDERBUFFER,r),e.framebufferRenderbuffer(e.FRAMEBUFFER,n,e.RENDERBUFFER,r)}n.bindFramebuffer(e.FRAMEBUFFER,null)}let he=[];function ge(e){return Math.min(i.maxSamples,e.samples)}function _e(e){let n=r.get(e);return e.samples>0&&t.has(`WEBGL_multisampled_render_to_texture`)===!0&&n.__useRenderToTexture!==!1}function ve(e,t){let n=e.colorSpace,r=e.format,i=e.type;return e.isCompressedTexture===!0||e.isVideoTexture===!0||n!==`srgb-linear`&&n!==``&&(eo.getTransfer(n)===`srgb`?(r!==1023||i!==1009)&&z(`WebGLTextures: sRGB encoded textures have to use RGBAFormat and UnsignedByteType.`):B(`WebGLTextures: Unsupported texture color space:`,n)),t}function ye(e){return typeof HTMLImageElement<`u`&&e instanceof HTMLImageElement?(l.width=e.naturalWidth||e.width,l.height=e.naturalHeight||e.height):typeof VideoFrame<`u`&&e instanceof VideoFrame?(l.width=e.displayWidth,l.height=e.displayHeight):(l.width=e.width,l.height=e.height),l}this.allocateTextureUnit=function(){let e=N;return e>=i.maxTextures&&z(`WebGLTextures: Trying to use `+(e+1)+` texture units while this GPU supports only `+i.maxTextures),N+=1,e},this.resetTextureUnits=function(){N=0},this.getTextureUnits=function(){return N},this.setTextureUnits=function(e){N=e},this.setTexture2D=P,this.setTexture2DArray=function(t,i){let a=r.get(t);t.isRenderTargetTexture===!1&&t.version>0&&a.__version!==t.version?le(a,t,i):(t.isExternalTexture&&(a.__webglTexture=t.sourceTexture?t.sourceTexture:null),n.bindTexture(e.TEXTURE_2D_ARRAY,a.__webglTexture,e.TEXTURE0+i))},this.setTexture3D=function(t,i){let a=r.get(t);t.isRenderTargetTexture===!1&&t.version>0&&a.__version!==t.version?le(a,t,i):n.bindTexture(e.TEXTURE_3D,a.__webglTexture,e.TEXTURE0+i)},this.setTextureCube=ne,this.rebindTextures=function(t,n,i){let a=r.get(t);n!==void 0&&de(a.__webglFramebuffer,t,t.texture,e.COLOR_ATTACHMENT0,e.TEXTURE_2D,0),i!==void 0&&me(t)},this.setupRenderTarget=function(t){let i=t.texture,s=r.get(t),c=r.get(i);t.addEventListener(`dispose`,O),T(t);let l=t.textures,u=t.isWebGLCubeRenderTarget===!0,d=l.length>1;if(d||(c.__webglTexture===void 0&&(c.__webglTexture=e.createTexture()),c.__version=i.version,o.memory.textures++),u){s.__webglFramebuffer=[];for(let t=0;t<6;t++)if(i.mipmaps.length>0){s.__webglFramebuffer[t]=[];for(let n=0;n<i.mipmaps.length;n++)s.__webglFramebuffer[t][n]=e.createFramebuffer()}else s.__webglFramebuffer[t]=e.createFramebuffer()}else{if(i.mipmaps.length>0){s.__webglFramebuffer=[];for(let t=0;t<i.mipmaps.length;t++)s.__webglFramebuffer[t]=e.createFramebuffer()}else s.__webglFramebuffer=e.createFramebuffer();if(d)for(let t=0,n=l.length;t<n;t++){let n=r.get(l[t]);n.__webglTexture===void 0&&(n.__webglTexture=e.createTexture(),o.memory.textures++)}if(t.samples>0&&_e(t)===!1){s.__webglMultisampledFramebuffer=e.createFramebuffer(),s.__webglColorRenderbuffer=[],n.bindFramebuffer(e.FRAMEBUFFER,s.__webglMultisampledFramebuffer);for(let n=0;n<l.length;n++){let r=l[n];s.__webglColorRenderbuffer[n]=e.createRenderbuffer(),e.bindRenderbuffer(e.RENDERBUFFER,s.__webglColorRenderbuffer[n]);let i=a.convert(r.format,r.colorSpace),o=a.convert(r.type),c=S(r.internalFormat,i,o,r.normalized,r.colorSpace,t.isXRRenderTarget===!0),u=ge(t);e.renderbufferStorageMultisample(e.RENDERBUFFER,u,c,t.width,t.height),e.framebufferRenderbuffer(e.FRAMEBUFFER,e.COLOR_ATTACHMENT0+n,e.RENDERBUFFER,s.__webglColorRenderbuffer[n])}e.bindRenderbuffer(e.RENDERBUFFER,null),t.depthBuffer&&(s.__webglDepthRenderbuffer=e.createRenderbuffer(),fe(s.__webglDepthRenderbuffer,t,!0)),n.bindFramebuffer(e.FRAMEBUFFER,null)}}if(u){n.bindTexture(e.TEXTURE_CUBE_MAP,c.__webglTexture),oe(e.TEXTURE_CUBE_MAP,i);for(let n=0;n<6;n++)if(i.mipmaps.length>0)for(let r=0;r<i.mipmaps.length;r++)de(s.__webglFramebuffer[n][r],t,i,e.COLOR_ATTACHMENT0,e.TEXTURE_CUBE_MAP_POSITIVE_X+n,r);else de(s.__webglFramebuffer[n],t,i,e.COLOR_ATTACHMENT0,e.TEXTURE_CUBE_MAP_POSITIVE_X+n,0);y(i)?b(e.TEXTURE_CUBE_MAP):i.mipmaps.length>0&&e.texParameteri(e.TEXTURE_CUBE_MAP,e.TEXTURE_MAX_LEVEL,i.mipmaps.length-1),n.unbindTexture()}else if(d){for(let i=0,a=l.length;i<a;i++){let a=l[i],o=r.get(a),c=e.TEXTURE_2D;(t.isWebGL3DRenderTarget||t.isWebGLArrayRenderTarget)&&(c=t.isWebGL3DRenderTarget?e.TEXTURE_3D:e.TEXTURE_2D_ARRAY),n.bindTexture(c,o.__webglTexture),oe(c,a),de(s.__webglFramebuffer,t,a,e.COLOR_ATTACHMENT0+i,c,0),y(a)&&b(c)}n.unbindTexture()}else{let r=e.TEXTURE_2D;if((t.isWebGL3DRenderTarget||t.isWebGLArrayRenderTarget)&&(r=t.isWebGL3DRenderTarget?e.TEXTURE_3D:e.TEXTURE_2D_ARRAY),n.bindTexture(r,c.__webglTexture),oe(r,i),i.mipmaps.length>0)for(let n=0;n<i.mipmaps.length;n++)de(s.__webglFramebuffer[n],t,i,e.COLOR_ATTACHMENT0,r,n);else de(s.__webglFramebuffer,t,i,e.COLOR_ATTACHMENT0,r,0);y(i)?b(r):i.mipmaps.length>0&&e.texParameteri(r,e.TEXTURE_MAX_LEVEL,i.mipmaps.length-1),n.unbindTexture()}t.depthBuffer&&me(t)},this.updateRenderTargetMipmap=function(e){let t=e.textures;for(let i=0,a=t.length;i<a;i++){let a=t[i];if(y(a)&&a.mipmapsAutoUpdate===!0){let t=x(e),i=r.get(a).__webglTexture;n.bindTexture(t,i),b(t),n.unbindTexture()}}},this.updateMultisampleRenderTarget=function(t){if(t.samples>0){if(_e(t)===!1){let i=t.textures,a=t.width,o=t.height,s=e.COLOR_BUFFER_BIT,l=t.stencilBuffer?e.DEPTH_STENCIL_ATTACHMENT:e.DEPTH_ATTACHMENT,u=r.get(t),d=i.length>1;if(d)for(let t=0;t<i.length;t++)n.bindFramebuffer(e.FRAMEBUFFER,u.__webglMultisampledFramebuffer),e.framebufferRenderbuffer(e.FRAMEBUFFER,e.COLOR_ATTACHMENT0+t,e.RENDERBUFFER,null),n.bindFramebuffer(e.FRAMEBUFFER,u.__webglFramebuffer),e.framebufferTexture2D(e.DRAW_FRAMEBUFFER,e.COLOR_ATTACHMENT0+t,e.TEXTURE_2D,null,0);n.bindFramebuffer(e.READ_FRAMEBUFFER,u.__webglMultisampledFramebuffer),t.texture.mipmaps.length>0?n.bindFramebuffer(e.DRAW_FRAMEBUFFER,u.__webglFramebuffer[0]):n.bindFramebuffer(e.DRAW_FRAMEBUFFER,u.__webglFramebuffer);for(let n=0;n<i.length;n++){if(t.resolveDepthBuffer&&(t.depthBuffer&&(s|=e.DEPTH_BUFFER_BIT),t.stencilBuffer&&t.resolveStencilBuffer&&(s|=e.STENCIL_BUFFER_BIT)),d){e.framebufferRenderbuffer(e.READ_FRAMEBUFFER,e.COLOR_ATTACHMENT0,e.RENDERBUFFER,u.__webglColorRenderbuffer[n]);let t=r.get(i[n]).__webglTexture;e.framebufferTexture2D(e.DRAW_FRAMEBUFFER,e.COLOR_ATTACHMENT0,e.TEXTURE_2D,t,0)}e.blitFramebuffer(0,0,a,o,0,0,a,o,s,e.NEAREST),c===!0&&(he.length=0,he.push(e.COLOR_ATTACHMENT0+n),t.depthBuffer&&t.storeMultisampledDepthBuffer===!1&&he.push(l),e.invalidateFramebuffer(e.READ_FRAMEBUFFER,he))}if(n.bindFramebuffer(e.READ_FRAMEBUFFER,null),n.bindFramebuffer(e.DRAW_FRAMEBUFFER,null),d)for(let t=0;t<i.length;t++){n.bindFramebuffer(e.FRAMEBUFFER,u.__webglMultisampledFramebuffer),e.framebufferRenderbuffer(e.FRAMEBUFFER,e.COLOR_ATTACHMENT0+t,e.RENDERBUFFER,u.__webglColorRenderbuffer[t]);let a=r.get(i[t]).__webglTexture;n.bindFramebuffer(e.FRAMEBUFFER,u.__webglFramebuffer),e.framebufferTexture2D(e.DRAW_FRAMEBUFFER,e.COLOR_ATTACHMENT0+t,e.TEXTURE_2D,a,0)}n.bindFramebuffer(e.DRAW_FRAMEBUFFER,u.__webglMultisampledFramebuffer)}else if(t.depthBuffer&&t.storeMultisampledDepthBuffer===!1&&c){let n=t.stencilBuffer?e.DEPTH_STENCIL_ATTACHMENT:e.DEPTH_ATTACHMENT;e.invalidateFramebuffer(e.DRAW_FRAMEBUFFER,[n])}}},this.setupDepthRenderbuffer=me,this.setupFrameBufferTexture=de,this.useMultisampledRTT=_e,this.dispose=function(){for(let e of m){let t=e.deref();t!==void 0&&(t.isRenderTarget===!0?A(t):k(t))}m.clear(),d.clear()}}function p3(e,t){return{convert:function(n,r=``){let i,a=eo.getTransfer(r);if(n===1009)return e.UNSIGNED_BYTE;if(n===1017)return e.UNSIGNED_SHORT_4_4_4_4;if(n===1018)return e.UNSIGNED_SHORT_5_5_5_1;if(n===35902)return e.UNSIGNED_INT_5_9_9_9_REV;if(n===35899)return e.UNSIGNED_INT_10F_11F_11F_REV;if(n===1010)return e.BYTE;if(n===1011)return e.SHORT;if(n===1012)return e.UNSIGNED_SHORT;if(n===1013)return e.INT;if(n===1014)return e.UNSIGNED_INT;if(n===1015)return e.FLOAT;if(n===1016)return e.HALF_FLOAT;if(n===1021)return e.ALPHA;if(n===1022)return e.RGB;if(n===1023)return e.RGBA;if(n===1026)return e.DEPTH_COMPONENT;if(n===1027)return e.DEPTH_STENCIL;if(n===1028)return e.RED;if(n===1029)return e.RED_INTEGER;if(n===1030)return e.RG;if(n===1031)return e.RG_INTEGER;if(n===1033)return e.RGBA_INTEGER;if(n===33776||n===33777||n===33778||n===33779){if(a===`srgb`){if((i=t.get(`WEBGL_compressed_texture_s3tc_srgb`))!==null){if(n===33776)return i.COMPRESSED_SRGB_S3TC_DXT1_EXT;if(n===33777)return i.COMPRESSED_SRGB_ALPHA_S3TC_DXT1_EXT;if(n===33778)return i.COMPRESSED_SRGB_ALPHA_S3TC_DXT3_EXT;if(n===33779)return i.COMPRESSED_SRGB_ALPHA_S3TC_DXT5_EXT}else return null}else if((i=t.get(`WEBGL_compressed_texture_s3tc`))!==null){if(n===33776)return i.COMPRESSED_RGB_S3TC_DXT1_EXT;if(n===33777)return i.COMPRESSED_RGBA_S3TC_DXT1_EXT;if(n===33778)return i.COMPRESSED_RGBA_S3TC_DXT3_EXT;if(n===33779)return i.COMPRESSED_RGBA_S3TC_DXT5_EXT}else return null}if(n===35840||n===35841||n===35842||n===35843){if((i=t.get(`WEBGL_compressed_texture_pvrtc`))!==null){if(n===35840)return i.COMPRESSED_RGB_PVRTC_4BPPV1_IMG;if(n===35841)return i.COMPRESSED_RGB_PVRTC_2BPPV1_IMG;if(n===35842)return i.COMPRESSED_RGBA_PVRTC_4BPPV1_IMG;if(n===35843)return i.COMPRESSED_RGBA_PVRTC_2BPPV1_IMG}else return null}if(n===36196||n===37492||n===37496||n===37488||n===37489||n===37490||n===37491){if((i=t.get(`WEBGL_compressed_texture_etc`))!==null){if(n===36196||n===37492)return a===`srgb`?i.COMPRESSED_SRGB8_ETC2:i.COMPRESSED_RGB8_ETC2;if(n===37496)return a===`srgb`?i.COMPRESSED_SRGB8_ALPHA8_ETC2_EAC:i.COMPRESSED_RGBA8_ETC2_EAC;if(n===37488)return i.COMPRESSED_R11_EAC;if(n===37489)return i.COMPRESSED_SIGNED_R11_EAC;if(n===37490)return i.COMPRESSED_RG11_EAC;if(n===37491)return i.COMPRESSED_SIGNED_RG11_EAC}else return null}if(n===37808||n===37809||n===37810||n===37811||n===37812||n===37813||n===37814||n===37815||n===37816||n===37817||n===37818||n===37819||n===37820||n===37821){if((i=t.get(`WEBGL_compressed_texture_astc`))!==null){if(n===37808)return a===`srgb`?i.COMPRESSED_SRGB8_ALPHA8_ASTC_4x4_KHR:i.COMPRESSED_RGBA_ASTC_4x4_KHR;if(n===37809)return a===`srgb`?i.COMPRESSED_SRGB8_ALPHA8_ASTC_5x4_KHR:i.COMPRESSED_RGBA_ASTC_5x4_KHR;if(n===37810)return a===`srgb`?i.COMPRESSED_SRGB8_ALPHA8_ASTC_5x5_KHR:i.COMPRESSED_RGBA_ASTC_5x5_KHR;if(n===37811)return a===`srgb`?i.COMPRESSED_SRGB8_ALPHA8_ASTC_6x5_KHR:i.COMPRESSED_RGBA_ASTC_6x5_KHR;if(n===37812)return a===`srgb`?i.COMPRESSED_SRGB8_ALPHA8_ASTC_6x6_KHR:i.COMPRESSED_RGBA_ASTC_6x6_KHR;if(n===37813)return a===`srgb`?i.COMPRESSED_SRGB8_ALPHA8_ASTC_8x5_KHR:i.COMPRESSED_RGBA_ASTC_8x5_KHR;if(n===37814)return a===`srgb`?i.COMPRESSED_SRGB8_ALPHA8_ASTC_8x6_KHR:i.COMPRESSED_RGBA_ASTC_8x6_KHR;if(n===37815)return a===`srgb`?i.COMPRESSED_SRGB8_ALPHA8_ASTC_8x8_KHR:i.COMPRESSED_RGBA_ASTC_8x8_KHR;if(n===37816)return a===`srgb`?i.COMPRESSED_SRGB8_ALPHA8_ASTC_10x5_KHR:i.COMPRESSED_RGBA_ASTC_10x5_KHR;if(n===37817)return a===`srgb`?i.COMPRESSED_SRGB8_ALPHA8_ASTC_10x6_KHR:i.COMPRESSED_RGBA_ASTC_10x6_KHR;if(n===37818)return a===`srgb`?i.COMPRESSED_SRGB8_ALPHA8_ASTC_10x8_KHR:i.COMPRESSED_RGBA_ASTC_10x8_KHR;if(n===37819)return a===`srgb`?i.COMPRESSED_SRGB8_ALPHA8_ASTC_10x10_KHR:i.COMPRESSED_RGBA_ASTC_10x10_KHR;if(n===37820)return a===`srgb`?i.COMPRESSED_SRGB8_ALPHA8_ASTC_12x10_KHR:i.COMPRESSED_RGBA_ASTC_12x10_KHR;if(n===37821)return a===`srgb`?i.COMPRESSED_SRGB8_ALPHA8_ASTC_12x12_KHR:i.COMPRESSED_RGBA_ASTC_12x12_KHR}else return null}if(n===36492||n===36494||n===36495){if((i=t.get(`EXT_texture_compression_bptc`))!==null){if(n===36492)return a===`srgb`?i.COMPRESSED_SRGB_ALPHA_BPTC_UNORM_EXT:i.COMPRESSED_RGBA_BPTC_UNORM_EXT;if(n===36494)return i.COMPRESSED_RGB_BPTC_SIGNED_FLOAT_EXT;if(n===36495)return i.COMPRESSED_RGB_BPTC_UNSIGNED_FLOAT_EXT}else return null}if(n===36283||n===36284||n===36285||n===36286){if((i=t.get(`EXT_texture_compression_rgtc`))!==null){if(n===36283)return i.COMPRESSED_RED_RGTC1_EXT;if(n===36284)return i.COMPRESSED_SIGNED_RED_RGTC1_EXT;if(n===36285)return i.COMPRESSED_RED_GREEN_RGTC2_EXT;if(n===36286)return i.COMPRESSED_SIGNED_RED_GREEN_RGTC2_EXT}else return null}return n===1020?e.UNSIGNED_INT_24_8:e[n]===void 0?null:e[n]}}}var m3=`
void main() {

	gl_Position = vec4( position, 1.0 );

}`,h3=`
uniform sampler2DArray depthColor;
uniform float depthWidth;
uniform float depthHeight;

void main() {

	vec2 coord = vec2( gl_FragCoord.x / depthWidth, gl_FragCoord.y / depthHeight );

	if ( coord.x >= 1.0 ) {

		gl_FragDepth = texture( depthColor, vec3( coord.x - 1.0, coord.y, 1 ) ).r;

	} else {

		gl_FragDepth = texture( depthColor, vec3( coord.x, coord.y, 0 ) ).r;

	}

}`,g3=class{constructor(){this.texture=null,this.mesh=null,this.depthNear=0,this.depthFar=0}init(e,t){if(this.texture===null){let n=new fp(e.texture);(e.depthNear!==t.depthNear||e.depthFar!==t.depthFar)&&(this.depthNear=e.depthNear,this.depthFar=e.depthFar),this.texture=n}}getMesh(e){if(this.texture!==null&&this.mesh===null){let t=e.cameras[0].viewport,n=new pg({vertexShader:m3,fragmentShader:h3,uniforms:{depthColor:{value:this.texture},depthWidth:{value:t.z},depthHeight:{value:t.w}}});this.mesh=new xd(new Eh(20,20),n)}return this.mesh}reset(){this.texture=null,this.mesh=null}getDepthTexture(){return this.texture}},_3=class extends la{constructor(e,t){super();let n=this,r=null,i=1,a=null,o=`local-floor`,s=1,c=null,l=null,u=null,d=null,f=null,p=null,m=typeof XRWebGLBinding<`u`,h=new g3,g={},_=t.getContextAttributes(),v=null,y=null,b=[],x=[],S=new V,C=null,w=null,T=new T_;T.viewport=new fo;let E=new T_;E.viewport=new fo;let D=[T,E],O=new a1,k=null,A=null;this.cameraAutoUpdate=!0,this.enabled=!1,this.isPresenting=!1,this.getController=function(e){let t=b[e];return t===void 0&&(t=new xs,b[e]=t),t.getTargetRaySpace()},this.getControllerGrip=function(e){let t=b[e];return t===void 0&&(t=new xs,b[e]=t),t.getGripSpace()},this.getHand=function(e){let t=b[e];return t===void 0&&(t=new xs,b[e]=t),t.getHandSpace()};function j(e){let t=x.indexOf(e.inputSource);if(t===-1)return;let n=b[t];n!==void 0&&(n.update(e.inputSource,e.frame,c||a),n.dispatchEvent({type:e.type,data:e.inputSource}))}function ee(){r.removeEventListener(`select`,j),r.removeEventListener(`selectstart`,j),r.removeEventListener(`selectend`,j),r.removeEventListener(`squeeze`,j),r.removeEventListener(`squeezestart`,j),r.removeEventListener(`squeezeend`,j),r.removeEventListener(`end`,ee),r.removeEventListener(`inputsourceschange`,M);for(let e=0;e<b.length;e++){let t=x[e];t!==null&&(x[e]=null,b[e].disconnect(t))}k=null,A=null,h.reset();for(let e in g)delete g[e];if(e.setRenderTarget(v),f=null,d=null,u=null,r=null,y=null,ne.stop(),n.isPresenting=!1,e.setPixelRatio(C),e.setSize(S.width,S.height,!1),w!==null){let e=w.camera;e.fov=w.fov,e.zoom=w.zoom,e.updateProjectionMatrix(),w=null}n.dispatchEvent({type:`sessionend`})}this.setFramebufferScaleFactor=function(e){i=e,n.isPresenting===!0&&z(`WebXRManager: Cannot change framebuffer scale while presenting.`)},this.setReferenceSpaceType=function(e){o=e,n.isPresenting===!0&&z(`WebXRManager: Cannot change reference space type while presenting.`)},this.getReferenceSpace=function(){return c||a},this.setReferenceSpace=function(e){c=e},this.getBaseLayer=function(){return d===null?f:d},this.getBinding=function(){return u===null&&m&&(u=new XRWebGLBinding(r,t)),u},this.getFrame=function(){return p},this.getSession=function(){return r},this.setSession=async function(l){if((r=l)!==null){if(v=e.getRenderTarget(),r.addEventListener(`select`,j),r.addEventListener(`selectstart`,j),r.addEventListener(`selectend`,j),r.addEventListener(`squeeze`,j),r.addEventListener(`squeezestart`,j),r.addEventListener(`squeezeend`,j),r.addEventListener(`end`,ee),r.addEventListener(`inputsourceschange`,M),_.xrCompatible!==!0&&await t.makeXRCompatible(),C=e.getPixelRatio(),e.getSize(S),m&&`createProjectionLayer`in XRWebGLBinding.prototype){let n=null,a=null,o=null;_.depth&&(o=_.stencil?t.DEPTH24_STENCIL8:t.DEPTH_COMPONENT24,n=_.stencil?xn:bn,a=_.stencil?mn:ln);let s={colorFormat:t.RGBA8,depthFormat:o,scaleFactor:i};u=this.getBinding(),d=u.createProjectionLayer(s),r.updateRenderState({layers:[d]}),e.setPixelRatio(1),e.setSize(d.textureWidth,d.textureHeight,!1),y=new mo(d.textureWidth,d.textureHeight,{format:yn,type:rn,depthTexture:new up(d.textureWidth,d.textureHeight,a,void 0,void 0,void 0,void 0,void 0,void 0,n),stencilBuffer:_.stencil,colorSpace:e.outputColorSpace,samples:_.antialias?4:0,resolveDepthBuffer:d.ignoreDepthValues===!1,resolveStencilBuffer:d.ignoreDepthValues===!1,storeMultisampledDepthBuffer:d.ignoreDepthValues===!1,storeMultisampledStencilBuffer:d.ignoreDepthValues===!1})}else{let n={antialias:_.antialias,alpha:!0,depth:_.depth,stencil:_.stencil,framebufferScaleFactor:i};f=new XRWebGLLayer(r,t,n),r.updateRenderState({baseLayer:f}),e.setPixelRatio(1),e.setSize(f.framebufferWidth,f.framebufferHeight,!1),y=new mo(f.framebufferWidth,f.framebufferHeight,{format:yn,type:rn,colorSpace:e.outputColorSpace,stencilBuffer:_.stencil,resolveDepthBuffer:f.ignoreDepthValues===!1,resolveStencilBuffer:f.ignoreDepthValues===!1,storeMultisampledDepthBuffer:f.ignoreDepthValues===!1,storeMultisampledStencilBuffer:f.ignoreDepthValues===!1})}y.isXRRenderTarget=!0,this.setFoveation(s),c=null,a=await r.requestReferenceSpace(o),ne.setContext(r),ne.start(),n.isPresenting=!0,n.dispatchEvent({type:`sessionstart`})}},this.getEnvironmentBlendMode=function(){if(r!==null)return r.environmentBlendMode},this.getDepthTexture=function(){return h.getDepthTexture()};function M(e){for(let t=0;t<e.removed.length;t++){let n=e.removed[t],r=x.indexOf(n);r>=0&&(x[r]=null,b[r].disconnect(n))}for(let t=0;t<e.added.length;t++){let n=e.added[t],r=x.indexOf(n);if(r===-1){for(let e=0;e<b.length;e++)if(e>=x.length){x.push(n),r=e;break}else if(x[e]===null){x[e]=n,r=e;break}if(r===-1)break}let i=b[r];i&&i.connect(n)}}function N(e,t){t===null?e.matrixWorld.copy(e.matrix):e.matrixWorld.multiplyMatrices(t.matrixWorld,e.matrix),e.matrixWorldInverse.copy(e.matrixWorld).invert()}this.updateCamera=function(e){if(r===null)return;let t=e.near,n=e.far;h.texture!==null&&(h.depthNear>0&&(t=h.depthNear),h.depthFar>0&&(n=h.depthFar)),O.near=E.near=T.near=t,O.far=E.far=T.far=n,(k!==O.near||A!==O.far)&&(r.updateRenderState({depthNear:O.near,depthFar:O.far}),k=O.near,A=O.far),O.layers.mask=e.layers.mask|6,T.layers.mask=O.layers.mask&-5,E.layers.mask=O.layers.mask&-3;let i=e.parent,a=O.cameras;N(O,i);for(let e=0;e<a.length;e++)N(a[e],i);O.projectionMatrix.copy(T.projectionMatrix),O.projectionMatrixInverse.copy(T.projectionMatrixInverse),w===null&&e.isPerspectiveCamera&&(w={camera:e,fov:e.fov,zoom:e.zoom}),te(e,O,i)};function te(e,t,n){n===null?e.matrix.copy(t.matrixWorld):(e.matrix.copy(n.matrixWorld),e.matrix.invert(),e.matrix.multiply(t.matrixWorld)),e.matrix.decompose(e.position,e.quaternion,e.scale),e.updateMatrixWorld(!0),e.projectionMatrix.copy(t.projectionMatrix),e.projectionMatrixInverse.copy(t.projectionMatrixInverse),e.isPerspectiveCamera&&(e.fov=fa*2*Math.atan(1/e.projectionMatrix.elements[5]),e.zoom=1)}this.getCamera=function(){return O},this.getFoveation=function(){if(d!==null||f!==null)return s},this.setFoveation=function(e){s=e,d!==null&&(d.fixedFoveation=e),f!==null&&f.fixedFoveation!==void 0&&(f.fixedFoveation=e)},this.hasDepthSensing=function(){return h.texture!==null},this.getDepthSensingMesh=function(){return h.getMesh(O)},this.getCameraTexture=function(e){return g[e]};let P=null,ne=new v1;ne.setAnimationLoop(function(t,i){if(l=i.getViewerPose(c||a),p=i,l!==null){let t=l.views;f!==null&&(e.setRenderTargetFramebuffer(y,f.framebuffer),e.setRenderTarget(y));let i=!1;t.length!==O.cameras.length&&(O.cameras.length=0,i=!0);for(let n=0;n<t.length;n++){let r=t[n],a=null;if(f!==null)a=f.getViewport(r);else{let t=u.getViewSubImage(d,r);a=t.viewport,n===0&&(e.setRenderTargetTextures(y,t.colorTexture,t.depthStencilTexture),e.setRenderTarget(y))}let o=D[n];o===void 0&&(o=new T_,o.layers.enable(n),o.viewport=new fo,D[n]=o),o.matrix.fromArray(r.transform.matrix),o.matrix.decompose(o.position,o.quaternion,o.scale),o.projectionMatrix.fromArray(r.projectionMatrix),o.projectionMatrixInverse.copy(o.projectionMatrix).invert(),o.viewport.set(a.x,a.y,a.width,a.height),n===0&&(O.matrix.copy(o.matrix),O.matrix.decompose(O.position,O.quaternion,O.scale)),i===!0&&O.cameras.push(o)}let a=r.enabledFeatures;if(a&&a.includes(`depth-sensing`)&&r.depthUsage==`gpu-optimized`&&m){u=n.getBinding();let e=u.getDepthInformation(t[0]);e&&e.isValid&&e.texture&&h.init(e,r.renderState)}if(a&&a.includes(`camera-access`)&&m){e.state.unbindTexture(),u=n.getBinding();for(let e=0;e<t.length;e++){let n=t[e].camera;if(n){let e=g[n];e||(e=new fp,g[n]=e);let t=u.getCameraImage(n);e.sourceTexture=t}}}}for(let e=0;e<b.length;e++){let t=x[e],n=b[e];t!==null&&n!==void 0&&n.update(t,i,c||a)}P&&P(t,i),i.detectedPlanes&&n.dispatchEvent({type:`planesdetected`,data:i}),p=null}),this.setAnimationLoop=function(e){P=e},this.dispose=function(){}}},v3=new W,y3=new U;y3.set(-1,0,0,0,1,0,0,0,1);function b3(e,t){function n(e,t){e.matrixAutoUpdate===!0&&e.updateMatrix(),t.value.copy(e.matrix)}function r(e,r){e.opacity.value=r.opacity,r.color&&e.diffuse.value.copy(r.color),r.emissive&&e.emissive.value.copy(r.emissive).multiplyScalar(r.emissiveIntensity),r.map&&(e.map.value=r.map,n(r.map,e.mapTransform)),r.alphaMap&&(e.alphaMap.value=r.alphaMap,n(r.alphaMap,e.alphaMapTransform)),r.bumpMap&&(e.bumpMap.value=r.bumpMap,n(r.bumpMap,e.bumpMapTransform),e.bumpScale.value=r.bumpScale,r.side===1&&(e.bumpScale.value*=-1)),r.normalMap&&(e.normalMap.value=r.normalMap,n(r.normalMap,e.normalMapTransform),e.normalScale.value.copy(r.normalScale),r.side===1&&e.normalScale.value.negate()),r.displacementMap&&(e.displacementMap.value=r.displacementMap,n(r.displacementMap,e.displacementMapTransform),e.displacementScale.value=r.displacementScale,e.displacementBias.value=r.displacementBias),r.emissiveMap&&(e.emissiveMap.value=r.emissiveMap,n(r.emissiveMap,e.emissiveMapTransform)),r.specularMap&&(e.specularMap.value=r.specularMap,n(r.specularMap,e.specularMapTransform)),r.alphaTest>0&&(e.alphaTest.value=r.alphaTest);let i=t.get(r),a=i.envMap,o=i.envMapRotation;a&&(e.envMap.value=a,e.envMapRotation.value.setFromMatrix4(v3.makeRotationFromEuler(o)).transpose(),a.isCubeTexture&&a.isRenderTargetTexture===!1&&e.envMapRotation.value.premultiply(y3),e.reflectivity.value=r.reflectivity,e.ior.value=r.ior,e.refractionRatio.value=r.refractionRatio),r.lightMap&&(e.lightMap.value=r.lightMap,e.lightMapIntensity.value=r.lightMapIntensity,n(r.lightMap,e.lightMapTransform)),r.aoMap&&(e.aoMap.value=r.aoMap,e.aoMapIntensity.value=r.aoMapIntensity,n(r.aoMap,e.aoMapTransform))}function i(e,t,r,i){e.diffuse.value.copy(t.color),e.opacity.value=t.opacity,e.size.value=t.size*r,e.scale.value=i*.5,t.map&&(e.map.value=t.map,n(t.map,e.uvTransform)),t.alphaMap&&(e.alphaMap.value=t.alphaMap,n(t.alphaMap,e.alphaMapTransform)),t.alphaTest>0&&(e.alphaTest.value=t.alphaTest)}function a(e,t){e.diffuse.value.copy(t.color),e.opacity.value=t.opacity,e.rotation.value=t.rotation,t.map&&(e.map.value=t.map,n(t.map,e.mapTransform)),t.alphaMap&&(e.alphaMap.value=t.alphaMap,n(t.alphaMap,e.alphaMapTransform)),t.alphaTest>0&&(e.alphaTest.value=t.alphaTest)}function o(e,t){e.metalness.value=t.metalness,t.metalnessMap&&(e.metalnessMap.value=t.metalnessMap,n(t.metalnessMap,e.metalnessMapTransform)),e.roughness.value=t.roughness,t.roughnessMap&&(e.roughnessMap.value=t.roughnessMap,n(t.roughnessMap,e.roughnessMapTransform)),t.envMap&&(e.envMapIntensity.value=t.envMapIntensity)}function s(e,t,r){e.ior.value=t.ior,t.diffuseRoughness>0&&(e.diffuseRoughness.value=t.diffuseRoughness,t.diffuseRoughnessMap&&(e.diffuseRoughnessMap.value=t.diffuseRoughnessMap,n(t.diffuseRoughnessMap,e.diffuseRoughnessMapTransform))),t.sheen>0&&(e.sheenColor.value.copy(t.sheenColor).multiplyScalar(t.sheen),e.sheenRoughness.value=t.sheenRoughness,t.sheenColorMap&&(e.sheenColorMap.value=t.sheenColorMap,n(t.sheenColorMap,e.sheenColorMapTransform)),t.sheenRoughnessMap&&(e.sheenRoughnessMap.value=t.sheenRoughnessMap,n(t.sheenRoughnessMap,e.sheenRoughnessMapTransform))),t.clearcoat>0&&(e.clearcoat.value=t.clearcoat,e.clearcoatRoughness.value=t.clearcoatRoughness,t.clearcoatMap&&(e.clearcoatMap.value=t.clearcoatMap,n(t.clearcoatMap,e.clearcoatMapTransform)),t.clearcoatRoughnessMap&&(e.clearcoatRoughnessMap.value=t.clearcoatRoughnessMap,n(t.clearcoatRoughnessMap,e.clearcoatRoughnessMapTransform)),t.clearcoatNormalMap&&(e.clearcoatNormalMap.value=t.clearcoatNormalMap,n(t.clearcoatNormalMap,e.clearcoatNormalMapTransform),e.clearcoatNormalScale.value.copy(t.clearcoatNormalScale),t.side===1&&e.clearcoatNormalScale.value.negate())),t.dispersion>0&&(e.dispersion.value=t.dispersion),t.retroreflectivity>0&&(e.retroreflectivity.value=t.retroreflectivity),t.iridescence>0&&(e.iridescence.value=t.iridescence,e.iridescenceIOR.value=t.iridescenceIOR,e.iridescenceThicknessMinimum.value=t.iridescenceThicknessMinimum,e.iridescenceThicknessMaximum.value=t.iridescenceThicknessMaximum,t.iridescenceMap&&(e.iridescenceMap.value=t.iridescenceMap,n(t.iridescenceMap,e.iridescenceMapTransform)),t.iridescenceThicknessMap&&(e.iridescenceThicknessMap.value=t.iridescenceThicknessMap,n(t.iridescenceThicknessMap,e.iridescenceThicknessMapTransform))),t.transmission>0&&(e.transmission.value=t.transmission,e.transmissionSamplerMap.value=r.texture,e.transmissionSamplerSize.value.set(r.width,r.height),t.transmissionMap&&(e.transmissionMap.value=t.transmissionMap,n(t.transmissionMap,e.transmissionMapTransform)),e.thickness.value=t.thickness,t.thicknessMap&&(e.thicknessMap.value=t.thicknessMap,n(t.thicknessMap,e.thicknessMapTransform)),e.attenuationDistance.value=t.attenuationDistance,e.attenuationColor.value.copy(t.attenuationColor)),t.anisotropy>0&&(e.anisotropyVector.value.set(t.anisotropy*Math.cos(t.anisotropyRotation),t.anisotropy*Math.sin(t.anisotropyRotation)),t.anisotropyMap&&(e.anisotropyMap.value=t.anisotropyMap,n(t.anisotropyMap,e.anisotropyMapTransform))),e.specularIntensity.value=t.specularIntensity,e.specularColor.value.copy(t.specularColor),t.specularColorMap&&(e.specularColorMap.value=t.specularColorMap,n(t.specularColorMap,e.specularColorMapTransform)),t.specularIntensityMap&&(e.specularIntensityMap.value=t.specularIntensityMap,n(t.specularIntensityMap,e.specularIntensityMapTransform))}return{refreshFogUniforms:function(t,n){n.color.getRGB(t.fogColor.value,lg(e)),n.isFog?(t.fogNear.value=n.near,t.fogFar.value=n.far):n.isFogExp2&&(t.fogDensity.value=n.density)},refreshMaterialUniforms:function(e,c,l,u,d){c.isNodeMaterial?c.uniformsNeedUpdate=!1:c.isMeshBasicMaterial?r(e,c):c.isMeshLambertMaterial?(r(e,c),c.envMap&&(e.envMapIntensity.value=c.envMapIntensity)):c.isMeshToonMaterial?(r(e,c),function(e,t){t.gradientMap&&(e.gradientMap.value=t.gradientMap)}(e,c)):c.isMeshPhongMaterial?(r(e,c),function(e,t){e.specular.value.copy(t.specular),e.shininess.value=Math.max(t.shininess,1e-4)}(e,c),c.envMap&&(e.envMapIntensity.value=c.envMapIntensity)):c.isMeshStandardMaterial?(r(e,c),o(e,c),c.isMeshPhysicalMaterial&&s(e,c,d)):c.isMeshMatcapMaterial?(r(e,c),function(e,t){t.matcap&&(e.matcap.value=t.matcap)}(e,c)):c.isMeshDepthMaterial?r(e,c):c.isMeshDistanceMaterial?(r(e,c),function(e,n){let r=t.get(n).light;e.referencePosition.value.setFromMatrixPosition(r.matrixWorld),e.nearDistance.value=r.shadow.camera.near,e.farDistance.value=r.shadow.camera.far}(e,c)):c.isMeshNormalMaterial?r(e,c):c.isLineBasicMaterial?(function(e,t){e.diffuse.value.copy(t.color),e.opacity.value=t.opacity,t.map&&(e.map.value=t.map,n(t.map,e.mapTransform))}(e,c),c.isLineDashedMaterial&&function(e,t){e.dashSize.value=t.dashSize,e.totalSize.value=t.dashSize+t.gapSize,e.scale.value=t.scale}(e,c)):c.isPointsMaterial?i(e,c,l,u):c.isSpriteMaterial?a(e,c):c.isShadowMaterial?(e.color.value.copy(c.color),e.opacity.value=c.opacity):c.isShaderMaterial&&(c.uniformsNeedUpdate=!1)}}}function x3(e,t,n,r){let i={},a={};function o(t){let n=i[t.id],r=t.uniforms,a=t.__cache;e.bindBuffer(e.UNIFORM_BUFFER,n);for(let e=0,t=r.length;e<t;e++){let t=r[e];if(Array.isArray(t))for(let n=0,r=t.length;n<r;n++)s(t[n],e,n,a);else s(t,e,0,a)}e.bindBuffer(e.UNIFORM_BUFFER,null)}function s(t,n,r,i){if(l(t,n,r,i)===!0){let n=t.__offset,r=t.value;if(Array.isArray(r)){let e=0;for(let n=0;n<r.length;n++){let i=r[n],a=f(i,!0);c(i,t.__data,e),e+=a.storage/Float32Array.BYTES_PER_ELEMENT}}else c(r,t.__data,0);e.bufferSubData(e.UNIFORM_BUFFER,n,t.__data)}}function c(e,t,n){typeof e==`number`||typeof e==`boolean`?t[n]=e:e.isMatrix3?(t[n]=e.elements[0],t[n+1]=e.elements[1],t[n+2]=e.elements[2],t[n+3]=0,t[n+4]=e.elements[3],t[n+5]=e.elements[4],t[n+6]=e.elements[5],t[n+7]=0,t[n+8]=e.elements[6],t[n+9]=e.elements[7],t[n+10]=e.elements[8],t[n+11]=0):ArrayBuffer.isView(e)?t.set(e.subarray(0,t.length-n),n):e.toArray(t,n)}function l(e,t,n,r){let i=e.value,a=t+`_`+n;if(Array.isArray(i)){r[a]===void 0&&(r[a]=[]);let e=r[a],t=!1;for(let n=0;n<i.length;n++)u(i[n],e,n)===!0&&(t=!0);return t}return u(i,r,a)}function u(e,t,n){if(t[n]===void 0)return t[n]=typeof e==`number`||typeof e==`boolean`?e:ArrayBuffer.isView(e)?e.slice():e.clone(),!0;{let r=t[n];if(typeof e==`number`||typeof e==`boolean`){if(r!==e)return t[n]=e,!0}else if(ArrayBuffer.isView(e))return!0;else if(r.equals(e)===!1)return r.copy(e),!0}return!1}function d(e){let t=e.uniforms,n=0;for(let e=0,r=t.length;e<r;e++){let r=Array.isArray(t[e])?t[e]:[t[e]];for(let i=0,a=r.length;i<a;i++){let a=r[i],o=Array.isArray(a.value)?a.value:[a.value],s=Array.isArray(t[e])||Array.isArray(a.value),c=n;for(let e=0,t=o.length;e<t;e++){let t=f(o[e],s),r=n%16,i=r%t.boundary,a=r+i;n+=i,a!==0&&16-a<t.storage&&(n+=16-a),e===0&&(c=n),n+=t.storage}a.__data=new(a.type===`int`?Int32Array:a.type===`uint`?Uint32Array:Float32Array)((n-c)/Float32Array.BYTES_PER_ELEMENT),a.__offset=c}}let r=n%16;return r>0&&(n+=16-r),e.__size=n,e.__cache={},this}function f(e,t){let n={boundary:0,storage:0};return typeof e==`number`||typeof e==`boolean`?(n.boundary=4,n.storage=4):e.isVector2?(n.boundary=8,n.storage=8):e.isVector3||e.isColor?(n.boundary=16,n.storage=12):e.isVector4?(n.boundary=16,n.storage=16):e.isMatrix3?(n.boundary=16,n.storage=48):e.isMatrix4?(n.boundary=16,n.storage=64):e.isTexture?z(`WebGLRenderer: Texture samplers can not be part of an uniforms group.`):ArrayBuffer.isView(e)?(n.boundary=16,n.storage=e.byteLength):z(`WebGLRenderer: Unsupported uniform value type.`,e),t===!0&&(n.boundary=16,n.storage=Math.ceil(n.storage/16)*16),n}function p(t){let n=t.target;n.removeEventListener(`dispose`,p),e.deleteBuffer(i[n.id]),delete i[n.id],delete a[n.id]}return{bind:function(e,t){let n=t.program;r.uniformBlockBinding(e,n,i[e.id])},update:function(n,s){let c=i[n.id];c===void 0&&(d(n),c=function(t){let n=e.createBuffer(),r=t.__size,i=t.usage;return e.bindBuffer(e.UNIFORM_BUFFER,n),e.bufferData(e.UNIFORM_BUFFER,r,i),e.bindBuffer(e.UNIFORM_BUFFER,null),n}(n),i[n.id]=c,n.addEventListener(`dispose`,p));let l=s.program;r.updateUBOMapping(n,l);let u=t.render.frame;a[n.id]!==u&&(o(n),a[n.id]=u)},dispose:function(){for(let t in i)e.deleteBuffer(i[t]);i={},a={}}}}var S3=new Uint16Array([12469,15057,12620,14925,13266,14620,13807,14376,14323,13990,14545,13625,14713,13328,14840,12882,14931,12528,14996,12233,15039,11829,15066,11525,15080,11295,15085,10976,15082,10705,15073,10495,13880,14564,13898,14542,13977,14430,14158,14124,14393,13732,14556,13410,14702,12996,14814,12596,14891,12291,14937,11834,14957,11489,14958,11194,14943,10803,14921,10506,14893,10278,14858,9960,14484,14039,14487,14025,14499,13941,14524,13740,14574,13468,14654,13106,14743,12678,14818,12344,14867,11893,14889,11509,14893,11180,14881,10751,14852,10428,14812,10128,14765,9754,14712,9466,14764,13480,14764,13475,14766,13440,14766,13347,14769,13070,14786,12713,14816,12387,14844,11957,14860,11549,14868,11215,14855,10751,14825,10403,14782,10044,14729,9651,14666,9352,14599,9029,14967,12835,14966,12831,14963,12804,14954,12723,14936,12564,14917,12347,14900,11958,14886,11569,14878,11247,14859,10765,14828,10401,14784,10011,14727,9600,14660,9289,14586,8893,14508,8533,15111,12234,15110,12234,15104,12216,15092,12156,15067,12010,15028,11776,14981,11500,14942,11205,14902,10752,14861,10393,14812,9991,14752,9570,14682,9252,14603,8808,14519,8445,14431,8145,15209,11449,15208,11451,15202,11451,15190,11438,15163,11384,15117,11274,15055,10979,14994,10648,14932,10343,14871,9936,14803,9532,14729,9218,14645,8742,14556,8381,14461,8020,14365,7603,15273,10603,15272,10607,15267,10619,15256,10631,15231,10614,15182,10535,15118,10389,15042,10167,14963,9787,14883,9447,14800,9115,14710,8665,14615,8318,14514,7911,14411,7507,14279,7198,15314,9675,15313,9683,15309,9712,15298,9759,15277,9797,15229,9773,15166,9668,15084,9487,14995,9274,14898,8910,14800,8539,14697,8234,14590,7790,14479,7409,14367,7067,14178,6621,15337,8619,15337,8631,15333,8677,15325,8769,15305,8871,15264,8940,15202,8909,15119,8775,15022,8565,14916,8328,14804,8009,14688,7614,14569,7287,14448,6888,14321,6483,14088,6171,15350,7402,15350,7419,15347,7480,15340,7613,15322,7804,15287,7973,15229,8057,15148,8012,15046,7846,14933,7611,14810,7357,14682,7069,14552,6656,14421,6316,14251,5948,14007,5528,15356,5942,15356,5977,15353,6119,15348,6294,15332,6551,15302,6824,15249,7044,15171,7122,15070,7050,14949,6861,14818,6611,14679,6349,14538,6067,14398,5651,14189,5311,13935,4958,15359,4123,15359,4153,15356,4296,15353,4646,15338,5160,15311,5508,15263,5829,15188,6042,15088,6094,14966,6001,14826,5796,14678,5543,14527,5287,14377,4985,14133,4586,13869,4257,15360,1563,15360,1642,15358,2076,15354,2636,15341,3350,15317,4019,15273,4429,15203,4732,15105,4911,14981,4932,14836,4818,14679,4621,14517,4386,14359,4156,14083,3795,13808,3437,15360,122,15360,137,15358,285,15355,636,15344,1274,15322,2177,15281,2765,15215,3223,15120,3451,14995,3569,14846,3567,14681,3466,14511,3305,14344,3121,14037,2800,13753,2467,15360,0,15360,1,15359,21,15355,89,15346,253,15325,479,15287,796,15225,1148,15133,1492,15008,1749,14856,1882,14685,1886,14506,1783,14324,1608,13996,1398,13702,1183]),C3=null;function w3(){return C3===null&&(C3=new lf(S3,16,16,wn,dn),C3.name=`DFG_LUT`,C3.minFilter=en,C3.magFilter=en,C3.wrapS=St,C3.wrapT=St,C3.generateMipmaps=!1,C3.needsUpdate=!0),C3}var T3=class{constructor(e={}){let{canvas:t=na(),context:n=null,depth:r=!0,stencil:i=!1,alpha:a=!1,antialias:o=!1,premultipliedAlpha:s=!0,preserveDrawingBuffer:c=!1,powerPreference:l=`default`,failIfMajorPerformanceCaveat:u=!1,reversedDepthBuffer:d=!1,outputBufferType:f=rn}=e;this.isWebGLRenderer=!0;let p;if(n!==null){if(typeof WebGLRenderingContext<`u`&&n instanceof WebGLRenderingContext)throw Error(`THREE.WebGLRenderer: WebGL 1 is not supported since r163.`);p=n.getContextAttributes().alpha}else p=a;let m=f,h=new Set([En,Tn,Cn]),g=new Set([rn,ln,sn,mn,fn,pn]),_=new Uint32Array(4),v=new Int32Array(4),y={textures:[],min:[],max:[],resolution:[],intensity:[]},b=null,x=null,S=[],C=[],w=null;this.domElement=t,this.debug={checkShaderErrors:!0,diagnostics:{keywords:!1},onShaderError:null},this.autoClear=!0,this.autoClearColor=!0,this.autoClearDepth=!0,this.autoClearStencil=!0,this.sortObjects=!0,this.clippingPlanes=[],this.localClippingEnabled=!1,this.toneMapping=0,this.toneMappingExposure=1,this.transmissionResolutionScale=1;let T=this,E=!1,D=null,O=null,k=null,A=null;this._outputColorSpace=vi;let j=0,ee=0,M=null,N=-1,te=null,P=new fo,ne=new fo,re=null,ie=new G(0),ae=0,oe=t.width,se=t.height,F=1,ce=null,le=null,ue=new fo(0,0,oe,se),de=new fo(0,0,oe,se),fe=!1,pe=new Tf,me=new ep,he=!1,ge=!1,_e=new W,ve=new H,ye=new fo,be={background:null,fog:null,environment:null,overrideMaterial:null,isScene:!0},xe=!1;function Se(){return M===null?F:1}let I=n;function Ce(e,n){return t.getContext(e,n)}let we,Te,L,Ee,R,et,tt,nt,rt,it,at,ot,st,ct,lt,ut,dt,ft,pt,mt,ht,gt,_t;try{let e={alpha:!0,depth:r,stencil:i,antialias:o,premultipliedAlpha:s,preserveDrawingBuffer:c,powerPreference:l,failIfMajorPerformanceCaveat:u};if(`setAttribute`in t&&t.setAttribute(`data-engine`,`three.js r188`),t.addEventListener(`webglcontextlost`,bt,!1),t.addEventListener(`webglcontextrestored`,xt,!1),t.addEventListener(`webglcontextcreationerror`,St,!1),I===null){let t=`webgl2`;if((I=Ce(t,e))===null)throw Ce(t)?Error(`THREE.WebGLRenderer: Error creating WebGL context with your selected attributes.`):Error(`THREE.WebGLRenderer: Error creating WebGL context.`)}vt()}catch(e){throw t.removeEventListener(`webglcontextlost`,bt,!1),t.removeEventListener(`webglcontextrestored`,xt,!1),t.removeEventListener(`webglcontextcreationerror`,St,!1),B(`WebGLRenderer: `+e.message),e}function vt(){we=new E0(I),we.init(),ht=new p3(I,we),Te=new d0(I,we,e,ht),L=new d3(I,we),Te.reversedDepthBuffer&&d&&L.buffers.depth.setReversed(!0),O=I.createFramebuffer(),k=I.createFramebuffer(),A=I.createFramebuffer(),Ee=new nv(I),R=new v4,et=new f3(I,we,L,R,Te,ht,Ee),tt=new T0(T),nt=new y1(I),gt=new l0(I,nt),rt=new ev(I,nt,Ee,gt),it=new iv(I,rt,nt,gt,Ee),ft=new rv(I,Te,et),lt=new f0(R),at=new _4(T,tt,we,Te,gt,lt),ot=new b3(T,R),st=new S4,ct=new n3(we),dt=new c0(T,tt,L,it,p,s),ut=new u3(T,it,Te),_t=new x3(I,Ee,Te,L),pt=new u0(I,we,Ee),mt=new tv(I,we,Ee),Ee.programs=at.programs,T.capabilities=Te,T.extensions=we,T.properties=R,T.renderLists=st,T.shadowMap=ut,T.state=L,T.info=Ee}m!==1009&&(w=new ov(m,t.width,t.height,o,r,i));let yt=new _3(T,I);this.xr=yt,this.getContext=function(){return I},this.getContextAttributes=function(){return I.getContextAttributes()},this.forceContextLoss=function(){let e=we.get(`WEBGL_lose_context`);e&&e.loseContext()},this.forceContextRestore=function(){let e=we.get(`WEBGL_lose_context`);e&&e.restoreContext()},this.getPixelRatio=function(){return F},this.setPixelRatio=function(e){e!==void 0&&e!==F&&(F=e,this.setSize(oe,se,!1))},this.getSize=function(e){return e.set(oe,se)},this.setSize=function(e,n,r=!0){yt.isPresenting?z(`WebGLRenderer: Can't change size while VR device is presenting.`):(oe=e,se=n,t.width=Math.floor(e*F),t.height=Math.floor(n*F),r===!0&&(t.style.width=e+`px`,t.style.height=n+`px`),w!==null&&w.setSize(t.width,t.height),this.setViewport(0,0,e,n))},this.getDrawingBufferSize=function(e){return e.set(oe*F,se*F).floor()},this.setDrawingBufferSize=function(e,n,r){oe=e,se=n,F=r,t.width=Math.floor(e*r),t.height=Math.floor(n*r),w!==null&&w.setSize(t.width,t.height),this.setViewport(0,0,e,n)},this.setEffects=function(e){if(m===1009)B(`WebGLRenderer: setEffects() requires outputBufferType set to HalfFloatType or FloatType.`);else{if(e){for(let t=0;t<e.length;t++)if(e[t].isOutputPass===!0){z(`WebGLRenderer: OutputPass is not needed in setEffects(). Tone mapping and color space conversion are applied automatically.`);break}}w.setEffects(e||[])}},this.getCurrentViewport=function(e){return e.copy(P)},this.getViewport=function(e){return e.copy(ue)},this.setViewport=function(e,t,n,r){e.isVector4?ue.set(e.x,e.y,e.z,e.w):ue.set(e,t,n,r),L.viewport(P.copy(ue).multiplyScalar(Se()).round())},this.getScissor=function(e){return e.copy(de)},this.setScissor=function(e,t,n,r){e.isVector4?de.set(e.x,e.y,e.z,e.w):de.set(e,t,n,r),L.scissor(ne.copy(de).multiplyScalar(Se()).round())},this.getScissorTest=function(){return fe},this.setScissorTest=function(e){L.setScissorTest(fe=e)},this.setOpaqueSort=function(e){ce=e},this.setTransparentSort=function(e){le=e},this.getClearColor=function(e){return e.copy(dt.getClearColor())},this.setClearColor=function(){dt.setClearColor(...arguments)},this.getClearAlpha=function(){return dt.getClearAlpha()},this.setClearAlpha=function(){dt.setClearAlpha(...arguments)},this.clear=function(e=!0,t=!0,n=!0){let r=0;if(e){let e=!1;if(M!==null){let t=M.texture.format;e=h.has(t)}if(e){let e=M.texture.type,t=g.has(e),n=dt.getClearColor(),r=dt.getClearAlpha(),i=n.r,a=n.g,o=n.b;t?(_[0]=i,_[1]=a,_[2]=o,_[3]=r,I.clearBufferuiv(I.COLOR,0,_)):(v[0]=i,v[1]=a,v[2]=o,v[3]=r,I.clearBufferiv(I.COLOR,0,v))}else r|=I.COLOR_BUFFER_BIT}t&&(r|=I.DEPTH_BUFFER_BIT,this.state.buffers.depth.setMask(!0)),n&&(r|=I.STENCIL_BUFFER_BIT,this.state.buffers.stencil.setMask(0xffffffff)),r!==0&&I.clear(r)},this.clearColor=function(){this.clear(!0,!1,!1)},this.clearDepth=function(){this.clear(!1,!0,!1)},this.clearStencil=function(){this.clear(!1,!1,!0)},this.setNodesHandler=function(e){e.setRenderer(this),D=e},this.dispose=function(){t.removeEventListener(`webglcontextlost`,bt,!1),t.removeEventListener(`webglcontextrestored`,xt,!1),t.removeEventListener(`webglcontextcreationerror`,St,!1),w!==null&&w.dispose(),dt.dispose(),st.dispose(),ct.dispose(),et.dispose(),R.dispose(),tt.dispose(),it.dispose(),rt.dispose(),gt.dispose(),_t.dispose(),at.dispose(),yt.dispose(),yt.removeEventListener(`sessionstart`,Et),yt.removeEventListener(`sessionend`,en),tn.stop()};function bt(e){e.preventDefault(),ia(`WebGLRenderer: Context Lost.`),E=!0}function xt(){ia(`WebGLRenderer: Context Restored.`),E=!1;let e=Ee.autoReset,t=ut.enabled,n=ut.autoUpdate,r=ut.needsUpdate,i=ut.type;vt(),Ee.autoReset=e,ut.enabled=t,ut.autoUpdate=n,ut.needsUpdate=r,ut.type=i}function St(e){B(`WebGLRenderer: A WebGL context could not be created. Reason: `,e.statusMessage)}function Ct(e){let t=e.target;t.removeEventListener(`dispose`,Ct),function(e){(function(e){let t=R.get(e).programs;t!==void 0&&(t.forEach(function(e){at.releaseProgram(e)}),e.isShaderMaterial||e.isNodeMaterial)&&at.releaseShaderCache(e)})(e),R.remove(e)}(t)}this.renderBufferDirect=function(e,t,n,r,i,a){t===null&&(t=be);let o=i.isMesh&&i.matrixWorld.determinantAffine()<0,s=xn(e,t,n,r,i);L.setMaterial(r,o);let c=n.index,l=1;if(r.wireframe===!0){if((c=rt.getWireframeAttribute(n))===void 0)return;l=2}let u=n.drawRange,d=n.attributes.position,f=u.start*l,p=(u.start+u.count)*l;a!==null&&(f=Math.max(f,a.start*l),p=Math.min(p,(a.start+a.count)*l)),c===null?d!=null&&(f=Math.max(f,0),p=Math.min(p,d.count)):(f=Math.max(f,0),p=Math.min(p,c.count));let m=p-f;if(m<0||m===1/0)return;gt.setup(i,r,s,n,c);let h,g=pt;if(c!==null&&(h=nt.get(c),(g=mt).setIndex(h)),i.isMesh)r.wireframe===!0?(L.setLineWidth(r.wireframeLinewidth*Se()),g.setMode(I.LINES)):g.setMode(I.TRIANGLES);else if(i.isLine){let e=r.linewidth;e===void 0&&(e=1),L.setLineWidth(e*Se()),i.isLineSegments?g.setMode(I.LINES):i.isLineLoop?g.setMode(I.LINE_LOOP):g.setMode(I.LINE_STRIP)}else i.isPoints?g.setMode(I.POINTS):i.isSprite&&g.setMode(I.TRIANGLES);if(i.isBatchedMesh){if(we.get(`WEBGL_multi_draw`))g.renderMultiDraw(i._multiDrawStarts,i._multiDrawCounts,i._multiDrawCount);else{let e=i._multiDrawStarts,t=i._multiDrawCounts,n=i._multiDrawCount,a=c?nt.get(c).bytesPerElement:1,o=R.get(r).currentProgram.getUniforms();for(let r=0;r<n;r++)o.setValue(I,`_gl_DrawID`,r),g.render(e[r]/a,t[r])}}else if(i.isInstancedMesh)g.renderInstances(f,m,i.count);else if(n.isInstancedBufferGeometry){let e=n._maxInstanceCount===void 0?1/0:n._maxInstanceCount,t=Math.min(n.instanceCount,e);g.renderInstances(f,m,t)}else g.render(f,m)};function wt(e,t,n,r){D!==null&&e.isNodeMaterial&&D.setObject(r,e),he===!0&&lt.setState(e,n,!1),e.transparent===!0&&e.side===2&&e.forceSinglePass===!1?(e.side=1,e.needsUpdate=!0,_n(e,t,r),e.side=0,e.needsUpdate=!0,_n(e,t,r),e.side=2):_n(e,t,r)}this.compile=function(e,t,n=null){n===null&&(n=e),D!==null&&D.renderStart(e,t,n),x=ct.get(n),x.init(t),C.push(x),n.traverseVisible(function(e){e.isLight&&e.layers.test(t.layers)&&(x.pushLight(e),e.castShadow&&x.pushShadow(e))}),e!==n&&e.traverseVisible(function(e){e.isLight&&e.layers.test(t.layers)&&(x.pushLight(e),e.castShadow&&x.pushShadow(e))}),x.setupLights(),D!==null&&D.updateLights(x.state.lightsArray),ge=this.localClippingEnabled,(he=lt.init(this.clippingPlanes,ge))===!0&&lt.setGlobalState(this.clippingPlanes,t),D!==null&&ut.render(x.state.shadowsArray,n,t);let r=new Set;return e.traverse(function(e){if(!(e.isMesh||e.isPoints||e.isLine||e.isSprite))return;let i=e.material;if(i){if(Array.isArray(i))for(let a=0;a<i.length;a++){let o=i[a];wt(o,n,t,e),r.add(o)}else wt(i,n,t,e),r.add(i)}}),x=C.pop(),D!==null&&D.renderEnd(),r},this.compileAsync=function(e,t,n=null){let r=this.compile(e,t,n);return new Promise(t=>{function n(){r.forEach(function(e){let t=R.get(e).currentProgram;(t===void 0||t.isReady())&&r.delete(e)}),r.size===0?t(e):setTimeout(n,10)}we.get(`KHR_parallel_shader_compile`)===null?setTimeout(n,10):n()})};let Tt=null;function Et(){tn.stop()}function en(){tn.start()}let tn=new v1;tn.setAnimationLoop(function(e){Tt&&Tt(e)}),typeof self<`u`&&tn.setContext(self),this.setAnimationLoop=function(e){Tt=e,yt.setAnimationLoop(e),e===null?tn.stop():tn.start()},yt.addEventListener(`sessionstart`,Et),yt.addEventListener(`sessionend`,en),this.render=function(e,t){if(t!==void 0&&t.isCamera!==!0){B(`WebGLRenderer.render: camera is not an instance of THREE.Camera.`);return}if(E===!0)return;D!==null&&D.renderStart(e,t);let n=yt.enabled===!0&&yt.isPresenting===!0,r=w!==null&&(M===null||n)&&w.begin(T,M);if(e.matrixWorldAutoUpdate===!0&&e.updateMatrixWorld(),t.parent===null&&t.matrixWorldAutoUpdate===!0&&t.updateMatrixWorld(),yt.enabled===!0&&yt.isPresenting===!0&&(w===null||w.isCompositing()===!1)&&(yt.cameraAutoUpdate===!0&&yt.updateCamera(t),t=yt.getCamera()),e.isScene===!0&&e.onBeforeRender(T,e,t,M),x=ct.get(e,C.length),x.init(t),x.state.textureUnits=et.getTextureUnits(),C.push(x),_e.multiplyMatrices(t.projectionMatrix,t.matrixWorldInverse),t.isArrayCamera?me.setFromArrayCamera(t):pe.setFromProjectionMatrix(_e,Ti,t.reversedDepth),ge=this.localClippingEnabled,he=lt.init(this.clippingPlanes,ge),b=st.get(e,S.length),b.init(),S.push(b),this.info.render.frame++,yt.enabled===!0&&yt.isPresenting===!0){let e=T.xr.getDepthSensingMesh();e!==null&&an(e,t,-1/0,T.sortObjects)}an(e,t,0,T.sortObjects),b.finish(),D!==null&&D.updateLights(x.state.lightsArray),T.sortObjects===!0&&b.sort(ce,le),(xe=yt.enabled===!1||yt.isPresenting===!1||yt.hasDepthSensing()===!1)&&dt.addToRenderList(b,e),this.info.autoReset===!0&&this.info.reset(),he===!0&&lt.beginShadows();let i=x.state.shadowsArray;if(ut.render(i,e,t),he===!0&&lt.endShadows(),(r&&w.hasRenderPass())===!1){let n=b.opaque,r=b.transmissive;if(x.setupLights(),t.isArrayCamera){let i=t.cameras;if(r.length>0)for(let t=0,a=i.length;t<a;t++)cn(n,r,e,i[t]);xe&&dt.render(e);for(let t=0,n=i.length;t<n;t++){let n=i[t];on(b,e,n,n.viewport)}}else r.length>0&&cn(n,r,e,t),xe&&dt.render(e),on(b,e,t)}M!==null&&ee===0&&(et.updateMultisampleRenderTarget(M),et.updateRenderTargetMipmap(M)),r&&w.end(T),e.isScene===!0&&e.onAfterRender(T,e,t),gt.resetDefaultState(),N=-1,te=null,C.pop(),C.length>0?(x=C[C.length-1],et.setTextureUnits(x.state.textureUnits),he===!0&&lt.setGlobalState(T.clippingPlanes,x.state.camera)):x=null,S.pop(),b=S.length>0?S[S.length-1]:null,D!==null&&D.renderEnd()};function an(e,t,n,r){if(e.visible===!1)return;if(e.layers.test(t.layers)){if(e.isGroup)n=e.renderOrder;else if(e.isLOD)e.autoUpdate===!0&&e.update(t);else if(e.isLight)x.pushLight(e),e.castShadow&&x.pushShadow(e);else if(e.isSprite){let i=t.isArrayCamera?me:pe;if(!e.frustumCulled||e.intersectsFrustum(i)){r&&ye.setFromMatrixPosition(e.matrixWorld).applyMatrix4(_e);let i=it.update(e),a=e.material;a.visible&&b.push(e,i,a,n,ye.z,null,t)}}else if(e.isMesh||e.isLine||e.isPoints){let i=t.isArrayCamera?me:pe;if(!e.frustumCulled||e.intersectsFrustum(i)){let i=it.update(e),a=e.material;if(r&&(e.boundingSphere===void 0?(i.boundingSphere===null&&i.computeBoundingSphere(),ye.copy(i.boundingSphere.center)):(e.boundingSphere===null&&e.computeBoundingSphere(),ye.copy(e.boundingSphere.center)),ye.applyMatrix4(e.matrixWorld).applyMatrix4(_e)),Array.isArray(a)){let r=i.groups;for(let o=0,s=r.length;o<s;o++){let s=r[o],c=a[s.materialIndex];c&&c.visible&&b.push(e,i,c,n,ye.z,s,t)}}else a.visible&&b.push(e,i,a,n,ye.z,null,t)}}}let i=e.children;for(let e=0,a=i.length;e<a;e++)an(i[e],t,n,r)}function on(e,t,n,r){let{opaque:i,transmissive:a,transparent:o}=e;x.setupLightsView(n),he===!0&&lt.setGlobalState(T.clippingPlanes,n),r&&L.viewport(P.copy(r)),i.length>0&&un(i,t,n),a.length>0&&un(a,t,n),o.length>0&&un(o,t,n),L.buffers.depth.setTest(!0),L.buffers.depth.setMask(!0),L.buffers.color.setMask(!0),L.setPolygonOffset(!1)}function cn(e,t,n,r){if((n.isScene===!0?n.overrideMaterial:null)!==null)return;if(x.state.transmissionRenderTarget[r.id]===void 0){let e=we.has(`EXT_color_buffer_half_float`)||we.has(`EXT_color_buffer_float`);x.state.transmissionRenderTarget[r.id]=new mo(1,1,{generateMipmaps:!0,type:e?dn:rn,minFilter:nn,samples:Math.max(4,Te.samples),stencilBuffer:i,resolveDepthBuffer:!1,resolveStencilBuffer:!1,storeMultisampledDepthBuffer:!1,storeMultisampledStencilBuffer:!1,colorSpace:eo.workingColorSpace})}let a=x.state.transmissionRenderTarget[r.id],o=r.viewport||P;a.setSize(o.z*T.transmissionResolutionScale,o.w*T.transmissionResolutionScale);let s=T.getRenderTarget(),c=T.getActiveCubeFace(),l=T.getActiveMipmapLevel();T.setRenderTarget(a),T.getClearColor(ie),(ae=T.getClearAlpha())<1&&T.setClearColor(0xffffff,.5),T.clear(),xe&&dt.render(n);let u=T.toneMapping;T.toneMapping=0;let d=r.viewport;if(r.viewport!==void 0&&(r.viewport=void 0),x.setupLightsView(r),he===!0&&lt.setGlobalState(T.clippingPlanes,r),un(e,n,r),et.updateMultisampleRenderTarget(a),et.updateRenderTargetMipmap(a),we.has(`WEBGL_multisampled_render_to_texture`)===!1){let e=!1;for(let i=0,a=t.length;i<a;i++){let{object:a,geometry:o,material:s,group:c}=t[i];if(s.side===2&&a.layers.test(r.layers)){let t=s.side;s.side=1,s.needsUpdate=!0,hn(a,n,r,o,s,c),s.side=t,s.needsUpdate=!0,e=!0}}e===!0&&(et.updateMultisampleRenderTarget(a),et.updateRenderTargetMipmap(a))}T.setRenderTarget(s,c,l),T.setClearColor(ie,ae),d!==void 0&&(r.viewport=d),T.toneMapping=u}function un(e,t,n){let r=t.isScene===!0?t.overrideMaterial:null;for(let i=0,a=e.length;i<a;i++){let a=e[i],{object:o,geometry:s,group:c}=a,l=a.material;l.allowOverride===!0&&r!==null&&(l=r),o.layers.test(n.layers)&&hn(o,t,n,s,l,c)}}function hn(e,t,n,r,i,a){D!==null&&i.isNodeMaterial&&D.setObject(e,i),e.onBeforeRender(T,t,n,r,i,a),e.modelViewMatrix.multiplyMatrices(n.matrixWorldInverse,e.matrixWorld),e.normalMatrix.getNormalMatrix(e.modelViewMatrix),i.onBeforeRender(T,t,n,r,e,a),i.transparent===!0&&i.side===2&&i.forceSinglePass===!1?(i.side=1,i.needsUpdate=!0,T.renderBufferDirect(n,t,r,i,e,a),i.side=0,i.needsUpdate=!0,T.renderBufferDirect(n,t,r,i,e,a),i.side=2):T.renderBufferDirect(n,t,r,i,e,a),e.onAfterRender(T,t,n,r,i,a)}function gn(e){let t=0;for(let n of e)n.texture!==null&&t++;return t}function _n(e,t,n){t.isScene!==!0&&(t=be);let r=R.get(e),i=x.state.lights,a=x.state.shadowsArray,o=i.state.version,s=at.getParameters(e,i.state,a,t,n,x.state.lightProbeGridArray),c=at.getProgramCacheKey(s),l=r.programs;r.environment=e.isMeshStandardMaterial||e.isMeshLambertMaterial||e.isMeshPhongMaterial?t.environment:null,r.fog=t.fog;let u=e.isMeshStandardMaterial||e.isMeshLambertMaterial&&!e.envMap||e.isMeshPhongMaterial&&!e.envMap;r.envMap=tt.get(e.envMap||r.environment,u),r.envMapRotation=r.environment!==null&&e.envMap===null?t.environmentRotation:e.envMapRotation,l===void 0&&(e.addEventListener(`dispose`,Ct),l=new Map,r.programs=l,r.programVariants=new Map);let d=l.get(c);if(d!==void 0){if(r.currentProgram===d&&r.lightsStateVersion===o)return bn(e,s),d}else s.uniforms=at.getUniforms(e),D!==null&&e.isNodeMaterial&&D.build(e,n,s),e.onBeforeCompile(s,T),d=at.acquireProgram(s,c),l.set(c,d),r.uniforms=s.uniforms;let f=r.uniforms;return(!e.isShaderMaterial&&!e.isRawShaderMaterial||e.clipping===!0)&&(f.clippingPlanes=lt.uniform),bn(e,s),r.needsLights=e.isMeshLambertMaterial||e.isMeshToonMaterial||e.isMeshPhongMaterial||e.isMeshStandardMaterial||e.isShadowMaterial||e.isShaderMaterial&&e.lights===!0,r.lightsStateVersion=o,r.needsLights&&(f.ambientLightColor.value=i.state.ambient,f.sunLights.value=i.state.sun,f.sunLightShadows.value=i.state.sunShadow,f.directionalLights.value=i.state.directional,f.directionalLightShadows.value=i.state.directionalShadow,f.spotLights.value=i.state.spot,f.spotLightShadows.value=i.state.spotShadow,f.rectAreaLights.value=i.state.rectArea,f.ltc_1.value=i.state.rectAreaLTC1,f.ltc_2.value=i.state.rectAreaLTC2,f.pointLights.value=i.state.point,f.pointLightShadows.value=i.state.pointShadow,f.hemisphereLights.value=i.state.hemi,f.sunShadowMatrix.value=i.state.sunShadowMatrix,f.sunShadowCascade.value=i.state.sunShadowCascade,f.directionalShadowMatrix.value=i.state.directionalShadowMatrix,f.spotLightMatrix.value=i.state.spotLightMatrix,f.spotLightMap.value=i.state.spotLightMap,f.pointShadowMatrix.value=i.state.pointShadowMatrix),r.numLightProbeGrids=gn(x.state.lightProbeGridArray),r.currentProgram=d,r.uniformsList=null,d}function vn(e,t,n,r,i){let a=R.get(e),o=a.currentProgram.id+`,`+r+`,`+i,s=a.programVariants.get(o);return s===void 0?(s=_n(e,t,n),a.programVariants.set(o,s)):(a.currentProgram=s,a.uniformsList=null,a.outputColorSpace=r,a.toneMapping=i),s}function yn(e){if(e.uniformsList===null){let t=e.currentProgram.getUniforms();e.uniformsList=h2.seqWithValue(t.seq,e.uniforms)}return e.uniformsList}function bn(e,t){let n=R.get(e);n.outputColorSpace=t.outputColorSpace,n.batching=t.batching,n.batchingColor=t.batchingColor,n.instancing=t.instancing,n.instancingColor=t.instancingColor,n.instancingMorph=t.instancingMorph,n.skinning=t.skinning,n.morphTargets=t.morphTargets,n.morphNormals=t.morphNormals,n.morphColors=t.morphColors,n.morphTargetsCount=t.morphTargetsCount,n.numClippingPlanes=t.numClippingPlanes,n.numIntersection=t.numClipIntersection,n.vertexAlphas=t.vertexAlphas,n.vertexTangents=t.vertexTangents,n.toneMapping=t.toneMapping}function xn(e,t,n,r,i){t.isScene!==!0&&(t=be),et.resetTextureUnits();let a=t.fog,o=r.isMeshStandardMaterial||r.isMeshLambertMaterial||r.isMeshPhongMaterial?t.environment:null,s=M===null?T.outputColorSpace:M.isXRRenderTarget===!0?M.texture.colorSpace:eo.workingColorSpace,c=r.isMeshStandardMaterial||r.isMeshLambertMaterial&&!r.envMap||r.isMeshPhongMaterial&&!r.envMap,l=tt.get(r.envMap||o,c),u=r.vertexColors===!0&&!!n.attributes.color&&n.attributes.color.itemSize===4,d=!!n.attributes.tangent&&(!!r.normalMap||r.anisotropy>0),f=!!n.morphAttributes.position,p=!!n.morphAttributes.normal,m=!!n.morphAttributes.color,h=0;r.toneMapped&&(M===null||M.isXRRenderTarget===!0)&&(h=T.toneMapping);let g=n.morphAttributes.position||n.morphAttributes.normal||n.morphAttributes.color,_=g===void 0?0:g.length,v=R.get(r),b=x.state.lights;if(he===!0&&(ge===!0||e!==te)){let t=e===te&&r.id===N;lt.setState(r,e,t)}let S=!1,C=!1;r.version===v.__version?v.needsLights&&v.lightsStateVersion!==b.state.version||i.isBatchedMesh&&v.batching===!1||!i.isBatchedMesh&&v.batching===!0||i.isBatchedMesh&&v.batchingColor===!0&&i._colorsTexture===null||i.isBatchedMesh&&v.batchingColor===!1&&i._colorsTexture!==null||i.isInstancedMesh&&v.instancing===!1||!i.isInstancedMesh&&v.instancing===!0||i.isSkinnedMesh&&v.skinning===!1||!i.isSkinnedMesh&&v.skinning===!0||i.isInstancedMesh&&v.instancingColor===!0&&i.instanceColor===null||i.isInstancedMesh&&v.instancingColor===!1&&i.instanceColor!==null||i.isInstancedMesh&&v.instancingMorph===!0&&i.morphTexture===null||i.isInstancedMesh&&v.instancingMorph===!1&&i.morphTexture!==null?S=!0:v.envMap===l?r.fog===!0&&v.fog!==a||v.numClippingPlanes!==void 0&&(v.numClippingPlanes!==lt.numPlanes||v.numIntersection!==lt.numIntersection)?S=!0:v.vertexAlphas===u&&v.vertexTangents===d&&v.morphTargets===f&&v.morphNormals===p&&v.morphColors===m&&v.morphTargetsCount===_&&v.numLightProbeGrids===gn(x.state.lightProbeGridArray)?(v.outputColorSpace!==s||v.toneMapping!==h)&&(C=!0):S=!0:S=!0:(S=!0,v.__version=r.version);let w=v.currentProgram;(S===!0||C===!0)&&(w=C===!0?vn(r,t,i,s,h):_n(r,t,i),D&&r.isNodeMaterial&&D.onUpdateProgram(r,w,v));let E=!1,O=!1,k=!1,A=w.getUniforms(),j=v.uniforms;if(L.useProgram(w.program)&&(k=O=E=!0),r.id!==N&&(N=r.id,O=!0),E||te!==e){L.buffers.depth.getReversed()&&e.reversedDepth!==!0&&(e._reversedDepth=!0,e.updateProjectionMatrix()),A.setValue(I,`projectionMatrix`,e.projectionMatrix),A.setValue(I,`viewMatrix`,e.matrixWorldInverse);let t=A.map.cameraPosition;t!==void 0&&t.setValue(I,ve.setFromMatrixPosition(e.matrixWorld)),Te.logarithmicDepthBuffer&&A.setValue(I,`logDepthBufFC`,2/(Math.log(e.far+1)/Math.LN2)),(r.isMeshPhongMaterial||r.isMeshToonMaterial||r.isMeshLambertMaterial||r.isMeshBasicMaterial||r.isMeshStandardMaterial||r.isShaderMaterial)&&A.setValue(I,`isOrthographic`,e.isOrthographicCamera===!0),te!==e&&(te=e,k=O=!0)}if(v.needsLights&&(b.state.sunShadowMap.length>0&&A.setValue(I,`sunShadowMap`,b.state.sunShadowMap,et),b.state.directionalShadowMap.length>0&&A.setValue(I,`directionalShadowMap`,b.state.directionalShadowMap,et),b.state.spotShadowMap.length>0&&A.setValue(I,`spotShadowMap`,b.state.spotShadowMap,et),b.state.pointShadowMap.length>0&&A.setValue(I,`pointShadowMap`,b.state.pointShadowMap,et)),i.isSkinnedMesh){A.setOptional(I,i,`bindMatrix`),A.setOptional(I,i,`bindMatrixInverse`);let e=i.skeleton;e&&(e.boneTexture===null&&e.computeBoneTexture(),A.setValue(I,`boneTexture`,e.boneTexture,et))}i.isBatchedMesh&&(A.setOptional(I,i,`batchingTexture`),A.setValue(I,`batchingTexture`,i._matricesTexture,et),A.setOptional(I,i,`batchingIdTexture`),A.setValue(I,`batchingIdTexture`,i._indirectTexture,et),A.setOptional(I,i,`batchingColorTexture`),i._colorsTexture!==null&&A.setValue(I,`batchingColorTexture`,i._colorsTexture,et));let ee=n.morphAttributes;if((ee.position!==void 0||ee.normal!==void 0||ee.color!==void 0)&&ft.update(i,n,w),(O||v.receiveShadow!==i.receiveShadow)&&(v.receiveShadow=i.receiveShadow,A.setValue(I,`receiveShadow`,i.receiveShadow)),(r.isMeshStandardMaterial||r.isMeshLambertMaterial||r.isMeshPhongMaterial)&&r.envMap===null&&t.environment!==null&&(j.envMapIntensity.value=t.environmentIntensity),j.dfgLUT!==void 0&&(j.dfgLUT.value=w3()),O){if(A.setValue(I,`toneMappingExposure`,T.toneMappingExposure),v.needsLights&&Sn(j,k),a&&r.fog===!0&&ot.refreshFogUniforms(j,a),ot.refreshMaterialUniforms(j,r,F,se,x.state.transmissionRenderTarget[e.id]),v.needsLights&&v.numLightProbeGrids>0){let e=y,t=0;for(let n of x.state.lightProbeGridArray)n.texture!==null&&(e.textures[t]=n.texture,e.min[t]=n.boundingBox.min,e.max[t]=n.boundingBox.max,e.resolution[t]=n.resolution,e.intensity[t]=n.intensity,t++);for(let n in e)e[n].length=t;j.probesSH.value=e.textures,j.probesMin.value=e.min,j.probesMax.value=e.max,j.probesResolution.value=e.resolution,j.probesIntensity.value=e.intensity}h2.upload(I,yn(v),j,et)}if(r.isShaderMaterial&&r.uniformsNeedUpdate===!0&&(h2.upload(I,yn(v),j,et),r.uniformsNeedUpdate=!1),r.isSpriteMaterial&&A.setValue(I,`center`,i.center),A.setValue(I,`modelViewMatrix`,i.modelViewMatrix),A.setValue(I,`normalMatrix`,i.normalMatrix),A.setValue(I,`modelMatrix`,i.matrixWorld),r.uniformsGroups!==void 0){let e=r.uniformsGroups;for(let t=0,n=e.length;t<n;t++){let n=e[t];_t.update(n,w),_t.bind(n,w)}}return w}function Sn(e,t){e.ambientLightColor.needsUpdate=t,e.sunLights.needsUpdate=t,e.sunLightShadows.needsUpdate=t,e.directionalLights.needsUpdate=t,e.directionalLightShadows.needsUpdate=t,e.pointLights.needsUpdate=t,e.pointLightShadows.needsUpdate=t,e.spotLights.needsUpdate=t,e.spotLightShadows.needsUpdate=t,e.rectAreaLights.needsUpdate=t,e.hemisphereLights.needsUpdate=t}this.getActiveCubeFace=function(){return j},this.getActiveMipmapLevel=function(){return ee},this.getRenderTarget=function(){return M},this.setRenderTargetTextures=function(e,t,n){let r=R.get(e);r.__autoAllocateDepthBuffer=e.resolveDepthBuffer===!1,r.__autoAllocateDepthBuffer===!1&&(r.__useRenderToTexture=!1),R.get(e.texture).__webglTexture=t,R.get(e.depthTexture).__webglTexture=r.__autoAllocateDepthBuffer?void 0:n,r.__hasExternalTextures=!0},this.setRenderTargetFramebuffer=function(e,t){let n=R.get(e);n.__webglFramebuffer=t,n.__useDefaultFramebuffer=t===void 0},this.setRenderTarget=function(e,t=0,n=0){M=e,j=t,ee=n;let r=null,i=!1,a=!1;if(e){let o=R.get(e);if(o.__useDefaultFramebuffer!==void 0){L.bindFramebuffer(I.FRAMEBUFFER,o.__webglFramebuffer),P.copy(e.viewport),ne.copy(e.scissor),re=e.scissorTest,L.viewport(P),L.scissor(ne),L.setScissorTest(re),N=-1;return}if(o.__webglFramebuffer===void 0)et.setupRenderTarget(e);else if(o.__hasExternalTextures)et.rebindTextures(e,R.get(e.texture).__webglTexture,R.get(e.depthTexture).__webglTexture);else if(e.depthBuffer){let t=e.depthTexture;if(o.__boundDepthTexture!==t){if(t!==null&&R.has(t)&&(e.width!==t.image.width||e.height!==t.image.height))throw Error(`THREE.WebGLRenderer: Attached DepthTexture is initialized to the incorrect size.`);et.setupDepthRenderbuffer(e)}}let s=e.texture;(s.isData3DTexture||s.isDataArrayTexture||s.isCompressedArrayTexture)&&(a=!0);let c=R.get(e).__webglFramebuffer;e.isWebGLCubeRenderTarget?(r=Array.isArray(c[t])?c[t][n]:c[t],i=!0):r=e.samples>0&&et.useMultisampledRTT(e)===!1?R.get(e).__webglMultisampledFramebuffer:Array.isArray(c)?c[n]:c,P.copy(e.viewport),ne.copy(e.scissor),re=e.scissorTest}else P.copy(ue).multiplyScalar(F).round(),ne.copy(de).multiplyScalar(F).round(),re=fe;if(n!==0&&(r=O),L.bindFramebuffer(I.FRAMEBUFFER,r)&&L.drawBuffers(e,r),L.viewport(P),L.scissor(ne),L.setScissorTest(re),i){let r=R.get(e.texture);I.framebufferTexture2D(I.FRAMEBUFFER,I.COLOR_ATTACHMENT0,I.TEXTURE_CUBE_MAP_POSITIVE_X+t,r.__webglTexture,n)}else if(a){let r=t;for(let t=0;t<e.textures.length;t++){let i=R.get(e.textures[t]);I.framebufferTextureLayer(I.FRAMEBUFFER,I.COLOR_ATTACHMENT0+t,i.__webglTexture,n,r)}}else if(e!==null&&n!==0){let t=R.get(e.texture);I.framebufferTexture2D(I.FRAMEBUFFER,I.COLOR_ATTACHMENT0,I.TEXTURE_2D,t.__webglTexture,n)}N=-1};function wn(e){let t=R.get(e);return(t.__readFormat!==e.format||t.__readType!==e.type)&&(t.__readFormat=e.format,t.__readType=e.type,t.__formatReadable=Te.textureFormatReadable(e.format),t.__typeReadable=Te.textureTypeReadable(e.type)),t}this.readRenderTargetPixels=function(e,t,n,r,i,a,o,s=0){if(!(e&&e.isWebGLRenderTarget)){B(`WebGLRenderer.readRenderTargetPixels: renderTarget is not THREE.WebGLRenderTarget.`);return}let c=R.get(e).__webglFramebuffer;if(e.isWebGLCubeRenderTarget&&o!==void 0&&(c=c[o]),Array.isArray(c)&&(c=c[0]),c){let o=L.getBoundFramebuffer(I.READ_FRAMEBUFFER);L.bindFramebuffer(I.READ_FRAMEBUFFER,c);try{let o=e.textures[s],c=o.format,l=o.type;e.textures.length>1&&I.readBuffer(I.COLOR_ATTACHMENT0+s);let u=wn(o);if(u.__formatReadable===!1){B(`WebGLRenderer.readRenderTargetPixels: renderTarget is not in RGBA or implementation defined format.`);return}if(u.__typeReadable===!1){B(`WebGLRenderer.readRenderTargetPixels: renderTarget is not in UnsignedByteType or implementation defined type.`);return}t>=0&&t<=e.width-r&&n>=0&&n<=e.height-i&&I.readPixels(t,n,r,i,ht.convert(c),ht.convert(l),a)}finally{L.bindFramebuffer(I.READ_FRAMEBUFFER,o)}}},this.readRenderTargetPixelsAsync=async function(e,t,n,r,i,a,o,s=0){if(!(e&&e.isWebGLRenderTarget))throw Error(`THREE.WebGLRenderer.readRenderTargetPixels: renderTarget is not THREE.WebGLRenderTarget.`);let c=R.get(e).__webglFramebuffer;if(e.isWebGLCubeRenderTarget&&o!==void 0&&(c=c[o]),Array.isArray(c)&&(c=c[0]),c){if(t>=0&&t<=e.width-r&&n>=0&&n<=e.height-i){let o=L.getBoundFramebuffer(I.READ_FRAMEBUFFER);L.bindFramebuffer(I.READ_FRAMEBUFFER,c);let l=e.textures[s],u=l.format,d=l.type;e.textures.length>1&&I.readBuffer(I.COLOR_ATTACHMENT0+s);let f=wn(l);if(f.__formatReadable===!1)throw Error(`THREE.WebGLRenderer.readRenderTargetPixelsAsync: renderTarget is not in RGBA or implementation defined format.`);if(f.__typeReadable===!1)throw Error(`THREE.WebGLRenderer.readRenderTargetPixelsAsync: renderTarget is not in UnsignedByteType or implementation defined type.`);let p=I.createBuffer();I.bindBuffer(I.PIXEL_PACK_BUFFER,p),I.bufferData(I.PIXEL_PACK_BUFFER,a.byteLength,I.STREAM_READ),I.readPixels(t,n,r,i,ht.convert(u),ht.convert(d),0),I.bindBuffer(I.PIXEL_PACK_BUFFER,null),L.bindFramebuffer(I.READ_FRAMEBUFFER,o);let m=I.fenceSync(I.SYNC_GPU_COMMANDS_COMPLETE,0);return I.flush(),await sa(I,m,4),I.bindBuffer(I.PIXEL_PACK_BUFFER,p),I.getBufferSubData(I.PIXEL_PACK_BUFFER,0,a),I.bindBuffer(I.PIXEL_PACK_BUFFER,null),I.deleteBuffer(p),I.deleteSync(m),a}throw Error(`THREE.WebGLRenderer.readRenderTargetPixelsAsync: requested read bounds are out of range.`)}},this.copyFramebufferToTexture=function(e,t=null,n=0){let r=2**-n,i=Math.floor(e.image.width*r),a=Math.floor(e.image.height*r),o=t===null?0:t.x,s=t===null?0:t.y;et.setTexture2D(e,0),L.activeTexture(I.TEXTURE0),I.copyTexSubImage2D(I.TEXTURE_2D,n,0,0,o,s,i,a),L.unbindTexture()},this.copyTextureToTexture=function(e,t,n=null,r=null,i=0,a=0){let o,s,c,l,u,d,f,p,m,h=e.isCompressedTexture?e.mipmaps[a]:e.image;if(n!==null)o=n.max.x-n.min.x,s=n.max.y-n.min.y,c=n.isBox3?n.max.z-n.min.z:1,l=n.min.x,u=n.min.y,d=n.isBox3?n.min.z:0;else{let t=2**-i;o=Math.floor(e.width*t),s=Math.floor(e.height*t),c=e.isDataArrayTexture?h.depth:e.isData3DTexture?Math.floor(h.depth*t):1,d=u=l=0}r===null?m=p=f=0:(f=r.x,p=r.y,m=r.z);let g=ht.convert(t.format),_=ht.convert(t.type),v;t.isData3DTexture?(et.setTexture3D(t,0),v=I.TEXTURE_3D):t.isDataArrayTexture||t.isCompressedArrayTexture?(et.setTexture2DArray(t,0),v=I.TEXTURE_2D_ARRAY):(et.setTexture2D(t,0),v=I.TEXTURE_2D),L.activeTexture(I.TEXTURE0),L.pixelStorei(I.UNPACK_FLIP_Y_WEBGL,t.flipY),L.pixelStorei(I.UNPACK_PREMULTIPLY_ALPHA_WEBGL,t.premultiplyAlpha),L.pixelStorei(I.UNPACK_ALIGNMENT,t.unpackAlignment);let y=L.getParameter(I.UNPACK_ROW_LENGTH),b=L.getParameter(I.UNPACK_IMAGE_HEIGHT),x=L.getParameter(I.UNPACK_SKIP_PIXELS),S=L.getParameter(I.UNPACK_SKIP_ROWS),C=L.getParameter(I.UNPACK_SKIP_IMAGES);L.pixelStorei(I.UNPACK_ROW_LENGTH,h.width),L.pixelStorei(I.UNPACK_IMAGE_HEIGHT,h.height),L.pixelStorei(I.UNPACK_SKIP_PIXELS,l),L.pixelStorei(I.UNPACK_SKIP_ROWS,u),L.pixelStorei(I.UNPACK_SKIP_IMAGES,d);let w=e.isDataArrayTexture||e.isData3DTexture,T=t.isDataArrayTexture||t.isData3DTexture;if(e.isDepthTexture){let n=R.get(e),r=R.get(t),h=R.get(n.__renderTarget),g=R.get(r.__renderTarget);L.bindFramebuffer(I.READ_FRAMEBUFFER,h.__webglFramebuffer),L.bindFramebuffer(I.DRAW_FRAMEBUFFER,g.__webglFramebuffer);for(let n=0;n<c;n++)w&&(I.framebufferTextureLayer(I.READ_FRAMEBUFFER,I.COLOR_ATTACHMENT0,R.get(e).__webglTexture,i,d+n),I.framebufferTextureLayer(I.DRAW_FRAMEBUFFER,I.COLOR_ATTACHMENT0,R.get(t).__webglTexture,a,m+n)),I.blitFramebuffer(l,u,l+o,u+s,f,p,f+o,p+s,I.DEPTH_BUFFER_BIT,I.NEAREST);L.bindFramebuffer(I.READ_FRAMEBUFFER,null),L.bindFramebuffer(I.DRAW_FRAMEBUFFER,null)}else if(i!==0||e.isRenderTargetTexture||R.has(e)){let n=R.get(e),r=R.get(t);L.bindFramebuffer(I.READ_FRAMEBUFFER,k),L.bindFramebuffer(I.DRAW_FRAMEBUFFER,A);for(let e=0;e<c;e++)w?I.framebufferTextureLayer(I.READ_FRAMEBUFFER,I.COLOR_ATTACHMENT0,n.__webglTexture,i,d+e):I.framebufferTexture2D(I.READ_FRAMEBUFFER,I.COLOR_ATTACHMENT0,I.TEXTURE_2D,n.__webglTexture,i),T?I.framebufferTextureLayer(I.DRAW_FRAMEBUFFER,I.COLOR_ATTACHMENT0,r.__webglTexture,a,m+e):I.framebufferTexture2D(I.DRAW_FRAMEBUFFER,I.COLOR_ATTACHMENT0,I.TEXTURE_2D,r.__webglTexture,a),i===0?T?I.copyTexSubImage3D(v,a,f,p,m+e,l,u,o,s):I.copyTexSubImage2D(v,a,f,p,l,u,o,s):I.blitFramebuffer(l,u,l+o,u+s,f,p,f+o,p+s,I.COLOR_BUFFER_BIT,I.NEAREST);L.bindFramebuffer(I.READ_FRAMEBUFFER,null),L.bindFramebuffer(I.DRAW_FRAMEBUFFER,null)}else T?e.isDataTexture||e.isData3DTexture?I.texSubImage3D(v,a,f,p,m,o,s,c,g,_,h.data):t.isCompressedArrayTexture?I.compressedTexSubImage3D(v,a,f,p,m,h.width,h.height,c,g,h.data):I.texSubImage3D(v,a,f,p,m,o,s,c,g,_,h):e.isDataTexture?I.texSubImage2D(I.TEXTURE_2D,a,f,p,o,s,g,_,h.data):e.isCompressedTexture?I.compressedTexSubImage2D(I.TEXTURE_2D,a,f,p,h.width,h.height,g,h.data):I.texSubImage2D(I.TEXTURE_2D,a,f,p,o,s,g,_,h);L.pixelStorei(I.UNPACK_ROW_LENGTH,y),L.pixelStorei(I.UNPACK_IMAGE_HEIGHT,b),L.pixelStorei(I.UNPACK_SKIP_PIXELS,x),L.pixelStorei(I.UNPACK_SKIP_ROWS,S),L.pixelStorei(I.UNPACK_SKIP_IMAGES,C),a===0&&t.generateMipmaps===!0&&t.mipmapsAutoUpdate===!0&&I.generateMipmap(v),L.unbindTexture()},this.initRenderTarget=function(e){R.get(e).__webglFramebuffer===void 0&&et.setupRenderTarget(e)},this.initTexture=function(e){e.isCubeTexture?et.setTextureCube(e,0):e.isData3DTexture?et.setTexture3D(e,0):e.isDataArrayTexture||e.isCompressedArrayTexture?et.setTexture2DArray(e,0):et.setTexture2D(e,0),L.unbindTexture()},this.resetState=function(){j=0,ee=0,M=null,L.reset(),gt.reset()},typeof __THREE_DEVTOOLS__<`u`&&__THREE_DEVTOOLS__.dispatchEvent(new CustomEvent(`observe`,{detail:this}))}get coordinateSystem(){return Ti}get outputColorSpace(){return this._outputColorSpace}set outputColorSpace(e){this._outputColorSpace=e;let t=this.getContext();t.drawingBufferColorSpace=eo._getDrawingBufferColorSpace(e),t.unpackColorSpace=eo._getUnpackColorSpace()}},E3=new H,e6=new H,t6=new W,n6=new xa,r6=new Eo,i6=new H(1,1,1),a6=class{pos=[];nor=[];col=[];kind=[];k=0;as(e){return this.k=e,this}poly(e,t,n){e6.subVectors(e[1],e[0]).cross(E3.subVectors(e[2],e[0])).normalize();let r=e6.dot(E3.subVectors(e[0],t))<0;r&&e6.negate();for(let t=1;t<e.length-1;t++)for(let i of r?[e[0],e[t+1],e[t]]:[e[0],e[t],e[t+1]])this.pos.push(i.x,i.y,i.z),this.nor.push(e6.x,e6.y,e6.z),this.col.push(n.r,n.g,n.b),this.kind.push(this.k)}block(e,t,n,r=.03,i=[0,0,0]){let a=new G(e),o=new H(...t),s=[n[0]/2,n[1]/2,n[2]/2];t6.compose(o,n6.setFromEuler(r6.set(...i)),i6);let c=Math.min(r,s[0]*.5,s[1]*.5,s[2]*.5),l=(e,t)=>new H(...[0,1,2].map(n=>t[n]*(s[n]-(n===e?0:c)))).applyMatrix4(t6),u=[-1,1];for(let e=0;e<3;e++){let t=(e+1)%3,n=(e+2)%3,r=(r,i,a)=>{let o=[0,0,0];return o[e]=r,o[t]=i,o[n]=a,o};for(let t of u)this.poly([l(e,r(t,-1,-1)),l(e,r(t,1,-1)),l(e,r(t,1,1)),l(e,r(t,-1,1))],o,a);if(c>0)for(let n of u)for(let i of u)this.poly([l(e,r(n,i,-1)),l(e,r(n,i,1)),l(t,r(n,i,1)),l(t,r(n,i,-1))],o,a)}if(c>0)for(let e of u)for(let t of u)for(let n of u)this.poly([l(0,[e,t,n]),l(1,[e,t,n]),l(2,[e,t,n])],o,a);return this}pixels(e,t,n,r=`depan`,i=.024){let a=Math.max(...e.map(e=>e.length));return e.forEach((o,s)=>{for(let c=0;c<o.length;){let l=o[c],u=1;for(;o[c+u]===l;)u++;if(l!==`.`){let o=(c+u/2-a/2)*n,d=t[1]+(e.length/2-s-.5)*n,f=u*n;r===`depan`||r===`belakang`?this.block(c6[l],[t[0]+(r===`depan`?-o:o),d,t[2]],[f,n,i],0):this.block(c6[l],[t[0],d,t[2]+(r===`kiri`?o:-o)],[i,n,f],0)}c+=u}}),this}into(e,t,n,r,i){for(let a=0;a<this.kind.length;a++)e.pos.push(this.pos[a*3]-n,this.pos[a*3+1]-r,this.pos[a*3+2]-i),e.bone.push(t,0,0,0);for(let t of this.nor)e.nor.push(t);for(let t of this.col)e.col.push(t);for(let t of this.kind)e.kind.push(t)}build(){let e=o6();return this.into(e,0,0,0,0),s6(e)}},o6=()=>({pos:[],nor:[],col:[],kind:[],bone:[]});function s6(e){let t=new Tl;return t.setAttribute(`position`,new K(e.pos,3)),t.setAttribute(`normal`,new K(e.nor,3)),t.setAttribute(`color`,new K(e.col,3)),t.setAttribute(`aKind`,new K(e.kind,1)),t}var c6={W:`#ffffff`,K:`#050506`,D:`#4d5057`,G:`#6d7077`,M:`#8a8d93`,L:`#a9acb2`,T:`#c8cbd0`,n:`#26324a`,s:`#d9cfb8`,m:`#6e2f20`,y:`#e8b23c`},l6=new Map;function u6(e,t,n,r){let i=l6.get(e);if(!i){let n=o6(),r={};Object.entries(t()).forEach(([e,[t,i,a]],o)=>{t?.into(n,o,...i),r[e]=[i,a]});let a=s6(n);a.setAttribute(`skinIndex`,new ll(n.bone,4));let o=new Uint8Array(n.bone.length);for(let e=0;e<o.length;e+=4)o[e]=255;a.setAttribute(`skinWeight`,new cl(o,4,!0)),l6.set(e,i={geo:a,joints:r})}let a=new ys,o={},s={},c=[];for(let[e,[t,n]]of Object.entries(i.joints)){let r=new cf,l=n?i.joints[n][0]:[0,0,0];r.name=e,r.position.set(t[0]-l[0],t[1]-l[1],t[2]-l[2]),s[e]=r.position.clone(),o[e]=r,c.push(r),(n?o[n]:a).add(r)}let l=new sf(i.geo,n);return l.castShadow=!0,l.bind(new ff(c,c.map(()=>new W)),new W),l.boundingSphere=new hl(new H(0,r/2,0),r*1.1+.6),a.add(l),{root:a,mesh:l,parts:o,rest:s}}function d6(e){e.mesh.skeleton.dispose(),e.root.removeFromParent()}var f6={coat:`#f7f1e3`,trim:`#26324a`,skin:`#b97a4b`,hair:`#4b2d1b`,pants:`#3a4a6b`,badge:`#e8b23c`,hat:`ember`},p6={x:.148,y:.56},m6=.23,h6=.1,g6=.13,_6=.11,v6={x:.4,y:1.08},y6=.26,b6=.6,x6=.66,S6=[[0,.3,-.1],[0,-.05,-.34],[0,0,-.36]],C6=`#ffffff`,w6=()=>new a6;function T6(e,t){let{coat:n,trim:r,skin:i,hair:a,pants:o,badge:s}=t,c={};c.hips=[w6().block(o,[0,.6,0],[.5,.15,.28]),[0,b6,0]],c.hem=[w6().block(n,[0,.61,0],[.63,.16,.37]),[0,.7,0],`hips`];let l=w6().block(n,[0,.86,0],[.58,.6,.32]).block(r,[0,1.14,0],[.4,.08,.34],.015).pixels([`sss`,`s.s`,`sss`],[-.19,.76,-.165],.05).pixels([`sss`,`s.s`,`sss`],[.19,.76,-.165],.05).block(r,[-.2,.9,-.01],[.07,.56,.35],.01).block(r,[.2,.9,-.01],[.07,.56,.35],.01);for(let e=0;e<7;e++){let t=.84+(3-e)*.075;l.block(r,[.0375,t,-.165],[.075,.075,.024],0).block(e%2?s:r,[-.0375,t,-.165],[.075,.075,.024],0)}c.chest=[l,[0,x6,0],`hips`],c.head=[w6().block(i,[0,1.42,-.01],[.5,.46,.46]).block(a,[0,1.46,.09],[.55,.44,.34]).block(a,[0,1.6,-.03],[.55,.14,.5]).pixels([`WW..WW`,`WW..WW`],[0,1.482,-.245],.068),[0,1.17,0],`chest`],c.eyes=[w6().block(`#050506`,[-.102,1.482,-.25],[.068,.136,.024],0).block(`#050506`,[.102,1.482,-.25],[.068,.136,.024],0),[0,1.482,-.25],`head`];let u=w6(),d=eb(i,.86);for(let e of[-.136,.136])u.block(i,[e,1.485,-.262],[.148,.15,.02],0).block(d,[e,1.418,-.264],[.148,.018,.022],0);c.lids=[u,[0,1.56,-.26],`head`];for(let[e,t]of[[`browL`,-.136],[`browR`,.136]])c[e]=[w6().block(a,[t,1.545,-.272],[.17,.045,.03],0),[t,1.545,-.272],`head`];let f=(e,t=1.312)=>[w6().pixels(e,[0,t,-.245],.068),[0,t,-.245],`head`];c.mouth0=f([`mm`]),c.mouth1=f([`m..m`,`.mm.`],1.3),c.mouth2=f([`mm`,`KK`],1.29),c.mouth3=f([`mWWm`,`.mm.`],1.3),c.mouth4=f([`.mm.`,`m..m`],1.29),c.hair=[w6().block(a,[0,1.3,.2],[.5,.26,.14]),[0,1.43,.16],`head`],c.hat=[E6(t),[0,1.66,0],`head`],c.pack=[w6().block(r,[0,.89,.24],[.52,.54,.17]).block(eb(r,.5),[0,.9,.33],[.46,.42,.03],0).block(r,[0,.65,.4],[.54,.07,.2]).block(r,[0,1.15,.4],[.54,.07,.2]),[0,1.12,.16],`chest`],e.forEach((e,t)=>{c[`vial${t}`]=[w6().as(2).block(e,[-.16+t*.16,.9,.41],[.12,.43,.12],.015),[-.16+t*.16,.685,.41],`pack`]});for(let[e,t]of[[`L`,-1],[`R`,1]]){let a=[t*v6.x,v6.y,0],s=[t*p6.x,p6.y,0];c[`arm${e}`]=[w6().block(n,[a[0],a[1]-.1,0],[.22,.36,.24]),a],c[`fore${e}`]=[w6().block(n,[a[0],a[1]-.07,0],[.205,.26,.225]).block(r,[a[0],a[1]-.185,0],[.235,.06,.255],.01).block(i,[a[0],a[1]-.27,0],[.19,.13,.21]),a],c[`thigh${e}`]=[w6().block(o,[s[0],s[1]-.09,0],[.26,.32,.28]),s],c[`shin${e}`]=[w6().block(o,[s[0],s[1]-.08,0],[.245,.3,.265]),s],c[`foot${e}`]=[w6().as(1).block(C6,[s[0],h6,-.03],[.28,.2,.36]),[s[0],h6,0]]}let p=()=>w6().block(r,[0,0,-.08],[.1,.2,.12],.01),m=`#e9eef5`;return c.gun=[null,[0,0,0]],c.gun0=[p().block(r,[0,.13,-.14],[.17,.17,.5]).block(m,[0,.13,-.43],[.12,.12,.16],.01).block(r,[0,.13,-.52],[.19,.19,.08],.02).as(1).block(C6,[0,.32,-.1],[.2,.22,.28]),[0,0,0],`gun`],c.gun1=[p().block(r,[0,.12,-.12],[.2,.2,.56]).block(m,[0,.24,-.08],[.1,.05,.36],.01).block(m,[0,.12,-.45],[.3,.1,.14],.01).block(r,[0,.12,-.54],[.42,.15,.07],.02).block(m,[0,.12,.2],[.16,.16,.1],.02).as(1).block(C6,[0,-.07,-.33],[.17,.24,.17],.02),[0,0,0],`gun`],c.gun2=[p().block(m,[0,.19,-.1],[.32,.32,.72],.05).block(r,[0,.19,.22],[.36,.36,.1],.04).block(r,[0,.19,-.44],[.38,.38,.09],.04).block(r,[0,.02,-.36],[.1,.1,.14],.01).block(r,[.1,.4,-.14],[.05,.1,.12],.01),[0,0,0],`gun`],c.balloon=[w6().as(1).block(C6,[0,.19,-.56],[.28,.28,.26],.06).block(C6,[0,.19,-.7],[.18,.18,.06],.02),[0,.19,-.44],`gun2`],c}function E6(e){let t=w6();return e.hat===`pet`?t.as(1).block(C6,[0,1.75,.01],[.56,.2,.54],.04).block(C6,[0,1.68,-.36],[.42,.05,.24],.02).as(0).block(e.badge,[0,1.76,-.265],[.14,.1,.03],0).block(e.trim,[0,1.86,.01],[.1,.04,.1],.01):e.hat===`helm`?t.as(1).block(C6,[0,1.75,0],[.62,.2,.62],.05).block(C6,[0,1.87,0],[.44,.08,.5],.03).as(0).block(e.trim,[0,1.92,0],[.12,.06,.52],.02).block(e.trim,[0,1.66,-.03],[.68,.05,.72],.02).block(`#ffffff`,[0,1.77,-.32],[.16,.12,.06],.02):e.hat===`caping`?t.as(1).block(C6,[0,1.68,0],[.96,.05,.96],.02).block(C6,[0,1.74,0],[.72,.08,.72],.02).block(C6,[0,1.82,0],[.46,.08,.46],.02).block(C6,[0,1.9,0],[.2,.08,.2],.02).as(0).block(e.trim,[0,1.655,0],[.56,.03,.54],0):t.as(1).block(C6,[0,1.69,0],[.76,.07,.74],.02).block(C6,[0,1.81,0],[.52,.2,.5],.035).as(0).block(e.trim,[0,1.75,0],[.54,.05,.52],0)}function eb(e,t){let n=parseInt(e.slice(1),16);return`#${[n>>16,n>>8&255,n&255].map(e=>Math.round(e*t).toString(16).padStart(2,`0`)).join(``)}`}var tb=[{id:`hujan`,name:`Jas Hujan`,note:`Seragam juru warna kota.`,need:0,look:f6},{id:`kebun`,name:`Tukang Kebun`,note:`Caping lebar dari Gerbang Taman.`,need:4,look:{...f6,coat:`#7fb35a`,trim:`#4a3524`,pants:`#5b4a3a`,badge:`#f6dfa4`,hat:`caping`}},{id:`pasar`,name:`Anak Pasar`,note:`Topi pet dan jaket malam.`,need:9,look:{...f6,coat:`#5b3f8c`,trim:`#201a33`,pants:`#2b2634`,badge:`#ffcf73`,hat:`pet`}},{id:`pabrik`,name:`Kru Pabrik`,note:`Helm dan rompi terang.`,need:16,look:{...f6,coat:`#f08a24`,trim:`#3d3a3a`,pants:`#40566b`,badge:`#f4f1e8`,hat:`helm`}},{id:`abu`,name:`Teman Kelabu`,note:`Dijahit dari abu yang sudah jinak.`,need:24,look:{...f6,coat:`#8b8e94`,trim:`#4d5057`,pants:`#5c5f66`,badge:`#d5d7db`,hat:`ember`}},{id:`emas`,name:`Juru Warna Emas`,note:`Untuk yang mengumpulkan semua tetes.`,need:36,look:{...f6,coat:`#e8b23c`,trim:`#6e2f20`,pants:`#4a2f3a`,badge:`#fff6dc`,hat:`ember`}}],nb=e=>tb.find(t=>t.id===e)??tb[0],rb={Digit1:1,Digit2:2,Digit3:4,Numpad1:1,Numpad2:2,Numpad3:4,Digit8:1,Digit9:2,Digit0:4},ib={Space:`jump`,KeyC:`dodge`,KeyF:`melee`},ab=class{yaw=0;pitch=-.12;touch;active=!1;free=!1;locked=!1;looked=0;keys=new Set;fireMouse=!1;fireTouch=!1;stick={x:0,y:0,run:!1};once={jump:!1,dodge:!1,melee:!1};cx=0;cy=0;edge=!1;el;set;on;constructor(e,t,n){this.el=e,this.set=t,this.on=n,this.touch=matchMedia(`(pointer: coarse)`).matches,addEventListener(`keydown`,e=>{if(e.code===`Escape`||e.code===`KeyP`){this.active&&!e.repeat&&(e.preventDefault(),this.on.pause());return}if(!this.active||e.ctrlKey||e.metaKey||e.altKey)return;let t=rb[e.code];if((t||e.code.startsWith(`Arrow`)||e.code===`Space`||e.code===`Enter`)&&e.preventDefault(),e.repeat)return;this.keys.add(e.code),this.useTouch(!1);let n=ib[e.code];t?this.on.press(t):n?this.move(n):e.code===`KeyQ`?this.on.weapon(-1):e.code===`KeyE`&&this.on.weapon(1)}),addEventListener(`keyup`,e=>{this.keys.delete(e.code);let t=rb[e.code];t&&this.active&&this.on.release(t)}),addEventListener(`blur`,()=>this.clear()),addEventListener(`mousemove`,e=>{this.active&&!this.touch&&(document.pointerLockElement===this.el?this.look(e.movementX,e.movementY,.0023):this.free&&(this.edge&&this.look(e.clientX-this.cx,e.clientY-this.cy,.0042),this.cx=e.clientX,this.cy=e.clientY,this.edge=!0))}),e.addEventListener(`mousedown`,e=>{!this.active||this.touch||e.button!==0&&e.button!==2||(!this.free&&document.pointerLockElement!==this.el?this.lock():e.button===2?this.move(`dodge`):this.fireMouse=!0)}),addEventListener(`mouseup`,e=>{e.button===0&&(this.fireMouse=!1)}),addEventListener(`wheel`,e=>{this.active&&!this.touch&&Math.abs(e.deltaY)>4&&this.on.weapon(e.deltaY>0?1:-1)},{passive:!0}),addEventListener(`contextmenu`,e=>{this.active&&e.preventDefault()}),addEventListener(`pointerdown`,e=>{e.pointerType===`touch`&&this.useTouch(!0)},!0),document.addEventListener(`pointerlockchange`,()=>{document.pointerLockElement===this.el&&(this.locked=!0),document.pointerLockElement!==this.el&&this.active&&!this.touch&&!this.free&&this.on.pause()}),document.addEventListener(`pointerlockerror`,()=>{this.locked||(this.free=!0)})}useTouch(e){e!==this.touch&&(this.touch=e,this.on.mode(e))}lock(){if(!(this.touch||this.free))try{this.el.requestPointerLock()?.catch?.(()=>{this.locked||(this.free=!0)})}catch{this.free=!0}}get needsClick(){return this.active&&!this.touch&&!this.free&&document.pointerLockElement!==this.el}unlock(){document.pointerLockElement&&document.exitPointerLock()}look(e,t,n){let r=this.set().sens;this.yaw-=e*n*r,this.pitch=Math.max(-1.2,Math.min(.85,this.pitch-t*n*r*(this.set().invertY?-1:1))),this.looked=performance.now()}setStick(e,t,n=!1){this.stick.x=e,this.stick.y=t,this.stick.run=n}move(e){this.active&&(this.once[e]=!0)}get firing(){return this.active&&(this.fireMouse||this.fireTouch||this.keys.has(`Enter`)||this.keys.has(`KeyJ`))}setFire(e){this.fireTouch=e}clear(){this.keys.clear(),this.fireMouse=this.fireTouch=this.edge=!1,this.setStick(0,0),this.once.jump=this.once.dodge=this.once.melee=!1,this.on.releaseAll()}read(e){let t=(...e)=>+!!e.some(e=>this.keys.has(e)),n=t(`KeyD`,`ArrowRight`)-t(`KeyA`,`ArrowLeft`),r=t(`KeyW`,`ArrowUp`)-t(`KeyS`,`ArrowDown`);if(this.touch&&(n+=this.stick.x,r-=this.stick.y),this.free&&!this.touch&&this.edge){let t=innerWidth*.14,n=this.cx<t?this.cx/t-1:this.cx>innerWidth-t?1-(innerWidth-this.cx)/t:0;this.yaw-=n*2.6*e}let i=this.once,{jump:a,dodge:o,melee:s}=i;return i.jump=i.dodge=i.melee=!1,{mx:n,mz:r,yaw:this.yaw,pitch:this.pitch,fire:this.firing,run:this.keys.has(`ShiftLeft`)||this.keys.has(`ShiftRight`)||this.touch&&this.stick.run,jump:a,dodge:o,melee:s}}},ob={music:.6,sfx:.85,sens:1,invertY:!1,assist:!0,autofire:!0,slowmix:!1,pattern:!1,mono:!1,shake:!0,flash:!0,lefty:!1,btn:1,quality:`auto`},sb=()=>({v:1,tutorial:!1,best:{},weaponsSeen:1,drops:{},look:`hujan`}),cb={done:1,clean:2,exact:4},lb=(e,t)=>cb.done|(e===0?cb.clean:0)|(t<=3?cb.exact:0),ub=e=>(e&1)+(e>>1&1)+(e>>2&1),db=(e,t)=>e.drops[String(t)]??(pb(e,t)?cb.done:0),fb=e=>{let t=0;for(let n=1;n<=12;n++)t+=ub(db(e,n));return t},pb=(e,t)=>e.best[String(t)]!==void 0,mb=(e,t)=>t===1||pb(e,t-1)||pb(e,t);function hb(e){for(let t=1;t<=12;t++)if(!pb(e,t))return t;return 12}var gb=e=>pb(e,8)?3:pb(e,4)?2:1;function _b(e){if(typeof e!=`object`||!e)return null;let t=e;if(t.v!==1)return null;let n=sb();if(n.tutorial=t.tutorial===!0,n.weaponsSeen=typeof t.weaponsSeen==`number`?Math.max(1,Math.min(3,Math.floor(t.weaponsSeen))):1,typeof t.best==`object`&&t.best!==null)for(let[e,r]of Object.entries(t.best)){let t=Number(e);Number.isInteger(t)&&t>=1&&t<=12&&typeof r==`number`&&Number.isFinite(r)&&r>0&&(n.best[e]=Math.round(r*10)/10)}if(typeof t.drops==`object`&&t.drops!==null)for(let[e,r]of Object.entries(t.drops))n.best[e]!==void 0&&typeof r==`number`&&Number.isInteger(r)&&r>=1&&r<=7&&(n.drops[e]=r|cb.done);if(typeof t.look==`string`){let e=tb.find(e=>e.id===t.look);e&&fb(n)>=e.need&&(n.look=e.id)}return n}var vb=e=>{let t=0x811c9dc5;for(let n=0;n<e.length;n++)t=Math.imul(t^e.charCodeAt(n),16777619);return(t>>>0).toString(36)};function yb(e){let t=btoa(JSON.stringify(e)).replace(/=+$/,``);return`TW1.${t}.${vb(t)}`}function bb(e){let t=/^TW1\.([A-Za-z0-9+/]+)\.([a-z0-9]+)$/.exec(e.replace(/\s+/g,``));if(!t||vb(t[1])!==t[2])return null;try{return _b(JSON.parse(atob(t[1])))}catch{return null}}function xb(e){try{let t=localStorage.getItem(e);return t?JSON.parse(t):null}catch{return null}}function Sb(e,t){try{return localStorage.setItem(e,JSON.stringify(t)),!0}catch{return!1}}var Cb=()=>_b(xb(`tw.progres`))??_b(xb(`tw.progres.lama`))??sb();function wb(e){let t=xb(`tw.progres`);return _b(t)&&Sb(`tw.progres.lama`,t),Sb(`tw.progres`,e)}var Tb=e=>Sb(`tw.setelan`,e),Eb={segitiga:`<path d="M12 3.2 21.4 20H2.6Z"/>`,lingkaran:`<circle cx="12" cy="12" r="9"/>`,persegi:`<rect x="3.6" y="3.6" width="16.8" height="16.8"/>`},e8=(e,t=T[e])=>`<svg class="sim" viewBox="0 0 24 24" aria-hidden="true" fill="${t}" stroke="#fff" stroke-width="2.4" stroke-linejoin="round">${Eb[E[e]]}</svg>`,t8=e=>D(e).map(e=>e8(e)).join(``),n8=e=>`<svg class="ik" viewBox="0 0 24 24" aria-hidden="true" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round">${e}</svg>`,r8={heart:`<svg class="hati" viewBox="0 0 24 24" aria-hidden="true"><path d="M12 21C5 15.4 2.4 12 2.4 8.3A5 5 0 0 1 12 6.4a5 5 0 0 1 9.6 1.9C21.6 12 19 15.4 12 21Z"/></svg>`,pause:n8(`<path d="M8 5v14M16 5v14"/>`),lock:n8(`<rect x="5" y="11" width="14" height="9" rx="2"/><path d="M8 11V8a4 4 0 0 1 8 0v3"/>`),back:n8(`<path d="M15 5l-7 7 7 7"/>`),crown:n8(`<path d="M4 18h16M4 15l-1-8 5 4 4-6 4 6 5-4-1 8Z"/>`),drop:`<svg class="ik" viewBox="0 0 24 24" aria-hidden="true" fill="currentColor"><path d="M12 2.5c4 5.2 6.5 8.4 6.5 12a6.5 6.5 0 0 1-13 0c0-3.6 2.5-6.8 6.5-12Z"/></svg>`,arrow:`<svg class="panah" viewBox="0 0 24 24" aria-hidden="true"><path d="M12 2 21 20 12 15.5 3 20Z"/></svg>`,phone:n8(`<rect x="2.5" y="7" width="19" height="10" rx="2"/><path d="M18.5 12h.01"/>`),jump:n8(`<path d="M12 15V4M7 9l5-5 5 5M5 20h14"/>`),dodge:n8(`<path d="M19.5 12a7.5 7.5 0 1 1-2.4-5.5M19.5 3v4.5H15"/>`),brush:n8(`<path d="M20 4 11 13M11 13c-3-1-5.5.5-6 3.5-.2 1.500-1 2.500-2 3 4 .8 8 0 9-3 .4-1.300 0-2.500-1-3.500Z"/>`),drops:`<svg class="tetes" viewBox="0 0 24 24" aria-hidden="true"><path d="M12 2.500c4 5.200 6.500 8.400 6.500 12a6.500 6.500 0 0 1-13 0c0-3.600 2.500-6.800 6.500-12Z"/></svg>`,run:n8(`<path d="M4 7l6 5-6 5M12 7l6 5-6 5"/>`),guns:[n8(`<path d="M3 8h13l5 2v3h-9l-1 6H6l1-6H3Z"/>`),n8(`<path d="M4 9h9v3H9l-1 7H5l1-7H4Z"/><path d="M16 8l5-3M16 10.5h5M16 13l5 3"/>`),n8(`<circle cx="16" cy="9" r="5"/><path d="M16 14l-1 2h2ZM12 12l-8 7"/>`)]},Y=(e,t)=>e.querySelector(t),i8={1:`var(--merah)`,2:`var(--kuning)`,4:`var(--biru)`},a8=class{el;input;cans;edges=[];last={};shoutT=0;hintT=0;dryT=-9;clock=0;wrongs=0;sim=null;constructor(e,t,n){this.input=t;let r=this.el=document.createElement(`div`);r.id=`hud`,r.hidden=!0,r.innerHTML=`
      <div id="luka"></div>
      <div class="zona" id="zona-gerak"></div><div class="zona" id="zona-bidik"></div>
      <div id="tepian"></div>
      <div id="hati" role="img">${`<span>${r8.heart}</span>`.repeat(3)}</div>
      <div id="ukur"><div class="baris teks"><span class="nama"></span><span class="persen"></span></div><div class="tabung"><div class="isi"></div><div class="target"></div></div></div>
      <div id="kartu" hidden><b></b><span></span><div class="maju"></div></div>
      <div id="seru" hidden><b></b><span></span></div>
      <div id="bidik"><svg class="silang" viewBox="-23 -23 46 46"><circle class="luar" r="11"/><circle class="cin" r="11"/><circle class="titik" r="3.4"/><path class="paku" d="M0-21v4M0 21v-4M-21 0h4M21 0h-4"/></svg><div class="resep"></div></div>
      <div id="racik"></div><div id="klik" hidden>Klik layar untuk membidik</div>
      <div id="tongkat"><i></i></div>
      <button id="tembak" aria-label="Tembak">${r8.drop}</button>
      <div id="gerak"><button data-g="jump" aria-label="Lompat">${r8.jump}</button><button data-g="dodge" aria-label="Menghindar">${r8.dodge}</button><button data-g="melee" aria-label="Sapuan kuas">${r8.brush}</button></div>
      <div id="cat">${S.map((e,t)=>`<button class="kaleng" data-b="${e}" style="--c:${i8[e]}" aria-label="Cat ${w[e]}"><span class="cairan"></span>${e8(e)}<kbd>${t+1}</kbd></button>`).join(``)}</div>
      <button id="senjata" hidden aria-label="Ganti senjata"></button>
      <button id="jeda" aria-label="Jeda">${r8.pause}</button>`,e.append(r),this.cans=[...r.querySelectorAll(`.kaleng`)];for(let e of this.cans){let t=Number(e.dataset.b);e.addEventListener(`pointerdown`,r=>{r.preventDefault(),e.setPointerCapture(r.pointerId),n.press(t)});for(let r of[`pointerup`,`pointercancel`])e.addEventListener(r,()=>n.release(t))}for(let e of r.querySelectorAll(`#gerak button`))e.addEventListener(`pointerdown`,n=>{n.preventDefault(),t.move(e.dataset.g)});Y(r,`#senjata`).addEventListener(`pointerdown`,e=>{e.preventDefault(),n.weapon()}),Y(r,`#jeda`).addEventListener(`click`,()=>n.pause()),this.bindTouch();let i=Y(r,`#tepian`);for(let e=0;e<6;e++){let e=document.createElement(`div`);e.className=`tepi`,e.innerHTML=`${r8.arrow}<div class="tag"></div>`,e.hidden=!0,i.append(e),this.edges.push(e)}}bindTouch(){let e=Y(this.el,`#zona-gerak`),t=Y(this.el,`#zona-bidik`),n=Y(this.el,`#tembak`),r=Y(this.el,`#tongkat`),i=Y(r,`i`),a=-1,o=0,s=0,c=!1,l=()=>{a=-1,c=!1,r.classList.remove(`lari`),this.input.setStick(0,0),i.style.translate=`-50% -50%`,this.restStick()};e.addEventListener(`pointerdown`,t=>{a>=0||!this.input.active||(a=t.pointerId,o=t.clientX,s=t.clientY,e.setPointerCapture(a),r.style.left=`${o}px`,r.style.top=`${s}px`,r.style.opacity=`1`)}),e.addEventListener(`pointermove`,e=>{if(e.pointerId!==a)return;let t=r.offsetWidth*.42,n=e.clientX-o,l=e.clientY-s,u=Math.hypot(n,l),d=u>t?t/u:1;i.style.translate=`calc(-50% + ${n*d}px) calc(-50% + ${l*d}px)`;let f=Math.min(1,u/t),p=f<.12?0:(f-.12)/.88,m=u>t*(c?1.15:1.5)&&l<0;m!==c&&(c=m,r.classList.toggle(`lari`,c)),this.input.setStick(u?n/u*p:0,u?l/u*p:0,c)});for(let t of[`pointerup`,`pointercancel`])e.addEventListener(t,e=>{e.pointerId===a&&l()});let u=(e,t)=>{let n=-1,r=0,i=0;e.addEventListener(`pointerdown`,a=>{n>=0||!this.input.active||(a.preventDefault(),n=a.pointerId,r=a.clientX,i=a.clientY,e.setPointerCapture(n),t&&(this.input.setFire(!0),e.classList.add(`tekan`)))}),e.addEventListener(`pointermove`,e=>{e.pointerId===n&&(this.input.look(e.clientX-r,e.clientY-i,.0058),r=e.clientX,i=e.clientY)});for(let r of[`pointerup`,`pointercancel`])e.addEventListener(r,r=>{r.pointerId===n&&(n=-1,t&&(this.input.setFire(!1),e.classList.remove(`tekan`)))})};u(t,!1),u(n,!0),addEventListener(`resize`,()=>this.restStick())}restStick(){let e=Y(this.el,`#tongkat`),t=!this.el.classList.contains(`kidal`);e.style.left=t?`104px`:`${innerWidth-104}px`,e.style.top=`${innerHeight-96}px`,e.style.opacity=`.55`}layout(e,t){this.el.classList.toggle(`sentuh`,t),this.el.classList.toggle(`kidal`,e.lefty),this.el.style.setProperty(`--b`,String(e.btn)),this.restStick()}start(e){this.sim=e,this.last={},this.el.hidden=!1,this.el.classList.remove(`usai`),this.shoutT=this.hintT=this.wrongs=0,this.dryT=-9,Y(this.el,`#seru`).hidden=!0,Y(this.el,`#kartu`).hidden=!0,Y(this.el,`#luka`).className=``,this.edges.forEach(e=>{e.hidden=!0})}curtainCall(){this.el.classList.add(`usai`),Y(this.el,`#kartu`).hidden=!0,this.hintT=0}hide(){this.el.hidden=!0}shout(e,t,n=2.4){let r=Y(this.el,`#seru`);Y(r,`b`).textContent=e,Y(r,`span`).textContent=t,Y(r,`span`).hidden=!t,r.hidden=!1,r.className=``,r.offsetWidth,r.className=`masuk`,this.shoutT=n}hint(e,t,n){let r=Y(this.el,`#kartu`);Y(r,`b`).textContent=e,Y(r,`span`).textContent=t,Y(r,`.maju`).innerHTML=``,r.hidden=!1,this.hintT=n}handle(e,t){let n=this.sim,r=Y(this.el,`#bidik`),i=(e,t)=>{e.classList.remove(t),e.offsetWidth,e.classList.add(t)};for(let a of e)switch(a.t){case`match`:i(r,`kena`);break;case`wrong`:i(r,`salah`),this.wrongs++<3&&this.hint(`Warna tidak cocok`,`Musuh kebal 3 detik. Resepnya: ${D(a.want).map(e=>w[e].toLowerCase()).join(` + `)}.`,2.6);break;case`hurt`:i(Y(this.el,`#hati`),`kena`),t&&i(Y(this.el,`#luka`),`kena`);break;case`dry`:this.cans.forEach((e,t)=>{n.tanks[t]<5&&n.mixer.color&S[t]&&i(e,`kering`)}),this.clock-this.dryT>7&&(this.dryT=this.clock,this.hint(`Tangki kering`,`Berdiri di lantai yang sudah berwarna untuk mengisi ulang.`,3));break;case`areaEnter`:if(n.tutorial)break;a.area===0?this.shout(n.def.name,n.def.hint,3.6):n.boss?this.shout(ue[n.boss.kind],n.boss.locked?`Kalahkan bagian kecilnya dulu.`:`Simbolnya berganti di setiap babak.`,3):this.shout(`Area ${a.area+1}`,`Warnai sampai 80%.`,2),n.def.id===1&&a.area===1&&this.hint(`Lari cepat`,this.input.touch?`Dorong tongkat jauh ke depan.`:`Tahan Shift sambil maju.`,5),n.def.id===2&&a.area===1&&this.hint(`Sapuan kuas`,`${this.input.touch?`Ketuk tombol kuas`:`Tekan F`} saat musuh dekat. Tidak memakai cat dan menepis bola abu.`,6);break;case`areaDone`:{let e=a.area<n.layout.areas.length-1;this.shout(n.tutorial?`Siap bertugas!`:n.def.areas[a.area].boss?`Bos luntur!`:e?`Area berwarna!`:`Kota berwarna lagi!`,e?`Gerbang terbuka. Ikuti panah.`:``,2.4);break}case`bossPhase`:this.shout(`Babak baru`,`Simbolnya berganti.`,1.5)}}put(e,t,n){this.last[e]!==t&&(this.last[e]=t,n())}update(e,t,n){this.clock+=n;let r=this.el,i=e.mixer.color;if(this.shoutT>0&&(this.shoutT-=n)<=0){let e=Y(r,`#seru`);e.className=`keluar`,setTimeout(()=>{this.shoutT<=0&&(e.hidden=!0)},420)}this.put(`hati`,e.hearts,()=>{let t=Y(r,`#hati`);[...t.children].forEach((t,n)=>t.classList.toggle(`hilang`,n>=e.hearts)),t.setAttribute(`aria-label`,`${e.hearts} hati`),Y(r,`#luka`).classList.toggle(`gawat`,e.hearts===1)});let a=e.boss,o=Y(r,`#ukur`);this.put(`ukurAda`,!e.tutorial,()=>{o.hidden=!!e.tutorial}),this.put(`mode`,a?a.kind:`a${e.area}`,()=>{if(Y(o,`.nama`).textContent=a?ue[a.kind]:e.areaDone[e.area]&&e.info().def.boss?`Selesai`:`Area ${e.area+1} dari ${e.layout.areas.length}`,Y(o,`.target`).hidden=!!a,o.querySelectorAll(`.batas`).forEach(e=>e.remove()),a)for(let e=1;e<a.phases;e++){let t=document.createElement(`div`);t.className=`batas`,t.style.left=`${e/a.phases*100}%`,Y(o,`.tabung`).append(t)}});let s=a?a.left:e.coverage(),c=Math.floor(s*100+1e-6);this.put(`persen`,a?`b${a.locked}${a.core}${a.parts.map(e=>e.alive?e.pig:0).join(``)}`:c,()=>{Y(o,`.persen`).innerHTML=a?a.locked?a.parts.filter(e=>e.alive).map(e=>`<span class="tag">${t8(e.pig)}</span>`).join(``):`<span class="tag">${t8(a.core)}</span>`:`${c}%`}),this.put(`isi`,Math.round(s*500),()=>{Y(o,`.isi`).style.width=`${s*100}%`}),this.put(`isiWarna`,a?99:i,()=>{Y(o,`.isi`).style.background=a?`#fff`:T[i]}),this.cans.forEach((t,n)=>{let r=Math.round(e.tanks[n])/100;this.put(`t${n}`,r,()=>t.style.setProperty(`--l`,String(r))),this.put(`k${n}`,(i&S[n])!==0,()=>t.classList.toggle(`aktif`,(i&S[n])!==0))}),this.put(`gulung`,e.player.rollWait>0,()=>Y(r,`#gerak [data-g=dodge]`).classList.toggle(`tunggu`,e.player.rollWait>0)),this.put(`isiulang`,e.refilling,()=>Y(r,`#cat`).classList.toggle(`isi`,e.refilling));let l=e.mixer.openness(e.time),u=Y(r,`#racik`);this.put(`chip`,`${i}${l>0}`,()=>{let e=D(i);u.innerHTML=e.map(e=>e8(e)).join(`<b>+</b>`)+(l>0?`<b>+</b><span class="slot"></span>`:``)+`<span class="contoh" style="background:${T[i]}"></span><span>${w[i]}</span>`,Y(r,`#bidik .resep`).innerHTML=t8(i),Y(r,`#bidik .titik`).style.fill=T[i]}),l>0&&u.style.setProperty(`--w`,l.toFixed(2)),this.put(`cocok`,e.aim.match,()=>Y(r,`#bidik`).classList.toggle(`cocok`,e.aim.match)),this.put(`senjata`,e.weapon*10+e.opts.weapons,()=>{let t=Y(r,`#senjata`);t.hidden=e.opts.weapons<2,t.innerHTML=`<kbd>Q</kbd>${r8.guns[e.weapon]}<span>${gt[e.weapon].short}</span>`});let d=Y(r,`#kartu`),f=e.tutorial?.step_;this.hintT>0&&(this.hintT-=n),f&&this.hintT<=0?this.put(`langkah`,`${f.id}${this.input.touch}`,()=>{Y(d,`b`).textContent=f.title,Y(d,`span`).textContent=this.input.touch?f.hp:f.desk,Y(d,`.maju`).innerHTML=nt.map((t,n)=>`<i class="${n<e.tutorial.index?`ok`:``}"></i>`).join(``)}):this.hintT>0&&(this.last.langkah=``);let p=!!f||this.hintT>0;this.put(`kartu`,p,()=>{d.hidden=!p}),this.put(`klik`,this.input.needsClick,()=>{Y(r,`#klik`).hidden=!this.input.needsClick}),this.put(`sorot`,f?f.keys.join():``,()=>{let e=f?.keys??[];this.cans.forEach((t,n)=>t.classList.toggle(`sorot`,e.includes(`cat${n+1}`)||e.includes(`campur`)&&n<2));for(let[t,n]of[[`jump`,`lompat`],[`dodge`,`hindar`]])Y(r,`#gerak [data-g=${t}]`).classList.toggle(`sorot`,e.includes(n))}),this.drawEdges(e,t)}drawEdges(e,t){let n=[],r=e.player;for(let t of e.enemies)t.born<=0&&t.kind!==`papan`&&n.push({x:t.x,y:t.y+1,z:t.z,pig:t.pig,d:Math.hypot(t.x-r.x,t.z-r.z)});e.boss&&e.boss.state!==`melt`&&n.push({x:e.boss.x,y:2,z:e.boss.z,pig:e.boss.locked?0:e.boss.core,d:0});let i=e.info().exit;i&&e.areaDone[e.area]&&n.push({x:i.x,y:1.5,z:i.z,pig:0,d:0}),e.tutorial?.marker&&n.push({...e.tutorial.marker,y:1,pig:0,d:0}),n.sort((e,t)=>e.d-t.d);let a=0,o=innerWidth,s=innerHeight;for(let e of n){if(a>=this.edges.length)break;let n=t.project(e.x,e.y,e.z);if(!n.behind&&n.x>10&&n.x<o-10&&n.y>0&&n.y<s)continue;let r=n.x-o/2,i=n.y-s/2;n.behind&&(r=-r,i=Math.abs(i)+s*.3);let c=Math.min((o/2-52)/Math.max(1,Math.abs(r)),(s/2-78)/Math.max(1,Math.abs(i))),l=o/2+r*c,u=s/2+i*c,d=Math.atan2(i,r),f=this.edges[a];f.hidden=!1,f.style.transform=`translate(${l.toFixed(0)}px,${u.toFixed(0)}px)`,f.firstElementChild.style.transform=`translate(${(Math.cos(d)*32).toFixed(0)}px,${(Math.sin(d)*27).toFixed(0)}px) rotate(${(d+Math.PI/2).toFixed(2)}rad)`,this.put(`e${a}`,e.pig,()=>{let t=Y(f,`.tag`);t.innerHTML=e.pig?t8(e.pig):``,t.hidden=!e.pig}),a++}for(;a<this.edges.length;a++)this.edges[a].hidden=!0}},o8=e=>`${Math.floor(e/60)}:${String(Math.floor(e%60)).padStart(2,`0`)}`,s8=[[cb.done,`Level tamat`],[cb.clean,`Tanpa mengulang area`],[cb.exact,`Paling banyak 3 warna salah`]],c8=e=>`<span class="baristetes" aria-label="${s8.filter(([t])=>e&t).length} dari 3 tetes">${s8.map(([t])=>`<i class="${e&t?`dapat`:``}">${r8.drops}</i>`).join(``)}</span>`,l8=[[`Bergerak`,`W A S D`,`Jempol kiri`],[`Lari cepat`,`Shift + maju`,`Dorong tongkat jauh ke depan`],[`Lompat`,`Spasi`,`Tombol panah atas`],[`Berguling, kebal sesaat`,`C atau klik kanan`,`Tombol panah melingkar`],[`Bidik dan tembak`,`Mouse, tahan klik kiri`,`Jempol kanan, tombol tetes`],[`Sapuan kuas jarak dekat`,`F`,`Tombol kuas`],[`Pilih cat, tekan dua untuk meracik`,`1 2 3`,`Tombol simbol`],[`Ganti senjata`,`Q E atau roda mouse`,`Tombol senjata`],[`Jeda`,`Esc atau P`,`Tombol jeda`]],u8=[[`Kelabu`,`Mundur sebentar lalu menerkam. Berguling ke samping saat ia condong ke belakang.`],[`Pelompat`,`Lingkaran putih menandai tempat ia akan mendarat.`],[`Tameng`,`Merunduk di balik perisai lalu menyeruduk lurus. Setelah itu ia kelelahan.`],[`Bunglon`,`Resepnya berganti tiap 5 detik. Simbol berkedip sebelum berubah.`]],d8=[1,2,4,3,6,2,3,1,5,4,6,5],f8=class{el;on;back=null;open=null;constructor(e,t){this.on=t,this.el=document.createElement(`div`),this.el.id=`menu`,this.el.hidden=!0,e.append(this.el),addEventListener(`keydown`,e=>{e.code===`Escape`&&this.back&&!e.repeat&&(e.preventDefault(),e.stopImmediatePropagation(),this.on.sound(`back`),this.back())},!0)}show(e,t,n,r){this.open=e,this.back=n,this.el.hidden=!1,this.el.className=`m-${e}`,this.el.innerHTML=t,this.el.querySelectorAll(`[data-do]`).forEach(e=>e.addEventListener(`click`,()=>{let t=e.dataset.do;this.on.sound(t===`kembali`?`back`:`tap`),t===`kembali`?n?.():r[t]?.(e)})),this.el.querySelector(`.utama, .kini`)?.focus({preventScroll:!0})}close(){this.open=null,this.back=null,this.el.hidden=!0,this.el.innerHTML=``}title(){let e=this.on.progress(),t=hb(e),n=!e.tutorial&&!pb(e,1),r=pb(e,12),i=[[`W`,1],[`A`,3],[`R`,2],[`N`,6],[`A`,4]].map(([e,t])=>`<i style="--c:${T[t]}">${e}</i>`).join(``);this.show(`judul`,`<div class="layar judul"><h1 class="logo" aria-label="Tembak Warna"><span>TEMBAK</span><span>${i}</span></h1>
      <div><p>Kota ini jadi abu-abu. Racik catmu, cocokkan simbolnya, dan kembalikan warnanya.</p><div class="bawah">
        <button class="tbl utama" data-do="main">${n?`Mulai main`:r?`Main lagi`:`Lanjut level ${t}`}</button>
        <button class="tbl" data-do="level">Pilih level</button><button class="tbl" data-do="lemari">Lemari</button></div>
        <nav class="kecil"><button data-do="panduan">Cara main</button><button data-do="setelan">Pengaturan</button><button data-do="kredit">Kredit</button></nav></div></div>`,null,{lemari:()=>this.wardrobe(),panduan:()=>this.guide(()=>this.title()),kredit:()=>this.credits(),main:()=>r?this.levels():this.on.play(n?0:t),level:()=>this.levels(),setelan:()=>this.settings(()=>this.title())})}levels(){let e=this.on.progress(),t=hb(e),n=p.map(n=>`<section><h2>${n.name}</h2><p>${n.note}</p><div class="kisi">${n.levels.map(n=>{let r=mb(e,n.id),i=pb(e,n.id);return`<button class="kartulevel ${n.id===t&&!i?`kini`:``}" data-do="main" data-id="${n.id}" ${r?``:`disabled`} ${i?`style="--c:${T[d8[n.id-1]]}"`:``}>
        <span class="warna">${n.id}${n.boss?r8.crown:``}</span><span class="nama">${n.name}<small>${i?`Terbaik ${o8(e.best[String(n.id)])}`:r?`Belum diwarnai`:`Terkunci`}</small>${r?c8(db(e,n.id)):``}</span></button>`}).join(``)}</div></section>`).join(``);this.show(`level`,`<div class="layar kertas"><header class="kepala"><button class="bulat" data-do="kembali" aria-label="Kembali">${r8.back}</button><h1>Pilih level</h1><span class="jumlah">${r8.drops}${fb(e)}/36</span><button class="tbl" data-do="latihan" style="margin-left:auto">Tutorial</button></header><div class="dunia">${n}</div></div>`,()=>this.title(),{main:e=>this.on.play(Number(e.dataset.id)),latihan:()=>this.on.play(0)})}pause(e){this.show(`jeda`,`<div class="layar gelap"><div class="panel"><h1>Jeda</h1><p>${e}</p><div class="aksi"><button class="tbl utama" data-do="lanjut">Lanjut main</button><button class="tbl" data-do="ulang">Ulangi level</button><button class="tbl" data-do="panduan">Cara main</button><button class="tbl" data-do="setelan">Pengaturan</button><button class="tbl" data-do="keluar">Ke menu utama</button></div></div></div>`,()=>this.on.resume(),{panduan:()=>this.guide(()=>this.pause(e)),lanjut:()=>this.on.resume(),ulang:()=>this.on.restart(),keluar:()=>this.on.toTitle(),setelan:()=>this.settings(()=>this.pause(e))})}lose(e,t){this.show(`kalah`,`<div class="layar gelap"><div class="panel"><h1>Hatimu habis</h1><p>${t}</p><div class="aksi"><button class="tbl utama" data-do="ulang">Ulangi area ${e}</button><button class="tbl" data-do="keluar">Ke menu utama</button></div></div></div>`,null,{ulang:()=>this.on.retryArea(),keluar:()=>this.on.toTitle()})}win(e){let t=e.level===12,n=e.weapon===null?null:gt[e.weapon],r=e.best!==null&&e.time<e.best;this.show(`tamat`,`<div class="layar gelap"><div class="panel"><h1>${e.level===0?`Tutorial selesai`:t?`Seluruh kota berwarna`:`Level ${e.level} tamat`}</h1>
      ${e.level===0?`<p>Gerbang Taman menunggu. Cocokkan simbol, warnai lantai, dan jaga hatimu.</p>`:`<div class="angka"><div style="--c:var(--biru)"><b>${o8(e.time)}</b><span>${r?`Waktu, rekor baru`:e.best===null?`Waktu`:`Waktu, terbaik ${o8(e.best)}`}</span></div><div style="--c:var(--merah)"><b>${e.wrong}</b><span>Warna salah</span></div><div style="--c:var(--kuning)"><b>${e.deaths}</b><span>Ulang area</span></div></div>`}
      ${e.level?`<ul class="tetesan">${s8.map(([t,n],r)=>`<li class="${e.has&t?`dapat`:``} ${e.has&t&&!(e.had&t)?`baru`:``}" style="--i:${r}">${r8.drops}<span>${n}</span></li>`).join(``)}</ul>`:``}
      ${e.outfit?`<div class="hadiah">${r8.drops}<div><b>Pakaian baru: ${e.outfit.name}</b><br>${e.outfit.note} Ganti di Lemari.</div></div>`:``}
      ${n?`<div class="hadiah">${r8.guns[e.weapon]}<div><b>Senjata baru: ${n.name}</b><br>${n.note} Ganti dengan Q, roda mouse, atau tombol senjata.</div></div>`:``}
      ${t?`<p>Taman, pasar, dan pabrik sudah hidup lagi. Terima kasih sudah bermain.</p>`:``}
      ${e.storageOk?``:`<p><b>Browser ini menolak menyimpan data.</b> Salin kode cadangan di Pengaturan sebelum menutup tab.</p>`}
      <div class="aksi">${t?`<button class="tbl utama" data-do="level">Pilih level</button>`:`<button class="tbl utama" data-do="lanjut">Level ${e.level+1}</button>`}<button class="tbl" data-do="ulang">Ulangi</button><button class="tbl" data-do="keluar">Ke menu utama</button></div></div></div>`,null,{lanjut:()=>this.on.play(e.level+1),ulang:()=>this.on.restart(),keluar:()=>this.on.toTitle(),level:()=>this.levels()})}wardrobe(){let e=this.on.progress(),t=fb(e),n=Object.keys(e.best).length;this.on.closeUp(!0),this.show(`lemari`,`<div class="layar lemari"><div class="putaran" aria-hidden="true"></div><div class="papan"><header class="kepala"><button class="bulat" data-do="kembali" aria-label="Kembali">${r8.back}</button><h1>Lemari Rona</h1><span class="jumlah">${r8.drops}${t}/36</span></header>
      <p>Rona, 17 tahun, juru warna termuda di kota. Topi dan sepatunya selalu ikut warna cat yang dipakai. ${n?`Sudah menghidupkan ${n} dari 12 tempat.`:`Tugas pertamanya menunggu di Gerbang Taman.`}</p>
      <div class="gantungan" role="radiogroup" aria-label="Pakaian">${tb.map(n=>`<button role="radio" aria-checked="${n.id===e.look}" data-do="pakai" data-o="${n.id}" ${t>=n.need?``:`disabled`} style="--a:${n.look.coat};--b2:${n.look.trim};--c:${n.look.pants}"><i></i><span><b>${n.name}</b><small>${t>=n.need?n.note:`Terbuka dengan ${n.need} tetes`}</small></span></button>`).join(``)}</div></div></div>`,()=>{this.on.closeUp(!1),this.title()},{pakai:e=>{let t=tb.find(t=>t.id===e.dataset.o);this.on.wear(t),this.el.querySelectorAll(`[data-o]`).forEach(t=>t.setAttribute(`aria-checked`,String(t===e)))}});let r=this.el.querySelector(`.putaran`),i=-1,a=0;r.addEventListener(`pointerdown`,e=>{i=e.pointerId,a=e.clientX,r.setPointerCapture(i)}),r.addEventListener(`pointermove`,e=>{e.pointerId===i&&(this.on.spin((e.clientX-a)*.012),a=e.clientX)});for(let e of[`pointerup`,`pointercancel`])r.addEventListener(e,()=>{i=-1});r.addEventListener(`wheel`,e=>this.on.spin(e.deltaY*.003),{passive:!0})}guide(e){let t=[3,6,5].map(e=>`<li><span class="rumus">${t8(e)}</span><i style="background:${T[e]}"></i>${{3:`Oranye`,6:`Hijau`,5:`Ungu`}[e]}</li>`).join(``);this.show(`panduan`,`<div class="layar kertas"><header class="kepala"><button class="bulat" data-do="kembali" aria-label="Kembali">${r8.back}</button><h1>Cara main</h1></header><div class="setelan panduan">
      <section><h2>Tujuan</h2><p>Warnai 80% lantai setiap area dan luluhkan musuh yang datang. Simbol di atas musuh adalah resepnya. Berdiri di atas cat mengisi ulang tangki.</p><h2>Racikan</h2><ul class="racikan">${t}</ul><h2>Tetes</h2><p>Setiap level menyimpan tiga tetes: tamat, tanpa mengulang area, dan paling banyak 3 warna salah. Tetes membuka pakaian di Lemari.</p></section>
      <section><h2>Kontrol</h2><table><thead><tr><th>Gerak</th><th>Laptop dan PC</th><th>HP</th></tr></thead><tbody>${l8.map(e=>`<tr><th scope="row">${e[0]}</th><td>${e[1]}</td><td>${e[2]}</td></tr>`).join(``)}</tbody></table></section>
      <section class="lebar"><h2>Musuh</h2><dl>${u8.map(e=>`<div><dt>${e[0]}</dt><dd>${e[1]}</dd></div>`).join(``)}</dl></section></div></div>`,e,{})}credits(){this.show(`kredit`,`<div class="layar kertas"><header class="kepala"><button class="bulat" data-do="kembali" aria-label="Kembali">${r8.back}</button><h1>Kredit</h1></header><div class="setelan">
      <section><h2>Tembak Warna</h2><p>Game ini memakai karakter, kota, animasi, musik, dan suara yang seluruhnya dibuat dengan kode. Tidak ada berkas gambar, model, atau rekaman dari pihak lain.</p></section>
      <section><h2>Perangkat lunak dan huruf</h2><dl><div><dt>three.js</dt><dd>Mesin 3D, lisensi MIT. © three.js authors</dd></div><div><dt>Dela Gothic One</dt><dd>Huruf judul, SIL Open Font License 1.1. © The Dela Gothic Project Authors</dd></div><div><dt>Atkinson Hyperlegible</dt><dd>Huruf isi, SIL Open Font License 1.1. © Braille Institute of America, Inc.</dd></div></dl><p><a href="./lisensi.txt" target="_blank" rel="noopener">Baca teks lisensi lengkap</a></p></section></div></div>`,()=>this.title(),{})}crash(){this.show(`gangguan`,`<div class="layar gelap"><div class="panel"><h1>Ada gangguan</h1><p>Game berhenti karena kesalahan. Level yang sudah tamat tetap tersimpan.</p><div class="aksi"><button class="tbl utama" data-do="muat">Muat ulang</button></div></div></div>`,null,{muat:()=>location.reload()})}settings(e){let t=this.on.settings(),n=(e,n,r=``)=>`<label class="baris2"><span>${n}${r?`<small>${r}</small>`:``}</span><input type="checkbox" class="sakelar" id="s-${e}" data-k="${e}" ${t[e]?`checked`:``}></label>`,r=(e,n,r,i,a)=>`<label class="baris2"><span>${n}</span><input type="range" id="s-${e}" data-k="${e}" min="${r}" max="${i}" step="${a}" value="${t[e]}"></label>`;this.show(`setelan`,`<div class="layar kertas"><header class="kepala"><button class="bulat" data-do="kembali" aria-label="Kembali">${r8.back}</button><h1>Pengaturan</h1></header><div class="setelan">
      <section><h2>Kontrol</h2>${r(`sens`,`Kecepatan bidik`,.3,2.5,.05)}${n(`assist`,`Bantuan bidik`)}${n(`autofire`,`Tembak otomatis di HP`,`Menembak saat bidikan mengenai musuh dan warnanya cocok.`)}${n(`invertY`,`Balik arah atas-bawah`)}${n(`lefty`,`Tata letak kidal`,`Menukar sisi tombol sentuh.`)}${r(`btn`,`Ukuran tombol sentuh`,.8,1.35,.05)}</section>
      <section><h2>Aksesibilitas</h2>${n(`pattern`,`Mode simbol`,`Cat di lantai dan dinding bermotif simbol, tanda musuh lebih besar.`)}${n(`mono`,`Tampilan hitam-putih`)}${n(`slowmix`,`Racik santai`,`Musuh melambat selama kamu meracik.`)}${n(`shake`,`Guncangan layar`)}${n(`flash`,`Kilatan layar`)}</section>
      <section><h2>Suara dan gambar</h2>${r(`music`,`Musik`,0,1,.05)}${r(`sfx`,`Efek suara`,0,1,.05)}<div class="baris2"><span>Kualitas gambar<small>Berlaku mulai level berikutnya.</small></span><div class="pilih">${[`auto`,`rendah`,`tinggi`].map(e=>`<button data-do="q" data-q="${e}" aria-pressed="${t.quality===e}">${e[0].toUpperCase()+e.slice(1)}</button>`).join(``)}</div></div></section>
      <section><h2>Data</h2><div class="baris2"><span>Kode cadangan<small>Pindahkan progres ke browser lain.</small></span><button class="tbl" data-do="kode">Buka</button></div><div class="baris2"><span>Data permainan<small>${x()} catatan di browser ini, tanpa data pribadi.</small></span><button class="tbl" data-do="data">Salin</button></div><p class="kabar" id="kabar" role="status"></p></section></div></div>`,e,{q:e=>{this.on.setSettings({...this.on.settings(),quality:e.dataset.q}),this.el.querySelectorAll(`[data-q]`).forEach(t=>t.setAttribute(`aria-pressed`,String(t===e)))},kode:()=>this.backup(()=>this.settings(e)),data:()=>{let e=this.el.querySelector(`#kabar`);p8(b()).then(t=>{e.textContent=t?`Data permainan tersalin.`:`Browser menolak menyalin.`})}}),this.el.querySelectorAll(`[data-k]`).forEach(e=>e.addEventListener(`input`,()=>{this.on.setSettings({...this.on.settings(),[e.dataset.k]:e.type===`checkbox`?e.checked:Number(e.value)})}))}backup(e){this.show(`kode`,`<div class="layar kertas"><header class="kepala"><button class="bulat" data-do="kembali" aria-label="Kembali">${r8.back}</button><h1>Kode cadangan</h1></header><div class="setelan">
      <section><h2>Simpan progres ini</h2><p>Salin kode ini dan simpan di tempat aman.</p><textarea id="keluar" readonly></textarea><p style="margin-top:12px"><button class="tbl" data-do="salin">Salin kode</button></p></section>
      <section><h2>Pakai kode lain</h2><p>Progres di browser ini akan diganti.</p><textarea id="masuk" placeholder="TW1.…" spellcheck="false" autocapitalize="off"></textarea><p style="margin-top:12px"><button class="tbl" data-do="pakai">Pakai kode</button></p></section><p class="kabar" id="kabar" role="status"></p></div></div>`,e,{salin:()=>{p8(t.value).then(e=>{e||t.select(),n(e?`Kode tersalin.`:`Tekan lama kode untuk menyalinnya.`)})},pakai:()=>{let e=bb(this.el.querySelector(`#masuk`).value);e?(this.on.setProgress(e),t.value=yb(e),this.on.sound(`ok`),n(`Progres dipulihkan: ${Object.keys(e.best).length} level tamat.`)):n(`Kode tidak dikenali. Periksa lagi, pastikan tersalin utuh.`)}});let t=this.el.querySelector(`#keluar`),n=e=>{this.el.querySelector(`#kabar`).textContent=e};t.value=yb(this.on.progress())}};async function p8(e){try{return await navigator.clipboard.writeText(e),!0}catch{return!1}}var m8={plain:0,glow:1,paving:2,brick:3,plate:4,plank:5,sway:6,swayGlow:7},h8=class{pos=[];nor=[];col=[];mask=[];fx=[];c=new G;density=16;flex=()=>0;uv(e,t,n,r){let i=t-e.O[0],a=n-e.O[1],o=r-e.O[2],s=Math.max(0,Math.min(e.su,i*e.U[0]+a*e.U[1]+o*e.U[2])),c=Math.max(0,Math.min(e.sv,i*e.V[0]+a*e.V[1]+o*e.V[2]));return[(e.ax+s*this.density)/te,(e.ay+c*this.density)/te]}vert(e,t,n,r,i,a){this.pos.push(e,t,n),this.nor.push(r[0],r[1],r[2]),this.col.push(this.c.r,this.c.g,this.c.b),this.fx.push(a>=m8.sway?a+Math.max(0,Math.min(.9,this.flex(e,t,n)*.9)):a),i?this.mask.push(...this.uv(i,e,t,n)):this.mask.push(-1,-1)}quad(e,t,n,r,i,a,o,s=0,c=null){this.c.set(o);let l=(r,i)=>[e[0]+t[0]*r+n[0]*i,e[1]+t[1]*r+n[1]*i,e[2]+t[2]*r+n[2]*i],u=l(0,0),d=l(i,0),f=l(i,a),p=l(0,a),m=t[1]*n[2]-t[2]*n[1],h=t[2]*n[0]-t[0]*n[2],g=t[0]*n[1]-t[1]*n[0],_=m*r[0]+h*r[1]+g*r[2]>0?[u,d,f,u,f,p]:[u,f,d,u,p,f];for(let e of _)this.vert(e[0],e[1],e[2],r,c,s)}face(e,t,n=0){this.quad(e.O,e.U,e.V,e.N,e.su,e.sv,t,n,e)}onFace(e,t,n,r,i,a,o=.03,s=0){let c=[e.O[0]+e.U[0]*t+e.V[0]*n+e.N[0]*o,e.O[1]+e.U[1]*t+e.V[1]*n+e.N[1]*o,e.O[2]+e.U[2]*t+e.V[2]*n+e.N[2]*o];this.quad(c,e.U,e.V,e.N,r,i,a,s,e)}block(e,t,n,r,i,a,o,s=0,c=!1){let l=r-e,u=i-t,d=a-n;this.quad([e,i,n],[1,0,0],[0,0,1],[0,1,0],l,d,o,s),this.quad([r,t,n],[0,0,1],[0,1,0],[1,0,0],d,u,o,s),this.quad([e,t,n],[0,0,1],[0,1,0],[-1,0,0],d,u,o,s),this.quad([e,t,a],[1,0,0],[0,1,0],[0,0,1],l,u,o,s),this.quad([e,t,n],[1,0,0],[0,1,0],[0,0,-1],l,u,o,s),c&&this.quad([e,t,n],[1,0,0],[0,0,1],[0,-1,0],l,d,o,s)}shape(e,t,n,r=0,i=null){let a=(e.index?e.toNonIndexed():e).getAttribute(`position`);this.c.set(n);let o=new H,s=new H,c=new H,l=new H,u=new H;for(let e=0;e<a.count;e+=3){if(o.fromBufferAttribute(a,e).applyMatrix4(t),s.fromBufferAttribute(a,e+1).applyMatrix4(t),c.fromBufferAttribute(a,e+2).applyMatrix4(t),l.subVectors(s,o).cross(u.subVectors(c,o)),l.lengthSq()<1e-12)continue;l.normalize();let n=null,d=.35;if(i)for(let e of i){let t=e.N[0]*l.x+e.N[1]*l.y+e.N[2]*l.z;t>d&&(d=t,n=e)}for(let e of[o,s,c])this.vert(e.x,e.y,e.z,[l.x,l.y,l.z],n,r)}}tuft(e,t,n,r,i,a,o=null){this.flex=(e,n)=>(n-t)/r;for(let s=0;s<5;s++){let c=a()*3.14,l=.026+a()*.016,u=r*(.55+a()*.45),d=e+(a()-.5)*.24,f=n+(a()-.5)*.24,p=Math.cos(c),m=Math.sin(c),h=i[Math.floor(a()*i.length)];for(let e of[1,-1])this.quad([d-p*l,t,f-m*l],[p,0,m],[0,1,0],[-m*e,0,p*e],l*2,u,h,m8.sway);o&&s===0&&this.block(d-.07,t+u,f-.07,d+.07,t+u+.1,f+.07,o,m8.sway)}}build(){let e=new Tl;return e.setAttribute(`position`,new K(this.pos,3)),e.setAttribute(`normal`,new K(this.nor,3)),e.setAttribute(`color`,new K(this.col,3)),e.setAttribute(`aMask`,new K(this.mask,2)),e.setAttribute(`aFx`,new K(this.fx,1)),e.computeBoundingSphere(),e}},g8=new W,_8=new xa,v8=new Eo;function y8(e,t,n,r=1,i=r,a=r,o=0,s=0,c=0){return g8.compose(new H(e,t,n),_8.setFromEuler(v8.set(s,o,c)),new H(r,i,a))}var b8={ico:new Th(1,0),blob:new Th(1,1),cyl:new hp(1,1,1,8),cyl6:new hp(1,1,1,6),cone:new gp(1,1,7),torus:new ig(1,.06,5,24)},X=(e,t,n,r)=>e+(t-e)*(1-Math.exp(-n*r)),Z=(e,t,n)=>e<t?t:e>n?n:e,x8=e=>Math.atan2(Math.sin(e),Math.cos(e)),S8=e=>{let t=Z(e,0,1);return t*t*(3-2*t)},C8=e=>1-(1-Z(e,0,1))**3,w8=e=>{let t=Z(e,0,1)-1;return 1+2.7*t*t*t+1.7*t*t},T8=e=>e<=0||e>=1?0:Math.sin(e*Math.PI),E8=class{x=0;v=0;w;z;constructor(e,t){this.w=e,this.z=t}step(e,t){let n=1+2*t*this.z*this.w,r=t*(this.w*this.w),i=1/(n+t*r),a=(n*this.x+t*this.v+t*r*e)*i;return this.v=(this.v+r*(e-this.x))*i,this.x=a}kick(e){this.v+=e}set(e){this.x=e,this.v=0}},ex=class{wait=1+Math.random()*3;t=9;step(e){return this.t+=e,(this.wait-=e)<=0&&(this.t=0,this.wait=Math.random()<.2?.28:2+Math.random()*3.6),this.t<.06?this.t/.06:this.t<.1?1:this.t<.19?1-(this.t-.1)/.09:0}},tx=new H,nx=new H,rx=new H,ix=new H,ax=new H,ox=new H,sx=new W;function cx(e,t,n){ax.copy(t).negate(),ox.copy(n).addScaledVector(ax,-n.dot(ax)).normalize().negate(),ix.crossVectors(ax,ox),e.quaternion.setFromRotationMatrix(sx.makeBasis(ix,ax,ox))}function lx(e,t,n,r,i,a,o){tx.subVectors(r,n);let s=tx.length()||1e-4,c=Z(s,Math.abs(i-a)+.05,(i+a)*.998);tx.multiplyScalar(1/s),r.copy(n).addScaledVector(tx,c);let l=Z((i*i+c*c-a*a)/(2*i*c),-1,1),u=Math.sqrt(1-l*l);nx.copy(o).addScaledVector(tx,-o.dot(tx)),nx.lengthSq()<1e-6&&nx.set(0,1,0).addScaledVector(tx,-tx.y),nx.normalize(),rx.copy(tx).multiplyScalar(l).addScaledVector(nx,u),e.position.copy(n),cx(e,rx,o),t.position.copy(n).addScaledVector(rx,i),rx.subVectors(r,t.position).normalize(),cx(t,rx,o)}var ux=class{feet;spec;phase=0;duty=.6;cadence=1;moving=!1;onStep=null;fresh=!0;constructor(e){this.spec=e,this.feet=e.homes.map(()=>({x:0,y:0,z:0,yaw:0,down:!0,p:1,T:.2,fx:0,fy:0,fz:0,fyaw:0,gy:0,cycle:-1}))}home(e,t,n,r){let[i,a]=this.spec.homes[e],o=Math.cos(r),s=Math.sin(r);return dx[0]=t+i*o+a*s,dx[1]=n-i*s+a*o,dx}plant(e,t,n,r,i,a=0,o=0){this.feet.forEach((s,c)=>{let l=this.home(c,e,t,n);s.x=l[0]+a,s.z=l[1]+o,s.y=s.gy=i(s.x,s.z,r),s.yaw=n,s.down=!0,s.p=1}),this.fresh=!1,this.moving=!1}reset(){this.fresh=!0}raise(e,t){e.down=!1,e.p=0,e.T=Math.max(.05,t),e.fx=e.x,e.fy=e.y,e.fz=e.z,e.fyaw=e.yaw}step(e,t,n,r,i,a,o,s){let c=this.spec,l=Math.hypot(a,o),u=this.feet.length;(this.fresh||Math.hypot(this.feet[0].x-t,this.feet[0].z-r)>c.reach*4+1.5)&&this.plant(t,r,i,n,s);let d=this.moving;if(this.moving=l>(d?.3:.55),this.cadence=c.cadence(l),this.duty=Math.min(.62,2*c.reach*this.cadence/Math.max(l,.1)),this.moving){if(d)this.phase+=e*this.cadence;else{let e=0,n=1/0;this.feet.forEach((i,s)=>{let c=(i.x-t)*a+(i.z-r)*o;c<n&&(n=c,e=s)}),this.phase=this.duty-c.offset[e]+1,this.feet.forEach((t,n)=>{t.cycle=n===e||c.offset[n]===c.offset[e]?-1:Math.floor(this.phase+c.offset[n])})}}let f=this.duty/this.cadence,p=0;for(let e of this.feet)e.down||p++;for(let d=0;d<u;d++){let m=this.feet[d],h=this.home(d,t,r,i),g=h[0],_=h[1];if(m.down){let e=Math.hypot(m.x-g,m.z-_);if(this.moving){let t=this.phase+c.offset[d],n=Math.floor(t),r=t-n;r>=this.duty&&n!==m.cycle?(m.cycle=n,this.raise(m,(1-r)/this.cadence)):e>c.reach*1.5&&this.raise(m,.12)}else p<Math.max(1,u/2)&&(e>c.reach*.7||Math.abs(x8(m.yaw-i))>.6)&&(this.raise(m,.2),p++);if(m.down)continue}m.p=Math.min(1,m.p+e/m.T);let v=this.moving?(1-m.p)*m.T+f/2:0,y=g+a*v,b=_+o*v;(m.p<.5||m.p>=1)&&(m.gy=s(y,b,n));let x=S8(m.p);m.x=m.fx+(y-m.fx)*x,m.z=m.fz+(b-m.fz)*x,m.y=m.fy+(m.gy-m.fy)*x+Math.sin(m.p*Math.PI)*c.lift*Z(.45+l*.18,.45,1),m.yaw=m.fyaw+x8(i-m.fyaw)*x,m.p>=1&&(m.down=!0,m.y=m.gy,this.onStep?.(m,d,l))}}},dx=[0,0],fx=Math.PI*2,px=class{rig;P;blink=new ex;squash=new E8(16,.42);loose=new E8(12,.25);looseZ=new E8(12,.25);flinch=new E8(20,.4);t=Math.random()*9;vx=0;vz=0;speed=0;turn=0;fwd=0;side=0;lx=0;lz=0;yaw=0;fresh=!0;constructor(e){this.rig=e,this.P=e.parts}move(e,t,n,r){this.t+=e,this.fresh&&=(this.lx=t,this.lz=n,this.yaw=r,!1);let i=this.vx,a=this.vz;this.vx=X(this.vx,(t-this.lx)/e,18,e),this.vz=X(this.vz,(n-this.lz)/e,18,e),this.turn=X(this.turn,x8(r-this.yaw)/e,12,e),this.lx=t,this.lz=n,this.yaw=r,this.speed=Math.hypot(this.vx,this.vz);let o=Math.cos(r),s=Math.sin(r);this.side=this.vx*o-this.vz*s,this.fwd=-(this.vx*s+this.vz*o);let c=Z(((this.vx-i)*s+(this.vz-a)*o)/e,-50,50);this.loose.step(Z(-this.fwd*.05+c*.012,-.7,.7),e),this.looseZ.step(Z(-this.side*.05-this.turn*.05,-.5,.5),e),this.squash.step(0,e),this.flinch.step(0,e)}lids(e,t=0,...n){let r=Math.max(this.blink.step(e),t);for(let e of n)this.P[e].scale.y=Math.max(.001,r)}foot(e,t,n,r,i,a,o){let s=this.P[e],c=t.x-n,l=t.z-i,u=Math.cos(a),d=Math.sin(a);s.position.set(c*u-l*d,t.y-r+o,c*d+l*u),s.rotation.set(t.down?0:(t.p<.4?-.5:.3)*T8(t.p),x8(t.yaw-a),0,`YXZ`)}},mx={kelabu:{homes:[[-.25,0],[.25,0]],offset:[0,.5],reach:.2,lift:.17,cadence:e=>1.6+e*.45},tameng:{homes:[[-.27,.1],[.27,.1]],offset:[0,.5],reach:.24,lift:.14,cadence:e=>1.1+e*.42},bunglon:{homes:[[-.3,-.32],[.3,-.32],[-.3,.5],[.3,.5]],offset:[0,.5,.5,0],reach:.17,lift:.13,cadence:e=>1.3+e*.6}},hx=class{gait;m;kind;state=`move`;since=0;wasFill=0;guard=0;wind=0;act=0;rest=0;air=!1;landT=9;look=0;lookT=0;eyeA=0;eyeB=0;tail=new E8(9,.3);constructor(e,t){this.kind=e,this.m=new px(t),this.gait=mx[e]?new ux(mx[e]):null}update(e,t,n,r=t.x,i=t.y,a=t.z){let o=this.m,s=o.P,c=o.rig.root,l=o.rig.rest;if(e<=0)return;o.move(e,r,a,t.yaw),t.state===this.state?this.since+=e:(this.state=t.state,this.since=0),t.fill>this.wasFill+.001&&(o.flinch.kick(3.4),o.squash.kick(-1.9)),this.wasFill=t.fill;let u=+(t.state===`wind`),d=+(t.state===`act`);this.wind=X(this.wind,u,13,e),this.act=X(this.act,d,26,e),this.rest=X(this.rest,+(t.state===`rest`),10,e),this.guard=X(this.guard,+(t.guard>0||t.rage>0),t.guard>0?26:6,e);let f=+(t.rage>0),p=this.wind*Math.sin(o.t*46)*.02+f*Math.sin(o.t*38)*.012,m=t.born>0?1-t.born/.8:1,h=w8(m),g=Z(o.squash.x,-.3,.25),_=Math.max(.05,h)*(1+g),v=(.55+.45*S8(m*1.6))*(1-g*.6),y=0;c.rotation.set(0,t.yaw,0,`YXZ`),this.gait&&this.gait.step(e,r,i,a,t.yaw,o.vx,o.vz,n);let b=(this.gait?.phase??0)*fx,x=this.gait?.moving?Z(o.speed/1.4,0,1):0,S=Math.sin(o.t*2.6);switch(this.kind){case`kelabu`:{let t=Math.cos(b*2)*.05*x,n=Math.sin(b)*.13*x;y=Z(-o.fwd*.045,-.2,.2)+this.wind*.42-this.act*.55+this.rest*-.16+o.flinch.x*.35,s.body.position.y=l.body.y+t-this.wind*.08-this.rest*.06,s.body.rotation.set(y,p*2-Math.sin(b)*.09*x,n+o.flinch.x*.2),s.body.scale.set(1-S*.012+this.wind*.08-this.act*.08,1+S*.018-this.wind*.14+this.act*.1,1-S*.012+this.wind*.08+this.act*.12),s.antena.rotation.set(o.loose.x+this.wind*.5-o.flinch.x*.4+S*.03,0,o.looseZ.x-n*1.6);let r=Math.sin(b)*.7*x;s.armL.rotation.set(-r-this.wind*.9+this.act*1.9+this.rest*-.25,0,-.08-this.guard*.35-Math.abs(n)*.6),s.armR.rotation.set(r-this.wind*.9+this.act*1.9+this.rest*-.25,0,.08+this.guard*.35+Math.abs(n)*.6);let i=1+this.wind*1.1+this.act*1.8+this.rest*.5*(1+Math.sin(o.t*9))*.5;s.mouth.scale.set(1+this.act*.15,i,1),o.lids(e,this.rest*.55+this.guard*.4+this.wind*.25,`lidL`,`lidR`);break}case`pelompat`:{let n=!!t.jump,r=n?Z(t.jump.t/t.jump.T,0,1):0;this.air&&!n&&(this.landT=0,o.squash.kick(-3.2),o.loose.kick(5)),this.air=n,this.landT+=e;let i=n?r<.18?1.5-r:1.22-r*.35:t.born<=0&&t.cool<.32?.5+Math.max(0,t.cool)*.6:.94+Math.sin(o.t*5.4)*.05;s.spring.scale.y=X(s.spring.scale.y,i,n?34:17,e);let a=s.spring.scale.y;s.spring.scale.x=s.spring.scale.z=1.12-a*.12,s.body.position.y=l.body.y*a;let c=n?Math.cos(r*Math.PI):0;s.body.rotation.set(n?-.34*c:o.flinch.x*.4+(t.cool<.32?.16:0),0,Math.sin(o.t*2.7)*.05*!n);let u=n?.75*c:.06*Math.sin(o.t*5.4-1)+o.loose.x*.5;s.earL.rotation.set(X(s.earL.rotation.x,u,14,e),0,.1+this.guard*.5+(Math.sin(o.t*.9)>.94?.25:0)),s.earR.rotation.set(X(s.earR.rotation.x,u,11,e),0,-.1-this.guard*.5),o.lids(e,this.guard*.45+(n?0:t.cool<.32?.3:0),`lidL`,`lidR`);break}case`tameng`:{let n=Math.cos(b*2)*.035*x,r=Math.sin(b)*.09*x,i=this.rest*Math.sin(o.t*8);y=this.wind*.3-this.act*.38+this.rest*-.22+o.flinch.x*.2,s.body.position.y=l.body.y+n-this.wind*.06-this.act*.05,s.body.rotation.set(y,Math.sin(b)*.07*x+p,r),s.body.scale.set(1+i*.03,1+S*.012+i*.03,1+i*.04),this.lookT-=e,this.lookT<0&&(this.lookT=1+Math.random()*2,this.look=(Math.random()-.5)*.5),s.head.rotation.set(-y*.8+this.rest*-.2+i*.05,X(s.head.rotation.y,d||u?0:this.look,6,e),-r*.8),s.head.position.y=l.head.y-this.guard*.1-this.wind*.07;let a=s.shield;a.position.set(l.shield.x+Math.sin(o.t*60)*.015*(t.guard>0),l.shield.y+n*1.4+this.guard*.16-this.rest*.2-this.act*.08,l.shield.z+this.wind*.3-this.act*.26-o.flinch.x*.1),a.rotation.set(this.rest*-.38+this.wind*.12+Math.cos(b*2-.6)*.03*x,0,-r*.5+o.looseZ.x*.15);let c=this.wind*.6-this.act*.35;s.armL.rotation.set(1.05-c+this.rest*-.35,0,.12),s.armR.rotation.set(1.05-c+this.rest*-.35,0,-.12),s.lid.scale.y=Math.max(.001,Math.max(o.blink.step(e),this.rest*.5));break}case`bunglon`:{let n=Math.sin(o.t*6.5)*.05*(1-x*.6);s.body.position.set(0,l.body.y+Math.cos(b*2)*.03*x+S*.008,l.body.z+n+this.wind*.1),s.body.rotation.set(o.flinch.x*.25+this.wind*.12,Math.sin(b)*.1*x,Math.sin(b)*.05*x),s.head.rotation.set(-this.wind*.5+(this.since<.24&&t.cool>2.3?-.25:0)+n*.8+o.flinch.x*.4,-Math.sin(b)*.08*x+o.looseZ.x*.3,0);let r=t.cool>2.3?T8((2.6-t.cool)/.3):0;s.tongue.scale.set(r>.02?1:.001,r>.02?1:.001,Math.max(.001,r)),this.lookT-=e,this.lookT<0&&(this.lookT=.5+Math.random()*1.3,Math.random()<.5?this.eyeA=(Math.random()-.5)*1.2:this.eyeB=(Math.random()-.5)*1.2);let i=this.wind>.3?0:1;s.eyeL.rotation.set(X(s.eyeL.rotation.x,this.eyeA*i,18,e),X(s.eyeL.rotation.y,this.eyeB*.6*i,18,e),0),s.eyeR.rotation.set(X(s.eyeR.rotation.x,this.eyeB*i,18,e),X(s.eyeR.rotation.y,this.eyeA*.6*i,18,e),0);let a=this.tail.step(-this.m.turn*.12+Math.sin(o.t*1.7)*.12,e);s.tail.rotation.set(this.wind*.3+Math.sin(o.t*2.2)*.07+o.flinch.x*.3,a,0),s.curl.rotation.set(this.wind*.5+Math.sin(o.t*2.2-.9)*.12,a*.8,0),o.lids(e,this.guard*.5,`lidL`,`lidR`);break}case`papan`:{let e=o.flinch.x;s.body.rotation.set(e*1.4+Math.sin(o.t*1.3)*.012,0,e*.25),v=_=1}}if(this.gait){if(this.kind===`bunglon`){let e=this.gait.feet;o.foot(`legFL`,e[0],r,i,a,t.yaw,0),o.foot(`legFR`,e[1],r,i,a,t.yaw,0),o.foot(`legBL`,e[2],r,i,a,t.yaw,0),o.foot(`legBR`,e[3],r,i,a,t.yaw,0)}else o.foot(`legL`,this.gait.feet[0],r,i,a,t.yaw,0),o.foot(`legR`,this.gait.feet[1],r,i,a,t.yaw,0);m>=1&&(s.body.scale.x*=v,s.body.scale.z*=v,s.body.scale.y*=_,_=v=1)}c.scale.set(v,_,v)}},gx={homes:[[-.8,0],[.8,0]],offset:[0,.5],reach:.5,lift:.4,cadence:e=>.75+e*.36},_x=class{gait;m;kind;wind=0;act=0;stag=0;air=0;wasFill=0;wasY=0;atk=0;state=``;since=0;peck=0;tassel=[0,1,2,3].map(()=>new E8(7,.18));constructor(e,t){this.kind=e,this.m=new px(t),this.gait=e===`mandor`?new ux(gx):null}update(e,t,n,r=t.x,i=t.y,a=t.z){if(e<=0)return;let o=this.m,s=o.P,c=o.rig.root,l=o.rig.rest,u=o.t;o.move(e,r,a,t.yaw),t.state===this.state?this.since+=e:(this.state=t.state,this.since=0,t.state===`act`&&(this.atk=1)),t.fill>this.wasFill+.001&&(o.flinch.kick(1.5),o.squash.kick(-.7)),this.wasFill=t.fill,this.wasY>.3&&i<=.01&&o.squash.kick(-3),this.wasY=i,this.wind=X(this.wind,+(t.state===`wind`),9,e),this.act=X(this.act,+(t.state===`act`),20,e),this.stag=X(this.stag,+(t.state===`stagger`),7,e),this.air=X(this.air,+(i>.15),16,e),this.atk=X(this.atk,0,3.2,e);let d=t.state===`melt`?Z(1-t.st/1.6,0,1):0,f=t.attack===`charge`?this.act:0,p=t.attack===`leap`,m=t.attack===`charge`||p?0:this.act,h=t.state===`intro`?Math.max(0,t.st/1.8):0,g=Z(o.squash.x,-.22,.16),_=Math.sin(u*1.7),v=this.stag*Math.sin(u*11),y=Z(o.speed/1.4,0,1),b=S8(d)*.96,x=this.wind*Math.sin(u*40)*.015+h*Math.sin(u*50)*.03;c.position.set(r+x,i-C8(h)*5,a+x),c.rotation.set(0,t.yaw,v*.05,`YXZ`),c.scale.set((1-g*.5)*(1+b*.9),(1+g)*(1-b),(1-g*.5)*(1+b*.9));let S=d>0?1:this.stag>.4?.6:t.rage>0?.42:this.wind*.3;if(this.kind===`merpati`){let n=u*(1.3+o.speed*.5)%1,r=(n<.7?.5-n/.7:-.5+(n-.7)/.3)*y,i=Math.abs(Math.sin(u*6))*.14*y;c.position.y+=i*(1-this.air),this.peck-=e,this.peck<-3.5&&(this.peck=.9);let a=this.peck>0&&!y&&!this.wind&&!this.act?T8(this.peck/.9):0;s.body.rotation.set(this.wind*(p?.2:.14)-f*.34-this.air*.24+_*.015+o.flinch.x*.15,0,Math.sin(u*6)*.05*y),s.body.scale.setScalar(1+_*.008),s.body.position.y=l.body.y-this.wind*(p?.22:.06)*(1-this.air),s.head.position.set(0,l.head.y,l.head.z+r*.42+this.wind*.2-f*.25),s.head.rotation.set(-this.wind*.35+m*-.25*Math.sin(Math.min(1,this.since*4)*Math.PI)+f*.2-a*.35+v*.2,Math.sin(u*.8)*.18*(1-y)*(1-this.wind),Math.sin(u*1.3)*.06+v*.25),s.beak.rotation.x=-(m*.6+this.wind*.12+this.stag*.35+(t.rage>0?.2+Math.sin(u*20)*.12:0));let d=this.air>.05?Math.sin(u*24)*.95*this.air+.5*this.air:this.wind*(.75+Math.sin(u*30)*.08)+f*1.1+m*.5+Math.sin(u*2)*.04;s.wingL.rotation.z=-d,s.wingR.rotation.z=d,s.wingL.rotation.x=s.wingR.rotation.x=f*.5,s.tail.rotation.x=Math.sin(u*3)*.05-this.wind*.25+this.air*.3+o.loose.x*.3}else if(this.kind===`lampion`){c.position.y+=Math.sin(u*2)*.22*(1-d);let t=m*(1-Math.min(1,this.since*2.6))*0;s.body.rotation.set(o.loose.x*.35+this.wind*.12+o.flinch.x*.15,t+Math.sin(u*.7)*.1,o.looseZ.x*.35+Math.sin(u*1.6)*.05+v*.15);let n=1+_*.012+this.wind*.1-m*.07*T8(Math.min(1,this.since*3));s.body.scale.set(n,1+_*.01-this.wind*.07,n),s.roof.rotation.set(0,Math.sin(u*.9)*.07,Math.sin(u*1.6-.5)*.05),s.roof.position.y=l.roof.y+this.wind*.12+Math.max(0,m*.28*T8(Math.min(1,this.since*2.5)))+Math.abs(o.flinch.x)*.2,s.mouth.scale.y=1+this.wind*.9+this.atk*1.9+this.stag*.8;for(let t=0;t<4;t++){let n=this.tassel[t].step(Z(-o.fwd*.09,-.5,.5)+Math.sin(u*2.1+t*1.6)*.1,e);s[`tassel${t}`].rotation.set(n,0,Z(o.side*.07,-.4,.4)+Math.sin(u*1.8+t)*.08)}let r=0;for(let e of[-1,1])for(let t of[-1,1])s[`hook${e}${t}`].rotation.set(Math.sin(u*3+r++)*.35+o.loose.x,0,Math.cos(u*2.6+r)*.3)}else{this.gait.step(e,r,i,a,t.yaw,i>.1?0:o.vx,i>.1?0:o.vz,n);let c=this.gait.feet,d=this.gait.phase*fx,p=this.gait.moving?y:0;i>.1?(s.legL.position.set(-.7,.1,.15),s.legR.position.set(.7,.35,-.15),s.legL.rotation.set(.3,0,0),s.legR.rotation.set(-.2,0,0),this.gait.reset()):(o.foot(`legL`,c[0],r,i,a,t.yaw,0),o.foot(`legR`,c[1],r,i,a,t.yaw,0));let m=Math.cos(d*2)*.09*p,h=Math.sin(u*27)*.008;s.body.position.y=l.body.y+m+h-this.wind*.16,s.body.rotation.set(this.wind*.18-f*.34-this.act*.1+o.flinch.x*.12,Math.sin(d)*.12*p,Math.sin(d)*.07*p+v*.1),s.hat.rotation.set(-o.loose.x*.2+this.wind*.12,0,Math.sin(u*31)*.015+v*.12),s.hat.position.y=l.hat.y+Math.max(0,o.squash.x)*.6+(t.rage>0?Math.abs(Math.sin(u*24))*.06:0);let g=this.atk,b=this.wind*2.5,x=Math.sin(d)*.75*p;for(let[n,r,i]of[[`armL`,`fistL`,1],[`armR`,`fistR`,-1]]){let a=f>.1?1.25:b*(1-g)+g*.85-x*i+_*.04+this.stag*.5;s[n].rotation.set(X(s[n].rotation.x,a,t.state===`act`?22:10,e),0,-i*(.07+this.wind*.16+this.stag*.4)),s[r].rotation.x=X(s[r].rotation.x,.25+this.wind*.75+p*.25,9,e)}}o.lids(e,S,`lidL`,`lidR`)}};function vx(e,t,n,r,i){if(t===`lampion`)e.root.rotation.set(Math.sin(n*2.3+r)*.12+i,n,Math.cos(n*1.9+r)*.12),e.parts.tassel.rotation.set(Math.sin(n*2.3+r-.8)*.3,0,Math.cos(n*1.9+r-.8)*.3);else{let t=(n*1.4+r*.37)%1;e.parts.tassel.position.y=e.rest.tassel.y+(t<.25?T8(t/.25)*.16:0),e.parts.body.scale.set(1+(t<.25?T8(t/.25)*.05:0),1-(t<.25?T8(t/.25)*.04:0),1)}}var yx=420,bx=14,xx=class{mesh;d=new Float32Array(yx*bx);n=0;budget=1;constructor(){this.mesh=new xf(new pp(1.15,1.15,1.15),new gg({emissive:`#ffffff`,emissiveIntensity:0}),yx),this.mesh.frustumCulled=!1,this.mesh.count=0,this.mesh.instanceMatrix.setUsage(wi),this.mesh.setColorAt(0,new G)}get count(){return this.n}push(e,t,n,r,i,a,o,s,c,l,u,d){if(this.n>=yx)return;let f=this.d,p=this.n++*bx;f[p]=e,f[p+1]=t,f[p+2]=n,f[p+3]=r,f[p+4]=i,f[p+5]=a,f[p+6]=o,f[p+7]=s,f[p+8]=c,f[p+9]=l,f[p+10]=u,f[p+11]=d.r,f[p+12]=d.g,f[p+13]=d.b}burst(e,t,n,r,i,a,o,s=.5,c=0,l=0){for(let u=0;u<Math.ceil(i*this.budget);u++){let i=Math.random()*6.283,u=Math.random(),d=a*(.35+Math.random()*.75);this.push(e,t,n,Math.cos(i)*d*(1-u*.5)+c*a*.6,d*(s+u*.6),Math.sin(i)*d*(1-u*.5)+l*a*.6,14,.35+Math.random()*.4,.7,o*(.5+Math.random()*.8),0,r)}}puff(e,t,n,r,i,a,o=.5){for(let s=0;s<Math.ceil(i*this.budget);s++){let i=Math.random()*6.283,s=Math.random()*o;this.push(e+Math.cos(i)*s,t+Math.random()*.4,n+Math.sin(i)*s,Math.cos(i)*.9,.7+Math.random(),Math.sin(i)*.9,-.4,.5+Math.random()*.4,.9,a*(.6+Math.random()*.6),1.4,r)}}ring(e,t,n,r,i,a,o){let s=Math.ceil(i*this.budget),c=Math.random()*6.283;for(let i=0;i<s;i++){let l=c+i/s*6.283,u=a*(.8+Math.random()*.4);this.push(e+Math.cos(l)*.25,t+.06,n+Math.sin(l)*.25,Math.cos(l)*u,.35+Math.random()*.4,Math.sin(l)*u,.6,.3+Math.random()*.2,.5,o*(.7+Math.random()*.5),1.1,r)}}confetti(e,t,n,r){let i=Math.random()*6.283,a=1+Math.random()*2.2;this.push(e,t,n,Math.cos(i)*a,3.4+Math.random()*2.6,Math.sin(i)*a,3.6,2.2+Math.random(),1.2,.045+Math.random()*.03,0,r)}steam(e,t,n,r,i){this.push(e,t,n,.35+Math.random()*.3,1+Math.random()*.5,Math.random()*.3-.15,-.15,1.7+Math.random()*.6,2.2,i,2.4,r)}update(e){let t=this.d,n=this.mesh.instanceMatrix.array,r=this.mesh.instanceColor.array;for(let n=this.n-1;n>=0;n--){let r=n*bx;if(t[r+7]-=e,t[r+7]<=0||t[r+1]<-.05){let e=--this.n*bx;e!==r&&t.copyWithin(r,e,e+bx)}}for(let i=0;i<this.n;i++){let a=i*bx,o=i*16,s=t[a+7],c=t[a+8],l=t[a+10];t[a+4]-=t[a+6]*e,t[a]+=t[a+3]*e,t[a+1]+=t[a+4]*e,t[a+2]+=t[a+5]*e;let u=Math.min(1,s/c*1.6),d=t[a+9]*(l?(1+(1-Math.min(1,s/c))*l)*u:u);n[o]=n[o+5]=n[o+10]=d,n[o+1]=n[o+2]=n[o+3]=n[o+4]=n[o+6]=n[o+7]=n[o+8]=n[o+9]=n[o+11]=0,n[o+12]=t[a],n[o+13]=t[a+1],n[o+14]=t[a+2],n[o+15]=1,r[i*3]=t[a+11],r[i*3+1]=t[a+12],r[i*3+2]=t[a+13]}this.mesh.count=this.n,Sx(this.mesh.instanceMatrix,this.n*16),Sx(this.mesh.instanceColor,this.n*3)}clear(){this.n=0}};function Sx(e,t){t&&(e.clearUpdateRanges(),e.addUpdateRange(0,t),e.needsUpdate=!0)}var Cx=6,wx=12,Tx=new G(`#e4e2de`),Ex=new W,e5=new W,t5=new xa,n5=new Eo,r5=new H,i5=new H(1,1,1),a5=class{kind;body=null;wings=null;birds=[];spots=[];steam=0;area=-1;constructor(e,t,n,r){if(this.kind=e,e===`uap`){for(let e of t.layout.boxes)(e.kind===`gedung`||e.kind===`ikon`)&&this.spots.push([(e.x0+e.x1)/2,e.y1+(e.kind===`ikon`?1.6:1.1),(e.z0+e.z1)/2]);return}let i=e===`burung`?Cx:wx,a=e===`burung`?new gg({vertexColors:!0}):new rd({vertexColors:!0,toneMapped:!1});if(e===`burung`){let e=new a6().block(`#aeb4be`,[0,.17,0],[.16,.15,.28],.02).block(`#7d8796`,[0,.29,-.13],[.12,.13,.13],.015).block(`#f0a52b`,[0,.27,-.22],[.04,.03,.07],0).block(`#6b7482`,[0,.18,.2],[.11,.04,.16],0).block(`#e0483e`,[-.04,.05,0],[.02,.1,.02],0).block(`#e0483e`,[.04,.05,0],[.02,.1,.02],0).block(`#11131a`,[0,.3,-.15],[.125,.03,.03],0).build();this.body=new xf(e,a,i),this.body.castShadow=!r}else for(let e of t.layout.boxes)(e.kind===`lampu`||e.kind===`pohon`||e.kind===`kios`)&&this.spots.push([(e.x0+e.x1)/2,e.kind===`kios`?e.y1+.5:3,(e.z0+e.z1)/2]);let o=e===`burung`?new a6().block(`#8b93a1`,[.13,0,.02],[.26,.03,.2],0).build():new a6().block(`#ffe9a8`,[.045,0,0],[.09,.012,.08],0).build();this.wings=new xf(o,a,i*2);for(let e of[this.body,this.wings])e&&(e.frustumCulled=!1,e.instanceMatrix.setUsage(wi),n.add(e));if(e===`burung`)for(let e=0;e<i;e++)this.birds.push({x:0,y:-9,z:0,yaw:Math.random()*6,state:`pergi`,t:0,hop:0,tx:0,tz:0,vx:0,vy:0,vz:0,peck:0,flap:0})}dispose(){for(let e of[this.body,this.wings])e&&(e.removeFromParent(),e.geometry.dispose(),e.material.dispose(),e.dispose())}spot(e,t,n){let r=e.info(),i=(r.cx0+.5+Math.random()*(r.cx1-r.cx0))*2,a=(r.cz0+.5+Math.random()*(r.cz1-r.cz0))*2;if(Math.hypot(i-e.player.x,a-e.player.z)<n)return!1;for(let t of e.near)if(t.solid&&i>t.x0-.4&&i<t.x1+.4&&a>t.z0-.4&&a<t.z1+.4)return!1;return t.tx=i,t.tz=a,!0}scare(e,t,n){for(let r of this.birds)r.state===`duduk`&&Math.hypot(r.x-e,r.z-t)<n&&this.launch(r,e,t)}launch(e,t,n){let r=Math.atan2(e.x-t,e.z-n)+(Math.random()-.5);e.state=`terbang`,e.t=0,e.vx=Math.sin(r)*4.5,e.vz=Math.cos(r)*4.5,e.vy=3.4+Math.random()*1.4}update(e,t,n,r){let i=t.player;if(this.kind===`uap`){if((this.steam-=e)>0||!this.spots.length)return;this.steam=.16;let t=this.spots[Math.floor(Math.random()*this.spots.length)];Math.hypot(t[0]-i.x,t[2]-i.z)<26&&n.steam(t[0],t[1],t[2],Tx,.2)}else this.kind===`burung`?this.flock(e,t,r):this.moths(r)}flock(e,t,n){let r=t.player,i=!t.boss;if(this.area!==t.area){this.area=t.area;for(let e of this.birds)e.state=`pergi`,e.t=0,e.y=-9}this.birds.forEach((a,o)=>{if(a.t+=e,a.state===`duduk`)Math.hypot(r.x-a.x,r.z-a.z)<2.6+(r.moving>6?1.4:0)&&this.launch(a,r.x,r.z),a.hop-=e,a.hop<=0&&(a.hop=.5+Math.random()*1.8,Math.random()<.5?a.peck=.7:(a.yaw+=(Math.random()-.5)*2,a.vx=-Math.sin(a.yaw)*.7,a.vz=-Math.cos(a.yaw)*.7,a.flap=.24)),a.flap=Math.max(0,a.flap-e),a.peck=Math.max(0,a.peck-e),a.flap>0&&(a.x+=a.vx*e,a.z+=a.vz*e),a.y=T8(a.flap/.24)*.06;else if(a.state===`terbang`)a.vy+=(1.6-a.vy)*e,a.x+=a.vx*e,a.y+=a.vy*e,a.z+=a.vz*e,a.yaw+=x8(Math.atan2(-a.vx,-a.vz)-a.yaw)*Math.min(1,e*8),a.t>3.6&&(a.state=`pergi`,a.t=-4-Math.random()*6,a.y=-9);else if(a.t>0&&i){if(a.y<-5){if(!this.spot(t,a,6))return;a.yaw=Math.random()*6,a.x=a.tx+Math.sin(a.yaw)*9,a.z=a.tz+Math.cos(a.yaw)*9,a.y=7,a.t=.001,a.vx=a.x,a.vz=a.z}let e=Math.min(1,a.t/2.2),n=S8(e);a.x=a.vx+(a.tx-a.vx)*n,a.z=a.vz+(a.tz-a.vz)*n,a.y=7*(1-n),e>=1&&(a.state=`duduk`,a.t=0,a.hop=.8,a.vx=a.vz=0,a.y=0)}let s=a.state!==`duduk`,c=s?Math.sin(n*26+o)*.9+.2:-1.45,l=a.peck>0?Math.max(0,Math.sin((.7-a.peck)*18))*.75:0;e5.compose(r5.set(a.x,a.y,a.z),t5.setFromEuler(n5.set(-l+(s?.15:0),a.yaw,0,`YXZ`)),i5),this.body.setMatrixAt(o,e5);for(let e of[0,1])Ex.compose(r5.set(e?-.08:.08,.22,0),t5.setFromEuler(n5.set(0,e?Math.PI:0,c,`YXZ`)),i5),this.wings.setMatrixAt(o*2+e,Ex.premultiply(e5))}),Sx(this.body.instanceMatrix,96),Sx(this.wings.instanceMatrix,192)}moths(e){if(!this.spots.length)this.wings.count=0;else{for(let t=0;t<wx;t++){let n=this.spots[t*7%this.spots.length],r=e*(1.1+t%5*.17)+t*2.1,i=.55+.25*Math.sin(r*.7);e5.compose(r5.set(n[0]+Math.cos(r*1.3)*i,n[1]+.2+Math.sin(r*2.1)*.35,n[2]+Math.sin(r*1.7)*i),t5.setFromEuler(n5.set(0,-r*1.5,0)),i5);let a=Math.sin(e*34+t)*1.1;for(let e of[0,1])Ex.compose(r5.set(0,0,0),t5.setFromEuler(n5.set(0,e?Math.PI:0,a,`YXZ`)),i5),this.wings.setMatrixAt(t*2+e,Ex.premultiply(e5))}Sx(this.wings.instanceMatrix,384)}}},o5=e=>new G(T[e]),s5={uTime:{value:0},uPattern:{value:0},uPaintGlow:{value:0},uFoot:{value:new H(0,-9,0)},uWind:{value:1},uPal:{value:[0,1,2,3,4,5,6,7].map(e=>e===0?new G(`#8b8e94`):e===7?new G(`#5a4a3f`):o5(e))}},c5=`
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
  }`,l5=`
  uniform vec3 uFoot; uniform float uWind,uTime;
  vec3 sway(vec3 p,float fx){
    if(fx<5.95) return p;
    float w=fract(fx)/.9; w*=w;
    float ph=p.x*.31+p.z*.43;
    float gust=.65+.35*sin(uTime*.45+ph*.35);
    vec2 d=vec2(sin(uTime*1.55+ph)+.35*sin(uTime*3.7+ph*2.3),.6*cos(uTime*1.2+ph*1.4))*gust*uWind;
    float low=1.-smoothstep(.9,1.6,p.y);
    p.xz+=d*w*mix(.17,.085,low); p.y-=dot(d,d)*w*.02;
    vec2 away=p.xz-uFoot.xz; float l=length(away)+.001;
    float push=(1.-smoothstep(.15,.95,l))*low*(1.-smoothstep(.3,1.1,abs(uFoot.y-p.y)));
    p.xz+=away/l*push*w*.38; p.y-=push*w*.2;
    return p;
  }`;function u5(){let e=new _g({depthPacking:_i});return e.onBeforeCompile=e=>{Object.assign(e.uniforms,{uFoot:s5.uFoot,uWind:s5.uWind,uTime:s5.uTime}),e.vertexShader=e.vertexShader.replace(`#include <common>`,`#include <common>
attribute float aFx;${l5}`).replace(`#include <begin_vertex>`,`#include <begin_vertex>
transformed=sway(transformed,aFx);`)},e.customProgramCacheKey=()=>`bayangan-dunia`,e}function d5(e,t){let n={vertexColors:!0,side:0},r=t?new gg(n):new hg({...n,roughness:.88,metalness:0});return r.onBeforeCompile=n=>{Object.assign(n.uniforms,s5,e),n.vertexShader=n.vertexShader.replace(`#include <common>`,`#include <common>
        attribute vec2 aMask; attribute float aFx; varying vec2 vMask; varying float vFx; varying vec3 vWp; varying vec3 vWn;${l5}`).replace(`#include <begin_vertex>`,`#include <begin_vertex>
        vMask=aMask; vFx=aFx; vWp=position; vWn=normal; transformed=sway(transformed,aFx);`),n.fragmentShader=n.fragmentShader.replace(`#include <common>`,`#include <common>
        varying vec2 vMask; varying float vFx; varying vec3 vWp; varying vec3 vWn;
        uniform sampler2D uMask; uniform vec3 uWave,uFoot; uniform float uTime, uPattern, uPaintGlow;
        ${c5}
        float h21(vec2 p){ p=fract(p*vec2(123.34,456.21)); p+=dot(p,p+45.32); return fract(p.x*p.y); }
        float gridLine(vec2 g,float w){ vec2 f=abs(fract(g)-.5); vec2 a=fwidth(g); vec2 l=smoothstep(.5-w-a,vec2(.5-w*.3),f); return max(l.x,l.y)*clamp(1.6-max(a.x,a.y)*4.,0.,1.); }
        float gPaint=0.; float gWave=0.; vec3 gNat=vec3(0.); vec3 gPc=vec3(0.);`).replace(`#include <color_fragment>`,`#include <color_fragment>
        {
          if(vFx>5.95){
            // leaves and cloth between the camera and the player thin out instead of hiding the figure
            vec3 ab=uFoot+vec3(0.,1.1,0.)-cameraPosition; float q=dot(vWp-cameraPosition,ab)/max(dot(ab,ab),.01);
            if(q>-.4&&q<.94){ float d=length(vWp-cameraPosition-ab*clamp(q,0.,1.)); if(smoothstep(.45,1.7,d)<fract(52.9829*fract(dot(gl_FragCoord.xy,vec2(.06711056,.00583715))))*.97+.02) discard; }
          }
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
        }`).replace(`#include <emissivemap_fragment>`,`#include <emissivemap_fragment>
        totalEmissiveRadiance+=gPc*gPaint*uPaintGlow;
        if((vFx>.5&&vFx<1.5)||vFx>6.95) totalEmissiveRadiance+=gNat*gWave*(1.-gPaint)*(.72+.1*sin(uTime*2.+vWp.x*3.+vWp.z*2.));`),t||(n.fragmentShader=n.fragmentShader.replace(`#include <roughnessmap_fragment>`,`#include <roughnessmap_fragment>
          roughnessFactor=mix(roughnessFactor,.2,gPaint);`).replace(`#include <normal_fragment_maps>`,`#include <normal_fragment_maps>
          if(vMask.x>=0.&&gPaint>.001){
            // raised, rounded paint edges
            float e=1.4/1024.;
            float gx=texture2D(uMask,vMask+vec2(e,0.)).a-texture2D(uMask,vMask-vec2(e,0.)).a;
            float gy=texture2D(uMask,vMask+vec2(0.,e)).a-texture2D(uMask,vMask-vec2(0.,e)).a;
            vec3 U=abs(vWn.x)>.5?vec3(0.,0.,1.):vec3(1.,0.,0.); vec3 V=abs(vWn.y)>.5?vec3(0.,0.,1.):vec3(0.,1.,0.);
            float rip=sin(vWp.x*2.3+vWp.z*1.7)*sin(vWp.z*2.9-vWp.x*1.1+vWp.y*2.)*.035;
            normal=normalize(normal-(viewMatrix*vec4(U*(gx*.75+rip)+V*(gy*.75-rip),0.)).xyz);
          }`))},r.customProgramCacheKey=()=>`dunia-${t}`,r}var f5=`
  float pixelShade(vec3 p){
    vec3 c=floor(p/.0725+.5);
    float h=fract(sin(dot(c,vec3(12.99,78.23,37.72)))*43758.55);
    return .9+.14*floor(h*4.)/3.;
  }`,p5=()=>({uTint:{value:new G(`#ffffff`)},uAsh:{value:0},uPulse:{value:0}});function m5(e,t){let n=t?new gg({vertexColors:!0}):new hg({vertexColors:!0,roughness:.7});return n.onBeforeCompile=t=>{Object.assign(t.uniforms,e),t.vertexShader=t.vertexShader.replace(`#include <common>`,`#include <common>
attribute float aKind; varying float vKind; varying vec3 vOp;`).replace(`#include <begin_vertex>`,`#include <begin_vertex>
vOp=position-normal*.01; vKind=aKind;`),t.fragmentShader=t.fragmentShader.replace(`#include <common>`,`#include <common>
varying float vKind; varying vec3 vOp; uniform vec3 uTint; uniform float uAsh,uPulse;${f5}`).replace(`#include <color_fragment>`,`#include <color_fragment>
        if(vKind>.5&&vKind<1.5) diffuseColor.rgb*=uTint;
        diffuseColor.rgb*=pixelShade(vOp);
        diffuseColor.rgb=mix(diffuseColor.rgb,vec3(dot(diffuseColor.rgb,vec3(.3,.59,.11))*.75+.04),uAsh);`).replace(`#include <emissivemap_fragment>`,`#include <emissivemap_fragment>
if(vKind>1.5) totalEmissiveRadiance+=diffuseColor.rgb*.25*(1.-uAsh);
totalEmissiveRadiance+=vec3(uPulse);`)},n.customProgramCacheKey=()=>`tokoh-${t}`,n}var h5=(e,t)=>({uFill:{value:0},uPig:{value:new G},uTop:{value:t},uBottom:{value:e},uRage:{value:0},uFlash:{value:0}});function g5(e,t){let n=t?new gg({vertexColors:!0}):new hg({vertexColors:!0,roughness:.75});return n.onBeforeCompile=t=>{Object.assign(t.uniforms,s5,e),t.vertexShader=t.vertexShader.replace(`#include <common>`,`#include <common>
varying vec3 vWp,vOp;`).replace(`#include <begin_vertex>`,`#include <begin_vertex>
vOp=position-normal*.01;`).replace(`#include <skinning_vertex>`,`#include <skinning_vertex>
vWp=(modelMatrix*vec4(transformed,1.)).xyz;`),t.fragmentShader=t.fragmentShader.replace(`#include <common>`,`#include <common>
varying vec3 vWp,vOp;${f5}
uniform float uTime,uFill,uTop,uBottom,uRage,uFlash; uniform vec3 uPig; float gF=0.;`).replace(`#include <color_fragment>`,`#include <color_fragment>
        vec3 cell=floor(vOp*8.+.5); // the paint line climbs in little steps, like the blocks themselves
        float lvl=mix(uBottom,uTop,uFill)+floor((sin(cell.x*.9+uTime*3.)+sin(cell.z*1.1-uTime*2.4))*1.5+.5)*.045;
        gF=uFill>.001?1.-smoothstep(lvl-.012,lvl+.012,vWp.y):0.;
        float keep=step(.86,max(diffuseColor.r,max(diffuseColor.g,diffuseColor.b)))+step(max(diffuseColor.r,max(diffuseColor.g,diffuseColor.b)),.012);
        diffuseColor.rgb=mix(diffuseColor.rgb,uPig,gF*(1.-clamp(keep,0.,1.)));
        diffuseColor.rgb*=pixelShade(vOp);
        diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.045),uRage*(.55+.2*sin(vWp.y*9.-uTime*14.)));`).replace(`#include <emissivemap_fragment>`,`#include <emissivemap_fragment>
totalEmissiveRadiance+=uPig*gF*.12+vec3(uFlash*.55);`)},n.customProgramCacheKey=()=>`makhluk-${t}`,n}var Q=()=>new a6;function _5(e,t){return u6(e,()=>v5[e](),t,2.2)}var v5={kelabu:()=>{let e=e=>[Q().block(`#7f828a`,[e,.765,-.462],[.24,.36,.03],0),[e,.945,-.46],`body`],t=e=>[Q().block(`#74777e`,[e,.62,-.06],[.2,.46,.28]),[e*.95,.82,-.06],`body`],n=e=>[Q().block(`#5c5f66`,[e,.17,0],[.3,.34,.38]),[e,0,0]];return{body:[Q().block(`#8c8f95`,[0,.74,0],[1.04,.86,.88],.045).pixels([`.DD..DD.`,`.WW..WW.`,`.WK..KW.`,`.WK..KW.`],[0,.918,-.445],.105),[0,.3,0]],antena:[Q().block(`#7a7d84`,[0,1.2,.12],[.3,.08,.3]).block(`#5c5f66`,[0,1.38,.12],[.1,.36,.1],.015).block(`#5c5f66`,[0,1.54,-.06],[.1,.1,.46],.015).block(`#b4b7bc`,[0,1.44,-.3],[.24,.26,.24]),[0,1.18,.12],`body`],mouth:[Q().pixels([`..KKKK..`,`.K....K.`],[0,.498,-.445],.105),[0,.5,-.44],`body`],lidL:e(-.262),lidR:e(.262),armL:t(-.61),armR:t(.61),legL:n(-.25),legR:n(.25)}},pelompat:()=>{let e=e=>[Q().block(`#84878e`,[e*1.15,2,.06],[.2,.74,.16],.03,[0,0,e*-.55]).block(`#c0c3c8`,[e*1.15,1.99,-.025],[.1,.52,.02],0,[0,0,e*-.55]),[e,1.64,.06],`body`],t=e=>[Q().block(`#868990`,[e,1.375,-.35],[.2,.3,.03],0),[e,1.52,-.35],`body`],n=Q().block(`#5c5f66`,[0,.05,0],[.66,.1,.6]).block(`#4d5057`,[0,.5,0],[.18,.9,.18],0);for(let e=0;e<4;e++)n.block(e%2?`#7b7e85`:`#a9acb2`,[e%2?.05:-.05,.22+e*.2,0],[.5,.1,.46]);return{body:[Q().block(`#94979d`,[0,1.31,0],[.74,.7,.66],.04).block(`#c0c3c8`,[0,1.15,.38],[.22,.22,.16]).pixels([`WW...WW`,`WK...KW`,`WK...KW`,`..TTT..`,`..KKK..`,`..W.W..`],[0,1.33,-.335],.092),[0,.95,0]],earL:e(-.2),earR:e(.2),lidL:t(-.23),lidR:t(.23),spring:[n,[0,0,0]]}},tameng:()=>{let e=e=>[Q().block(`#4d5057`,[e,.19,.1],[.4,.38,.44]).block(`#6d7077`,[e,.08,.05],[.44,.16,.54]),[e,0,.1]],t=e=>[Q().block(`#6d7077`,[e,.84,.02],[.3,.74,.36]).block(`#94979d`,[e,1.2,.04],[.4,.2,.46]),[e,1.12,.03],`body`],n=Q().block(`#b4b7bc`,[0,.68,-.62],[1.56,1.14,.12],.04).block(`#6a6d74`,[0,.68,-.67],[1.32,.9,.1],.02).pixels([`L......L`,`.L....L.`,`..L..L..`,`...LL...`,`...LL...`,`..L..L..`,`.L....L.`,`L......L`],[0,.68,-.725],.106);for(let e of[-.7,.7])for(let t of[.19,1.17])n.block(`#d5d7db`,[e,t,-.69],[.09,.09,.05],0);return{body:[Q().block(`#808389`,[0,.78,.12],[1,.82,.58],.04),[0,.42,.1]],head:[Q().block(`#94979d`,[0,1.43,.08],[.56,.48,.52],.035).block(`#5c5f66`,[0,1.65,.09],[.64,.16,.6]).block(`#5c5f66`,[0,1.79,.14],[.14,.16,.44]).pixels([`KKKKKK`,`KWKKWK`,`KKKKKK`],[0,1.45,-.18],.086),[0,1.2,.1],`body`],lid:[Q().block(`#050506`,[0,1.45,-.197],[.44,.1,.02],0),[0,1.5,-.197],`head`],armL:t(-.65),armR:t(.65),shield:[n,[0,.8,-.62]],legL:e(-.27),legR:e(.27)}},bunglon:()=>{let e=Q().block(`#90939a`,[0,.58,.1],[.54,.42,1.16],.04).block(`#a9acb2`,[0,.39,.1],[.44,.08,1]);for(let t=0;t<4;t++)e.block(`#6d7077`,[0,.86-t*.01,-.18+t*.22],[.13,.17-t*.02,.13]);e.pixels([`M.M.M.M`,`.M.M.M.`,`M.M.M.M`],[-.275,.6,.12],.12,`kiri`).pixels([`M.M.M.M`,`.M.M.M.`,`M.M.M.M`],[.275,.6,.12],.12,`kanan`);let t=[[0,1],[1,1],[2,1],[3,1],[4,1],[4,2],[4,3],[4,4],[4,5],[3,5],[2,5],[1,5],[1,4],[1,3],[2,3]],n=Q(),r=Q();t.forEach(([e,t],i)=>{let a=.19-i*.004;(i<4?n:r).block(i%2?`#7b7e85`:`#a9acb2`,[0,.35+t*.155-.05,.64+e*.155],[a,a,a],.018)});let i=e=>[Q().block(`#b4b7bc`,[e*.33,.9,-.74],[.2,.28,.28]).block(`#ffffff`,[e*.35,.92,-.76],[.2,.19,.26],0).block(`#050506`,[e*.38,.92,-.81],[.17,.1,.18],0),[e*.33,.9,-.74],`head`],a=e=>[Q().block(`#8b8e95`,[e*.37,.92,-.76],[.2,.22,.3],0),[e*.37,1.03,-.76],e<0?`eyeL`:`eyeR`],o=(e,t)=>[Q().block(`#6d7077`,[e*.3,.2,t],[.17,.4,.19]).block(`#5c5f66`,[e*.33,.05,t-.05],[.24,.1,.28]),[e*.3,0,t]];return{body:[e,[0,.4,.1]],head:[Q().block(`#9b9ea4`,[0,.8,-.68],[.54,.46,.56],.035).block(`#74777e`,[0,1.1,-.56],[.22,.18,.44]).block(`#74777e`,[0,1.24,-.46],[.18,.14,.26]).block(`#74777e`,[0,1.36,-.38],[.14,.12,.14]).pixels([`KKKKK`],[0,.67,-.965],.08),[0,.7,-.42],`body`],tongue:[Q().block(`#c8cbd0`,[0,.67,-1.4],[.09,.05,.9],0).block(`#c8cbd0`,[0,.67,-1.88],[.16,.12,.12],0),[0,.67,-.95],`head`],eyeL:i(-1),eyeR:i(1),lidL:a(-1),lidR:a(1),tail:[n,[0,.45,.6],`body`],curl:[r,[0,.455,1.18],`tail`],legFL:o(-1,-.32),legFR:o(1,-.32),legBL:o(-1,.5),legBR:o(1,.5)}},papan:()=>({base:[Q().block(`#5f5347`,[0,.06,0],[.95,.12,.55]).block(`#5f5347`,[0,.17,0],[.4,.1,.4]),[0,0,0]],body:[Q().block(`#7a6a5a`,[0,.4,.06],[.15,.8,.15]).pixels([`...TTTT...`,`.TTTTTTTT.`,`.TTGGGGTT.`,`TTGGGGGGTT`,`TTGGTTGGTT`,`TTGGTTGGTT`,`TTGGGGGGTT`,`.TTGGGGTT.`,`.TTTTTTTT.`,`...TTTT...`],[0,1.35,0],.156,`depan`,.16),[0,.2,0]]})};function y5(e,t){return u6(e,()=>b5[e](),t,5)}var b5={merpati:()=>{let e=e=>{let t=[0,0,e*.16],n=[e*1.15,2.2,0],r=Q().block(`#7b7e85`,[n[0]+e*.16,1.95,-.05],[.3,1.35,1.5],.05,t);for(let i=0;i<3;i++)r.block(i%2?`#74777e`:`#5c5f66`,[n[0]+e*(.27+i*.03),1.48-i*.14,.55+i*.42],[.24,.62-i*.08,.6],.04,t);return[r.pixels([`LL.LL.`,`LL.LL.`,`......`,`.LL.LL`,`.LL.LL`],[n[0]+e*.34,2.08,-.05],.17,e<0?`kiri`:`kanan`,.1),[e*1.02,2.62,0],`body`]},t=Q().block(`#7b7e85`,[0,2.95,-.65],[.86,.75,.82],.05).block(`#969aa0`,[0,3.55,-.82],[.96,.8,1],.06).pixels([`T.T.T.`,`.T.T.T`,`T.T.T.`],[0,2.86,-1.065],.135);for(let e of[-1,1])t.pixels(e<0?[`..DD`,`DDWW`,`.WKK`,`.WKK`]:[`DD..`,`WWDD`,`KKW.`,`KKW.`],[e*-.31,3.68,-1.325],.085).pixels([`WWW`,`WKW`,`WWW`],[e*.485,3.62,-.95],.11,e<0?`kiri`:`kanan`);let n=e=>[Q().block(`#878a91`,[e*.31,3.64,-1.34],[.36,.28,.03],0),[e*.31,3.78,-1.34],`head`],r=Q().block(`#8f9298`,[0,1.62,.2],[2,1.6,2.3],.09).block(`#8f9298`,[0,2.5,-.3],[1.6,.45,1.4],.07).block(`#a3a6ac`,[0,1.75,-1.08],[1.6,1.4,.4],.07).block(`#b4b7bc`,[0,1.72,-1.34],[1.1,.95,.3],.06).pixels([`D...`,`DD..`,`.D..`,`.DD.`,`..D.`],[.62,1.95,-1.29],.11);for(let e of[-1,1])r.block(`#4d5057`,[e*.5,.82,-.75],[.34,.12,.6]);return{base:[Q().block(`#a9a49a`,[0,.26,0],[2.4,.52,2.4],.06).block(`#8f8a80`,[0,.64,0],[1.9,.26,1.9],.05),[0,0,0]],body:[r,[0,.8,0]],head:[t,[0,2.7,-.45],`body`],lidL:n(-1),lidR:n(1),beak:[Q().block(`#4d5057`,[0,3.34,-1.75],[.24,.16,.42]),[0,3.38,-1.4],`head`],nib:[Q().block(`#4d5057`,[0,3.47,-1.58],[.34,.18,.72]).block(`#d5d7db`,[0,3.6,-1.42],[.44,.18,.28]),[0,3.5,-1.3],`head`],tail:[Q().block(`#7b7e85`,[0,1.95,1.75],[1.2,.24,1.2],.04,[.35,0,0]).block(`#676a71`,[0,1.62,2.45],[1.5,.2,.8],.04,[.35,0,0]),[0,2.1,1.25],`body`],wingL:e(-1),wingR:e(1)}},lampion:()=>{let e=e=>[Q().block(`#95989f`,[e*.5,2.55,-1.31],[.54,.54,.04],0),[e*.5,2.82,-1.31],`body`],t=Q().block(`#a0a3a9`,[0,2.52,0],[2.55,1.56,2.55],.09).block(`#7b7e85`,[0,1.98,0],[2.66,.12,2.66]).block(`#7b7e85`,[0,3.12,0],[2.66,.12,2.66]).block(`#8b8e94`,[0,1.64,0],[1.9,.24,1.9],.05).block(`#5c5f66`,[0,1.45,0],[1.25,.18,1.25]).pixels([`K..K......K..K`,`.KKK......KKK.`,`.WWWW....WWWW.`,`.WWKK....KKWW.`,`.WWKK....KKWW.`,`.WWWW....WWWW.`,`TT..........TT`],[0,2.5925,-1.285],.125),n=Q().block(`#5c5f66`,[0,3.42,0],[3.1,.2,3.1],.05).block(`#74777e`,[0,3.64,0],[2.3,.26,2.3],.05).block(`#74777e`,[0,3.9,0],[1.5,.28,1.5],.05).block(`#74777e`,[0,4.16,0],[.8,.26,.8]).block(`#c2c5ca`,[0,4.42,0],[.32,.32,.32]),r={body:[t,[0,1.4,0]],roof:[n,[0,3.2,0],`body`],lidL:e(-1),lidR:e(1),mouth:[Q().pixels([`KKKK`,`.KK.`],[0,2.09,-1.285],.125),[0,2.15,-1.28],`body`]};for(let e of[-1,1])for(let t of[-1,1])r[`hook${e}${t}`]=[Q().block(`#c2c5ca`,[e*1.45,3.24,t*1.45],[.16,.26,.16]),[e*1.45,3.36,t*1.45],`roof`];for(let e=0;e<4;e++){let t=Q(),n=[e===2?.52:e===3?-.52:0,1.32,e===0?-.52:e===1?.52:0];for(let e of[-.42,0,.42])t.block(e?`#94979d`:`#74777e`,[n[0]||e,.9,n[2]||e],[.17,e?.8:1.05,.17]);r[`tassel${e}`]=[t,n,`body`]}return r},mandor:()=>{let e=e=>[Q().block(`#6d7077`,[e,2.22,0],[.46,.86,.5],.04).block(`#94979d`,[e,2.62,0],[.6,.34,.66],.04),[e,2.5,0],`body`],t=e=>[Q().block(`#6d7077`,[e,1.66,0],[.44,.5,.48],.04).block(`#94979d`,[e,1.22,-.05],[.76,.62,.8],.06).pixels([`K.K.K`],[e,1.08,-.455],.12),[e,1.85,0],e<0?`armL`:`armR`],n=e=>[Q().block(`#4d5057`,[e,.45,0],[.8,.9,1.1],.05).block(`#6d7077`,[e,.14,-.12],[.95,.28,1.45],.05),[e,0,0]],r=e=>[Q().block(`#777a82`,[e*.465,2.45,-1.045],[.48,.49,.05],0),[e*.465,2.695,-1.045],`body`],i=Q().block(`#7f8289`,[0,1.95,0],[2.7,2.1,2],.08).block(`#5c5f66`,[0,.95,0],[2.9,.25,2.2],.05).block(`#94979d`,[0,3.05,0],[2.9,.25,2.2],.05).pixels([`LLLLLLLLLLLL`,`LKKTKKTKKTKL`,`LKKTKKTKKTKL`,`LKKTKKTKKTKL`,`LLLLLLLLLLLL`],[0,1.45,-1.02],.135,`depan`,.08).pixels([`DD........DD`,`.DDD....DDD.`,`..WWW..WWW..`,`..WWK..KWW..`,`..WWK..KWW..`],[0,2.45,-1.01],.15,`depan`,.05);for(let e of[-1.18,1.18])for(let t of[1.2,2.75])i.block(`#c2c5ca`,[e,t,-1.02],[.15,.15,.08],0);return{body:[i,[0,.9,0]],hat:[Q().block(`#c2c5ca`,[0,3.23,-.6],[1.9,.12,1.7]).block(`#c2c5ca`,[0,3.48,-.55],[1.4,.42,1.2],.06).block(`#94979d`,[0,3.72,-.55],[.3,.12,1.24]),[0,3.17,-.4],`body`],lidL:r(-1),lidR:r(1),armL:e(-1.68),armR:e(1.68),fistL:t(-1.68),fistR:t(1.68),legL:n(-.8),legR:n(.8)}}};function x5(e,t){return e===`lampion`?u6(`p-lampion`,()=>({body:[Q().block(`#a0a3a9`,[0,0,0],[.95,.8,.95],.05).block(`#7b7e85`,[0,0,0],[1.01,.09,1.01]).block(`#5c5f66`,[0,.47,0],[1.1,.14,1.1]).block(`#74777e`,[0,.61,0],[.6,.16,.6]).block(`#5c5f66`,[0,-.47,0],[.6,.14,.6]),[0,.6,0]],tassel:[Q().block(`#94979d`,[0,-.8,0],[.14,.55,.14]),[0,-.53,0],`body`]}),t,1.4):u6(`p-mandor`,()=>({body:[Q().block(`#8b8e94`,[0,-.35,0],[.74,1.6,.74],.04).block(`#6d7077`,[0,-.25,0],[.82,.16,.82]),[0,-1.1,0]],tassel:[Q().block(`#c2c5ca`,[0,.36,0],[.98,.3,.98],.04).block(`#050506`,[0,.5,0],[.62,.05,.62],0),[0,.25,0],`body`]}),t,1.6)}var S5=512,C5=class{targets;scene=new tc;cam=new x_;geo=new Tl;pos=new Float32Array(S5*4*3);world=new Float32Array(S5*4*3);ctr=new Float32Array(S5*4*4);pig=new Float32Array(S5*4*4);mat;layout;paint;texel;constructor(e,t,n){this.layout=e,this.paint=t,this.texel=1/n,this.targets=e.areas.map(()=>new mo(te*n,te*n,{depthBuffer:!1,generateMipmaps:!1,minFilter:en,magFilter:en}));let r=(e,t,n)=>{let r=new cl(t,n);r.setUsage(wi),this.geo.setAttribute(e,r)};r(`position`,this.pos,3),r(`aWorld`,this.world,3),r(`aCtr`,this.ctr,4),r(`aPig`,this.pig,4);let i=new Uint16Array(S5*6);for(let e=0;e<S5;e++)i.set([0,1,2,2,1,3].map(t=>t+e*4),e*6);this.geo.setIndex(new cl(i,1)),this.mat=new pg({vertexShader:`attribute vec3 aWorld; attribute vec4 aCtr, aPig; varying vec3 vW; varying vec4 vC, vP;
        void main(){ vW=aWorld; vC=aCtr; vP=aPig; gl_Position=vec4(position.xy*2.-1.,0.,1.); }`,fragmentShader:`precision highp float; varying vec3 vW; varying vec4 vC, vP; uniform float uSoft;
        void main(){
          vec3 d=vW-vC.xyz; float len=length(d); vec3 n=d/max(len,1e-4); float s=vP.w;
          float w=.11*sin(5.*n.x+s)*sin(5.*n.z+1.7*s)+.06*sin(11.*n.x-9.*n.z+2.3*s)+.05*sin(9.*n.y+s);
          float f=len-vC.w*(.9+w);
          float a=1.-smoothstep(-uSoft,uSoft,f);
          if(a<.01) discard;
          gl_FragColor=vec4(vP.rgb,a);
        }`,uniforms:{uSoft:{value:.08}},depthTest:!1,depthWrite:!1,transparent:!0,side:2,blending:5,blendEquation:100,blendSrc:204,blendDst:205,blendEquationAlpha:104,blendSrcAlpha:201,blendDstAlpha:201});let a=new xd(this.geo,this.mat);a.frustumCulled=!1,this.scene.add(a)}clear(e){let t=e.getClearColor(new G),n=e.getClearAlpha();e.setClearColor(0,0);for(let t of this.targets)e.setRenderTarget(t),e.clear(!0,!1,!1);e.setRenderTarget(null),e.setClearColor(t,n)}rebuild(e){this.clear(e),this.paint.queue=[...this.paint.log],this.flush(e,1/0)}flush(e,t=160){let n=this.paint.queue;if(!n.length)return;let r=n.splice(0,Math.max(t,n.length>>2));for(let t=0;t<this.targets.length;t++){let n=r.filter(e=>e.area===t);n.length&&this.draw(e,t,n)}}draw(e,t,n){let r=this.layout.areas[t].density,i=1.5/r;this.mat.uniforms.uSoft.value=1.3/r*this.texel;let a={x:0,y:0,z:0,u:0,v:0,n:0},o=0,s=()=>{if(!o)return;this.geo.setDrawRange(0,o*6);for(let e of[`position`,`aWorld`,`aCtr`,`aPig`])this.geo.getAttribute(e).needsUpdate=!0;let n=e.autoClear;e.autoClear=!1,e.setRenderTarget(this.targets[t]),e.render(this.scene,this.cam),e.setRenderTarget(null),e.autoClear=n,o=0};for(let e of n)for(let n of this.paint.byArea[t]){if(!L(n,e,a))continue;let t=e.r*1.16+i,c=Math.max(-i,a.u-t),l=Math.min(n.su+i,a.u+t),u=Math.max(-i,a.v-t),d=Math.min(n.sv+i,a.v+t);if(!(c>=l||u>=d)){for(let t=0;t<4;t++){let i=t&1?l:c,s=t&2?d:u,f=o*4+t;this.pos.set([(n.ax+i*r)/te,(n.ay+s*r)/te,0],f*3),this.world.set([n.O[0]+n.U[0]*i+n.V[0]*s,n.O[1]+n.U[1]*i+n.V[1]*s,n.O[2]+n.U[2]*i+n.V[2]*s],f*3),this.ctr.set([a.x,a.y,a.z,e.r],f*4),this.pig.set([e.pig&1?1:0,e.pig&2?1:0,e.pig&4?1:0,e.seed],f*4)}++o>=S5&&s()}}s()}measure(e,t){let n=this.targets[t],r=n.width/te,i=new Uint8Array(n.width*n.height*4);e.readRenderTargetPixels(n,0,0,n.width,n.height,i);let a=this.layout.areas[t].density,o=0,s=0;for(let e of this.paint.counted[t]){let t=e.grid;for(let c=0;c<e.th;c++)for(let l=0;l<e.tw;l++){let u=Math.floor((l+.5)/a*2),d=Math.floor((c+.5)/a*2);if(u>=t.cw||d>=t.ch||!t.valid[d*t.cw+u])continue;s++;let f=Math.floor((e.ax+l+.5)*r);i[(Math.floor((e.ay+c+.5)*r)*n.width+f)*4+3]>127&&o++}}return s?o/s:0}dispose(){this.targets.forEach(e=>e.dispose()),this.geo.dispose(),this.mat.dispose()}};function w5(e,t,n,r,i){e.beginPath(),t===`segitiga`?(e.moveTo(n,r-i*1.02),e.lineTo(n+i*1.08,r+i*.82),e.lineTo(n-i*1.08,r+i*.82),e.closePath()):t===`lingkaran`?e.arc(n,r,i*.96,0,Math.PI*2):e.rect(n-i*.86,r-i*.86,i*1.72,i*1.72)}var T5=new Map;function E5(e){let t=T5.get(e);if(t)return t;let n=document.createElement(`canvas`);n.width=256,n.height=144;let r=n.getContext(`2d`),i=O(e),a=D(e),o=i.length===2?236:136;return r.fillStyle=`#11131a`,r.strokeStyle=`#ffffff`,r.lineWidth=9,r.lineJoin=`round`,r.beginPath(),r.roundRect(128-o/2,8,o,126,34),r.fill(),r.stroke(),i.forEach((e,t)=>{let n=i.length===2?74+t*108:128;w5(r,e,n,72,38),r.fillStyle=T[a[t]],r.fill(),r.lineWidth=9,r.strokeStyle=`#ffffff`,r.stroke()}),t=new lp(n),t.colorSpace=vi,t.generateMipmaps=!0,t.minFilter=nn,T5.set(e,t),t}var e7=[];function t7(e){if(e7[e])return e7[e];let t=document.createElement(`canvas`);t.width=256,t.height=144;let n=t.getContext(`2d`);n.fillStyle=`#11131a`,n.beginPath(),n.arc(128,72,64,0,Math.PI*2),n.fill(),n.lineWidth=13,n.strokeStyle=`#4a4e5a`,n.beginPath(),n.arc(128,72,54,0,Math.PI*2),n.stroke(),n.strokeStyle=`#ffffff`,n.beginPath(),n.arc(128,72,54,-Math.PI/2,-Math.PI/2+e/12*Math.PI*2),n.stroke(),n.lineCap=`round`,n.lineWidth=12,n.beginPath(),n.moveTo(106,50),n.lineTo(150,94),n.moveTo(150,50),n.lineTo(106,94),n.stroke();let r=new lp(t);return r.colorSpace=vi,e7[e]=r,r}var n7=new H,r7=class{sprite;mat;constructor(e=!1){this.mat=new lu({transparent:!0,depthWrite:!1,depthTest:!e,toneMapped:!1,fog:!1}),this.sprite=new Cu(this.mat),this.sprite.renderOrder=5}set(e,t,n,r,i=e,a=0,o=0,s=!1){let c=a>0&&Math.sin(o*22)>0?i:e,l=t>0?t7(Math.max(0,Math.min(12,Math.ceil(t/3*12)))):E5(c);this.mat.map!==l&&(this.mat.map=l,this.mat.needsUpdate=!0),this.mat.opacity=s?.35:1;let u=this.sprite.getWorldPosition(n7).distanceTo(n),d=(r?1.35:1.05)*Math.max(.8,Math.min(3.2,u/8.5));this.sprite.scale.set(d*1.25,d*.7,1)}dispose(){this.mat.dispose()}},i7=(e,t,n,r,i,a,o,s)=>({drop:e,lean:t,bob:n,swing:r,twist:i,sway:a,fold:o,headX:s}),a7={idle:i7(.018,.01,0,0,0,0,0,0),walk:i7(.026,-.05,.012,.5,.09,.03,.08,.02),run:i7(.055,-.15,.034,.85,.16,.035,.3,.07),sprint:i7(.07,-.36,.05,1.3,.3,.05,.42,.2),jump:i7(-.03,-.08,0,0,0,0,.25,-.05),fall:i7(.03,.1,0,0,0,0,.1,.12),land:i7(.12,-.2,0,0,0,0,.2,.05),roll:i7(.16,-.75,0,0,0,0,.6,-.5),dead:i7(.05,.1,0,0,0,0,0,.1),cheer:i7(.03,.04,0,0,0,0,.2,.1)},o7=Object.keys(a7),s7=.92,c7={homes:[[-p6.x*s7*1.04,0],[p6.x*s7*1.04,0]],offset:[0,.5],reach:.22,lift:.17,cadence:e=>e<2.4?1.1+e*.42:2.1+(e-2.4)*.25},l7={x:.38,y:-.36,z:-.26,rx:-.75,ry:0,rz:0},u7=[-.08,-.48,-.04],d7=.24,f7=[`L`,`R`],p7=new W,m7=new W,h7=new xa,g7=new Eo,_7=new H(1,1,1),v7=new H,y7=[new H,new H],b7=new H,x7=new H,S7=new H,C7=new H,w7=new H,T7=[new H,new H],E7=[new V,new V],e9=(m6*2*.996)**2,t9=class{root=new ys;u=p5();gait=new ux(c7);body=`idle`;arms=`ready`;mood=`biasa`;since=0;onStep=null;spin=new ys;mat;rig;paints;w=Object.fromEntries(o7.map(e=>[e,+(e===`idle`)]));cur={...a7.idle};gun={...l7};right=new H(0,-.4,-.1);left=new H(...u7);squash=new E8(17,.5);recoil=new E8(34,.62);flinchX=new E8(20,.42);flinchZ=new E8(20,.42);hatX=new E8(15,.3);hatZ=new E8(15,.3);hatY=new E8(24,.35);hairX=new E8(13,.28);hairZ=new E8(13,.28);hemX=new E8(16,.3);hemZ=new E8(16,.3);packX=new E8(19,.38);blink=new ex;t=0;lx=0;ly=0;lz=0;vx=0;vy=0;vz=0;yawRate=0;lastYaw=0;hipYaw=0;air=0;chestYaw=0;landT=9;shotT=9;hurtT=9;moodT=0;bigShot=0;aimW=0;twoW=0;gripW=0;spinW=0;headY=0;headX=0;gazeX=0;shown=0;want=0;switchT=9;fidget=null;fidT=0;fidLen=1;still=0;lookT=0;look=0;fresh=!0;hatFly=0;tilt=[0,0];constructor(e,t,n=f6){this.paints=t,this.mat=m5(this.u,e),this.root.add(this.spin),this.dress(n),this.gait.onStep=(e,t,n)=>{this.air<.5&&this.body!==`dead`&&this.onStep?.(e,n)}}dress(e){this.rig&&d6(this.rig),this.rig=u6(`rona-${JSON.stringify(e)}`,()=>T6(this.paints,e),this.mat,1.9),this.rig.root.scale.setScalar(s7),this.spin.add(this.rig.root)}dispose(){d6(this.rig),this.mat.dispose(),this.root.removeFromParent()}reset(){this.fresh=!0,this.gait.reset(),this.body=`idle`,this.since=0,this.hatFly=0;for(let e of o7)this.w[e]=+(e===`idle`);Object.assign(this.gun,l7),this.left.set(...u7),Object.assign(this.cur,a7.idle),this.aimW=this.gripW=this.spinW=this.air=0;for(let e of[this.squash,this.recoil,this.flinchX,this.flinchZ,this.hatX,this.hatZ,this.hatY,this.hairX,this.hairZ,this.hemX,this.hemZ,this.packX])e.set(0);this.landT=this.shotT=this.hurtT=this.switchT=9,this.shown=this.want,this.u.uAsh.value=0,this.fidget=null,this.still=0}on(e,t){switch(e.t){case`shoot`:this.shotT=0,this.bigShot=+(e.weapon===2),this.recoil.kick(e.weapon===1?.9:e.weapon===2?5.5:2.6),e.weapon===2&&(this.squash.kick(-.7),this.flinchX.kick(1.6));break;case`jump`:this.squash.kick(1.3);break;case`touchdown`:this.landT=0,this.squash.kick(-Z(e.v*.24,.6,2.4)),this.hatY.kick(e.v*.12);break;case`hurt`:{this.hurtT=0,this.feel(`sakit`,.7);let e=t?Math.atan2(t.x-this.lx,t.z-this.lz)-this.lastYaw:0;this.flinchX.kick(Math.cos(e)*-6),this.flinchZ.kick(Math.sin(e)*6),this.squash.kick(-.9),this.hatY.kick(1.4);break}case`evade`:case`parry`:this.feel(`senang`,.9);break;case`wrong`:this.feel(`kaget`,.7);break;case`melt`:this.feel(`senang`,1);break;case`dry`:this.feel(`kaget`,.5);break;case`areaDone`:case`bossDown`:this.feel(`senang`,3)}}feel(e,t){this.mood=e,this.moodT=t}choose(e,t,n){if(e.state===`lost`)return`dead`;if(e.state===`won`)return`cheer`;let r=e.p,i=this.body;return r.roll>0?`roll`:!r.grounded&&(r.coyote<=0||r.vy>1)?r.vy>.5?`jump`:`fall`:this.landT<.13&&t<4?`land`:t>(i===`sprint`?6.4:6.88)&&n>.6?`sprint`:t>(i===`run`||i===`sprint`?2.2:2.7)?`run`:t>(i===`idle`?.55:.3)?`walk`:`idle`}chooseArms(e){return this.body===`dead`||this.body===`cheer`||this.body===`roll`?`free`:e.p.swipe>.04?`swipe`:this.switchT<d7?`switch`:this.shotT<.14?`shoot`:this.shotT<.9||e.aiming?e.refilling&&this.shotT>.4&&!e.aiming?`reload`:`aim`:e.refilling?`reload`:`ready`}update(e,t){if(e<=0)return;let n=this.rig.parts;this.fresh&&=(this.lx=t.x,this.ly=t.y,this.lz=t.z,this.lastYaw=t.yaw,this.vx=this.vy=this.vz=0,this.gait.plant(t.x,t.z,t.yaw,t.y,t.ground),!1),this.t+=e,this.landT+=e,this.shotT+=e,this.hurtT+=e,this.switchT+=e;let r=this.vx,i=this.vy,a=this.vz;this.vx=X(this.vx,(t.x-this.lx)/e,22,e),this.vz=X(this.vz,(t.z-this.lz)/e,22,e),this.vy=X(this.vy,(t.y-this.ly)/e,22,e),this.lx=t.x,this.ly=t.y,this.lz=t.z,this.yawRate=X(this.yawRate,x8(t.yaw-this.lastYaw)/e,14,e),this.lastYaw=t.yaw;let o=Math.cos(t.yaw),s=Math.sin(t.yaw),c=Math.hypot(this.vx,this.vz),l=this.vx*o-this.vz*s,u=this.vx*s+this.vz*o,d=c>.2?-u/c:0,f=c>.2?l/c:0,p=Z(((this.vx-r)*o-(this.vz-a)*s)/e,-60,60),m=Z(((this.vx-r)*s+(this.vz-a)*o)/e,-60,60),h=Z((this.vy-i)/e,-90,90),g=this.choose(t,c,d);g===this.body?this.since+=e:(this.body=g,this.since=0,g===`cheer`&&this.feel(`senang`,1e9),g===`dead`&&this.feel(`kalah`,1e9)),t.weapon!==this.want&&(this.want=t.weapon,this.switchT=0),this.switchT>d7*.42&&(this.shown=this.want),this.arms=this.chooseArms(t);let _=this.body,v=this.arms,y=this.cur,b=1-Math.exp(-(_===`roll`||_===`dead`?30:_===`land`||_===`jump`?24:13)*e);for(let e in y)y[e]=0;for(let e of o7){let t=this.w[e]+=(+(e===_)-this.w[e])*b,n=a7[e];for(let e in y)y[e]+=n[e]*t}let x=_===`jump`||_===`fall`||_===`roll`;this.air=X(this.air,x||_===`dead`?1:0,x?26:34,e),this.fidgets(e,t,c);let S=c>.4?Math.atan2(-l,-u):0,C=Math.abs(S)>1.75;this.hipYaw=X(this.hipYaw,_===`dead`||_===`roll`?0:Z(C?x8(S-Math.PI):S,-.95,.95),11,e);let w=this.gait.phase*Math.PI*2,T=c>.4&&!x;this.squash.step(0,e),this.recoil.step(0,e),this.flinchX.step(0,e),this.flinchZ.step(0,e);let E=Z(this.squash.x,-.2,.09);this.hatX.step(Z(m*.006+u*.01,-.16,.16),e),this.hatZ.step(Z(-p*.006,-.16,.16),e),this.hatY.step(Z(-this.vy*.006,0,.07),e),this.hairX.step(Z(u*.05-this.vy*.05+m*.004,-.75,.4),e),this.hairZ.step(Z(-l*.03-this.yawRate*.05,-.4,.4),e),this.hemX.step(Z(u*.022+m*.003,-.22,.22),e),this.hemZ.step(Z(-l*.022-this.yawRate*.02,-.2,.2),e),this.packX.step(Z(h*.0016+m*.002,-.14,.14),e),!x&&_!==`dead`&&this.air>.6&&this.gait.plant(t.x,t.z,t.yaw+this.hipYaw,t.y,t.ground,this.vx*.05,this.vz*.05),_===`cheer`&&this.cheerHop(this.since)>0&&this.gait.reset(),this.gait.step(e,t.x,t.y,t.z,t.yaw+this.hipYaw,x?0:this.vx,x?0:this.vz,t.ground);for(let n=0;n<2;n++)this.foot(n,e,t,o,s,_===`dead`?this.since:0);let D=Math.sin(this.t*(1.9+c*.35)),O=this.w.idle+this.w.walk*.5,k=this.gait.duty,A=w*2-k*Math.PI*2,j=T?Math.cos(A)*(c>2.4?-1:.8):0,ee=Math.sin(w-k*Math.PI+Math.PI/2),M=this.since,N=_===`cheer`?this.cheerHop(M):0,te=_===`dead`?this.since:0,P=t.p.swipe>0?1-t.p.swipe/ut:-1,ne=+(c>.5),re=y.lean*(ne?d>=0?.35+.65*d:.6*d:1)-Z(m,-40,40)*-.0022+this.flinchX.x*.3,ie=-f*y.lean*-.45-this.yawRate*Math.min(1,c/6)*-.018+this.flinchZ.x*.3,ae=y.drop-E-j*y.bob-D*.004*O+(this.fidget===`regang`?-.02*T8(this.fidT/this.fidLen):0);w7.set(ee*y.sway*.55,b6-ae,0);let oe=Math.sin(w+Math.PI*(1-k))*y.twist;h7.setFromEuler(g7.set(re*.35,this.hipYaw+oe*.5,ie*.4+ee*y.sway,`YXZ`));let se=0;for(let e=0;e<2&&_!==`dead`&&_!==`roll`;e++){y7[e].set((e?1:-1)*p6.x,p6.y-b6,0).applyQuaternion(h7).add(w7);let t=T7[e],n=(y7[e].x-t.x)**2+(y7[e].z-t.z)**2;se=Math.max(se,y7[e].y-t.y-Math.sqrt(Math.max(.03,e9-n)))}w7.y-=Math.min(se,.15),p7.compose(w7,h7,_7),n.hips.position.copy(w7),n.hips.quaternion.copy(h7);let F=+(this.shown>0);this.aimW=X(this.aimW,+(v===`aim`||v===`shoot`),v===`shoot`?60:13,e),this.twoW=X(this.twoW,F&&v!==`free`&&v!==`swipe`?1:0,14,e),this.gripW=X(this.gripW,+(v===`reload`),14,e);let ce=-.78*this.twoW*(.55+.45*this.aimW)-.42*this.gripW*(1-F)-.1*this.aimW*(1-F)-oe*(1-this.aimW*.7);P>=0&&(ce=P<.14?-.75*S8(P/.14):P<.45?-.75+1.6*C8((P-.14)/.31):.85*(1-S8((P-.45)/.55))),this.chestYaw=X(this.chestYaw,ce,P>=0?45:16,e);let le=re*.75+this.recoil.x*(this.bigShot?.5:.12)-D*.012*O+(_===`cheer`?Math.sin(M*9)*.05:0),ue=n.chest;ue.position.set(0,x6-b6,0),ue.quaternion.setFromEuler(g7.set(le,this.chestYaw-this.hipYaw-oe*.5,ie*.6-ee*y.sway*1.4,`YXZ`));let de=1+D*.014*O+Z(-E,0,.2)*.35;ue.scale.set(de,1-(de-1)*.6,de),m7.multiplyMatrices(p7,r9(ue));let fe=t.state===`play`?t.pitch*.5:0;this.lookT-=e,this.lookT<=0&&(this.lookT=1.2+Math.random()*2.6,this.look=O>.6&&!t.aiming?(Math.random()-.5)*.9:0);let pe=this.look*O*(1-this.aimW)-Z(this.yawRate*.035,-.25,.25),me=fe-re*.8+y.headX*.4+(v===`reload`?-.3:0)+(_===`roll`?-.7:0),he=0,ge=this.fidget?T8(this.fidT/this.fidLen):0,_e=this.fidT/this.fidLen;this.fidget===`lihat`&&(pe+=Math.sin(S8(_e)*Math.PI*2)*.95),this.fidget===`cek`&&(pe+=1.05*ge,me-=.2*ge),this.fidget===`lambai`&&(he+=.14*ge*Math.sin(_e*14)),this.fidget===`regang`&&(me+=.3*ge),this.fidget===`putar`&&(me-=.25*ge),_===`cheer`&&(me=.16+Math.sin(M*9)*.07,he=Math.sin(M*4.5)*.16,pe=0),_===`dead`&&(me=.25*S8(te*3),he=.35*S8((te-.45)*4),pe=0),this.headY=X(this.headY,pe,10,e),this.headX=X(this.headX,me,14,e),n.head.quaternion.setFromEuler(g7.set(this.headX+this.flinchX.x*.25,this.headY-this.chestYaw,he-ie*.5+this.flinchZ.x*.2,`YXZ`)),n.hair.rotation.set(this.hairX.x,0,this.hairZ.x),n.hem.rotation.set(this.hemX.x,0,this.hemZ.x-ee*y.sway*.8),n.hem.scale.set(1+Z(-this.vy*.018,0,.12)-E*.4,1,1+Z(-this.vy*.018,0,.12)-E*.4),n.pack.rotation.set(this.packX.x,0,ee*y.sway*.6),this.hat(e,te),this.face(e,t),this.turns(t,e,te,M,N),f7.forEach((e,t)=>this.leg(e,t)),this.weapon(e,t,P,w,_e,ge,T);for(let r=0;r<3;r++)n[`vial${r}`].scale.y=X(n[`vial${r}`].scale.y,Math.max(.03,t.tanks[r]/100),18,e);this.u.uAsh.value=X(this.u.uAsh.value,_===`dead`?.85:0,_===`dead`?2.6:8,e)}fidgets(e,t,n){let r=this.body===`idle`&&n<.2&&this.arms===`ready`&&this.hurtT>2;if(this.still=r?this.still+e:0,!r)this.fidget=null;else if(this.fidget)(this.fidT+=e)>=this.fidLen&&(this.fidget=null,this.still=t.stage?.6:0);else if(this.still>(t.stage?1.8:3.5)){let e=t.stage?[`lambai`,`lihat`,`putar`,`cek`,`regang`,`ketuk`]:[`lihat`,`putar`,`cek`,`ketuk`,`regang`];this.play(e[Math.floor(Math.random()*e.length)])}}play(e){e===`putar`&&this.shown>0&&(e=`cek`),this.fidget=e,this.fidT=0,this.fidLen={lihat:2.4,putar:1.1,cek:1.7,ketuk:1.8,lambai:1.9,regang:1.9}[e],(e===`lambai`||e===`putar`)&&this.feel(`senang`,this.fidLen)}get idling(){return this.fidget}cheerHop(e){if(e<.18)return 0;if(e<.78)return Math.sin((e-.18)/.6*Math.PI)*.62;let t=(e-.95)%1.4;return t>0&&t<.36&&e>.95?Math.sin(t/.36*Math.PI)*.2:0}turns(e,t,n,r,i){let a=this.spin,o=this.rig.root,s=0,c=0;if(a.quaternion.identity(),this.body===`roll`){let t=1-e.p.roll/st,n=Math.cos(e.yaw),r=Math.sin(e.yaw),i=(.15*t+.85*S8(t))*Math.PI*2,o=e.p.rx*n-e.p.rz*r,l=e.p.rx*r+e.p.rz*n;C7.set(l,0,-o).normalize(),a.quaternion.setFromAxisAngle(C7,i),s=.62,c=-.16*T8(t),this.spinW=1}else if(this.body===`dead`){let e=Z(n/.62,0,1),t=S8(e),r=T8((n-.6)/.22)*.05;a.quaternion.setFromAxisAngle(C7.set(1,0,0),1.32*t-r*2),s=.1,c=Math.sin(e*Math.PI)*.34+.13*t+r,o.position.z=0}else if(this.body===`cheer`){let e=Z((r-.18)/.6,0,1);a.quaternion.setFromAxisAngle(C7.set(0,1,0),S8(e)*Math.PI*2),c=i}a.position.set(0,s+c,this.body===`dead`?.45*S8(n/.6):0),o.position.y=-s,this.body!==`roll`&&(this.spinW=X(this.spinW,0,20,t))}hat(e,t){let n=this.rig.parts.hat,r=this.rig.rest.hat;if(this.body===`dead`){this.hatFly=Math.min(1,t/.7);let e=this.hatFly;n.position.set(r.x+.28*e,r.y+.42*C8(e),r.z+.1*e+Math.sin(e*Math.PI)*-.75),n.rotation.set(-e*5.2,0,e*.9)}else this.hatFly=X(this.hatFly,0,12,e),n.position.set(r.x,r.y+Z(this.hatY.x,-.02,.2),r.z),n.rotation.set(this.hatX.x,0,this.hatZ.x)}face(e,t){let n=this.rig.parts;(this.moodT-=e)<=0&&(this.mood=t.hearts===1&&t.state===`play`?`kaget`:this.arms===`shoot`||this.body===`sprint`?`fokus`:t.stage||this.fidget?`senang`:`biasa`);let r=this.mood,i=r===`senang`,a=r===`sakit`||r===`kalah`?1:this.body===`cheer`?Math.sin(this.since*2.2)>.2?.92:0:Math.max(this.blink.step(e),r===`fokus`?.22:0);n.lids.scale.y=X(n.lids.scale.y,Math.max(.001,a),60,e),n.lids.visible=!0,this.gazeX=X(this.gazeX,Z((this.headY+this.look*.6)*.06,-.034,.034),14,e),n.eyes.position.x=this.rig.rest.eyes.x-this.gazeX,n.eyes.position.y=this.rig.rest.eyes.y+(r===`kaget`?.012:0),n.eyes.scale.y=r===`kaget`?.6:1;let o=r===`fokus`||r===`sakit`?.32:r===`kaget`||r===`kalah`?-.34:0,s=o?1:.001,c=r===`kaget`?.02:0;for(let[t,r]of[[n.browL,1],[n.browR,-1]])t.scale.setScalar(X(t.scale.x,s,26,e)),t.rotation.z=X(t.rotation.z,-o*r,26,e),t.position.y=(r>0?this.rig.rest.browL:this.rig.rest.browR).y+c;let l=r===`sakit`||r===`kaget`?2:i?this.body===`cheer`||this.moodT>.6?3:1:r===`fokus`?0:r===`kalah`?4:0;for(let e=0;e<5;e++)n[`mouth${e}`].scale.setScalar(e===l?1:.001)}foot(e,t,n,r,i,a){let o=this.gait.feet[e],s=e?1:-1,c=Math.hypot(this.vx,this.vz),l=Z(c/3,0,1),u=o.x-n.x,d=o.z-n.z,f=(u*r-d*i)/s7,p=(u*i+d*r)/s7,m=(o.y-n.y)/s7,h=x8(o.yaw-n.yaw),g;o.down?(g=Z(((c>.3?-(u*this.vx+d*this.vz)/c:0)-.06)*4.2,0,.75)*l,this.fidget===`ketuk`&&e&&(g=-Math.max(0,Math.sin(this.fidT*16))*.35*Math.min(1,this.fidT*4))):g=(o.p<.45?.95*(1-o.p/.45):-.38*T8((o.p-.45)/.55))*Math.max(.2,l);let _=this.tilt[e]=X(this.tilt[e],g,34,t),v=Math.cos(_),y=Math.sin(_),b=_>0?g6*(v-1)-h6*y:_6*(1-v)-h6*y;if(m+=h6*v+(_>0?g6:-_6)*y,f+=Math.sin(h)*b,p+=Math.cos(h)*b,this.air>.001){let t=s*.15,n=.16,r=.05,i=.3;if(this.body===`jump`)n=e?.3:.12,r=e?-.2:.16,i=e?-.1:.7;else if(this.body===`fall`)n=e?.13:.2,r=e?-.1:.12,i=e?-.25:.35,t=s*.19;else if(this.body===`roll`)n=.36,r=-.24,i=.2;else if(this.body===`dead`){let o=S8(a*2.4),c=T8(a/.75);t=s*.2,n=h6+.06*o+c*.2*(e?1:.4),r=-.12*o-c*.22,i=-.5*o}f+=(t-f)*this.air,m+=(n-m)*this.air,p+=(r-p)*this.air,_+=(i-_)*this.air,h*=1-this.air}this.body===`cheer`&&this.cheerHop(this.since)>.02&&(f=s*.17,m=.2,p=e?-.06:.1,_=.5,h=0),T7[e].set(f,m,p),E7[e].set(-_,h)}leg(e,t){let n=this.rig.parts,r=t?1:-1,i=T7[t],a=E7[t],o=this.hipYaw+a.y*.4;lx(n[`thigh${e}`],n[`shin${e}`],y7[t].set(r*p6.x,p6.y-b6,0).applyMatrix4(p7),i,m6,m6,S7.set(-Math.sin(o)+r*.06,.1,-Math.cos(o)));let s=n[`foot${e}`];s.position.copy(i),s.rotation.set(a.x,a.y,0,`YXZ`)}weapon(e,t,n,r,i,a,o){let s=this.rig.parts,c=this.gun,l=this.arms,u=this.body,d=this.shown,f=this.gait.duty;for(let e=0;e<2;e++)y7[e].set((e?1:-1)*v6.x,v6.y-x6,0).applyMatrix4(m7);w7.addVectors(y7[0],y7[1]).multiplyScalar(.5);let p=Math.sin(r-f*Math.PI+Math.PI)*this.cur.swing*+!!o,m=t.pitch,h,g,_,v,y=0,b=0,x=15,S=this.body===`sprint`?.36:.42;if(d===0){let e=.52-p*.75;h=.4,g=-Math.cos(e)*S,_=-Math.sin(e)*S-.05,v=e-1.25+this.w.sprint*.7}else h=.13,g=-.4+Math.abs(p)*.02,_=-.14+p*.05,v=-.42,y=.55,b=.1+p*.08;let C=Z(m,-1.2,.85),w=Math.cos(C*.85),T=Math.sin(C*.85);if(d===0){let e=-.06,t=-.49;h+=(.36-h)*this.aimW,g+=(e*w-t*T-g)*this.aimW,_+=(e*T+t*w-_)*this.aimW}else h+=(.12-h)*this.aimW,g+=(-.19+T*.12-g)*this.aimW,_+=(-.13-_)*this.aimW;if(v+=(C-v)*this.aimW,y*=1-this.aimW,b*=1-this.aimW,this.gripW>.01){let e=this.gripW,t=Math.sin(this.t*17);h+=(.12-h)*e,g+=(-.36+t*.012-g)*e,_+=(-.25-_)*e,v+=(.3+t*.05-v)*e,y+=(.25-y)*e,b+=(.2-b)*e}if(l===`switch`){let e=T8(Z(this.switchT/d7,0,1));g-=.3*e,_+=.2*e,v-=1.1*e,x=40}l===`shoot`&&(x=60);let E=0,D=0,O=0,k=0;if(n>=0){let e=n<.14?-1.25*S8(n/.14):n<.45?-1.25+2.7*C8((n-.14)/.31):1.45*(1-S8((n-.6)/.4));h=.12-Math.sin(e)*.5,_=-Math.cos(e)*.46-.04,g=-.2+Math.cos(e)*.05,v=-.12,y=e,b=-1.2,x=60}if(this.fidget===`putar`&&d===0&&(h=.36,g=-.14+.06*a,_=-.4,v=-.6*a+S8(Z((i-.15)/.65,0,1))*Math.PI*-4,x=40),this.fidget===`cek`&&(h+=(.16-h)*a,g+=(-.16-g)*a,_+=(-.34-_)*a,v+=(.45-v)*a,y+=(.7-y)*a),u===`roll`&&(h=.18,g=-.26,_=-.24,v=.4,x=40),u===`cheer`){let e=Math.sin(this.since*9)*.06;h=.42,g=.44+e,_=-.1,v=1.35+e,b=.15,x=Math.min(18,4+this.since*50)}if(u===`dead`){let e=Math.min(1,this.since/.6);h=.75*w8(e),g=-.5+Math.sin(e*Math.PI)*.45,_=.12,v=-e*7.4,y=.6*e,b=1.4*e,x=30}(u===`jump`||u===`fall`)&&(g+=.06),Math.abs(c.rx-v)>Math.PI&&this.fidget!==`putar`&&u!==`dead`&&(c.rx=x8(c.rx-v)+v);let A=1-Math.exp(-x*e);c.x+=(h-c.x)*A,c.y+=(g-c.y)*A,c.z+=(_-c.z)*A,c.rx+=(v-c.rx)*A,c.ry+=(y-c.ry)*A,c.rz+=(b-c.rz)*A;let j=Z(this.recoil.x,-.06,.25);x7.set(w7.x+c.x,w7.y+c.y+j*.12,w7.z+c.z+j*.9);let ee=s.gun;ee.rotation.set(c.rx+j*1.7,c.ry,c.rz,`YXZ`);for(let e=0;e<3;e++)s[`gun${e}`].scale.setScalar(e===d?1:.001);let M=d===2?Z((this.shotT-.12)/.95,0,1):1;if(s.balloon.scale.setScalar(Math.max(.001,t.tanks.some(e=>e>6)?w8(M):.001)),b7.copy(x7),u===`dead`){let e=S8(this.since*2.4),t=this.right;b7.set(y7[1].x+t.x+(.3-t.x)*e,y7[1].y+t.y+(-.05-t.y)*e,y7[1].z+t.z+(.05-t.z)*e)}lx(s.armR,s.foreR,y7[1],b7,y6,y6,S7.set(.55,-.7,.5)),u!==`dead`&&(x7.copy(b7),this.right.subVectors(b7,y7[1])),ee.position.copy(x7);let N=.25+this.cur.fold*3+p*.2,te=p*.6+N*.5,P=y6*1.96*Math.cos(N*.5);if(E=-.07-this.cur.fold*.02,D=-Math.cos(te)*P,O=-Math.sin(te)*P,u===`jump`)E=-.26,D=.02,O=-.24;else if(u===`fall`)E=-.36+Math.sin(this.t*19)*.03,D=.24,O=.02;else if(u===`roll`)E=.14,D=-.24,O=-.28;else if(u===`cheer`){let e=Math.sin(this.since*9+1.4)*.07;E=-.12+e,D=.44-Math.abs(e),O=-.08}else if(u===`dead`){let e=S8(this.since*3);E=-.42*e,D=-.3+.4*e,O=.04}else if(this.hurtT<.35)E=-.1,D=-.05,O=-.34;else if(n>=0)E=-.3,D=-.2,O=.2*Math.sin(n*5);else if(this.fidget===`lambai`)E+=(-.24+Math.sin(i*24)*.12-E)*S8(a*2.5),D+=(.42-D)*S8(a*2.5),O+=(-.1-O)*S8(a*2.5);else if(this.fidget===`regang`){let e=S8(a*2);E+=(.12-E)*e,D+=(.44-D)*e,O+=(.02-O)*e}else d===0&&this.w.idle>.6&&t.stage&&(E=-.1,D=-.34,O=.02);this.left.x=X(this.left.x,E,17,e),this.left.y=X(this.left.y,D,17,e),this.left.z=X(this.left.z,O,17,e);let ne=this.left,re=Math.sqrt(Math.max(0,.1-ne.y*ne.y))-Math.hypot(ne.x,ne.z),ie=Math.max(0,re);if(b7.set(y7[0].x+ne.x-ie*.5,y7[0].y+ne.y,y7[0].z+ne.z-ie*.87),(k=Math.max(this.twoW*(l===`switch`?.4:1),this.gripW)*(this.fidget===`lambai`?1-S8(a*2.5):1))>.01){let e=S6[l===`reload`?0:d],t=l===`reload`?Math.abs(Math.sin(this.t*8.5))*.1:0;v7.set(e[0],e[1]+t+(l===`reload`&&d===2?.1:0),e[2]).applyEuler(ee.rotation).add(x7),b7.lerp(v7,k)}lx(s.armL,s.foreL,y7[0],b7,y6,y6,S7.set(-.5,-.55,.7))}},n9=new W;function r9(e){return n9.compose(e.position,e.quaternion,_7)}var i9=new G(`#6f727a`),a9=new G(`#b9b3a8`),o9=new G(`#ffd60a`),s9=new G(`#3b3d44`),c9=new G(`#ffffff`),l9=Object.fromEntries([1,2,3,4,5,6].map(e=>[e,o5(e)]));function u9(){let e=navigator;return matchMedia(`(pointer: coarse)`).matches||(e.deviceMemory??8)<=4||(e.hardwareConcurrency||8)<=2}var d9=class{renderer;camera=new T_(62,1,.08,220);opts;paint=null;scene=new tc;low=!1;ratio=1;sim=null;theme=null;world=new ys;areas=[];waveT=[];sun=new t1;hemi=new p_;sky;skyK=0;enemies=new Map;boss=null;melts=[];gates=[];arrows=new ys;marks=[];marker;shots;ashes;blobs;motes;fx=new xx;rona=null;look=f6;onStep=null;life=null;swoosh;swooshT=9;back=0;showT=0;showD=9;aside=0;front=Math.PI;dip=0;runK=0;confT=0;rf={x:0,y:0,z:0,yaw:0,pitch:0,state:`play`,weapon:0,aiming:!1,refilling:!1,hearts:3,stage:!1};frustum=new Tf;ground=(e,t,n)=>ce(this.sim.near,e,t,.05,n);dist=4;shake=0;fov=0;frames=0;slow=0;raiseAt=0;raiseWait=8;m=new W;mats=[];env=null;time=0;constructor(e,t){this.opts=t,this.renderer=new T3({canvas:e,antialias:!0,powerPreference:`high-performance`}),this.renderer.outputColorSpace=vi,this.renderer.toneMapping=0,this.renderer.shadowMap.type=1,e.addEventListener(`webglcontextrestored`,()=>{this.paint?.rebuild(this.renderer)}),this.applyQuality()}applyQuality(){this.low=this.opts.quality===`rendah`||this.opts.quality===`auto`&&u9(),this.ratio=Math.min(devicePixelRatio||1,this.low?1.25:2),this.renderer.shadowMap.enabled=!this.low,this.fx.budget=this.low?.5:1}get isLow(){return this.low}get pixelRatio(){return this.ratio}resize(){let e=innerWidth,t=innerHeight;this.renderer.setPixelRatio(this.ratio),this.renderer.setSize(e,t,!1),this.camera.aspect=e/Math.max(1,t),this.camera.updateProjectionMatrix()}load(e,t){this.unload(),this.applyQuality(),this.sim=e,this.theme=t,this.time=0,this.skyK=0;let n=this.scene=new tc;this.world=new ys,n.add(this.world),this.paint=new C5(e.layout,e.paint,this.low?.5:1),this.paint.clear(this.renderer);let r=t.light;if(this.renderer.toneMappingExposure=r.exposure,s5.uPaintGlow.value=r.paintGlow,this.buildSky(t),this.sun=new t1(r.sun,r.sunPower),this.hemi=new p_(r.hemiSky,r.hemiGround,r.hemiPower*(this.low?1.45:1)),n.add(this.sun,this.sun.target,this.hemi),!this.low){this.sun.castShadow=!0,this.sun.shadow.mapSize.set(2048,2048);let e=this.sun.shadow.camera;e.left=e.bottom=-24,e.right=e.top=24,e.near=1,e.far=90,this.sun.shadow.bias=-6e-4,this.sun.shadow.normalBias=.05,this.env??=this.makeEnv(),n.environment=this.env,n.environmentIntensity=t.sky.stars?.2:.24}n.fog=new ec(t.sky.greyLow,t.fog[0],t.fog[1]);let i=ee(e.def.id*7+3);this.areas=e.layout.areas.map((n,r)=>{let a={uMask:{value:this.paint.targets[r].texture},uWave:{value:new H(0,0,-5)}},o=new h8;o.density=n.density;for(let n of e.layout.faces)n.area===r&&!n.box&&o.face(n,t.floor.color,t.floor.fx);for(let n of e.layout.boxes)n.area===r&&n.kind!==`tiang`&&t.box(o,n,e.layout.faces.filter(e=>e.box===n&&e.area===r),i);for(let t of e.layout.faces)t.area===r&&t.box&&t.box.area!==r&&o.face(t,`#b9ada0`,0);t.backdrop(o,e.layout,n,i);let s=d5(a,this.low),c=new xd(o.build(),s);return c.receiveShadow=c.castShadow=!this.low,this.low||(c.customDepthMaterial=u5(),this.mats.push(c.customDepthMaterial)),this.mats.push(s),this.world.add(c),a}),this.waveT=e.layout.areas.map(()=>-1),this.buildGround(t),this.buildGates(e),this.buildPools(t),this.rona=new t9(this.low,[T[1],T[2],T[4]],this.look),this.rona.onStep=(e,t)=>this.footstep(e.x,e.y,e.z,t),this.life=new a5(t.life,e,n,this.low),n.add(this.rona.root,this.fx.mesh),this.fx.clear(),this.showT=this.dip=this.runK=0,this.swooshT=9,this.dist=4,this.shake=0,this.frames=this.slow=this.raiseAt=0,this.raiseWait=8,this.resize()}makeEnv(){let e=new tc,t=(t,n,r,i,a)=>{let o=new xd(new Eh(i,a),new rd({color:new G(t).multiplyScalar(n),side:2}));o.position.set(...r),o.lookAt(0,0,0),e.add(o)};e.background=new G(`#8f959e`),t(`#ffffff`,5,[0,9,0],9,5),t(`#fff1dc`,4,[8,5,4],3,6),t(`#dfe9ff`,2.5,[-8,4,-4],5,5),t(`#55585f`,1,[0,-6,0],30,30);let n=new x0(this.renderer),r=n.fromScene(e,.03).texture;return n.dispose(),r}buildSky(e){let t=e=>({value:new G(e)}),n=new pg({side:1,depthWrite:!1,fog:!1,uniforms:{uTop:t(e.sky.top),uLow:t(e.sky.low),uGT:t(e.sky.greyTop),uGL:t(e.sky.greyLow),uK:{value:0},uStars:{value:+!!e.sky.stars},uTime:s5.uTime},vertexShader:`varying vec3 vD; void main(){ vD=position; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }`,fragmentShader:`varying vec3 vD; uniform vec3 uTop,uLow,uGT,uGL; uniform float uK,uStars,uTime;
        float h(vec2 p){ return fract(sin(dot(p,vec2(41.3,289.1)))*43758.5); }
        float n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
        void main(){ vec3 d=normalize(vD); float y=clamp(d.y*1.5,0.,1.);
          vec3 c=mix(mix(uGL,uGT,pow(y,.7)),mix(uLow,uTop,pow(y,.7)),uK);
          if(d.y>.03){ vec2 p=d.xz/(d.y+.25)*1.6+uTime*.012; float cl=smoothstep(.52,.62,n(p*1.3)*.65+n(p*3.1)*.35)*smoothstep(.03,.25,d.y); c=mix(c,mix(uGL*1.12,mix(uLow,vec3(1.),.6),uK),cl*mix(.75,.15,uStars)); }
          if(uStars>.5&&d.y>.05){ vec2 g=d.xz/(d.y+.4)*26.; vec2 id=floor(g); float s=step(.965,h(id))*smoothstep(.22,.05,length(fract(g)-.5)); c+=s*(.35+.65*uK)*(.7+.3*sin(uTime*2.+h(id+3.)*40.)); }
          gl_FragColor=vec4(c,1.);
          #include <colorspace_fragment>
        }`});this.mats.push(n),this.sky=new xd(new rg(180,24,14),n),this.sky.frustumCulled=!1,this.sky.renderOrder=-10,this.scene.add(this.sky)}buildGround(e){let t=new gg({color:e.sky.greyLow});t.color.multiplyScalar(.62),this.mats.push(t);let n=new xd(new mp(170,32).rotateX(-Math.PI/2),t);n.position.y=-.06,this.scene.add(n)}buildGates(e){let t=new gg({color:`#4a4d55`}),n=new gg({color:`#7e828b`}),r=new rd({color:`#ffffff`,toneMapped:!1});this.mats.push(t,n,r),this.gates=e.layout.gates.map((r,i)=>{let a=new ys,o=e.layout.areas[i].exit;a.add(new xd(new pp(2,3.6,.3).translate(0,1.8,0),t));for(let e=.25;e<3.5;e+=.42)a.add(new xd(new pp(2,.14,.38).translate(0,e,0),n));return a.position.set((r.x0+r.x1)/2,0,(r.z0+r.z1)/2),a.rotation.y=o.dx?Math.PI/2:0,this.scene.add(a),a}),this.arrows=new ys;let i=new tg(new mm([new V(-.62,0),new V(0,.55),new V(.62,0),new V(.62,.32),new V(0,.88),new V(-.62,.32)])).rotateX(-Math.PI/2);for(let e=0;e<3;e++)this.arrows.add(new xd(i,r));let a=new xd(new gp(.42,.8,4).rotateX(Math.PI),r);a.name=`down`,this.arrows.add(a),this.arrows.visible=!1,this.scene.add(this.arrows)}buildPools(e){let t=(e,t,n)=>{let r=new xf(e,t,n);return r.count=0,r.frustumCulled=!1,r.instanceMatrix.setUsage(wi),this.mats.push(t),this.scene.add(r),r};this.shots=t(new Th(1,1),new gg({emissive:`#ffffff`,emissiveIntensity:.06}),160),this.shots.setColorAt(0,c9),this.ashes=t(new Th(1,0),new gg({color:`#2c2e35`,emissive:`#6d707a`,emissiveIntensity:.35}),64),this.blobs=t(new mp(1,14).rotateX(-Math.PI/2),new rd({color:`#000000`,transparent:!0,opacity:.32,depthWrite:!1}),16),this.marks=[];let n=new rd({color:`#14161c`,transparent:!0,opacity:.38,depthWrite:!1}),r=new rd({color:`#14161c`,transparent:!0,opacity:.55,depthWrite:!1}),i=new rd({color:`#ffffff`,toneMapped:!1}),a=new gg({color:`#3a3c44`});this.mats.push(n,r,i,a);let o=new mp(1,28).rotateX(-Math.PI/2),s=new eg(.93,1.03,32).rotateX(-Math.PI/2);for(let e=0;e<14;e++){let e=new ys,t=new xd(o,r),c=new xd(new Th(.55,0),a);t.position.y=.01;let l=new xd(s,i);l.position.y=.02,e.add(new xd(o,n),t,l),e.visible=c.visible=!1,this.scene.add(e,c),this.marks.push({g:e,fill:t,rock:c})}this.marker=new ys;let c=new rd({color:`#ffffff`,transparent:!0,opacity:.28,side:2,depthWrite:!1});this.mats.push(c),this.marker.add(new xd(new hp(1.2,1.2,2.4,24,1,!0).translate(0,1.2,0),c),new xd(s.clone().scale(1.25,1,1.25).translate(0,.04,0),i)),this.marker.visible=!1,this.scene.add(this.marker);let l=this.low?60:150,u=new Float32Array(l*3);for(let e=0;e<l*3;e++)u[e]=Math.random();let d=new Tl;d.setAttribute(`position`,new cl(u.map((e,t)=>t%3==1?e*9:(e-.5)*30),3));let f=new tp({color:e.motes,size:.075,transparent:!0,opacity:.75,depthWrite:!1});this.mats.push(f),this.motes=new op(d,f),this.motes.frustumCulled=!1,this.scene.add(this.motes);let p=new eg(.75,1.5,22,1,Math.PI*.12,Math.PI*.76).rotateX(-Math.PI/2),m=new rd({transparent:!0,opacity:.85,side:2,depthWrite:!1});this.mats.push(m),this.swoosh=new xd(p,m),this.swoosh.visible=!1,this.swoosh.frustumCulled=!1,this.scene.add(this.swoosh)}unload(){for(let e of[...this.enemies.keys()])this.dropEnemy(e);this.dropBoss();for(let e of this.melts)d6(e.rig),e.mat.dispose();this.melts=[],this.rona?.dispose(),this.rona=null,this.life?.dispose(),this.life=null,this.paint?.dispose(),this.paint=null,this.scene.remove(this.fx.mesh);let e=new Set([this.fx.mesh]);this.scene.traverse(t=>{!e.has(t)&&!(t instanceof sf)&&(t instanceof xd||t instanceof op)&&t.geometry.dispose(),t instanceof xf&&!e.has(t)&&t.dispose()}),this.sun.shadow?.map?.dispose();for(let e of this.mats)e.dispose();this.mats=[],this.sim=null}handle(e){let t=this.opts.shake,n=this.sim;if(!n)return;let r=n.player;for(let i of e)switch(this.rona?.on(i,i.t===`hurt`?{x:r.x-r.kx,z:r.z-r.kz}:void 0),i.t){case`shoot`:this.fx.burst(i.x,i.y,i.z,l9[i.pig],i.weapon===1?1:3,2.5,.045);break;case`jump`:this.fx.ring(i.x,i.y,i.z,this.floorColor(i.x,i.y,i.z),7,1.8,.04);break;case`touchdown`:this.fx.ring(i.x,i.y,i.z,this.floorColor(i.x,i.y,i.z),Math.min(20,7+i.v),1.8+i.v*.26,.032+i.v*.003),this.dip=Math.min(.22,i.v*.022),this.life?.scare(i.x,i.z,5);break;case`roll`:this.fx.ring(i.x,i.y,i.z,this.floorColor(i.x,i.y,i.z),10,2.4,.045);break;case`evade`:this.fx.burst(i.x,i.y,i.z,c9,8,3,.05);break;case`parry`:this.fx.puff(i.x,i.y,i.z,i9,5,.12,.2),this.fx.burst(i.x,i.y,i.z,l9[n.mixer.color],10,5,.07),this.shake=Math.max(this.shake,.08*t);break;case`swipe`:this.swooshT=0,this.swoosh.material.color.copy(l9[n.mixer.color]);break;case`impact`:i.r>2&&this.life?.scare(i.x,i.z,6),this.fx.burst(i.x+i.nx*.1,i.y+i.ny*.1,i.z+i.nz*.1,l9[i.pig],i.r>2?34:i.r>.9?6:1,i.r>2?7:3.4,i.r>2?.13:.075,.6,i.nx,i.nz);break;case`match`:this.fx.burst(i.x,i.y,i.z,l9[i.pig],9,4,.09);break;case`wrong`:this.fx.puff(i.x,i.y,i.z,s9,12,.2,.6),this.shake=Math.max(this.shake,.12*t);break;case`blocked`:this.fx.puff(i.x,i.y,i.z,i9,3,.1,.2);break;case`melt`:this.fx.burst(i.x,i.y+.8,i.z,l9[i.pig],40,7.5,.14,.8),this.shake=Math.max(this.shake,.1*t);break;case`spawn`:this.fx.puff(i.x,i.y,i.z,i9,14,.28,.7);break;case`spit`:case`leap`:this.fx.puff(i.x,i.y,i.z,i9,5,.16,.3);break;case`land`:this.fx.puff(i.x,i.y,i.z,i9,10,.24,i.r??1),(i.r??0)>2&&(this.shake=Math.max(this.shake,.4*t));break;case`boom`:this.fx.puff(i.x,i.y,i.z,i9,5,.2,.4);break;case`shift`:this.fx.puff(i.x,i.y+.6,i.z,c9,6,.14,.5);break;case`hurt`:this.shake=Math.max(this.shake,.35*t);break;case`areaDone`:this.waveT[i.area]=0;{let e=this.sim.player;this.areas[i.area].uWave.value.set(e.x,e.z,0)}this.shake=Math.max(this.shake,.2*t);break;case`bossPhase`:this.fx.burst(i.x,i.y,i.z,l9[i.pig],80,10,.2,.7),this.shake=Math.max(this.shake,.4*t);break;case`bossDown`:this.fx.burst(i.x,i.y,i.z,l9[i.pig],140,13,.24,.8),this.shake=Math.max(this.shake,.5*t)}}floorColor(e,t,n){let r=this.sim.paint.pigAt(this.sim.area,e,t,n);return r?l9[r]:a9}footstep(e,t,n,r){let i=this.sim,a=i.paint.pigAt(i.area,e,t,n);a?this.fx.burst(e,t+.03,n,l9[a],r>6.5?6:r>2.6?3:1,1.1+r*.16,.035,.9):r>2.6&&this.fx.puff(e,t-.1,n,a9,r>6.5?4:1,.022+r*.003,.1),this.onStep?.(r,!!a)}dress(e){this.look=e,this.rona?.dress(e)}get hero(){return this.rona}frame(e,t){let n=this.sim,r=this.rona;if(!n||!r)return;this.time+=e,s5.uTime.value=this.time,s5.uPattern.value=+!!this.opts.pattern,this.paint.flush(this.renderer);let i=n.player,a=this.camera,o=this.back=t.prev?1-(t.mix??1):0,s=i.x+(o?(t.prev.x-i.x)*o:0),c=i.y+i.lift+(o?(t.prev.y-i.y-i.lift)*o:0),l=i.z+(o?(t.prev.z-i.z)*o:0),u=this.rf;u.p=i,u.x=s,u.y=c,u.z=l,u.yaw=i.yaw,u.pitch=t.pitch,u.state=n.state,u.weapon=n.weapon,u.aiming=!!t.aiming,u.refilling=n.refilling,u.tanks=n.tanks,u.hearts=n.hearts,u.ground=this.ground,u.stage=!!t.orbit,r.root.position.set(s,c,l),r.root.rotation.y=i.yaw,r.u.uTint.value.lerp(l9[n.mixer.color],1-Math.exp(-16*e)),r.update(e,u),s5.uFoot.value.set(s,c,l);let d=innerWidth<innerHeight?78:62;if(this.showT===0&&this.aside&&(this.aside=0,a.clearViewOffset()),t.orbit){let e=t.orbit;a.position.set(e.x,e.y,e.z),a.lookAt(e.tx,e.ty,e.tz),r.root.visible=!0,this.showT=0,d=innerWidth<innerHeight?60:46,(e.sx||e.sy)&&(this.aside=1,a.setViewOffset(innerWidth,innerHeight,(e.sx??0)*innerWidth,(e.sy??0)*innerHeight,innerWidth,innerHeight))}else{let t=n.cam,o=s-i.x,u=c-i.y-i.lift,f=l-i.z;this.dist=t.dist<this.dist?t.dist:X(this.dist,t.dist,6,e),this.dip=X(this.dip,0,9,e),a.position.set(t.px+o-t.fx*this.dist,t.py+u-t.fy*this.dist-this.dip,t.pz+f-t.fz*this.dist),this.shake>.001&&(a.position.x+=(Math.random()-.5)*this.shake,a.position.y+=(Math.random()-.5)*this.shake),this.shake*=Math.exp(-7*e),a.lookAt(a.position.x+t.fx,a.position.y+t.fy,a.position.z+t.fz),this.runK=X(this.runK,+!!i.run,6,e),d+=this.runK*6*!!this.opts.shake,this.showT=n.state===`play`?0:this.showT+e,this.showT>0&&this.portrait(n,s,c,l,e);let p=this.dist<1.1&&this.showT<.4,m=n.state===`play`&&i.inv>0&&i.roll<=0;r.root.visible=!p&&!(m&&this.opts.flash&&Math.floor(i.inv*12)%2==1),r.u.uPulse.value=m&&!this.opts.flash?.16:0}Math.abs(this.fov-d)>.02&&(this.fov=d,a.fov=d,a.updateProjectionMatrix()),a.updateMatrixWorld(),this.frustum.setFromProjectionMatrix(this.m.multiplyMatrices(a.projectionMatrix,a.matrixWorldInverse)),this.swooshT+=e;let f=this.swooshT/(ut*.75);if(this.swoosh.visible=f>.12&&f<1&&r.root.visible,this.swoosh.visible){let e=S8(f*1.4);this.swoosh.position.set(s,c+.74,l),this.swoosh.rotation.set(.12,i.yaw+1.3-e*1.5,.14,`YXZ`),this.swoosh.scale.set(.8+e*.25,1,.8+e*.25),this.swoosh.material.opacity=.85*(1-S8((f-.45)/.55))}this.life.update(e,n,this.fx,this.time),this.syncEnemies(n,e),this.syncBoss(n,e),this.syncShots(n),this.syncMarks(n),this.syncMelts(e),this.fx.update(e);let p=0;this.waveT.forEach((t,n)=>{if(t<0)return;this.waveT[n]=t+e;let r=Math.min(1,(t+e)/2.6);this.areas[n].uWave.value.z=r*r*130,p+=r});let m=p/this.waveT.length;this.skyK+=(m-this.skyK)*(1-Math.exp(-2*e));let h=this.theme,g=this.skyK;this.sky.material.uniforms.uK.value=g,this.sky.position.copy(a.position),this.scene.fog.color.set(h.sky.greyLow).lerp(f9.set(h.sky.low),g),this.sun.color.set(`#ffffff`).lerp(f9.set(h.light.sun),g);let _=.1875,v=Math.round(s/_)*_,y=Math.round(l/_)*_;this.sun.position.set(v+h.light.dir[0]*34,h.light.dir[1]*34,y+h.light.dir[2]*34),this.sun.target.position.set(v,0,y),this.gates.forEach((t,r)=>{let i=n.layout.gates[r].solid?0:-3.75;t.position.y+=(i-t.position.y)*(1-Math.exp(-5*e)),t.visible=t.position.y>-3.6});let b=n.info().exit,x=!!b&&n.areaDone[n.area]&&!n.boss;this.arrows.visible=x,x&&b&&(this.arrows.rotation.y=Math.atan2(-b.dx,-b.dz),this.arrows.position.set(b.x,.06,b.z),this.arrows.children.forEach((e,t)=>{e.name===`down`?(e.position.set(0,3+Math.sin(this.time*4)*.2,0),e.rotation.y=this.time*2):e.position.set(0,0,3.4-(this.time*1.6+t*1.3)%3.9)}));let S=n.tutorial?.marker;if(this.marker.visible=!!S,S){this.marker.position.set(S.x,0,S.z);let e=1+Math.sin(this.time*4)*.06;this.marker.scale.set(e,1,e)}let C=this.motes.geometry.getAttribute(`position`),w=C.array;for(let t=0;t<w.length;t+=3)w[t]+=Math.sin(this.time*.7+t)*e*.25,w[t+1]-=e*(.25+t%7*.05),w[t+1]<-1&&(w[t+1]=8);C.needsUpdate=!0,this.motes.position.set(a.position.x,0,a.position.z),this.renderer.render(this.scene,a)}openSide(e,t,n,r,i){let a=Math.PI*.94,o=-9;for(let s=0;s<13;s++){let c=Math.PI*.94+(s%2?1:-1)*Math.ceil(s/2)*.2,l=e.player.yaw+c,u=i;for(let a of[-.12,0,.12])for(let o of[.5,1,1.6]){let s=F(e.near,t,n+o,r,Math.sin(l+a),0,Math.cos(l+a),i+.3);s&&(u=Math.min(u,s.t-.3))}let d=u*2-Math.abs(c-Math.PI)*.5;d>o&&(o=d,a=c)}return a}portrait(e,t,n,r,i){let a=this.camera,o=e.cam,s=e.state===`won`,c=this.showT,l=S8((c-(s?.1:.25))/(s?1.3:.9));if(s&&(this.confT-=i)<=0&&c<5){this.confT=.03;let i=Math.random()*6.283,a=.6+Math.random()*1.6,o=e.def.colors[Math.floor(Math.random()*e.def.colors.length)];this.fx.confetti(t+Math.cos(i)*a,n+1.2,r+Math.sin(i)*a,Math.random()<.15?o9:l9[o])}let u=s?.95:.35,d=s?3.5:3.6,f=s?.4:2.05+c*.12,p=(e,t)=>e+(t-e)*l;v9.set(p(a.position.x+o.fx*this.dist,t),p(a.position.y+o.fy*this.dist,n+u),p(a.position.z+o.fz*this.dist,r)),s&&c<=i*1.5&&(this.front=this.openSide(e,t,n,r,d));let m=e.player.yaw+(s?this.front*l:.5*l+c*.05),h=p(-o.fy*this.dist,f),g=Math.sin(Math.PI*l)*.9,_=p(Math.hypot(o.fx,o.fz)*this.dist,d)+(s?g:0),v=Math.hypot(_,h)||1,y=Math.sin(m)*_/v,b=h/v,x=Math.cos(m)*_/v,S=F(e.near,v9.x,v9.y,v9.z,y,b,x,v+.3),C=S?Math.min(v,Math.max(.6,S.t-.25)):v;this.showD=c<=i*1.5?C:Math.min(C,X(this.showD,C,3.5,i)),a.position.set(v9.x+y*this.showD,v9.y+b*this.showD,v9.z+x*this.showD),a.lookAt(v9);let w=innerWidth,T=w-Math.min(s?520:560,w*.54)-w*.05;this.aside=w>innerHeight*1.2?(w-T)/2*S8((c-(s?1.6:.5))/.9):0,this.aside&&a.setViewOffset(w,innerHeight,this.aside,0,w,innerHeight)}adapt(e){if(this.opts.quality!==`auto`||(this.slow+=e,this.frames++,this.frames<45))return;let t=this.slow/this.frames;this.frames=0,this.slow=0;let n=Math.min(devicePixelRatio||1,this.low?1.25:2),r=this.ratio;if(!(this.time<2)){if(t>26&&r>.6)r=Math.max(.6,r*.82),this.time-this.raiseAt<6&&(this.raiseWait=Math.min(120,this.raiseWait*2)),this.raiseAt=this.time;else if(t>30&&this.renderer.shadowMap.enabled){this.renderer.shadowMap.enabled=!1,this.sun.castShadow=!1;for(let e of this.mats)e.needsUpdate=!0}else t<17.6&&r<n&&this.time-this.raiseAt>this.raiseWait&&(r=Math.min(n,r*1.15),this.raiseAt=this.time);r!==this.ratio&&(this.ratio=r,this.resize())}}project(e,t,n){p9.set(e,t,n).applyMatrix4(this.camera.matrixWorldInverse);let r=p9.z>0;return p9.applyMatrix4(this.camera.projectionMatrix),{x:(p9.x*.5+.5)*innerWidth,y:(-p9.y*.5+.5)*innerHeight,behind:r}}newCreature(e,t){let n=h5(0,t),r=g5(n,this.low),i=_5(e,r),a=new r7,o=new ys;return o.add(i.root,a.sprite),this.scene.add(o),{rig:i,anim:new hx(e,i),u:n,mat:r,plate:a,anchor:o,land:null,owed:0,top:t}}syncEnemies(e,t){let n=0;this.low&&this.blobs.setMatrixAt(n++,this.m.compose(p9.set(e.player.x,this.ground(e.player.x,e.player.z,e.player.y)+.03,e.player.z),g9,m9.set(.5,1,.5)));for(let r of e.enemies){let e=this.enemies.get(r.id);e||(e=this.newCreature(r.kind,r.kind===`papan`?2.15:r.kind===`pelompat`?2.3:1.7),this.enemies.set(r.id,e));let{u:i,top:a}=e,o=r.x+(r.px-r.x)*this.back,s=r.y+(r.py-r.y)*this.back,c=r.z+(r.pz-r.z)*this.back;if(e.anchor.position.set(o,s,c),e.owed+=t,y9.center.set(r.x,r.y+1,r.z),(e.owed>.05||this.frustum.intersectsSphere(y9))&&(e.anim.update(e.owed,r,this.ground,o,s,c),e.owed=0),i.uBottom.value=s,i.uTop.value=s+a,i.uFill.value=X(i.uFill.value,Math.min(1,r.fill),14,t),i.uPig.value.lerp(l9[r.pig],1-Math.exp(-14*t)),i.uRage.value=X(i.uRage.value,+(r.rage>0),12,t),i.uFlash.value=this.opts.flash&&r.flash>0?.6:0,e.plate.sprite.position.set(0,a+.62,0),e.plate.sprite.visible=r.born<=0,e.plate.set(r.pig,r.rage,this.camera.position,this.opts.bigPlates,r.next,+(r.kind===`bunglon`&&r.shiftT<1.2),this.time),r.rage>0&&Math.random()<t*14&&this.fx.puff(r.x,r.y+a*.8,r.z,s9,1,.14,.4),r.kind===`tameng`&&r.state===`act`&&Math.random()<t*30&&this.fx.puff(r.x,r.y,r.z,a9,1,.12,.5),this.low&&n<16&&this.blobs.setMatrixAt(n++,this.m.compose(p9.set(r.x,(r.jump?0:r.y)+.03,r.z),g9,m9.set(r.r*1.2,1,r.r*1.2))),r.jump){e.land||(e.land=new xd(b9,x9),this.scene.add(e.land)),e.land.visible=!0,e.land.position.set(r.jump.x1,r.jump.y1+.05,r.jump.z1);let t=1.45-.5*(r.jump.t/r.jump.T);e.land.scale.set(t,1,t)}else e.land&&(e.land.visible=!1)}if(this.blobs.count=this.low?n:0,this.blobs.instanceMatrix.needsUpdate=!0,this.enemies.size>e.enemies.length||!e.enemies.length)for(let[t,n]of this.enemies)e.enemies.some(e=>e.id===t)||(n.u.uFill.value>.05||e.areaDone[e.area]?(n.anchor.remove(n.plate.sprite),n.plate.dispose(),n.land&&this.scene.remove(n.land),n.u.uFill.value=1.1,n.u.uRage.value=0,n.u.uFlash.value=0,this.melts.push({rig:n.rig,obj:n.anchor,u:n.u,mat:n.mat,t:0}),this.enemies.delete(t)):this.dropEnemy(t))}dropEnemy(e){let t=this.enemies.get(e);t&&(this.scene.remove(t.anchor),t.land&&this.scene.remove(t.land),t.plate.dispose(),t.mat.dispose(),d6(t.rig),this.enemies.delete(e))}syncMelts(e){for(let t=this.melts.length-1;t>=0;t--){let n=this.melts[t];n.t+=e;let r=Math.min(1,n.t/.62),i=T8(r/.32)*.2,a=S8((r-.22)/.78);n.obj.scale.set((1-i*.5)*(1+a*1.35),Math.max(.02,(1+i)*(1-a)),(1-i*.5)*(1+a*1.35)),n.obj.rotation.y=a*.5,n.u.uTop.value=99,r<1||(this.scene.remove(n.obj),n.mat.dispose(),d6(n.rig),this.melts.splice(t,1))}}syncBoss(e,t){let n=e.boss;if(!n){this.dropBoss();return}if(!this.boss){let e=h5(0,4),t=g5(e,this.low),r=y5(n.kind,t),i=new r7(!0);this.scene.add(r.root,i.sprite),this.boss={rig:r,anim:new _x(n.kind,r),u:e,mat:t,plate:i,parts:[],kind:n.kind}}let r=this.boss,i=r.rig.root,a=this.time;r.parts.length!==n.parts.length&&(this.dropParts(r),r.parts=n.parts.map(()=>{let e=h5(0,1),t=g5(e,this.low),r=x5(n.kind,t),i=new r7(!0);return this.scene.add(r.root,i.sprite),{rig:r,u:e,mat:t,plate:i,flinch:0,last:0}}));let o=this.back;r.anim.update(t,n,this.ground,n.x+(n.px-n.x)*o,n.y+(n.py-n.y)*o,n.z+(n.pz-n.z)*o),r.u.uBottom.value=i.position.y,r.u.uTop.value=i.position.y+(n.kind===`lampion`?4.6:4)*(n.state===`melt`?i.scale.y:1),r.u.uFill.value=X(r.u.uFill.value,Math.min(1,n.fill),10,t),r.u.uPig.value.copy(l9[n.core]),r.u.uRage.value=X(r.u.uRage.value,+(n.rage>0),12,t),r.u.uFlash.value=this.opts.flash&&n.flash>0?.4:0;let s=(e,t,n,r,i)=>{let a=this.camera.position.x-e,o=this.camera.position.z-n,s=Math.hypot(a,o)||1;i.position.set(e+a/s*r,t,n+o/s*r)};s(n.x,i.position.y+(n.kind===`mandor`?1.5:1.75),n.z,1.9,r.plate.sprite),r.plate.sprite.visible=n.state!==`intro`&&n.state!==`melt`&&!n.locked,r.plate.set(n.core,n.rage,this.camera.position,!0,n.next,n.next===n.core?0:1,a),n.state===`act`&&n.attack===`charge`&&Math.random()<t*40&&this.fx.puff(n.x,0,n.z,a9,1,.24,1.2),n.parts.forEach((e,o)=>{let c=r.parts[o],l=c.rig.root;l.visible=c.plate.sprite.visible=e.alive&&n.state!==`intro`,e.fill>c.last+.001&&(c.flinch=.35),c.last=e.fill,c.flinch=X(c.flinch,0,7,t),l.position.set(e.x,e.y+(n.kind===`lampion`?0:i.position.y-n.y),e.z),n.kind!==`lampion`&&(l.rotation.y=n.yaw),vx(c.rig,n.kind,a,o,Math.sin(c.flinch*40)*c.flinch),c.u.uBottom.value=e.y-.8,c.u.uTop.value=e.y+.8,c.u.uFill.value=e.fill,c.u.uPig.value.copy(l9[e.pig]),c.u.uRage.value=+(n.rage>0),s(e.x,e.y-.05,e.z,.8,c.plate.sprite),c.plate.set(e.pig,n.rage,this.camera.position,!1)})}dropParts(e){for(let t of e.parts)this.scene.remove(t.rig.root,t.plate.sprite),t.plate.dispose(),t.mat.dispose(),d6(t.rig);e.parts=[]}dropBoss(){let e=this.boss;e&&(this.scene.remove(e.rig.root,e.plate.sprite),e.mat.dispose(),e.plate.dispose(),d6(e.rig),this.dropParts(e),this.boss=null)}syncShots(e){let t=this.back/60,n=0;for(let r of e.shots){if(n>=160)break;let e=Math.hypot(r.vx,r.vy,r.vz)||1,i=r.kind===0?.1:r.kind===1?.085:.28;_9.setFromUnitVectors(h9,p9.set(r.vx/e,r.vy/e,r.vz/e)),this.shots.setMatrixAt(n,this.m.compose(p9.set(r.x-r.vx*t,r.y-r.vy*t,r.z-r.vz*t),_9,m9.set(i,i,r.kind===0?i*3.4:i))),this.shots.setColorAt(n++,l9[r.pig])}this.shots.count=n,Sx(this.shots.instanceMatrix,n*16),Sx(this.shots.instanceColor,n*3),n=0;for(let r of e.ash){if(n>=64)break;_9.setFromAxisAngle(h9,this.time*5+n),this.ashes.setMatrixAt(n++,this.m.compose(p9.set(r.x-r.vx*t,r.y-r.vy*t,r.z-r.vz*t),_9,m9.setScalar(r.r*1.15)))}this.ashes.count=n,Sx(this.ashes.instanceMatrix,n*16)}syncMarks(e){this.marks.forEach((t,n)=>{let r=e.marks[n];if(t.g.visible=!!r,t.rock.visible=!!r&&r.fall,!r)return;let i=Math.min(1,r.t/r.delay);t.g.position.set(r.x,r.y+.05,r.z),t.g.scale.set(r.r,1,r.r),t.fill.scale.set(i,1,i),r.fall&&(t.rock.position.set(r.x,(1-i)*14+.3,r.z),t.rock.rotation.set(this.time*5,this.time*3,0))})}},f9=new G,p9=new H,m9=new H,h9=new H(0,0,1),g9=new xa,_9=new xa,v9=new H,y9=new hl(new H,1.8),b9=new eg(.82,1,24).rotateX(-Math.PI/2),x9=new rd({color:`#ffffff`,toneMapped:!1}),S9={1:()=>d(()=>import(`./taman-BpUBAINp.js`),__vite__mapDeps([0,1]),import.meta.url),2:()=>d(()=>import(`./pasar-rLT2dPU2.js`),__vite__mapDeps([2,1]),import.meta.url),3:()=>d(()=>import(`./pabrik-DQj2BhvV.js`),__vite__mapDeps([3,1]),import.meta.url)},C9=[`Simbol di atas musuh adalah resepnya: tekan tombol dengan bentuk yang sama.`,`Lingkaran gelap di lantai berarti ada yang akan jatuh di situ. Keluar dari lingkarannya.`,`Musuh yang gelap sedang kebal. Tunggu cincinnya habis, lalu tembak warna yang cocok.`,`Cat di area ini tidak hilang, jadi percobaan berikutnya lebih ringan.`],w9=1/60,T9=function(){let e={...ob},t=xb(`tw.setelan`);if(typeof t==`object`&&t)for(let n of Object.keys(ob)){let r=t[n];typeof r==typeof ob[n]&&(e[n]=r)}return[`auto`,`rendah`,`tinggi`].includes(e.quality)||(e.quality=`auto`),e}(),E9=Cb(),eS=`judul`,$=null,tS=0,nS=0,rS={x:0,y:0,z:0},iS=0,aS=null,oS=-1,sS=0,cS=!1,lS=!1,uS=document.querySelector(`#layar`),dS=document.querySelector(`#main`),fS=document.querySelector(`#muat`),pS=new i,mS=function(){try{return new d9(uS,hS())}catch(e){throw fS.textContent=`Browser ini tidak mendukung WebGL 2. Coba Chrome, Edge, Firefox, atau Safari versi terbaru.`,e}}();function hS(){return{quality:T9.quality,pattern:T9.pattern||T9.mono,bigPlates:T9.pattern||T9.mono,shake:+!!T9.shake,flash:T9.flash}}var gS=new ab(uS,()=>T9,{press:e=>$?.press(e),release:e=>$?.release(e),releaseAll:()=>$?.releaseAll(),weapon:e=>$?.cycleWeapon(e),pause:()=>CS(),mode:()=>yS()}),_S=new a8(dS,gS,{press:e=>{eS===`main`&&$?.press(e)},release:e=>$?.release(e),weapon:()=>$?.cycleWeapon(1),pause:()=>CS()});mS.onStep=(e,t)=>{eS===`main`&&pS.footstep(e,t)};var vS=new f8(dS,{play:e=>void xS(e),resume:wS,restart:()=>void xS(tS),toTitle:()=>void TS(),retryArea:()=>{$&&($.retry(),gS.yaw=$.player.yaw,gS.pitch=-.12,wS())},settings:()=>T9,progress:()=>E9,setSettings:e=>{T9=e,Tb(e),yS()},setProgress:e=>{E9=e,wb(e)},sound:e=>{pS.unlock(),pS.ui(e)},closeUp:e=>{aS&&(aS.mode=e?`lemari`:`judul`,aS.spin=0),e&&mS.hero?.play(`lambai`)},spin:e=>{aS&&(aS.spin+=e)},wear:e=>{E9.look=e.id,wb(E9),mS.dress(e.look),mS.hero?.play(Math.random()<.5?`cek`:`lambai`),pS.ui(`ok`)}});dS.insertAdjacentHTML(`beforeend`,`<div id="putar"><div>${r8.phone}Putar HP ke posisi mendatar untuk bermain.</div></div>`);function yS(){mS.opts=hS(),pS.volMusic=T9.music,pS.volSfx=T9.sfx,pS.volumes(),document.body.classList.toggle(`mono`,T9.mono),_S.layout(T9,gS.touch),$&&Object.assign($.opts,{assist:T9.assist,autofire:T9.autofire&&gS.touch,slowmix:T9.slowmix,touch:gS.touch})}async function bS(e){let t=f(Math.max(1,e)),[n,r]=await Promise.all([h(e),S9[t]()]),i=new _t(n,{seed:Date.now()%9973,weapons:e===0?1:Math.max(gb(E9),e>8?3:e>4?2:1)});return mS.opts=hS(),mS.look=nb(E9.look).look,mS.load(i,r.theme),e%4==3&&t<3&&(S9[t+1]().catch(()=>void 0),h(t*4+1).catch(()=>void 0)),i}async function xS(e){if(!cS){cS=!0,pS.unlock(),nC(),gS.lock(),fS.classList.remove(`keluar`),await new Promise(e=>setTimeout(e,30));try{$=await bS(e)}catch(e){if(cS=!1,navigator.onLine===!1||/import|fetch|load/i.test(String(e))){fS.classList.add(`keluar`),TS(),SS(`Dunia ini belum terunduh dan koneksi sedang putus. Coba lagi saat tersambung.`);return}throw e}tS=e,eS=`main`,oS=-1,nS=0,aS=null,rS.x=$.player.x,rS.y=$.player.y,rS.z=$.player.z,gS.yaw=$.player.yaw,gS.pitch=-.12,gS.clear(),gS.active=!0,vS.close(),yS(),_S.start($),pS.startSong(f(Math.max(1,e))),pS.setLevel(0,!1),document.body.classList.add(`main`),y(`level_mulai`,{level:e,hp:gS.touch}),fS.classList.add(`keluar`),uS.focus({preventScroll:!0}),cS=!1}}function SS(e){let t=vS.el.querySelector(`.judul p`);t&&(t.textContent=e)}function CS(){eS===`main`&&$&&$.state===`play`&&(eS=`jeda`,gS.active=!1,gS.clear(),gS.unlock(),pS.setLevel(0,!1),vS.pause(tS===0?`Tutorial`:`Level ${tS}: ${$.def.name}`))}function wS(){$&&(eS=`main`,vS.close(),gS.clear(),gS.active=!0,gS.lock(),pS.unlock(),uS.focus({preventScroll:!0}))}async function TS(){$?.tutorial&&eS!==`selesai`&&y(`tutorial_tahap`,{berhenti:nt[$.tutorial.index]?.id??`awal`}),eS=`judul`,gS.active=!1,gS.unlock(),_S.hide(),document.body.classList.remove(`main`),vS.title(),await ES()}async function ES(){let e=f(hb(E9));try{$=await bS(e===1?2:e===2?7:10)}catch{return}aS=new yt($),nS=0,pS.startSong(e),pS.setLevel(.3,!1)}function eC(){if(!$)return;eS=`selesai`,gS.active=!1,gS.unlock(),_S.hide(),document.body.classList.remove(`main`);let e=String(tS),t=Math.round($.time*10)/10,{wrong:n,deaths:r}=$.stats,i={weapons:gb(E9),drops:fb(E9),best:E9.best[e]??null,has:tS?db(E9,tS):0};E9.tutorial=!0,tS===0?y(`tutorial_tamat`,{detik:Math.round($.time)}):(E9.best[e]=i.best===null?t:Math.min(i.best,t),E9.drops[e]=i.has|lb(r,n),y(`level_tamat`,{level:tS,detik:t,salah:n,ulang:r}));let a=gb(E9),o=fb(E9),s=wb(E9);vS.win({level:tS,time:t,wrong:n,deaths:r,best:i.best,weapon:a>i.weapons?a-1:null,storageOk:s,had:i.has,has:tS?db(E9,tS):0,outfit:tb.find(e=>e.need>i.drops&&e.need<=o)??null})}function tC(){if(!$||!$.events.length)return;let e=$.events;$.events=[],mS.handle(e),pS.handle(e),_S.handle(e,T9.flash);for(let t of e)switch(t.t){case`wrong`:y(`warna_salah`,{level:tS,dipakai:t.pig,diminta:t.want});break;case`tutor`:t.step>0&&y(`tutorial_tahap`,{selesai:nt[t.step-1].id,detik:Math.round($.time)});break;case`lose`:y(`level_kalah`,{level:tS,area:$.area+1}),oS=1.5,sS=0,_S.curtainCall(),gS.clear();break;case`win`:oS=2.7,sS=0,_S.curtainCall(),gS.clear();break;case`hurt`:T9.shake&&gS.touch&&navigator.vibrate?.(60)}}function nC(){if(!gS.touch)return;let e=document.documentElement,t=screen.orientation;try{e.requestFullscreen?.({navigationUI:`hide`}).then(()=>t.lock?.(`landscape`)).catch(()=>void 0)}catch{}}function rC(e){if(requestAnimationFrame(rC),lS||cS){iS=e;return}let t=Math.min(250,e-iS),n=Math.min(.1,t/1e3);if(iS=e,$){if(eS===`judul`){if(!aS)return;for(nS=Math.min(nS+n,.1);nS>=w9;)rS.x=$.player.x,rS.y=$.player.y,rS.z=$.player.z,aS.step(w9),nS-=w9;let e=$.events;$.events=[],mS.handle(e),mS.frame(n,aS.view(innerWidth,innerHeight))}else{if(eS===`main`){nS+=n;let e=0;for(;nS>=w9&&e++<6;){let e=gS.read(w9);if(gS.touch&&T9.assist&&$.aim.target&&performance.now()-gS.looked<700){let e=Math.min(1,3.2*w9);gS.yaw+=$.aim.dYaw*e,gS.pitch+=$.aim.dPitch*e}rS.x=$.player.x,rS.y=$.player.y+$.player.lift,rS.z=$.player.z,$.step(w9,e),nS-=w9}e>6&&(nS=0),tC(),pS.setLevel($.areaDone[$.area]?1:Math.min(1,$.coverage()/.8),!!$.boss),sS+=n,oS>0&&(oS-=n)<=0&&($.state===`won`?eC():$&&(eS=`selesai`,gS.active=!1,gS.unlock(),vS.lose($.area+1,C9[($.stats.deaths-1)%C9.length]))),mS.adapt(t)}mS.frame(eS===`jeda`?0:n,{pitch:gS.pitch,mix:nS/w9,prev:rS,aiming:gS.firing}),eS===`main`&&_S.update($,mS,n)}}}function iC(e){lS||(lS=!0,gS.active=!1,gS.unlock(),y(`error`,{pesan:String(e?.message??e).slice(0,200),level:tS}),fS.classList.add(`keluar`),vS.crash())}addEventListener(`error`,e=>{e.error&&iC(e.error)}),addEventListener(`unhandledrejection`,e=>{console.error(e.reason),iC(e.reason)}),addEventListener(`resize`,()=>mS.resize()),document.addEventListener(`visibilitychange`,()=>{document.hidden?(CS(),pS.suspend(!0)):pS.suspend(!1)});for(let e of[`pointerup`,`keydown`])addEventListener(e,()=>{pS.unlock(),oS>0&&sS>.9&&(oS=.01)},{passive:!0});addEventListener(`pagehide`,()=>{eS===`main`&&$?.tutorial&&y(`tutorial_tahap`,{berhenti:nt[$.tutorial.index]?.id??`awal`})}),window.__TW={get sim(){return $},get mode(){return eS},get progress(){return E9},get settings(){return T9},stage:mS,input:gS,audio:pS,play:xS,WORLDS:p,isDone:pb},y(`sesi`,{hp:gS.touch}),yS(),mS.resize(),TS().then(()=>fS.classList.add(`keluar`)),requestAnimationFrame(rC);export{P as a,G as i,b8 as n,y8 as r,m8 as t};