import{$a as e,$d as t,$u as n,Bd as r,Cf as i,Ef as a,Eo as o,Fd as s,Gs as c,Gu as l,Hd as u,Hf as d,Hu as f,Kc as p,Ko as m,Mo as h,Of as g,Qd as _,Ru as v,Uf as y,Us as b,Vs as x,Wd as S,Ws as C,Wu as w,Xd as T,Xo as E,Yd as D,Zd as O,Zf as k,_f as A,as as ee,bc as j,cs as M,ed as N,ep as P,es as te,ga as ne,ha as re,if as ie,kd as ae,kf as oe,lc as F,lp as se,of as I,op as L,rf as ce,sp as R,ts as le,up as ue,wf as de,zf as fe,zu as pe}from"./index-Dth1_32w.js";import{t as me}from"./ticket-x-7YDydSNC.js";import{A as z,B,C as he,D as ge,J as _e,K as ve,L as ye,M as V,N as be,O as xe,P as Se,Q as Ce,R as we,S as H,U as Te,X as Ee,Y as De,Z as Oe,_ as ke,a as Ae,at as U,b as je,c as Me,ct as Ne,d as Pe,f as Fe,g as Ie,h as Le,i as Re,j as ze,m as W,nt as Be,o as Ve,ot as G,p as He,r as Ue,s as We,st as K,t as Ge,v as Ke,w as qe,x as Je}from"./three.module-fajIvb2s.js";import{t as Ye}from"./ticket-BPNMBKrK.js";var Xe=3e3,Ze=20*Math.tan(45*Math.PI/360);function Qe(e,t={}){let n=e.clientWidth,r=e.clientHeight,{brightness:i=1,strength:a=1}=t.lighting??{},o=new Ee,s=new we(45,n/r,.1,100);s.position.set(0,0,10);let c=new Ge({antialias:!0,alpha:!0});c.setSize(n,r),c.setPixelRatio(Math.min(window.devicePixelRatio,2)),c.outputColorSpace=De,c.toneMapping=1,c.toneMappingExposure=i,e.appendChild(c.domElement),c.capabilities.getMaxAnisotropy(),o.add(new Ue(0xffffff,.6));let l=new He(0xffffff,1.2*a);l.position.set(5,5,5),o.add(l);let u=new He(8952319,.5*a);u.position.set(-5,-3,-5),o.add(u);let d=0,f=0,p=!1,m=!1,h=0,g=0,_=new Set,v=!1,y=!1,b=e=>{if(d=0,g>0||y)return;let n=m&&(p||e-f>=16.666666666666668);n&&(f=e,t.onFrame?.()),(p||n)&&(p=!1,t.beforeRender?.(c),c.render(o,s)),m&&x()};function x(){d||=requestAnimationFrame(b)}let S=()=>{p=!0,x()},C=e=>{h=Math.max(0,h+(e?1:-1)),m=h>0,m&&x()},w=()=>{let e=new Set;return o.traverse(t=>{let n=t.material;for(let t of Array.isArray(n)?n:n?[n]:[]){for(let n of Object.values(t))n instanceof Be&&e.add(n);for(let n of Object.values(t.uniforms??{}))n?.value instanceof Be&&e.add(n.value)}}),e},T=()=>new Promise(e=>{let t=c.getContext(),n=t.fenceSync(t.SYNC_GPU_COMMANDS_COMPLETE,0);if(!n)return e();t.flush();let r=()=>{!v&&t.clientWaitSync(n,0,0)===t.TIMEOUT_EXPIRED?requestAnimationFrame(r):(t.deleteSync(n),e())};requestAnimationFrame(r)}),E=(e=Promise.resolve())=>{g++;let t=Promise.all([c.compileAsync(o,s).catch(()=>void 0),e.catch(()=>void 0)]).then(()=>{if(!v){for(let e of w())!e.isRenderTargetTexture&&e.image&&c.initTexture(e);return T()}}),n=0,r=new Promise(e=>{n=window.setTimeout(()=>{_.delete(n),e()},Xe),_.add(n)});Promise.race([t,r]).then(()=>{if(n&&(clearTimeout(n),_.delete(n)),g--,!v){for(let e of c.info.programs??[])e.getUniforms();S()}})},D=new ve,O=new U,k=(t,n)=>{let r=e.getBoundingClientRect();return O.x=(t.clientX-r.left)/r.width*2-1,O.y=-((t.clientY-r.top)/r.height)*2+1,D.setFromCamera(O,s),D.intersectObject(n,!1)[0]??null},A=new ResizeObserver(()=>{let t=e.clientWidth,n=e.clientHeight;(y=!t||!n)||(s.aspect=t/n,s.updateProjectionMatrix(),c.setSize(t,n),S())});A.observe(e);let ee=e=>{for(let t of Object.values(e))t instanceof Be&&t.dispose();for(let t of Object.values(e.uniforms??{}))t?.value instanceof Be&&t.value.dispose();e.dispose()},j=()=>{let e=null;return o.traverse(t=>{let n=t.material;for(let t of Array.isArray(n)?n:n?[n]:[]){if(e||!(t instanceof Se)||!c.properties.has(t))continue;let n=c.properties.get(t).uniforms?.dfgLUT?.value;n instanceof Be&&(e=n)}}),e};return{scene:o,camera:s,renderer:c,requestRender:S,setContinuous:C,warmUp:E,raycast:k,dispose:()=>{v=!0;for(let e of _)clearTimeout(e);_.clear(),d&&cancelAnimationFrame(d),A.disconnect();let e=j();o.traverse(e=>{let t=e;t.geometry?.dispose?.();let n=t.material;Array.isArray(n)?n.forEach(ee):n&&ee(n)}),c.dispose(),e?.dispose(),c.forceContextLoss(),c.domElement.remove()}}}function $e(e,t,n){let r=new Je;r.setOptions({imageOrientation:`flipY`,premultiplyAlpha:`none`});let i=e=>{let t=new Be;t.flipY=!1,t.colorSpace=De,t.anisotropy=8;let i=!1;return t.addEventListener(`dispose`,()=>{i=!0,t.image?.close?.()}),{texture:t,ready:new Promise(a=>{r.load(e,e=>{if(i)return e.close(),a();t.image=e,t.needsUpdate=!0,n?.(),a()},void 0,()=>a())})}},a=i(e),o=i(t);return o.texture.center.set(.5,.5),o.texture.repeat.x=-1,{front:a.texture,back:o.texture,ready:Promise.all([a.ready,o.ready]).then(()=>void 0)}}var et=`
  uniform vec4 uBounds;
  uniform vec2 uCanvas;
  varying vec2 vPx;
  void main() {
    vPx = mix(uBounds.xy, uBounds.zw, position.xy + 0.5);
    // Mask px run down, the target's v runs up like the face UVs.
    gl_Position = vec4(vPx.x / uCanvas.x * 2.0 - 1.0, 1.0 - vPx.y / uCanvas.y * 2.0, 0.0, 1.0);
  }
`,tt=`
  uniform vec2 uFrom;
  uniform vec2 uTo;
  uniform float uRadius;
  uniform vec4 uClip;
  uniform float uClipRadius;
  varying vec2 vPx;
  void main() {
    vec2 pa = vPx - uFrom;
    vec2 ba = uTo - uFrom;
    float along = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-6), 0.0, 1.0);
    float stroke = clamp(uRadius - length(pa - ba * along) + 0.5, 0.0, 1.0);
    vec2 halfSize = uClip.zw * 0.5;
    float r = min(uClipRadius, min(halfSize.x, halfSize.y));
    vec2 q = abs(vPx - uClip.xy - halfSize) - halfSize + r;
    float inside = clamp(0.5 - (length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r), 0.0, 1.0);
    gl_FragColor = vec4(0.0, 0.0, 0.0, stroke * inside);
  }
`;function nt(e,t){let n=new Ne(e,t,{depthBuffer:!1,generateMipmaps:!0,minFilter:xe}),r={uBounds:{value:new K},uCanvas:{value:new U(e,t)},uFrom:{value:new U},uTo:{value:new U},uRadius:{value:0},uClip:{value:new K},uClipRadius:{value:0}},i=new Oe({uniforms:r,vertexShader:et,fragmentShader:tt,side:2,depthTest:!1,depthWrite:!1,blending:5,blendEquation:100,blendSrc:200,blendDst:205,blendEquationAlpha:100,blendSrcAlpha:200,blendDstAlpha:205}),a=new V(new B(1,1),i);a.frustumCulled=!1;let o=new Ee;o.add(a);let s=new Ve,c=new Ee,l=[],u=0,d=!1,f=new Pe,p=null,m=()=>{d=!1},h=e=>{l.push(e)},g=(e,t,i)=>{let a=t.radius+1,c=Math.max(t.clip.x-1,Math.min(t.from.x,t.to.x)-a),l=Math.max(t.clip.y-1,Math.min(t.from.y,t.to.y)-a),u=Math.min(t.clip.x+t.clip.w+1,Math.max(t.from.x,t.to.x)+a),d=Math.min(t.clip.y+t.clip.h+1,Math.max(t.from.y,t.to.y)+a);u<=c||d<=l||(r.uBounds.value.set(c,l,u,d),r.uFrom.value.set(t.from.x,t.from.y),r.uTo.value.set(t.to.x,t.to.y),r.uRadius.value=t.radius,r.uClip.value.set(t.clip.x,t.clip.y,t.clip.w,t.clip.h),r.uClipRadius.value=t.clipRadius,n.texture.generateMipmaps=i,e.render(o,s))};return{texture:n.texture,stamp:h,precompile:e=>{let t=e.getRenderTarget();e.setRenderTarget(n);let r=e.compileAsync(o,s);return e.setRenderTarget(t),r},flush:e=>{if(d&&u===l.length)return;p||(p=e.domElement,p.addEventListener(`webglcontextrestored`,m));let t=e.getRenderTarget(),r=e.autoClear;if(e.setRenderTarget(n),!d){e.getClearColor(f);let t=e.getClearAlpha();e.setClearColor(0xffffff,1),e.autoClear=!0,n.texture.generateMipmaps=l.length===0,e.render(c,s),e.setClearColor(f,t),d=!0,u=0}for(e.autoClear=!1;u<l.length;u++)g(e,l[u],u===l.length-1);e.autoClear=r,e.setRenderTarget(t)},dispose:()=>{p?.removeEventListener(`webglcontextrestored`,m),n.dispose(),i.dispose(),a.geometry.dispose()}}}var rt=1024,it=10,at=25,ot=.01,st=.02,ct=e=>new Promise(t=>{if(!e)return t(null);let n=new Image;n.onload=()=>t(n),n.onerror=()=>t(null),n.src=e});function lt(e){let{faceWidth:t,faceHeight:n,faceZ:r,areas:i,pointerScratchConfig:a,boxBgBeforeScratch:o,boxBgAfterScratch:s,iconSize:c,scratchableAreaRadius:l,onReady:u,onRegionScratched:d,onRegionRevealThreshold:f}=e,p=rt,m=Math.round(n/t*p),h=i.map(e=>e.region),g=Object.keys(a).map(Number).sort((e,t)=>e-t),_=e=>{let t=a[g[0]].brushRadiusFrac;for(let n of g)e>=n&&(t=a[n].brushRadiusFrac);return t},v=e=>({x:(e.x-e.w/2)*p,y:(1-(e.y+e.h/2))*m,w:e.w*p,h:e.h*m}),y=e=>{let t=v(e);return Math.min(t.w,t.h)*l},b=(e,t,n,r,i,a)=>{let o=Math.min(a,r/2,i/2);e.moveTo(t+o,n),e.lineTo(t+r-o,n),e.quadraticCurveTo(t+r,n,t+r,n+o),e.lineTo(t+r,n+i-o),e.quadraticCurveTo(t+r,n+i,t+r-o,n+i),e.lineTo(t+o,n+i),e.quadraticCurveTo(t,n+i,t,n+i-o),e.lineTo(t,n+o),e.quadraticCurveTo(t,n,t+o,n)},x=(e=!1)=>{let t=document.createElement(`canvas`);t.width=p,t.height=m;let n=t.getContext(`2d`,{willReadFrequently:e}),r=new We(t);return r.colorSpace=De,{ctx:n,texture:r}},S=x(),C=x(!0),w=!1,T=(e,t,n,r=0,i)=>{Promise.all(e.map(e=>ct(e.src))).then(a=>{w||a.every(e=>!e)||(e.forEach((e,n)=>{let i=a[n];if(!i)return;let o=e.scale??1;for(let n of h){let a=v(n),s={x:a.x+r,y:a.y+r,w:a.w-r*2,h:a.h-r*2},c=s.w*o,l=s.h*o;if(e.contain){let e=c/l,t=i.naturalWidth/i.naturalHeight;t>e?l=c/t:c=l*t}t.save(),t.beginPath(),b(t,s.x,s.y,s.w,s.h,y(n)),t.clip(),t.drawImage(i,s.x+(s.w-c)/2,s.y+(s.h-l)/2,c,l),t.restore()}}),n.needsUpdate=!0,i?.(),u())})},E=null,D=h.map(()=>null),O=new Map,k=e=>{let t=O.get(e);return t||(t=ct(e),O.set(e,t)),t},A=e=>{if(!E)return;let t=h[e],n=v(t),r={x:n.x+0,y:n.y+0,w:+n.w,h:+n.h},i=S.ctx;i.save(),i.beginPath(),b(i,r.x,r.y,r.w,r.h,y(t)),i.clip(),i.clearRect(r.x,r.y,r.w,r.h),i.drawImage(E,r.x,r.y,r.w,r.h);let a=D[e];if(a){let e=r.w*c,t=r.h*c,n=e/t,o=a.naturalWidth/a.naturalHeight;o>n?t=e/o:e=t*o,i.drawImage(a,r.x+(r.w-e)/2,r.y+(r.h-t)/2,e,t)}i.restore(),S.texture.needsUpdate=!0,u()};ct(s).then(e=>{e&&!w&&(E=e,h.forEach((e,t)=>A(t)))});let ee=(e,t)=>{e<0||e>=h.length||!t||k(t).then(t=>{t&&!w&&(D[e]=t,A(e))})},j=e=>{for(let t of e)t&&k(t)},M=h.map(e=>{let t=v(e),n=Math.max(0,Math.floor(t.x)),r=Math.max(0,Math.floor(t.y)),i=Math.max(0,Math.min(p-n,Math.ceil(t.w))),a=Math.max(0,Math.min(m-r,Math.ceil(t.h)));return{x:n,y:r,w:i,h:a,cleared:new Uint8Array(i*a),count:0}}),N=e=>{let t=M[e];return t.w>0&&t.h>0?t.count/(t.w*t.h)*100:0},P=(e,t,n,r)=>{let i=n.w/2,a=n.h/2,o=Math.min(r,i,a),s=Math.abs(e-n.x-i)-i+o,c=Math.abs(t-n.y-a)-a+o;return Math.hypot(Math.max(s,0),Math.max(c,0))+Math.min(Math.max(s,c),0)-o},te=(e,t)=>{let n=M[t],r=e.radius-.5;if(r<0)return;let{from:i,to:a,clip:o,clipRadius:s}=e,c=a.x-i.x,l=a.y-i.y,u=c*c+l*l,d=Math.max(n.x,Math.floor(Math.min(i.x,a.x)-r)),f=Math.max(n.y,Math.floor(Math.min(i.y,a.y)-r)),p=Math.min(n.x+n.w,Math.ceil(Math.max(i.x,a.x)+r)),m=Math.min(n.y+n.h,Math.ceil(Math.max(i.y,a.y)+r));for(let e=f;e<m;e++){let t=e+.5;for(let a=d;a<p;a++){let d=(e-n.y)*n.w+(a-n.x);if(n.cleared[d])continue;let f=a+.5,p=u>0?Math.min(1,Math.max(0,((f-i.x)*c+(t-i.y)*l)/u)):0;Math.hypot(f-i.x-c*p,t-i.y-l*p)>r||P(f,t,o,s)>-.5||(n.cleared[d]=1,n.count++)}}};T([{src:o}],C.ctx,C.texture,0,()=>{M.forEach(e=>{if(e.w<=0||e.h<=0)return;let{data:t}=C.ctx.getImageData(e.x,e.y,e.w,e.h);for(let n=0;n<e.w*e.h;n++)t[n*4+3]===0&&!e.cleared[n]&&(e.cleared[n]=1,e.count++)})});let ne=nt(p,m),re=new B(t,n),ie=(e,t,n)=>{let r=new V(re,e);return r.position.z=t,r.renderOrder=n,r},ae=ie(new Se({map:S.texture,transparent:!0,roughness:.6,metalness:0}),r+ot,1),oe=ie(new Se({map:C.texture,alphaMap:ne.texture,transparent:!0,roughness:.6,metalness:0}),r+st,2),F=e=>e?h.find(t=>Math.abs(e.x-t.x)<=t.w/2&&Math.abs(e.y-t.y)<=t.h/2)??null:null,se=null,I=()=>{se=null},L=new Set,ce=new Set,R=new Set;return{revealMesh:ae,coatingMesh:oe,regions:h,regionAt:F,paintAt:(e,t)=>{let n=h.indexOf(t);if(n<0)return;L.has(t)||(L.add(t),d?.(t));let r=Math.round(p*_(N(n))),i={x:e.x*p,y:(1-e.y)*m},a={from:se??i,to:i,radius:r,clip:v(t),clipRadius:y(t)};ne.stamp(a),te(a,n),se=i;let o=N(n);!ce.has(t)&&o>=it&&(ce.add(t),f?.(n)),!R.has(t)&&o>=at&&R.add(t)},liftPen:I,brushRadiusFrac:e=>{let t=e?h.indexOf(e):-1;return _(t>=0?N(t):0)},revealRegionIcon:ee,preloadIcons:j,allRegionsComplete:()=>R.size===h.length,precompile:ne.precompile,flush:ne.flush,dispose:()=>{w=!0,ne.dispose()}}}var ut=1024,dt=.005;function ft(e){let{faceWidth:t,faceHeight:n,faceZ:r,grid:i,onReady:a}=e,o=ut,s=Math.round(n/t*o),c=document.createElement(`canvas`);c.width=o,c.height=s;let l=c.getContext(`2d`),u=new We(c);u.colorSpace=De;let d=(e,t,n,r,i)=>{let a=Math.min(i,n/2,r/2);l.beginPath(),l.moveTo(e+a,t),l.lineTo(e+n-a,t),l.quadraticCurveTo(e+n,t,e+n,t+a),l.lineTo(e+n,t+r-a),l.quadraticCurveTo(e+n,t+r,e+n-a,t+r),l.lineTo(e+a,t+r),l.quadraticCurveTo(e,t+r,e,t+r-a),l.lineTo(e,t+a),l.quadraticCurveTo(e,t,e+a,t)},f=e=>{let{corners:t,borderWidth:n,borderRadius:r,padding:c,columns:f,rows:p,linePadding:m}=i,h=[t.topLeft,t.topRight,t.bottomRight,t.bottomLeft],g=h.map(e=>e.x),_=h.map(e=>e.y),v=c*o,y=Math.min(...g)*o+v,b=Math.max(...g)*o-v,x=(1-Math.max(..._))*s+v,S=(1-Math.min(..._))*s-v,C=b-y,w=S-x,T=n*o,E=m*o;l.clearRect(0,0,o,s),l.strokeStyle=e,l.lineWidth=T,l.lineCap=`round`,d(y,x,C,w,r*o),l.stroke();for(let e=1;e<f;e++){let t=y+C/f*e;l.beginPath(),l.moveTo(t,x+E),l.lineTo(t,S-E),l.stroke()}for(let e=1;e<p;e++){let t=x+w/p*e;l.beginPath(),l.moveTo(y+E,t),l.lineTo(b-E,t),l.stroke()}u.needsUpdate=!0,a()},p=new Image;p.onload=()=>{let e=l.createPattern(p,`repeat`);e&&f(e)},p.src=i.texture;let m=new V(new B(t,n),new Se({map:u,transparent:!0,roughness:.6,metalness:0}));return m.position.z=r+dt,m.renderOrder=0,{mesh:m}}function pt(e,t,n,r,i,a,o){let{amountAlign:s,amountPosition:c,fontSize:l,color:u}=t;e.fillStyle=u,e.font=`700 ${l*a}px 'Poppins', sans-serif`,e.textAlign=s,e.textBaseline=`middle`,e.fillText(n,r+c.x*a,i+(1-c.y)*o)}var mt=1024,ht=.007;function gt(e){let{faceWidth:t,faceHeight:n,faceZ:r,badge:i,amount:a,onReady:o}=e;if(!i?.image)return{mesh:null};let s=mt,c=Math.round(n/t*s),l=document.createElement(`canvas`);l.width=s,l.height=c;let u=l.getContext(`2d`),d=new We(l);d.colorSpace=De;let f=null,p=()=>{if(!f)return;let{position:e,size:t,rotation:n,glow:r}=i,l=t*s,p=l*(f.naturalHeight/f.naturalWidth),m=e.x*s-l/2,h=(1-e.y)*c-p/2;if(u.clearRect(0,0,s,c),u.save(),n){let e=m+l/2,t=h+p/2;u.translate(e,t),u.rotate(n*Math.PI/180),u.translate(-e,-t)}r&&(u.save(),u.shadowColor=r.color,u.shadowBlur=r.blur*s,u.shadowOffsetX=0,u.shadowOffsetY=r.offset*s,u.globalAlpha=r.strength,u.drawImage(f,m,h,l,p),u.drawImage(f,m,h,l,p),u.restore()),u.drawImage(f,m,h,l,p),a&&pt(u,i,a,m,h,l,p),u.restore(),d.needsUpdate=!0,o()},m=new Image;m.onload=()=>{f=m,p()},m.src=i.image,document.fonts?.ready.then(p);let h=new V(new B(t,n),new Se({map:d,transparent:!0,roughness:.6,metalness:0}));return h.position.z=r+ht,h.renderOrder=0,{mesh:h}}var _t=.03,vt=64;function yt(e){let{faceWidth:t,faceHeight:n,faceZ:r}=e,i=e=>new be({color:e,transparent:!0,depthWrite:!1,toneMapped:!1}),a=new V(new Me(1,vt),i(0)),o=i(0xffffff),s=new V(new _e(.86,1,vt),o);a.renderOrder=3,s.renderOrder=4,s.position.z=.001;let c=new Ke;return c.add(a,s),c.position.z=r+_t,c.visible=!1,{group:c,shown:()=>c.visible,show(e,r=0){c.visible=!!e&&r>0,e&&(c.position.x=(e.x-.5)*t,c.position.y=(e.y-.5)*n,c.scale.setScalar(r*t))},setOutline(e,t,n){o.color.setRGB(e/255,t/255,n/255,De)}}}function bt(e,t,n){let r=-e/2,i=-t/2,a=Math.min(n,e/2,t/2),o=new Ce;return o.moveTo(r+a,i),o.lineTo(r+e-a,i),o.quadraticCurveTo(r+e,i,r+e,i+a),o.lineTo(r+e,i+t-a),o.quadraticCurveTo(r+e,i+t,r+e-a,i+t),o.lineTo(r+a,i+t),o.quadraticCurveTo(r,i+t,r,i+t-a),o.lineTo(r,i+a),o.quadraticCurveTo(r,i,r+a,i),o}function xt(e,t,n,r){let i=bt(e,t,r),a=new Ie(i,{depth:n,bevelEnabled:!1,curveSegments:12});a.translate(0,0,-n/2),a.index&&(a=a.toNonIndexed()),a.computeVertexNormals();let o=a.attributes.position,s=a.attributes.normal,c=new Float32Array(o.count*2);for(let n=0;n<o.count;n++)c[n*2]=(o.getX(n)+e/2)/e,c[n*2+1]=(o.getY(n)+t/2)/t;a.setAttribute(`uv`,new Re(c,2));let l=e=>{let t=s.getZ(e*3);return t>.5?0:t<-.5?2:1};a.clearGroups();let u=o.count/3,d=0,f=l(0);for(let e=1;e<=u;e++){let t=e<u?l(e):-1;t!==f&&(a.addGroup(d*3,(e-d)*3,f),d=e,f=t)}return a}var{clamp:St,degToRad:Ct,lerp:wt}=z,Tt=e=>1-(1-e)**3;function Et(e,t){let{state:n,currentFace:r,containerRef:i,config:a}=t,o=null,s=null,c=0,l=0,u=0,d=new Le,f=0,p=0,m=0;function h(e){i.value&&(i.value.style.cursor=e)}function g(t){return e.scratchLayer?.regionAt(t)??null}function _(n){let{scratchLayer:r,engine:i}=e;n&&r&&o&&(r.paintAt(n,o),i?.requestRender(),t.onScratchActive?.(n))}function v(t){let{engine:a,cardMesh:u}=e;if(!a||!u||n.value!==`idle`)return;let d=a.raycast(t,u);if(!d)return;s=t.pointerId,i.value?.setPointerCapture(s);let f=r.value===`front`?g(d.uv):null;f?(n.value=`scratching`,o=f,e.scratchLayer?.liftPen(),_(d.uv)):(n.value=`dragging`,c=t.clientX,l=t.clientY,h(`grabbing`))}function y(t){let{engine:r,cardMesh:u}=e;if(t.pointerId!==s||!r||!u)return;if(n.value===`scratching`){let n=r.raycast(t,u),i=n?g(n.uv):null;i?(i!==o&&(o=i,e.scratchLayer?.liftPen()),_(n.uv)):e.scratchLayer?.liftPen();return}if(n.value!==`dragging`)return;let d=i.value;if(!d)return;let f=St((t.clientX-c)/(d.clientWidth/2),-1,1),p=St((t.clientY-l)/(d.clientHeight/2),-1,1);u.rotation.y=Ct(f*a.maxTiltDeg),u.rotation.x=Ct(p*a.maxTiltDeg),r.requestRender()}function b(r){if(r.pointerId!==s)return;s=null;let{cardMesh:i}=e;n.value===`dragging`?(h(`grab`),i&&(Math.abs(i.rotation.x)>1e-4||Math.abs(i.rotation.y)>1e-4)?x():n.value=`idle`):n.value===`scratching`&&(n.value=`idle`,o=null,e.scratchLayer?.liftPen(),t.onScratchRelease?.())}function x(){let{cardMesh:t,engine:r}=e;t&&(n.value=`resetting`,u=performance.now(),d.copy(t.rotation),r?.setContinuous(!0))}function S(t){let{cardMesh:r,engine:i}=e;if(!r)return;let o=Tt(St((t-u)/a.resetDurationMs,0,1));r.rotation.x=wt(d.x,0,o),r.rotation.y=wt(d.y,0,o),o>=1&&(n.value=`idle`,i?.setContinuous(!1))}function C(t){let{cardGroup:i,engine:o}=e;if(!i)return;let s=St((t-f)/a.flipDurationMs,0,1);i.rotation.y=wt(p,m,Tt(s)),s>=1&&(r.value=r.value===`front`?`back`:`front`,n.value=`idle`,o?.setContinuous(!1))}function w(){let e=performance.now();n.value===`resetting`?S(e):n.value===`flipping`&&C(e)}function T(){let{cardGroup:t,engine:r}=e;t&&n.value===`idle`&&(n.value=`flipping`,f=performance.now(),p=t.rotation.y,m=p+Math.PI,r?.setContinuous(!0))}function E(e){(e.code===`Space`||e.key===`PadY`)&&(e.preventDefault(),T())}let D=!1;function O(){let{engine:t,cardMesh:i,scratchLayer:a}=e;return!t||!i||!a?!1:D?!0:n.value!==`idle`||r.value!==`front`?!1:(D=!0,n.value=`scratching`,o=null,a.liftPen(),t.setContinuous(!0),!0)}function k(t){if(!D)return;let n=g(t);n!==o&&(o=n,e.scratchLayer?.liftPen()),n&&_(t)}function A(){D&&(D=!1,n.value=`idle`,o=null,e.scratchLayer?.liftPen(),e.engine?.setContinuous(!1),t.onScratchRelease?.())}function ee(){D=!1,s=null,o=null}return{onPointerDown:v,onPointerMove:y,onPointerUp:b,onKeyDown:E,onFrame:w,flip:T,beginPadScratch:O,padScratchAt:k,endPadScratch:A,abort:ee}}var Dt=.55,Ot=.15,kt=.5,At=1e-6,jt=(e,t,n)=>Math.min(n,Math.max(t,e));function Mt(e,t=pe){let n=Math.hypot(e.x,e.y),r=l(Math.min(1,n),t);return r?{x:e.x/n*r,y:e.y/n*r}:{x:0,y:0}}function Nt(e,t,n){if(!e.length)return null;let r=t*kt;return{left:Math.min(...e.map(e=>e.x-e.w/2))-r,right:Math.max(...e.map(e=>e.x+e.w/2))+r,bottom:Math.min(...e.map(e=>e.y-e.h/2))-r*n,top:Math.max(...e.map(e=>e.y+e.h/2))+r*n}}function Pt(e){let t=null,n=!1,r=0,i=()=>Nt(e.regions(),e.brush(),e.aspect()),a=()=>{if(t)return t;let e=i();return e&&(t={x:(e.left+e.right)/2,y:(e.bottom+e.top)/2}),t},o=()=>{n&&(n=!1,r=0,e.end())};return{position:()=>a(),scratching:()=>n,step(s,c){if(!e.enabled()){o();return}let l=Mt(s);if(!l.x&&!l.y){n&&(r+=c,r>=Ot&&o());return}r=0;let u=a(),d=i();if(!u||!d)return;if(!n){if(!e.begin())return;n=!0}let f=e.aspect(),p={x:jt(u.x+l.x*Dt*c,d.left,d.right),y:jt(u.y-l.y*Dt*c*f,d.bottom,d.top)};Math.hypot(p.x-u.x,(p.y-u.y)/f)<At||(t=p,e.scratch(p),e.onMove?.(p))},reset(){t=null,n=!1,r=0}}}var Ft=[new URL(`pencil-stroke-1-DzGUOB6-.ogg`,import.meta.url).href,new URL(`pencil-stroke-2-Ce_5ZovY.ogg`,import.meta.url).href,new URL(`pencil-stroke-3-JRls92yG.ogg`,import.meta.url).href,new URL(`pencil-stroke-4-BvA7HT7U.ogg`,import.meta.url).href],It=2,Lt=.4,Rt=12,zt=.3,Bt=1.5,Vt=.2,Ht=.04,Ut=.2,Wt=-.3,Gt=1.6,Kt=160,qt=.35,Jt=.55,Yt=300,Xt=45,Zt=120,Qt=140,$t=e=>1+(Math.random()*2-1)*e;function en(){let e=Ft.map(e=>Array.from({length:It},()=>{let t=new Audio(e);return t.preload=`auto`,t.preservesPitch=!1,t})),t=-1,n=-1/0,r=null,i=null,a=0,o=0,s=0,c=0,l=0,u=0,d=-1,f=[];function p(){let e=0;for(let t=1;t<f.length;t++)e+=Math.hypot(f[t].x-f[t-1].x,f[t].y-f[t-1].y);let t=f.length>1?f[f.length-1].t-f[0].t:0;return t>0?e/t*1e3:0}function m(n){let r=t<0?Ft.length:Ft.length-1,i=Math.floor(Math.random()*r);t>=0&&i>=t&&i++,t=i;let a=e[i],o=a.find(e=>e.paused||e.ended)??a.reduce((e,t)=>t.currentTime>e.currentTime?t:e),s=Math.min(Bt,Math.max(zt,.25+.75*n/Rt));o.volume=Math.min(1,Lt*s*$t(Vt)),o.playbackRate=$t(Ht),o.currentTime=0,o.play().catch(()=>{})}function h(e,t){e-n<Xt||(n=e,s=0,m(t))}function g(){r=null,i=null,a=0,o=0,s=0,c=0,l=0,u=0,d=-1,f.length=0}function _(e,t){let m=performance.now();r&&m-r.t>Qt&&g();let _={x:e,y:t,t:m};if(r){let n=Math.hypot(e-r.x,t-r.y);s+=n,c+=n}for(r=_,f.push(_);m-f[0].t>Zt;)f.shift();let v=p();if(!i){i=_;return}let y=e-i.x,b=t-i.y,x=Math.hypot(y,b);if(x>=Ut){i=_;let e=y/x,t=b/x,n=a===0&&o===0,r=!n&&e*a+t*o<Wt;if(n||r){r&&(l=c-x),c=x,u=v,d=-1,a=e,o=t,h(m,v);return}let s=a+e,f=o+t,p=Math.hypot(s,f);a=s/p,o=f/p}if(a===0&&o===0)return;u=Math.max(u,v),v>=Jt*u?d=-1:d<0&&(d=m);let S=Math.abs(l-c)<qt*l||d>=0&&m-d<Yt,C=s>=Gt||m-n>=Kt&&s>=Ut;!S&&C&&h(m,v)}function v(){g()}function y(){v();for(let t of e)for(let e of t)e.pause(),e.src=``}return{move:_,stop:v,dispose:y}}var tn=`
  uniform vec4 uRects[16];
  uniform float uIncluded[16];
  uniform int uRegionCount;
  uniform float uAspect;

  int nearestRegion(vec2 uv) {
    int nearest = 0;
    float best = 1e9;
    for (int i = 0; i < 16; i++) {
      if (i >= uRegionCount) break;
      if (uIncluded[i] < 0.5) continue;
      vec4 r = uRects[i];
      vec2 d = max(max(r.xy - uv, uv - r.zw), 0.0);
      d.x *= uAspect;
      float dist = dot(d, d);
      if (dist < best) {
        best = dist;
        nearest = i;
      }
    }
    return nearest;
  }
`;function nn(e,t){let n=Math.min(e.length,16),r=new Float32Array(64);e.slice(0,n).forEach((e,t)=>{r.set([e.x-e.w/2,e.y-e.h/2,e.x+e.w/2,e.y+e.h/2],t*4)});let i=new Float32Array(16).fill(1);return{uniforms:{uRects:{value:r},uIncluded:{value:i},uRegionCount:{value:n},uAspect:{value:t}},included:i,indexOf:t=>{let r=e.indexOf(t);return r<n?r:-1},count:n}}var rn=1024,an=.03,on=.031,sn=.06,cn=`
  varying vec2 vUv;
  void main() {
    vUv = uv;
    gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
  }
`,ln=`
  varying vec2 vUv;
  uniform sampler2D uMask;
  uniform float uTime;
  uniform float uDuration;
  uniform float uPeriod;
  uniform float uHalf;
  uniform float uBlur;
  uniform float uOpacity;
  uniform vec3 uColor;
  uniform float uStarts[16];
  ${tn}

  void main() {
    float mask = texture2D(uMask, vUv).a;
    if (mask <= 0.0) discard;
    float start = uStarts[nearestRegion(vUv)];
    if (start < 0.0) discard;

    float t = (vUv.x - vUv.y + 1.0) * 0.5;
    float cycle = mod(uTime - start, uPeriod);
    float head = mix(-uHalf - uBlur, 1.0 + uHalf + uBlur, cycle / uDuration);
    float dist = abs(t - head);
    float wave = (1.0 - smoothstep(uHalf, uHalf + uBlur, dist)) * step(cycle, uDuration);

    gl_FragColor = vec4(uColor * uOpacity, mask * wave);
  }
`;function un(e){let{faceWidth:t,faceHeight:n,faceZ:r,regions:i,scratchableAreaRadius:a,color:o,active:s=!0,mode:c,config:l,onReady:u}=e,d=rn,f=Math.round(n/t*d),p=document.createElement(`canvas`);p.width=d,p.height=f;let m=p.getContext(`2d`),h=new We(p);h.colorSpace=De;let g=e=>({x:(e.x-e.w/2)*d,y:(1-(e.y+e.h/2))*f,w:e.w*d,h:e.h*f}),_=(e,t,n,r,i)=>{let a=Math.min(i,n/2,r/2);m.beginPath(),m.moveTo(e+a,t),m.lineTo(e+n-a,t),m.quadraticCurveTo(e+n,t,e+n,t+a),m.lineTo(e+n,t+r-a),m.quadraticCurveTo(e+n,t+r,e+n-a,t+r),m.lineTo(e+a,t+r),m.quadraticCurveTo(e,t+r,e,t+r-a),m.lineTo(e,t+a),m.quadraticCurveTo(e,t,e+a,t)};(()=>{m.clearRect(0,0,d,f),m.fillStyle=`#fff`,m.strokeStyle=`#fff`,c===`borders`&&(m.lineWidth=l.borderWidth*d,m.lineJoin=`round`);for(let e of i){let t=g(e);if(c===`borders`){let e=l.offset*d;_(t.x-e,t.y-e,t.w+e*2,t.h+e*2,l.radius*d),m.stroke()}else _(t.x,t.y,t.w,t.h,Math.min(t.w,t.h)*a),m.fill()}h.needsUpdate=!0})();let v=c===`content`?l.width*.5:0,y=c===`content`?l.blur:sn,{uniforms:b,indexOf:x,count:S}=nn(i,t/n),C=new Float32Array(16).fill(-1);s&&C.fill(0,0,S);let w=new B(t,n),T=new Oe({transparent:!0,depthWrite:!1,blending:2,uniforms:{...b,uMask:{value:h},uTime:{value:0},uDuration:{value:l.duration},uPeriod:{value:l.repeatEvery},uHalf:{value:v},uBlur:{value:y},uOpacity:{value:l.opacity},uColor:{value:new Pe(o??0xffffff)},uStarts:{value:C}},vertexShader:cn,fragmentShader:ln}),E=new V(w,T);E.position.z=r+(c===`content`?on:an),E.renderOrder=c===`content`?11:10;let D=()=>{E.visible=C.some(e=>e>=0)};D();let O=e=>{T.uniforms.uTime.value=e},k=(e,t)=>{e<0||e>=S||(C[e]=t,D())},A=e=>{e<0||e>=S||(C[e]=-1,D())};return{mesh:E,setTime:O,startRegion:k,stopRegion:A,excludeRegion:e=>{let t=x(e);t<0||C[t]<0||(A(t),u())},dispose:()=>{h.dispose(),T.dispose(),w.dispose()}}}function dn(e){let{engine:t,duration:n,repeatEvery:r,onTick:i}=e,a=performance.now(),o=Math.max(0,(r-n)*1e3),s=!1,c=0,l=()=>{s||(s=!0,t.setContinuous(!0))},u=()=>{s&&(s=!1,t.setContinuous(!1),c=window.setTimeout(l,o))};return l(),{onFrame:()=>{if(!s)return;let e=(performance.now()-a)/1e3;i(e),o>0&&e%r>=n&&u()},dispose:()=>{clearTimeout(c),s&&(s=!1,t.setContinuous(!1))}}}var fn=1024,pn=.029,mn=`
  varying vec2 vUv;
  void main() {
    vUv = uv;
    gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
  }
`,hn=`
  varying vec2 vUv;
  uniform sampler2D uMask;
  uniform vec3 uColor;
  uniform float uStrengths[16];
  ${tn}

  void main() {
    float a = texture2D(uMask, vUv).a;
    if (a <= 0.0) discard;
    float strength = uStrengths[nearestRegion(vUv)];
    if (strength <= 0.0) discard;
    gl_FragColor = vec4(uColor * strength, a);
  }
`;function gn(e){let{faceWidth:t,faceHeight:n,faceZ:r,regions:i,glow:a,lit:o=`all`,onReady:s}=e,c=fn,l=Math.round(n/t*c),u=document.createElement(`canvas`);u.width=c,u.height=l;let d=u.getContext(`2d`),f=new We(u);f.colorSpace=De;let{uniforms:p,included:m,indexOf:h,count:g}=nn(i,t/n),_=new Float32Array(16),v=new Set;if(o===`all`)for(let e=0;e<g;e++)v.add(e);let y=e=>({x:(e.x-e.w/2)*c,y:(1-(e.y+e.h/2))*l,w:e.w*c,h:e.h*l}),b=(e,t,n,r,i)=>{let a=Math.min(i,n/2,r/2);d.beginPath(),d.moveTo(e+a,t),d.lineTo(e+n-a,t),d.quadraticCurveTo(e+n,t,e+n,t+a),d.lineTo(e+n,t+r-a),d.quadraticCurveTo(e+n,t+r,e+n-a,t+r),d.lineTo(e+a,t+r),d.quadraticCurveTo(e,t+r,e,t+r-a),d.lineTo(e,t+a),d.quadraticCurveTo(e,t,e+a,t)},x=a.offset*c,S=a.radius*c,C=e=>{let t=y(e);b(t.x-x,t.y-x,t.w+x*2,t.h+x*2,S)},w=()=>{d.clearRect(0,0,c,l),d.save(),d.fillStyle=`#fff`,d.shadowColor=`#fff`,d.shadowBlur=a.blur*c;for(let e of v)C(i[e]),d.fill();d.restore(),d.save(),d.globalCompositeOperation=`destination-out`;for(let e of v)C(i[e]),d.fill();d.restore();for(let e=0;e<g;e++)m[e]=+!!v.has(e);f.needsUpdate=!0};w();let T=new B(t,n),E=new Oe({transparent:!0,depthWrite:!1,blending:2,uniforms:{...p,uMask:{value:f},uColor:{value:new Pe(a.color)},uStrengths:{value:_}},vertexShader:mn,fragmentShader:hn}),D=new V(T,E);D.position.z=r+pn,D.renderOrder=9;let O=()=>{D.visible=[...v].some(e=>_[e]>0)},k=e=>{for(let t of v)_[t]=e;O()};return k(a.strength),{mesh:D,setStrength:k,setRegionStrength:(e,t)=>{v.has(e)&&(_[e]=t,O())},setLit:e=>{v.clear(),_.fill(0);for(let t of e)t>=0&&t<g&&v.add(t);w(),O(),s()},excludeRegion:e=>{let t=h(e);v.delete(t)&&(_[t]=0,w(),O(),s())},dispose:()=>{f.dispose(),E.dispose(),T.dispose()}}}var _n=1024,vn=.034,yn=32;function bn(e,t,n,r,i){let a=Math.min(i,n/2,r/2),o=n-2*a,s=r-2*a,c=Math.PI/2*a,l=[{len:o,at:n=>({x:e+a+o*n,y:t})},{len:c,at:r=>d(e+n-a,t+a,a,-Math.PI/2,r)},{len:s,at:r=>({x:e+n,y:t+a+s*r})},{len:c,at:i=>d(e+n-a,t+r-a,a,0,i)},{len:o,at:i=>({x:e+n-a-o*i,y:t+r})},{len:c,at:n=>d(e+a,t+r-a,a,Math.PI/2,n)},{len:s,at:n=>({x:e,y:t+r-a-s*n})},{len:c,at:n=>d(e+a,t+a,a,Math.PI,n)}],u=l.reduce((e,t)=>e+t.len,0);function d(e,t,n,r,i){let a=r+Math.PI/2*i;return{x:e+Math.cos(a)*n,y:t+Math.sin(a)*n}}return e=>{let t=(e%1+1)%1*u;for(let e of l){if(t<=e.len)return e.at(e.len===0?0:t/e.len);t-=e.len}return l[0].at(0)}}function xn(e){let t=document.createElement(`canvas`).getContext(`2d`,{willReadFrequently:!0});t.canvas.width=t.canvas.height=1,t.fillStyle=e,t.fillRect(0,0,1,1);let[n,r,i,a]=t.getImageData(0,0,1,1).data;return new K(n/255,r/255,i/255,a/255)}var Sn=`
  varying vec2 vUv;
  void main() {
    vUv = uv;
    gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
  }
`,Cn=`
  varying vec2 vUv;
  uniform vec2 uCanvas;
  uniform vec2 uDots[${yn}];
  uniform int uDotCount;
  uniform float uOuter;
  uniform float uCoreStop;
  uniform vec4 uColor;
  uniform float uAdditive;
  uniform float uOpacity;

  void main() {
    vec2 p = vec2(vUv.x, 1.0 - vUv.y) * uCanvas;
    vec4 acc = vec4(0.0);
    for (int i = 0; i < ${yn}; i++) {
      if (i >= uDotCount) break;
      float d = distance(p, uDots[i]);
      if (d >= uOuter) continue;
      float g = 1.0 - clamp((d / uOuter - uCoreStop) / max(1.0 - uCoreStop, 1e-4), 0.0, 1.0);
      vec4 spot = vec4(uColor.rgb * uColor.a * g * g, uColor.a * g);
      acc = uAdditive > 0.5 ? acc + spot : spot + acc * (1.0 - spot.a);
    }
    acc = min(acc, vec4(1.0));
    if (acc.a <= 0.0) discard;
    gl_FragColor = sRGBTransferEOTF(vec4(acc.rgb / acc.a, acc.a));
    gl_FragColor.a *= uOpacity;
    #include <tonemapping_fragment>
    #include <colorspace_fragment>
  }
`;function wn(e){let{faceWidth:t,faceHeight:n,faceZ:r,regions:i,scratchableAreaRadius:a,config:o}=e,s=_n,c=Math.round(n/t*s),l=(o.offset??0)*s,u=Math.max(1,o.size*s),d=u+o.blur*s,f=Math.max(1,o.count??1),p=o.speed,m=i.map(e=>bn((e.x-e.w/2)*s-l,(1-(e.y+e.h/2))*c-l,e.w*s+l*2,e.h*c+l*2,Math.min(e.w*s,e.h*c)*a)),h=new Float32Array(64),g=new B(t,n),_=new Oe({transparent:!0,depthWrite:!1,blending:o.blendMode===`normal`?1:2,uniforms:{uCanvas:{value:new U(s,c)},uDots:{value:h},uDotCount:{value:0},uOuter:{value:d},uCoreStop:{value:u/d},uColor:{value:xn(o.color)},uAdditive:{value:o.blendMode===`normal`?0:1},uOpacity:{value:o.opacity??1}},vertexShader:Sn,fragmentShader:Cn}),v=new V(g,_);return v.position.z=r+vn,v.renderOrder=12,v.visible=!1,{mesh:v,setOrbits:e=>{let t=0;for(let{index:n,elapsedSeconds:r}of e){let e=m[n];if(!e)continue;let i=r*p;for(let n=0;n<f&&t<yn;n++,t++){let r=e(i+n/f);h[t*2]=r.x,h[t*2+1]=r.y}}_.uniforms.uDotCount.value=t,v.visible=t>0},dispose:()=>{_.dispose(),g.dispose()}}}var Tn=(e,t)=>{let n=e.pulse;if(!n)return e.strength;let r=.5-.5*Math.cos(2*Math.PI*t/n.duration);return n.minStrength+(n.maxStrength-n.minStrength)*r};function En(e){let{engine:t,cardMesh:n,faceWidth:r,faceHeight:i,faceZ:a,regions:o,scratchableAreaRadius:s,config:c}=e,l={faceWidth:r,faceHeight:i,faceZ:a,regions:o,onReady:()=>t.requestRender()},u=c.glow,d=u?gn({...l,glow:u,lit:`none`}):null,f=c[`box-shimmer`],p=f?un({...l,scratchableAreaRadius:s,color:f.color,mode:`content`,active:!1,config:{width:f.width,blur:f.blur,opacity:f.opacity,duration:f.duration,repeatEvery:2**53-1}}):null,m=c[`running-dot`],h=m?wn({faceWidth:r,faceHeight:i,faceZ:a,regions:o,scratchableAreaRadius:s,config:m}):null,g=[d,p,h].filter(e=>e!==null);for(let e of g)n.add(e.mesh);let _=Math.max(0,u?.duration??0,f?.duration??0,m?.duration??0),v=performance.now(),y=e=>(e-v)/1e3,b=[],x=()=>d?.setLit(b.flatMap(({indices:e})=>e));return{highlight:e=>{let n=e.filter(e=>e>=0&&e<o.length);if(n.length===0||_<=0)return 0;let r=performance.now();b.length===0&&t.setContinuous(!0),b.push({indices:n,startedAt:r}),x();for(let e of n)p?.startRegion(e,y(r));return t.requestRender(),_*1e3},onFrame:()=>{if(b.length===0)return;let e=performance.now(),n=b.filter(({startedAt:t})=>(e-t)/1e3>=_);if(n.length>0){for(let{indices:e}of n)for(let t of e)p?.stopRegion(t);b.splice(0,b.length,...b.filter(e=>!n.includes(e))),x()}p?.setTime(y(e));let r=[];for(let{indices:t,startedAt:n}of b){let i=(e-n)/1e3;for(let e of t)d&&u&&d.setRegionStrength(e,i<u.duration?Tn(u,i):0),p&&f&&i>=f.duration&&p.stopRegion(e),m&&i<m.duration&&r.push({index:e,elapsedSeconds:i})}h?.setOrbits(r),b.length===0&&(t.setContinuous(!1),t.requestRender())},dispose:()=>{b.length>0&&(b.length=0,t.setContinuous(!1));for(let e of g)n.remove(e.mesh),e.dispose()}}}function Dn(e){let{engine:t,cardMesh:n,faceWidth:r,faceHeight:i,faceZ:a,theme:o}=e,s=o.scratchableAreasAnimations,c=o.scratchableAreasGlow,l=o.revealedBoxesWithSameIconsAnimation,u=o.scratchableAreas.map(e=>e.region),d=[],f=[],p=[],m=(e,r,i)=>{n.add(e.mesh);let a=dn({engine:t,duration:r,repeatEvery:i,onTick:e.setTime});d.push(a.onFrame),f.push(e.excludeRegion),p.push(()=>{a.dispose(),n.remove(e.mesh),e.dispose()})},h={faceWidth:r,faceHeight:i,faceZ:a,regions:u,onReady:()=>t.requestRender()},g=s?.[`borders-shimmer`];g&&m(un({...h,scratchableAreaRadius:o.scratchableAreaRadius,mode:`borders`,config:g}),g.duration,g.repeatEvery);let _=s?.[`content-shimmer`];if(_&&m(un({...h,scratchableAreaRadius:o.scratchableAreaRadius,mode:`content`,config:_}),_.duration,_.repeatEvery),c){let e=gn({...h,glow:c});n.add(e.mesh),f.push(e.excludeRegion);let{pulse:r}=c;if(r){let i=performance.now();t.setContinuous(!0),d.push(()=>{let t=(performance.now()-i)/1e3,n=.5-.5*Math.cos(2*Math.PI*t/r.duration);e.setStrength(r.minStrength+(r.maxStrength-r.minStrength)*n)}),p.push(()=>{t.setContinuous(!1),n.remove(e.mesh),e.dispose()})}else e.setStrength(c.strength),t.requestRender(),p.push(()=>{n.remove(e.mesh),e.dispose()})}let v=l?En({engine:t,cardMesh:n,faceWidth:r,faceHeight:i,faceZ:a,regions:u,scratchableAreaRadius:o.scratchableAreaRadius,config:l}):null;return v&&(d.push(v.onFrame),p.push(v.dispose)),{onFrame:()=>{for(let e of d)e()},excludeRegion:e=>{for(let t of f)t(e)},highlightMatchedBoxes:e=>v?.highlight(e)??0,dispose:()=>{for(let e of p)e()}}}var On=new URL(`331-L8zB2ydx.webp`,import.meta.url).href,kn=new URL(`332-C5oF2bd2.webp`,import.meta.url).href,An=new URL(`336-Dz5y5EKd.webp`,import.meta.url).href,jn=new URL(`bg-back-D7mc_HF-.webp`,import.meta.url).href,Mn=new URL(`bg-8vY8CZQU.webp`,import.meta.url).href,Nn=new URL(`1-CxBSw_Pg.webp`,import.meta.url).href,Pn=new URL(`1-B_7dNhEp.webp`,import.meta.url).href,Fn=new URL(`2-BGF6he65.webp`,import.meta.url).href,In=new URL(`3-CK6Y33ne.webp`,import.meta.url).href,Ln=new URL(`4-DslDvXdg.webp`,import.meta.url).href,Rn=new URL(`5-CfkdZepa.webp`,import.meta.url).href,zn=new URL(`6-Cy97GnjB.webp`,import.meta.url).href,Bn=new URL(`7-DvxEaaUv.webp`,import.meta.url).href,Vn=new URL(`8-CL79udIg.webp`,import.meta.url).href,Hn=new URL(`9-DLaX0bOF.webp`,import.meta.url).href,Un=new URL(`jackpot-CiIFiSEZ.webp`,import.meta.url).href,Wn=new URL(`button-DZLvqQsK.webp`,import.meta.url).href,Gn=new URL(`popup-bg-DQoo-Y8N.webp`,import.meta.url).href,Kn=new URL(`657-BC5SX_cm.webp`,import.meta.url).href,qn=new URL(`756-WZKZBLxV.webp`,import.meta.url).href,Jn=new URL(`760-CZYjX3Ll.webp`,import.meta.url).href,Yn=new URL(`bg-back-CakRDY-p.webp`,import.meta.url).href,Xn=new URL(`bg-CFrykVkg.webp`,import.meta.url).href,Zn=new URL(`1-DXFygDBX.webp`,import.meta.url).href,Qn=new URL(`2-B0lvhAtw.webp`,import.meta.url).href,$n=new URL(`3-BPAGfHb-.webp`,import.meta.url).href,er=new URL(`4-CytyoS_Q.webp`,import.meta.url).href,tr=new URL(`5-CzDmD5Uo.webp`,import.meta.url).href,nr=new URL(`6-BP8pXFai.webp`,import.meta.url).href,rr=new URL(`7-DvpIWIuX.webp`,import.meta.url).href,ir=new URL(`8-BdWyr3G9.webp`,import.meta.url).href,ar=new URL(`9-BprnHxnR.webp`,import.meta.url).href,or=new URL(`jackpot-D2CMldXu.webp`,import.meta.url).href,sr=new URL(`button-DZLvqQsK.webp`,import.meta.url).href,cr=new URL(`popup-bg-DkFCqMx4.webp`,import.meta.url).href,lr=new URL(`903-CQtmJ0zh.webp`,import.meta.url).href,ur=new URL(`904-B3urpb-Q.webp`,import.meta.url).href,dr=new URL(`905-BguFW25n.webp`,import.meta.url).href,fr=new URL(`bg-back-D421efEf.webp`,import.meta.url).href,pr=new URL(`bg-DL0JMvIQ.webp`,import.meta.url).href,mr=`data:image/webp;base64,UklGRpYDAABXRUJQVlA4IIoDAADwKACdASpEAWQBPlEokkcjoqGhICgAcAoJaW7hMjJn561bGe+Q/0Cwz5/2D0vOniAKDHSwIvteLm7k5D6Ng7DWkHz2an/8pv+W9hDFI9gw5REvfgx7wRBTN6FXjrOhA0pgaAWC+7l1MHxmI4zcNYw84A86lwNot9t39Rqq8OryIicbGK9flTvYvtU/tyrUCSt5IbwORriaWGtqOyNjXgb1olGsMI3TStiu/SteVJ/6h1of5LsbQ62NKilUcOGCOIFItq/mBjhcdBkVZDe+JBGMSeN1PRuHSiRLk4YBl5AvddnoGFzduo/HfSsA1+XKnV4zORgsQIlaqdtbHt6jRGu0ltEBImw/mHlo+bi6hzV/ZpvIbs1FYxOrr4HNRI2CLAXdCzwNhPI+g+TCeb9KCMPm3N20qCrBIJDK4+oGTLEPwttDPgDAAX3SZ5roJ3wyWQAA/vebecTiU9d1AHqhfqerLtGyDTgEEfrrXbhxWQ7v5NYrVuKXPNBhk0x/X/jxUKtsEckHaaZ0dlDw3Qa6li+SU8fLR2HU1u7UiEhUQiiJL+mGURAceXF+aBJT6ty0ek15f5VByhMr/z215zK9nDAp1GLi+NACnnTYJpv5s6h4RM5e++jDG0BSC3eddN5l+l1PYVKzf33Tvs5UOIetNWG3+MdtDwPetj0Ab6CzSqSC0uLdCSJ3/uLZHDs22ca0i0eDwMaVah4x5koYFQk6heqSSr+PrWL+mP9WTI7XaLoup2Oed9v/48AEPjUoiAA4ohCZhF6DGgODAwQviFk6u8+j55D7QS5z8GQMaZjRpGyrbUbpHMQFUo8x5CO51nakItrg5Qb1FrXsmmW5EvysZsBbcxJML/dmcoavL7p9MXPDHAPhBT+i4Jigl+Xtyt8ZZKeiGL7JLlWnUxNzWF1grmYjvMEfIN4R/UlnwIUJr17ooD0QUmKlufdW6Sn27onlGjtE2l2nh8WIEA8IqbyZiiqmkbGuO/gyQsEjg56t7TrPhuY85apGUzHvDlxTL+Fv+LfCyURnUa9TUqaneTL9rMx/fThaoREf8MLqzhNWDOrIKVApJlOckGC52fTRbbT0wdDZp7C4D4JkQuRULKYtyXnviUFJTHofncWGHMF9aJChLpn3+udFrUdrDlZD4cY6wOvnc9R3eVHHAPy6vu0LIkawBZ8XbQO/82ByEdTgWmp7Y4LojU8yrzAZgAA=`,hr=new URL(`1-DXFygDBX.webp`,import.meta.url).href,gr=new URL(`2-B0lvhAtw.webp`,import.meta.url).href,_r=new URL(`3-BPAGfHb-.webp`,import.meta.url).href,vr=new URL(`4-CytyoS_Q.webp`,import.meta.url).href,yr=new URL(`5-CzDmD5Uo.webp`,import.meta.url).href,br=new URL(`6-BP8pXFai.webp`,import.meta.url).href,xr=new URL(`7-DvpIWIuX.webp`,import.meta.url).href,Sr=new URL(`8-BdWyr3G9.webp`,import.meta.url).href,Cr=new URL(`9-BprnHxnR.webp`,import.meta.url).href,wr=new URL(`button-DZLvqQsK.webp`,import.meta.url).href,Tr=new URL(`popup-bg-ZVZU5bk7.webp`,import.meta.url).href,Er=new URL(`802-BHA6AVDJ.webp`,import.meta.url).href,Dr=new URL(`803-D748xYlB.webp`,import.meta.url).href,Or=new URL(`805-Dkysyx0_.webp`,import.meta.url).href,kr=new URL(`bg-back-DZx9uUFH.webp`,import.meta.url).href,Ar=new URL(`bg-BpkxIWdE.webp`,import.meta.url).href,jr=new URL(`1-D7MOTuR3.webp`,import.meta.url).href,Mr=new URL(`2-YjQaKlKr.webp`,import.meta.url).href,Nr=new URL(`3-DTJGZSFz.webp`,import.meta.url).href,Pr=new URL(`4-D5UFq2dP.webp`,import.meta.url).href,Fr=new URL(`5-DKgwc2lA.webp`,import.meta.url).href,Ir=new URL(`6-bB3tssmW.webp`,import.meta.url).href,Lr=new URL(`7-B7uXCGVZ.webp`,import.meta.url).href,Rr=new URL(`8-LT7LY6zd.webp`,import.meta.url).href,zr=new URL(`9-B0zQr5Ye.webp`,import.meta.url).href,Br=new URL(`button-oUvT-7dM.webp`,import.meta.url).href,Vr=new URL(`popup-bg-Dsrf-rG-.webp`,import.meta.url).href,Hr=new URL(`popup-bg-D9vfyFyK.webp`,import.meta.url).href,Ur={name:`dark-1`,size:{width:16,height:9,depth:.25},revealedBoxesWithSameIconsAnimation:{glow:{color:`#ffd000`,blur:.012,strength:1,pulse:{minStrength:.6,maxStrength:1.8,duration:1.4},radius:.012,offset:.004,duration:1.4},"running-dot":{color:`#ffe27a`,blur:.05,speed:.6,size:.002,count:1,offset:.002,spread:.005,opacity:.1,blendMode:`lighter`,duration:1},"box-shimmer":{color:`#fff6cf`,width:.12,blur:.5,opacity:.6,duration:1.1}},rewardPopup:{size:{width:14.2,height:10},reveal:{palette:{gold:`#ffc94a`,light:`#fff4d6`,deep:`#b5761d`},focus:{center:.66,edge:.88},escalation:`crescendo`,tiers:[{id:`big`,minRatio:.1,title:`GROS GAIN`},{id:`mega`,minRatio:.4,title:`MÉGA GAIN`},{id:`jackpot`,minRatio:1,title:`GROS LOT`}],titleFont:{fontFamily:`Oswald`,fontWeight:`700`},frame:{left:.0141,top:.0198,right:.9852,bottom:.9773},glints:[{x:.158,y:.295},{x:.272,y:.28},{x:.405,y:.285},{x:.558,y:.268},{x:.649,y:.285},{x:.761,y:.281},{x:.859,y:.291},{x:.458,y:.085},{x:.537,y:.077},{x:.501,y:.147}],lightSource:{x:.5,y:.9}},backgroundImage:`/popup/popup-bg.webp`,button:{buttonImage:`/popup/button.webp`,buttonText:`FERMER`,fontSize:.029,color:`#292929`,fontFamily:`Oswald`,fontWeight:`500`,textAlign:`center`,position:{x:.5,y:.91},textOffset:{x:0,y:-.001}},wordings:{textsData:[{text:``,fontSize:.05,color:`#fff`,position:{x:.5,y:.56},fontFamily:`Oswald`,fontWeight:`400`,textAlign:`center`},{text:`######PRIZE_STR######`,fontSize:.075,color:`#fff`,position:{x:.5,y:.78},fontFamily:`Oswald`,fontWeight:`600`,textAlign:`center`,fitToWidth:{padding:.06},effects:{outerGlow:{color:`#ffd000`,blur:.018,strength:3},shadow:{color:`rgba(0,0,0,0.5)`,blur:.01,offsetX:0,offsetY:.005}}}]},winningPrizesList:{position:{x:.5,y:.565},align:`center`,rowHeight:.05,rowGap:.0035,rowWidth:.46,iconSize:.055,gap:.012,separator:` `,label:{fontSize:.0275,color:`#ffffff`,fontFamily:`Oswald`,fontWeight:`400`,textTransform:`uppercase`},prize:{fontSize:.032,color:`#ffd000`,fontFamily:`Oswald`,fontWeight:`600`,textTransform:`uppercase`},separatorStyle:{fontSize:.032,color:`#ffffff`,fontFamily:`Oswald`,fontWeight:`400`},single:{iconSize:.065,boxSize:.1,prefix:`Vous avez trouvé`,highlightColor:`#ffd000`,boxesGap:.04,boxesPosition:{x:.5,y:.53},textPosition:{x:.5,y:.65}}},customImages:[{src:`/popup/custom/1.webp`,position:{x:.5,y:.5},size:{width:10,height:10,objectFit:`contain`}}]},cornerRadius:.05,iconSize:.6,scratchableAreaRadius:0,lighting:{brightness:2,saturation:1.5,blur:2,strength:1},grid:{texture:`336.webp`,corners:{topLeft:{x:.54,y:.9},topRight:{x:.94,y:.9},bottomRight:{x:.94,y:.1},bottomLeft:{x:.54,y:.1}},borderWidth:.001,borderRadius:0,padding:0,columns:3,rows:3,linePadding:0},iconsLabels:{1:{plural:`stylos dorés`},2:{plural:`chouette d'or`},3:{plural:`boussoles royales`},4:{plural:`coffres forts`},5:{plural:`globes dorés`},6:{plural:`panthères dorées`},7:{plural:`sabliers dorés`},8:{plural:`liqueurs d'or`},9:{plural:`chapeaux dorés`}},jackpotBadge:{image:`jackpot.webp`,position:{x:.27,y:.32},size:.2,amountAlign:`center`,amountPosition:{x:.5,y:.47},fontSize:.16,color:`#F5C842`,rotation:0,glow:{color:`rgba(255,225,0,0.5)`,blur:.0025,strength:1.5,offset:0}},images:{front:`bg.webp`,back:`bg-back.webp`,boxBgBeforeScratch:`331.webp`,boxBgAfterScratch:`332.webp`},scratchableAreas:[{region:{x:.605,y:.235,w:.11,h:.23}},{region:{x:.74,y:.235,w:.11,h:.23}},{region:{x:.875,y:.235,w:.11,h:.23}},{region:{x:.605,y:.497,w:.11,h:.23}},{region:{x:.74,y:.497,w:.11,h:.23}},{region:{x:.875,y:.497,w:.11,h:.23}},{region:{x:.605,y:.765,w:.11,h:.23}},{region:{x:.74,y:.765,w:.11,h:.23}},{region:{x:.875,y:.765,w:.11,h:.23}}],scratchableAreasAnimations:{"borders-shimmer":{borderWidth:.001,radius:0,opacity:.5,offset:0,duration:2.5,repeatEvery:6}},scratchableAreasGlow:{color:`#ffd000`,blur:.005,strength:.5,pulse:{minStrength:.5,maxStrength:1.5,duration:2},radius:0,offset:0},pointerScratchConfig:{0:{brushRadiusFrac:.03}}},Wr={name:`desert-1`,size:{width:16,height:9,depth:.05},jackpotBadge:{image:`jackpot.webp`,position:{x:.38,y:.28},size:.24,amountAlign:`center`,amountPosition:{x:.5,y:.43},fontSize:.16,color:`#F5C842`,rotation:8,glow:{color:`rgba(255,225,0,0.5)`,blur:.0025,strength:1.5,offset:0}},revealedBoxesWithSameIconsAnimation:{glow:{color:`#fc012f`,blur:.012,strength:1,pulse:{minStrength:.6,maxStrength:1.8,duration:1.4},radius:.012,offset:.004,duration:1.4},"running-dot":{color:`#ffe27a`,blur:.05,speed:.6,size:.002,count:1,offset:.002,spread:.005,opacity:.1,blendMode:`lighter`,duration:1},"box-shimmer":{color:`#fff`,width:.12,blur:.5,opacity:.6,duration:1.1}},cornerRadius:.15,iconSize:.6,scratchableAreaRadius:0,lighting:{brightness:2,saturation:1,blur:2,strength:1},rewardPopup:{size:{width:14.2,height:10.84},reveal:{style:`heat`,palette:{gold:`#ffc23a`,light:`#fff3d6`,deep:`#c26a10`},heat:{sun:`#ff8a1a`,sunHot:`#ffe2a0`,dusk:`#5a1206`,sand:`#c98d55`,smoke:`#5e524c`,veil:`#1c0a04`},focus:{center:.7,edge:.9},escalation:`crescendo`,tiers:[{id:`big`,minRatio:.06,title:`GROS GAIN`},{id:`mega`,minRatio:.3,title:`MÉGA GAIN`},{id:`jackpot`,minRatio:1,title:`GROS LOT`}],titleFont:{fontFamily:`Oswald`,fontWeight:`700`},titleSlot:`wording`,glints:[{x:.168,y:.083},{x:.43,y:.051},{x:.952,y:.075},{x:.782,y:.258},{x:.119,y:.332}],lightSource:{x:.5,y:.77},sunburst:{x:.5,y:.77}},backgroundImage:`/popup/popup-bg.webp`,button:{buttonImage:`/popup/button.webp`,buttonText:`FERMER`,fontSize:.033,color:`#292929`,fontFamily:`Oswald`,fontWeight:`500`,textAlign:`center`,textOffset:{x:0,y:-.0025},position:{x:.5,y:.91}},wordings:{textsData:[{text:`RÉCOMPENSE`,fontSize:.05,color:`#fff`,position:{x:.5,y:.66},fontFamily:`Oswald`,fontWeight:`400`,textAlign:`center`,effects:{shadow:{color:`rgba(28, 8, 0, 0.85)`,blur:.014,offsetX:0,offsetY:.002}}},{text:`######PRIZE_STR######`,fontSize:.09,color:`#fff`,position:{x:.5,y:.77},fontFamily:`Oswald`,fontWeight:`600`,textAlign:`center`,fitToWidth:{padding:.06},effects:{outerGlow:{color:`#ffd000`,blur:.018,strength:3},shadow:{color:`rgba(0,0,0,0.5)`,blur:.01,offsetX:0,offsetY:.005}}}]},winningPrizesList:{position:{x:.5,y:.445},align:`center`,rowHeight:.055,rowGap:.015,rowWidth:.5,iconSize:.07,gap:.012,separator:` `,label:{fontSize:.032,color:`#ffffff`,fontFamily:`Oswald`,fontWeight:`400`,textTransform:`uppercase`},prize:{fontSize:.032,color:`#ffd000`,fontFamily:`Oswald`,fontWeight:`600`,textTransform:`uppercase`},separatorStyle:{fontSize:.032,color:`#ffffff`,fontFamily:`Oswald`,fontWeight:`400`},single:{iconScale:.95,boxSize:.095,prefix:`Vous avez trouvé`,highlightColor:`#ffd000`,boxesGap:.04,boxesPosition:{x:.5,y:.38},textPosition:{x:.5,y:.49}}},customImages:[{src:`/popup/custom-image-1.webp`,position:{x:.5,y:.5},size:{width:.5,height:.5,objectFit:`contain`}},{src:`/popup/custom-image-1.webp`,position:{x:.5,y:.5},size:{width:.5,height:.5,objectFit:`contain`}}]},iconsLabels:{1:{plural:`palmiers`},2:{plural:`pièces d'or`},3:{plural:`hélicoptères`},4:{plural:`dollars dorés`},5:{plural:`montres de luxe`},6:{plural:`liasses de billets`},7:{plural:`voitures de sport`},8:{plural:`pépites d'or`},9:{plural:`diamants`}},grid:{texture:`760.webp`,corners:{topLeft:{x:.59,y:.77},topRight:{x:.98,y:.77},bottomRight:{x:.98,y:.06},bottomLeft:{x:.59,y:.06}},borderWidth:0,borderRadius:.005,padding:0,columns:3,rows:3,linePadding:.02},scratchableAreas:[{region:{x:.655,y:.18,w:.11,h:.21}},{region:{x:.785,y:.18,w:.11,h:.21}},{region:{x:.915,y:.18,w:.11,h:.21}},{region:{x:.655,y:.415,w:.11,h:.21}},{region:{x:.785,y:.415,w:.11,h:.21}},{region:{x:.915,y:.415,w:.11,h:.21}},{region:{x:.655,y:.65,w:.11,h:.21}},{region:{x:.785,y:.65,w:.11,h:.21}},{region:{x:.915,y:.65,w:.11,h:.21}}],images:{front:`bg.webp`,back:`bg-back.webp`,boxBgBeforeScratch:`657.webp`,boxBgAfterScratch:`756.webp`},scratchableAreasAnimations:{"content-shimmer":{width:.01,blur:.5,opacity:.25,duration:2.5,repeatEvery:6}},scratchableAreasGlow:{color:`#ffd000`,blur:.01,strength:.5,pulse:{minStrength:.5,maxStrength:1.5,duration:2},radius:0,offset:0},pointerScratchConfig:{0:{brushRadiusFrac:.03}}},Gr={name:`green-1`,size:{width:16,height:9,depth:.05},revealedBoxesWithSameIconsAnimation:{glow:{color:`#fc012f`,blur:.012,strength:1,pulse:{minStrength:.6,maxStrength:1.8,duration:1.4},radius:.012,offset:.004,duration:1.4},"running-dot":{color:`#ffe27a`,blur:.05,speed:.6,size:.002,count:1,offset:.002,spread:.005,opacity:.1,blendMode:`lighter`,duration:1},"box-shimmer":{color:`#fff`,width:.12,blur:.5,opacity:.6,duration:1.1}},cornerRadius:.2,iconSize:.6,scratchableAreaRadius:0,lighting:{brightness:2,saturation:1,blur:2,strength:1},rewardPopup:{size:{width:12.23,height:11.36},reveal:{style:`comic`,palette:{gold:`#ffd000`,light:`#fffbe6`,deep:`#c98a00`},comic:{rayLight:`#235f20`,rayDark:`#0f2c10`,ink:`#0b0f0a`},focus:{center:.68,edge:.9},escalation:`crescendo`,tiers:[{id:`big`,minRatio:.06,title:`GROS GAIN`},{id:`mega`,minRatio:.3,title:`MÉGA GAIN`},{id:`jackpot`,minRatio:1,title:`GROS LOT`}],titleFont:{fontFamily:`Oswald`,fontWeight:`700`},titleSlot:`wording`,frame:{left:.0041,top:.0048,right:.9959,bottom:.9956},glints:[{x:.207,y:.115},{x:.792,y:.116}],lightSource:{x:.5,y:.56},sunburst:{x:.5,y:.56}},backgroundImage:`/popup/popup-bg.webp`,button:{buttonImage:`/popup/button.webp`,buttonText:`FERMER`,fontSize:.035,color:`#292929`,fontFamily:`Oswald`,fontWeight:`500`,textAlign:`center`,textOffset:{x:0,y:-.0025},position:{x:.5,y:.89}},wordings:{textsData:[{text:`VOTRE GAIN`,fontSize:.09,color:`#fff`,position:{x:.5,y:.57},fontFamily:`Oswald`,fontWeight:`400`,textAlign:`center`},{text:`######PRIZE_STR######`,fontSize:.09,color:`#fff`,position:{x:.5,y:.715},fontFamily:`Oswald`,fontWeight:`600`,textAlign:`center`,fitToWidth:{padding:.06},effects:{outerGlow:{color:`#ffd000`,blur:.018,strength:3},shadow:{color:`rgba(0,0,0,0.5)`,blur:.01,offsetX:0,offsetY:.005}}}]},winningPrizesList:{position:{x:.5,y:.35},align:`center`,rowHeight:.07,rowGap:.015,rowWidth:.575,iconSize:.077,gap:.012,separator:` `,label:{fontSize:.044,color:`#ffffff`,fontFamily:`Oswald`,fontWeight:`400`,textTransform:`uppercase`},prize:{fontSize:.044,color:`#ffd000`,fontFamily:`Oswald`,fontWeight:`600`,textTransform:`uppercase`},separatorStyle:{fontSize:.034,color:`#ffffff`,fontFamily:`Oswald`,fontWeight:`400`},single:{iconScale:.95,iconSize:.065,boxSize:.13,prefix:`Vous avez trouvé`,highlightColor:`#ffd000`,boxesGap:.04,boxesPosition:{x:.5,y:.3},textPosition:{x:.5,y:.42}}},customImages:[{src:`/popup/custom-image-1.webp`,position:{x:.5,y:.5},size:{width:.5,height:.5,objectFit:`contain`}},{src:`/popup/custom-image-1.webp`,position:{x:.5,y:.5},size:{width:.5,height:.5,objectFit:`contain`}}]},jackpotBadge:{image:`905.webp`,position:{x:.3,y:.16},size:.3,amountAlign:`center`,amountPosition:{x:.515,y:.425},fontSize:.1,color:`#F5C842`,rotation:0,glow:{color:`rgba(255,225,0,0.5)`,blur:.0025,strength:1.5,offset:0}},images:{front:`bg.webp`,back:`bg-back.webp`,boxBgBeforeScratch:`903.webp`,boxBgAfterScratch:`904.webp`},grid:{texture:`grid-texture.webp`,corners:{topLeft:{x:.575,y:.82},topRight:{x:.965,y:.82},bottomRight:{x:.965,y:.11},bottomLeft:{x:.575,y:.11}},borderWidth:.002,borderRadius:.01,padding:0,columns:3,rows:3,linePadding:.005},scratchableAreas:[{region:{x:.64,y:.23,w:.11,h:.19}},{region:{x:.77,y:.23,w:.11,h:.19}},{region:{x:.9,y:.23,w:.11,h:.19}},{region:{x:.64,y:.465,w:.11,h:.19}},{region:{x:.77,y:.465,w:.11,h:.19}},{region:{x:.9,y:.465,w:.11,h:.19}},{region:{x:.64,y:.7,w:.11,h:.19}},{region:{x:.77,y:.7,w:.11,h:.19}},{region:{x:.9,y:.7,w:.11,h:.19}}],scratchableAreasAnimations:{"borders-shimmer":{borderWidth:.001,radius:.01,opacity:.5,offset:0,duration:2.5,repeatEvery:6}},scratchableAreasGlow:{color:`#d4ff00`,blur:.005,strength:.5,pulse:{minStrength:.5,maxStrength:1.5,duration:2},radius:.01,offset:.004},pointerScratchConfig:{0:{brushRadiusFrac:.03}},iconsLabels:{1:{plural:`palmiers`},2:{plural:`pièces d'or`},3:{plural:`hélicoptères`},4:{plural:`symboles dollar`},5:{plural:`montres`},6:{plural:`liasses de billets`},7:{plural:`super-cars`},8:{plural:`pépites d'or`},9:{plural:`diamants`}}},Kr={name:`purple-1`,size:{width:16,height:9,depth:.05},revealedBoxesWithSameIconsAnimation:{glow:{color:`#fc012f`,blur:.012,strength:1,pulse:{minStrength:.6,maxStrength:1.8,duration:1.4},radius:.012,offset:.004,duration:1.4},"running-dot":{color:`#ffe27a`,blur:.05,speed:.6,size:.002,count:1,offset:.002,spread:.005,opacity:.1,blendMode:`lighter`,duration:1},"box-shimmer":{color:`#fff`,width:.12,blur:.5,opacity:.6,duration:1.1}},cornerRadius:.15,iconSize:.6,scratchableAreaRadius:0,lighting:{brightness:2,saturation:1,blur:2,strength:1},rewardPopup:{size:{width:8.76,height:11},reveal:{style:`regal`,palette:{gold:`#e8c46e`,light:`#fff2d8`,deep:`#8e5c1c`},regal:{glow:`#9a5cf0`,veil:`#0d0716`,velvet:`#c39bff`,shadow:`#0b0412`},focus:{center:.8,edge:.93},escalation:`crescendo`,tiers:[{id:`big`,minRatio:.06,title:`GROS GAIN`},{id:`mega`,minRatio:.3,title:`MÉGA GAIN`},{id:`jackpot`,minRatio:1,title:`GROS LOT`}],titleFont:{fontFamily:`Georgia`,fontWeight:`700`},titleSlot:`wording`,frame:{left:.0114,top:.0082,right:.9886,bottom:.9918},glints:[{x:.5,y:.216},{x:.5,y:.878}],lightSource:{x:.5,y:.6}},backgroundImage:`/popup/popup-bg.webp`,button:{buttonImage:`/popup/button.webp`,buttonText:`FERMER`,fontSize:.05,color:`#2c134f`,fontFamily:`Oswald`,fontWeight:`500`,textAlign:`center`,position:{x:.5,y:.99},textOffset:{x:0,y:-.005}},wordings:{titleData:{text:`FÉLICITATIONS !`,fontSize:.1,color:`#fff`,position:{x:.5,y:.12},fontFamily:`Oswald`,fontWeight:`600`,textAlign:`center`,arch:{radius:.7,direction:`up`},effects:{outerGlow:{color:`rgba(255, 208, 0, 0.3)`,blur:.02,strength:6},innerGlow:{color:`#fff3b0`,blur:.012,size:.006,strength:2},shadow:{color:`rgba(0,0,0,0.55)`,blur:.012,offsetX:0,offsetY:.006},reflection:{opacity:.28,gap:.006,length:.55}}},textsData:[{text:`VOTRE GAIN`,fontSize:.1,color:`#fff`,position:{x:.5,y:.66},fontFamily:`Oswald`,fontWeight:`400`,textAlign:`center`},{text:`######PRIZE_STR######`,fontSize:.15,color:`#fff`,position:{x:.5,y:.78},fontFamily:`Oswald`,fontWeight:`600`,textAlign:`center`,fitToWidth:{padding:.06},effects:{outerGlow:{color:`#ffd000`,blur:.018,strength:3},shadow:{color:`rgba(0,0,0,0.5)`,blur:.01,offsetX:0,offsetY:.005}}}]},winningPrizesList:{position:{x:.5,y:.425},align:`center`,rowHeight:.05,rowGap:.06,rowWidth:.72,iconSize:.065,gap:.012,separator:` `,label:{fontSize:.05,color:`#ffffff`,fontFamily:`Oswald`,fontWeight:`400`,textTransform:`uppercase`},prize:{fontSize:.05,color:`#ffd000`,fontFamily:`Oswald`,fontWeight:`600`,textTransform:`uppercase`},separatorStyle:{fontSize:.038,color:`#ffffff`,fontFamily:`Oswald`,fontWeight:`400`},single:{iconSize:.11,boxSize:.175,prefix:`Vous avez trouvé`,highlightColor:`#ffd000`,boxesGap:.04,boxesPosition:{x:.5,y:.35},textPosition:{x:.5,y:.46}}},customImages:[{src:`/popup/custom-image-1.webp`,position:{x:.5,y:.5},size:{width:.5,height:.5,objectFit:`contain`}},{src:`/popup/custom-image-1.webp`,position:{x:.5,y:.5},size:{width:.5,height:.5,objectFit:`contain`}}]},jackpotBadge:{image:`805.webp`,position:{x:.28,y:.23},size:.24,amountAlign:`center`,amountPosition:{x:.5,y:.425},fontSize:.14,color:`#fff`,rotation:-7},images:{front:`bg.webp`,back:`bg-back.webp`,boxBgBeforeScratch:`802.webp`,boxBgAfterScratch:`803.webp`},grid:{texture:`802.webp`,corners:{topLeft:{x:.58,y:.82},topRight:{x:.97,y:.82},bottomRight:{x:.97,y:.11},bottomLeft:{x:.58,y:.11}},borderWidth:.001,borderRadius:.002,padding:0,columns:3,rows:3,linePadding:0},scratchableAreas:[{region:{x:.645,y:.23,w:.11,h:.2}},{region:{x:.775,y:.23,w:.11,h:.2}},{region:{x:.905,y:.23,w:.11,h:.2}},{region:{x:.645,y:.465,w:.11,h:.2}},{region:{x:.775,y:.465,w:.11,h:.2}},{region:{x:.905,y:.465,w:.11,h:.2}},{region:{x:.645,y:.7,w:.11,h:.2}},{region:{x:.775,y:.7,w:.11,h:.2}},{region:{x:.905,y:.7,w:.11,h:.2}}],scratchableAreasAnimations:{"borders-shimmer":{borderWidth:.001,radius:0,opacity:1,offset:0,duration:2.5,repeatEvery:6}},scratchableAreasGlow:{color:`#ffd000`,blur:.005,strength:.5,pulse:{minStrength:.5,maxStrength:1.5,duration:2},radius:0,offset:0},pointerScratchConfig:{0:{brushRadiusFrac:.03}},iconsLabels:{1:{plural:`fers à cheval`},2:{plural:`as de piques`},3:{plural:`lucky seven`},4:{plural:`lingots d'or`},5:{plural:`couronnes`},6:{plural:`diamant rouges`},7:{plural:`diamant argentés`},8:{plural:`diamant bleus`},9:{plural:`champagnes`}}},qr=Object.assign({"/src/assets/images/scratch-card/dark-1/331.webp":On,"/src/assets/images/scratch-card/dark-1/332.webp":kn,"/src/assets/images/scratch-card/dark-1/336.webp":An,"/src/assets/images/scratch-card/dark-1/bg-back.webp":jn,"/src/assets/images/scratch-card/dark-1/bg.webp":Mn,"/src/assets/images/scratch-card/dark-1/custom/1.webp":Nn,"/src/assets/images/scratch-card/dark-1/icons/1.webp":Pn,"/src/assets/images/scratch-card/dark-1/icons/2.webp":Fn,"/src/assets/images/scratch-card/dark-1/icons/3.webp":In,"/src/assets/images/scratch-card/dark-1/icons/4.webp":Ln,"/src/assets/images/scratch-card/dark-1/icons/5.webp":Rn,"/src/assets/images/scratch-card/dark-1/icons/6.webp":zn,"/src/assets/images/scratch-card/dark-1/icons/7.webp":Bn,"/src/assets/images/scratch-card/dark-1/icons/8.webp":Vn,"/src/assets/images/scratch-card/dark-1/icons/9.webp":Hn,"/src/assets/images/scratch-card/dark-1/jackpot.webp":Un,"/src/assets/images/scratch-card/dark-1/popup/button.webp":Wn,"/src/assets/images/scratch-card/dark-1/popup/popup-bg.webp":Gn,"/src/assets/images/scratch-card/desert-1/657.webp":Kn,"/src/assets/images/scratch-card/desert-1/756.webp":qn,"/src/assets/images/scratch-card/desert-1/760.webp":Jn,"/src/assets/images/scratch-card/desert-1/bg-back.webp":Yn,"/src/assets/images/scratch-card/desert-1/bg.webp":Xn,"/src/assets/images/scratch-card/desert-1/icons/1.webp":Zn,"/src/assets/images/scratch-card/desert-1/icons/2.webp":Qn,"/src/assets/images/scratch-card/desert-1/icons/3.webp":$n,"/src/assets/images/scratch-card/desert-1/icons/4.webp":er,"/src/assets/images/scratch-card/desert-1/icons/5.webp":tr,"/src/assets/images/scratch-card/desert-1/icons/6.webp":nr,"/src/assets/images/scratch-card/desert-1/icons/7.webp":rr,"/src/assets/images/scratch-card/desert-1/icons/8.webp":ir,"/src/assets/images/scratch-card/desert-1/icons/9.webp":ar,"/src/assets/images/scratch-card/desert-1/jackpot.webp":or,"/src/assets/images/scratch-card/desert-1/popup/button.webp":sr,"/src/assets/images/scratch-card/desert-1/popup/popup-bg.webp":cr,"/src/assets/images/scratch-card/green-1/903.webp":lr,"/src/assets/images/scratch-card/green-1/904.webp":ur,"/src/assets/images/scratch-card/green-1/905.webp":dr,"/src/assets/images/scratch-card/green-1/bg-back.webp":fr,"/src/assets/images/scratch-card/green-1/bg.webp":pr,"/src/assets/images/scratch-card/green-1/grid-texture.webp":mr,"/src/assets/images/scratch-card/green-1/icons/1.webp":hr,"/src/assets/images/scratch-card/green-1/icons/2.webp":gr,"/src/assets/images/scratch-card/green-1/icons/3.webp":_r,"/src/assets/images/scratch-card/green-1/icons/4.webp":vr,"/src/assets/images/scratch-card/green-1/icons/5.webp":yr,"/src/assets/images/scratch-card/green-1/icons/6.webp":br,"/src/assets/images/scratch-card/green-1/icons/7.webp":xr,"/src/assets/images/scratch-card/green-1/icons/8.webp":Sr,"/src/assets/images/scratch-card/green-1/icons/9.webp":Cr,"/src/assets/images/scratch-card/green-1/popup/button.webp":wr,"/src/assets/images/scratch-card/green-1/popup/popup-bg.webp":Tr,"/src/assets/images/scratch-card/purple-1/802.webp":Er,"/src/assets/images/scratch-card/purple-1/803.webp":Dr,"/src/assets/images/scratch-card/purple-1/805.webp":Or,"/src/assets/images/scratch-card/purple-1/bg-back.webp":kr,"/src/assets/images/scratch-card/purple-1/bg.webp":Ar,"/src/assets/images/scratch-card/purple-1/icons/1.webp":jr,"/src/assets/images/scratch-card/purple-1/icons/2.webp":Mr,"/src/assets/images/scratch-card/purple-1/icons/3.webp":Nr,"/src/assets/images/scratch-card/purple-1/icons/4.webp":Pr,"/src/assets/images/scratch-card/purple-1/icons/5.webp":Fr,"/src/assets/images/scratch-card/purple-1/icons/6.webp":Ir,"/src/assets/images/scratch-card/purple-1/icons/7.webp":Lr,"/src/assets/images/scratch-card/purple-1/icons/8.webp":Rr,"/src/assets/images/scratch-card/purple-1/icons/9.webp":zr,"/src/assets/images/scratch-card/purple-1/popup/button.webp":Br,"/src/assets/images/scratch-card/purple-1/popup/popup-bg.webp":Vr,"/src/assets/images/scratch-card/purple-1/popup-bg.webp":Hr}),Jr=(e,t)=>qr[`/src/assets/images/scratch-card/${e}/${t.replace(/^\//,``)}`]??``,Yr=(e,t)=>qr[`/src/assets/images/scratch-card/${e}/icons/${t}.webp`]??``,Xr=Object.values([Ur,Wr,Gr,Kr]),Zr=Xr.map(e=>e.name);function Qr(e){let t=Xr.find(t=>t.name===e)??Xr[0];return{...t,grid:{...t.grid,texture:Jr(t.name,t.grid.texture)},images:{front:Jr(t.name,t.images.front),back:Jr(t.name,t.images.back),boxBgBeforeScratch:Jr(t.name,t.images.boxBgBeforeScratch),boxBgAfterScratch:Jr(t.name,t.images.boxBgAfterScratch)},jackpotBadge:t.jackpotBadge&&{...t.jackpotBadge,image:Jr(t.name,t.jackpotBadge.image)},rewardPopup:t.rewardPopup&&$r(t.name,t.rewardPopup)}}function $r(e,t){return{...t,backgroundImage:Jr(e,t.backgroundImage),button:{...t.button,buttonImage:Jr(e,t.button.buttonImage)},customImages:t.customImages.map(t=>({...t,src:Jr(e,t.src)}))}}var ei={remToScene:.35,maxTiltDeg:35,resetDurationMs:150,flipDurationMs:750};function ti(e,t){t!==1&&(e.onBeforeCompile=e=>{e.uniforms.uSaturation={value:t},e.fragmentShader=`uniform float uSaturation;
`+e.fragmentShader.replace(`#include <colorspace_fragment>`,`{
          float luma = dot(gl_FragColor.rgb, vec3(0.2126, 0.7152, 0.0722));
          gl_FragColor.rgb = mix(vec3(luma), gl_FragColor.rgb, uSaturation);
        }
        #include <colorspace_fragment>`)})}var ni=.05;function ri(){let e=getComputedStyle(document.documentElement),t=[`--primary-r`,`--primary-g`,`--primary-b`].map(t=>parseFloat(e.getPropertyValue(t)));return t.every(Number.isFinite)?t:null}function ii(e=null,t=ei,n={},r){let a=k(null),o=k(`idle`),s=k(`front`),c=e,l={engine:null,cardGroup:null,cardMesh:null,scratchLayer:null},u=!1;function d(){!u&&l.scratchLayer?.allRegionsComplete()&&(u=!0,n.onAllBoxesScratched?.())}let p=en(),m=Et(l,{state:o,currentFace:s,containerRef:a,config:t,onScratchActive:e=>{c&&p.move(e.x*c.size.width,e.y*c.size.height)},onScratchRelease:()=>{p.stop(),d()}}),h=null,g=()=>n.padEnabled?.()??!0,_=null,y=new U,x=E(),S=k(!1),C=D(()=>x.scheme===`gamepad`&&!S.value),T=e=>l.scratchLayer?.regionAt(y.set(e.x,e.y))??null,O=Pt({regions:()=>l.scratchLayer?.regions??[],aspect:()=>c?c.size.width/c.size.height:1,brush:()=>l.scratchLayer?.brushRadiusFrac(null)??0,enabled:()=>g()&&s.value===`front`,begin:()=>m.beginPadScratch(),scratch:e=>m.padScratchAt(y.set(e.x,e.y)),end:()=>m.endPadScratch(),onMove:()=>A()});function A(){if(!_)return;let e=O.position(),t=!!e&&C.value&&g()&&s.value===`front`&&(o.value===`idle`||o.value===`scratching`);if(t&&!_.shown()){let e=ri();e&&_.setOutline(...e)}let n=t&&e?l.scratchLayer?.brushRadiusFrac(T(e))??0:0;_.show(t?e:null,n),l.engine?.requestRender()}fe([C,o,s,g],A);let ee=0;function j(){let e=performance.now(),t=Math.min(ni,Math.max(0,(e-ee)/1e3));ee=e;let n=w(),r={x:n?.axes[v.x]??0,y:n?.axes[v.y]??0},i=Mt(r);(i.x||i.y)&&(S.value=!1),O.step(r,t)}f(()=>g(),()=>{O.scratching()||j()},{start:()=>{ee=performance.now()}});let M=()=>{re()&&(S.value=!0)},N=()=>{S.value=!0},P=()=>{te()&&(S.value=!1)};function ne(){m.onFrame(),O.scratching()&&j(),h?.onFrame()}function ie(e,i){let{width:a,height:o,depth:s}=i.size,c=t.remToScene,{front:u,back:d,ready:f}=$e(i.images.front,i.images.back,()=>l.engine?.requestRender()),{blur:p,saturation:m}=i.lighting,g=xt(a*c,o*c,s*c,i.cornerRadius*c),v=new Se({color:657930,roughness:.5,metalness:.5}),y=new Se({map:u,roughness:p,metalness:0}),b=new Se({map:d,roughness:p,metalness:0});ti(y,m),ti(b,m);let x=new V(g,[y,v,b]);l.cardMesh=x;let S=ft({faceWidth:a*c,faceHeight:o*c,faceZ:s*c/2,grid:i.grid,onReady:()=>l.engine?.requestRender()});x.add(S.mesh);let C=gt({faceWidth:a*c,faceHeight:o*c,faceZ:s*c/2,badge:i.jackpotBadge,amount:r?.(),onReady:()=>l.engine?.requestRender()});C.mesh&&x.add(C.mesh);let w=lt({faceWidth:a*c,faceHeight:o*c,faceZ:s*c/2,areas:i.scratchableAreas,pointerScratchConfig:i.pointerScratchConfig,boxBgBeforeScratch:i.images.boxBgBeforeScratch,boxBgAfterScratch:i.images.boxBgAfterScratch,iconSize:i.iconSize,scratchableAreaRadius:i.scratchableAreaRadius,onReady:()=>l.engine?.requestRender(),onRegionScratched:e=>h?.excludeRegion(e),onRegionRevealThreshold:e=>n.onBoxRevealThreshold?.(e)});l.scratchLayer=w,x.add(w.revealMesh,w.coatingMesh),w.preloadIcons(Array.from({length:9},(e,t)=>Yr(i.name,t+1))),_=yt({faceWidth:a*c,faceHeight:o*c,faceZ:s*c/2}),x.add(_.group),h=Dn({engine:l.engine,cardMesh:x,faceWidth:a*c,faceHeight:o*c,faceZ:s*c/2,theme:i});let T=new Ke;return T.add(x),l.cardGroup=T,e.add(T),f}function ae(e){let t=c;if(!t)return;let n=Qe(e,{onFrame:ne,beforeRender:e=>l.scratchLayer?.flush(e),lighting:t.lighting});l.engine=n;let r=ie(n.scene,t);n.warmUp(Promise.all([r,l.scratchLayer?.precompile(n.renderer)])),e.style.cursor=`grab`,A(),n.requestRender()}function oe(){p.stop(),m.abort(),O.reset(),_=null,h?.dispose(),h=null,l.scratchLayer?.dispose(),l.engine?.dispose(),l.engine=null,l.cardGroup=null,l.cardMesh=null,l.scratchLayer=null}function F(e){let t=a.value;t&&c?.name!==e&&(c=Qr(e),o.value=`idle`,s.value=`front`,u=!1,oe(),ae(t))}function se(e,t){if(!c)return;let n=Yr(c.name,t);n&&l.scratchLayer?.revealRegionIcon(e,n)}function I(e){let{engine:n,cardMesh:r}=l,i=a.value;if(!n||!r||!i||!c)return null;let o=t.remToScene,s=c.size.width*o,u=c.size.height*o,d=c.size.depth*o/2,f=i.getBoundingClientRect();r.updateMatrixWorld(!0);let p=new G,m=1/0,h=1/0,g=-1/0,_=-1/0;for(let[t,i]of[[-1,-1],[1,-1],[1,1],[-1,1]]){p.set((e.x-.5+t*e.w/2)*s,(e.y-.5+i*e.h/2)*u,d),r.localToWorld(p).project(n.camera);let a=f.left+(p.x+1)/2*f.width,o=f.top+(1-p.y)/2*f.height;m=Math.min(m,a),g=Math.max(g,a),h=Math.min(h,o),_=Math.max(_,o)}return{x:m,y:h,width:g-m,height:_-h}}function L(e){let t=h?.highlightMatchedBoxes(e)??0;return t>0&&b(`scratchcard_bonus`,{overlap:!0}),t}return i(()=>{let e=a.value;e&&(ae(e),e.addEventListener(`pointerdown`,m.onPointerDown),window.addEventListener(`pointermove`,m.onPointerMove),window.addEventListener(`pointerup`,m.onPointerUp),window.addEventListener(`pointercancel`,m.onPointerUp),window.addEventListener(`keydown`,m.onKeyDown),window.addEventListener(`pointermove`,M,{passive:!0}),window.addEventListener(`pointerdown`,N,{capture:!0,passive:!0}),window.addEventListener(`keydown`,P,{capture:!0}))}),de(()=>{a.value?.removeEventListener(`pointerdown`,m.onPointerDown),window.removeEventListener(`pointermove`,m.onPointerMove),window.removeEventListener(`pointerup`,m.onPointerUp),window.removeEventListener(`pointercancel`,m.onPointerUp),window.removeEventListener(`keydown`,m.onKeyDown),window.removeEventListener(`pointermove`,M),window.removeEventListener(`pointerdown`,N,{capture:!0}),window.removeEventListener(`keydown`,P,{capture:!0}),oe(),p.dispose()}),{containerRef:a,state:o,currentFace:s,padDriving:C,flip:m.flip,setTheme:F,revealBox:se,highlightMatchedBoxes:L,projectFaceRect:I}}function ai(e,t={}){let n=e.clientWidth||1,r=e.clientHeight||1,i=n/r,a=i,o=new Ee,s=new ye(-i/2,i/2,.5,-.5,.1,100);s.position.set(0,0,10);let c=new Ge({antialias:!0,alpha:!0});c.setSize(n,r),c.setPixelRatio(Math.min(window.devicePixelRatio,2)),c.outputColorSpace=De,e.appendChild(c.domElement);let l=0,u=!1,d=!1,f=0,p=()=>{l=0,d&&t.onFrame?.(),(u||d)&&(u=!1,c.render(o,s)),d&&m()};function m(){l||=requestAnimationFrame(p)}let h=()=>{u=!0,m()},g=e=>{f=Math.max(0,f+(e?1:-1)),d=f>0,d&&m()},_=new ResizeObserver(()=>{let t=e.clientWidth,n=e.clientHeight;t&&n&&(c.setSize(t,n),h())});_.observe(e);let v=e=>{for(let t of Object.values(e))t instanceof Be&&t.dispose();e.dispose()};return{scene:o,camera:s,popupWidth:a,popupHeight:1,requestRender:h,setContinuous:g,dispose:()=>{l&&cancelAnimationFrame(l),_.disconnect(),o.traverse(e=>{let t=e;t.geometry?.dispose?.();let n=t.material;Array.isArray(n)?n.forEach(v):n&&v(n)}),c.dispose(),c.forceContextLoss(),c.domElement.remove()}}}var oi=1024;function si(e,t){let n=oi,r=Math.round(t/e*n),i=document.createElement(`canvas`);i.width=n,i.height=r;let a=i.getContext(`2d`),o=new We(i);return o.colorSpace=De,{canvas:i,ctx:a,texture:o,W:n,H:r}}function ci(e,t,n,r){let i=new V(new B(t,n),new be({map:e,transparent:!0,depthWrite:!1}));return i.position.z=r,i}function li(e){return new Promise(t=>{if(!e)return t(null);let n=new Image;n.onload=()=>t(n),n.onerror=()=>t(null),n.src=e})}function ui(e,t,n,r,i,a){let o=Math.max(i/t.naturalWidth,a/t.naturalHeight),s=t.naturalWidth*o,c=t.naturalHeight*o;e.save(),e.beginPath(),e.rect(n,r,i,a),e.clip(),e.drawImage(t,n+(i-s)/2,r+(a-c)/2,s,c),e.restore()}function di(e,t,n,r,i,a){let o=Math.min(i/t.naturalWidth,a/t.naturalHeight),s=t.naturalWidth*o,c=t.naturalHeight*o;e.drawImage(t,n+(i-s)/2,r+(a-c)/2,s,c)}var fi=e=>e.replace(/<[^>]*>/g,``);function pi(e){let t=document.fonts;if(!t)return Promise.resolve();let n=new Set(e.map(e=>`${e.fontWeight} 1em ${e.fontFamily}`));return Promise.all([...n].map(e=>t.load(e).catch(()=>void 0)))}var mi=(e,t)=>t===`uppercase`?e.toUpperCase():t===`lowercase`?e.toLowerCase():e;function hi(e,t,n){let r=[],i=/<span\b[^>]*>(.*?)<\/span>|([^<]+)/gis;for(let a=i.exec(e);a;a=i.exec(e))if(a[1]!==void 0){let e=/color\s*:\s*([^;"')]+)/i.exec(a[0]);r.push({text:mi(fi(a[1]),n),color:e?e[1].trim():t})}else a[2]!==void 0&&r.push({text:mi(fi(a[2]),n),color:t});return r.filter(e=>e.text.length>0)}function gi(e,t,n,r,i){let a=t.fontSize*r;e.font=`${t.fontWeight} ${a}px ${t.fontFamily}, sans-serif`,e.textBaseline=`middle`;let o=hi(n,t.color,t.textTransform);if(t.fitToWidth&&!t.arch){let n=r*(1-2*t.fitToWidth.padding),i=o.reduce((t,n)=>t+e.measureText(n.text).width,0);i>n&&i>0&&(a*=n/i,e.font=`${t.fontWeight} ${a}px ${t.fontFamily}, sans-serif`)}let s=t.arch?vi(t,o,r,i):_i(t,o,r,i),c=t.effects;if(c?.reflection&&yi(e,t,s,a,r,i,c.reflection),c?.shadow&&(e.save(),e.shadowColor=c.shadow.color??`rgba(0,0,0,0.5)`,e.shadowBlur=(c.shadow.blur??.01)*r,e.shadowOffsetX=(c.shadow.offsetX??0)*r,e.shadowOffsetY=(c.shadow.offsetY??.006)*r,s(e,`fill`),e.restore()),c?.outerGlow){e.save(),e.shadowColor=c.outerGlow.color??`#ffd000`,e.shadowBlur=(c.outerGlow.blur??.02)*r;let t=Math.max(1,Math.round(c.outerGlow.strength??3));for(let n=0;n<t;n++)s(e,`fill`);e.restore()}if(e.save(),s(e,`fill`),e.restore(),c?.innerGlow){e.save(),e.globalCompositeOperation=`source-atop`,e.strokeStyle=c.innerGlow.color??`#ffffff`,e.shadowColor=c.innerGlow.color??`#ffffff`,e.shadowBlur=(c.innerGlow.blur??.01)*r,e.lineWidth=(c.innerGlow.size??.006)*r;let t=Math.max(1,Math.round(c.innerGlow.strength??2));for(let n=0;n<t;n++)s(e,`stroke`);e.restore()}}function _i(e,t,n,r){let i=e.position.x*n,a=e.position.y*r;return(n,r)=>{n.textAlign=`left`,n.textBaseline=`middle`;let o=t.map(e=>n.measureText(e.text).width),s=o.reduce((e,t)=>e+t,0),c=e.textAlign===`center`?i-s/2:e.textAlign===`right`?i-s:i;for(let e=0;e<t.length;e++)r===`stroke`?n.strokeText(t[e].text,c,a):(n.fillStyle=t[e].color,n.fillText(t[e].text,c,a)),c+=o[e]}}function vi(e,t,n,r){let i=e.arch,a=Math.max(i.radius*n,1),o=i.direction===`up`,s=o?1:-1,c=e.position.x*n,l=e.position.y*r+s*a,u=t.flatMap(e=>[...e.text].map(t=>({ch:t,color:e.color})));return(e,t)=>{e.textAlign=`center`,e.textBaseline=`middle`;let n=u.map(t=>e.measureText(t.ch).width),r=n.reduce((e,t)=>e+t,0);e.save(),e.translate(c,l);let i=-s*r/(2*a);for(let r=0;r<u.length;r++){let c=n[r]/a;i+=s*c/2,e.save(),e.rotate(i),e.translate(0,-s*a),o||e.rotate(Math.PI),t===`stroke`?e.strokeText(u[r].ch,0,0):(e.fillStyle=u[r].color,e.fillText(u[r].ch,0,0)),e.restore(),i+=s*c/2}e.restore()}}function yi(e,t,n,r,i,a,o){let s=o.opacity??.3,c=(o.gap??.01)*i,l=o.length??.6,u=document.createElement(`canvas`);u.width=e.canvas.width,u.height=e.canvas.height;let d=u.getContext(`2d`);d.font=e.font,d.fillStyle=t.color,n(d,`fill`);let f=t.position.y*a+r/2+c,p=document.createElement(`canvas`);p.width=e.canvas.width,p.height=e.canvas.height;let m=p.getContext(`2d`);m.translate(0,2*f),m.scale(1,-1),m.drawImage(u,0,0),m.setTransform(1,0,0,1,0,0),m.globalCompositeOperation=`destination-in`;let h=m.createLinearGradient(0,f,0,f+r*l);h.addColorStop(0,`rgba(0,0,0,${s})`),h.addColorStop(1,`rgba(0,0,0,0)`),m.fillStyle=h,m.fillRect(0,f,i,r*(l+1)),e.drawImage(p,0,0)}function bi(e){let{popupWidth:t,popupHeight:n,z:r,src:i,onReady:a}=e,{ctx:o,texture:s,W:c,H:l}=si(t,n);return li(i).then(e=>{e&&(o.clearRect(0,0,c,l),ui(o,e,0,0,c,l),s.needsUpdate=!0,a())}),{mesh:ci(s,t,n,r),dispose:()=>s.dispose(),texture:s}}function xi(e){let{popupWidth:t,popupHeight:n,z:r,images:i,onReady:a}=e,{ctx:o,texture:s,W:c,H:l}=si(t,n),u=(e,t)=>{let n=t.size.width*c,r=t.size.height*l,i=t.size.objectFit===`cover`?Math.max(n/e.naturalWidth,r/e.naturalHeight):Math.min(n/e.naturalWidth,r/e.naturalHeight),a=e.naturalWidth*i,s=e.naturalHeight*i,u=t.position.x*c,d=t.position.y*l;o.drawImage(e,u-a/2,d-s/2,a,s)};for(let e of i)li(e.src).then(t=>{t&&(u(t,e),s.needsUpdate=!0,a())});return{mesh:ci(s,t,n,r),dispose:()=>s.dispose()}}var Si=(e,t)=>t===`uppercase`?e.toUpperCase():t===`lowercase`?e.toLowerCase():e,Ci=(e,t)=>`${e.fontWeight} ${e.fontSize*t}px ${e.fontFamily}, sans-serif`;function wi(e){let{popupWidth:t,popupHeight:n,z:r,config:i,rows:a,boxBg:o,onReady:s}=e,{ctx:c,texture:l,W:u,H:d}=si(t,n),{position:f,align:p,rowHeight:m,rowGap:h,iconSize:g,gap:_,separator:v,label:y,prize:b}=i,x=i.separatorStyle??y,S=g*u,C=_*u,w=m*u,T=h*u,E=(e,t)=>{c.clearRect(0,0,u,d),c.textBaseline=`middle`,c.textAlign=`left`;let n=i.single??{},r=f.x*u,o=f.y*d,p=S*(n.iconScale??1.35),m=n.boxSize===void 0?p:n.boxSize*u,h=n.iconSize===void 0?p:n.iconSize*u,g=n.boxesGap===void 0?C:n.boxesGap*u,_={...y,fontSize:y.fontSize*1.15},v=Si(a[0].label,_.textTransform),b=n.prefix?Si(n.prefix,_.textTransform)+` `:``,x=_.fontSize*u,w=o-(m+C+x)/2,T=n.boxesPosition?n.boxesPosition.x*u:r,E=n.boxesPosition?n.boxesPosition.y*d:w+m/2,D=n.textPosition?n.textPosition.x*u:r,O=n.textPosition?n.textPosition.y*d:w+m+C+x/2,k=m*3+g*2,A=e[0],ee=T-k/2,j=E-m/2;for(let e=0;e<3;e++){let n=ee+e*(m+g);if(t&&di(c,t,n,j,m,m),A){let e=(m-h)/2;di(c,A,n+e,j+e,h,h)}}c.font=Ci(_,u);let M=c.measureText(b).width,N=D-(M+c.measureText(v).width)/2;c.fillStyle=_.color,c.fillText(b,N,O),N+=M,c.fillStyle=n.highlightColor??_.color,c.fillText(v,N,O),l.needsUpdate=!0,s()},D=(e,t)=>{if(a.length===1){E(e,t);return}c.clearRect(0,0,u,d),c.textBaseline=`middle`,c.textAlign=`left`;let n=a.length*w+Math.max(0,a.length-1)*T,r=f.x*u,o=f.y*d,m=(i.rowWidth??.85)*u,h=p===`center`?r-m/2:p===`right`?r-m:r,g=h+m,_=o-n/2+w/2;for(let t=0;t<a.length;t++){let n=a[t],r=Si(n.label,y.textTransform),i=Si(n.prize,b.textTransform);c.font=Ci(x,u);let o=c.measureText(v).width;c.font=Ci(b,u);let s=c.measureText(i).width,l=e[t];l&&di(c,l,h,_-S/2,S,S),c.font=Ci(y,u),c.fillStyle=y.color,c.fillText(r,h+S+C,_);let d=g-(o+C+s);c.font=Ci(x,u),c.fillStyle=x.color,c.fillText(v,d,_),c.font=Ci(b,u),c.fillStyle=b.color,c.fillText(i,d+o+C,_),_+=w+T}l.needsUpdate=!0,s()};return Promise.all([Promise.all(a.map(e=>li(e.iconSrc))),li(o)]).then(([e,t])=>{D(e,t),pi([y,b,x]).then(()=>D(e,t))}),{mesh:ci(l,t,n,r),dispose:()=>l.dispose()}}function Ti(e){let{popupWidth:t,popupHeight:n,z:r,texts:i,substitute:a,onReady:o}=e,{ctx:s,texture:c,W:l,H:u}=si(t,n),d=()=>{s.clearRect(0,0,l,u);for(let e of i)gi(s,e,a(e.text),l,u);c.needsUpdate=!0,o()};return d(),pi(i).then(d),{mesh:ci(c,t,n,r),dispose:()=>c.dispose()}}function Ei(e){let{popupWidth:t,popupHeight:n,z:r,title:i,substitute:a,onReady:o}=e,{ctx:s,texture:c,W:l,H:u}=si(t,n),d=()=>{s.clearRect(0,0,l,u),gi(s,i,a(i.text),l,u),c.needsUpdate=!0,o()};return d(),pi([i]).then(d),{mesh:ci(c,t,n,r),dispose:()=>c.dispose()}}var Di=8,Oi={duration:8,speed:1,waveCount:4,amplitude:.07,frequency:1.1,phase:.9,thickness:.13,center:.5,borderRadius:0,clipToBackground:!0,colors:[`#ffd000`,`#f6ee89`,`#d0aa45`,`#be9936`],waveOpacity:.35,backgroundColor:`#120d04`,backgroundOpacity:.45};function ki(e){let t=e.length?e:Oi.colors;return Array.from({length:Di},(e,n)=>new Pe(t[n%t.length]))}var Ai=`
  varying vec2 vUv;
  void main() {
    vUv = uv;
    gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
  }
`,ji=`
  precision highp float;
  varying vec2 vUv;

  uniform float uTime;
  uniform int uWaveCount;
  uniform float uAmplitude;
  uniform float uFrequency;
  uniform float uPhase;
  uniform float uThickness;
  uniform float uCenter;
  uniform float uWaveOpacity;
  uniform vec3 uColors[${Di}];
  uniform vec3 uBgColor;
  uniform float uBgOpacity;
  uniform float uAspect;
  uniform float uBorderRadius;
  uniform sampler2D uMask;
  uniform float uUseMask;
  uniform vec2 uMaskScale;

  const float TAU = 6.28318530718;

  void main() {
    float x = vUv.x;
    float y = 1.0 - vUv.y; // 0 = top, matches the config's center convention

    // Premultiplied accumulation: rgb already carries its own alpha weight.
    vec3 color = uBgColor * uBgOpacity;
    float alpha = uBgOpacity;

    float midBand = float(uWaveCount - 1) * 0.5;
    for (int i = 0; i < ${Di}; i++) {
      if (i >= uWaveCount) break;
      float fi = float(i);

      float wave = sin(x * uFrequency * TAU + uTime + fi * uPhase);
      wave += 0.5 * sin(x * uFrequency * TAU * 0.5 - uTime * 0.7 + fi * uPhase);

      float lineY = uCenter + uAmplitude * wave + (fi - midBand) * uThickness * 1.4;
      float band = smoothstep(uThickness, 0.0, abs(y - lineY));
      // Fade toward the horizontal edges for an ethereal, borderless look.
      band *= smoothstep(0.0, 0.18, x) * smoothstep(1.0, 0.82, x);

      float a = band * uWaveOpacity;
      color += uColors[i] * a;
      alpha += a;
    }

    // Round the corners so the aurora matches the popup box (rounded-rect SDF in popup units).
    vec2 pos = vec2(vUv.x * uAspect, vUv.y);
    vec2 halfSize = vec2(uAspect, 1.0) * 0.5;
    float r = min(uBorderRadius * uAspect, min(halfSize.x, halfSize.y));
    vec2 q = abs(pos - halfSize) - halfSize + r;
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
    float mask = 1.0 - smoothstep(-0.004, 0.004, d);
    color *= mask;
    alpha *= mask;

    // Clip to the background art's alpha (its shape); uMaskScale maps an inset waves rect into popup UV.
    if (uUseMask > 0.5) {
      vec2 muv = clamp(0.5 + (vUv - 0.5) * uMaskScale, 0.0, 1.0);
      float m = texture2D(uMask, muv).a;
      color *= m;
      alpha *= m;
    }

    gl_FragColor = vec4(color, clamp(alpha, 0.0, 1.0));
  }
`;function Mi(e){let{width:t,height:n,z:r,config:i,maskTexture:a=null,maskScale:o}=e,s={...Oi,...i},c=s.backgroundColor===`transparent`,l=a&&s.clipToBackground?1:0,u={uTime:{value:0},uWaveCount:{value:Math.min(Math.max(s.waveCount,1),Di)},uAmplitude:{value:s.amplitude},uFrequency:{value:s.frequency},uPhase:{value:s.phase},uThickness:{value:s.thickness},uCenter:{value:s.center},uWaveOpacity:{value:s.waveOpacity},uColors:{value:ki(s.colors)},uBgColor:{value:new Pe(c?`#000000`:s.backgroundColor)},uBgOpacity:{value:c?0:s.backgroundOpacity},uAspect:{value:t/n},uBorderRadius:{value:s.borderRadius},uMask:{value:a},uUseMask:{value:l},uMaskScale:{value:new U(o?.x??1,o?.y??1)}},d=new Oe({uniforms:u,vertexShader:Ai,fragmentShader:ji,transparent:!0,depthWrite:!1}),f=new B(t,n),p=new V(f,d);p.position.z=r;let m=Math.PI*2*s.speed/Math.max(s.duration,.001);return{mesh:p,update:e=>{u.uTime.value=e*m},dispose:()=>{f.dispose(),d.dispose()}}}function Ni(e,t={}){let n=e.clientWidth||1,r=e.clientHeight||1,i=new Ee,a=new we(50,n/r,.1,100);a.position.set(0,0,8);let o=new Ge({antialias:!0,alpha:!0});o.setSize(n,r),o.setPixelRatio(Math.min(window.devicePixelRatio,2)),o.outputColorSpace=De,e.appendChild(o.domElement);let s=0,c=!1,l=!1,u=0,d=()=>{s=0,l&&t.onFrame?.(),(c||l)&&(c=!1,o.render(i,a)),l&&f()};function f(){s||=requestAnimationFrame(d)}let p=()=>{c=!0,f()},m=e=>{u=Math.max(0,u+(e?1:-1)),l=u>0,l&&f()},h=new ResizeObserver(()=>{let t=e.clientWidth,n=e.clientHeight;t&&n&&(a.aspect=t/n,a.updateProjectionMatrix(),o.setSize(t,n),p())});h.observe(e);let g=e=>{for(let t of Object.values(e))t instanceof Be&&t.dispose();e.dispose()};return{scene:i,camera:a,requestRender:p,setContinuous:m,dispose:()=>{s&&cancelAnimationFrame(s),h.disconnect(),i.traverse(e=>{let t=e;t.geometry?.dispose?.();let n=t.material;Array.isArray(n)?n.forEach(g):n&&g(n)}),o.dispose(),o.forceContextLoss(),o.domElement.remove()}}}var Pi={durationMs:2600,count:180,size:.22,spread:7,forward:3.5,upwardBias:2,gravity:9,drag:1.1,spin:9,ribbonRatio:.3,glitterRatio:.3,colors:[`#ffd000`,`#ff4fa3`,`#4fa8ff`,`#39d98a`,`#ffffff`],goldColor:`#ffd000`};function Fi(){let e=document.createElement(`canvas`);e.width=e.height=64;let t=e.getContext(`2d`),n=t.createRadialGradient(32,32,0,32,32,32);n.addColorStop(0,`rgba(255,255,255,1)`),n.addColorStop(.35,`rgba(255,255,255,0.7)`),n.addColorStop(1,`rgba(255,255,255,0)`),t.fillStyle=n,t.fillRect(0,0,64,64);let r=new We(e);return r.colorSpace=De,r}function Ii(e){let t={...Pi,...e.config},n=t.durationMs/1e3,r=new Ke,i=[],a=new B(t.size,t.size),o=new B(t.size*.35,t.size*3),s=new B(t.size*.9,t.size*.9),c=t.colors.map(e=>new be({color:new Pe(e),side:2,transparent:!0})),l=new be({color:new Pe(t.goldColor),side:2,transparent:!0}),u=Fi(),d=new be({map:u,transparent:!0,depthWrite:!1,blending:2}),f=[...c,l,d],p=()=>{let e=Math.random();return e<t.ribbonRatio?`ribbon`:e<t.ribbonRatio+t.glitterRatio?`glitter`:`confetti`};for(let e=0;e<t.count;e++){let n=p(),u=n===`ribbon`?new V(o,l):n===`glitter`?new V(s,d):new V(a,c[e%c.length]);u.position.set((Math.random()-.5)*.6,(Math.random()-.5)*.6,-.5-Math.random()*.5),u.rotation.set(Math.random()*Math.PI,Math.random()*Math.PI,Math.random()*Math.PI);let f=Math.random()*Math.PI*2,m=t.spread*Math.sqrt(Math.random()),h=new G(Math.cos(f)*m,Math.sin(f)*m+t.upwardBias,t.forward*(.3+Math.random()*.7)),g=new G((Math.random()-.5)*2*t.spin,(Math.random()-.5)*2*t.spin,(Math.random()-.5)*2*t.spin);r.add(u),i.push({mesh:u,velocity:h,angular:g,phase:Math.random()*Math.PI*2,kind:n})}return{group:r,durationSec:n,update:(e,r)=>{for(let n of i)n.velocity.y-=t.gravity*e,n.velocity.multiplyScalar(Math.exp(-t.drag*e)),n.mesh.position.addScaledVector(n.velocity,e),n.mesh.rotation.x+=n.angular.x*e,n.mesh.rotation.y+=n.angular.y*e,n.mesh.rotation.z+=n.angular.z*e,n.kind===`glitter`&&n.mesh.scale.setScalar(.7+.3*Math.sin(r*18+n.phase));let a=Math.min(r/n,1),o=a<.66?1:Math.max(0,1-(a-.66)/.34);for(let e of f)e.opacity=o},dispose:()=>{r.clear(),a.dispose(),o.dispose(),s.dispose();for(let e of c)e.dispose();l.dispose(),d.dispose(),u.dispose()}}}function Li(){let e=k(null),t=null,n=null,r=0,i=0;function a(){if(!n)return;let e=performance.now(),t=Math.min((e-i)/1e3,.05);i=e;let a=(e-r)/1e3;n.update(t,a),a>=n.durationSec&&l()}function o(){let n=e.value;n&&!t&&(t=Ni(n,{onFrame:a}))}function s(){n&&t&&t.scene.remove(n.group),n?.dispose(),n=null}function c(e){let a=e?.[`3D-particles-burst`];a&&(o(),t&&(s(),n=Ii({config:a}),t.scene.add(n.group),r=performance.now(),i=r,t.setContinuous(!0)))}function l(){t?.setContinuous(!1),s()}function u(){s(),t?.dispose(),t=null}return de(u),{containerRef:e,play:c,stop:l,dispose:u}}var Ri=`######PRIZE_STR######`,zi=ei.remToScene/Ze*(100/(11.2/9)),Bi=e=>e?{width:e.width*zi,height:e.height*zi}:null,Vi={1:1,2:1,3:1},Hi=(e,t)=>{let n=Bi(e);if(!n)return null;let r=Vi[Math.min(Math.max(t,1),3)];return{width:n.width*r,height:n.height*r}};function Ui(e){let t=k(null),n=k(!1),r=P(null),i=P(null),a=Qr(e);r.value=a.rewardPopup?.button??null,i.value=Bi(a.rewardPopup?.size);let o=null,s=[],c=null,l=0,u=Li();function d(){c&&c.update((performance.now()-l)/1e3)}function f(){if(o){c&&=(o.setContinuous(!1),null);for(let e of s)o.scene.remove(e.mesh),e.dispose();s=[]}}function p(e){let t=a.rewardPopup;if(!o||!t)return;let{popupWidth:n,popupHeight:r}=o,i=()=>o?.requestRender(),u=t=>t.split(Ri).join(e.recap),d=e.wins.map(e=>({iconSrc:Yr(a.name,e.icon),label:`${e.count} ${a.iconsLabels?.[String(e.icon)]?.plural??``}`.trim(),prize:e.prize})),f={popupWidth:n,popupHeight:r,onReady:i},p=bi({...f,z:0,src:t.backgroundImage});s=[p,xi({...f,z:.01,images:t.customImages}),wi({...f,z:.02,config:t.winningPrizesList,rows:d,boxBg:a.images.boxBgAfterScratch}),Ti({...f,z:.03,texts:t.wordings.textsData,substitute:u})],t.wordings.titleData&&s.push(Ei({...f,z:.04,title:t.wordings.titleData,substitute:u}));let m=t.backgroundAnimation?.[`ethereal-waves`];if(m){let e=m.dimensions,i=e?e.width/t.size.width:1,a=e?e.height/t.size.height:1;c=Mi({width:n*i,height:r*a,z:.005,config:m,maskTexture:p.texture,maskScale:{x:i,y:a}}),s.push(c),l=performance.now(),o.setContinuous(!0)}for(let e of s)o.scene.add(e.mesh);o.requestRender()}function m(){let e=t.value;e&&!o&&(o=ai(e,{onFrame:d}))}function h(){f(),o?.dispose(),o=null}function g(e){a=Qr(e),r.value=a.rewardPopup?.button??null,i.value=Bi(a.rewardPopup?.size)}async function _(e){a.rewardPopup&&(i.value=Hi(a.rewardPopup.size,e.wins.length),n.value=!0,await A(),m(),f(),p(e),u.play(a.rewardPopup.onMountedAnimation))}function v(){n.value=!1,f(),u.dispose()}return de(h),{containerRef:t,burstContainerRef:u.containerRef,visible:n,button:r,size:i,show:_,hide:v,setTheme:g}}var Wi=[`src`],Gi={key:0,class:`pointer-events-auto`},Ki=I({__name:`RewardPopup`,props:{theme:{}},emits:[`claim`],setup(e,{expose:n,emit:r}){let i=e,o=r,{containerRef:c,burstContainerRef:l,visible:u,button:f,size:p,show:m,hide:h,setTheme:g}=Ui(i.theme);function v(){C(`close`),o(`claim`)}return n({show:m,hide:h,setTheme:g,visible:u}),(e,n)=>(a(),t(`div`,{class:R([`fixed inset-0 z-30 items-center justify-center pointer-events-none`,L(u)?`flex`:`hidden`])},[T(`div`,{ref_key:`burstContainerRef`,ref:l,class:`absolute inset-0`},null,512),T(`div`,{class:`relative`,style:se({width:`${L(p)?.width??29}rem`,height:`${L(p)?.height??36}rem`,"--popup-w":`${L(p)?.width??29}rem`})},[T(`div`,{ref_key:`containerRef`,ref:c,class:`absolute inset-0`},null,512),L(u)&&L(f)?y((a(),t(`button`,{key:0,type:`button`,class:`absolute z-10 -translate-x-1/2 -translate-y-1/2 pointer-events-auto transition duration-200 ease-smooth hover:scale-[1.02] hover:brightness-[1.15]`,style:se({left:`${L(f).position.x*100}%`,top:`${L(f).position.y*100}%`}),onClick:v},[T(`img`,{src:L(f).buttonImage,class:`h-[3.75rem] w-auto`},null,8,Wi),T(`span`,{class:`absolute inset-0 flex items-center justify-center`,style:se({color:L(f).color,fontFamily:L(f).fontFamily,fontWeight:L(f).fontWeight,fontSize:`calc(var(--popup-w) * ${L(f).fontSize})`,transform:`translate(calc(var(--popup-w) * ${L(f).textOffset?.x??0}), calc(var(--popup-w) * ${L(f).textOffset?.y??0}))`})},ue(L(f).buttonText),5)],4)),[[L(M)]]):_(``,!0),T(`div`,{class:`pointer-events-none absolute left-1/2 mt-4 -translate-x-1/2`,style:se({top:L(f)?`max(100%, calc(${L(f).position.y*100}% + 1.875rem))`:`100%`})},[ie(s,{name:`m-rise`},{default:d(()=>[L(u)?(a(),t(`div`,Gi,[oe(e.$slots,`below`)])):_(``,!0)]),_:3})],4)],4)],2))}}),qi=3e3,Ji=1/15;function Yi(e){let t={width:e.clientWidth||1,height:e.clientHeight||1},n=new Ee,r=new we(32,t.width/t.height,1,2e4),i=new Ge({antialias:!0,alpha:!0,premultipliedAlpha:!0,powerPreference:`high-performance`});i.setClearColor(0,0),i.setPixelRatio(Math.min(window.devicePixelRatio,1.5)),i.setSize(t.width,t.height),i.domElement.style.display=`block`,e.appendChild(i.domElement),i.capabilities.getMaxAnisotropy();let a=1,o=()=>{r.aspect=t.width/t.height,a=t.height/2/Math.tan(32*Math.PI/360),r.position.set(0,0,a),r.near=a*.05,r.far=a*4,r.updateProjectionMatrix()};o();let s=(e,n,r=new G)=>r.set(e-t.width/2,t.height/2-n,0),c=0,l=null,u=null,d=!1,f=()=>{c&&cancelAnimationFrame(c),c=0,l=null,u=null},p=e=>{if(c=0,!u||d)return;let t=document.timeline?.currentTime,a=typeof t==`number`?t:e,o=l===null?0:Math.min(Math.max(0,a-l)/1e3,Ji);l=a;let s=u(o);i.render(n,r),s?c=requestAnimationFrame(p):f()},m=e=>{u=e,c||=requestAnimationFrame(p)},h=()=>{let e=new Set;return n.traverse(t=>{let n=t.material;for(let t of Array.isArray(n)?n:n?[n]:[]){for(let n of Object.values(t))n instanceof Be&&e.add(n);for(let n of Object.values(t.uniforms??{}))n?.value instanceof Be&&e.add(n.value)}}),e},g=()=>new Promise(e=>{let t=i.getContext(),n=t.fenceSync(t.SYNC_GPU_COMMANDS_COMPLETE,0);if(!n)return e();t.flush();let r=()=>{!d&&t.clientWaitSync(n,0,0)===t.TIMEOUT_EXPIRED?requestAnimationFrame(r):(t.deleteSync(n),e())};requestAnimationFrame(r)}),_=async()=>{let e=(async()=>{if(await i.compileAsync(n,r).catch(()=>void 0),!d){for(let e of h())!e.isRenderTargetTexture&&e.image&&i.initTexture(e);if(await g(),!d)for(let e of i.info.programs??[])e.getUniforms()}})();await Promise.race([e,new Promise(e=>window.setTimeout(e,qi))])},v=[],y=()=>{let n=e.clientWidth,r=e.clientHeight;if(n&&r&&(n!==t.width||r!==t.height)){t.width=n,t.height=r,i.setSize(n,r),o();for(let e of v)e()}};return window.addEventListener(`resize`,y,{passive:!0}),{scene:n,camera:r,renderer:i,size:t,restDistance:()=>a,toWorld:s,run:m,stop:f,warmUp:_,onResize:e=>v.push(e),dispose:()=>{d=!0,f(),window.removeEventListener(`resize`,y);let e=h();n.traverse(e=>{let t=e;t.geometry?.dispose?.();let n=t.material;for(let e of Array.isArray(n)?n:n?[n]:[])e.dispose()});for(let t of e)t.dispose();i.dispose(),i.forceContextLoss(),i.domElement.remove()}}}function q(e){return new Oe({transparent:!0,depthTest:!1,depthWrite:!1,blending:5,blendEquation:100,blendSrc:201,blendDst:205,blendEquationAlpha:100,blendSrcAlpha:201,blendDstAlpha:205,...e})}var J={backdrop:0,bokeh:1,panelHalo:2,panel:3,panelContent:4,panelFx:5,tiles:6,amount:7,ribbon:8,button:9,coins:10,bills:11,sparks:12,shockwave:13,glints:14,flare:15,title:16,dust:17},Xi=e=>new Pe().setStyle(e,``),Zi=`
  varying vec2 vUv;
  void main() {
    vUv = uv;
    gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
  }
`,Qi=`
  float hash11(float p) {
    p = fract(p * 0.1031);
    p *= p + 33.33;
    p *= p + p;
    return fract(p);
  }
  float hash21(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
  }
  float vnoise(float x) {
    float i = floor(x);
    float f = fract(x);
    return mix(hash11(i), hash11(i + 1.0), f * f * (3.0 - 2.0 * f));
  }
  // +-half a step of an 8-bit channel: breaks the banding of dark gradients.
  float dither(vec2 p) {
    return (hash21(p) - 0.5) / 255.0;
  }
`,$i=`
  vec3 studioEnv(vec3 r, float sweep) {
    float up = r.y;
    float top = smoothstep(0.15, 0.95, up);
    float horizon = exp(-pow((up - 0.08) * 5.5, 2.0));
    float floorDark = smoothstep(0.05, -0.7, up);
    float az = atan(r.x, max(r.z, 0.001));
    float key = exp(-pow((az - sweep) * 2.6, 2.0)) * smoothstep(-0.35, 0.45, up);
    float fill = exp(-pow((az + 1.1) * 1.8, 2.0)) * 0.35;
    return vec3(0.16 + 0.95 * top + 0.75 * horizon + 1.9 * key + fill - 0.12 * floorDark);
  }
  vec3 goldShade(vec3 n, vec3 v, vec3 gold, float sweep) {
    vec3 r = reflect(-v, n);
    float fres = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 5.0);
    vec3 tint = mix(gold, vec3(1.0, 0.97, 0.9), fres * 0.55);
    return tint * studioEnv(r, sweep);
  }
`,ea=`
  float frameAngle(vec2 iuv, float aspect) {
    vec2 cp = (iuv - 0.5) * vec2(aspect, 1.0);
    return atan(cp.x, cp.y);
  }
  float frameFlow(float ang, vec4 heads) {
    float flow = 0.0;
    for (int k = 0; k < 2; k++) {
      float head = k == 0 ? heads.x : heads.y;
      float level = k == 0 ? heads.z : heads.w;
      // Ahead of the head (d > 0) only its own glow; behind it, the trail.
      float d = (ang - head) * (k == 0 ? 1.0 : -1.0);
      d -= 6.2831853 * floor((d + 3.1415927) / 6.2831853);
      float glow = exp(-d * d / 0.0035);
      flow += (d > 0.0 ? glow : glow + exp(d / 0.5) * 0.4) * level;
    }
    return flow;
  }
`,ta=`
  uniform sampler2D uMap;
  uniform vec4 uCover;
  uniform vec2 uImgSize;
  uniform vec2 uPanelSize;
  uniform float uAlpha;
  uniform float uExposure;
  uniform float uLightFront;
  uniform float uSheen;
  uniform float uSheenAmp;
  uniform vec4 uFrame;
  uniform vec4 uHeads;
  uniform vec2 uHeadDir;
  uniform float uTilt;
  uniform vec4 uWave;
  uniform float uWaveWidth;
  uniform float uChroma;
  uniform vec4 uBurst;
  uniform float uPop;
  uniform vec4 uGlare;
  uniform float uGlareWarmth;
  uniform float uLineLight;
  uniform vec3 uGold;
  uniform vec3 uLight;
  uniform sampler2D uFrameMap;
  uniform vec4 uFrameMapping;
  uniform vec4 uRegalHeads;
  uniform vec4 uRegalLight;
  uniform vec4 uRegalOrn;
  uniform vec4 uRegalGauge;
  uniform vec3 uVelvet;
  uniform vec4 uHeat;
  uniform vec4 uHeatSpot;
  uniform vec3 uDusk;
  varying vec2 vUv;
  ${Qi}
  ${ea}

  float goldMask(vec3 c) {
    float lum = dot(c, vec3(0.2126, 0.7152, 0.0722));
    return clamp((c.r - c.b - 0.1) * 4.0, 0.0, 1.0) * clamp((lum - 0.16) * 3.5, 0.0, 1.0);
  }
  float silverMask(vec3 c) {
    float lum = dot(c, vec3(0.2126, 0.7152, 0.0722));
    return smoothstep(0.5, 0.85, lum) * (1.0 - clamp((c.r - c.b) * 3.0, 0.0, 1.0));
  }
  // A comet at perimeter fraction sh moving along dir: a sharp head and a long tail behind it.
  float comet(float s, float sh, float dir, float per) {
    float ds = (sh - s) * dir;
    ds -= floor(ds + 0.5);
    float px = ds * per;
    return px >= 0.0 ? exp(-px / 150.0) * 0.8 + exp(-px * px / 60.0) : exp(-px * px / 30.0);
  }

  void main() {
    // Shockwave: push the picture outward across a travelling ring.
    vec2 p = (vUv - 0.5) * uPanelSize;
    vec2 dv = p - uWave.xy;
    float dist = length(dv);
    float ring = (dist - uWave.z) / uWaveWidth;
    vec2 dir = dist > 0.001 ? dv / dist : vec2(0.0);
    vec2 push = dir * exp(-ring * ring) * uWave.w;
    vec2 uv = vUv - push / uPanelSize;
  #ifdef HEAT
    // Heat haze (uHeat.x): the picture wavers sideways, more over the hot ground than up in the sky,
    // and hard round a hot spot (uHeatSpot: panel px, radius, strength).
    float hazeT = uHeat.w;
    float overGround = 0.35 + 0.65 * smoothstep(0.75, 0.15, vUv.y);
    float waver = sin(vUv.y * 140.0 - hazeT * 9.0 + sin(vUv.x * 21.0 + hazeT * 1.7) * 1.6) * 0.6
      + sin(vUv.y * 61.0 - hazeT * 5.3 + vUv.x * 9.0) * 0.4;
    float spotD = length(p - uHeatSpot.xy) / max(uHeatSpot.z, 1.0);
    float spot = exp(-spotD * spotD * 2.0) * uHeatSpot.w;
    uv.x += waver * (uHeat.x * overGround * 1.2 + spot * 3.0) / uPanelSize.x;
    uv.y += sin(vUv.x * 90.0 + hazeT * 6.0) * spot * 1.5 / uPanelSize.y;
  #endif
    vec2 img = uv * uCover.xy + uCover.zw;
    vec2 iuv = vec2(img.x, 1.0 - img.y);
    float aspect = uImgSize.x / uImgSize.y;

    vec4 base = texture2D(uMap, img);
    vec3 c = base.rgb;
    if (uChroma > 0.0005) {
      vec2 split = (dir * 0.6 + vec2(0.4, 0.0)) * uChroma / uPanelSize;
      c.r = texture2D(uMap, img + split * uCover.xy).r;
      c.b = texture2D(uMap, img - split * uCover.xy).b;
    }
    float gold = goldMask(c);
    float silver = silverMask(c);

    // Power-on wipe: everything under the front is lit, the front itself glows.
    float lit = 1.0 - smoothstep(uLightFront - 0.22, uLightFront, vUv.y);
    vec3 col = c * mix(0.07, 1.0, lit) * uExposure;
  #ifdef REGAL
    // The art's gold, read from the frame map: within FRAME_DEPTH of its edge it is the frame, further
    // in the ornaments (uRegalOrn: x, y the ornaments' light wave (radius in image heights, level),
    // z their steady glow, w the gilding: 0 dull, 1 polished).
    vec3 fm = texture2D(uFrameMap, img * uFrameMapping.xy + uFrameMapping.zw).rgb;
    float onFrame = 1.0 - smoothstep(30.0, 34.0, fm.r * 64.0);
    float frameGold = gold * onFrame;
    float ornGold = gold * (1.0 - onFrame);
    vec3 warm = mix(uGold, uLight, 0.62);

    // Engraved metal: the art's own shading read as relief, under a warm key light that drifts slowly
    // (uRegalLight: xyz its direction, image space, z toward the viewer; w the highlights' level).
    vec2 tx = 1.0 / uImgSize;
    float hl = dot(texture2D(uMap, img - vec2(tx.x, 0.0)).rgb, vec3(0.333));
    float hr = dot(texture2D(uMap, img + vec2(tx.x, 0.0)).rgb, vec3(0.333));
    float hd = dot(texture2D(uMap, img - vec2(0.0, tx.y)).rgb, vec3(0.333));
    float hu = dot(texture2D(uMap, img + vec2(0.0, tx.y)).rgb, vec3(0.333));
    vec3 relief = normalize(vec3((hl - hr) * 2.4, (hd - hu) * 2.4, 1.0));
    vec3 key = normalize(uRegalLight.xyz);
    float spec = pow(max(dot(relief, normalize(key + vec3(0.0, 0.0, 1.0))), 0.0), 34.0);
    vec3 polished = col * (0.8 + 0.32 * max(dot(relief, key), 0.0));
    // The gauge (uRegalGauge: x how far the frame's two lights have climbed, as the frame angle; y their
    // light; z whether the gold below them is polished): everything under the lights is gilded and lit.
    float ang = frameAngle(iuv, aspect);
    float below = 1.0 - smoothstep(uRegalGauge.x - 0.1, uRegalGauge.x + 0.02, abs(ang));
    float gild = mix(uRegalOrn.w, 1.0, below * uRegalGauge.z);
    col = mix(col, mix(col * vec3(0.46, 0.4, 0.36), polished, gild), gold);
    col += warm * spec * gold * uRegalLight.w * gild * lit;

    // The velvet: deeper toward the edges, as if lit from the front, with a soft sheen across it that
    // follows the tilt.
    float velvet = (1.0 - gold) * smoothstep(0.02, 0.12, min(c.r, c.b) - c.g);
    float fromCentre = length((iuv - vec2(0.5, 0.45)) * vec2(aspect, 1.0));
    col *= mix(1.0, mix(1.0, 0.68, smoothstep(0.18, 0.62, fromCentre)), velvet);
    float sheenBand = exp(-pow((iuv.x * 0.6 + iuv.y * 0.4 - 0.5 - uTilt * 0.5) / 0.3, 2.0));
    col += uVelvet * velvet * sheenBand * 0.06 * lit;

    // Light flowing along the frame, catching its gold and glancing off the velvet beside it.
    float flow = frameFlow(ang, uRegalHeads);
    col += warm * flow * (frameGold * 1.5 + fm.g * 0.16 * (1.0 - gold));
    // The gauge's filled part: the frame glows warm all the way up to the lights.
    col += warm * below * uRegalGauge.y * (frameGold * 0.4 + fm.g * 0.05 * (1.0 - gold));

    // The ornaments light up: a wave spreading from the centre, and a steady glow; with the gauge, each
    // one flares as the lights pass it and keeps a glow below them.
    float r = length((iuv - 0.5) * vec2(aspect, 1.0));
    float ornLight = exp(-pow((r - uRegalOrn.x) / 0.07, 2.0)) * uRegalOrn.y + uRegalOrn.z;
    float passing = exp(-pow((abs(ang) - uRegalGauge.x) / 0.16, 2.0));
    ornLight += (below * 0.2 + passing * 0.7) * uRegalGauge.y;
    col += warm * ornLight * (ornGold * 0.65 + fm.b * 0.07 * (1.0 - gold)) * lit;
  #endif
  #ifdef HEAT
    // Dusk to day (uHeat.y: how much dusk is left): a front grows out of the art's sun (uHeat.z, in
    // image heights); behind it the art in its own light, ahead of it a dark red dusk; the front burns.
    float sunDist = length((iuv - uBurst.xy) * vec2(aspect, 1.0));
    float day = 1.0 - smoothstep(uHeat.z - 0.14, uHeat.z, sunDist);
    vec3 dusk = (c * uDusk * 0.6 + uDusk * 0.05) * mix(0.07, 1.0, lit) * uExposure;
    col = mix(col, dusk, uHeat.y * (1.0 - day));
    col += vec3(1.0, 0.72, 0.32) * exp(-pow((sunDist - uHeat.z) / 0.05, 2.0)) * uHeat.y * 0.5;
  #endif
    float front = vUv.y - uLightFront;
    col += (uGold * gold * 1.6 + uGold * 0.12) * exp(-front * front / 0.0009);
    col += uGold * exp(-front * front / 0.012) * 0.07;

    // Diagonal sheen, caught by the gold and the silver of the art only.
    float axis = (iuv.x * aspect * 0.8 + iuv.y * 0.55) / (aspect * 0.8 + 0.55);
    float band = exp(-pow((axis - uSheen) / 0.03, 2.0)) + 0.35 * exp(-pow((axis - uSheen) / 0.1, 2.0));
    col += mix(uGold, uLight, 0.6) * band * (gold * 1.5 + silver * 0.9) * uSheenAmp;

    // Beams of light sweeping round the art's own sunburst, caught by its rays only: green ones
    // (comic), or the bright warm ones of a sunset (heat).
    if (uBurst.z > 0.001) {
      float rayLum = dot(c, vec3(0.2126, 0.7152, 0.0722));
    #ifdef HEAT
      float catchRay = smoothstep(0.35, 0.75, rayLum) * clamp((c.r - c.b) * 2.0 - 0.3, 0.0, 1.0);
      vec3 beamCol = vec3(1.0, 0.82, 0.45);
    #else
      float catchRay = smoothstep(0.05, 0.2, c.g - max(c.r, c.b)) * smoothstep(0.18, 0.5, rayLum);
      vec3 beamCol = vec3(0.7, 1.0, 0.35);
    #endif
      vec2 bd = (iuv - uBurst.xy) * vec2(aspect, 1.0);
      float beams = pow(0.5 + 0.5 * sin(atan(bd.y, bd.x) * 6.0 - uBurst.w), 6.0);
      col += beamCol * catchRay * beams * uBurst.z * smoothstep(0.02, 0.2, length(bd)) * lit;
    }

    // Lacquer gleam that slides with the tilt.
    float gleam = exp(-pow((axis - 0.5 - uTilt * 0.9) / 0.2, 2.0));
    col += uLight * gleam * (0.03 + gold * 0.05) * lit;

    // Frame comets on the baked gold line.
    vec2 ip = iuv * uImgSize;
    vec2 lt = uFrame.xy * uImgSize;
    vec2 rb = uFrame.zw * uImgSize;
    float fw = rb.x - lt.x;
    float fh = rb.y - lt.y;
    float per = 2.0 * (fw + fh);
    float dT = abs(ip.y - lt.y);
    float dR = abs(ip.x - rb.x);
    float dB = abs(ip.y - rb.y);
    float dL = abs(ip.x - lt.x);
    float dm = min(min(dT, dB), min(dL, dR));
    float s;
    if (dm == dT) s = clamp(ip.x - lt.x, 0.0, fw);
    else if (dm == dR) s = fw + clamp(ip.y - lt.y, 0.0, fh);
    else if (dm == dB) s = fw + fh + clamp(rb.x - ip.x, 0.0, fw);
    else s = 2.0 * fw + fh + clamp(rb.y - ip.y, 0.0, fh);
    s /= per;
    float heads = comet(s, uHeads.x, uHeadDir.x, per) * uHeads.y + comet(s, uHeads.z, uHeadDir.y, per) * uHeads.w;
    float onLine = exp(-dm * dm / 5.0) * (0.35 + gold * 1.8);
    float nearLine = exp(-dm / 7.0) * 0.28;
    col += mix(uGold, uLight, clamp(heads - 0.6, 0.0, 1.0)) * heads * (onLine + nearLine);
    // The whole line lit at once (uLineLight).
    col += mix(uGold, uLight, 0.35) * uLineLight * (onLine + nearLine) * 0.9;

    // A glare spreading from a point (uGlare: panel px, radius, level): the art lit up from there
    // outward, as by an overloading light. Mostly its own colours brightened, so its darks (the ink
    // under the amount) stay dark behind the text; uGlareWarmth adds warm light on top.
    if (uGlare.w > 0.001) {
      float gd = length(p - uGlare.xy) / max(uGlare.z, 1.0);
      float glare = exp(-gd * gd * 1.8) * uGlare.w;
      col = col * (1.0 + glare * 1.3) + mix(uGold, uLight, 0.5) * glare * uGlareWarmth;
    }

    col = mix(col, uLight, clamp(uPop, 0.0, 1.0) * 0.85);
    col += dither(gl_FragCoord.xy);
    float a = base.a * uAlpha;
    // The art writes depth (rain can fall behind the panel): its see-through parts must not.
    if (a < 0.02) discard;
    gl_FragColor = vec4(max(col, 0.0) * a, a);
  }
`;function na(e,t){return{uMap:{value:null},uCover:{value:new K(1,1,0,0)},uImgSize:{value:new U(1,1)},uPanelSize:{value:new U(1,1)},uAlpha:{value:0},uExposure:{value:1},uLightFront:{value:-.3},uSheen:{value:-1},uSheenAmp:{value:0},uFrame:{value:new K(.014,.02,.985,.977)},uHeads:{value:new K(0,0,0,0)},uHeadDir:{value:new U(1,-1)},uTilt:{value:0},uWave:{value:new K(0,0,0,0)},uWaveWidth:{value:24},uChroma:{value:0},uBurst:{value:new K(.5,.5,0,0)},uPop:{value:0},uGlare:{value:new K(0,0,1,0)},uGlareWarmth:{value:.1},uLineLight:{value:0},uGold:{value:e},uLight:{value:t},uFrameMap:{value:null},uFrameMapping:{value:new K(1,1,0,0)},uRegalHeads:{value:new K(0,0,0,0)},uRegalLight:{value:new K(.4,.6,.8,0)},uRegalOrn:{value:new K(0,0,0,1)},uRegalGauge:{value:new K(0,0,0,0)},uVelvet:{value:new Pe(.7,.5,.95)},uHeat:{value:new K(0,0,9,0)},uHeatSpot:{value:new K(0,0,1,0)},uDusk:{value:new Pe(.5,.1,.04)}}}function ra(e,t,n={}){let r=na(e,t);n.regal&&(r.uVelvet.value=n.regal.velvet),n.heat&&(r.uDusk.value=n.heat.dusk);let i=q({uniforms:r,vertexShader:Zi,fragmentShader:ta,defines:n.regal?{REGAL:1}:n.heat?{HEAT:1}:{}});return i.depthWrite=!0,{material:i,uniforms:r}}function ia(e,t,n,r){let i=e/t,a=n/r;if(i>a){let e=a/i;return new K(1,e,0,(1-e)/2)}let o=i/a;return new K(o,1,(1-o)/2,0)}var aa={yaw:4.5,pitch:3.2},oa=e=>1-(1-e)**3,sa=e=>.5-.5*Math.cos(Math.PI*e),ca=()=>({t:-1,duration:1}),la=(e,t)=>e.t<0?-1:(e.t+=t/e.duration,e.t>=1&&(e.t=-1),e.t);function ua(e){let t=new Ke,{material:n,uniforms:r}=ra(e.gold,e.light,e.style),i=new V(new B(1,1),n);i.renderOrder=J.panel,t.add(i);let a={width:1,height:1,at:(e,t,n=new G)=>n.set((e-.5)*a.width,(.5-t)*a.height,0)},o=new G,s=0,c=1,l=1,u=1,d={left:.014,top:.02,right:.985,bottom:.977},f=new F(1,{response:.55,bounce:.22},5e-4),p=new F(0,{response:.6,bounce:.12},.05),m=new F(0,{response:.28,bounce:0},.002),h=new F(0,{response:.9,bounce:0},2e-4),g=new F(0,{response:.9,bounce:0},2e-4),_=new F(1,{response:.5,bounce:0},.002),v=new F(0,{response:.36,bounce:.5},5e-4),y=0,b=0,x=ca(),S=`pair`,C=1,w=ca(),T=1,E=new F(0,{response:1.4,bounce:0},.001),D=new F(1,{response:1.6,bounce:0},.001),O=new F(0,{response:1.2,bounce:0},.001),k=new F(0,{response:.9,bounce:0},.001),A=0,ee=0,j=new F(0,{response:.8,bounce:0},.001),M=new F(0,{response:.35,bounce:0},.001),N=ca(),P=0,te=ca(),ne=ca(),re=1,ie=ca(),ae=`twin`,oe=new F(0,{response:.3,bounce:0},.001),se=ca(),I={x:0,y:0,radius:1,strength:0},L=0,ce=()=>{let e=(d.right-d.left)*l,t=(d.bottom-d.top)*u;return e/2/(2*(e+t))};return{root:t,layout:a,imageToLocal:(e,t,n=new G)=>{let i=r.uCover.value,o=(e-i.z)/i.x,s=(1-t-i.w)/i.y;return a.at(o,1-s,n)},get opacity(){return z.clamp(m.value,0,1)},cover:r.uCover.value,frameHeads:r.uRegalHeads.value,get artAspect(){return l/u},place:(e,t,n)=>{o.copy(e),s?c=t/s:(s=t,a.width=t,a.height=n,i.scale.set(t,n,1),r.uPanelSize.value.set(t,n),r.uCover.value.copy(ia(t,n,l,u)))},setArt:(e,t,n)=>{l=t,u=n,r.uMap.value=e,r.uImgSize.value.set(t,n),r.uCover.value.copy(ia(a.width,a.height,l,u))},setFrame:e=>{d=e,r.uFrame.value.set(e.left,e.top,e.right,e.bottom)},enter:(e=`luxury`)=>{e===`regal`?(f.jump(.955).to(1,{response:.95,bounce:0}),p.jump(-26).to(0,{response:.95,bounce:0}),m.jump(0).to(1,{response:.5,bounce:0}),te.t=-1,r.uLightFront.value=1.3,D.jump(0)):e===`heat`?(f.jump(.9).to(1,{response:.6,bounce:.16}),p.jump(-60).to(0,{response:.6,bounce:.12}),m.jump(0).to(1,{response:.22,bounce:0}),te.t=-1,r.uLightFront.value=1.3,P=1,r.uHeat.value.z=0):e===`comic`?(f.jump(1.16).to(1,{response:.42,bounce:.34}),p.jump(80).to(0,{response:.42,bounce:.3}),m.jump(0).to(1,{response:.1,bounce:0}),v.jump(-.09).to(0),te.t=-1,r.uLightFront.value=1.3):(f.jump(.86).to(1),p.jump(-36).to(0),m.jump(0).to(1))},squash:e=>{v.value+=e},pop:e=>{y=Math.max(y,e)},setBurst:(e,t,n)=>{r.uBurst.value.x=e,r.uBurst.value.y=t,b=n},setGlare:(e,t,n,i,a=.1)=>{r.uGlare.value.set(e,t,n,i),r.uGlareWarmth.value=a},exit:()=>{f.to(.95,{response:.3,bounce:0}),p.to(-14,{response:.3,bounce:0}),m.to(0,{response:.22,bounce:0})},settle:()=>{f.jump(1),p.jump(0),m.jump(1),v.jump(0),te.t=-1,r.uLightFront.value=1.3,N.t=-1,P=0,r.uHeat.value.z=9,D.jump(D.target),E.jump(E.target),O.jump(O.target)},lightUp:e=>{te.t=0,te.duration=e},sheen:(e,t=1)=>{ne.t=0,ne.duration=e,re=t},lap:(e,t)=>{ae=e,ie.t=0,ie.duration=t,r.uHeadDir.value.set(1,e===`twin`?-1:1)},setLineLight:e=>void oe.to(e),wave:(e,t,n,r,i)=>{Object.assign(I,{x:e,y:t,radius:n,strength:i}),se.t=0,se.duration=r},chroma:e=>{L=Math.max(L,e)},sunrise:e=>{N.t=0,N.duration=e},setHaze:e=>void j.to(e),setHeatSpot:(e,t,n,i)=>{r.uHeatSpot.value.x=e,r.uHeatSpot.value.y=t,r.uHeatSpot.value.z=n,M.to(i)},setFrameMap:e=>{r.uFrameMap.value=e.texture,r.uFrameMapping.value.copy(e.mapping)},flowFrame:(e,t=`pair`,n=1)=>{S=t,C=n,x.t=0,x.duration=e},ornamentWave:(e,t=1)=>{T=t,w.t=0,w.duration=e},setFrameGauge:(e,t,n=!0)=>{A=e,k.to(t),ee=+!!n},setOrnamentGlow:e=>void E.to(e),setGilding:e=>void D.to(e),setSpecular:e=>void O.to(e),setExposure:e=>void _.to(e),setTilt:(e,t)=>{h.to(e*aa.yaw),g.to(-t*aa.pitch)},update:(e,n)=>{f.step(e),p.step(e),m.step(e),h.step(e),g.step(e),_.step(e),v.step(e);let i=Math.sin(n*.9)*2.2;t.position.set(o.x,o.y+(p.value+i)*c,0),t.scale.set(f.value*c*(1+v.value),f.value*c*(1-v.value),f.value*c),t.rotation.set(z.degToRad(g.value+Math.sin(n*.6)*.25),z.degToRad(h.value+Math.sin(n*.43+1.2)*.35),0),r.uAlpha.value=z.clamp(m.value,0,1),r.uExposure.value=_.value,r.uTilt.value=h.value/aa.yaw;let a=la(te,e);a>=0&&(r.uLightFront.value=-.3+oa(a)*1.6);let s=la(ne,e);r.uSheen.value=s>=0?-.2+sa(s)*1.4:-1,r.uSheenAmp.value=s>=0?re:0;let l=la(ie,e);if(l>=0){let e=ce(),t=Math.min(1,l/.12)*Math.min(1,(1-l)/.22);if(ae===`twin`){let n=sa(l)*.5;r.uHeads.value.set(e+n,t,e-n+1,t)}else r.uHeads.value.set((e+sa(l))%1,t*.75,0,0)}else r.uHeads.value.set(0,0,0,0);oe.step(e),r.uLineLight.value=Math.max(0,oe.value);let u=la(se,e);u>=0?(r.uWave.value.set(I.x,I.y,oa(u)*I.radius,I.strength*(1-u)*(1-u)),r.uWaveWidth.value=18+u*34):r.uWave.value.w=0,L*=Math.exp(-e/.12),r.uChroma.value=L,y*=Math.exp(-e/.07),r.uPop.value=y,j.step(e),M.step(e);let d=la(N,e);d>=0&&(r.uHeat.value.z=oa(d)*1.5,d>.97&&(P=0)),r.uHeat.value.x=Math.max(0,j.value),r.uHeat.value.y=P,r.uHeat.value.w=n,r.uHeatSpot.value.w=Math.max(0,M.value);let F=la(x,e),R=r.uRegalHeads.value;if(F>=0){let e=Math.min(1,F/.18)*Math.min(1,(1-F)/.3)*C,t=sa(F)*Math.PI*(S===`pair`?1:2);S===`pair`?R.set(t,-t,e,e):R.set(t,0,e,0)}else R.z=0,R.w=0;k.step(e);let le=Math.max(0,k.value);le>.001&&F<0&&R.set(A,-A,le,le),r.uRegalGauge.value.set(A,le,ee,0);let ue=la(w,e);E.step(e),D.step(e),O.step(e),r.uRegalOrn.value.set(ue>=0?oa(ue)*.85:0,ue>=0?Math.sin(Math.PI*Math.min(1,ue*1.4))*T:0,Math.max(0,E.value),z.clamp(D.value,0,1)),r.uRegalLight.value.set(Math.sin(n*.21)*.5+h.value/aa.yaw*.6,.55+Math.cos(n*.16)*.22-g.value/aa.pitch*.4,.8,Math.max(0,O.value)),r.uBurst.value.z=b,r.uBurst.value.w=n*1.1}}}var da=.32,fa=4,pa=10,ma={response:.5,bounce:.14},ha={response:.42,bounce:0},ga=`
  uniform sampler2D uMap;
  uniform float uAlpha;
  uniform float uFlash;
  uniform float uGlow;
  uniform vec3 uGold;
  uniform vec3 uLight;
  varying vec2 vUv;
  void main() {
    float m = ${da.toFixed(3)} / (1.0 + 2.0 * ${da.toFixed(3)});
    vec2 inner = (vUv - m) / (1.0 - 2.0 * m);
    vec4 art = texture2D(uMap, clamp(inner, 0.0, 1.0));
    float inside = step(0.0, inner.x) * step(inner.x, 1.0) * step(0.0, inner.y) * step(inner.y, 1.0);
    art *= inside;
    vec2 q = abs(inner - 0.5) - 0.5;
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);
    float halo = exp(-max(d, 0.0) * 9.0) * (1.0 - inside * 0.6);
    // The flash brightens the art and blooms around it; it never paints the tile white.
    vec3 rgb = art.rgb * art.a * (1.0 + uFlash * 0.6) + uLight * uFlash * art.a * 0.22;
    rgb += mix(uGold, uLight, uFlash * 0.5) * halo * (uGlow + uFlash * 0.8);
    gl_FragColor = vec4(rgb * uAlpha, art.a * uAlpha);
  }
`;function _a(e){let{panel:t}=e,n=new Ke,r=new G,i=new G,a=(t,n)=>{let r={uMap:{value:t},uAlpha:{value:0},uFlash:{value:0},uGlow:{value:0},uGold:{value:e.gold},uLight:{value:e.light}},i=new V(new B(1.6400000000000001,1.6400000000000001),q({uniforms:r,vertexShader:Zi,fragmentShader:ga}));return i.renderOrder=n,i.visible=!1,{mesh:i,uniforms:r}},o=e.tiles.map(({texture:e,slot:t,merge:r=!1})=>{let{mesh:i,uniforms:o}=a(e,J.tiles);return n.add(i),{mesh:i,uniforms:o,ghosts:Array.from({length:fa},(t,r)=>{let i=a(e,J.tiles-.5);n.add(i.mesh);let o={response:.05+r*.035,bounce:0};return{...i,x:new F(0,o),y:new F(0,o),z:new F(0,o)}}),x:new F(0,ma),y:new F(0,ma),z:new F(0,ha),size:new F(1,{response:.45,bounce:.1}),spin:new F(0,{response:.55,bounce:.2},.001),bank:new F(0,{response:.55,bounce:.2},.001),punch:new F(1,{response:.36,bounce:.34},5e-4),slot:t,state:`idle`,flash:0,glow:new F(0,{response:.4,bounce:0},.002),merge:r,alpha:new F(0,{response:.12,bounce:0},.002)}}),s=(e,n)=>(t.root.updateMatrixWorld(),t.root.localToWorld(n.copy(e.slot.local).setZ(pa))),c=(e,t,n)=>{let r=o[e];if(r){r.state=`lifted`,r.x.jump(t.x),r.y.jump(t.y),r.z.jump(0).to(70),r.size.jump(n),r.alpha.jump(1),r.flash=1,r.glow.jump(1.2).to(.75),r.mesh.visible=!0;for(let e of r.ghosts)e.x.jump(t.x),e.y.jump(t.y),e.z.jump(0),e.mesh.visible=!0}},l=e=>{let t=o[e];if(!t||t.state===`landed`)return;t.state===`idle`&&(c(e,s(t,r),t.slot.size),t.alpha.jump(0).to(1),t.flash=0),t.state=`flying`;let n=e%2==0?1:-1;t.y.kick(420),t.z.to(pa).kick(260),t.spin.kick(n*2.6),t.bank.kick(-n*3.2),t.size.to(t.slot.size)},u=(n,i)=>{n.state=`landed`,s(n,r),e.onLand(i,r.clone()),n.flash=.6,n.punch.jump(1.22).to(1),n.glow.to(n.merge?0:.12),n.merge&&n.alpha.to(0),n.spin.jump(0),n.bank.jump(0),t.root.attach(n.mesh),n.mesh.position.copy(n.slot.local).setZ(pa),n.mesh.rotation.set(0,0,0);for(let e of n.ghosts)e.mesh.visible=!1};return{group:n,spawn:c,launch:l,settle:()=>{o.forEach((e,t)=>{e.state!==`landed`&&(e.state===`idle`&&(e.mesh.visible=!0,e.alpha.jump(1)),u(e,t),e.flash=0,e.punch.jump(1))})},update:(e,t)=>{o.forEach((n,r)=>{if(n.state===`idle`)return;if(n.alpha.step(e),n.glow.step(e),n.flash*=Math.exp(-e/.16),n.punch.step(e),n.size.step(e),n.state===`landed`){let e=n.slot.size*n.punch.value;n.mesh.scale.set(e,e,1)}else{n.state===`flying`&&(s(n,i),n.x.to(i.x),n.y.to(i.y)),n.x.step(e),n.y.step(e),n.z.step(e),n.spin.step(e),n.bank.step(e),n.mesh.position.set(n.x.value,n.y.value,n.z.value),n.mesh.rotation.set(0,n.bank.value*.5,n.spin.value*.35);let t=n.size.value*n.punch.value;if(n.mesh.scale.set(t,t,1),n.state===`flying`){let e=n.x.value-n.x.target,t=n.y.value-n.y.target;Math.hypot(e,t)<5&&n.z.value<50&&u(n,r)}}let a=Math.hypot(n.x.velocity,n.y.velocity);n.ghosts.forEach((t,r)=>{t.mesh.visible&&(t.x.to(n.x.value).step(e),t.y.to(n.y.value).step(e),t.z.to(n.z.value).step(e),t.mesh.position.set(t.x.value,t.y.value,t.z.value-1),t.mesh.rotation.copy(n.mesh.rotation),t.mesh.scale.copy(n.mesh.scale),t.uniforms.uAlpha.value=Math.min(1,a/1600)*(.42-r*.09),t.uniforms.uGlow.value=.6)}),n.uniforms.uAlpha.value=z.clamp(n.alpha.value,0,1)*(n.state===`landed`?t:1),n.uniforms.uFlash.value=n.flash,n.uniforms.uGlow.value=Math.max(0,n.glow.value)})},fadeOut:()=>o.forEach(e=>e.alpha.to(0)),count:o.length}}var va=1024,ya=`
  uniform sampler2D uMap;
  uniform float uAlpha;
  uniform float uReveal;
  uniform vec4 uBox;
  uniform float uBrush;
  uniform vec3 uGold;
  uniform vec3 uLight;
  varying vec2 vUv;
  ${Qi}
  void main() {
    vec4 t = texture2D(uMap, vUv);
    // Wipe across the text's own box, left to right: behind a soft gold edge, or (comic) a ragged
    // paint front, like a brush stroke laying it down.
    float x = (vUv.x - uBox.x) / max(uBox.z - uBox.x, 0.001);
    float rag = (hash21(vec2(floor(vUv.y * 140.0), 7.0)) - 0.5) * 0.09 * uBrush;
    float front = uReveal * 1.25 - 0.1 + rag;
    float shown = 1.0 - smoothstep(front - mix(0.12, 0.015, uBrush), front, x);
    float inBand = smoothstep(uBox.y - 0.02, uBox.y, vUv.y) * smoothstep(uBox.w + 0.02, uBox.w, vUv.y);
    float edge = exp(-pow((x - front) / 0.025, 2.0)) * inBand * step(uReveal, 0.999) * (1.0 - uBrush);
    vec3 rgb = t.rgb * shown + mix(uGold, uLight, 0.5) * edge * (0.35 + t.a * 1.4);
    float a = t.a * shown;
    gl_FragColor = vec4(rgb * uAlpha, a * uAlpha);
  }
`;function ba(e){let{panel:t}=e,n=va,r=Math.round(n*(t.layout.height/t.layout.width)),i=document.createElement(`canvas`);i.width=n,i.height=r;let a=i.getContext(`2d`),o=new We(i);o.generateMipmaps=!0,o.minFilter=xe;let s={uMap:{value:o},uAlpha:{value:0},uReveal:{value:0},uBox:{value:new K(0,0,1,1)},uBrush:{value:+!!e.brush},uGold:{value:e.gold},uLight:{value:e.light}},c=new V(new B(1,1),q({uniforms:s,vertexShader:Zi,fragmentShader:ya}));c.renderOrder=J.panelContent,c.scale.set(t.layout.width,t.layout.height,1),t.root.add(c);let l=e.z??4,u=new F(0,{response:.45,bounce:.1},.05),d=new F(0,{response:.2,bounce:0},.002),f=-1,p=.35,m=new G,h=()=>{a.clearRect(0,0,n,r);let i=e.draw(a,n,r);i&&(s.uBox.value.set(i.x0/n,1-i.y1/r,i.x1/n,1-i.y0/r),m.set(((i.x0+i.x1)/2/n-.5)*t.layout.width,(.5-(i.y0+i.y1)/2/r)*t.layout.height,0)),o.needsUpdate=!0};return h(),{mesh:c,centre:m,repaint:h,reveal:(e=.35)=>{f=0,p=e,u.jump(-8).to(0),d.to(1)},hide:()=>void d.to(0),settle:()=>{f=-1,s.uReveal.value=1,u.jump(0),d.jump(1)},update:(e,t)=>{u.step(e),d.step(e),f>=0&&(f=Math.min(1,f+e/p),s.uReveal.value=f,f>=1&&(f=-1)),c.position.set(0,u.value,l),s.uAlpha.value=z.clamp(d.value,0,1)*t}}}var xa=`
  uniform sampler2D uMap;
  uniform float uAlpha;
  uniform float uBright;
  uniform float uSheen;
  uniform vec3 uLight;
  varying vec2 vUv;
  void main() {
    vec4 t = texture2D(uMap, vUv);
    float band = exp(-pow((vUv.x + vUv.y * 0.25 - uSheen) / 0.06, 2.0));
    vec3 rgb = t.rgb * uBright + uLight * band * 0.55 * t.a;
    gl_FragColor = vec4(rgb * t.a * uAlpha, t.a * uAlpha);
  }
`;function Sa(e){let t={uMap:{value:e.texture},uAlpha:{value:0},uBright:{value:1},uSheen:{value:-1},uLight:{value:e.light}},n=new V(new B(1,1),q({uniforms:t,vertexShader:Zi,fragmentShader:xa}));n.renderOrder=J.button,e.panel.root.add(n);let r=new F(.8,{response:.42,bounce:.26},5e-4),i=new F(-16,{response:.45,bounce:.15},.05),a=new F(0,{response:.22,bounce:0},.002),o=new F(1,{response:.2,bounce:0},.002),s=new F(1,{response:.25,bounce:.2},5e-4),c=!1,l=-1,u=0;return{mesh:n,get shown(){return c},show:(e=!1)=>{c=!0,e?(r.jump(1),i.jump(0),a.jump(1)):(r.jump(.8).to(1),i.jump(-16).to(0),a.to(1)),l=0,u=4.5},setHover:e=>{o.to(e?1.16:1),s.to(e?1.035:1)},press:()=>{s.jump(.96).to(1)},update:(d,f)=>{r.step(d),i.step(d),a.step(d),o.step(d),s.step(d);let p=r.value*s.value;n.position.set(e.centre.x,e.centre.y+i.value,7),n.scale.set(e.width*p,e.height*p,1),t.uAlpha.value=c?z.clamp(a.value,0,1)*f:0,t.uBright.value=o.value,c&&(u-=d,u<=0&&(l=0,u=5)),l>=0&&(l+=d/.7,t.uSheen.value=-.3+l*1.8,l>=1&&(l=-1,t.uSheen.value=-1))}}}var Ca=.28,wa=.78,Ta=.25,Ea=.2,Da=.8,Oa=.25,ka=.28,Aa=9,ja=.55,Ma=.4,Na=.6,Pa=60,Fa=1.08,Ia=-.12,La=.3,Ra=.47,za=.14,Ba=.22,Va=.5,Ha=5,Ua=.6,Wa=24,Ga=70,Ka=70,qa=.6,Ja=.75,Ya=1.6,Xa=-.25,Za=1.35,Qa=`
  varying vec2 vUv;
  void main() {
    vUv = uv;
    gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
  }
`,$a=`
  uniform sampler2D uMap;
  uniform float uAlpha;
  uniform float uGlow;
  uniform float uFlash;
  uniform float uWhite;
  uniform float uRim;
  uniform float uSheen;
  uniform float uHeart;
  uniform float uDissolve;
  uniform float uClip;
  uniform float uCrumble;
  uniform vec3 uSand;
  uniform vec3 uGold;
  uniform vec3 uLight;
  varying vec2 vUv;
  ${Qi}
  
  float vnoise2(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    float a = mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x);
    float b = mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x);
    return mix(a, b, u.y);
  }

  void main() {
    float m = ${Ca.toFixed(3)} / (1.0 + 2.0 * ${Ca.toFixed(3)});
    vec2 uv = gl_FrontFacing ? vUv : vec2(1.0 - vUv.x, vUv.y);
    vec2 inner = (uv - m) / (1.0 - 2.0 * m);
    vec4 art = texture2D(uMap, clamp(inner, 0.0, 1.0));
    float inside = step(0.0, inner.x) * step(inner.x, 1.0) * step(0.0, inner.y) * step(inner.y, 1.0);
    art *= inside;
    float r = length(inner - 0.5);
    float halo = exp(-max(r - 0.38, 0.0) * 11.0) * (1.0 - art.a * 0.7);
    // The halo goes from gold to white-hot with uRim.
    vec3 haloColor = mix(mix(uGold, uLight, 0.3), vec3(1.0), uRim);
    vec3 rgb = art.rgb * art.a * (1.0 + uFlash * 0.8);
    // A band of light crossing it diagonally (uSheen: its place; off the face below 0 or above 1).
    float band = exp(-pow(((inner.x + 1.0 - inner.y) * 0.5 - uSheen) / 0.08, 2.0));
    rgb += vec3(1.0) * band * 0.5 * art.a;
    // Light gathering in its heart (uHeart 0..1), where it starts to turn to gold dust.
    rgb += mix(uGold, uLight, 0.5) * exp(-r * r / (0.004 + 0.03 * uHeart)) * uHeart * art.a;
    rgb = mix(rgb, vec3(art.a), clamp(uWhite, 0.0, 1.0));
    vec3 light = haloColor * halo * uGlow;
    float keep = 1.0;
    // Turning to gold dust (uDissolve 0..1): an opening spreads from its heart along an uneven front,
    // the wax crumbling there into fine glowing specks and warming just ahead; the halo goes with it.
    if (uDissolve > 0.0) {
      float n = vnoise2(inner * 5.0) * 0.65 + vnoise2(inner * 11.0 + 3.7) * 0.35;
      float front = ${Xa.toFixed(3)} + uDissolve * ${Za.toFixed(3)};
      float level = r * ${Ya.toFixed(3)} + (n - 0.5) * 0.45 * smoothstep(0.0, 0.15, r) - front;
      level += (vnoise2(inner * 70.0) - 0.5) * 0.28 * exp(-abs(level) / 0.05);
      keep = smoothstep(0.0, 0.015, level);
      rgb += uGold * exp(-max(level, 0.0) / 0.08) * 0.45 * art.a;
      float rim = exp(-pow(level / 0.03, 2.0));
      float core = exp(-pow(level / 0.01, 2.0));
      light = light * (1.0 - smoothstep(0.2, 0.9, uDissolve)) + (uGold * 0.9 * rim + uLight * 0.25 * core) * art.a;
    }
    // Crumbling into sand as the wind takes it (uCrumble 0..1): a ragged front sweeps across from its
    // windward (left) side, turning it to sand just ahead and breaking it up into grains there.
    if (uCrumble > 0.0) {
      float front = -0.15 + uCrumble * 1.3;
      float level = inner.x - front + (vnoise2(inner * vec2(3.0, 9.0) + 1.7) - 0.5) * 0.22;
      level += (vnoise2(inner * 70.0) - 0.5) * 0.24 * exp(-abs(level) / 0.05);
      keep = smoothstep(0.0, 0.012, level);
      rgb = mix(rgb, uSand * art.a, exp(-max(level, 0.0) / 0.06) * 0.85);
      light *= 1.0 - smoothstep(0.1, 0.8, uCrumble);
    }
    // Dropping into the line of light it rests on (eclipse): nothing of it shows below the line (uClip:
    // the line's height in its art, 0 its bottom edge).
    float slot = smoothstep(uClip - 0.004, uClip + 0.004, inner.y);
    gl_FragColor = vec4((rgb * keep + light) * uAlpha * slot, art.a * keep * uAlpha * slot);
  }
`,eo=`
  uniform sampler2D uMap;
  uniform float uLine;
  uniform float uHalf;
  uniform float uReflect;
  uniform float uSize;
  uniform float uSink;
  uniform float uFlare;
  uniform vec3 uGold;
  uniform vec3 uLight;
  varying vec2 vUv;
  vec4 artAt(vec2 p) {
    float inside = step(0.0, p.x) * step(p.x, 1.0) * step(0.0, p.y) * step(p.y, 1.0);
    vec4 art = texture2D(uMap, clamp(p, 0.0, 1.0)) * inside;
    return vec4(art.rgb * art.a, art.a);
  }
  void main() {
    // Medallion sizes from the middle of the line: along it, and up from it.
    float u = (vUv.x - 0.5) * ${Ha.toFixed(3)};
    float v = vUv.y * ${1.2.toFixed(3)} - ${Ua.toFixed(3)};
    float px = v * uSize;
    float along = pow(1.0 - smoothstep(0.0, max(uHalf, 0.001), abs(u)), 1.5);
    float core = exp(-pow(px / 1.2, 2.0));
    float haze = exp(-pow(px / 9.0, 2.0)) * 0.6;
    vec3 rgb = mix(uGold, uLight, core * 0.7) * (core + haze) * along * uLine;
    // The reflection: the medallion upside down under the line (what is left of it above the line), soft.
    if (v < 0.0 && uReflect > 0.001) {
      vec2 p = vec2(u + 0.5, uSink - v);
      vec4 a = artAt(p) * 0.4
        + (artAt(p + vec2(0.012, 0.008)) + artAt(p - vec2(0.012, 0.008)) + artAt(p + vec2(-0.012, 0.016)) + artAt(p + vec2(0.012, 0.016))) * 0.15;
      rgb += mix(a.rgb, uGold * a.a, 0.5) * exp(v / 0.12) * uReflect;
    }
    // As it swallows the medallion: a long, fine streak along the line, like an anamorphic flare, and a
    // soft light spilling up out of it across the medallion's width.
    if (uFlare > 0.001) {
      float ends = 1.0 - smoothstep(${(Ha*.3).toFixed(3)}, ${(Ha*.5).toFixed(3)}, abs(u));
      float streak = exp(-pow(px / 0.8, 2.0)) * exp(-abs(u) / 1.1) * ends;
      float spill = step(0.0, v) * exp(-v / 0.22) * (1.0 - smoothstep(0.3, 0.55, abs(u)));
      rgb += mix(uGold, uLight, 0.6) * (streak * 1.6 + spill * 0.5) * uFlare;
    }
    gl_FragColor = vec4(rgb, 0.0);
  }
`,to=`
  uniform float uT;
  attribute vec4 aShard;
  varying vec2 vUv;
  void main() {
    vUv = uv;
    vec2 centre = aShard.xy;
    float spin = (aShard.w - 0.5) * 10.0 * uT;
    vec2 local = position.xy - centre;
    local = vec2(local.x * cos(spin) - local.y * sin(spin), local.x * sin(spin) + local.y * cos(spin)) * (1.0 - 0.35 * uT);
    vec2 dir = vec2(cos(aShard.z), sin(aShard.z));
    vec2 p = centre + local + dir * (1.5 + aShard.w * 1.3) * uT - vec2(0.0, 1.6 * uT * uT);
    gl_Position = projectionMatrix * modelViewMatrix * vec4(p, aShard.w * 0.2 * uT, 1.0);
  }
`,no=`
  uniform sampler2D uMap;
  uniform float uFade;
  varying vec2 vUv;
  void main() {
    float m = ${Ca.toFixed(3)} / (1.0 + 2.0 * ${Ca.toFixed(3)});
    vec2 inner = (vUv - m) / (1.0 - 2.0 * m);
    float inside = step(0.0, inner.x) * step(inner.x, 1.0) * step(0.0, inner.y) * step(inner.y, 1.0);
    vec4 art = texture2D(uMap, clamp(inner, 0.0, 1.0)) * inside;
    gl_FragColor = vec4(art.rgb * art.a * uFade, art.a * uFade);
  }
`,ro=(e,t)=>e+Math.random()*(t-e),io=e=>Math.min(1,Math.max(0,e));function ao(){let e=.5,t=new U(ro(-.05,.05),ro(-.05,.05)),n=Array.from({length:Aa},(e,t)=>t/Aa*Math.PI*2+ro(-.17,.17)),r=n=>{let r=Math.cos(n),i=Math.sin(n),a=r>1e-6?(e-t.x)/r:r<-1e-6?(-.5-t.x)/r:1/0,o=i>1e-6?(e-t.y)/i:i<-1e-6?(-.5-t.y)/i:1/0,s=Math.min(a,o);return new U(t.x+r*s,t.y+i*s)},i=[new U(e,e),new U(-.5,e),new U(-.5,-.5),new U(e,-.5)].map(e=>({p:e,angle:Math.atan2(e.y-t.y,e.x-t.x)})),a=[],o=[],s=[],c=e=>[(e.x+wa)/(2*wa),(e.y+wa)/(2*wa)];for(let e=0;e<Aa;e++){let l=n[e],u=e===8?n[0]+Math.PI*2:n[e+1],d=i.map(({p:e,angle:t})=>({p:e,angle:t<l?t+Math.PI*2:t})).filter(({angle:e})=>e>l&&e<u).sort((e,t)=>e.angle-t.angle).map(({p:e})=>e),f=[r(l),...d,r(u)],p=f.reduce((e,t)=>e.add(t),t.clone()).divideScalar(f.length+1),m=Math.atan2(p.y-t.y,p.x-t.x)+ro(-.25,.25),h=Math.random();for(let e=0;e<f.length-1;e++)for(let n of[t,f[e],f[e+1]])a.push(n.x,n.y,0),o.push(...c(n)),s.push(p.x,p.y,m,h)}let l=new Ae;return l.setAttribute(`position`,new ke(a,3)),l.setAttribute(`uv`,new ke(o,2)),l.setAttribute(`aShard`,new ke(s,4)),l}function oo(e){let t=e.motion===`meteor`,n=e.motion===`wax`,r=e.motion===`eclipse`,i=e.motion===`sand`,a={uMap:{value:e.texture},uAlpha:{value:0},uGlow:{value:0},uFlash:{value:0},uWhite:{value:0},uRim:{value:0},uSheen:{value:-1},uHeart:{value:0},uDissolve:{value:0},uClip:{value:-10},uCrumble:{value:0},uSand:{value:e.sand??e.gold},uGold:{value:e.gold},uLight:{value:e.light}},o=new V(new B(2*wa,2*wa),q({uniforms:a,vertexShader:Qa,fragmentShader:$a,side:2}));o.renderOrder=J.amount+.5,o.scale.setScalar(.001);let s={uMap:{value:e.texture},uT:{value:0},uFade:{value:0}},c=new V(t?ao():new Ae,q({uniforms:s,vertexShader:to,fragmentShader:no,side:2}));c.renderOrder=J.amount+.5,c.frustumCulled=!1,c.scale.setScalar(.001),c.visible=t;let l=-1,u={uMap:{value:e.texture},uLine:{value:0},uHalf:{value:0},uReflect:{value:0},uSize:{value:e.size},uSink:{value:0},uFlare:{value:0},uGold:{value:e.gold},uLight:{value:e.light}},d=new V(new B(1,1),q({uniforms:u,vertexShader:Qa,fragmentShader:eo}));d.renderOrder=J.amount-.25,d.scale.setScalar(.001),d.visible=r;let f=new F(0,{response:.45,bounce:0},.001),p=new F(0,{response:.6,bounce:0},.001),m=new F(0,{response:.6,bounce:0},.001),h=-1,g=new F(0,{response:.7,bounce:.1}),_=new F(0,{response:.7,bounce:.1}),v=new F(0,{response:.5,bounce:0}),y=new F(100,{response:.6,bounce:.1}),b=new F(0,{response:.15,bounce:0},.002),x=new F(0,{response:.4,bounce:0},.002),S=new F(0,{response:.6,bounce:0},.001),C=0,w=0,T=`hidden`,E=new G,D=new F(1,{response:.3,bounce:.4},5e-4),O=new F(1,{response:.3,bounce:.4},5e-4),k=new F(0,{response:.22,bounce:.3},5e-4),A=new F(1,{response:.3,bounce:0},5e-4),ee=new F(0,{response:.45,bounce:0},5e-4),j=new F(0,{response:.45,bounce:0},5e-4),M=0,N=0,P=.6,te=0,ne=0,re=0,ie=0,ae=0,oe=0,se=0,I=0,L=new G,ce=new G,R=new G,le=0,ue=new G,de=()=>(e.panel.root.updateMatrixWorld(),e.panel.root.localToWorld(E.copy(e.slot).setZ(40))),fe=e=>{a.uSheen.value=e>=0&&e<=1?-.3+e*1.6:-1},pe=()=>{T=`landed`;let t=de();g.jump(t.x),_.jump(t.y),y.jump(e.size),k.to(0),ae=M,n?(v.to(t.z),A.to(1,{response:.45,bounce:.35}),x.to(.6)):r?(v.to(t.z),A.to(1,{response:.5,bounce:0}),ee.to(0,{response:.5,bounce:0}),j.to(0,{response:.5,bounce:0}),x.to(.5),f.to(.55),p.to(.85),m.to(.25)):i?(v.to(t.z),A.to(1,{response:.4,bounce:.3}),x.to(.5)):(v.jump(t.z),D.jump(1.4).to(1),O.jump(.65).to(1),x.to(.7),se=.45,I=.6),e.onLand?.(t.clone())},me=t=>{switch(T){case`coil`:{let t=1-(1-io(M/Ta))**2;D.to(1+.14*t),O.to(1-.22*t),x.to(.5+.9*t),oe=2.5*t,I=.4*t,M>=Ta&&(T=`rocket`,oe=0,L.set(g.value,_.value,v.value),D.jump(.7).to(.8),O.jump(1.5).to(1.3),e.onLaunch?.(L.clone()));break}case`rocket`:{let t=io((M-Ta)/Ea),n=e.viewport.height/2+y.value;g.jump(L.x),_.jump(L.y+(n-L.y)*t*t),t>=1&&(T=`away`,b.jump(0));break}case`away`:if(M>=Da){T=`falling`;let t=de();ce.set(t.x+e.viewport.width*ka,e.viewport.height/2+e.size*.7,0),g.jump(ce.x),_.jump(ce.y),v.jump(0),y.jump(e.size*.55),b.jump(1),x.jump(1.5),I=.7,D.jump(.86),O.jump(1.2),k.jump(Math.atan2(ce.x-t.x,ce.y-t.y)*.4)}break;case`falling`:{let t=io((M-Da)/Oa),n=t*t,r=de();g.jump(ce.x+(r.x-ce.x)*n),_.jump(ce.y+(r.y-ce.y)*n),v.jump(r.z*n),y.jump(e.size*(.55+.6*n)),t>=1&&pe();break}case`landed`:{let e=de();g.to(e.x),_.to(e.y);let n=(M-ae)%.55;A.jump(1+.05*Math.exp(-(((n-.1)/.07)**2))),I+=(.15-I)*Math.min(1,t*3);break}case`charging`:{N+=t;let e=io(N/P);if(oe=8*e*e,A.to(1+.15*e),I=.15+.85*e,a.uRim.value=e,e>.85){let t=(e-.85)/.15;D.to(1+.1*t),O.to(1-.16*t)}break}}},he=t=>{switch(T){case`lift`:fe(M/.38),M>=Ma&&(T=`glide`,R.set(g.value,_.value,v.value),le=y.value,ue.copy(R),fe(-1));break;case`glide`:{let n=io((M-Ma)/Na),r=n*n*n*(n*(n*6-15)+10),i=de(),a=(R.x+i.x)/2,o=Math.max(R.y,i.y)+Pa,s=1-r,c=s*s*R.x+2*s*r*a+r*r*i.x,l=s*s*R.y+2*s*r*o+r*r*i.y,u=t>0?(c-ue.x)/t:0;ue.set(c,l,0),g.jump(c),_.jump(l),v.jump(R.z+(i.z+30-R.z)*r),y.jump(le+(e.size-le)*r),k.to(Math.max(-.1,Math.min(.1,-u/3e3))),n>=1&&pe();break}case`landed`:{let e=de();g.to(e.x),_.to(e.y),fe((M-ae-.15)/.45);break}case`charging`:{N+=t;let e=io(N/P);a.uHeart.value=e*e,I=.3*e,A.to(1+.04*e),fe((e-.15)/.7);break}case`dissolving`:{te+=t;let e=io(te/Ja);a.uDissolve.value=1-(1-e)**1.6,a.uHeart.value=Math.max(0,1-e*3),I*=Math.exp(-t/.3),e>=1&&(T=`hidden`,o.visible=!1);break}}},ge=t=>{switch(T){case`lift`:fe((M-.04)/.36000000000000004),M>=Ma&&(T=`glide`,R.set(g.value,_.value,v.value),le=y.value,fe(-1),ee.to(0,{response:.6,bounce:0}),j.to(0,{response:.6,bounce:0}),A.to(1,{response:.6,bounce:0}));break;case`glide`:{let t=io((M-Ma)/Na),n=t*t*t*(t*(t*6-15)+10),r=de();g.jump(R.x+(r.x-R.x)*n),_.jump(R.y+(r.y-R.y)*n),v.jump(R.z+(r.z-R.z)*n),y.jump(le+(e.size-le)*n),t>=1&&pe();break}case`landed`:{let e=de();g.to(e.x),_.to(e.y),fe((M-ae-.1)/.7);break}case`charging`:{N+=t;let e=io(N/P);f.to(.55+.6*e**1.3),p.to(.85+.55*e),m.to(.25+.45*e),I=.12*e,fe(-1);break}case`dropping`:{ne+=t;let n=de(),r;r=ne<za?-.08*Math.sin(ne/za*Math.PI/2):-.08+1.1300000000000001*io((ne-za)/Ba)**2.2,_.jump(n.y-r*e.size),ie=Math.max(0,r),ne>=.36&&(T=`hidden`,o.visible=!1);break}}},_e=(t,n)=>{switch(T){case`lift`:M>=Ma&&(T=`glide`,R.set(g.value,_.value,v.value),le=y.value);break;case`glide`:{let t=io((M-Ma)/Na),r=t*t*t*(t*(t*6-15)+10),i=de(),a=(R.x+i.x)/2+Ga,o=Math.max(R.y,i.y)+Ka,s=1-r;g.jump(s*s*R.x+2*s*r*a+r*r*i.x),_.jump(s*s*R.y+2*s*r*o+r*r*i.y+Math.sin(n*11)*3*s),v.jump(R.z+(i.z-R.z)*r),y.jump(le+(e.size-le)*r),k.to((-.1+Math.sin(n*13)*.05)*s),t>=1&&pe();break}case`landed`:{let e=de();g.to(e.x),_.to(e.y);break}case`charging`:{N+=t;let e=io(N/P),r=.6+.4*Math.sin(n*7.3)*Math.sin(n*3.1+1.2);oe=(.5+2.5*e*e)*r,k.to(-.05*e);break}case`crumbling`:{re+=t;let e=io(re/qa);a.uCrumble.value=e**1.2,oe=1.5*(1-e),e>=1&&(T=`hidden`,o.visible=!1);break}}},ve=(i,s)=>{M+=i,t?me(i):n?he(i):r?ge(i):_e(i,s),g.step(i),_.step(i),v.step(i),y.step(i),b.step(i),x.step(i),D.step(i),O.step(i),k.step(i),A.step(i),ee.step(i),j.step(i),se*=Math.exp(-i/.1);let c=oe*(Math.sin(s*97)*.6+Math.sin(s*151+1.3)*.4),l=oe*(Math.sin(s*83+.7)*.6+Math.sin(s*139+2.1)*.4);o.position.set(g.value+c,_.value+l,v.value),o.rotation.set(ee.value,j.value,k.value);let u=y.value*A.value;o.scale.set(u*D.value,u*O.value,u),a.uAlpha.value=io(b.value),a.uGlow.value=Math.max(0,x.value),a.uFlash.value=I,a.uWhite.value=se,a.uClip.value=T===`dropping`?(de().y-Va*e.size-(o.position.y-o.scale.y/2))/o.scale.y:-10},ye=e=>{if(l<0)return;l+=e;let t=l/ja;s.uT.value=l,s.uFade.value=Math.max(0,1-t*t),t>=1&&(l=-1,s.uFade.value=0,c.scale.setScalar(.001))},be=()=>{h=-1,f.jump(0),p.jump(0),m.jump(0),u.uLine.value=0,u.uReflect.value=0,d.scale.setScalar(.001)},xe=t=>{if(!r)return;let n=0;if(h>=0&&(h+=t,n=h<.24?0:h<.36?z.smoothstep(h,.24,.36):Math.exp(-(h-.36)/.25),h>.6&&f.to(0,{response:.5,bounce:0}),h>.6&&f.value<.004)){be();return}if(f.step(t),p.step(t),m.step(t),u.uLine.value=Math.max(0,f.value)+1.4*n,u.uHalf.value=Math.max(0,p.value)+.8*n,u.uReflect.value=Math.max(0,m.value),u.uSink.value=ie,u.uFlare.value=n,u.uLine.value<=.001&&u.uReflect.value<=.001)return;let i=e.size,a=de(),s=a.y-Va*i;d.position.set(a.x,s+0*i,o.position.z-1),d.scale.set(Ha*i,1.2*i,1)};return{mesh:o,shards:c,shelf:d,slotSize:e.size,get streaking(){return T===`rocket`||T===`falling`},get gliding(){return T===`glide`},get windborne(){return i&&(T===`lift`||T===`glide`)},get settled(){return T===`landed`||T===`charging`},get chargeLevel(){return T===`charging`?io(N/P):0},get dissolveFront(){if(T!==`dissolving`)return null;let e=Xa+a.uDissolve.value*Za;return Math.max(0,e)/Ya*o.scale.z},get position(){return o.position},get currentSize(){return o.scale.z},get edgeRadius(){return Ra*o.scale.z},get lineCentre(){let t=de();return new G(t.x,t.y-Va*e.size,o.position.z)},get crumbleFront(){if(T!==`crumbling`)return null;let e=-.15+a.uCrumble.value*1.3-.5,t=Math.sqrt(Math.max(0,.2304-e*e))*o.scale.y;return{x:o.position.x+e*o.scale.x,y:o.position.y,z:o.position.z,half:t}},spawn:(e,s)=>{o.visible=!0,g.jump(e.x),_.jump(e.y),y.jump(s),b.jump(1),t||n||r||i?(T=t?`coil`:`lift`,M=0,v.jump(0),x.jump(.4),D.jump(1),O.jump(1),k.jump(0),A.jump(1),ee.jump(0),j.jump(0),oe=0,se=0,I=0,a.uRim.value=0,a.uHeart.value=0,a.uDissolve.value=0,a.uClip.value=-10,a.uCrumble.value=0,ie=0,be(),fe(-1),(n||r||i)&&(v.to(90),A.to(Fa,{response:.45,bounce:0}),x.to(n?.7:.5)),r&&(ee.to(Ia,{response:.45,bounce:0}),j.to(La,{response:.45,bounce:0})),i&&(_.to(e.y+Wa),k.to(-.1,{response:.4,bounce:.2}))):(T=`lifted`,v.jump(0).to(90),x.jump(1.2).to(.6),w=1,C=0,S.jump(0))},launch:()=>{T===`hidden`||t||n||r||i||(T=`flying`,_.kick(300),y.to(e.size),S.to(1.1))},charge:(e=.6)=>{if(t||n||r||i){if((T===`falling`||T===`away`||T===`rocket`||T===`coil`||T===`lift`||T===`glide`)&&(b.jump(1),pe()),T!==`landed`)return;T=`charging`,N=0,P=Math.max(e,.1),x.to(t?2.2:n?1.4:r?.8:.6,{response:.9,bounce:0})}else S.to(9,{response:.9,bounce:0}),x.to(1.6,{response:.9,bounce:0})},burst:()=>{if(T!==`hidden`){if(t)c.position.copy(o.position),c.rotation.copy(o.rotation),c.scale.copy(o.scale),l=0,s.uT.value=0,s.uFade.value=1,T=`hidden`,o.visible=!1,oe=0;else if(n){if(T===`dissolving`)return;T=`dissolving`,te=0,b.jump(1),fe(-1),v.to(v.value+40,{response:.9,bounce:0}),A.to(A.value*1.05,{response:.9,bounce:0})}else if(r){if(T===`dropping`)return;T!==`landed`&&T!==`charging`&&pe(),T=`dropping`,ne=0,h=0,b.jump(1),fe(-1),oe=0,A.to(1,{response:.3,bounce:0}),x.to(0,{response:.3,bounce:0})}else if(i){if(T===`crumbling`)return;T!==`landed`&&T!==`charging`&&pe(),T=`crumbling`,re=0,b.jump(1),g.to(g.value+24,{response:.6,bounce:0}),k.to(-.12),x.to(0,{response:.4,bounce:0})}else T=`burst`,w=1.4,y.to(y.value*1.5,{response:.3,bounce:0}),b.to(0,{response:.22,bounce:0}),x.to(0,{response:.3,bounce:0})}},hide:()=>{T=`hidden`,o.visible=!1,l=-1,s.uFade.value=0,c.scale.setScalar(.001),be()},update:(e,s)=>{if(ye(e),xe(e),T!==`hidden`){if(t||n||r||i)ve(e,s);else{if(T===`flying`){let e=de();g.to(e.x),_.to(e.y),v.to(e.z)}g.step(e),_.step(e),v.step(e),y.step(e),b.step(e),x.step(e),S.step(e),w*=Math.exp(-e/.2),C+=S.value*e,o.position.set(g.value,_.value+Math.sin(s*2)*4,v.value),o.rotation.set(0,C,0),o.scale.setScalar(y.value),a.uAlpha.value=io(b.value),a.uGlow.value=Math.max(0,x.value),a.uFlash.value=w,T===`burst`&&b.value<.01&&(T=`hidden`,o.visible=!1)}}}}}var so=14,co=`
  attribute vec2 aCenter;
  attribute vec4 aCell;
  attribute vec4 aRoll;
  uniform vec2 uQuad;
  varying vec2 vLocal;
  varying vec4 vCell;
  varying vec4 vRoll;
  varying float vX;
  void main() {
    vLocal = uv;
    vCell = aCell;
    vRoll = aRoll;
    vec2 corner = (uv - 0.5) * uQuad;
    vX = aCenter.x + corner.x;
    gl_Position = projectionMatrix * modelViewMatrix * vec4(aCenter + corner, 0.0, 1.0);
  }
`,lo=`
  uniform sampler2D uAtlas;
  uniform vec4 uDigits[10];
  uniform float uAlpha;
  uniform float uGlow;
  uniform vec3 uGlowColor;
  uniform vec3 uFillLow;
  uniform vec3 uFillHigh;
  uniform vec3 uLight;
  uniform float uSheen;
  uniform float uSheenAmp;
  uniform float uShadowDrop;
  uniform float uBacking;
  uniform vec3 uBackingColor;
  uniform float uHeat;
  varying vec2 vLocal;
  varying vec4 vCell;
  varying vec4 vRoll;
  varying float vX;
  ${Qi}

  // Texture gradients, taken once in uniform control flow: every cell has the same size, so the
  // reel's branches and loop can all sample with them.
  vec2 gradX;
  vec2 gradY;

  vec3 cell(vec4 rect, vec2 p) {
    return textureGrad(uAtlas, mix(rect.xy, rect.zw, clamp(p, 0.0, 1.0)), gradX, gradY).rgb;
  }
  vec3 reel(float value, vec2 p) {
    float f = fract(value);
    float y = p.y - f;
    float digit = floor(value);
    if (y < 0.0) {
      y += 1.0;
      digit += 1.0;
    }
    return cell(uDigits[int(mod(digit, 10.0))], vec2(p.x, y));
  }
  vec3 glyph(vec2 p) {
    vec3 result;
    if (vRoll.w < 0.5) {
      result = cell(vCell, p);
    } else if (vRoll.y < 0.01) {
      result = reel(vRoll.x, p);
    } else {
      // A vertical streak: the strip averaged over a window that widens with the speed, the taps
      // jittered per pixel so the steps between them dissolve into a smooth blur.
      float span = min(vRoll.y, 1.0) * 0.85;
      float jitter = hash21(gl_FragCoord.xy) - 0.5;
      vec3 sum = vec3(0.0);
      for (int i = 0; i < 12; i++) {
        float o = ((float(i) + 0.5 + jitter) / 12.0 - 0.5) * span;
        sum += reel(vRoll.x + o, p);
      }
      result = sum / 12.0;
    }
    return result;
  }

  void main() {
    vec2 span = uDigits[0].zw - uDigits[0].xy;
    gradX = dFdx(vLocal) * span;
    gradY = dFdy(vLocal) * span;
    vec3 s = glyph(vLocal);
    vec3 sh = glyph(vLocal + vec2(0.0, uShadowDrop));
    // A streaking reel spreads its ink: give it back some density.
    float fill = min(1.0, s.r * (1.0 + vRoll.y * 0.7));
    float slope = dFdy(s.g) * 9.0;
    float top = clamp(-slope, 0.0, 1.0);
    float bottom = clamp(slope, 0.0, 1.0);
    vec3 fillCol = mix(uFillLow, uFillHigh, smoothstep(0.25, 0.75, vLocal.y));
    fillCol *= 1.0 + top * 0.45 - bottom * 0.22;
    float band = exp(-pow((vX + vLocal.y * 40.0 - uSheen) / 26.0, 2.0));
    fillCol += uLight * band * uSheenAmp;
    // White-hot (uHeat): the fill and its glow burn toward white.
    fillCol = mix(fillCol, uLight * 1.2, uHeat * 0.85);
    vec3 glowCol = mix(uGlowColor, uLight, uHeat * 0.6);
    // The reel window: a scrolling strip fades out at the drum's top and bottom edges.
    float rolling = clamp(vRoll.y * 3.0 + abs(fract(vRoll.x + 0.5) - 0.5) * 6.0, 0.0, 1.0) * vRoll.w;
    float drum = mix(1.0, smoothstep(0.0, 0.14, vLocal.y) * smoothstep(1.0, 0.86, vLocal.y), rolling);
    float shadow = sh.b * 0.55 * (1.0 - fill);
    // A dark halo hugging the digits, so they read over a bright sky.
    float halo = s.b * uBacking * (1.0 - fill);
    vec3 rgb = fillCol * fill + glowCol * s.b * uGlow * (1.0 - fill * 0.55) + uBackingColor * halo;
    float a = fill + max(shadow, halo);
    float k = uAlpha * vRoll.z * drum;
    gl_FragColor = vec4(rgb * k, clamp(a, 0.0, 1.0) * k);
  }
`;function uo(e){let{text:t,atlas:n}=e,r=[...t],i=e.fontPx/n.fontPx,a=e=>n.cells.get(e)?.advance??n.fontPx*.3,o=r.reduce((e,t)=>e+a(t),0)*i,s=o>e.maxWidth?i*e.maxWidth/o:i,c=Math.min(o,e.maxWidth),l=r.map((e,t)=>({ch:e,i:t})).filter(({ch:e})=>e.trim()&&n.cells.has(e)),u=Math.max(l.length,1),d=new Float32Array(u*2),f=new Float32Array(u*4),p=new Float32Array(u*4),m=[],h=[],g=-c/2;for(let e of r)h.push(g),g+=a(e)*s;let _=e=>r.slice(e+1).filter(e=>/\d/.test(e)).length;l.forEach(({ch:e,i:t},r)=>{d[r*2]=h[t]+a(e)*s/2;let i=n.cells.get(e).uv;f.set([i.x,i.y,i.z,i.w],r*4);let o=/\d/.test(e);p.set([o?Number(e):0,0,1,+!!o],r*4),o&&m.push({instance:r,place:_(t)})});let v=new he,y=new B(1,1);v.index=y.index,v.setAttribute(`position`,y.getAttribute(`position`)),v.setAttribute(`uv`,y.getAttribute(`uv`)),v.setAttribute(`aCenter`,new H(d,2)),v.setAttribute(`aCell`,new H(f,4));let b=new H(p,4);b.setUsage(W),v.setAttribute(`aRoll`,b),v.instanceCount=l.length;let x=Array.from({length:10},(e,t)=>n.cells.get(String(t))?.uv??new K),S={uAtlas:{value:n.texture},uDigits:{value:x},uQuad:{value:new U(n.cellW*s,n.cellH*s)},uAlpha:{value:0},uGlow:{value:1},uGlowColor:{value:e.glowColor},uFillLow:{value:e.fillLow},uFillHigh:{value:e.fillHigh},uLight:{value:e.light},uSheen:{value:-9999},uSheenAmp:{value:0},uShadowDrop:{value:n.fontPx*.06/n.cellH},uBacking:{value:e.backing?.strength??0},uBackingColor:{value:e.backing?.color??new Pe(0,0,0)},uHeat:{value:0}},C=new V(v,q({uniforms:S,vertexShader:co,fragmentShader:lo}));C.frustumCulled=!1,C.renderOrder=J.amount;let w=new Ke;w.add(C);let T=new F(1,{response:.42,bounce:.32},5e-4),E=new F(.5,{response:.5,bounce:0},.002),D=new F(1,{response:.35,bounce:0},5e-4),O=0,k=0,A=-1,ee=.8,j=!1;return{group:w,width:c,counts:m.length>0,show:()=>{j=!0},hide:()=>{j=!1},setValue:(e,t)=>{let n=Math.floor(Math.max(e,0)),r=Math.max(e,0)-n,i=Math.abs(t);for(let{instance:t,place:a}of m){let o=10**a,s=Math.floor(n/o)%10,c=a===0||n%o===o-1,l=i/o>so,u=c&&!l?r:0,d=a===0?1:z.clamp(e-(o-1),0,1);p[t*4]=s+u,p[t*4+1]=l?.16:u>0?Math.min(.5,i/so*.5):0,p[t*4+2]=d}b.needsUpdate=!0},land:()=>{for(let{instance:e}of m)p[e*4]=Number(t[l[e].i]),p[e*4+1]=0,p[e*4+2]=1;b.needsUpdate=!0},punch:e=>{T.jump(1+e).to(1),T.kick(-e*2)},setGlow:(e,t=0)=>{E.to(e),t&&(E.value+=t)},setLift:e=>void D.to(e),setTremble:e=>{O=e},setHeat:e=>{S.uHeat.value=e},setBacking:t=>{let n=e.backing?.strength??0;S.uBacking.value=n+(1-n)*z.clamp(t,0,1)},sheen:e=>{A=0,ee=e},update:(e,t)=>{if(T.step(e),E.step(e),D.step(e),w.scale.setScalar(T.value*D.value),k+=e,C.position.set(O*(Math.sin(k*97)*.6+Math.sin(k*151+1.3)*.4),O*(Math.sin(k*83+.7)*.6+Math.sin(k*139+2.1)*.4),0),S.uAlpha.value=j?t:0,S.uGlow.value=Math.max(0,E.value),A>=0){A+=e/ee;let t=-c/2-120,n=c/2+120;S.uSheen.value=t+(n-t)*A,S.uSheenAmp.value=Math.sin(Math.PI*Math.min(A,1))*.9,A>=1&&(A=-1,S.uSheenAmp.value=0)}}}}var fo=.035,po=1.32,mo=.032,ho=1.75,go={response:.3,bounce:0},_o={response:.14,bounce:0},vo=`
  attribute vec4 aCell;
  attribute vec2 aOffset;
  attribute vec3 aAnim;
  uniform vec2 uQuad;
  uniform float uSpread;
  varying vec2 vUv;
  varying vec2 vLocal;
  varying float vAlpha;
  varying float vX;
  void main() {
    vLocal = uv;
    vUv = mix(aCell.xy, aCell.zw, uv);
    vec2 corner = (uv - 0.5) * uQuad * aAnim.x;
    vec2 p = vec2(aOffset.x * uSpread, aOffset.y + aAnim.z) + corner;
    vX = p.x;
    vAlpha = aAnim.y;
    gl_Position = projectionMatrix * modelViewMatrix * vec4(p, 0.0, 1.0);
  }
`,yo=`
  uniform sampler2D uAtlas;
  uniform vec2 uTexel;
  uniform float uAlpha;
  uniform float uSweep;
  uniform float uSheen;
  uniform float uGlow;
  uniform vec3 uGold;
  uniform vec3 uDeep;
  uniform vec3 uLight;
  uniform vec3 uOutline;
  varying vec2 vUv;
  varying vec2 vLocal;
  varying float vAlpha;
  varying float vX;
  ${$i}
  void main() {
    vec3 s = texture2D(uAtlas, vUv).rgb;
    float fill = s.r;
    float hL = texture2D(uAtlas, vUv - vec2(uTexel.x, 0.0)).g;
    float hR = texture2D(uAtlas, vUv + vec2(uTexel.x, 0.0)).g;
    float hD = texture2D(uAtlas, vUv - vec2(0.0, uTexel.y)).g;
    float hU = texture2D(uAtlas, vUv + vec2(0.0, uTexel.y)).g;
    vec3 n = normalize(vec3((hL - hR) * 5.0, (hD - hU) * 5.0, 1.0));
    vec3 metal = goldShade(n, vec3(0.0, 0.0, 1.0), uGold, uSweep);
    vec3 face = mix(uDeep * 0.8, uGold * 1.2, smoothstep(0.25, 0.78, vLocal.y));
    vec3 col = mix(face, metal, 0.78);
    col += uLight * exp(-pow((vX - uSheen) / 46.0, 2.0)) * 0.85;
    float outline = clamp(s.b * 2.6 - fill, 0.0, 1.0) * 0.9;
    float shadow = texture2D(uAtlas, vUv + vec2(0.0, uTexel.y * 7.0)).b * 0.65;
    float edge = max(outline, shadow) * (1.0 - fill);
    vec3 rgb = col * fill + uOutline * edge + uGold * s.b * uGlow * (1.0 - fill);
    float a = fill + edge;
    float k = vAlpha * uAlpha;
    gl_FragColor = vec4(rgb * k, clamp(a, 0.0, 1.0) * k);
  }
`,bo=`
  uniform float uAlpha;
  uniform float uGrow;
  uniform float uFlip;
  uniform vec3 uGold;
  uniform vec3 uLight;
  varying vec2 vUv;
  void main() {
    float x = uFlip > 0.5 ? 1.0 - vUv.x : vUv.x;
    float y = (vUv.y - 0.5) * 2.0;
    float shown = step(x, uGrow);
    float line = exp(-y * y * 60.0) * (1.0 - smoothstep(0.55, 0.95, x)) * smoothstep(0.0, 0.04, x);
    vec2 dq = vec2((x - 0.9) * 9.0, y);
    float diamond = 1.0 - smoothstep(0.75, 0.95, abs(dq.x) + abs(dq.y));
    float a = max(line, diamond) * shown;
    gl_FragColor = vec4(mix(uGold, uLight, 0.25) * a * uAlpha, a * uAlpha);
  }
`;function xo(e){let{atlas:t,panel:n}=e,r=new Ke;n.root.add(r);let i=e.fontPx/t.fontPx,a=e.entrance===`grace`,o=e.tracking??fo,s=a?.055:mo,c=a?1.1:ho,l=a?26:46,u=e.titles.map(n=>{let l=[...n].filter(e=>e.trim()&&t.cells.has(e)),u=new Float32Array(l.length*2),d=new Float32Array(l.length*4),f=new Float32Array(l.length*3),p=[...n],m=[],h=0;p.forEach(e=>{m.push(h),h+=(t.cells.get(e)?.advance??t.fontPx*.3)+t.fontPx*o});let g=(h-t.fontPx*o)*i,_=0;p.forEach((e,n)=>{if(!e.trim()||!t.cells.has(e))return;let r=t.cells.get(e);u[_*2]=(m[n]+r.advance/2)*i-g/2,u[_*2+1]=0,d.set([r.uv.x,r.uv.y,r.uv.z,r.uv.w],_*4),_++});let v=new he,y=new B(1,1);v.index=y.index,v.setAttribute(`position`,y.getAttribute(`position`)),v.setAttribute(`uv`,y.getAttribute(`uv`)),v.setAttribute(`aOffset`,new H(u,2)),v.setAttribute(`aCell`,new H(d,4));let b=new H(f,3).setUsage(W);v.setAttribute(`aAnim`,b),v.instanceCount=l.length;let x={uAtlas:{value:t.texture},uTexel:{value:new U(1.6/t.texture.image.width,1.6/t.texture.image.height)},uQuad:{value:new U(t.cellW*i,t.cellH*i)},uSpread:{value:1},uAlpha:{value:0},uSweep:{value:-.8},uSheen:{value:-9999},uGlow:{value:.3},uGold:{value:e.gold},uDeep:{value:e.deep},uLight:{value:e.light},uOutline:{value:e.outline}},S=new V(v,q({uniforms:x,vertexShader:vo,fragmentShader:yo}));return S.frustumCulled=!1,S.renderOrder=J.title,S.visible=!1,r.add(S),{mesh:S,anim:f,animAttr:b,letters:l.map((e,t)=>({scale:new F(c,a?{response:.7,bounce:0}:{response:.34,bounce:.24},5e-4),alpha:new F(0,{response:a?.45:.1,bounce:0},.002),drop:new F(60,a?{response:.75,bounce:0}:{response:.34,bounce:.2},.05),delay:t*s})),width:g,uniforms:x,state:`hidden`,t:0,mini:!1}}),d=new F(0,{response:.6,bounce:.06},5e-4),f=new G(0,30,160),p=e.ribbonFontPx/e.fontPx,m=null,h=[0,1].map(t=>{let r={uAlpha:{value:0},uGrow:{value:0},uFlip:{value:+(t===0)},uGold:{value:e.gold},uLight:{value:e.light}},i=new V(new B(1,1),q({uniforms:r,vertexShader:Zi,fragmentShader:bo}));return i.renderOrder=J.ribbon,n.root.add(i),{mesh:i,uniforms:r}}),g=new F(0,{response:.5,bounce:0},.002);return{group:r,slam:(e,t)=>{let n=u[e];if(!n)return;m&&m!==n&&m.state!==`hidden`&&(m.state=`dissolve`),m=n,n.state=`slam`,n.mini=t===`mini`;let r=a&&n.mini?.02:s;n.letters.forEach((e,t)=>e.delay=t*r),n.t=0,n.mesh.visible=!0,n.mesh.scale.setScalar(t===`mini`?.62:1);for(let e of n.letters)e.scale.jump(t===`mini`?c*.9:c),e.alpha.jump(0),e.drop.jump(l);n.uniforms.uSheen.value=-n.width/2-200},dissolve:()=>{m&&m.state===`slam`&&(m.state=`dissolve`)},settle:()=>{m&&(m.state=`ribbon`,d.to(1))},bigPose:f,rest:e=>{u.forEach((t,n)=>{n!==e&&(t.state=`hidden`,t.mesh.visible=!1)});let t=u[e];if(t){m=t,t.state=`ribbon`,t.mesh.visible=!0,t.t=.25;for(let e of t.letters)e.scale.jump(1),e.alpha.jump(1),e.drop.jump(0);d.jump(1),g.jump(1)}},update:(t,n,r)=>{d.step(t),g.step(t);for(let i of u){if(i.state===`hidden`)continue;i.t+=t;let o=!1;if(i.letters.forEach((e,n)=>{i.t>=e.delay&&(i.state===`dissolve`?(e.alpha.to(0,{response:a?.32:.16,bounce:0}),e.scale.to(a?1.05:1.15,{response:a?.5:.3,bounce:0})):a&&i.mini?(e.scale.to(1,go),e.alpha.to(1,_o),e.drop.to(0,go)):(e.scale.to(1),e.alpha.to(1),e.drop.to(0))),e.scale.step(t),e.alpha.step(t),e.drop.step(t),i.anim[n*3]=e.scale.value,i.anim[n*3+1]=z.clamp(e.alpha.value,0,1),i.anim[n*3+2]=e.drop.value,e.alpha.value>.01&&(o=!0)}),i.animAttr.needsUpdate=!0,i.state===`dissolve`&&!o&&i.t>.3){i.state=`hidden`,i.mesh.visible=!1;continue}let s=(i.t-.25)%3.4;if(i.uniforms.uSheen.value=-i.width/2-160+s*(i.width+320)*1.4,i.uniforms.uSweep.value=-.9+Math.sin(n*.5)*.5,i.uniforms.uAlpha.value=r,i===m&&i.state===`ribbon`){let t=d.value,n=z.lerp(1,p,t);i.mesh.position.lerpVectors(f,e.ribbon,t),i.mesh.scale.setScalar(n),i.uniforms.uSpread.value=z.lerp(1,po,t),i.uniforms.uGlow.value=z.lerp(.3,.2,t),t>.85&&g.to(1)}else i.state===`slam`&&i.mesh.position.copy(f)}let i=(m?.width??0)*p*po,o=e.ribbonMaxWidth?(e.ribbonMaxWidth-i)/2-14:1/0,s=Math.max(24,Math.min(Math.max(60,i*.55),o));h.forEach(({mesh:t,uniforms:n},a)=>{let o=a===0?-1:1;t.position.set(e.ribbon.x+o*(i/2+14+s/2),e.ribbon.y,e.ribbon.z),t.scale.set(s,14,1),n.uGrow.value=g.value,n.uAlpha.value=r*Math.min(1,g.value*3)})}}}var So=140,Co=`
  attribute vec4 aStar;
  attribute vec2 aSpin;
  varying vec2 vQuad;
  varying float vAlpha;
  void main() {
    vQuad = (uv - 0.5) * 2.0;
    vAlpha = aSpin.y;
    float c = cos(aSpin.x);
    float s = sin(aSpin.x);
    vec2 q = vQuad * aStar.w;
    vec2 corner = vec2(q.x * c - q.y * s, q.x * s + q.y * c);
    vec4 vp = modelViewMatrix * vec4(aStar.xyz, 1.0);
    gl_Position = projectionMatrix * vec4(vp.xy + corner, vp.z, 1.0);
    if (aSpin.y <= 0.001) gl_Position = vec4(2.0, 2.0, 2.0, 1.0);
  }
`,wo=`
  float star5(vec2 p, float r, float rf) {
    const vec2 k1 = vec2(0.809016994375, -0.587785252292);
    const vec2 k2 = vec2(-0.809016994375, -0.587785252292);
    p.x = abs(p.x);
    p -= 2.0 * max(dot(k1, p), 0.0) * k1;
    p -= 2.0 * max(dot(k2, p), 0.0) * k2;
    p.x = abs(p.x);
    p.y -= r;
    vec2 ba = rf * vec2(-k1.y, k1.x) - vec2(0.0, 1.0);
    float h = clamp(dot(p, ba) / dot(ba, ba), 0.0, r);
    return length(p - ba * h) * sign(p.y * ba.x - p.x * ba.y);
  }
  // The ticket's star: yellow fill, a thick ink outline, a small white highlight. Premultiplied.
  vec4 inkedStar(vec2 q, vec3 fillColor, vec3 ink, vec3 light) {
    float d = star5(q, 0.72, 0.48) - 0.04;
    float aa = fwidth(d);
    float fill = 1.0 - smoothstep(-aa, aa, d);
    float outline = 1.0 - smoothstep(0.13 - aa, 0.13 + aa, d);
    float shine = (1.0 - smoothstep(-aa, aa, star5(q - vec2(-0.12, 0.16), 0.26, 0.5))) * fill;
    vec3 col = mix(ink, fillColor, fill);
    col = mix(col, light, shine * 0.85);
    return vec4(col * outline, outline);
  }
`,To=`
  uniform vec3 uFill;
  uniform vec3 uInk;
  uniform vec3 uLight;
  varying vec2 vQuad;
  varying float vAlpha;
  ${wo}
  void main() {
    gl_FragColor = inkedStar(vQuad, uFill, uInk, uLight) * vAlpha;
  }
`,Eo=(e,t)=>e+Math.random()*(t-e);function Do(e){let t=new Float32Array(560),n=new Float32Array(280),r=new Float32Array(420),i=new Float32Array(So),a=new Float32Array(So),o=new Float32Array(So),s=new Float32Array(So),c=new Uint8Array(So),l=0,u=new he,d=new B(1,1);u.index=d.index,u.setAttribute(`position`,d.getAttribute(`position`)),u.setAttribute(`uv`,d.getAttribute(`uv`));let f=new H(t,4).setUsage(W),p=new H(n,2).setUsage(W);u.setAttribute(`aStar`,f),u.setAttribute(`aSpin`,p),u.instanceCount=So;let m=new V(u,q({uniforms:{uFill:{value:e.fill},uInk:{value:e.ink},uLight:{value:e.light}},vertexShader:Co,fragmentShader:To}));m.frustumCulled=!1,m.renderOrder=J.glints-.5;let h=()=>{let e=l;return l=(l+1)%So,e};return{mesh:m,burst:(e,l,u=1)=>{for(let d=0;d<l;d++){let l=h(),d=Eo(0,Math.PI*2),f=Eo(380,1e3)*u;t.set([e.x,e.y,e.z+Eo(0,40),0],l*4),r.set([Math.cos(d)*f,Math.sin(d)*f*.85+260*u,Eo(0,260)],l*3),n.set([Eo(0,6.28),0],l*2),i[l]=Eo(-7,7),a[l]=Eo(12,26),o[l]=-Eo(0,.04),s[l]=Eo(1.1,1.8),c[l]=0}},pop:(e,l,u=.8,d=0)=>{let f=h();t.set([e.x,e.y,e.z,0],f*4),r.set([0,0,0],f*3),n.set([Eo(-.3,.3),0],f*2),i[f]=Eo(-1.5,1.5),a[f]=l,o[f]=-d,s[f]=u,c[f]=1},update:e=>{if(!(e<=0)){for(let l=0;l<So;l++){if(s[l]<=0||(o[l]+=e,o[l]<0))continue;let u=o[l]/s[l];if(u>=1)s[l]=0,n[l*2+1]=0;else if(n[l*2]+=i[l]*e,c[l]===0){r[l*3+1]-=1500*e;let i=Math.exp(-.9*e);r[l*3]*=i,r[l*3+2]*=i,t[l*4]+=r[l*3]*e,t[l*4+1]+=r[l*3+1]*e,t[l*4+2]+=r[l*3+2]*e,t[l*4+3]=a[l]*Math.min(1,o[l]/.06),n[l*2+1]=u<.75?1:1-(u-.75)/.25}else{let e=u<.18?Math.sin(u/.18*Math.PI*.5)*1.35:u<.32?1.35-(u-.18)/.14*.35:1,r=u>.66?1-(u-.66)/.34:1;t[l*4+3]=a[l]*e*r,n[l*2+1]=+(r>0)}}f.needsUpdate=!0,p.needsUpdate=!0}}}}var Oo=e=>()=>(e=e*16807%0x7fffffff,(e-1)/0x7ffffffe);function ko(e=1024,t=256){let n=document.createElement(`canvas`);n.width=e,n.height=t;let r=n.getContext(`2d`),i=Oo(1337);r.fillStyle=`#fff`;for(let n=0;n<9;n++){let n=t*(.5+(i()-.5)*.18),a=t*(.36+i()*.22),o=e*(.04+i()*.06),s=e*(.9+i()*.06);r.beginPath(),r.moveTo(o,n);for(let t=o;t<=s;t+=6){let c=Math.min(1,(t-o)/(e*.08),(s-t)/(e*.05));r.lineTo(t,n-a/2*(.55+.45*c)+(i()-.5)*7)}for(let t=s;t>=o;t-=6){let c=Math.min(1,(t-o)/(e*.08),(s-t)/(e*.05));r.lineTo(t,n+a/2*(.55+.45*c)+(i()-.5)*7)}r.closePath(),r.fill()}for(let n=0;n<70;n++){let n=t*(.22+i()*.56),a=1+i()*4,o=i()<.5,s=e*(.04+i()*.1),c=o?e*(.02+i()*.08):e*(.88+i()*.06);r.globalAlpha=.6+i()*.4,r.fillRect(o?c-s*.6:c,n,s,a)}r.globalAlpha=1,r.globalCompositeOperation=`destination-out`;for(let n=0;n<26;n++){let n=t*(.25+i()*.5),a=e*i()*.8;r.globalAlpha=.25+i()*.5,r.fillRect(a,n,e*(.05+i()*.25),1+i()*2)}r.globalAlpha=1,r.globalCompositeOperation=`source-over`;let a=new We(n);return a.generateMipmaps=!0,a.minFilter=xe,a}var Ao=.02,jo=.026,Mo=.16,No=-.045,Po=.6,Fo=1.42,Io=`
  attribute vec4 aCell;
  attribute vec2 aOffset;
  attribute vec3 aAnim;
  attribute float aWord;
  uniform vec2 uQuad;
  varying vec2 vUv;
  varying vec2 vLocal;
  varying float vAlpha;
  varying float vX;
  varying float vWord;
  void main() {
    vLocal = uv;
    vUv = mix(aCell.xy, aCell.zw, uv);
    vec2 corner = (uv - 0.5) * uQuad * aAnim.x;
    corner.x += corner.y * 0.16;
    vec2 p = vec2(aOffset.x, aOffset.y + aAnim.z) + corner;
    vX = p.x;
    vAlpha = aAnim.y;
    vWord = aWord;
    gl_Position = projectionMatrix * modelViewMatrix * vec4(p, 0.0, 1.0);
  }
`,Lo=`
  uniform sampler2D uAtlas;
  uniform vec2 uTexel;
  uniform float uAlpha;
  uniform float uSheen;
  uniform vec3 uFace;
  uniform vec3 uFaceAlt;
  uniform vec3 uInk;
  uniform vec3 uExtrude;
  uniform vec3 uLight;
  varying vec2 vUv;
  varying vec2 vLocal;
  varying float vAlpha;
  varying float vX;
  varying float vWord;
  void main() {
    vec3 s = texture2D(uAtlas, vUv).rgb;
    float fill = smoothstep(0.3, 0.7, s.r);
    float outline = smoothstep(0.1, 0.18, s.b);
    float extrude = 0.0;
    for (int i = 1; i <= 5; i++) {
      vec2 o = vec2(-0.55, 1.0) * uTexel * float(i) * 2.0;
      extrude = max(extrude, smoothstep(0.1, 0.18, texture2D(uAtlas, vUv + o).b));
    }
    vec3 face = vWord < 0.5 ? uFace : uFaceAlt;
    face *= 0.86 + 0.14 * smoothstep(0.25, 0.75, vLocal.y);
    float shine = clamp(-dFdy(s.g) * 6.0, 0.0, 1.0) * fill;
    face = mix(face, uLight, shine * 0.6);
    face += uLight * exp(-pow((vX - uSheen) / 40.0, 2.0)) * 0.7 * fill;
    vec3 c = uExtrude * extrude;
    float a = extrude;
    c = uInk * outline + c * (1.0 - outline);
    a = outline + a * (1.0 - outline);
    c = face * fill + c * (1.0 - fill);
    a = fill + a * (1.0 - fill);
    float k = vAlpha * uAlpha;
    gl_FragColor = vec4(c * k, a * k);
  }
`,Ro=`
  uniform sampler2D uBrush;
  uniform float uPaint;
  uniform float uErase;
  uniform float uAlpha;
  uniform vec3 uInk;
  varying vec2 vUv;
  ${Qi}
  void main() {
    float rag = (hash21(vec2(floor(vUv.y * 60.0), 3.0)) - 0.5) * 0.07;
    float x = vUv.x + rag;
    float shown = (1.0 - smoothstep(uPaint - 0.03, uPaint, x)) * smoothstep(uErase - 0.03, uErase, x);
    float a = texture2D(uBrush, vUv).a * shown * uAlpha;
    gl_FragColor = vec4(uInk * a, a);
  }
`,zo=`
  uniform vec3 uFill;
  uniform vec3 uInk;
  uniform vec3 uLight;
  uniform float uAlpha;
  varying vec2 vUv;
  ${wo}
  void main() {
    gl_FragColor = inkedStar((vUv - 0.5) * 2.0, uFill, uInk, uLight) * uAlpha;
  }
`;function Bo(e){let{atlas:t,panel:n}=e,r=new Ke;n.root.add(r);let i=new Ke;r.add(i);let a=e.fontPx/t.fontPx,o=t.texture.image,s=e.titles.map(n=>{let r=[...n],s=r.map((e,t)=>({ch:e,i:t})).filter(({ch:e})=>e.trim()&&t.cells.has(e)),c=new Float32Array(s.length*2),l=new Float32Array(s.length*4),u=new Float32Array(s.length),d=new Float32Array(s.length*3),f=[],p=0,m=0,h=[];r.forEach(e=>{f.push(p),h.push(m),e.trim()||m++,p+=(t.cells.get(e)?.advance??t.fontPx*.3)+t.fontPx*Ao});let g=(p-t.fontPx*Ao)*a,_=s.map(({ch:e})=>t.cells.get(e).top).sort((e,t)=>e-t),v=_[Math.floor(_.length/2)]??t.fontPx*.8,y=Math.max(0,...s.map(({ch:e})=>t.cells.get(e).bottom)),b=-(t.ascent-t.boxH/2),x=(b+v)*a+e.fontPx*.04,S=(b-y)*a-e.fontPx*.1,C=-(x+S)/2;s.forEach(({ch:e,i:n},r)=>{let i=t.cells.get(e);c[r*2]=(f[n]+i.advance/2)*a-g/2,c[r*2+1]=C,l.set([i.uv.x,i.uv.y,i.uv.z,i.uv.w],r*4),u[r]=Math.min(h[n],1)});let w=new he,T=new B(1,1);w.index=T.index,w.setAttribute(`position`,T.getAttribute(`position`)),w.setAttribute(`uv`,T.getAttribute(`uv`)),w.setAttribute(`aOffset`,new H(c,2)),w.setAttribute(`aCell`,new H(l,4)),w.setAttribute(`aWord`,new H(u,1));let E=new H(d,3).setUsage(W);w.setAttribute(`aAnim`,E),w.instanceCount=s.length;let D={uAtlas:{value:t.texture},uTexel:{value:new U(1/o.width,1/o.height)},uQuad:{value:new U(t.cellW*a,t.cellH*a)},uAlpha:{value:0},uSheen:{value:-9999},uFace:{value:e.face},uFaceAlt:{value:e.faceAlt},uInk:{value:e.ink},uExtrude:{value:e.extrude},uLight:{value:e.light}},O=new V(w,q({uniforms:D,vertexShader:Io,fragmentShader:Lo}));return O.frustumCulled=!1,O.renderOrder=J.title,O.visible=!1,i.add(O),{mesh:O,anim:d,animAttr:E,letters:s.map((e,t)=>({scale:new F(2,{response:.3,bounce:.32},5e-4),alpha:new F(0,{response:.08,bounce:0},.002),drop:new F(50,{response:.3,bounce:.3},.05),delay:.05+t*jo})),width:g,inkHeight:x-S,uniforms:D,state:`hidden`,kind:`final`,t:0}}),c={uBrush:{value:ko()},uPaint:{value:0},uErase:{value:0},uAlpha:{value:0},uInk:{value:e.ink}},l=new V(new B(1,1),q({uniforms:c,vertexShader:Zi,fragmentShader:Ro}));l.renderOrder=J.title-.5,l.position.z=-2,i.add(l);let u=[-1,1].map(t=>{let n={uFill:{value:e.faceAlt},uInk:{value:e.ink},uLight:{value:e.light},uAlpha:{value:0}},r=new V(new B(1,1),q({uniforms:n,vertexShader:Zi,fragmentShader:zo}));return r.renderOrder=J.title+.5,r.position.z=2,i.add(r),{mesh:r,uniforms:n,side:t,scale:new F(0,{response:.32,bounce:.4},5e-4)}}),d=null,f=-1,p=-1,m=new F(0,{response:.55,bounce:.12},5e-4),h=new F(0,{response:.3,bounce:.4},5e-4),g=new G(0,40,160),_=e.ribbonFontPx/e.fontPx;return{group:r,slam:(e,t)=>{let n=s[e];if(n){for(let e of s)e!==n&&e.state!==`hidden`&&(e.state=`dissolve`);d=n,n.state=`slam`,n.kind=t,n.t=0,n.mesh.visible=!0;for(let e of n.letters)e.scale.jump(2),e.alpha.jump(0),e.drop.jump(50);f=0,p=-1,c.uErase.value=0,h.jump(.35).to(0);for(let e of u)e.scale.jump(0);n.uniforms.uSheen.value=-9999}},dissolve:()=>{if(d&&d.state===`slam`){d.state=`dissolve`,p=0;for(let e of u)e.scale.to(0)}},settle:()=>{d&&(d.state=`ribbon`,m.to(1))},bigPose:g,rest:e=>{s.forEach((t,n)=>{n!==e&&(t.state=`hidden`,t.mesh.visible=!1)});let t=s[e];if(t){d=t,t.state=`ribbon`,t.kind=`final`,t.mesh.visible=!0,t.t=.3;for(let e of t.letters)e.scale.jump(1),e.alpha.jump(1),e.drop.jump(0);m.jump(1),f=-1,c.uPaint.value=1.06;for(let e of u)e.scale.jump(1)}},update:(t,n,r)=>{m.step(t),h.step(t),f>=0&&(f=Math.min(1,f+t/Mo),c.uPaint.value=1.06*(1-(1-f)**2),f>=1&&(f=-1)),p>=0&&(p=Math.min(1,p+t/.2),c.uErase.value=1.06*p*p,p>=1&&(p=-1));for(let e of s){if(e.state===`hidden`)continue;e.t+=t;let n=!1;if(e.letters.forEach((r,i)=>{e.t>=r.delay&&(e.state===`dissolve`?(r.alpha.to(0,{response:.14,bounce:0}),r.scale.to(1.25,{response:.25,bounce:0})):(r.scale.to(1),r.alpha.to(1),r.drop.to(0))),r.scale.step(t),r.alpha.step(t),r.drop.step(t),e.anim[i*3]=r.scale.value,e.anim[i*3+1]=z.clamp(r.alpha.value,0,1),e.anim[i*3+2]=r.drop.value,r.alpha.value>.01&&(n=!0)}),e.animAttr.needsUpdate=!0,e.state===`dissolve`&&!n&&e.t>.3){e.state=`hidden`,e.mesh.visible=!1;continue}let i=(e.t-.3)%3.2;e.uniforms.uSheen.value=-e.width/2-140+i*(e.width+280)*1.6,e.uniforms.uAlpha.value=r}let a=d;if(a){let o=a.state===`ribbon`?m.value:0,s=a.kind===`mini`?.66:1;i.position.lerpVectors(g,e.ribbon,o);let d=z.lerp(s,_,o);i.scale.setScalar(d),i.rotation.z=z.lerp(No,No*.6,o);let f=a.width+e.fontPx*2.1,p=a.inkHeight*Fo/Po;l.scale.set(f,p*(1+h.value),1),l.position.y=-p*.04,c.uAlpha.value=r*(a.state===`hidden`?0:1);let v=a.state===`slam`||a.state===`ribbon`;if(a.t>.12&&v)for(let e of u)e.scale.to(1);else if(!v)for(let e of u)e.scale.to(0);for(let i of u){i.scale.step(t);let o=e.fontPx*.62*Math.max(0,i.scale.value);i.mesh.scale.set(o,o,1),i.mesh.position.set(i.side*(a.width/2+e.fontPx*.62),0,2),i.mesh.rotation.z=Math.sin(n*1.6+i.side)*.18,i.uniforms.uAlpha.value=r*+(i.scale.value>.01)}}}}}var Vo=.04,Ho=.6,Uo=.07,Wo=`
  attribute vec4 aCell;
  attribute vec2 aOffset;
  attribute vec3 aAnim;
  uniform vec2 uQuad;
  varying vec2 vUv;
  varying vec2 vLocal;
  varying float vAlpha;
  varying float vHeat;
  void main() {
    vLocal = uv;
    vUv = mix(aCell.xy, aCell.zw, uv);
    vAlpha = aAnim.y;
    vHeat = aAnim.z;
    vec2 p = aOffset + (uv - 0.5) * uQuad * aAnim.x;
    gl_Position = projectionMatrix * modelViewMatrix * vec4(p, 0.0, 1.0);
  }
`,Go=`
  uniform sampler2D uAtlas;
  uniform vec2 uTexel;
  uniform float uAlpha;
  uniform vec3 uScorch;
  varying vec2 vUv;
  varying vec2 vLocal;
  varying float vAlpha;
  varying float vHeat;
  ${$i}
  vec3 heatColor(float h) {
    vec3 c = mix(vec3(0.35, 0.04, 0.01), vec3(0.9, 0.22, 0.04), smoothstep(0.05, 0.35, h));
    c = mix(c, vec3(1.0, 0.6, 0.15), smoothstep(0.3, 0.65, h));
    return mix(c, vec3(1.0, 0.95, 0.8), smoothstep(0.65, 1.0, h));
  }
  void main() {
    vec3 s = texture2D(uAtlas, vUv).rgb;
    float fill = smoothstep(0.3, 0.7, s.r);
    float hL = texture2D(uAtlas, vUv - vec2(uTexel.x, 0.0)).g;
    float hR = texture2D(uAtlas, vUv + vec2(uTexel.x, 0.0)).g;
    float hD = texture2D(uAtlas, vUv - vec2(0.0, uTexel.y)).g;
    float hU = texture2D(uAtlas, vUv + vec2(0.0, uTexel.y)).g;
    vec3 n = normalize(vec3((hL - hR) * 5.0, (hD - hU) * 5.0, 1.0));
    vec3 metal = goldShade(n, vec3(0.0, 0.0, 1.0), uScorch, -0.7) * 0.85;
    metal *= 0.8 + 0.2 * smoothstep(0.2, 0.8, vLocal.y);
    float h = vHeat;
    float core = smoothstep(0.55, 0.95, s.g);
    vec3 hot = heatColor(h) * (1.2 + core * 0.6);
    vec3 face = mix(metal, hot, smoothstep(0.08, 0.55, h));
    face += vec3(0.9, 0.25, 0.05) * core * min(h, 0.3) * 1.6;
    vec3 glow = heatColor(h) * (s.b * 0.8 + s.b * s.b * 0.8) * h * 1.4;
    // The burn mark: a dark scorch round the letters.
    float scorch = s.b * 0.6 * (1.0 - fill);
    vec3 rgb = face * fill + glow * (1.0 - fill);
    float a = max(fill, scorch);
    float k = vAlpha * uAlpha;
    gl_FragColor = vec4(rgb * k, a * k);
  }
`;function Ko(e){let{atlas:t,panel:n}=e,r=new Ke;n.root.add(r);let i=new Ke;r.add(i);let a=e.fontPx/t.fontPx,o=t.texture.image,s=e.titles.map(n=>{let r=[...n],s=r.map((e,t)=>({ch:e,i:t})).filter(({ch:e})=>e.trim()&&t.cells.has(e)),c=new Float32Array(s.length*2),l=new Float32Array(s.length*4),u=new Float32Array(s.length*3),d=[],f=0;r.forEach(e=>{d.push(f),f+=(t.cells.get(e)?.advance??t.fontPx*.3)+t.fontPx*Vo});let p=(f-t.fontPx*Vo)*a;s.forEach(({ch:e,i:n},r)=>{let i=t.cells.get(e);c[r*2]=(d[n]+i.advance/2)*a-p/2,l.set([i.uv.x,i.uv.y,i.uv.z,i.uv.w],r*4)});let m=new he,h=new B(1,1);m.index=h.index,m.setAttribute(`position`,h.getAttribute(`position`)),m.setAttribute(`uv`,h.getAttribute(`uv`)),m.setAttribute(`aOffset`,new H(c,2)),m.setAttribute(`aCell`,new H(l,4));let g=new H(u,3).setUsage(W);m.setAttribute(`aAnim`,g),m.instanceCount=s.length;let _={uAtlas:{value:t.texture},uTexel:{value:new U(1.6/o.width,1.6/o.height)},uQuad:{value:new U(t.cellW*a,t.cellH*a)},uAlpha:{value:0},uScorch:{value:e.scorch}},v=new V(m,q({uniforms:_,vertexShader:Wo,fragmentShader:Go}));return v.frustumCulled=!1,v.renderOrder=J.title,v.visible=!1,i.add(v),{mesh:v,anim:u,animAttr:g,offsets:c,letters:s.map(()=>({scale:new F(1,{response:.2,bounce:.25},5e-4),alpha:new F(0,{response:.05,bounce:0},.002),heat:0,at:0,branded:!1})),uniforms:_,state:`hidden`,kind:`final`,t:0}}),c=null,l=new F(0,{response:.55,bounce:.1},5e-4),u=new F(1,{response:.3,bounce:.22},5e-4),d=new G(0,40,160),f=e.ribbonFontPx/e.fontPx,p=new G,m=0;return{group:r,slam:(e,t)=>{let n=s[e];if(!n)return;for(let e of s)e!==n&&e.state!==`hidden`&&(e.state=`dissolve`);c=n,n.state=`slam`,n.kind=t,n.t=0,n.mesh.visible=!0,u.jump(1.3).to(1);let r=t===`mini`?.03:.065;n.letters.forEach((e,t)=>{e.at=.03+t*r,e.branded=!1,e.heat=0,e.alpha.jump(0),e.scale.jump(1)})},dissolve:()=>{if(!c||c.state!==`slam`)return;c.state=`dissolve`,c.t=0,i.updateMatrixWorld(!0);let t=c.offsets.length?Math.abs(c.offsets[c.offsets.length-2]-c.offsets[0]):0;e.onFade?.(i.localToWorld(p.set(0,0,0)),t*i.scale.x)},settle:()=>{c&&(c.state=`ribbon`,l.to(1))},flare:(e=.3)=>{m=Math.max(m,e)},bigPose:d,rest:e=>{s.forEach((t,n)=>{n!==e&&(t.state=`hidden`,t.mesh.visible=!1)});let t=s[e];if(t){c=t,t.state=`ribbon`,t.kind=`final`,t.mesh.visible=!0,t.t=9;for(let e of t.letters)e.branded=!0,e.heat=Uo,e.alpha.jump(1),e.scale.jump(1);l.jump(1),u.jump(1)}},update:(t,n,r)=>{l.step(t),u.step(t),m*=Math.exp(-t/.8),i.updateMatrixWorld(!0);for(let n of s){if(n.state===`hidden`)continue;n.t+=t;let a=n.kind===`mini`?Ho*.6:Ho,o=!1;n.letters.forEach((r,s)=>{if(n.state===`dissolve`)r.alpha.to(0,{response:.18,bounce:0}),r.scale.to(1.06,{response:.3,bounce:0});else if(!r.branded&&n.t>=r.at&&(r.branded=!0,r.heat=1.2,r.alpha.jump(1),r.scale.jump(1.22).to(1),e.onBrand)){let t=e.fontPx*i.scale.x;e.onBrand(i.localToWorld(p.set(n.offsets[s*2],0,0)),t)}r.branded&&(r.heat=Uo+(r.heat-Uo)*Math.exp(-t/a)),r.scale.step(t),r.alpha.step(t),n.anim[s*3]=r.scale.value,n.anim[s*3+1]=z.clamp(r.alpha.value,0,1),n.anim[s*3+2]=r.heat+m,(r.alpha.value>.01||!r.branded&&n.state!==`dissolve`)&&(o=!0)}),n.animAttr.needsUpdate=!0,n.state===`dissolve`&&!o?(n.state=`hidden`,n.mesh.visible=!1):n.uniforms.uAlpha.value=r}let a=c;if(a){let t=a.state===`ribbon`?l.value:0,n=a.kind===`mini`?.66:1;i.position.lerpVectors(d,e.ribbon,t),i.scale.setScalar(z.lerp(n*u.value,f,t))}}}}var qo=`
  varying vec2 vUv;
  void main() {
    vUv = uv;
    gl_Position = vec4(position.xy * 2.0, 0.0, 1.0);
  }
`,Jo=`
  uniform vec2 uRes;
  uniform vec4 uPanel;
  uniform vec2 uCenter;
  uniform vec2 uBurst;
  uniform float uFocus;
  uniform vec2 uDark;
  uniform float uBlackout;
  uniform float uRays;
  uniform float uRayAngle;
  uniform float uSpin;
  uniform float uHalo;
  uniform float uFlash;
  uniform float uTime;
  uniform vec3 uGold;
  uniform vec3 uLight;
  uniform vec3 uRayLight;
  uniform vec3 uRayDark;
  uniform vec3 uInk;
  uniform vec3 uVeil;
  uniform vec3 uGlow;
  uniform vec3 uSun;
  uniform vec3 uSunHot;
  uniform float uStorm;
  uniform vec3 uSand;
  uniform float uDots;
  uniform float uBlaze;
  uniform float uReach;
  varying vec2 vUv;
  ${Qi}

  float boxDistance(vec2 p, vec2 centre, vec2 halfSize, float radius) {
    vec2 q = abs(p - centre) - halfSize + radius;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
  }

  void main() {
    vec2 p = vUv * uRes;
    float h = uRes.y;

    // Focus: a dark veil over the game, deeper toward the screen edges.
    vec2 q = (vUv - 0.5) * vec2(uRes.x / h, 1.0);
    float vignette = smoothstep(0.2, 1.05, length(q * vec2(0.8, 1.0)));
    float dark = mix(uDark.x, uDark.y, vignette);
    dark = mix(dark, 0.96, uBlackout);

    vec2 d = (p - uCenter) / h;
    float r = length(d);
    vec3 flash = mix(uGold, uLight, exp(-r * r * 5.0)) * uFlash * (0.18 + 0.82 * exp(-r * r * 4.0));

  #ifdef COMIC
    // A hard-edged sunburst round the art's own, turning slowly; it flashes yellow on impacts.
    vec2 bd = (p - uBurst) / h;
    float br = length(bd);
    float wave = sin(atan(bd.y, bd.x) * 15.0 + uSpin);
    float aa = fwidth(wave) * 1.2;
    float stripe = smoothstep(-aa, aa, wave);
    vec3 ray = mix(uRayDark, uRayLight, stripe);
    ray = mix(ray, uGold, clamp(uRays - 1.0, 0.0, 1.0) * stripe);
    // Blazing (uBlaze): the yellow rays burn white against the dark ones, an overload of light.
    ray = mix(ray, uLight, uBlaze * stripe);
    // Halftone print: dots that grow toward the edges, as on the ticket's corners; they swell and
    // creep inward as a crescendo builds (uDots).
    vec2 cell = mod(p, 14.0) - 7.0;
    float dotR = 5.5 * (1.0 + 0.45 * uDots) * smoothstep(0.34 - 0.16 * uDots, 0.95, br);
    float dotMask = 1.0 - smoothstep(dotR - 0.8, dotR + 0.2, length(cell));
    ray = mix(ray, uRayLight * 1.3, dotMask * (0.35 + 0.25 * uDots));
    // Strong round the panel, thinning out toward the screen edges where the darkened game shows.
    float cover = (1.0 - smoothstep(0.38, 1.12, br)) * 0.86 * clamp(uRays, 0.0, 1.0) * uFocus;
    vec3 col = ray * cover + flash * uFocus + dither(p);
    gl_FragColor = vec4(max(col, 0.0), cover + dark * uFocus * (1.0 - cover));
  #elif defined(REGAL)
    float veil = dark * uFocus;
    // Round the panel: a faint amethyst haze hugging it, and a warm gold glow behind it, both breathing.
    float pd = max(boxDistance(p, uPanel.xy, uPanel.zw * 0.5, 28.0), 0.0) / h;
    vec2 pc = (p - uPanel.xy) / h;
    vec3 light = uGlow * (exp(-pd * 8.0) * 0.1 + exp(-pd * 3.4) * 0.022) * uHalo * (0.85 + 0.15 * sin(uTime * 0.7));
    light += uGold * exp(-dot(pc, pc) * 2.6) * 0.04 * uHalo * (0.88 + 0.12 * sin(uTime * 0.53 + 1.3));
    // Soft shafts of light falling from above, drifting slowly, motes glinting along them.
    float shafts = 0.0;
    for (int k = 0; k < 3; k++) {
      float fk = float(k);
      vec2 origin = vec2(uRes.x * (0.3 + 0.2 * fk) + sin(uTime * 0.07 + fk * 2.1) * uRes.x * 0.04, uRes.y + h * 0.3);
      vec2 v = p - origin;
      float a = atan(v.x, -v.y);
      float aim = (fk - 1.0) * 0.2 + sin(uTime * 0.09 + fk * 1.7) * 0.05;
      float beam = exp(-pow((a - aim) / (0.065 + 0.02 * fk), 2.0));
      float len = length(v) / h;
      beam *= smoothstep(0.1, 0.55, len) * exp(-len * 0.85);
      beam *= 0.7 + 0.3 * vnoise(len * 7.0 - uTime * 0.25 + fk * 5.0);
      shafts += beam;
    }
    light += mix(uGold, uLight, 0.35) * shafts * 0.05 * uRays;
    light += mix(uGold, uLight, exp(-r * r * 6.0)) * uFlash * (0.15 + 0.85 * exp(-r * r * 3.5));
    light = light * uFocus + dither(p);
    gl_FragColor = vec4(max(light + uVeil * veil, 0.0), veil);
  #elif defined(HEAT)
    vec2 sd = (p - uBurst) / h;
    float sr = length(sd);
    // The air wavers: each ray shivers along its length, as through rising heat.
    float waver = (sin(sr * 42.0 - uTime * 5.0) * 0.6 + sin(sr * 17.0 + uTime * 2.3) * 0.4) * 0.006;
    float ang = atan(sd.y, sd.x) + waver * smoothstep(0.05, 0.5, sr);
    float rays = pow(max(0.0, sin(ang * 11.0 + uSpin)), 6.0) * 0.7;
    rays += pow(max(0.0, sin(ang * 19.0 - uSpin * 1.6 + 1.3)), 10.0) * 0.4;
    rays *= 0.6 + 0.4 * vnoise(ang * 9.0 + uTime * 0.25);
    // They reach further out as the heat climbs (uReach).
    rays *= smoothstep(0.08, 0.3, sr) * (1.0 - smoothstep(0.35 + 0.2 * uReach, 1.3 + 0.7 * uReach, sr));
    // A setting sun: its rays fan over the sky, not into the ground.
    rays *= smoothstep(-0.25, 0.2, sd.y / max(sr, 0.001));
    vec3 light = mix(uSun, uSunHot, 0.35) * rays * uRays * 0.42;
    light += uSunHot * exp(-sr * sr * 14.0) * 0.4 * uRays;
    light += uSun * exp(-sr * 3.0) * 0.1 * uRays;
    // Heat bands shimmering over the lower half of the screen.
    float bands = sin(p.y * 0.09 - uTime * 6.0 + sin(p.x * 0.02 + uTime) * 2.0);
    light += uSun * max(bands, 0.0) * 0.014 * uHalo * smoothstep(0.7, 0.0, vUv.y);
    light += mix(uSun, uLight, exp(-r * r * 6.0)) * uFlash * (0.2 + 0.8 * exp(-r * r * 3.5));
    float veil = dark * uFocus;
    vec3 veilCol = uVeil;
    // A sandstorm (uStorm): sunlit clouds of sand streaming across, thickest low down.
    if (uStorm > 0.001) {
      vec2 sp = vec2(p.x - uTime * 520.0, p.y * 1.6) / h;
      vec2 cell = floor(sp * 4.0);
      vec2 f = fract(sp * 4.0);
      f = f * f * (3.0 - 2.0 * f);
      float n1 = mix(mix(hash21(cell), hash21(cell + vec2(1.0, 0.0)), f.x), mix(hash21(cell + vec2(0.0, 1.0)), hash21(cell + vec2(1.0, 1.0)), f.x), f.y);
      vec2 sp2 = sp * 2.3 + vec2(-uTime * 0.6, 0.0);
      vec2 cell2 = floor(sp2 * 4.0);
      vec2 f2 = fract(sp2 * 4.0);
      f2 = f2 * f2 * (3.0 - 2.0 * f2);
      float n2 = mix(mix(hash21(cell2), hash21(cell2 + vec2(1.0, 0.0)), f2.x), mix(hash21(cell2 + vec2(0.0, 1.0)), hash21(cell2 + vec2(1.0, 1.0)), f2.x), f2.y);
      float cloud = smoothstep(0.35, 0.85, n1 * 0.65 + n2 * 0.35) * (0.55 + 0.45 * smoothstep(0.9, 0.2, vUv.y));
      float sand = cloud * uStorm * 0.55;
      veilCol = mix(veilCol, uSand, sand / max(veil + sand, 0.001));
      veil = veil + sand * (1.0 - veil);
    }
    light = light * uFocus + dither(p);
    gl_FragColor = vec4(max(light + veilCol * veil, 0.0), veil);
  #else
    // Gold rays fanning out from behind the panel, slowly turning and breathing along their length.
    float ang = atan(d.y, d.x);
    float rays = pow(max(0.0, sin(ang * 9.0 + uRayAngle)), 7.0) * 0.6;
    rays += pow(max(0.0, sin(ang * 16.0 - uRayAngle * 1.7 + 1.3)), 12.0) * 0.45;
    rays += pow(max(0.0, sin(ang * 5.0 + uRayAngle * 0.6 + 4.1)), 4.0) * 0.25;
    rays *= 0.55 + 0.45 * vnoise(ang * 7.0 + uTime * 0.21);
    rays *= 0.75 + 0.25 * sin(r * 14.0 - uTime * 1.3 + ang * 3.0);
    float reach = smoothstep(0.1, 0.3, r) * (1.0 - smoothstep(0.32, 1.05, r));
    vec3 light = uGold * rays * reach * uRays * 0.5;

    // Contained energy: a thin warm rim hugging the panel's edges, shimmering slowly along them.
    float dist = max(boxDistance(p, uPanel.xy, uPanel.zw * 0.5, 6.0), 0.0);
    vec2 fromPanel = (p - uPanel.xy) / uPanel.zw;
    float around = atan(fromPanel.y, fromPanel.x);
    float shimmer = 0.55 + 0.45 * vnoise(around * 4.0 + uTime * 0.35) * (0.6 + 0.4 * sin(around * 2.0 - uTime * 0.5));
    float halo = (exp(-dist / (h * 0.01)) * 0.2 + exp(-dist / (h * 0.05)) * 0.06) * shimmer;
    light += uGold * halo * uHalo;
    light += uGold * exp(-r * r * 7.0) * 0.18 * uRays;
    light += flash;

    light = light * uFocus + dither(p);
    gl_FragColor = vec4(max(light, 0.0), dark * uFocus);
  #endif
  }
`;function Yo(e){let t={uRes:{value:new U(e.viewport.width,e.viewport.height)},uPanel:{value:new K(0,0,1,1)},uCenter:{value:new U},uBurst:{value:new U},uFocus:{value:0},uDark:{value:new U(e.dark.center,e.dark.edge)},uBlackout:{value:0},uRays:{value:0},uRayAngle:{value:0},uSpin:{value:0},uHalo:{value:0},uFlash:{value:0},uTime:{value:0},uGold:{value:e.gold},uLight:{value:e.light},uRayLight:{value:e.comic?.rayLight??e.gold},uRayDark:{value:e.comic?.rayDark??e.gold},uInk:{value:e.comic?.ink??new Pe(0,0,0)},uVeil:{value:e.regal?.veil??e.heat?.veil??new Pe(0,0,0)},uGlow:{value:e.regal?.glow??e.gold},uSun:{value:e.heat?.sun??e.gold},uSunHot:{value:e.heat?.sunHot??e.light},uStorm:{value:0},uSand:{value:e.heat?.sand??e.gold},uDots:{value:0},uBlaze:{value:0},uReach:{value:0}},n=new V(new B(1,1),q({uniforms:t,vertexShader:qo,fragmentShader:Jo,defines:e.comic?{COMIC:1}:e.regal?{REGAL:1}:e.heat?{HEAT:1}:{}}));n.frustumCulled=!1,n.renderOrder=J.backdrop;let r=new F(0,{response:.7,bounce:0},.001),i=new F(0,{response:1.1,bounce:0},.001),a=new F(0,{response:.8,bounce:0},.001),o=new F(0,{response:.6,bounce:0},.001),s=new F(0,{response:.9,bounce:0},.001),c=new F(.8,{response:1.2,bounce:0},.001),l=new F(0,{response:.5,bounce:0},.001),u=new F(0,{response:.6,bounce:0},.001),d=0,f=.3;return{mesh:n,setFocus:e=>void r.to(e),setRays:(e,t=0)=>{i.to(e),t&&(i.value+=t)},setHalo:e=>void a.to(e),setBlackout:e=>void o.to(e),flash:(e,t=.3)=>{d=Math.max(d,e),f=t},spinKick:e=>{c.value+=e},setSpin:(e,t=!1)=>{t?c.jump(e):c.to(e)},setDots:e=>void l.to(e),setBlaze:e=>{t.uBlaze.value=e},setReach:e=>void u.to(e),setStorm:e=>void s.to(e),setPanelRect:(n,r,i,a)=>{let{width:o,height:s}=e.viewport;t.uRes.value.set(o,s),t.uPanel.value.set(n+i/2,s-(r+a/2),i,a),t.uCenter.value.set(n+i/2,s-(r+a*.42))},setBurstCentre:(n,r)=>{t.uBurst.value.set(n,e.viewport.height-r)},update:(e,n)=>{r.step(e),i.step(e),a.step(e),o.step(e),c.step(e),s.step(e),l.step(e),u.step(e),t.uStorm.value=Math.max(0,s.value),t.uDots.value=z.clamp(l.value,0,1),t.uReach.value=Math.max(0,u.value),d*=Math.exp(-e/Math.max(f,.01)),t.uFocus.value=Math.max(0,r.value),t.uRays.value=Math.max(0,i.value),t.uHalo.value=Math.max(0,a.value),t.uBlackout.value=z.clamp(o.value,0,1),t.uFlash.value=d,t.uTime.value=n,t.uRayAngle.value=n*.45,t.uSpin.value+=c.value*e},settle:()=>{r.jump(r.target),i.jump(i.target),a.jump(a.target),o.jump(o.target),l.jump(l.target)}}}var Xo=20,Zo=60,Qo=`
  attribute vec4 aSeed;
  attribute vec2 aPhase;
  uniform float uTime;
  uniform vec2 uHalf;
  varying vec2 vQuad;
  varying float vGlow;
  varying float vWarm;
  void main() {
    vQuad = uv * 2.0 - 1.0;
    float span = uHalf.y * 2.6;
    float y = mod(aSeed.y * uHalf.y + uTime * aPhase.y + span * 0.5, span) - span * 0.5;
    vec3 pos = vec3(aSeed.x * uHalf.x * 1.25 + sin(uTime * 0.13 + aPhase.x * 6.0) * 40.0, y, aSeed.z);
    vGlow = 0.55 + 0.45 * sin(uTime * 0.7 + aPhase.x * 12.0);
    vGlow *= 1.0 - smoothstep(uHalf.y * 0.9, uHalf.y * 1.3, abs(y));
    vWarm = fract(aPhase.x * 7.3);
    vec4 vp = modelViewMatrix * vec4(pos, 1.0);
    gl_Position = projectionMatrix * vec4(vp.xy + vQuad * aSeed.w, vp.z, 1.0);
  }
`,$o=`
  uniform float uIntensity;
  uniform vec3 uGold;
  uniform vec3 uLight;
  varying vec2 vQuad;
  varying float vGlow;
  varying float vWarm;
  void main() {
    // Out of focus: a soft disc, a faint brighter rim, no hard edge.
    float d = length(vQuad);
    float disc = 1.0 - smoothstep(0.45, 1.0, d);
    float rim = exp(-pow((d - 0.78) / 0.12, 2.0)) * disc;
    vec3 col = mix(uGold, uLight, vWarm * 0.5);
    gl_FragColor = vec4(col * (disc * 0.09 + rim * 0.07) * vGlow * uIntensity, 0.0);
  }
`,es=`
  attribute vec4 aSeed;
  uniform float uTime;
  uniform vec3 uOrigin;
  uniform vec2 uSpread;
  varying vec2 vQuad;
  varying float vGlow;
  void main() {
    vQuad = uv * 2.0 - 1.0;
    float life = fract(aSeed.y + uTime * (0.045 + aSeed.w * 0.05));
    float rise = life * uSpread.y;
    float x = aSeed.x * uSpread.x * (0.45 + life * 0.9) + sin(uTime * 0.8 + aSeed.z * 30.0) * 10.0 * life;
    vec3 pos = uOrigin + vec3(x, rise, 18.0 + aSeed.z * 70.0);
    float twinkle = 0.45 + 0.55 * pow(abs(sin(uTime * (1.5 + aSeed.w * 3.0) + aSeed.z * 40.0)), 3.0);
    vGlow = twinkle * smoothstep(0.0, 0.12, life) * (1.0 - smoothstep(0.65, 1.0, life));
    float size = 1.4 + aSeed.w * 2.6;
    vec4 vp = modelViewMatrix * vec4(pos, 1.0);
    gl_Position = projectionMatrix * vec4(vp.xy + vQuad * size * 3.0, vp.z, 1.0);
  }
`,ts=`
  uniform float uIntensity;
  uniform vec3 uGold;
  uniform vec3 uLight;
  varying vec2 vQuad;
  varying float vGlow;
  void main() {
    float r2 = dot(vQuad, vQuad);
    float dot2 = exp(-r2 * 14.0);
    float spikes = (exp(-vQuad.y * vQuad.y * 260.0) + exp(-vQuad.x * vQuad.x * 260.0)) * (1.0 - min(r2, 1.0)) * 0.25;
    vec3 col = mix(uGold, uLight, dot2);
    gl_FragColor = vec4(col * (dot2 + spikes) * vGlow * uIntensity, 0.0);
  }
`,ns=(e,t)=>{let n=new he,r=new B(1,1);n.index=r.index,n.setAttribute(`position`,r.getAttribute(`position`)),n.setAttribute(`uv`,r.getAttribute(`uv`));for(let[e,[r,i]]of Object.entries(t))n.setAttribute(e,new H(r,i));return n.instanceCount=e,n},rs=(e,t)=>e+Math.random()*(t-e);function is(e){let t=new Float32Array(80),n=new Float32Array(40);for(let e=0;e<Xo;e++)t.set([rs(-1,1),rs(-1.3,1.3),rs(-900,-250),rs(14,50)],e*4),n.set([Math.random(),rs(6,18)],e*2);let r={uTime:{value:0},uHalf:{value:new U(e.viewport.width/2,e.viewport.height/2)},uIntensity:{value:0},uGold:{value:e.bokeh??e.gold},uLight:{value:e.light}},i=new V(ns(Xo,{aSeed:[t,4],aPhase:[n,2]}),q({uniforms:r,vertexShader:Qo,fragmentShader:$o}));i.frustumCulled=!1,i.renderOrder=J.bokeh;let a=new Float32Array(240);for(let e=0;e<Zo;e++)a.set([rs(-1,1),Math.random(),Math.random(),Math.random()],e*4);let o={uTime:{value:0},uOrigin:{value:new G},uSpread:{value:new U(120,300)},uIntensity:{value:0},uGold:{value:e.gold},uLight:{value:e.light}},s=new V(ns(Zo,{aSeed:[a,4]}),q({uniforms:o,vertexShader:es,fragmentShader:ts}));s.frustumCulled=!1,s.renderOrder=J.dust;let c=new F(0,{response:1.4,bounce:0},.002),l=new F(0,{response:1,bounce:0},.002);return{bokeh:i,dust:s,setSource:(e,t,n)=>{o.uOrigin.value.copy(e),o.uSpread.value.set(t,n)},setLevels:(e,t)=>{c.to(e),l.to(t)},update:(t,n)=>{c.step(t),l.step(t),r.uTime.value=n,o.uTime.value=n,r.uHalf.value.set(e.viewport.width/2,e.viewport.height/2),r.uIntensity.value=Math.max(0,c.value),o.uIntensity.value=Math.max(0,l.value)}}}var as=480,os=`
  attribute vec3 aPos;
  attribute vec3 aVel;
  attribute vec4 aParams;
  uniform float uStretch;
  varying vec2 vQuad;
  varying vec4 vParams;
  void main() {
    vParams = aParams;
    vQuad = uv * 2.0 - 1.0;
    vec4 vp = modelViewMatrix * vec4(aPos, 1.0);
    vec4 vq = modelViewMatrix * vec4(aPos + aVel * uStretch, 1.0);
    vec2 dir = vq.xy - vp.xy;
    float len = length(dir);
    vec2 axis = len > 0.001 ? dir / len : vec2(1.0, 0.0);
    vec2 perp = vec2(-axis.y, axis.x);
    float size = aParams.y;
    float halfLen = max(size, len * 0.5 + size * 0.5);
    vec2 centre = vp.xy - axis * (halfLen - size);
    vec2 corner = axis * vQuad.x * halfLen + perp * vQuad.y * size * 0.5;
    gl_Position = projectionMatrix * vec4(centre + corner, vp.z, 1.0);
    if (aParams.w < 0.5) gl_Position = vec4(2.0, 2.0, 2.0, 1.0);
  }
`,ss=`
  uniform vec3 uGold;
  uniform vec3 uLight;
  uniform vec3 uDeep;
  varying vec2 vQuad;
  varying vec4 vParams;
  void main() {
    float t = vParams.x;
    float along = vQuad.x * 0.5 + 0.5;
    float across = exp(-vQuad.y * vQuad.y * 5.0);
    float body = smoothstep(0.0, 0.85, along) * smoothstep(1.0, 0.92, along);
    float head = exp(-pow((along - 0.9) / 0.08, 2.0));
    float fade = (1.0 - t) * (1.0 - t * 0.6);
    vec3 col = mix(uLight, uGold, smoothstep(0.0, 0.45, t + vParams.z * 0.35));
    col = mix(col, uDeep, smoothstep(0.55, 1.0, t));
    float i = across * (body * 0.75 + head * 1.4) * fade;
    gl_FragColor = vec4(col * i * 1.5, 0.0);
  }
`,cs=(e,t)=>e+Math.random()*(t-e);function ls(e){let t=new Float32Array(as*3),n=new Float32Array(as*3),r=new Float32Array(as*4),i=new Float32Array(as),a=new Float32Array(as),o=new Float32Array(as),s=new Float32Array(as),c=new Float32Array(as),l=new Float32Array(as*3),u=0,d=0,f=new he,p=new B(1,1);f.index=p.index,f.setAttribute(`position`,p.getAttribute(`position`)),f.setAttribute(`uv`,p.getAttribute(`uv`));let m=new H(t,3).setUsage(W),h=new H(n,3).setUsage(W),g=new H(r,4).setUsage(W);f.setAttribute(`aPos`,m),f.setAttribute(`aVel`,h),f.setAttribute(`aParams`,g),f.instanceCount=as;let _=new V(f,q({uniforms:{uStretch:{value:.045},uGold:{value:e.gold},uLight:{value:e.light},uDeep:{value:e.deep}},vertexShader:os,fragmentShader:ss}));_.frustumCulled=!1,_.renderOrder=J.sparks;let v=()=>{let e=u;return u=(u+1)%as,e},y=new G;return{mesh:_,burst:e=>{for(let l=0;l<e.count;l++){let l=v();if(e.direction){let t=Math.atan2(e.direction.y,e.direction.x)+cs(-1,1)*(e.spread??.5);y.set(Math.cos(t),Math.sin(t),0)}else{let e=Math.random()*Math.PI*2;y.set(Math.cos(e),Math.sin(e),0)}let u=cs(...e.speed)*(.55+.45*Math.sqrt(Math.random())),d=e.forward?cs(...e.forward):0;t.set([e.origin.x,e.origin.y,e.origin.z],l*3),n.set([y.x*u,y.y*u,d],l*3),i[l]=0,a[l]=e.life?cs(...e.life):cs(.45,1),o[l]=e.gravity??900,s[l]=e.drag??1.6,c[l]=0,r[l*4+1]=e.size?cs(...e.size):cs(2.2,4.2),r[l*4+2]=e.heat?cs(...e.heat):cs(0,.6),r[l*4+3]=1}},converge:(e,u,d,f)=>{for(let p=0;p<d;p++){let d=v(),p=Math.random()*Math.PI*2,m=u*cs(.7,1.15);t.set([e.x+Math.cos(p)*m,e.y+Math.sin(p)*m*.62,e.z+cs(-20,60)],d*3);let h=cs(140,260);n.set([-Math.sin(p)*h,Math.cos(p)*h*.62,0],d*3),l.set([e.x,e.y,e.z],d*3),i[d]=-cs(0,f*.55),a[d]=f*cs(.65,.9),o[d]=0,s[d]=2.2,c[d]=cs(26,40),r[d*4+1]=cs(1.8,3.2),r[d*4+2]=cs(0,.4),r[d*4+3]=0}},update:e=>{if(!(e<=0)){d=0;for(let u=0;u<as;u++){if(a[u]<=0)continue;if(i[u]+=e,i[u]<0){r[u*4+3]=0,d++;continue}if(i[u]>=a[u]){a[u]=0,r[u*4+3]=0;continue}d++;let f=u*3;if(c[u]>0){let r=l[f]-t[f],o=l[f+1]-t[f+1],s=l[f+2]-t[f+2];n[f]+=r*c[u]*e,n[f+1]+=o*c[u]*e,n[f+2]+=s*c[u]*e,r*r+o*o<64&&(i[u]=a[u])}n[f+1]-=o[u]*e;let p=Math.exp(-s[u]*e);n[f]*=p,n[f+1]*=p,n[f+2]*=p,t[f]+=n[f]*e,t[f+1]+=n[f+1]*e,t[f+2]+=n[f+2]*e,r[u*4]=i[u]/a[u],r[u*4+3]=1}m.needsUpdate=!0,h.needsUpdate=!0,g.needsUpdate=!0}},get alive(){return d},clear:()=>{a.fill(0);for(let e=0;e<as;e++)r[e*4+3]=0;g.needsUpdate=!0}}}var us=48,ds=`
  attribute vec4 aStar;
  attribute float aSpin;
  attribute float aSize;
  varying vec2 vQuad;
  varying float vIntensity;
  void main() {
    vIntensity = aStar.w;
    vec2 q = uv * 2.0 - 1.0;
    vQuad = q;
    float c = cos(aSpin);
    float s = sin(aSpin);
    vec2 corner = vec2(q.x * c - q.y * s, q.x * s + q.y * c) * aSize;
    // Offset in view space: the star always faces the camera.
    vec4 vp = modelViewMatrix * vec4(aStar.xyz, 1.0);
    gl_Position = projectionMatrix * vec4(vp.xy + corner, vp.z, 1.0);
    if (aStar.w <= 0.001) gl_Position = vec4(2.0, 2.0, 2.0, 1.0);
  }
`,fs=`
  uniform vec3 uGold;
  uniform vec3 uLight;
  varying vec2 vQuad;
  varying float vIntensity;
  void main() {
    vec2 q = vQuad;
    float r2 = dot(q, q);
    float core = exp(-r2 * 70.0);
    float spikes = exp(-q.y * q.y * 1400.0) * pow(max(0.0, 1.0 - abs(q.x)), 2.0)
      + exp(-q.x * q.x * 1400.0) * pow(max(0.0, 1.0 - abs(q.y)), 2.0);
    vec2 d = vec2(q.x + q.y, q.x - q.y) * 0.7071;
    float diag = (exp(-d.y * d.y * 2600.0) * pow(max(0.0, 1.0 - abs(d.x) * 2.2), 2.0)
      + exp(-d.x * d.x * 2600.0) * pow(max(0.0, 1.0 - abs(d.y) * 2.2), 2.0)) * 0.45;
    float halo = exp(-r2 * 9.0) * 0.22;
    float i = core * 1.6 + spikes + diag + halo;
    vec3 col = mix(uGold, uLight, clamp(core * 1.4 + spikes * 0.5, 0.0, 1.0));
    gl_FragColor = vec4(col * i * vIntensity, 0.0);
  }
`;function ps(e,t){let n=new Float32Array(e*4),r=new Float32Array(e),i=new Float32Array(e),a=new he,o=new B(1,1);a.index=o.index,a.setAttribute(`position`,o.getAttribute(`position`)),a.setAttribute(`uv`,o.getAttribute(`uv`));let s=new H(n,4).setUsage(W),c=new H(r,1).setUsage(W),l=new H(i,1).setUsage(W);a.setAttribute(`aStar`,s),a.setAttribute(`aSpin`,c),a.setAttribute(`aSize`,l),a.instanceCount=e;let u=new V(a,q({uniforms:{uGold:{value:t.gold},uLight:{value:t.light}},vertexShader:ds,fragmentShader:fs}));return u.frustumCulled=!1,{mesh:u,star:n,spin:r,size:i,flush:()=>{s.needsUpdate=!0,c.needsUpdate=!0,l.needsUpdate=!0}}}function ms(e){let{mesh:t,star:n,spin:r,size:i,flush:a}=ps(us,e);t.renderOrder=J.glints;let o=new Float32Array(us),s=new Float32Array(us),c=new Float32Array(us),l=new Float32Array(us),u=new Float32Array(us),d=0;return{mesh:t,spawn:(e,t,i=1,a=.55,f=0)=>{let p=d;d=(d+1)%us,n.set([e.x,e.y,e.z,0],p*4),o[p]=-f,s[p]=a,c[p]=i,l[p]=t,u[p]=(Math.random()-.5)*1.2,r[p]=Math.random()*.4-.2},update:e=>{for(let t=0;t<us;t++){if(s[t]<=0||(o[t]+=e,o[t]<0))continue;let a=o[t]/s[t];if(a>=1){s[t]=0,n[t*4+3]=0;continue}let d=a<.25?Math.sin(a/.25*Math.PI*.5):(1-(a-.25)/.75)**1.6;n[t*4+3]=d*c[t],i[t]=l[t]*(.55+.45*d),r[t]+=u[t]*e}a()}}}var hs=240,gs=`
  attribute float aTint;
  varying vec3 vLocal;
  varying vec3 vLocalNormal;
  varying vec3 vAxisX;
  varying vec3 vAxisY;
  varying vec3 vAxisZ;
  varying vec3 vViewDir;
  varying float vTint;
  void main() {
    vLocal = position;
    vLocalNormal = normal;
    mat4 model = modelMatrix * instanceMatrix;
    mat3 toView = mat3(viewMatrix) * mat3(model);
    vAxisX = normalize(toView * vec3(1.0, 0.0, 0.0));
    vAxisY = normalize(toView * vec3(0.0, 1.0, 0.0));
    vAxisZ = normalize(toView * vec3(0.0, 0.0, 1.0));
    vec4 mv = viewMatrix * model * vec4(position, 1.0);
    vViewDir = normalize(-mv.xyz);
    vTint = aTint;
    gl_Position = projectionMatrix * mv;
  }
`,_s=`
  uniform vec3 uGold;
  uniform vec3 uDeep;
  uniform vec3 uLight;
  uniform float uSweep;
  uniform vec3 uKey;
  uniform sampler2D uEmboss;
  uniform vec4 uEmbossRect;
  uniform vec2 uEmbossScale;
  uniform float uHasEmboss;
  varying vec3 vLocal;
  varying vec3 vLocalNormal;
  varying vec3 vAxisX;
  varying vec3 vAxisY;
  varying vec3 vAxisZ;
  varying vec3 vViewDir;
  varying float vTint;
  ${$i}

  float faceHeight(vec2 p) {
    float r = length(p);
    float rim = smoothstep(0.78, 0.85, r) * (1.0 - smoothstep(0.93, 0.99, r));
    float bead = exp(-pow((r - 0.7) / 0.022, 2.0)) * 0.45;
    float symbol = 0.0;
    if (uHasEmboss > 0.5 && r < 0.66) {
      // An explicit level: this runs in a branch, where implicit derivatives are undefined.
      vec2 g = clamp(0.5 + p * uEmbossScale, 0.0, 1.0);
      symbol = textureLod(uEmboss, mix(uEmbossRect.xy, uEmbossRect.zw, g), 2.0).g;
    }
    return rim + bead + symbol * 0.85;
  }

  void main() {
    vec3 ln = normalize(vLocalNormal);
    vec3 nl;
    vec3 tint;
    if (abs(ln.y) > 0.5) {
      float side = sign(ln.y);
      vec2 p = vec2(vLocal.x * side, -vLocal.z);
      float e = 0.025;
      float h = faceHeight(p);
      float hx = (faceHeight(p + vec2(e, 0.0)) - h) / e;
      float hz = (faceHeight(p + vec2(0.0, e)) - h) / e;
      nl = normalize(vec3(-hx * 0.07 * side, side, hz * 0.07));
      tint = mix(uGold, uLight, h * 0.12);
    } else {
      float a = atan(vLocal.z, vLocal.x);
      vec3 radial = normalize(vec3(vLocal.x, 0.0, vLocal.z));
      vec3 tangent = vec3(-radial.z, 0.0, radial.x);
      nl = normalize(radial + tangent * cos(a * 80.0) * 0.35);
      tint = uDeep;
    }
    vec3 n = normalize(nl.x * vAxisX + nl.y * vAxisY + nl.z * vAxisZ);
    vec3 v = normalize(vViewDir);
    vec3 col = goldShade(n, v, tint, uSweep) * (0.88 + vTint * 0.24);
    float spec = pow(max(dot(reflect(-v, n), uKey), 0.0), 48.0);
    col += uLight * spec * 1.5;
    gl_FragColor = vec4(col, 1.0);
  }
`,vs=(e,t)=>e+Math.random()*(t-e);function ys(e){let t=new Fe(1,1,.13,40,1,!1),n=new Float32Array(hs).map(()=>Math.random());t.setAttribute(`aTint`,new H(n,1));let r={uGold:{value:e.gold},uDeep:{value:e.deep},uLight:{value:e.light},uSweep:{value:0},uKey:{value:new G(.35,.62,.7).normalize()},uEmboss:{value:e.emboss?.texture??null},uEmbossRect:{value:e.emboss?.rect??new K},uEmbossScale:{value:e.emboss?.scale??new U(.5,.5)},uHasEmboss:{value:+!!e.emboss}},i=q({uniforms:r,vertexShader:gs,fragmentShader:_s});i.depthTest=!0,i.depthWrite=!0;let a=new qe(t,i,hs);a.frustumCulled=!1,a.renderOrder=J.coins,a.instanceMatrix.setUsage(W),a.count=0;let o=ps(hs,{gold:e.gold,light:e.light});o.mesh.renderOrder=J.glints;let s=Array.from({length:hs},()=>({pos:new G,vel:new G,rot:new Te,axis:new G(1,0,0),spin:0,radius:16,age:0,life:0,drag:.4,active:!1})),c=0,l=(e,t,n,r=.35)=>{let i=s[c];c=(c+1)%hs,i.pos.copy(e),i.vel.copy(t),i.rot.setFromEuler(new Le(vs(0,6.28),vs(0,6.28),vs(0,6.28))),i.axis.set(vs(-1,1),vs(-.4,.4),vs(-1,1)).normalize(),i.spin=vs(7,17)*(Math.random()<.5?-1:1),i.radius=vs(12.5,18.5),i.age=0,i.life=n,i.drag=r,i.active=!0},u=new G,d=new G,f=(e,t,n=1)=>{for(let r=0;r<t;r++){let t=vs(.08,Math.PI-.08),r=vs(380,1050)*n;u.set(Math.cos(t)*r*1.15,Math.sin(t)*r*.95+120,vs(0,520)*n),d.copy(e).add(new G(vs(-30,30),vs(-10,10),vs(0,20))),l(d,u,vs(2.2,3.2))}},p=[],m=(e,t,n=28)=>{p.push({kind:`fountain`,origin:e.clone(),rate:n,left:t,carry:0})},h=(e,t=30)=>{p.push({kind:`rain`,origin:new G,rate:t,left:e,carry:0})},g=()=>e.viewport.height*1.55,_=new ze,v=new G,y=new Te,b=new G,x=new G,S=new G(0,0,1),C=r.uKey.value;return{mesh:a,glints:o.mesh,burst:f,fountain:m,rain:h,update:(t,n)=>{r.uSweep.value=Math.sin(n*.7)*.6;for(let n of p)if(!(n.left<=0))for(n.left-=t,n.carry+=n.rate*t;n.carry>=1;)if(--n.carry,n.kind===`fountain`)u.set(vs(-260,260),vs(900,1300),vs(0,260)),l(d.copy(n.origin).add(new G(vs(-40,40),0,vs(0,30))),u,vs(2,2.6));else{let{width:t,height:n}=e.viewport;d.set(vs(-t*.55,t*.55),n*.5+vs(40,160),vs(-340,340)),u.set(vs(-60,60),vs(-420,-160),0),l(d,u,4.5,.2)}let i=g(),c=-e.viewport.height*.5-120,f=0;for(let e of s){if(!e.active)continue;if(e.age+=t,e.age>=e.life||e.pos.y<c){e.active=!1;continue}e.vel.y-=i*t,e.vel.multiplyScalar(Math.exp(-e.drag*t)),e.pos.addScaledVector(e.vel,t),y.setFromAxisAngle(e.axis,e.spin*t),e.rot.premultiply(y);let n=Math.min(1,e.age/.08);v.setScalar(e.radius*n),_.compose(e.pos,e.rot,v),a.setMatrixAt(f,_),b.set(0,1,0).applyQuaternion(e.rot),b.z<0&&b.negate(),x.copy(S).reflect(b).negate();let r=Math.max(x.dot(C),0)**40;o.star.set([e.pos.x,e.pos.y,e.pos.z+2,r>.04?r*1.2:0],f*4),o.size[f]=e.radius*3.4,o.spin[f]=e.radius,f++}a.count=f,a.instanceMatrix.needsUpdate=!0;for(let e=f;e<hs;e++)o.star[e*4+3]=0;o.flush()},get active(){return s.some(e=>e.active)||p.some(e=>e.left>0)}}}var bs=2.35,xs=512,Ss=Math.round(xs/bs),Cs=`#2e774b`,ws=`#78b979`,Ts=`#9dd196`,Es=`#2a6a43`,Ds=`#eef8e8`,Os=`Poppins, Oswald, Arial, sans-serif`,ks=15,As=12;function js(e,t,n){e.font=`700 100px ${Os}`;let r=e.measureText(t);e.font=`700 ${(100*n/(r.actualBoundingBoxAscent+r.actualBoundingBoxDescent)).toFixed(2)}px ${Os}`,e.textAlign=`left`,e.textBaseline=`alphabetic`;let i=e.measureText(t);return{left:i.actualBoundingBoxLeft,right:i.actualBoundingBoxRight,ascent:i.actualBoundingBoxAscent,descent:i.actualBoundingBoxDescent}}function Ms(e,t,n,r,i){e.fillText(t,r-(n.right-n.left)/2,i+(n.ascent-n.descent)/2)}function Ns(e,t){e.fillStyle=Cs,e.fillRect(0,0,xs,Ss);let n=e.createLinearGradient(ks,0,497,0);n.addColorStop(0,ws),n.addColorStop(.5,Ts),n.addColorStop(1,ws),e.fillStyle=n,e.beginPath(),e.roundRect(ks,ks,482,188,As),e.fill(),t(e);let r=Ss*.13,i=js(e,`100`,r),a=i.left+i.right;e.fillStyle=Es,Ms(e,`100`,i,28+a/2,42.17),Ms(e,`100`,i,484-a/2,190-r/2)}function Ps(e){let t=Ss*.34;e.fillStyle=Cs,e.beginPath(),e.arc(xs/2,Ss/2,t,0,Math.PI*2),e.fill(),e.strokeStyle=Ds,e.lineWidth=3.5,e.beginPath(),e.arc(xs/2,Ss/2,66.12,0,Math.PI*2),e.stroke();let n=js(e,`$`,t*1.12);e.fillStyle=Ds,Ms(e,`$`,n,xs/2,Ss/2)}function Fs(e){let t=xs*.34,n=Ss*.46;e.fillStyle=Cs,e.beginPath(),e.roundRect(xs/2-t/2,Ss/2-n/2,t,n,n/2),e.fill(),e.strokeStyle=Ds,e.lineWidth=3.5,e.beginPath(),e.roundRect(176.95999999999998,66.86,158.08,84.28,n/2-8),e.stroke();let r=js(e,`100`,n*.4);e.fillStyle=Ds,Ms(e,`100`,r,xs/2,Ss/2)}var Is=null;function Ls(){return Is||=(async()=>{try{await document.fonts?.load(`700 64px Poppins`,`$100`)}catch{}let e=document.createElement(`canvas`);e.width=xs,e.height=436;let t=e.getContext(`2d`);return Ns(t,Ps),t.translate(0,Ss),Ns(t,Fs),{map:e}})()}var Rs=110,zs=`
  attribute vec4 aBend;
  attribute float aTwist;
  uniform float uTime;
  varying vec2 vUv;
  varying vec3 vNormal;
  varying vec3 vViewPos;
  void main() {
    vUv = uv;
    vec3 p = position;
    float x = p.x;
    float wave = x * 7.0 + aBend.w * uTime + aBend.z;
    float env = 0.35 + 1.3 * x * x;
    p.z += aBend.x * (x * x - 0.0833) + aBend.y * sin(wave) * env + aTwist * x * p.y;
    float dzdx = aBend.x * 2.0 * x + aBend.y * (7.0 * cos(wave) * env + sin(wave) * 2.6 * x) + aTwist * p.y;
    float dzdy = aTwist * x;
    mat4 model = modelMatrix * instanceMatrix;
    vec4 mv = viewMatrix * model * vec4(p, 1.0);
    vViewPos = mv.xyz;
    vNormal = normalize(mat3(viewMatrix) * mat3(model) * vec3(-dzdx, -dzdy, 1.0));
    gl_Position = projectionMatrix * mv;
  }
`,Bs=`
  uniform sampler2D uMap;
  uniform vec3 uLight;
  uniform vec3 uRim;
  varying vec2 vUv;
  varying vec3 vNormal;
  varying vec3 vViewPos;

  void main() {
    vec3 n = normalize(vNormal) * (gl_FrontFacing ? 1.0 : -1.0);
    vec3 v = normalize(-vViewPos);
    float ndv = clamp(dot(n, v), 0.0, 1.0);
    // The front is the texture's top half; the back its bottom half, seen mirrored.
    vec2 uv = gl_FrontFacing ? vec2(vUv.x, 0.5 + vUv.y * 0.5) : vec2(1.0 - vUv.x, vUv.y * 0.5);
    vec3 col = texture2D(uMap, uv).rgb;

    // Light: a key from the top right, a soft fill from the left, light through the paper from behind.
    vec3 keyDir = normalize(vec3(0.3, 0.75, 0.6));
    vec3 fillDir = normalize(vec3(-0.65, 0.15, 0.75));
    float wrap = clamp((dot(n, keyDir) + 0.3) / 1.3, 0.0, 1.0);
    float fill = clamp(dot(n, fillDir), 0.0, 1.0) * 0.22;
    vec3 lit = col * (0.3 + 0.72 * wrap + fill * 0.8);
    lit += col * vec3(1.0, 0.95, 0.84) * clamp(-dot(n, keyDir), 0.0, 1.0) * 0.3;
    lit += uLight * pow(max(dot(n, normalize(keyDir + v)), 0.0), 24.0) * 0.12;
    // The scene's glow catching the note as it turns edge-on.
    lit += uRim * pow(1.0 - ndv, 3.0) * 0.16;

    vec2 edge = min(vUv, 1.0 - vUv) / max(fwidth(vUv), vec2(1e-5));
    float cover = clamp(min(edge.x, edge.y), 0.0, 1.0);
    gl_FragColor = vec4(lit * cover, cover);
  }
`,Y=(e,t)=>e+Math.random()*(t-e);function Vs(e){let t=new We(e.art.map);t.generateMipmaps=!0,t.minFilter=xe,t.anisotropy=8;let n={uMap:{value:t},uLight:{value:e.light},uRim:{value:e.rim},uTime:{value:0}},r=q({uniforms:n,vertexShader:zs,fragmentShader:Bs,side:2});r.depthTest=!0,r.depthWrite=!0;let i=new B(1,1/bs,14,4),a=new Float32Array(440),o=new Float32Array(Rs),s=new H(a,4).setUsage(W),c=new H(o,1).setUsage(W);i.setAttribute(`aBend`,s),i.setAttribute(`aTwist`,c);let l=new qe(i,r,Rs);l.frustumCulled=!1,l.renderOrder=J.bills,l.instanceMatrix.setUsage(W),l.count=0;let u=Array.from({length:Rs},()=>({pos:new G,vel:new G,rot:new Te,flutter:0,turn:0,sway:0,phase:0,width:62,age:0,life:0,bow:0,bowRate:1,wave:0,waveSpeed:6,twist:0,active:!1})),d=0,f=0,p=(e,t,n)=>{let r=u[d];d=(d+1)%Rs,r.pos.copy(e),r.vel.copy(t),r.rot.setFromEuler(new Le(Y(-1.2,1.2),Y(-1.2,1.2),Y(0,6.28))),r.flutter=Y(4,9)*(Math.random()<.5?-1:1),r.turn=Y(-1.2,1.2),r.sway=Y(60,140),r.phase=Y(0,6.28),r.width=Y(56,70),r.age=0,r.life=n,r.bow=Y(.08,.2)*(Math.random()<.5?-1:1),r.bowRate=Y(1.5,3.5),r.wave=Y(.012,.03),r.waveSpeed=Y(5,10)*(Math.random()<.5?-1:1),r.twist=Y(-.3,.3),r.active=!0},m=new G,h=new G,g=(e,t,n=1)=>{for(let r=0;r<t;r++){let t=Y(.15,Math.PI-.15),r=Y(420,900)*n;m.set(Math.cos(t)*r*1.2,Math.sin(t)*r,Y(60,420)),p(h.copy(e).add(new G(Y(-24,24),Y(-8,8),Y(0,40))),m,6)}},_=0,v=0,y=0,b=(e,t=14)=>{_=e,v=t},x=[],S=(e,t,n=16)=>{x.push({origin:e.clone(),left:t,rate:n,carry:0})},C=new ze,w=new G,T=new Te,E=new G(1,0,0),D=new G(0,0,1);return{mesh:l,burst:g,rain:b,fountain:S,update:t=>{let{width:r,height:i}=e.viewport;if(f+=t,n.uTime.value=f,_>0)for(_-=t,y+=v*t;y>=1;)--y,h.set(Y(-r*.55,r*.55),i*.5+Y(40,140),Y(-340,320)),p(h,m.set(Y(-40,40),Y(-160,-60),0),9);for(let e of x)if(!(e.left<=0))for(e.left-=t,e.carry+=e.rate*t;e.carry>=1;)--e.carry,m.set(Y(-280,280),Y(950,1300),Y(0,240)),p(h.copy(e.origin).add(new G(Y(-40,40),0,Y(0,30))),m,6);let d=0;for(let e of u){if(!e.active)continue;if(e.age+=t,e.age>=e.life||e.pos.y<-i*.5-140){e.active=!1;continue}e.vel.y-=560*t,e.vel.multiplyScalar(Math.exp(-2.5*t)),e.vel.x+=Math.sin(e.age*2.4+e.phase)*e.sway*t*2.5,e.pos.addScaledVector(e.vel,t),e.rot.multiply(T.setFromAxisAngle(E,e.flutter*t)),e.rot.premultiply(T.setFromAxisAngle(D,e.turn*t));let n=Math.min(1,e.age/.1);w.set(e.width*n,e.width*n,e.width*n),C.compose(e.pos,e.rot,w),l.setMatrixAt(d,C);let r=.6+Math.min(1,e.vel.length()/700)*.8;a[d*4]=e.bow*Math.sin(e.age*e.bowRate+e.phase),a[d*4+1]=e.wave*r,a[d*4+2]=e.phase,a[d*4+3]=e.waveSpeed,o[d]=e.twist*Math.cos(e.age*e.bowRate*.7+e.phase),d++}l.count=d,l.instanceMatrix.needsUpdate=!0,s.needsUpdate=!0,c.needsUpdate=!0},get active(){return _>0||x.some(e=>e.left>0)||u.some(e=>e.active)}}}var Hs=8,Us=e=>1-(1-e)**3,Ws=`
  uniform float uProgress;
  uniform float uIntensity;
  uniform float uThickness;
  uniform vec3 uGold;
  uniform vec3 uLight;
  varying vec2 vUv;
  void main() {
    vec2 q = (vUv - 0.5) * 2.0;
    float d = length(q);
    float r = uProgress;
    float w = uThickness * (1.0 - uProgress * 0.6);
    float ring = exp(-pow((d - r) / w, 2.0));
    float inner = exp(-pow((d - r + w * 0.9) / (w * 0.6), 2.0));
    float fill = (1.0 - smoothstep(0.0, r, d)) * pow(1.0 - uProgress, 4.0) * 0.18;
    float fade = pow(1.0 - uProgress, 1.6);
    vec3 col = uGold * ring + uLight * inner * 0.8 + uGold * fill;
    gl_FragColor = vec4(col * uIntensity * fade, 0.0);
  }
`;function Gs(e){let t=new Ke,n=Array.from({length:Hs},()=>{let n={uProgress:{value:0},uIntensity:{value:0},uThickness:{value:.03},uGold:{value:e.gold},uLight:{value:e.light}},r=new V(new B(1,1),q({uniforms:n,vertexShader:Zi,fragmentShader:Ws}));return r.renderOrder=J.shockwave,r.visible=!1,t.add(r),{mesh:r,uniforms:n,t:-1,duration:.6,radius:100,intensity:1}}),r=0;return{group:t,spawn:(t,i,a=.6,o=1,s=.035,c)=>{let l=n[r];r=(r+1)%Hs,l.uniforms.uGold.value=c??e.gold,l.mesh.position.copy(t),l.mesh.scale.set(i*2,i*2,1),l.t=0,l.duration=a,l.intensity=o,l.uniforms.uThickness.value=s,l.mesh.visible=!0},update:e=>{for(let t of n)t.t<0||(t.t+=e/t.duration,t.t>=1?(t.t=-1,t.mesh.visible=!1):(t.uniforms.uProgress.value=Us(t.t),t.uniforms.uIntensity.value=t.intensity))}}}var Ks=`
  uniform float uIntensity;
  uniform vec2 uSize;
  uniform vec3 uGold;
  uniform vec3 uLight;
  varying vec2 vUv;
  void main() {
    vec2 p = (vUv - 0.5) * uSize;
    float along = 1.0 / (1.0 + pow(abs(p.x) / (uSize.x * 0.07), 1.6));
    float core = exp(-p.y * p.y / 3.2);
    float halo = exp(-p.y * p.y / 90.0) * 0.35;
    vec3 col = mix(uGold, uLight, core * along);
    gl_FragColor = vec4(col * along * (core + halo) * uIntensity, 0.0);
  }
`,qs=`
  uniform float uIntensity;
  uniform float uAngle;
  uniform vec3 uGold;
  uniform vec3 uLight;
  varying vec2 vUv;
  void main() {
    vec2 q = (vUv - 0.5) * 2.0;
    float r = length(q);
    float a = atan(q.y, q.x) + uAngle;
    float spikes = pow(max(0.0, cos(a * 3.0)), 60.0) * exp(-r * 2.6) * 0.8;
    float bloom = exp(-r * r * 7.0) * 0.7 + exp(-r * 5.0) * 0.25;
    vec3 col = mix(uGold, uLight, exp(-r * r * 30.0));
    gl_FragColor = vec4(col * (bloom + spikes) * uIntensity * (1.0 - smoothstep(0.85, 1.0, r)), 0.0);
  }
`,Js=`
  uniform float uIntensity;
  uniform vec3 uTint;
  varying vec2 vUv;
  void main() {
    float r = length((vUv - 0.5) * 2.0);
    float disc = (1.0 - smoothstep(0.82, 1.0, r)) * (0.35 + 0.65 * smoothstep(0.55, 0.95, r));
    gl_FragColor = vec4(uTint * disc * uIntensity, 0.0);
  }
`;function Ys(e){let t=new Ke,n=(e,n)=>{let r=new V(new B(1,1),q({uniforms:n,vertexShader:Zi,fragmentShader:e}));return r.renderOrder=J.flare,t.add(r),r},r={uIntensity:{value:0},uSize:{value:new U(1,1)},uGold:{value:e.gold},uLight:{value:e.light}},i=n(Ks,r),a={uIntensity:{value:0},uAngle:{value:0},uGold:{value:e.gold},uLight:{value:e.light}},o=n(qs,a),s=[{k:1.35,size:70,tint:e.gold,gain:.5},{k:1.8,size:140,tint:e.deep,gain:.35},{k:2.5,size:46,tint:e.light,gain:.45}].map(e=>{let t={uIntensity:{value:0},uTint:{value:e.tint}};return{...e,mesh:n(Js,t),uniforms:t}}),c=new G,l=0,u=0,d=()=>{let{width:t}=e.viewport;i.position.set(c.x,c.y,c.z+1),i.scale.set(t*1.5,120,1),r.uSize.value.set(t*1.5,120),o.position.copy(c),o.scale.set(520,520,1);for(let e of s)e.mesh.position.set(c.x-c.x*e.k,c.y-c.y*e.k,c.z),e.mesh.scale.set(e.size,e.size,1)};return{group:t,setSource:e=>{c.copy(e),d()},flash:e=>{l=Math.max(l,e)},setIdle:e=>{u=e},update:(e,n)=>{l*=Math.exp(-e/.38);let i=u*(.75+.25*Math.sin(n*2.1));r.uIntensity.value=l*1.1+i,a.uIntensity.value=l*.9+i*.35,a.uAngle.value=n*.15;for(let e of s)e.uniforms.uIntensity.value=l*e.gain*.25+i*e.gain*.15;t.visible=r.uIntensity.value>.002}}}var Xs=160,Zs=`
  attribute vec3 aCentre;
  attribute vec4 aLine;
  attribute vec4 aTint;
  varying vec2 vQuad;
  varying vec4 vTint;
  void main() {
    vQuad = uv;
    vTint = aTint;
    float angle = aLine.x;
    float r0 = aLine.y;
    float len = aLine.z;
    float width = aLine.w;
    vec2 dir = vec2(cos(angle), sin(angle));
    vec2 perp = vec2(-dir.y, dir.x);
    // A wedge: a point at the inner end, its full width at the outer end.
    float along = r0 + uv.x * len;
    float side = (uv.y - 0.5) * width * (0.15 + 0.85 * uv.x);
    vec3 pos = aCentre + vec3(dir * along + perp * side, 0.0);
    gl_Position = projectionMatrix * modelViewMatrix * vec4(pos, 1.0);
    if (aTint.a <= 0.001) gl_Position = vec4(2.0, 2.0, 2.0, 1.0);
  }
`,Qs=`
  varying vec2 vQuad;
  varying vec4 vTint;
  void main() {
    float across = 1.0 - pow(abs(vQuad.y - 0.5) * 2.0, 2.0);
    float along = smoothstep(0.0, 0.25, vQuad.x) * smoothstep(1.0, 0.7, vQuad.x);
    gl_FragColor = vec4(vTint.rgb * across * along * vTint.a, 0.0);
  }
`,$s=(e,t)=>e+Math.random()*(t-e);function ec(e){let t=new Float32Array(480),n=new Float32Array(640),r=new Float32Array(640),i=new Float32Array(Xs),a=new Float32Array(Xs),o=new Float32Array(Xs),s=new Float32Array(Xs),c=new Float32Array(Xs),l=0,u=new he,d=new B(1,1);u.index=d.index,u.setAttribute(`position`,d.getAttribute(`position`)),u.setAttribute(`uv`,d.getAttribute(`uv`));let f=new H(t,3).setUsage(W),p=new H(n,4).setUsage(W),m=new H(r,4).setUsage(W);u.setAttribute(`aCentre`,f),u.setAttribute(`aLine`,p),u.setAttribute(`aTint`,m),u.instanceCount=Xs;let h=new V(u,q({vertexShader:Zs,fragmentShader:Qs}));h.frustumCulled=!1,h.renderOrder=J.sparks-.5;let g=(e,u,d,f,p,m,h,g,_,v=0)=>{let y=l;l=(l+1)%Xs,t.set([e.x,e.y,e.z],y*3),n.set([u,d,f,p],y*4),r.set([g.r,g.g,g.b,0],y*4),i[y]=m,a[y]=f/h,o[y]=-v,s[y]=h,c[y]=_};return{mesh:h,burst:(t,n,r,i=1)=>{for(let a=0;a<n;a++){let o=a/n*Math.PI*2+$s(-.12,.12),s=Math.random()<.3?e.gold:e.light,c=r*$s(.12,.3);g(t,o,c,r*$s(.25,.55),$s(3,7),r*$s(1.4,2.2),$s(.28,.42),s,i,$s(0,.03))}},converge:(t,n,r,i=70)=>{let a=Math.round(i*r);for(let i=0;i<a;i++){let o=$s(0,Math.PI*2),s=n*$s(.35,.6);g(t,o,n*$s(1,1.3),s,$s(2,4.5),-n*$s(1.6,2.4),$s(.22,.32),e.light,.55,i/a*r)}},focus:(t,n,r,i=1,a=.55)=>{for(let o=0;o<r;o++){let r=$s(0,Math.PI*2),o=n*$s(.35,.6);g(t,r,n*$s(1,1.3),o,$s(2,4.5)*i,-n*$s(1.6,2.4),$s(.22,.32),e.light,a)}},streak:(t,n,r,i,a=.7,o=.3)=>{for(let s=0;s<r;s++){let r=Math.random()<.35?e.gold:e.light;g(t,n+$s(-o,o),i*$s(.1,.25),i*$s(.35,.6),$s(2,4),i*$s(1.2,2),$s(.16,.24),r,a)}},clear:()=>{s.fill(0);for(let e=0;e<Xs;e++)r[e*4+3]=0;m.needsUpdate=!0},update:e=>{if(!(e<=0)){for(let t=0;t<Xs;t++){if(s[t]<=0||(o[t]+=e,o[t]<0))continue;let l=o[t]/s[t];l>=1||n[t*4+1]<0?(s[t]=0,r[t*4+3]=0):(n[t*4+1]+=i[t]*e,n[t*4+2]=Math.max(4,n[t*4+2]-a[t]*e*.5),r[t*4+3]=c[t]*(l<.15?l/.15:1-(l-.15)/.85))}f.needsUpdate=!0,p.needsUpdate=!0,m.needsUpdate=!0}}}}var tc=6,nc=e=>1-(1-e)**3,rc=`
  uniform float uRadius;
  uniform float uWidth;
  uniform float uSize;
  uniform float uCell;
  uniform float uFade;
  uniform vec3 uColor;
  uniform vec3 uInk;
  varying vec2 vUv;
  void main() {
    vec2 p = (vUv - 0.5) * uSize;
    float d = length(p);
    float ring = exp(-pow((d - uRadius) / uWidth, 2.0));
    vec2 cell = mod(p, uCell) - uCell * 0.5;
    float radius = uCell * 0.42 * ring;
    float dist = length(cell);
    float dot1 = 1.0 - smoothstep(radius - 1.0, radius, dist);
    float rim = (1.0 - smoothstep(radius + 0.4, radius + 1.6, dist)) * (1.0 - dot1);
    float a = (dot1 + rim * 0.85) * uFade * step(0.05, ring);
    vec3 col = mix(uInk, uColor, dot1);
    gl_FragColor = vec4(col * a, a);
  }
`;function ic(e){let t=new Ke,n=Array.from({length:tc},()=>{let n={uRadius:{value:0},uWidth:{value:30},uSize:{value:100},uCell:{value:16},uFade:{value:0},uColor:{value:e.gold},uInk:{value:e.ink}},r=new V(new B(1,1),q({uniforms:n,vertexShader:Zi,fragmentShader:rc}));return r.renderOrder=J.shockwave,r.visible=!1,t.add(r),{mesh:r,uniforms:n,t:-1,duration:.5,reach:100}}),r=0;return{group:t,spawn:(e,t,i=.55,a=16)=>{let o=n[r];r=(r+1)%tc,o.mesh.position.copy(e),o.mesh.scale.set(t*2.3,t*2.3,1),o.uniforms.uSize.value=t*2.3,o.uniforms.uCell.value=a,o.t=0,o.duration=i,o.reach=t,o.mesh.visible=!0},update:e=>{for(let t of n){if(t.t<0)continue;if(t.t+=e/t.duration,t.t>=1){t.t=-1,t.mesh.visible=!1;continue}let n=nc(t.t);t.uniforms.uRadius.value=n*t.reach,t.uniforms.uWidth.value=t.reach*(.035+.05*n),t.uniforms.uFade.value=(1-t.t)**1.3}}}}var ac=40,oc=6,sc=240,cc=`
  attribute vec4 aSeg;
  attribute vec4 aLook;
  varying vec2 vP;
  varying vec4 vSeg;
  varying vec4 vLook;
  void main() {
    vec2 a = aSeg.xy;
    vec2 b = aSeg.zw;
    vec2 d = b - a;
    float len = max(length(d), 0.001);
    vec2 t = d / len;
    vec2 n = vec2(-t.y, t.x);
    float w = aLook.x + 1.5;
    vec2 p = a + t * mix(-w, len + w, uv.x) + n * mix(-w, w, uv.y);
    vP = p;
    vSeg = aSeg;
    vLook = aLook;
    gl_Position = projectionMatrix * modelViewMatrix * vec4(p, aLook.w, 1.0);
    if (aLook.z <= 0.001) gl_Position = vec4(2.0, 2.0, 2.0, 1.0);
  }
`,lc=`
  uniform vec3 uFill;
  uniform vec3 uCore;
  uniform vec3 uInk;
  varying vec2 vP;
  varying vec4 vSeg;
  varying vec4 vLook;
  float segDistance(vec2 p, vec2 a, vec2 b) {
    vec2 pa = p - a;
    vec2 ba = b - a;
    float h = clamp(dot(pa, ba) / max(dot(ba, ba), 0.0001), 0.0, 1.0);
    return length(pa - ba * h);
  }
  void main() {
    float d = segDistance(vP, vSeg.xy, vSeg.zw);
    float w = vLook.x;
    float body = 1.0 - smoothstep(w - 1.0, w + 1.0, d);
    vec3 col = vLook.y < 0.5 ? uInk : mix(uFill, uCore, 1.0 - smoothstep(0.0, w * 0.9, d));
    float a = body * vLook.z;
    gl_FragColor = vec4(col * a, a);
  }
`,uc=(e,t)=>e+Math.random()*(t-e);function dc(e){let t=new Float32Array(1920),n=new Float32Array(1920),r=new he,i=new B(1,1);r.index=i.index,r.setAttribute(`position`,i.getAttribute(`position`)),r.setAttribute(`uv`,i.getAttribute(`uv`));let a=new H(t,4).setUsage(W),o=new H(n,4).setUsage(W);r.setAttribute(`aSeg`,a),r.setAttribute(`aLook`,o),r.instanceCount=480;let s={uFill:{value:e.fill},uCore:{value:e.core},uInk:{value:e.ink}},c=new V(r,q({uniforms:s,vertexShader:cc,fragmentShader:lc}));c.frustumCulled=!1,c.renderOrder=J.sparks+.5;let l=new Float32Array(ac),u=new Float32Array(ac),d=0,f=!1,p=(e,t)=>{for(let r=0;r<oc;r++)n[(e*oc+r)*4+2]=t,n[(sc+e*oc+r)*4+2]=t},m=(e,r,i,a=.09)=>{let o=d;d=(d+1)%ac;let s=r.x-e.x,c=r.y-e.y,p=Math.hypot(s,c),m=-c/(p||1),h=s/(p||1),g=e.x,_=e.y;for(let r=0;r<oc;r++){let a=(r+1)/oc,l=r===5?0:uc(-.22,.22)*p,u=e.x+s*a+m*l,d=e.y+c*a+h*l,f=i*(1-a*.55),v=e.z+2,y=(o*oc+r)*4,b=(sc+o*oc+r)*4;t.set([g,_,u,d],y),t.set([g,_,u,d],b),n.set([f+2.4,0,1,v],y),n.set([f,1,1,v+.1],b),g=u,_=d}l[o]=0,u[o]=a,f=!0},h=new G,g=new G;return{mesh:c,bolt:m,crackle:(e,t,n,r,i=4)=>{for(let a=0;a<n;a++){let n=uc(0,Math.PI*2),a=n+uc(-.35,.35);h.set(e.x+Math.cos(n)*t*uc(.75,.95),e.y+Math.sin(n)*t*uc(.75,.95),e.z+4);let o=t+r*uc(.5,1);g.set(e.x+Math.cos(a)*o,e.y+Math.sin(a)*o,h.z),m(h,g,i*uc(.7,1.15),uc(.06,.11))}},update:e=>{if(!(e<=0)){for(let t=0;t<ac;t++)u[t]<=0||(l[t]+=e,l[t]>=u[t]&&(u[t]=0,p(t,0)),f=!0);f&&(f=!1,a.needsUpdate=!0,o.needsUpdate=!0)}}}}var fc=512,pc=`
  attribute vec4 aDust;
  attribute vec3 aLook;
  varying vec2 vQuad;
  varying vec3 vLook;
  void main() {
    vQuad = uv * 2.0 - 1.0;
    vLook = aLook;
    vec4 vp = modelViewMatrix * vec4(aDust.xyz, 1.0);
    gl_Position = projectionMatrix * vec4(vp.xy + vQuad * aDust.w * 4.0, vp.z, 1.0);
    if (aLook.x <= 0.002) gl_Position = vec4(2.0, 2.0, 2.0, 1.0);
  }
`,mc=`
  uniform vec3 uGold;
  uniform vec3 uLight;
  uniform vec3 uAmethyst;
  varying vec2 vQuad;
  varying vec3 vLook;
  void main() {
    float r2 = dot(vQuad, vQuad);
    float core = exp(-r2 * 26.0);
    float halo = exp(-r2 * 5.0) * 0.28;
    float glint = (exp(-vQuad.y * vQuad.y * 420.0) + exp(-vQuad.x * vQuad.x * 420.0)) * (1.0 - min(r2, 1.0)) * smoothstep(0.65, 1.0, vLook.x) * 0.45;
    vec3 tint = mix(uGold, uAmethyst, vLook.y);
    vec3 col = mix(tint, uLight, core * 0.8) * (core * 1.3 + halo + glint);
    gl_FragColor = vec4(col * vLook.x * vLook.z, 0.0);
  }
`,X=(e,t)=>e+Math.random()*(t-e);function hc(e){let t=new Float32Array(fc*4),n=new Float32Array(fc*3),r=new he,i=new B(1,1);r.index=i.index,r.setAttribute(`position`,i.getAttribute(`position`)),r.setAttribute(`uv`,i.getAttribute(`uv`));let a=new H(t,4).setUsage(W),o=new H(n,3).setUsage(W);r.setAttribute(`aDust`,a),r.setAttribute(`aLook`,o),r.instanceCount=fc;let s=new V(r,q({uniforms:{uGold:{value:e.gold},uLight:{value:e.light},uAmethyst:{value:e.amethyst}},vertexShader:pc,fragmentShader:mc}));s.frustumCulled=!1,s.renderOrder=J.dust-.5;let c=Array.from({length:fc},()=>({kind:`drift`,pos:new G,vel:new G,centre:new G,radius:0,angle:0,spin:0,rise:0,age:0,life:0,size:1,rate:1,phase:0,tint:0,bright:1,active:!1})),l=0,u=(e,t,n=0)=>{let r=c[l];return l=(l+1)%fc,r.kind=e,r.age=-n,r.life=t,r.size=e===`drift`?X(.8,1.9):X(1.3,2.9),r.rate=X(1.2,3.6),r.phase=X(0,6.28),r.tint=Math.random()<.18?X(.6,1):X(0,.15),r.bright=X(.55,1),r.active=!0,r},d={x:0,y:0,w:0,h:0,rate:0,carry:0};return{mesh:s,setDrift:(e,t,n,r)=>{Object.assign(d,{x:e.x,y:e.y,w:t,h:n,rate:r})},gather:(e,t,n,r)=>{for(let i=0;i<n;i++){let n=u(`gather`,r*X(.55,.85),X(0,r*.4));n.centre.copy(e),n.radius=t*X(.7,1.15),n.angle=X(0,Math.PI*2),n.spin=X(1.6,2.6)*(Math.random()<.5?-1:1),n.pos.set(e.x+Math.cos(n.angle)*n.radius,e.y+Math.sin(n.angle)*n.radius*.7,e.z+X(0,40))}},spiral:(e,t,n,r)=>{for(let i=0;i<t;i++){let t=u(`spiral`,X(1.6,2.6),X(0,.35));t.centre.copy(e),t.radius=n*X(.5,1.1),t.angle=X(0,Math.PI*2),t.spin=X(1.8,3)*(i%2?1:-1),t.rise=r*X(.6,1.1),t.pos.copy(e)}},shower:(e,t,n=1)=>{for(let r=0;r<t;r++){let t=u(`shower`,X(1.8,3.2),X(0,.05)),r=X(0,Math.PI*2),i=X(60,260)*n;t.pos.set(e.x+X(-10,10),e.y+X(-6,6),e.z+X(0,40)),t.vel.set(Math.cos(r)*i,Math.sin(r)*i*.8+70*n,X(-20,60))}},ring:(e,t,n)=>{for(let r=0;r<n;r++){let i=u(`wisp`,X(1.1,1.9),X(0,.04)),a=r/n*Math.PI*2+X(-.12,.12),o=X(120,240);i.pos.set(e.x+Math.cos(a)*t*.45,e.y+Math.sin(a)*t*.45*.7,e.z+X(0,30)),i.vel.set(Math.cos(a)*o,Math.sin(a)*o*.7+20,X(-10,30))}},trail:(e,t,n)=>{for(let r=0;r<t;r++){let t=u(`wisp`,X(.7,1.3));t.pos.set(e.x+X(-.5,.5)*n,e.y+X(-.5,.5)*n,e.z+X(-10,10)),t.vel.set(X(-15,15),X(-10,15),0)}},release:(e,t,n)=>{for(let r=0;r<n;r++){let n=u(`float`,X(1.1,2.1)),r=t+X(-.5,.5),i=X(50,160);n.size=X(1,2.2),n.pos.set(e.x+X(-3,3),e.y+X(-3,3),e.z+X(0,20)),n.vel.set(Math.cos(r)*i,Math.sin(r)*i*.8+X(20,60),X(0,50))}},update:(e,r)=>{if(!(e<=0)){if(d.rate>0)for(d.carry+=d.rate*e;d.carry>=1;){--d.carry;let e=u(`drift`,X(2.6,4.6));e.pos.set(d.x+X(-.5,.5)*d.w,d.y+X(-.5,.5)*d.h,X(-60,90)),e.vel.set(X(-8,8),X(10,28),0)}for(let i=0;i<fc;i++){let a=c[i];if(!a.active||(a.age+=e,a.age<0)){n[i*3]=0;continue}let o=a.age/a.life;if(o>=1){a.active=!1,n[i*3]=0;continue}let s=Math.sin(Math.PI*Math.min(1,o))**.7;if((a.kind===`wisp`||a.kind===`float`)&&(s=Math.min(1,o/.08)*(1-o)**1.3),a.kind===`drift`)a.pos.x+=(a.vel.x+Math.sin(r*.9+a.phase)*9)*e,a.pos.y+=a.vel.y*e;else if(a.kind===`gather`){let t=o*o*(3-2*o);a.angle+=a.spin*e*(1+t*2);let n=a.radius*(1-t);a.pos.set(a.centre.x+Math.cos(a.angle)*n,a.centre.y+Math.sin(a.angle)*n*.7,a.pos.z),s=Math.min(1,o/.2)*(1-o**4)}else if(a.kind===`spiral`){a.angle+=a.spin*e;let t=a.radius*(.35+.9*o);a.pos.set(a.centre.x+Math.cos(a.angle)*t,a.centre.y+a.rise*(1-(1-o)**1.6),a.centre.z+Math.sin(a.angle)*t*.5)}else a.kind===`float`?(a.vel.multiplyScalar(Math.exp(-1.8*e)),a.vel.y+=40*e,a.pos.x+=(a.vel.x+Math.sin(r*1.2+a.phase)*10)*e,a.pos.y+=a.vel.y*e,a.pos.z+=a.vel.z*e):(a.vel.multiplyScalar(Math.exp(-2.2*e)),a.vel.y-=26*e,a.pos.x+=(a.vel.x+Math.sin(r*1.4+a.phase)*12)*e,a.pos.y+=a.vel.y*e,a.pos.z+=a.vel.z*e);let l=.5+.5*Math.abs(Math.sin(r*a.rate+a.phase))**2;t.set([a.pos.x,a.pos.y,a.pos.z,a.size],i*4),n.set([s*l*a.bright,a.tint,1],i*3)}a.needsUpdate=!0,o.needsUpdate=!0}}}}var gc=`
  uniform float uFront;
  uniform float uLevel;
  uniform vec3 uGold;
  uniform vec3 uLight;
  varying vec2 vUv;
  void main() {
    float x = (vUv.x - 0.5) * 2.0;
    float down = 1.0 - vUv.y;
    float core = exp(-x * x * 30.0) * 0.5;
    float glow = exp(-x * x * 5.0) * 0.4;
    float lit = 1.0 - smoothstep(uFront - 0.06, uFront, down);
    float head = exp(-pow((down - uFront) / 0.05, 2.0)) * step(0.001, uFront);
    float pool = exp(-pow(down - 1.0, 2.0) / 0.004) * smoothstep(0.85, 1.0, uFront) * 0.8;
    // Thinner toward the source, as falling from a point.
    float taper = mix(0.55, 1.0, down);
    vec3 col = (uLight * core + mix(uGold, uLight, 0.4) * glow) * taper * (lit * 0.8 + head * 1.4) + uLight * pool * glow * 2.0;
    gl_FragColor = vec4(col * uLevel, 0.0);
  }
`,_c=e=>e*e;function vc(e){let t={uFront:{value:0},uLevel:{value:0},uGold:{value:e.gold},uLight:{value:e.light}},n=new V(new B(1,1),q({uniforms:t,vertexShader:Zi,fragmentShader:gc}));n.frustumCulled=!1,n.renderOrder=J.panel+.5,n.scale.setScalar(.001);let r=!1,i=-1,a=.1,o=-1,s=.5;return{mesh:n,pour:(e,s,c,l)=>{let u=s.x-e.x,d=s.y-e.y,f=Math.hypot(u,d);n.position.set((e.x+s.x)/2,(e.y+s.y)/2,Math.max(e.z,s.z)),n.rotation.set(0,0,Math.atan2(d,u)+Math.PI/2),n.scale.set(l,f,1),r=!0,i=0,a=Math.max(c,.01),o=-1,t.uFront.value=0,t.uLevel.value=1},fade:e=>{r&&(o=0,s=Math.max(e,.01))},update:e=>{!r||e<=0||(i>=0&&(i=Math.min(1,i+e/a),t.uFront.value=_c(i)),o>=0&&(o+=e/s,t.uLevel.value=Math.max(0,1-o),o>=1&&(r=!1,n.scale.setScalar(.001),i=-1,o=-1)))}}}var yc=`
  attribute vec4 aBeam;
  attribute vec4 aShape;
  varying vec2 vQuad;
  varying vec2 vPx;
  varying float vLight;
  varying float vSeed;
  void main() {
    vQuad = uv;
    vLight = aShape.z;
    vSeed = aShape.w;
    vec2 dir = vec2(sin(aBeam.z), cos(aBeam.z));
    vec2 side = vec2(dir.y, -dir.x);
    float halfWidth = mix(aShape.x, aShape.y, uv.y) * 0.5;
    float across = (uv.x - 0.5) * 2.0 * halfWidth;
    vPx = vec2(across, uv.y * aBeam.w);
    vec2 pos = aBeam.xy + dir * uv.y * aBeam.w + side * across;
    gl_Position = projectionMatrix * modelViewMatrix * vec4(pos, 0.0, 1.0);
    if (aShape.z <= 0.001) gl_Position = vec4(2.0, 2.0, 2.0, 1.0);
  }
`,bc=`
  uniform vec3 uGold;
  uniform vec3 uLight;
  uniform float uTime;
  varying vec2 vQuad;
  varying vec2 vPx;
  varying float vLight;
  varying float vSeed;
  ${Qi}
  void main() {
    float x = (vQuad.x - 0.5) * 2.0;
    float y = vQuad.y;
    float core = exp(-x * x * 9.0);
    float body = exp(-x * x * 2.2) * smoothstep(1.0, 0.7, abs(x));
    float along = smoothstep(0.0, 0.1, y) * pow(1.0 - y, 1.3);
    float beam = (core * 0.55 + body * 0.45) * along;
    // Dust: a speck in some cells of a grid that drifts slowly down the beam, swaying a little.
    vec2 q = vPx + vec2(sin(uTime * 0.35 + vSeed * 7.0) * 5.0, uTime * 16.0);
    vec2 cell = floor(q / 24.0);
    vec2 f = q - cell * 24.0;
    vec2 h = vec2(hash21(cell + vSeed * 13.0), hash21(cell.yx + vSeed * 29.0));
    float d = length(f - (5.0 + h * 14.0));
    float twinkle = 0.45 + 0.55 * sin(uTime * (1.2 + h.x * 2.4) + h.y * 6.2832);
    float speck = smoothstep(1.5, 0.3, d) * step(0.62, hash21(cell * 1.71 + vSeed)) * twinkle;
    vec3 col = mix(uGold, uLight, core * 0.45) * beam + mix(uGold, uLight, 0.7) * speck * body * along * 0.9;
    gl_FragColor = vec4(col * vLight * 0.5, 0.0);
  }
`;function xc(e,t=2){let n=new Float32Array(t*4),r=new Float32Array(t*4);for(let e=0;e<t;e++)r[e*4+3]=Math.random();let i=new he,a=new B(1,1);i.index=a.index,i.setAttribute(`position`,a.getAttribute(`position`)),i.setAttribute(`uv`,a.getAttribute(`uv`));let o=new H(n,4).setUsage(W),s=new H(r,4).setUsage(W);i.setAttribute(`aBeam`,o),i.setAttribute(`aShape`,s),i.instanceCount=t;let c={uGold:{value:e.gold},uLight:{value:e.light},uTime:{value:0}},l=new V(i,q({uniforms:c,vertexShader:yc,fragmentShader:bc}));return l.frustumCulled=!1,l.renderOrder=J.bokeh+.5,{mesh:l,count:t,set:(e,t,i,a,o,s,c,l)=>{n.set([t,i,a,o],e*4),r[e*4]=s,r[e*4+1]=c,r[e*4+2]=l},update:e=>{c.uTime.value=e,o.needsUpdate=!0,s.needsUpdate=!0}}}var Sc=240,Cc=70,wc=`
  attribute vec4 aSeed;
  attribute vec4 aPhase;
  uniform float uTime;
  uniform float uDrift;
  uniform vec2 uHalf;
  uniform float uGust;
  uniform float uLevel;
  varying vec2 vQuad;
  varying float vAlpha;
  void main() {
    vQuad = uv * 2.0 - 1.0;
    float span = uHalf.x * 2.4;
    float x = mod(aSeed.x * span + uDrift * aPhase.x, span) - span * 0.5;
    float y = (aSeed.y * 2.0 - 1.0) * uHalf.y * 1.05 + sin(uTime * (0.7 + aPhase.y * 0.5) + aPhase.y * 9.0 + x * 0.003) * 22.0;
    // Grains streak along the wind as it picks up.
    float stretch = 1.0 + uGust * aPhase.x * 7.0;
    vec2 corner = vec2(vQuad.x * aSeed.w * stretch, vQuad.y * aSeed.w);
    vec4 vp = modelViewMatrix * vec4(x, y, aSeed.z, 1.0);
    gl_Position = projectionMatrix * vec4(vp.xy + corner, vp.z, 1.0);
    // Some grains only fly in a gust.
    vAlpha = aPhase.w * uLevel * mix(1.0, uGust, aPhase.z);
    if (vAlpha < 0.003) gl_Position = vec4(2.0, 2.0, 2.0, 1.0);
  }
`,Tc=`
  uniform vec3 uSand;
  uniform vec3 uLit;
  varying vec2 vQuad;
  varying float vAlpha;
  void main() {
    float r2 = dot(vQuad, vQuad);
    float a = exp(-r2 * 3.0) * vAlpha;
    vec3 col = mix(uSand, uLit, 0.35 + 0.3 * (1.0 - min(r2, 1.0)));
    gl_FragColor = vec4(col * a, a * 0.85);
  }
`,Ec=(e,t)=>e+Math.random()*(t-e);function Dc(e){let t={uTime:{value:0},uDrift:{value:0},uHalf:{value:new U(e.viewport.width/2,e.viewport.height/2)},uGust:{value:0},uLevel:{value:0},uSand:{value:e.sand},uLit:{value:e.lit}},n=(e,n,r,i)=>{let a=new Float32Array(e*4),o=new Float32Array(e*4);for(let t=0;t<e;t++)a.set([Math.random(),Math.random(),Ec(...n),Ec(...r)],t*4),o.set([Ec(.6,1.4),Math.random()*6.28,+(Math.random()<.45),Ec(.35,.9)],t*4);let s=new he,c=new B(1,1);s.index=c.index,s.setAttribute(`position`,c.getAttribute(`position`)),s.setAttribute(`uv`,c.getAttribute(`uv`)),s.setAttribute(`aSeed`,new H(a,4)),s.setAttribute(`aPhase`,new H(o,4)),s.instanceCount=e;let l=new V(s,q({uniforms:t,vertexShader:wc,fragmentShader:Tc}));return l.frustumCulled=!1,l.renderOrder=i,l},r=n(Sc,[-320,-30],[1.6,3.6],J.bokeh),i=n(Cc,[30,220],[2.2,4.6],J.dust),a=new F(0,{response:.9,bounce:0},.001),o=new F(1,{response:.35,bounce:0},.001),s=0,c=0;return{back:r,front:i,setLevel:e=>void a.to(e),gust:e=>{s=Math.max(s,e)},storm:e=>{c=Math.max(c,e)},setWind:e=>void o.to(e),update:(n,r)=>{a.step(n),o.step(n),c=Math.max(0,c-n),s=Math.max(c>0?.75:0,s*Math.exp(-n/.7)),t.uTime.value=r,t.uDrift.value+=(60*Math.max(0,o.value)+s*1100)*n,t.uHalf.value.set(e.viewport.width/2,e.viewport.height/2),t.uGust.value=s,t.uLevel.value=Math.max(0,a.value)*(1+s*.6)}}}var Oc=90,kc=`
  attribute vec4 aPuff;
  attribute vec4 aLook;
  varying vec2 vQuad;
  varying vec4 vLook;
  void main() {
    vQuad = uv * 2.0 - 1.0;
    vLook = aLook;
    float c = cos(aLook.z);
    float s = sin(aLook.z);
    vec2 corner = vec2(vQuad.x * c - vQuad.y * s, vQuad.x * s + vQuad.y * c) * aPuff.w;
    vec4 vp = modelViewMatrix * vec4(aPuff.xyz, 1.0);
    gl_Position = projectionMatrix * vec4(vp.xy + corner, vp.z, 1.0);
    if (aLook.x <= 0.002) gl_Position = vec4(2.0, 2.0, 2.0, 1.0);
  }
`,Ac=`
  uniform vec3 uDust;
  uniform vec3 uDustLit;
  uniform vec3 uSmoke;
  varying vec2 vQuad;
  varying vec4 vLook;
  ${Qi}
  float noise2(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash21(i);
    float b = hash21(i + vec2(1.0, 0.0));
    float c = hash21(i + vec2(0.0, 1.0));
    float d = hash21(i + vec2(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
  }
  void main() {
    vec2 q = vQuad;
    float r = length(q);
    float n = noise2(q * 2.3 + vLook.y * 17.0) * 0.6 + noise2(q * 4.7 + vLook.y * 5.0) * 0.4;
    float shape = 1.0 - smoothstep(0.35, 1.0, r + (n - 0.5) * 0.65);
    float a = shape * vLook.x;
    float lit = smoothstep(-0.8, 0.9, q.y + (n - 0.5) * 0.6);
    vec3 col = vLook.w < 0.5 ? mix(uDust, uDustLit, lit) : mix(uSmoke * 0.75, uSmoke * 1.2, lit);
    gl_FragColor = vec4(col * a, a);
  }
`,Z=(e,t)=>e+Math.random()*(t-e);function jc(e){let t=new H(new Float32Array(360),4).setUsage(W),n=new H(new Float32Array(360),4).setUsage(W),r=new he,i=new B(1,1);r.index=i.index,r.setAttribute(`position`,i.getAttribute(`position`)),r.setAttribute(`uv`,i.getAttribute(`uv`)),r.setAttribute(`aPuff`,t),r.setAttribute(`aLook`,n),r.instanceCount=Oc;let a=new V(r,q({uniforms:{uDust:{value:e.dust},uDustLit:{value:e.dustLit},uSmoke:{value:e.smoke}},vertexShader:kc,fragmentShader:Ac}));a.frustumCulled=!1,a.renderOrder=J.sparks-.4;let o=Array.from({length:Oc},()=>({pos:new G,vel:new G,from:10,to:40,age:0,life:0,peak:0,spin:0,rise:0,drag:1,kind:0})),s=new Float32Array(Oc).map(()=>Math.random()),c=new Float32Array(Oc).map(()=>Math.random()*6.28),l=0,u=(e,t,n,r,i,a,s,c,u)=>{let d=o[l];l=(l+1)%Oc,d.pos.copy(e),d.vel.copy(t),d.from=n,d.to=r,d.age=0,d.life=i,d.peak=a,d.spin=Z(-.6,.6),d.rise=c,d.drag=u,d.kind=s},d=new G,f=new G,p=(e,t,n={})=>{let r=n.count??4;for(let i=0;i<r;i++){let r=Z(0,Math.PI*2),i=(n.spread??t*.3)*Math.random(),a=(n.speed??t*.9)*Z(.5,1);f.set(e.x+Math.cos(r)*i,e.y+Math.sin(r)*i*.6,e.z+Z(0,20)),d.set(Math.cos(r)*a,Math.abs(Math.sin(r))*a*.5,0),u(f,d,t*Z(.35,.55),t*Z(.9,1.3),(n.life??.9)*Z(.8,1.2),(n.alpha??.55)*Z(.7,1),n.kind??0,n.rise??0,2.2)}},m=(e,t,n=18,r={})=>{let i=Math.random()*Math.PI*2;for(let a=0;a<n;a++){let o=i+a/n*Math.PI*2+Z(-.12,.12),s=(r.life??.9)*Z(.85,1.15),c=t/s*Z(1.6,2.2);f.set(e.x+Math.cos(o)*t*.12,e.y+Math.sin(o)*t*.12,e.z+Z(0,30)),d.set(Math.cos(o)*c,Math.sin(o)*c*.75,0);let l=t*Z(.16,.26);u(f,d,l*.5,l*1.6,s,(r.alpha??.6)*Z(.75,1),0,0,2.6)}},h=(e,t,n,r={})=>{let i=r.count??4;for(let a=0;a<i;a++){let i=(r.speed??n*4)*Z(.6,1);f.set(e.x+t*Z(0,n*.3),e.y+Z(-n*.1,n*.15),e.z+Z(0,20)),d.set(t*i,Z(10,60),0),u(f,d,n*Z(.35,.55),n*Z(1,1.5),(r.life??.8)*Z(.8,1.2),(r.alpha??.5)*Z(.7,1),0,0,3)}},g=(t,n=10,r={})=>{let{width:i,height:a}=e.viewport;for(let e=0;e<n;e++){f.set(-t*(i*.5+Z(80,260)),Z(-a*.48,a*.2),Z(-40,160)),d.set(t*Z(900,1500),Z(-40,60),0);let e=Z(180,380);u(f,d,e*.8,e*1.4,(r.life??1.5)*Z(.85,1.15),(r.alpha??.4)*Z(.6,1),0,0,.35)}},_=(e,t=2,n=60)=>{for(let r=0;r<t;r++)f.set(e.x+Z(-n*.3,n*.3),e.y+Z(-6,10),e.z+Z(0,10)),d.set(Z(-20,20),Z(40,90),0),u(f,d,n*.4,n*Z(1.6,2.2),Z(1.3,1.9),Z(.28,.42),1,50,.6)},v=0,y=0,b=1;return{mesh:a,puff:p,ring:m,sideways:h,gust:g,smoke:_,stream:(e,t=1)=>{v=Math.max(v,e),b=t},update:e=>{if(e<=0)return;if(v>0)for(v-=e,y+=10*e;y>=1;)--y,g(b,1,{alpha:.34});let r=t.array,i=n.array;for(let t=0;t<Oc;t++){let n=o[t];if(n.life<=0){i[t*4]=0;continue}n.age+=e;let a=n.age/n.life;if(a>=1){n.life=0,i[t*4]=0;continue}n.vel.multiplyScalar(Math.exp(-n.drag*e)),n.vel.y+=n.rise*e,n.pos.addScaledVector(n.vel,e),c[t]+=n.spin*e;let l=1-(1-a)**2;r.set([n.pos.x,n.pos.y,n.pos.z,n.from+(n.to-n.from)*l],t*4);let u=n.peak*Math.min(1,a/.08)*(1-a)**1.4;i.set([u,s[t],c[t],n.kind],t*4)}t.needsUpdate=!0,n.needsUpdate=!0}}}var Mc=700,Nc=`
  attribute vec4 aGrain;
  attribute vec4 aLook;
  varying vec2 vQuad;
  varying vec2 vLook;
  void main() {
    vQuad = uv * 2.0 - 1.0;
    vLook = aLook.xw;
    float c = cos(aLook.z);
    float s = sin(aLook.z);
    vec2 q = vec2(vQuad.x * (aGrain.w + aLook.y), vQuad.y * aGrain.w);
    vec2 corner = vec2(q.x * c - q.y * s, q.x * s + q.y * c);
    vec4 vp = modelViewMatrix * vec4(aGrain.xyz, 1.0);
    gl_Position = projectionMatrix * vec4(vp.xy + corner, vp.z, 1.0);
    if (aLook.x <= 0.002) gl_Position = vec4(2.0, 2.0, 2.0, 1.0);
  }
`,Pc=`
  uniform vec3 uSand;
  uniform vec3 uLit;
  varying vec2 vQuad;
  varying vec2 vLook;
  void main() {
    float r2 = dot(vQuad, vQuad);
    float a = exp(-r2 * 3.0) * vLook.x;
    vec3 col = mix(uSand, uLit, vLook.y);
    gl_FragColor = vec4(col * a, a * 0.9);
  }
`,Fc=(e,t)=>e+Math.random()*(t-e);function Ic(e){let t=new H(new Float32Array(Mc*4),4).setUsage(W),n=new H(new Float32Array(Mc*4),4).setUsage(W),r=new he,i=new B(1,1);r.index=i.index,r.setAttribute(`position`,i.getAttribute(`position`)),r.setAttribute(`uv`,i.getAttribute(`uv`)),r.setAttribute(`aGrain`,t),r.setAttribute(`aLook`,n),r.instanceCount=Mc;let a=new V(r,q({uniforms:{uSand:{value:e.sand},uLit:{value:e.lit}},vertexShader:Nc,fragmentShader:Pc}));a.frustumCulled=!1,a.renderOrder=J.sparks-.2;let o=Array.from({length:Mc},()=>({pos:new G,vel:new G,age:0,life:0,size:2,shade:.5,peak:1,drag:1.6})),s=0,c=new F(160,{response:.4,bounce:0},.5);return{mesh:a,emit:(e,t,n={})=>{let r=n.spread??4,i=n.jitter??40;for(let a=0;a<t;a++){let t=o[s];s=(s+1)%Mc,t.pos.set(e.x+Fc(-r,r),e.y+Fc(-r,r),e.z+Fc(0,20)),t.vel.set((n.vel?.x??0)+Fc(-i,i),(n.vel?.y??0)+Fc(-i,i),0),t.age=0,t.life=Fc(...n.life??[.6,1.2]),t.size=Fc(...n.size??[1.2,2.6]),t.shade=Math.random(),t.peak=Fc(.6,1),t.drag=n.drag??1.6}},setWind:e=>void c.to(e),update:e=>{if(e<=0)return;c.step(e);let r=t.array,i=n.array;for(let t=0;t<Mc;t++){let n=o[t];if(n.life<=0){i[t*4]=0;continue}n.age+=e;let a=n.age/n.life;if(a>=1){n.life=0,i[t*4]=0;continue}let s=1-Math.exp(-n.drag*e);n.vel.x+=(c.value-n.vel.x)*s,n.vel.y+=-n.vel.y*s*.5-40*e,n.pos.addScaledVector(n.vel,e);let l=Math.hypot(n.vel.x,n.vel.y);r.set([n.pos.x,n.pos.y,n.pos.z,n.size],t*4),i.set([n.peak*Math.min(1,a/.08)*(1-a*a),Math.min(l*.02,18),Math.atan2(n.vel.y,n.vel.x),n.shade],t*4)}t.needsUpdate=!0,n.needsUpdate=!0}}}var Lc=220,Rc=`
  attribute vec4 aEmber;
  attribute vec2 aGlow;
  varying vec2 vQuad;
  varying vec2 vGlow;
  void main() {
    vQuad = uv * 2.0 - 1.0;
    vGlow = aGlow;
    vec4 vp = modelViewMatrix * vec4(aEmber.xyz, 1.0);
    gl_Position = projectionMatrix * vec4(vp.xy + vQuad * aEmber.w, vp.z, 1.0);
    if (aGlow.x <= 0.002) gl_Position = vec4(2.0, 2.0, 2.0, 1.0);
  }
`,zc=`
  varying vec2 vQuad;
  varying vec2 vGlow;
  void main() {
    float r2 = dot(vQuad, vQuad);
    float h = vGlow.y;
    vec3 col = mix(vec3(0.55, 0.06, 0.01), vec3(1.0, 0.36, 0.05), smoothstep(0.0, 0.4, h));
    col = mix(col, vec3(1.0, 0.8, 0.35), smoothstep(0.4, 0.75, h));
    col = mix(col, vec3(1.0, 0.97, 0.85), smoothstep(0.75, 1.0, h));
    float glow = exp(-r2 * 9.0) * 1.4 + exp(-r2 * 2.2) * 0.35;
    gl_FragColor = vec4(col * glow * vGlow.x, 0.0);
  }
`,Bc=(e,t)=>e+Math.random()*(t-e);function Vc(){let e=new Float32Array(660),t=new Float32Array(660),n=new Float32Array(Lc),r=new Float32Array(Lc),i=new Float32Array(Lc),a=new Float32Array(Lc),o=new Float32Array(Lc),s=new Float32Array(Lc),c=new Float32Array(Lc),l=new H(new Float32Array(880),4).setUsage(W),u=new H(new Float32Array(440),2).setUsage(W),d=new he,f=new B(1,1);d.index=f.index,d.setAttribute(`position`,f.getAttribute(`position`)),d.setAttribute(`uv`,f.getAttribute(`uv`)),d.setAttribute(`aEmber`,l),d.setAttribute(`aGlow`,u),d.instanceCount=Lc;let p=new V(d,q({vertexShader:Rc,fragmentShader:zc}));p.frustumCulled=!1,p.renderOrder=J.sparks+.25;let m=0,h=(l,u,d,f,p,h)=>{let g=m;m=(m+1)%Lc,e.set([l,u,d],g*3),t.set([f,p,0],g*3),n[g]=0,r[g]=h.life,i[g]=h.size,a[g]=Bc(20,70),o[g]=Bc(0,6.28),s[g]=h.lift,c[g]=h.heat},g=(e,t,n=[80,320])=>{for(let r=0;r<t;r++){let t=Bc(.2,Math.PI-.2),r=Bc(...n);h(e.x+Bc(-10,10),e.y+Bc(-6,6),e.z+Bc(0,30),Math.cos(t)*r,Math.sin(t)*r,{life:Bc(.8,1.7),size:Bc(2.2,4.2),lift:Bc(60,150),heat:Bc(.75,1)})}},_=[];return{mesh:p,burst:g,rise:(e,t,n,r=30)=>{_.push({at:e.clone(),width:t,left:n,rate:r,carry:0})},update:d=>{if(d<=0)return;for(let e of _)if(!(e.left<=0))for(e.left-=d,e.carry+=e.rate*d;e.carry>=1;)--e.carry,h(e.at.x+Bc(-e.width/2,e.width/2),e.at.y+Bc(-12,12),e.at.z+Bc(0,20),Bc(-20,20),Bc(20,70),{life:Bc(.9,1.8),size:Bc(1.8,3.4),lift:Bc(50,120),heat:Bc(.55,.95)});let f=l.array,p=u.array;for(let l=0;l<Lc;l++){if(r[l]<=0){p[l*2]=0;continue}n[l]+=d;let u=n[l]/r[l];if(u>=1){r[l]=0,p[l*2]=0;continue}let m=l*3;t[m+1]+=s[l]*d;let h=Math.exp(-1.1*d);t[m]*=h,t[m+1]*=h,e[m]+=(t[m]+Math.sin(n[l]*3.4+o[l])*a[l])*d,e[m+1]+=t[m+1]*d;let g=.55+.45*Math.sin(n[l]*31+o[l]*7)*Math.sin(n[l]*17+o[l]);f.set([e[m],e[m+1],e[m+2],i[l]*(1-u*.4)],l*4),p.set([Math.min(1,u/.05)*(1-u)*(.6+.4*g),c[l]*(1-u*.85)],l*2)}l.needsUpdate=!0,u.needsUpdate=!0}}}var Hc=160,Uc=`
  attribute float aTint;
  varying vec3 vNormal;
  varying vec3 vViewDir;
  varying float vTint;
  void main() {
    mat4 model = modelMatrix * instanceMatrix;
    vNormal = normalize(mat3(viewMatrix) * mat3(model) * normal);
    vec4 mv = viewMatrix * model * vec4(position, 1.0);
    vViewDir = normalize(-mv.xyz);
    vTint = aTint;
    gl_Position = projectionMatrix * mv;
  }
`,Wc=`
  uniform vec3 uGold;
  uniform vec3 uDeep;
  uniform vec3 uLight;
  uniform float uSweep;
  uniform vec3 uKey;
  varying vec3 vNormal;
  varying vec3 vViewDir;
  varying float vTint;
  ${$i}
  void main() {
    vec3 n = normalize(vNormal);
    vec3 v = normalize(vViewDir);
    vec3 tint = mix(uDeep, uGold, 0.6 + 0.4 * vTint);
    vec3 col = goldShade(n, v, tint, uSweep) * (0.8 + 0.2 * vTint);
    float spec = pow(max(dot(reflect(-v, n), uKey), 0.0), 30.0);
    col += uLight * spec * 1.3;
    gl_FragColor = vec4(col, 1.0);
  }
`,Q=(e,t)=>e+Math.random()*(t-e);function Gc(){let e=new je(1,1),t=e.getAttribute(`position`);for(let e=0;e<t.count;e++){let n=t.getX(e),r=t.getY(e),i=t.getZ(e),a=1+.24*Math.sin(n*5.1+1.3)*Math.sin(r*4.3+.7)*Math.sin(i*6.2+2.1)+.12*Math.sin(n*11+r*7);t.setXYZ(e,n*a,r*a*.8,i*a)}return e.computeVertexNormals(),e}function Kc(e){let t=Gc();t.setAttribute(`aTint`,new H(new Float32Array(Hc).map(()=>Math.random()),1));let n={uGold:{value:e.gold},uDeep:{value:e.deep},uLight:{value:e.light},uSweep:{value:0},uKey:{value:new G(.35,.62,.7).normalize()}},r=q({uniforms:n,vertexShader:Uc,fragmentShader:Wc});r.depthTest=!0,r.depthWrite=!0;let i=new qe(t,r,Hc);i.frustumCulled=!1,i.renderOrder=J.coins,i.instanceMatrix.setUsage(W),i.count=0;let a=Array.from({length:Hc},()=>({pos:new G,vel:new G,rot:new Te,axis:new G(1,0,0),spin:0,scale:new G(1,1,1),age:0,life:0,drag:.35,active:!1})),o=0,s=(e,t,n,r=.35)=>{let i=a[o];o=(o+1)%Hc,i.pos.copy(e),i.vel.copy(t),i.rot.setFromEuler(new Le(Q(0,6.28),Q(0,6.28),Q(0,6.28))),i.axis.set(Q(-1,1),Q(-1,1),Q(-1,1)).normalize(),i.spin=Q(4,11)*(Math.random()<.5?-1:1);let s=Q(9,15);i.scale.set(s*Q(.85,1.2),s*Q(.75,1.05),s*Q(.85,1.15)),i.age=0,i.life=n,i.drag=r,i.active=!0},c=new G,l=new G,u=(e,t,n=1)=>{for(let r=0;r<t;r++){let t=Q(.1,Math.PI-.1),r=Q(360,980)*n;c.set(Math.cos(t)*r*1.1,Math.sin(t)*r+140,Q(0,480)*n),l.copy(e).add(new G(Q(-24,24),Q(-8,8),Q(0,20))),s(l,c,Q(2.2,3.2))}},d=[],f=(e,t,n=16)=>{d.push({kind:`fountain`,origin:e.clone(),rate:n,left:t,carry:0})},p=(e,t=14)=>{d.push({kind:`rain`,origin:new G,rate:t,left:e,carry:0})},m=new ze,h=new Te;return{mesh:i,burst:u,fountain:f,rain:p,update:(t,r)=>{n.uSweep.value=Math.sin(r*.7)*.6;let{width:o,height:u}=e.viewport;for(let e of d)if(!(e.left<=0))for(e.left-=t,e.carry+=e.rate*t;e.carry>=1;)--e.carry,e.kind===`fountain`?(c.set(Q(-260,260),Q(900,1300),Q(0,260)),s(l.copy(e.origin).add(new G(Q(-40,40),0,Q(0,30))),c,Q(2,2.6))):(l.set(Q(-o*.55,o*.55),u*.5+Q(40,160),Q(-340,340)),c.set(Q(-60,60),Q(-420,-160),0),s(l,c,4.5,.2));let f=u*1.55,p=-u*.5-120,g=0;for(let e of a){if(!e.active)continue;if(e.age+=t,e.age>=e.life||e.pos.y<p){e.active=!1;continue}e.vel.y-=f*t,e.vel.multiplyScalar(Math.exp(-e.drag*t)),e.pos.addScaledVector(e.vel,t),e.rot.premultiply(h.setFromAxisAngle(e.axis,e.spin*t));let n=Math.min(1,e.age/.08);m.compose(e.pos,e.rot,l.copy(e.scale).multiplyScalar(n)),i.setMatrixAt(g++,m)}i.count=g,i.instanceMatrix.needsUpdate=!0},get active(){return a.some(e=>e.active)||d.some(e=>e.left>0)}}}var qc=e=>()=>(e=e*16807%0x7fffffff,(e-1)/0x7ffffffe);function Jc(){let e=document.createElement(`canvas`);e.width=e.height=256;let t=e.getContext(`2d`),n=qc(4242);t.lineCap=`round`;let r=[`#5e4024`,`#7a5530`,`#93683b`,`#a77c4a`,`#4c321b`];for(let e=0;e<170;e++){let e=n()*Math.PI*2,i=Math.sqrt(n())*70,a=18+n()*70,o=n()*Math.PI*2;t.strokeStyle=r[Math.floor(n()*r.length)],t.globalAlpha=.55+n()*.45,t.lineWidth=1.4+n()*3.2,t.beginPath(),t.arc(128+Math.cos(e)*i,128+Math.sin(e)*i,a,o,o+.6+n()*1.8),t.stroke()}t.globalAlpha=1,t.globalCompositeOperation=`destination-in`;let i=t.createRadialGradient(128,128,92.16,128,128,125.44);return i.addColorStop(0,`#000`),i.addColorStop(1,`rgba(0,0,0,0)`),t.fillStyle=i,t.fillRect(0,0,256,256),e}var Yc=`
  uniform sampler2D uMap;
  uniform float uAlpha;
  uniform vec3 uTint;
  varying vec2 vUv;
  void main() {
    vec4 t = texture2D(uMap, vUv);
    gl_FragColor = vec4(t.rgb * uTint * t.a * uAlpha, t.a * uAlpha);
  }
`,Xc=(e,t)=>e+Math.random()*(t-e);function Zc(e){let t=new We(Jc());t.generateMipmaps=!0,t.minFilter=xe;let n={uMap:{value:t},uAlpha:{value:0},uTint:{value:e.tint}},r=q({uniforms:n,vertexShader:Zi,fragmentShader:Yc});r.depthTest=!0;let i=new V(new B(1,1),r);i.renderOrder=J.coins-.5,i.visible=!1;let a={active:!1,x:0,y:0,vx:0,vy:0,r:40,angle:0},o=()=>-e.viewport.height/2+a.r+26;return{mesh:i,get rolling(){return a.active},roll:t=>{a.r=Xc(34,48),a.x=-t*(e.viewport.width/2+a.r*1.3),a.y=o()+Xc(20,60),a.vx=t*Xc(280,380),a.vy=Xc(80,200),a.angle=Xc(0,6.28),a.active=!0,i.visible=!0},update:(t,r)=>{a.active&&(a.vy-=1400*t,a.x+=a.vx*t,a.y+=a.vy*t,a.y<o()&&(a.y=o(),a.vy=Xc(160,360),e.onBounce?.(new G(a.x,a.y-a.r*.8,-40))),a.angle-=a.vx/a.r*t,Math.abs(a.x)>e.viewport.width/2+a.r*1.5&&Math.sign(a.x)===Math.sign(a.vx)?(a.active=!1,i.visible=!1):(i.position.set(a.x,a.y,-40),i.rotation.z=a.angle,i.scale.setScalar(a.r*2),n.uAlpha.value=r))}}}var Qc=`
  uniform sampler2D uMap;
  uniform vec4 uMapping;
  uniform vec4 uCover;
  uniform vec2 uExtend;
  uniform float uAspect;
  uniform vec4 uHeads;
  uniform float uLevel;
  uniform float uAlpha;
  uniform vec3 uColor;
  varying vec2 vUv;
  ${ea}
  void main() {
    vec2 panelUv = (vUv - 0.5) * uExtend + 0.5;
    vec2 img = panelUv * uCover.xy + uCover.zw;
    vec2 guv = img * uMapping.xy + uMapping.zw;
    float near = texture2D(uMap, guv).g;
    float wide = textureLod(uMap, guv, 3.5).g;
    float glow = near * 0.3 + wide * 0.85 + wide * wide * 0.3;
    float flow = frameFlow(frameAngle(vec2(img.x, 1.0 - img.y), uAspect), uHeads);
    gl_FragColor = vec4(uColor * glow * (uLevel + flow * 0.55) * uAlpha, 0.0);
  }
`;function $c(e){let{panel:t,map:n}=e,r=new U(1+2*n.margin.x,1+2*n.margin.y),i={uMap:{value:n.texture},uMapping:{value:n.mapping},uCover:{value:t.cover},uExtend:{value:r},uAspect:{value:1},uHeads:{value:t.frameHeads},uLevel:{value:0},uAlpha:{value:0},uColor:{value:e.color}},a=new V(new B(1,1),q({uniforms:i,vertexShader:Zi,fragmentShader:Qc}));return a.renderOrder=J.panelHalo,a.position.z=-3,t.root.add(a),{mesh:a,setLevel:e=>{i.uLevel.value=Math.max(0,e)},update:e=>{a.scale.set(t.layout.width*r.x,t.layout.height*r.y,1),i.uAspect.value=t.artAspect,i.uAlpha.value=e}}}var el=()=>new Promise(e=>requestAnimationFrame(()=>e()));async function tl(e,t){let n=va,r=Math.round(n*t),i=e.fontSize*n,a={...e,color:`#fff`,effects:void 0},o=t=>{let i=document.createElement(`canvas`);i.width=n,i.height=r;let o=i.getContext(`2d`,{willReadFrequently:!0});return t>0&&(o.filter=`blur(${t}px)`),gi(o,a,e.text,n,r),o.getImageData(0,0,n,r).data},s=o(0);await el();let c=o(i*.045);await el();let l=o(i*.14);await el();let u=document.createElement(`canvas`);u.width=n,u.height=r;let d=u.getContext(`2d`),f=d.createImageData(n,r);for(let e=0;e<n*r;e++)f.data[e*4]=s[e*4+3],f.data[e*4+1]=c[e*4+3],f.data[e*4+2]=l[e*4+3],f.data[e*4+3]=255;return d.putImageData(f,0,0),u}var nl=`
  uniform sampler2D uMap;
  uniform vec2 uTexel;
  uniform float uAlpha;
  uniform float uReveal;
  uniform float uSweep;
  uniform float uSheen;
  uniform vec3 uGold;
  uniform vec3 uDeep;
  uniform vec3 uLight;
  uniform vec3 uShadow;
  varying vec2 vUv;
  ${$i}
  void main() {
    vec3 s = texture2D(uMap, vUv).rgb;
    float fill = smoothstep(0.2, 0.8, s.r);
    float hl = texture2D(uMap, vUv - vec2(uTexel.x, 0.0)).g;
    float hr = texture2D(uMap, vUv + vec2(uTexel.x, 0.0)).g;
    float hd = texture2D(uMap, vUv - vec2(0.0, uTexel.y)).g;
    float hu = texture2D(uMap, vUv + vec2(0.0, uTexel.y)).g;
    vec3 n = normalize(vec3((hl - hr) * 3.2, (hd - hu) * 3.2, 1.0));
    vec3 metal = goldShade(n, vec3(0.0, 0.0, 1.0), uGold, uSweep);
    metal = mix(uDeep * 0.85, metal, 0.4 + 0.6 * smoothstep(0.35, 0.9, s.g));
    float along = vUv.x + vUv.y * 0.3 - uSheen;
    metal += uLight * (exp(-along * along / 0.0009) * 0.7 + exp(-along * along / 0.01) * 0.2);

    // The shadow below the letters (they stand on the velvet), a faint warm glow round them.
    float shadow = texture2D(uMap, vUv + vec2(0.0, uTexel.y * 7.0)).b * 0.8 * (1.0 - fill);
    float glow = s.b * (1.0 - fill);

    // Gilding from the centre outward.
    float x = abs(vUv.x - 0.5);
    float front = uReveal * 0.62;
    float shown = 1.0 - smoothstep(front - 0.05, front, x);
    float edge = exp(-pow((x - front) / 0.012, 2.0)) * (1.0 - step(0.999, uReveal));
    vec3 rgb = (metal * fill + uGold * glow * 0.1 + uShadow * shadow) * shown + uLight * edge * (fill + glow * 0.5) * 1.1;
    float a = clamp((fill + shadow * (1.0 - fill)) * shown, 0.0, 1.0);
    gl_FragColor = vec4(rgb * uAlpha, a * uAlpha);
  }
`,rl=e=>.5-.5*Math.cos(Math.PI*e);function il(e){let{panel:t,canvas:n}=e,r=new We(n);r.generateMipmaps=!0,r.minFilter=xe,r.colorSpace=``;let i={uMap:{value:r},uTexel:{value:new U(1.5/n.width,1.5/n.height)},uAlpha:{value:0},uReveal:{value:0},uSweep:{value:-.6},uSheen:{value:-1},uGold:{value:e.gold},uDeep:{value:e.deep},uLight:{value:e.light},uShadow:{value:e.shadow}},a=new V(new B(1,1),q({uniforms:i,vertexShader:Zi,fragmentShader:nl}));a.renderOrder=J.panelContent+.3,t.root.add(a);let o=-1,s=1,c=-1,l=1.4;return{mesh:a,reveal:e=>{o=0,s=e},sheen:e=>{c=0,l=e},settle:()=>{o=-1,i.uReveal.value=1},update:(e,n,r)=>{a.scale.set(t.layout.width,t.layout.height,1),a.position.set(0,0,6),o>=0&&(o=Math.min(1,o+e/s),i.uReveal.value=rl(o),o>=1&&(o=-1)),c>=0&&(c+=e/l,i.uSheen.value=-.2+rl(Math.min(c,1))*1.6,c>=1&&(c=-1,i.uSheen.value=-1)),i.uSweep.value=-.55+Math.sin(n*.33)*.45,i.uAlpha.value=r}}}var al=`
  uniform sampler2D uMap;
  uniform vec4 uCover;
  uniform float uAlpha;
  uniform vec3 uInk;
  varying vec2 vUv;
  void main() {
    float a = texture2D(uMap, vUv * uCover.xy + uCover.zw).a * uAlpha;
    gl_FragColor = vec4(uInk * a, a);
  }
`;function ol(e){let{panel:t}=e,n={uMap:{value:e.texture},uCover:{value:t.cover},uAlpha:{value:0},uInk:{value:e.ink}},r=new V(new B(1,1),q({uniforms:n,vertexShader:Zi,fragmentShader:al}));r.renderOrder=J.panelHalo,t.root.add(r);let i=new F(0,{response:.8,bounce:0},.001);return{mesh:r,setLevel:e=>void i.to(e),update:(a,o)=>{i.step(a),r.position.set(e.offset.x,e.offset.y,-2),r.scale.set(t.layout.width,t.layout.height,1),n.uAlpha.value=z.clamp(i.value,0,1)*.92*o}}}var sl=`######PRIZE_STR######`,cl=(e,t)=>t===`uppercase`?e.toUpperCase():t===`lowercase`?e.toLowerCase():e,ll=(e,t)=>`${e.fontWeight} ${e.fontSize*t}px ${e.fontFamily}, sans-serif`;function ul(e){let{stage:t,assets:n,theme:r,plan:i,rows:a,box:o}=e,s=r.rewardPopup,c=s.reveal??{},l=s.winningPrizesList,u=l.single??{},d=t.size,f=c.style??`luxury`,p=f===`comic`,m=Xi(c.palette?.gold??`#ffc94a`),h=Xi(c.palette?.light??`#fff4d6`),g=Xi(c.palette?.deep??`#b5761d`),_={gold:m,light:h,deep:g},v=Xi(c.comic?.ink??`#0b0f0a`),y=f===`regal`?{glow:Xi(c.regal?.glow??`#9a5cf0`),veil:Xi(c.regal?.veil??`#0d0716`),velvet:Xi(c.regal?.velvet??`#c39bff`),shadow:Xi(c.regal?.shadow??`#0b0412`)}:null,b=f===`heat`?{sun:Xi(c.heat?.sun??`#ff8a1a`),sunHot:Xi(c.heat?.sunHot??`#ffe2a0`),dusk:Xi(c.heat?.dusk??`#5a1206`),sand:Xi(c.heat?.sand??`#c98d55`),smoke:Xi(c.heat?.smoke??`#5e524c`),veil:Xi(c.heat?.veil??`#1c0a04`)}:null,x=(e,t)=>{b&&(e.shadowColor=`rgba(28, 8, 0, 0.85)`,e.shadowBlur=t*.014)},S=ua({..._,style:{regal:y?{velvet:y.velvet}:void 0,heat:b?{dusk:b.dusk}:void 0}});n.art&&S.setArt(n.art.texture,n.art.width,n.art.height),n.frameMap&&S.setFrameMap(n.frameMap),c.frame&&S.setFrame(c.frame);let C=t.toWorld(o.x+o.width/2,o.y+o.height/2);S.place(C,o.width,o.height);let w=o.width,T=o.height,E=S.layout.at,D=(u.boxSize??l.iconSize*(u.iconScale??1.35))*w,O=(u.boxesGap??l.gap)*w,k=l.label.fontSize*1.15*w,A=l.position.y*T-(D+l.gap*w+k)/2,ee=u.boxesPosition?E(u.boxesPosition.x,u.boxesPosition.y):E(l.position.x,(A+D/2)/T),j=u.textPosition?E(u.textPosition.x,u.textPosition.y):E(l.position.x,(A+D+l.gap*w+k/2)/T),M=l.rowHeight*w,N=l.rowGap*w,P=(l.rowWidth??.85)*w,te=l.position.y*T-(a.length*M+Math.max(0,a.length-1)*N)/2,ne=l.align===`center`?l.position.x*w-P/2:l.align===`right`?l.position.x*w-P:l.position.x*w,re=l.iconSize*w,ie=e=>te+M/2+e*(M+N),ae=a.length===1?[0,1,2].map(e=>({texture:n.tiles.get(a[0].icon),slot:{local:ee.clone().add(new G((e-1)*(D+O),0,0)),size:D}})):a.flatMap((e,t)=>[0,1,2].map(()=>({texture:n.tiles.get(e.icon),slot:{local:E((ne+re/2)/w,ie(t)/T),size:re},merge:!0}))),oe=[],F=[];a.length===1?F.push(ba({panel:S,..._,brush:p,draw:(e,t)=>{let n=t/w,r={...l.label,fontSize:l.label.fontSize*1.15},i=cl(a[0].label,r.textTransform),o=u.prefix?cl(u.prefix,r.textTransform)+` `:``;e.font=ll(r,t),e.textBaseline=`middle`,e.textAlign=`left`;let s=e.measureText(o).width,c=e.measureText(i).width,d=(j.x+w/2)*n,f=(T/2-j.y)*n;x(e,t);let p=d-(s+c)/2;e.fillStyle=r.color,e.fillText(o,p,f),p+=s,e.fillStyle=u.highlightColor??r.color,e.fillText(i,p,f);let m=r.fontSize*t*.7;return{x0:d-(s+c)/2-6,x1:d+(s+c)/2+6,y0:f-m,y1:f+m}}})):a.forEach((e,t)=>{F.push(ba({panel:S,..._,brush:p,draw:(r,i)=>{let a=i/w,o=ie(t)*a,s=ne*a,c=s+P*a,u=n.icons.get(e.icon);u&&di(r,u,s,o-re*a/2,re*a,re*a),x(r,i),r.textBaseline=`middle`,r.textAlign=`left`,r.font=ll(l.label,i),r.fillStyle=l.label.color,r.fillText(cl(e.label,l.label.textTransform),s+(re+l.gap*w)*a,o);let d=l.separatorStyle??l.label,f=cl(e.prize,l.prize.textTransform);r.font=ll(d,i);let p=r.measureText(l.separator).width;r.font=ll(l.prize,i);let m=r.measureText(f).width,h=c-(p+l.gap*w*a+m);return r.font=ll(d,i),r.fillStyle=d.color,r.fillText(l.separator,h,o),r.font=ll(l.prize,i),r.fillStyle=l.prize.color,r.fillText(f,h+p+l.gap*w*a,o),{x0:s,x1:c,y0:o-M*a/2,y1:o+M*a/2}}}))});let se=e=>ba({panel:S,..._,brush:p,draw:(t,n,r)=>{gi(t,e,e.text,n,r);let i=e.position.y*r,a=e.fontSize*n*.75;t.font=e.fontWeight+` `+e.fontSize*n+`px `+e.fontFamily+`, sans-serif`;let o=t.measureText(e.text).width/2+a*.4,s=e.position.x*n;return{x0:s-o,x1:s+o,y0:i-a,y1:i+a}}}),I=s.wordings.textsData.filter(e=>e.text.trim()&&!e.text.includes(sl)),L=s.wordings.titleData?.text.trim()?s.wordings.titleData:null;L&&!n.gildedTitle&&I.push(L);for(let e of I)oe.push(se(e));let ce=n.gildedTitle?il({panel:S,canvas:n.gildedTitle,gold:m,deep:g,light:h,shadow:y?.shadow??Xi(`#0b0412`)}):null,R=n.amountText,le=E(R?.position.x??.5,R?.position.y??.78).setZ(16),ue=(R?.fontSize??.075)*w,de=Xi(R?.color??`#ffffff`),fe=uo({text:e.recap,atlas:n.amountAtlas,fontPx:ue,maxWidth:w*(1-2*(R?.fitToWidth?.padding??.06)),glowColor:y?m:Xi(R?.effects?.outerGlow?.color??`#ffd000`),fillHigh:de,fillLow:de.clone().lerp(h,.55).lerp(m,.18),light:h,backing:b?{color:b.veil,strength:.6}:void 0});fe.group.position.copy(le),S.root.add(fe.group);let pe=[...i.tier.steps.map(e=>e.title),...i.tier.title?[i.tier.title]:[]],me=c.titleSlot===`wording`?I[0]:void 0,z=me?oe[0]:a.length===1?F[0]:null,B=z?z.centre.clone().setZ(9):le.clone().add(new G(0,ue*1.15,-7)),he=me?me.fontSize*w:k*1.25,ge=b&&n.titleAtlas&&pe.length?Ko({panel:S,atlas:n.titleAtlas,titles:pe,fontPx:d.height*.15,ribbonFontPx:he*1.15,ribbon:B,scorch:g.clone().lerp(m,.35),onBrand:(e,t)=>{Be?.burst(e,10,[80,280]),Re?.smoke(e.clone().add(new G(0,t*.3,0)),1,t*.55)},onFade:(e,t)=>{for(let n=0;n<5;n++)Re?.smoke(e.clone().add(new G((n/4-.5)*t,0,0)),1,t*.18)}}):null,_e=!n.titleAtlas||!pe.length?null:ge||(p?Bo({panel:S,atlas:n.titleAtlas,titles:pe,fontPx:d.height*.13,ribbonFontPx:he*.7,ribbon:B,face:h,faceAlt:m,ink:v,extrude:Xi(c.comic?.rayDark??`#163f17`).multiplyScalar(.55),light:h}):xo(y?{panel:S,atlas:n.titleAtlas,titles:pe,fontPx:d.height*.13,ribbonFontPx:he*.6,ribbon:B,ribbonMaxWidth:w*.8,gold:m,deep:g,light:h,outline:y.shadow,entrance:`grace`,tracking:.08}:{panel:S,atlas:n.titleAtlas,titles:pe,fontPx:d.height*.165,ribbonFontPx:k*1.25,ribbon:B,gold:m,deep:g,light:h,outline:Xi(`#1a1106`)})),ve=3.75*e.rootFontPx,ye=n.button?Sa({panel:S,texture:n.button.texture,centre:E(s.button.position.x,s.button.position.y),width:ve*n.button.aspect,height:ve,light:h}):null,V={onTileLand:(e,t)=>{},onBadgeLaunch:e=>{},onBadgeLand:e=>{}},be=i.fx.badge&&n.badge?oo({panel:S,texture:n.badge.texture,slot:le.clone(),size:ue*3.4,gold:m,light:h,viewport:t.size,motion:p?`meteor`:y?`wax`:f===`luxury`?`eclipse`:b?`sand`:`spin`,sand:b?.sand,onLaunch:e=>V.onBadgeLaunch(e),onLand:e=>V.onBadgeLand(e)}):null,xe=Yo({viewport:d,gold:m,light:h,dark:c.focus??{center:.66,edge:.88},comic:p?{rayLight:Xi(c.comic?.rayLight??`#2f7d2b`),rayDark:Xi(c.comic?.rayDark??`#163f17`),ink:v}:void 0,regal:y?{veil:y.veil,glow:y.glow}:void 0,heat:b?{veil:b.veil,sun:b.sun,sunHot:b.sunHot,sand:b.sand.clone().lerp(b.sunHot,.25)}:void 0}),Se=p||b?null:is({..._,viewport:d,bokeh:y?.glow}),Ce=ls(_),we=n.amountAtlas.cells.get(`$`),H=n.amountAtlas,Te=ys({..._,viewport:d,emboss:we?{texture:H.texture,rect:we.uv,scale:new U(H.boxH/(2*H.cellH)/.62*(H.cellH/H.cellW),H.boxH/(2*H.cellH)/.62)}:void 0}),Ee=n.banknote?Vs({art:n.banknote,light:h,rim:m,viewport:d}):null,De=p?null:Gs(_),Oe=p?null:Ys({gold:m,light:h,deep:y?.glow??g,viewport:d}),ke=ms(_),Ae=p?ec(_):null,je=p?ic({gold:m,ink:v}):null,Me=p?Do({fill:m,ink:v,light:h}):null,Ne=y?hc({gold:m,light:h,amethyst:y.glow}):null,Fe=y?vc({gold:m,light:h}):null,Ie=f===`luxury`&&i.crescendo?xc({gold:m,light:h}):null,Le=b?Dc({sand:b.sand,lit:b.sunHot,viewport:d}):null,Re=b?jc({dust:b.sand.clone().multiplyScalar(.75),dustLit:b.sand.clone().lerp(b.sunHot,.45),smoke:b.smoke,viewport:d}):null,ze=b?Ic({sand:b.sand,lit:b.sunHot}):null,W=p?dc({fill:m,core:h,ink:v}):null,Be=b?Vc():null,Ve=b?Kc({..._,viewport:d}):null,He=b?Zc({viewport:d,tint:new Pe(1,1,1),onBounce:e=>Re?.puff(e,50,{count:2,alpha:.4,life:.7})}):null,Ue=p&&n.art?ol({panel:S,texture:n.art.texture,ink:v,offset:new U(15,-15)}):null,We=y&&n.frameMap?$c({panel:S,map:n.frameMap,color:m.clone().lerp(h,.3)}):null,K=_a({panel:S,tiles:ae,..._,onLand:(e,t)=>V.onTileLand(e,t)}),Ge=(c.glints??[]).map(e=>S.imageToLocal(e.x,e.y)),Ke=(n.frameMap?.frameSpots??[]).map(e=>S.imageToLocal(e.x,e.y)),qe=(n.frameMap?.ornamentSpots??[]).map(e=>S.imageToLocal(e.x,e.y)),Je=c.lightSource?S.imageToLocal(c.lightSource.x,c.lightSource.y):E(.5,.9),Ye=c.sunburst??{x:.5,y:.5},Xe=S.imageToLocal(Ye.x,Ye.y),{scene:Ze}=t;Ze.add(xe.mesh,S.root,K.group,Ce.mesh,Te.mesh,Te.glints,ke.mesh);for(let e of[Se?.bokeh,Se?.dust,De?.group,Oe?.group,be?.mesh,be?.shards,be?.shelf,Ee?.mesh,Ae?.mesh,je?.group,Me?.mesh,Ne?.mesh,Fe?.mesh,Ie?.mesh,Le?.back,Le?.front,Re?.mesh,ze?.mesh,W?.mesh,Be?.mesh,Ve?.mesh,He?.mesh])e&&Ze.add(e);return{colors:_,panel:S,tiles:K,lines:F,texts:oe,amount:fe,amountLocal:le,amountPx:ue,title:_e,button:ye,badge:be,backdrop:xe,motes:Se,sparks:Ce,coins:Te,bills:Ee,shockwaves:De,flare:Oe,glints:ke,speedLines:Ae,halftone:je,comicStars:Me,goldDust:Ne,shaft:Fe,spotlights:Ie,panelShadow:Ue,frameGlow:We,sand:Le,dust:Re,grains:ze,bolts:W,embers:Be,nuggets:Ve,tumbleweed:He,brandTitle:ge,gilded:ce,regalColors:y,glintSpots:Ge,frameSpots:Ke,ornamentSpots:qe,lightSource:Je,sunburst:Ye,sunburstLocal:Xe,style:f,titleSlot:z,events:V,rowCount:a.length}}var dl=[{id:`big`,minRatio:.1,title:`GROS GAIN`},{id:`mega`,minRatio:.4,title:`MÉGA GAIN`},{id:`jackpot`,minRatio:1,title:`GROS LOT`}];function fl(e){let t=(e??``).trim();if(!/^[\d\s.,]+\$?$/.test(t))return null;let n=t.replace(/\D/g,``);return n?Number(n):null}function pl(e,t,n=dl){let r=fl(e),i=fl(t);if(r===null||!i)return{id:`normal`,title:null,payout:r,steps:[]};let a=n.filter(e=>r/i>=e.minRatio-1e-6),o=a[a.length-1];if(!o)return{id:`normal`,title:null,payout:r,steps:[]};let s=a.slice(0,-1).map(e=>({value:Math.round(e.minRatio*i),title:e.title})).filter(e=>e.value>0&&e.value<r);return{id:o.id,title:o.title,payout:r,steps:s}}var ml={stars:0,bills:0,rainBills:!1,blackout:!1,badge:!1},hl={luxury:{normal:{...ml,coins:42,sparks:110,shake:5,flash:.32,rays:.8,fountain:0,rain:0},big:{...ml,coins:70,sparks:150,shake:8,flash:.42,rays:.95,fountain:1.3,rain:0},mega:{...ml,coins:95,sparks:190,shake:11,flash:.5,rays:1.1,fountain:1.5,rain:2.6},jackpot:{...ml,coins:120,bills:24,sparks:240,shake:14,flash:.62,rays:1.25,fountain:1.8,rain:5,rainBills:!0,blackout:!0,badge:!0}},comic:{normal:{...ml,coins:26,bills:16,stars:18,sparks:50,shake:9,flash:.75,rays:1,fountain:0,rain:0},big:{...ml,coins:40,bills:26,stars:26,sparks:70,shake:12,flash:.8,rays:1,fountain:1.1,rain:1.6,rainBills:!0},mega:{...ml,coins:56,bills:40,stars:34,sparks:90,shake:15,flash:.85,rays:1,fountain:1.4,rain:3.2,rainBills:!0},jackpot:{...ml,coins:70,bills:60,stars:44,sparks:110,shake:18,flash:.9,rays:1,fountain:1.8,rain:5.5,rainBills:!0,blackout:!0,badge:!0}},regal:{normal:{...ml,coins:14,stars:70,sparks:0,shake:0,flash:.22,rays:1,fountain:0,rain:0},big:{...ml,coins:22,stars:90,sparks:0,shake:1,flash:.26,rays:1.1,fountain:.9,rain:0},mega:{...ml,coins:30,stars:110,sparks:0,shake:1.5,flash:.3,rays:1.2,fountain:1.1,rain:2.4},jackpot:{...ml,coins:38,bills:12,stars:130,sparks:0,shake:2,flash:.34,rays:1.3,fountain:1.4,rain:4,rainBills:!0,blackout:!0,badge:!0}},heat:{normal:{...ml,coins:22,bills:14,stars:16,sparks:60,shake:9,flash:.5,rays:.8,fountain:0,rain:0},big:{...ml,coins:34,bills:22,stars:24,sparks:80,shake:12,flash:.56,rays:1,fountain:1.1,rain:1.6,rainBills:!0},mega:{...ml,coins:48,bills:34,stars:32,sparks:100,shake:15,flash:.62,rays:1.2,fountain:1.4,rain:3.2,rainBills:!0},jackpot:{...ml,coins:60,bills:50,stars:40,sparks:120,shake:18,flash:.7,rays:1.4,fountain:1.8,rain:5.5,rainBills:!0,blackout:!0,badge:!0}}},gl={normal:.8,big:1.15,mega:.9,jackpot:.95},_l=.5,vl=.4,yl={normal:0,big:.8,mega:.85,jackpot:.9},bl={rise:1.5,tail:.55,stall:.3,roll:.1,reach:.97,risePower:2.5,tailPower:4};function xl(e,t,n=`luxury`,r=`tiers`){let i=hl[n][e.id],a=r===`crescendo`&&e.id===`jackpot`&&e.payout!==null,o=[];for(let e=0;e<t;e++)for(let n=0;n<3;n++)o.push(t===1?.46+n*.12:.46+e*.32+n*.05);let s=(o[o.length-1]??.46)+.46,c=s+.22+(i.badge?.2:0),l=c+(i.badge?.6:.5),u=[],d=[],f=l,p=0,m=null;if(a&&e.payout!==null){let t=bl,n=e.payout,r=Math.round(n*t.reach),i=Math.max(r,n-1);u.push({t0:f,t1:f+t.rise,v0:0,v1:r,ease:`in`,power:t.risePower}),f+=t.rise;let a=t.risePower*r/t.rise,o=i>r?a*t.tail/(i-r):1;u.push({t0:f,t1:f+t.tail,v0:r,v1:i,ease:`tail`,power:t.tailPower,shape:Tl(t.tailPower,o)}),f+=t.tail,m=f,u.push({t0:f,t1:f+t.stall,v0:i,v1:i,ease:`out`}),f+=t.stall,u.push({t0:f,t1:f+t.roll,v0:i,v1:n,ease:`in`,power:2}),f+=t.roll}else e.payout===null?f+=.35:(e.steps.forEach((e,t)=>{u.push({t0:f,t1:f+_l,v0:p,v1:e.value,ease:`inOut`}),f+=_l,p=e.value,d.push({t:f,title:e.title,index:t}),u.push({t0:f,t1:f+vl,v0:p,v1:p,ease:`out`}),f+=vl}),u.push({t0:f,t1:f+gl[e.id],v0:p,v1:e.payout,ease:`out`}),f+=gl[e.id]);let h=f,g=e.title?h+yl[e.id]:null,_=g===null?h+.36:g+.42,v=a?{start:h-.05,end:h+.12,scale:.35}:e.id===`mega`||e.id===`jackpot`?{start:h-.18,end:h+.1,scale:.35}:null;return{tier:a?{...e,steps:[]}:e,fx:i,t:{panel:.16,lap:.32,sheen:.5,tiles:o,line:s,charge:c,count:l,stall:m,slam:h,settle:g,button:_,idle:_+.3},count:u,holds:d,slowMo:v,crescendo:a}}var Sl=e=>1-(1-e)**3.4,Cl=e=>e<.5?4*e*e*e:1-(-2*e+2)**3/2,wl=(e,t,n)=>(1-(1+n*e)**+-t)/(1-(1+n)**+-t);function Tl(e,t){let n=t=>e*t/(1-(1+t)**+-e),r=1e-4,i=1e4;if(t<=n(r))return r;for(let e=0;e<60;e++){let e=Math.sqrt(r*i);n(e)<t?r=e:i=e}return Math.sqrt(r*i)}var El=e=>{switch(e.ease){case`out`:return Sl;case`in`:return t=>t**+(e.power??2);case`tail`:return t=>wl(t,e.power??4,e.shape??1);default:return Cl}};function Dl(e,t){let n=e.count;if(!n.length)return{value:e.tier.payout??0,rate:0};if(t<=n[0].t0)return{value:0,rate:0};for(let e of n){if(t>e.t1)continue;let n=e.t1-e.t0,r=Math.min(1,Math.max(0,(t-e.t0)/n)),i=El(e),a=e.v0+(e.v1-e.v0)*i(r),o=.002;return{value:a,rate:(e.v0+(e.v1-e.v0)*i(Math.min(1,r+o))-a)/(o*n)||0}}return{value:n[n.length-1].v1,rate:0}}function Ol(e,t){let n=e.slowMo;if(!n)return 1;let r=.12,i=.3;return t<n.start-r||t>n.end+i?1:t<n.start?1-(1-n.scale)*kl((t-(n.start-r))/r):t<=n.end?n.scale:n.scale+(1-n.scale)*kl((t-n.end)/i)}var kl=e=>e*e*(3-2*e),Al=(e,t)=>t.toWorld(e.x+e.width/2,e.y+e.height/2);function jl(e){let{scene:t,plan:n,stage:r,kit:i}=e,{t:a,fx:o}=n,s=()=>e.world(t.amountLocal),c=[],l=(e,t,n)=>c.push({at:e,name:t,run:n});return l(0,`cashIn`,n=>{t.backdrop.setFocus(1),e.onCardExit();let a=e.sources.tiles.map((e,n)=>{let i=Al(e,r);return t.tiles.spawn(n,i,Math.sqrt(e.width*e.height)),i}),o=e.sources.badge;t.badge&&o&&t.badge.spawn(Al(o,r),Math.sqrt(o.width*o.height)),i.cashIn(a,n)}),l(a.panel,`panel`,e=>{i.panelIn(e),e&&t.panel.settle()}),l(a.lap,`lap`,e=>i.lap(e)),l(a.lap+.6,`lapMeet`,e=>i.lapMeet(e)),l(a.sheen,`sheen`,e=>i.sheen(e)),a.tiles.forEach((e,n)=>l(e,`tile${n}`,()=>t.tiles.launch(n))),t.badge&&l(a.tiles[0]+.1,`badgeLaunch`,()=>t.badge?.launch()),l(a.line,`line`,e=>{t.rowCount===1?e?t.lines[0].settle():t.lines[0].reveal(.34):e&&t.lines.forEach(e=>e.settle()),t.texts.forEach(t=>e?t.settle():t.reveal(.4))}),l(a.charge,`charge`,e=>{o.blackout&&(t.backdrop.setBlackout(1),t.panel.setExposure(.42)),e||t.badge?.charge(a.count-a.charge),i.charge(s(),a.count-a.charge,e)}),l(a.count,`count`,e=>{t.amount.show(),t.amount.setGlow(.7),o.blackout&&(t.backdrop.setBlackout(.45),t.panel.setExposure(.72)),t.badge?.burst(),i.countStart(s(),e)}),n.holds.forEach((e,n)=>{l(e.t,`hold${n}`,n=>{!n&&t.title&&(t.title.slam(e.index,`mini`),t.amount.punch(.18),i.escalate(s()))}),l(e.t+vl-.06,`release${n}`,()=>t.title?.dissolve())}),l(a.slam,`slam`,()=>{t.amount.show(),t.amount.land(),t.amount.punch(.38),t.amount.setGlow(1.15,1.8),t.amount.sheen(.65),t.backdrop.setBlackout(0),t.panel.setExposure(1),n.tier.title&&t.title&&t.title.slam(n.tier.steps.length,`final`),i.slam(s())}),n.tier.title&&l(a.slam+.17,`titleImpact`,n=>{!n&&t.title&&i.titleImpact(e.world(t.title.bigPose))}),a.settle!==null&&l(a.settle,`settle`,()=>{t.title?.settle(),t.titleSlot?.hide()}),l(a.button,`button`,n=>{t.button?.show(n),e.onButton()}),l(a.idle,`idle`,()=>e.enterIdle()),c.sort((e,t)=>e.at-t.at)}function Ml(e,t,n){let{scene:r}=e;e.kit.land(n),r.rowCount>1&&t%3==2&&r.lines[Math.floor(t/3)]?.reveal(.32)}var Nl=(e,t)=>e+Math.random()*(t-e);function Pl(e){let{scene:t,plan:n,stage:r}=e,{fx:i}=n,a=t.panel.layout.width,o=n.crescendo&&n.t.stall!==null?{start:n.t.count,stall:n.t.stall,slam:n.t.slam}:null,s=!1,c=!1,l=0,u=0,d=0,f=0,p=new G,m={amountSheen:1,panelSheen:3.2,pop:.5},h=[...t.glintSpots,t.panel.layout.at(.06,.08),t.panel.layout.at(.94,.08),t.panel.layout.at(.05,.93),t.panel.layout.at(.95,.93),t.amountLocal.clone().add(new G(-a*.36,0,0)),t.amountLocal.clone().add(new G(a*.36,0,0))],g=-1,_=e=>{t.backdrop.flash(e,.12),t.panel.pop(e*.7)},v=(n,r,i)=>{l+=n*r;let o=Math.floor(l);if(l-=o,!o)return;let s=e.world(t.amountLocal);t.speedLines?.focus(s.setZ(s.z+20),a*(.62-.1*i),o,1+1.6*i,.45+.4*i)},y=(n,r)=>{if(!o)return;if(r<o.stall){let i=z.clamp((r-o.start)/(o.stall-o.start),0,1)**1.4;t.backdrop.setSpin(.8+4.4*i),t.backdrop.setRays(1+.95*i),t.backdrop.setDots(i),t.panel.setBurst(t.sunburst.x,t.sunburst.y,.5+.5*i),t.panel.setExposure(.72+.28*i),t.amount.setLift(1+.15*i),t.amount.setTremble(.6+3.4*i),t.amount.setGlow(.75+.75*i),e.push(1.04+.06*i),e.shake(.5+2.5*i),v(n,30+170*i,i);return}c||(c=!0,t.backdrop.setSpin(0,!0),t.amount.punch(.05),e.push(1.13));let i=z.clamp((r-o.stall)/(o.slam-o.stall),0,1);t.backdrop.setBlaze(i**.8),t.panel.setGlare(t.amountLocal.x,t.amountLocal.y,a*(.2+.75*i),.2+.65*i),t.amount.setHeat(Math.min(1,.3+i)),t.amount.setGlow(1.4+.5*i),t.amount.setTremble(4+4*i),t.amount.setLift(1.15+.06*i),e.shake(3+2*i),v(n,200,1);let s=e.world(t.amountLocal);for(u+=n*(50+110*i);u>=1;){--u;let e=s.clone().add(new G(Nl(-.55,.55)*t.amount.width,Nl(-.35,.35)*t.amountPx,30));t.sparks.burst({origin:e,count:3,speed:[200,520],gravity:0,drag:5,life:[.1,.26],size:[2.2,3.6],heat:[0,.3]})}},b=()=>{s&&(s=!1,c=!1,t.backdrop.setBlaze(0),t.backdrop.setSpin(.8),t.backdrop.setDots(0),t.speedLines?.clear(),t.panel.setBurst(t.sunburst.x,t.sunburst.y,.5),t.panel.setGlare(0,0,1,0),t.amount.setHeat(0),t.amount.setLift(1),t.amount.setTremble(0))};return{cashIn:(e,n)=>{n||e.forEach((e,n)=>{t.comicStars?.pop(e.clone().setZ(70).add(new G(Nl(-30,30),Nl(20,40),0)),26,.7,n*.04),t.speedLines?.burst(e.clone().setZ(60),9,70,.8)})},panelIn:n=>{t.panel.enter(`comic`),t.panelShadow?.setLevel(1),t.backdrop.setRays(1),t.backdrop.spinKick(n?0:5),t.panel.setBurst(t.sunburst.x,t.sunburst.y,.5),n?t.panel.settle():(g=.2,t.glintSpots.forEach((n,r)=>t.comicStars?.pop(e.world(n.clone().setZ(14)),34,.9,.18+r*.08)))},lap:()=>{},lapMeet:()=>{},sheen:e=>{e||t.panel.sheen(.5,1.2)},land:n=>{t.comicStars?.pop(n.clone().setZ(n.z+30).add(new G(Nl(-24,24),Nl(18,34),0)),22,.6),t.speedLines?.burst(n.clone().setZ(n.z+10),10,90,.9),t.panel.squash(.012),e.shake(2.5)},charge:(n,r,i)=>{i||(t.speedLines?.converge(n.clone().setZ(n.z+20),a*.62,r+.05),t.sparks.converge(n,a*.38,40,r+.1),t.backdrop.setRays(.85),t.badge&&t.backdrop.setSpin(2.2),e.push(1.04))},countStart:(e,n)=>{t.backdrop.setRays(1),o&&!n&&(s=!0),!n&&t.badge&&(_(.35),t.amount.punch(.3),t.halftone?.spawn(e,a*.5,.45,12),t.comicStars?.burst(e,10,.8),t.bolts?.crackle(e,t.badge.slotSize*.45,10,t.badge.slotSize*.8,6))},escalate:n=>{_(.3),t.halftone?.spawn(n,a*.62,.5,14),t.speedLines?.burst(n,18,a*.45,.9),t.comicStars?.burst(n,12,.8),t.bills?.burst(n,8,.8),t.coins.burst(n,8,.7),t.backdrop.setRays(1,.7),t.backdrop.spinKick(3),t.panel.squash(.03),e.shake(6)},slam:n=>{b(),_(i.flash),t.speedLines?.burst(n,48,a*.95,1),t.halftone?.spawn(n,a*1.05,.62,18),t.halftone?.spawn(n,a*.6,.45,12),t.comicStars?.burst(n,i.stars,1),t.bills?.burst(n,i.bills,1.1),t.coins.burst(n,i.coins),t.sparks.burst({origin:n,count:i.sparks,speed:[500,1300],gravity:900,life:[.35,.8],size:[2.6,4.6],heat:[0,.5]}),t.backdrop.setRays(1,i.rays),t.backdrop.spinKick(9),t.panel.squash(.06),t.panel.wave(t.amountLocal.x,t.amountLocal.y,a*.9,.6,6);let r=n.clone().add(new G(0,-t.amountPx*.6,0));i.fountain&&(t.bills?.fountain(r,i.fountain,14),t.coins.fountain(r,i.fountain,18)),i.rain&&(t.bills?.rain(i.rain,10+i.rain*4),t.coins.rain(i.rain,9)),e.shake(i.shake),e.push(1,-.4)},titleImpact:n=>{_(.4),t.halftone?.spawn(n,r.size.width*.32,.55,16),t.speedLines?.burst(n,26,r.size.width*.3,.9),t.comicStars?.burst(n,14,.9),t.backdrop.spinKick(4),e.shake(i.shake*.6)},badgeLaunch:n=>{let i=t.badge?.slotSize??a*.3;t.speedLines?.burst(n,18,i*.9,.9),t.comicStars?.pop(new G(n.x,r.size.height/2-34,120),38,.55,.32),e.shake(3)},badgeLand:n=>{_(.6),t.halftone?.spawn(n,a*.75,.6,16),t.halftone?.spawn(n,a*.45,.45,12),t.speedLines?.burst(n,30,a*.85,1),t.comicStars?.burst(n,14,.95),t.panel.squash(.05),t.panel.wave(t.amountLocal.x,t.amountLocal.y,a*.9,.55,7),t.backdrop.spinKick(4),e.shake(12)},update:(n,r)=>{let i=t.badge;if(i?.streaking){let e=i.position,r=e.x-p.x,a=e.y-p.y;if(p.copy(e),d+=n*110,d>=1&&Math.hypot(r,a)>.5){let n=Math.floor(d);d-=n;let o=Math.atan2(-a,-r);t.speedLines?.streak(e.clone().setZ(e.z-5),o,n,i.currentSize*1.7,1,.18),t.sparks.burst({origin:e,count:n*2,speed:[120,380],direction:new G(Math.cos(o),Math.sin(o),0),spread:.5,gravity:0,life:[.2,.45],size:[2.4,4.2],heat:[0,.4]})}}else i&&p.copy(i.position);if(i?.settled){let e=i.currentSize,r=i.position,a=i.chargeLevel;if(a>0)for(f+=n*(12+30*a);f>=1;)--f,t.bolts?.crackle(r,e*.42,1,e*(.25+.3*a),3+3*a)}g>=0&&(g-=n,g<0&&(t.panel.pop(.45),t.panel.squash(.05),e.shake(5))),s&&y(n,r)},idle:(n,r)=>{if(m.amountSheen-=n,m.panelSheen-=n,m.pop-=n,m.amountSheen<=0&&(t.amount.sheen(.6),m.amountSheen=4),m.panelSheen<=0&&(t.panel.sheen(.7,.9),m.panelSheen=7),m.pop<=0){let n=h[Math.floor(Math.random()*h.length)];t.comicStars?.pop(e.world(n.clone().setZ(16)).add(new G(Nl(-14,14),Nl(-10,10),0)),Nl(18,30),.9),m.pop=Nl(.8,1.4)}t.amount.setGlow(1.05+.15*Math.sin(r*2.2))},exit:()=>{t.panelShadow?.setLevel(0),t.panel.setBurst(t.sunburst.x,t.sunburst.y,0)}}}var Fl=(e,t)=>e+Math.random()*(t-e);function Il(e){let{scene:t,plan:n,stage:r}=e,{fx:i}=n,a=t.panel.layout.width,o={amountSheen:.8,panelSheen:2.6,lap:4.2,glint:.6},s=n.crescendo&&n.t.stall!==null?{start:n.t.count,stall:n.t.stall}:null,c=!1,l=!1,u=!1,d=!1,f=(t.spotlights?[-1,1]:[]).map((e,t)=>({x:e*r.size.width*.36,y:r.size.height/2+80,from:new U(e*r.size.width*.44,-r.size.height/2),due:t*.12,angle:Math.PI,length:r.size.height,far:240,light:0})),p=()=>f.forEach((e,n)=>t.spotlights?.set(n,e.x,e.y,e.angle,e.length,34,e.far,e.light)),m=(n,r)=>{if(!s)return;let i=e.world(t.amountLocal);if(r<s.stall){let a=z.clamp((r-s.start)/(s.stall-s.start),0,1)**1.4,o=a*a*(3-2*a);for(let e of f){let t=e.from.x+(i.x-e.from.x)*o,r=e.from.y+(i.y-e.from.y)*o;e.angle=Math.atan2(t-e.x,r-e.y),e.length=Math.hypot(t-e.x,r-e.y)*1.15;let s=z.smoothstep(a,e.due,e.due+.25);e.light+=(s*(.4+.3*a)-e.light)*Math.min(1,n*4),e.far=240-50*a}p(),!l&&a>.3&&(l=!0,t.panel.sheen(1.1,.8)),t.panel.setExposure(.72+.28*a),t.motes?.setLevels(1+.3*a,.9+.3*a),t.flare?.setIdle(.12+.03*a),t.amount.setLift(1+.06*a),t.amount.setGlow(.8+.4*a),e.push(1.035+.02*a);return}t.amount.setGlow(1.3);let o=1-Math.exp(-n/.12);for(let e of f)e.angle+=(Math.atan2(i.x-e.x,i.y-e.y)-e.angle)*o,e.length+=(Math.hypot(i.x-e.x,i.y-e.y)*1.05-e.length)*o,e.light+=(.85-e.light)*o,e.far+=(150-e.far)*o;p(),u||(u=!0,t.panel.setLineLight(.6),t.panel.setGlare(t.amountLocal.x,t.amountLocal.y,a*.3,.75,.3),t.flare?.setIdle(.2),t.glints.spawn(e.world(t.amountLocal.clone().add(new G(t.amount.width*.42,t.amountPx*.32,24))),90,1,.8))},h=()=>{c&&(c=!1,d=!0,t.panel.setLineLight(0),t.panel.setGlare(0,0,1,0),t.amount.setLift(1))};return{cashIn:(e,n)=>{n||e.forEach((e,n)=>t.glints.spawn(e.clone().setZ(80),120,1,.5,n*.03))},panelIn:e=>{t.panel.enter(`luxury`),t.panel.lightUp(.8),t.backdrop.setHalo(1),t.backdrop.setRays(.34,e?0:.55),t.motes?.setLevels(1,.9)},lap:e=>{e||t.panel.lap(`twin`,.62)},lapMeet:n=>{n||t.glints.spawn(e.world(t.panel.layout.at(.5,.985).setZ(12)),110,1,.6)},sheen:n=>{if(!n){t.panel.sheen(.62,1);for(let n of t.glintSpots){let r=.08+(n.x+a/2)/a*.42;t.glints.spawn(e.world(n.clone().setZ(10)),Fl(40,70),.95,.5,r)}}},land:n=>{t.glints.spawn(n.clone().setZ(n.z+20),90,.95,.45),t.shockwaves?.spawn(n,70,.4,.9,.08),t.sparks.burst({origin:n,count:12,speed:[180,520],gravity:900,life:[.3,.6],size:[1.8,3.2]}),e.shake(1.6)},charge:(n,r,i)=>{i||(t.badge||t.sparks.converge(n,a*.42,70,r+.1),t.flare?.setSource(n),t.flare?.setIdle(.12),t.backdrop.setRays(.18),e.push(1.035))},countStart:(e,n)=>{if(s&&!n&&(c=!0,t.panel.lap(`comet`,s.stall-s.start)),n||!t.badge)return;let r=t.badge.edgeRadius,i=t.badge.position;t.glints.spawn(new G(i.x+r*Math.SQRT1_2,i.y+r*Math.SQRT1_2,i.z+20),200,1.2,.75);let a=t.badge.lineCentre;for(let{along:e,delay:n}of[{along:.7,delay:.3},{along:1.3,delay:.38}])for(let r of[-1,1])t.glints.spawn(a.clone().add(new G(r*e*t.badge.slotSize,0,10)),60,.9,.5,n);t.backdrop.flash(.2,.35)},escalate:n=>{t.backdrop.flash(.2,.25),t.shockwaves?.spawn(n,a*.5,.5,.8),t.coins.burst(n,14,.7),t.sparks.burst({origin:n,count:50,speed:[300,900]}),e.shake(4)},slam:n=>{h(),t.flare?.setSource(n),t.flare?.flash(1),t.flare?.setIdle(.07),t.backdrop.flash(i.flash,.35),t.backdrop.setRays(.5,i.rays),t.shockwaves?.spawn(n,a*.95,.8,.95,.02),t.shockwaves?.spawn(n,a*.55,.55,.7,.045),t.panel.wave(t.amountLocal.x,t.amountLocal.y,a*1.1,.85,10),t.panel.chroma(3),t.coins.burst(n,i.coins),t.sparks.burst({origin:n,count:i.sparks,speed:[520,1500],forward:[0,320],gravity:650,life:[.5,1.25],size:[2.4,4.8]}),t.glints.spawn(n.clone().setZ(n.z+30),220,1.3,.75),i.fountain&&t.coins.fountain(n.clone().add(new G(0,-t.amountPx*.6,0)),i.fountain),i.rain&&(t.coins.rain(i.rain,22),i.rainBills&&t.bills?.rain(i.rain,12)),i.bills&&t.bills?.burst(n,i.bills),e.shake(i.shake),e.push(1,-.35)},titleImpact:n=>{t.backdrop.flash(.22,.3),t.shockwaves?.spawn(n,r.size.width*.42,.7,.9,.025),t.sparks.burst({origin:n,count:90,speed:[400,1300],gravity:500,life:[.4,1]}),e.shake(i.shake*.6)},update:(e,t)=>{if(c)m(e,t);else if(d){let t=!1;for(let n of f)n.light*=Math.exp(-e/.35),n.light>.002?t=!0:n.light=0;p(),d=t}},idle:(n,r)=>{if(o.amountSheen-=n,o.panelSheen-=n,o.lap-=n,o.glint-=n,o.amountSheen<=0&&(t.amount.sheen(.75),o.amountSheen=4),o.panelSheen<=0&&(t.panel.sheen(.95,.7),o.panelSheen=8),o.lap<=0&&(t.panel.lap(`comet`,2.4),o.lap=6.5),o.glint<=0&&t.glintSpots.length){let n=t.glintSpots[Math.floor(Math.random()*t.glintSpots.length)];t.glints.spawn(e.world(n.clone().setZ(10)),30+Math.random()*30,.8,.6),o.glint=.9+Math.random()*.8}t.amount.setGlow(1.05+.12*Math.sin(r*1.7))},exit:()=>{t.backdrop.setHalo(0),t.motes?.setLevels(0,0),t.flare?.setIdle(0)}}}var Ll=(e,t)=>e+Math.random()*(t-e),Rl=e=>e[Math.floor(Math.random()*e.length)],zl=1.5;function Bl(e){let{scene:t,plan:n}=e,{fx:r}=n,i=t.panel.layout.width,a=t.panel.layout.height,o=t.panel.imageToLocal(.5,.012).setZ(8),s=n.count[n.count.length-1],c=n.crescendo&&n.t.stall!==null&&s?{start:n.t.count,stall:n.t.stall,roll:s.t0,slam:n.t.slam,top:n.tier.payout??1}:null,l=t.frameSpots.map(e=>({p:e,angle:Math.atan2(e.x,-e.y)})),u=e=>{let t=null,n=1/0;for(let{p:r,angle:i}of l)Math.abs(i-e)<n&&(n=Math.abs(i-e),t=r);return t},d=!1,f=!1,p=!1,m=0,h=0,g={flow:5,sparkle:.4,gildedSheen:3,amountSheen:1.5,panelSheen:6},_=[],v=0,y=0,b=new G,x=0,S=0,C=(e,t)=>_.push({at:v+e,run:t}),w=(n,r)=>{let i=e.world(o.clone());t.glints.spawn(i,n,r,.9),t.goldDust?.shower(i,10,.35)},T=(n=Ll(14,30),r=Ll(.5,.9))=>{let i=Math.random()<.7&&t.ornamentSpots.length?t.ornamentSpots:t.frameSpots;i.length&&t.glints.spawn(e.world(Rl(i).clone().setZ(8)),n,r,Ll(.7,1.2))},E=()=>{t.panel.setGilding(1),t.panel.setSpecular(1),t.panel.setOrnamentGlow(.1),t.panel.setExposure(1),y=.12},D=(r,a)=>{if(!c)return;let s=Math.PI*z.clamp(Dl(n,a).value/c.top,0,1);t.panel.setFrameGauge(s,1);let l=z.clamp((a-c.start)/(c.stall-c.start),0,1)**1.4;for(t.backdrop.setHalo(1+.7*l),t.backdrop.setRays(1+.6*l),t.panel.setExposure(.72+.28*l),t.amount.setLift(1+.08*l),y=.06+.2*l,e.push(1.025+.03*l),m+=r*(8+22*l);m>=1;){--m;for(let n of[1,-1]){let r=u(n*s);r&&t.goldDust?.shower(e.world(r.clone().setZ(10)),1,.5)}}if(a<c.stall)t.amount.setGlow(.8+.5*l);else{for(t.amount.setGlow(1.35),f||(f=!0,w(170,1.05),t.panel.setGilding(1),t.panel.setOrnamentGlow(.2)),h+=r*22;h>=1;)--h,T(Ll(12,24),Ll(.5,.85));a>=c.roll&&!p&&(p=!0,t.shaft?.pour(e.world(o.clone()),e.world(t.amountLocal),c.slam-c.roll,i*.55))}},O=()=>{d&&(d=!1,t.panel.setFrameGauge(Math.PI,0),t.panel.setGilding(1),t.shaft?.fade(.7),t.amount.setLift(1),y=.12)};return{cashIn:(e,n)=>{n||e.forEach((e,n)=>{t.glints.spawn(e.clone().setZ(80),90,.8,.6,n*.04),t.goldDust?.shower(e.clone().setZ(60),8,.4)})},panelIn:n=>{t.panel.enter(`regal`),t.backdrop.setHalo(1),t.backdrop.setRays(.7),t.motes?.setLevels(.5,.3),t.goldDust?.setDrift(e.world(new G(0,0,0)),i*1.35,a*1.1,6),y=.05,t.panel.setExposure(.78),n&&(E(),t.gilded?.settle())},lap:e=>{e?(E(),t.gilded?.settle()):c?(t.panel.setGilding(.3),t.panel.setSpecular(.5),t.panel.setExposure(1),t.panel.ornamentWave(1.9,.5),t.gilded?.reveal(1.3),y=.06):(t.panel.flowFrame(zl,`pair`),E(),t.panel.ornamentWave(1.9,.9),t.gilded?.reveal(1.3),C(zl*.94,()=>w(150,1)))},lapMeet:()=>{},sheen:e=>{e||C(1.6,()=>{t.panel.sheen(1.6,.55),t.gilded?.sheen(1.4)})},land:e=>{t.glints.spawn(e.clone().setZ(e.z+18),64,.8,.55),t.goldDust?.shower(e.clone().setZ(e.z+10),8,.4)},badgeLand:e=>{t.goldDust?.ring(e.clone().setZ(e.z+6),t.badge?.slotSize??i*.3,36),t.panel.ornamentWave(1.2,.9)},charge:(n,r,a)=>{a||(t.goldDust?.gather(n.clone().setZ(n.z+10),i*.42,60,r+.15),t.backdrop.setRays(1),t.panel.setOrnamentGlow(.2),t.flare?.setSource(n),t.flare?.setIdle(.04),e.push(1.025))},countStart:(e,n)=>{t.panel.setOrnamentGlow(.1),c&&!n&&(d=!0),!n&&t.badge&&(t.backdrop.flash(.18,.5),t.glints.spawn(e.clone().setZ(e.z+20),110,.75,.55),t.shockwaves?.spawn(e,i*.4,.9,.6,.02),t.goldDust?.shower(e,14,.6))},escalate:n=>{t.backdrop.flash(.16,.45),t.shockwaves?.spawn(n,i*.5,1,.55,.02),t.goldDust?.shower(n,24,.8),t.coins.burst(n,5,.55),t.panel.ornamentWave(1.3,.7),e.shake(r.shake*.5)},slam:n=>{let o=d;O(),t.backdrop.flash(r.flash,.55),t.backdrop.setRays(1,r.rays-1),t.flare?.setSource(n),t.flare?.flash(.55),t.flare?.setIdle(.035),t.shockwaves?.spawn(n,i*.85,1.15,.65,.016),t.glints.spawn(n.clone().setZ(n.z+24),170,1.05,.95),t.goldDust?.spiral(n,Math.round(r.stars*.6),i*.12,a*.55),t.goldDust?.shower(n,Math.round(r.stars*.4),1),t.coins.burst(n,r.coins,.7),r.bills&&t.bills?.burst(n,r.bills,.75),o||(t.panel.flowFrame(1.3,`pair`,1.1),C(1.22,()=>w(120,.85))),t.panel.ornamentWave(1.5,1),t.panel.setOrnamentGlow(.12),t.panel.sheen(1.5,.7),t.gilded?.sheen(1.3);let s=n.clone().add(new G(0,-t.amountPx*.6,0));r.fountain&&t.coins.fountain(s,r.fountain,8),r.rain&&(t.coins.rain(r.rain,7),r.rainBills&&t.bills?.rain(r.rain,4)),e.shake(r.shake),e.push(1,-.15)},titleImpact:e=>{t.backdrop.flash(.12,.5),t.goldDust?.shower(e,28,.7);for(let n of[-1,1])t.glints.spawn(e.clone().add(new G(n*i*.32,0,20)),70,.8,.8,.12)},update:(e,n)=>{v+=e;for(let e=_.length-1;e>=0;e--){if(_[e].at>v)continue;let{run:t}=_[e];_.splice(e,1),t()}d&&D(e,n);let r=t.badge;if(r?.gliding){let n=r.position,i=n.x-b.x,a=n.y-b.y,o=Math.hypot(i,a);for(x=Math.min(x+e*70,3);x>=1&&o>.5;){--x;let e=r.currentSize*Ll(.3,.45),s=r.currentSize*Ll(-.25,.25),c=new G(n.x-i/o*e-a/o*s,n.y-a/o*e+i/o*s,n.z);t.goldDust?.trail(c,1,8)}}r&&b.copy(r.position);let i=r?.dissolveFront??null;if(r&&i!==null&&i<r.currentSize*.48){S+=e*(180+500*(i/(r.currentSize*.48)));let n=r.position;for(;S>=1;){--S;let e=Ll(0,Math.PI*2),r=i*Ll(.85,1.1);t.goldDust?.release(new G(n.x+Math.cos(e)*r,n.y+Math.sin(e)*r,n.z+4),e,1)}}t.frameGlow?.setLevel(y*(.85+.15*Math.sin(n*.8)))},idle:(e,n)=>{g.flow-=e,g.sparkle-=e,g.gildedSheen-=e,g.amountSheen-=e,g.panelSheen-=e,g.flow<=0&&(t.panel.flowFrame(2.6,`pair`,.75),C(2.45,()=>w(90,.7)),g.flow=Ll(7.5,9.5)),g.sparkle<=0&&(T(),g.sparkle=Ll(.35,1.1)),g.gildedSheen<=0&&(t.gilded?.sheen(1.6),g.gildedSheen=Ll(6,8)),g.amountSheen<=0&&(t.amount.sheen(.9),g.amountSheen=5),g.panelSheen<=0&&(t.panel.sheen(1.8,.4),g.panelSheen=11),t.panel.setOrnamentGlow(.1+.05*Math.sin(n*.75)),t.amount.setGlow(1+.1*Math.sin(n*1.4))},exit:()=>{t.backdrop.setHalo(0),t.motes?.setLevels(0,0),t.flare?.setIdle(0),t.goldDust?.setDrift(new G,0,0,0),y=0}}}var $=(e,t)=>e+Math.random()*(t-e);function Vl(e){let{scene:t,plan:n,stage:r}=e,{fx:i}=n,a=t.panel.layout.width,o={amountSheen:1,panelSheen:4,embers:.4,tumbleweed:2.5,glint:.8,brand:4.5,gust:5},s=1,c=0,l=t.panel.layout.at(.5,.86),u=n.crescendo&&n.t.stall!==null?{start:n.t.count,stall:n.t.stall}:null,d=!1,f=!1,p=0,m=0,h=!1,g=0,_=0,v=0,y=0,b=0,x=0,S=new G,C=new G,w=(e,n,r)=>{let i=e.position,a=e.currentSize*.45;if(e.windborne){if(!h&&e.currentSize>1){h=!0;for(let e=0;e<90;e++){let e=$(0,Math.PI*2),t=a*$(.8,1.4);S.set(i.x+Math.cos(e)*t,i.y+Math.sin(e)*t,i.z+10),C.set(-Math.sin(e)*300+120,Math.cos(e)*300+160,0),n.emit(S,1,{vel:C,jitter:60,life:[.6,1.2],size:[1.5,3.2],drag:1.2})}t.dust?.puff(i.clone().setZ(i.z+6),e.currentSize*1.1,{count:4,alpha:.5,life:.9})}for(g+=r*420;g>=1;){--g;let e=$(Math.PI*.45,Math.PI*1.25);S.set(i.x+Math.cos(e)*a*$(.7,1),i.y+Math.sin(e)*a*$(.7,1),i.z+4),C.set($(-60,40),$(-30,30),0),n.emit(S,1,{vel:C,jitter:30,life:[.7,1.3],size:[1.8,3.6],drag:.8})}for(_+=r*18;_>=1;)--_,S.set(i.x-a*.8,i.y+$(-.1,.5)*a,i.z-4),t.dust?.puff(S,e.currentSize*.7,{count:1,alpha:.55,life:.9,speed:20});return}let o=e.chargeLevel;if(e.settled){for(v+=r*(30+90*o);v>=1;){--v;let e=$(-1.2,1.2);S.set(i.x+Math.cos(e)*a,i.y+Math.sin(e)*a,i.z+4),C.set($(30,90)+500*o,$(-40,0),0),n.emit(S,1,{vel:C,jitter:15,life:[.7,1.3],size:[1,2],drag:.6})}if(o<=0)return;for(n.setWind(160+700*o),t.sand?.setWind(1+2.5*o),y+=r*(60+420*o);y>=1;)--y,S.set(i.x-a*$(1.2,3),i.y+$(-1.3,1.3)*a,i.z+$(-10,30)),C.set(500+900*o,$(-30,30),0),n.emit(S,1,{vel:C,jitter:60,life:[.35,.7],drag:.4});return}let s=e.crumbleFront;if(s)for(b+=r*1500;b>=1;)--b,S.set(s.x+$(-4,4),s.y+$(-1,1)*s.half,s.z+6),C.set($(500,1e3),$(-60,160),0),n.emit(S,1,{vel:C,jitter:80,life:[.6,1.2],size:[1.5,3.4],drag:.5})},T=(n,r)=>{if(u){if(r<u.stall){let i=z.clamp((r-u.start)/(u.stall-u.start),0,1)**1.4;if(t.backdrop.setRays(1.25+.5*i),t.backdrop.setReach(i),t.backdrop.setSpin(.8+1.8*i),t.backdrop.setHalo(.6+.4*i),t.panel.setHeatSpot(t.amountLocal.x,t.amountLocal.y,a*(.22+.1*i),.45+.55*i),t.panel.setExposure(.72+.28*i),t.sand?.setWind(1+2.5*i),t.sand?.setLevel(.6+.3*i),t.amount.setHeat(.7*i),t.amount.setBacking(.8*i),t.amount.setGlow(.8-.35*i),t.amount.setLift(1+.06*i),t.flare?.setIdle(.12+.06*i),e.push(1.04+.03*i),p+=n*(12+70*i),p>=3){let n=Math.floor(p);p-=n;let r=e.world(t.amountLocal).add(new G(0,-t.amountPx*.4,0));t.embers?.rise(r,t.amount.width*1.1,.1,n*10)}}else t.amount.setGlow(.45),f||(f=!0,t.sand?.setWind(.03),t.backdrop.setSpin(.08,!0),t.panel.setHeatSpot(t.amountLocal.x,t.amountLocal.y,a*.36,1.3),t.amount.setHeat(.8),t.amount.setBacking(.9),t.flare?.setIdle(.2))}},E=()=>{d&&(d=!1,f=!1,m=1,t.sand?.setWind(1),t.backdrop.setSpin(.8),t.backdrop.setReach(0),t.amount.setLift(1))};return{cashIn:(e,n)=>{n||e.forEach(e=>t.dust?.puff(e.clone().setZ(50),70,{count:4,alpha:.5,life:.8}))},panelIn:e=>{t.panel.enter(`heat`),t.panel.setHaze(.5),t.backdrop.setHalo(.6),t.sand?.setLevel(.35),e&&(t.panel.settle(),t.panel.setBurst(t.sunburst.x,t.sunburst.y,.55),t.backdrop.setRays(1),t.sand?.setLevel(.6),t.flare?.setIdle(.06))},lap:n=>{n||(t.panel.sunrise(1.1),t.panel.setBurst(t.sunburst.x,t.sunburst.y,.55),t.backdrop.setRays(1,.6),t.backdrop.spinKick(2),t.backdrop.flash(.15,.4),t.flare?.setSource(e.world(t.sunburstLocal.clone().setZ(4))),t.flare?.setIdle(.06),t.sand?.setLevel(.6),t.embers?.rise(e.world(t.sunburstLocal.clone()),a*.5,1.2,18))},lapMeet:n=>{if(!n)for(let n of t.glintSpots)t.glints.spawn(e.world(n.clone().setZ(10)),$(40,70),.9,.55,$(0,.25))},sheen:e=>{e||t.panel.sheen(.9,.35)},land:n=>{t.dust?.puff(n.clone().setZ(n.z+8),46,{count:3,alpha:.45,life:.6}),t.glints.spawn(n.clone().setZ(n.z+20),70,.9,.4),e.shake(2)},badgeLand:n=>{let r=t.badge?.slotSize??a*.3;for(let e of[-1,1]){let i=n.clone().add(new G(e*r*.3,-r*.4,6));t.dust?.sideways(i,e,r*.5,{count:4,alpha:.45,life:.8}),t.grains?.emit(i,30,{vel:new G(e*450,60,0),jitter:160,life:[.4,.9],drag:1.2})}e.shake(3)},charge:(n,r,i)=>{i||(t.panel.setHeatSpot(t.amountLocal.x,t.amountLocal.y,a*.22,1),t.embers?.rise(n.clone().add(new G(0,-t.amountPx*.4,0)),t.amount.width*1.1,r,60),t.badge||t.sparks.converge(n,a*.4,40,r+.1),t.backdrop.setRays(1.25),t.flare?.setSource(n),t.flare?.setIdle(.12),e.push(1.04))},countStart:(e,n)=>{t.panel.setHeatSpot(t.amountLocal.x,t.amountLocal.y,a*.22,.45),u&&!n&&(d=!0),!n&&t.badge&&(t.sand?.gust(.9),t.dust?.gust(1,5,{alpha:.3}),t.grains?.setWind(900),x=.9,t.backdrop.flash(.18,.3))},escalate:n=>{t.backdrop.flash(.25,.22),t.dust?.ring(n,a*.5,14,{alpha:.45}),t.sand?.gust(.5),t.nuggets?.burst(n,8,.7),t.coins.burst(n,6,.7),t.bills?.burst(n,6,.8),t.embers?.burst(n,24),t.backdrop.setRays(1.25,.5),e.shake(6)},slam:n=>{E(),t.panel.setHeatSpot(t.amountLocal.x,t.amountLocal.y,a*.3,0),t.flare?.setSource(n),t.flare?.flash(1),t.flare?.setIdle(.07),t.backdrop.flash(i.flash,.35),t.backdrop.setRays(1,i.rays),t.backdrop.spinKick(5),t.shockwaves?.spawn(n,a*.9,.7,.9,.025),t.dust?.ring(n,a*.75,22),t.sand?.gust(1),t.dust?.gust(1,8),t.panel.wave(t.amountLocal.x,t.amountLocal.y,a,.8,8),t.nuggets?.burst(n,i.stars),t.coins.burst(n,i.coins),t.bills?.burst(n,i.bills,1.1),t.sparks.burst({origin:n,count:i.sparks,speed:[500,1400],forward:[0,300],gravity:700,life:[.5,1.1],size:[2.4,4.4]}),t.embers?.burst(n,40,[150,500]);let r=n.clone().add(new G(0,-t.amountPx*.6,0));i.fountain&&(t.nuggets?.fountain(r,i.fountain,12),t.coins.fountain(r,i.fountain,14),t.bills?.fountain(r,i.fountain,10)),i.rain&&(t.nuggets?.rain(i.rain,8),t.coins.rain(i.rain,8),t.bills?.rain(i.rain,8+i.rain*3)),i.rain>=5&&(t.sand?.storm(i.rain),t.dust?.stream(i.rain,1),t.backdrop.setStorm(1),c=i.rain),e.shake(i.shake),e.push(1,-.4)},titleImpact:n=>{t.backdrop.flash(.2,.3),t.dust?.ring(n,r.size.width*.3,14,{alpha:.4}),e.shake(i.shake*.5)},update:(e,n)=>{c>0&&(c-=e,c<=0&&t.backdrop.setStorm(0)),x>0&&(x-=e,x<=0&&t.grains?.setWind(200)),t.badge&&t.grains&&w(t.badge,t.grains,e),d&&T(e,n),m>0&&(m=m>.01?m*Math.exp(-e/.35):0,t.amount.setHeat(m*.8),t.amount.setBacking(m*.9))},idle:(n,r)=>{if(o.amountSheen-=n,o.panelSheen-=n,o.embers-=n,o.tumbleweed-=n,o.glint-=n,o.brand-=n,o.gust-=n,o.amountSheen<=0&&(t.amount.sheen(.7),o.amountSheen=4),o.panelSheen<=0&&(t.panel.sheen(1,.3),o.panelSheen=9),o.embers<=0&&(t.embers?.rise(e.world(l.clone().setX($(-a*.4,a*.4)).setZ(12)),a*.2,.3,12),o.embers=$(.6,1.2)),o.glint<=0&&t.glintSpots.length){let n=t.glintSpots[Math.floor(Math.random()*t.glintSpots.length)];t.glints.spawn(e.world(n.clone().setZ(10)),$(30,55),.8,.6),o.glint=$(1,1.8)}o.brand<=0&&(t.brandTitle?.flare(.3),o.brand=$(5,8)),o.tumbleweed<=0&&t.tumbleweed&&!t.tumbleweed.rolling&&(t.tumbleweed.roll(s),s=s===1?-1:1,o.tumbleweed=$(8,13)),o.gust<=0&&(t.sand?.gust(.3),o.gust=$(5,8)),t.amount.setGlow(1.05+.15*Math.sin(r*1.9))},exit:()=>{t.backdrop.setHalo(0),t.backdrop.setStorm(0),t.panel.setHaze(0),t.sand?.setLevel(0),t.flare?.setIdle(0),t.panel.setBurst(t.sunburst.x,t.sunburst.y,0)}}}var Hl=.09,Ul=.34;function Wl(e){let{stage:t,scene:n,plan:r}=e,{camera:i}=t,a=0,o=`ready`,s=[],c=0,l=0,u=new Set,d=new F(1,{response:.9,bounce:0},2e-4),f=0,p={x:0,y:0,set:!1},m=null,h=e=>(n.panel.root.updateMatrixWorld(),n.panel.root.localToWorld(e.clone())),g=i=>({scene:n,plan:r,stage:t,sources:i,kit:null,world:h,shake:e=>{f=Math.max(f,e)},push:(e,t=0)=>{d.to(e),t&&d.kick(t)},onCardExit:e.onCardExit,onButton:e.onButton,enterIdle:()=>{o=`loop`}}),_=(e=-1)=>{for(;c<s.length&&s[c].at<=a;){let t=s[c++];t.run(t.at<e)}},v=t=>{let n=e=>e>a&&(e-a)/t<=Hl;!u.has(`slam`)&&(n(r.t.slam)||a>=r.t.slam)&&(u.add(`slam`),e.sounds.slam()),r.holds.forEach((t,r)=>{let i=`hold${r}`;!u.has(i)&&n(t.t)&&(u.add(i),e.sounds.escalate())})},y=e=>{if(m?.idle(e,a),p.set){let{width:e,height:r}=t.size,i=z.clamp((p.x-e/2)/(e/2),-1,1),a=z.clamp(-(p.y-r/2)/(r/2),-1,1);n.panel.setTilt(i,a)}},b=e=>{d.step(e),f*=Math.exp(-e/.16);let n=f*(Math.sin(a*91)*.6+Math.sin(a*143+1.7)*.4),r=f*(Math.sin(a*79+.6)*.6+Math.sin(a*131+2.9)*.4);i.position.set(n,r,t.restDistance()/Math.max(d.value,.5)),i.rotation.z=f*7e-4*Math.sin(a*67)},x=()=>{let e=n.panel.root,{width:r,height:i}=t.size,a=n.panel.layout.width*e.scale.x,s=n.panel.layout.height*e.scale.y;n.backdrop.setPanelRect(r/2+e.position.x-a/2,i/2-e.position.y-s/2,a,s);let c=h(n.sunburstLocal);n.backdrop.setBurstCentre(r/2+c.x,i/2-c.y),n.motes?.setSource(h(n.lightSource),n.panel.layout.width*.17,n.panel.layout.height*.78),o===`loop`&&n.flare?.setSource(h(n.amountLocal))},S=t=>{if(o===`done`)return!1;let i=o===`play`?Ol(r,a):1,s=t*i;if(o===`play`&&v(i),a+=s,_(),a>=r.t.count&&a<r.t.slam&&n.amount.counts){let{value:e,rate:t}=Dl(r,a);n.amount.setValue(e,t);let i=r.tier.payout?e/r.tier.payout:1;n.amount.setGlow(.65+i*.6)}m?.update(s,a),o===`loop`&&y(s);let c=n.panel.opacity;n.backdrop.update(s,a),n.motes?.update(s,a),n.panel.update(s,a),n.tiles.update(s,c);for(let e of n.lines)e.update(s,c);for(let e of n.texts)e.update(s,c);return n.gilded?.update(s,a,c),n.frameGlow?.update(c),n.panelShadow?.update(s,c),n.amount.update(s,c),n.title?.update(s,a,c),n.button?.update(s,c),n.badge?.update(s,a),n.sparks.update(s),n.coins.update(s,a),n.bills?.update(s),n.shockwaves?.update(s),n.flare?.update(s,a),n.glints.update(s),n.speedLines?.update(s),n.halftone?.update(s),n.comicStars?.update(s),n.goldDust?.update(s,a),n.shaft?.update(s),n.spotlights?.update(a),n.sand?.update(s,a),n.dust?.update(s),n.grains?.update(s),n.bolts?.update(s),n.embers?.update(s),n.nuggets?.update(s,a),n.tumbleweed?.update(s,c),b(s),x(),o===`exit`&&a>=l?(o=`done`,e.onExited(),!1):!0};return{start:e=>{let r=g(e);m=n.style===`comic`?Pl(r):n.style===`regal`?Bl(r):n.style===`heat`?Vl(r):Il(r),r.kit=m,s=jl(r),n.events.onTileLand=(e,t)=>Ml(r,e,t),n.events.onBadgeLaunch=e=>m?.badgeLaunch?.(e),n.events.onBadgeLand=e=>m?.badgeLand?.(e),a=0,c=0,o=`play`,t.run(S)},skip:()=>{if(o!==`play`)return;let t=s.findIndex(e=>e.name===`slam`);if(c<=t){a=r.t.slam-1e-4,_(r.t.slam),n.panel.settle(),n.backdrop.settle(),n.tiles.settle(),n.badge?.hide(),n.amount.show(),n.amount.land(),d.jump(1),u.has(`slam`)||(u.add(`slam`),e.sounds.slam());return}let i=s.find(e=>e.name===`button`);if(i&&c<s.length&&s[c].at<=i.at){let e=a;for(let t=c;t<s.length;t++)s[t].at<=i.at+.31&&(s[t].at=e);_()}},exit:()=>{o!==`exit`&&o!==`done`&&(o=`exit`,l=a+Ul,n.panel.exit(),n.tiles.fadeOut(),n.backdrop.setFocus(0),n.backdrop.setRays(0),m?.exit(),n.button?.press())},setPointer:(e,t)=>{p.x=e,p.y=t,p.set=!0},setButtonHover:e=>n.button?.setHover(e),get skippable(){return o===`play`},stop:()=>{o=`done`,t.stop()}}}var Gl=2048;async function Kl(e,t){try{await document.fonts?.load(`${t} 64px ${e}`)}catch{}}function ql(e){let{family:t,weight:n,fontPx:r,bevelBlur:i,glowBlur:a,tabular:o=!1}=e,s=[...new Set(e.chars)],c=`${n} ${r}px ${t}, sans-serif`,l=document.createElement(`canvas`).getContext(`2d`);l.font=c;let u=0,d=0,f=0,p=new Map,m=new Map;for(let e of s){let t=l.measureText(e);p.set(e,t.width),m.set(e,{top:t.actualBoundingBoxAscent,bottom:t.actualBoundingBoxDescent}),u=Math.max(u,t.actualBoundingBoxAscent),d=Math.max(d,t.actualBoundingBoxDescent),/\d/.test(e)&&(f=Math.max(f,t.width))}for(let e of`0123456789`)f=Math.max(f,l.measureText(e).width);if(o)for(let e of s)/\d/.test(e)&&p.set(e,f);let h=Math.ceil(a*2.6),g=Math.max(...p.values(),1),_=Math.ceil(u+d),v=Math.ceil(g+h*2),y=Math.ceil(_+h*2),b=Math.max(1,Math.min(s.length,Math.floor(Gl/v))),x=Math.ceil(s.length/b),S=b*v,C=x*y,w=document.createElement(`canvas`);w.width=S,w.height=C;let T=w.getContext(`2d`,{willReadFrequently:!0});T.font=c,T.textBaseline=`alphabetic`,T.textAlign=`center`,T.fillStyle=`#fff`,s.forEach((e,t)=>{let n=t%b*v+v/2,r=Math.floor(t/b)*y+h+u;T.fillText(e,n,r)});let E=T.getImageData(0,0,S,C).data,D=e=>{if(!(e>0))return E;let t=document.createElement(`canvas`);t.width=S,t.height=C;let n=t.getContext(`2d`,{willReadFrequently:!0});return n.filter=`blur(${e}px)`,n.drawImage(w,0,0),n.getImageData(0,0,S,C).data},O=D(i),k=D(a),A=document.createElement(`canvas`);A.width=S,A.height=C;let ee=A.getContext(`2d`),j=ee.createImageData(S,C);for(let e=0;e<S*C;e++)j.data[e*4]=E[e*4+3],j.data[e*4+1]=O[e*4+3],j.data[e*4+2]=k[e*4+3],j.data[e*4+3]=255;ee.putImageData(j,0,0);let M=new We(A);M.generateMipmaps=!0,M.minFilter=xe,M.magFilter=ge;let N=new Map;return s.forEach((e,t)=>{let n=t%b,r=Math.floor(t/b),i=n*v/S,a=(n+1)*v/S,o=1-r*y/C,s=1-(r+1)*y/C;N.set(e,{uv:new K(i,s,a,o),advance:p.get(e)??0,...m.get(e)??{top:0,bottom:0}})}),{texture:M,cells:N,cellW:v,cellH:y,pad:h,fontPx:r,boxH:_,ascent:u,digitAdvance:f}}var Jl=90,Yl=512,Xl=.12,Zl=()=>new Promise(e=>requestAnimationFrame(()=>e())),Ql=e=>e<0?0:e>1?1:e,$l=(e,t)=>{let n=document.createElement(`canvas`);return n.width=e,n.height=t,n};function eu(e,t,n,r){let i=$l(t,n),a=i.getContext(`2d`),o=a.createImageData(t,n);for(let t=0;t<e.length;t++)o.data[t*4]=255,o.data[t*4+1]=255,o.data[t*4+2]=255,o.data[t*4+3]=Math.round(e[t]*255);a.putImageData(o,0,0);let s=$l(t,n).getContext(`2d`,{willReadFrequently:!0});s.filter=`blur(${r}px)`,s.drawImage(i,0,0);let c=s.getImageData(0,0,t,n).data,l=new Float32Array(e.length),u=0;for(let e=0;e<l.length;e++)l[e]=c[e*4+3]/255,u=Math.max(u,l[e]);if(u>0)for(let e=0;e<l.length;e++)l[e]=Math.min(1,l[e]/u);return l}async function tu(e,t,n){let r=Math.min(1,Yl/Math.max(t,n)),i=Math.max(1,Math.round(t*r)),a=Math.max(1,Math.round(n*r)),o=Math.round(Math.max(i,a)*Xl),s=i+2*o,c=a+2*o,l=s*c,u=$l(s,c).getContext(`2d`,{willReadFrequently:!0});u.drawImage(e,o,o,i,a);let d=u.getImageData(0,0,s,c).data,f=new Float32Array(l);for(let e=0;e<l;e++)f[e]=d[e*4+3]<128?0:1e9;for(let e=0;e<c;e++)for(let t=0;t<s;t++){let n=e*s+t,r=f[n];r!==0&&(t>0&&(r=Math.min(r,f[n-1]+3)),e>0&&(r=Math.min(r,f[n-s]+3),t>0&&(r=Math.min(r,f[n-s-1]+4)),t<s-1&&(r=Math.min(r,f[n-s+1]+4))),f[n]=r)}for(let e=c-1;e>=0;e--)for(let t=s-1;t>=0;t--){let n=e*s+t,r=f[n];r!==0&&(t<s-1&&(r=Math.min(r,f[n+1]+3)),e<c-1&&(r=Math.min(r,f[n+s]+3),t<s-1&&(r=Math.min(r,f[n+s+1]+4)),t>0&&(r=Math.min(r,f[n+s-1]+4))),f[n]=r)}await Zl();let p=new Float32Array(l),m=new Float32Array(l),h=new Float32Array(l);for(let e=0;e<l;e++){let t=Math.max(0,f[e]/3-.5)/r;h[e]=t;let n=d[e*4+3]/255;if(n<=0)continue;let i=d[e*4]/255,a=d[e*4+1]/255,o=d[e*4+2]/255,s=.2126*i+.7152*a+.0722*o,c=Ql((i-o-.1)*4)*Ql((s-.16)*3.5)*n;t<33?p[e]=c:m[e]=c}let g=[],_=[];for(let e=o;e<o+a;e+=5)for(let t=o;t<o+i;t+=5){let n=.55,r=-1,c=!1;for(let l=e;l<Math.min(e+5,o+a);l++)for(let e=t;e<Math.min(t+5,o+i);e++){let t=l*s+e,i=Math.max(p[t],m[t]);i>n&&(n=i,r=t,c=p[t]>m[t])}if(r<0)continue;let l={x:(r%s-o+.5)/i,y:1-(Math.floor(r/s)-o+.5)/a};(c?g:_).push(l)}let v=e=>{for(let t=e.length-1;t>0;t--){let n=Math.floor(Math.random()*(t+1));[e[t],e[n]]=[e[n],e[t]]}return e.slice(0,Jl)},y=eu(p,s,c,Math.max(2,4*r*2));await Zl();let b=eu(m,s,c,Math.max(2,5*r*2));await Zl();let x=$l(s,c),S=x.getContext(`2d`),C=S.createImageData(s,c);for(let e=0;e<l;e++)C.data[e*4]=Math.round(Ql(h[e]/64)*255),C.data[e*4+1]=Math.round(y[e]*255),C.data[e*4+2]=Math.round(b[e]*255),C.data[e*4+3]=255;S.putImageData(C,0,0);let w=new We(x);return w.flipY=!1,w.generateMipmaps=!0,w.minFilter=xe,w.magFilter=ge,w.colorSpace=``,{texture:w,mapping:new K(i/s,a/c,o/s,o/c),margin:new U(o/i,o/a),frameSpots:v(g),ornamentSpots:v(_)}}var nu=`######PRIZE_STR######`,ru=()=>new Promise(e=>requestAnimationFrame(()=>e()));async function iu(e){if(!e)return null;try{let t=new Je;t.setOptions({imageOrientation:`flipY`,premultiplyAlpha:`none`});let n=await t.loadAsync(e),r=new Be(n);return r.flipY=!1,r.generateMipmaps=!0,r.minFilter=xe,r.anisotropy=4,r.needsUpdate=!0,{texture:r,width:n.width,height:n.height}}catch{return null}}var au=e=>{let t=new We(e);return t.generateMipmaps=!0,t.minFilter=xe,t.anisotropy=4,t};async function ou(e){let{theme:t,sizes:n}=e,r=t.rewardPopup,i=r.wordings.textsData.find(e=>e.text.includes(nu))??null,a=r.reveal?.titleFont??{fontFamily:`Oswald`,fontWeight:`700`},o=r.winningPrizesList,s=iu(r.backgroundImage);await Promise.all([Kl(i?.fontFamily??`Oswald`,i?.fontWeight??`600`),Kl(o.label.fontFamily,o.label.fontWeight),Kl(o.prize.fontFamily,o.prize.fontWeight),Kl(a.fontFamily,a.fontWeight),Kl(r.button.fontFamily,r.button.fontWeight),Kl(`Poppins`,`700`),...r.wordings.textsData.map(e=>Kl(e.fontFamily,e.fontWeight))]);let[c,l,u,...d]=await Promise.all([li(t.images.boxBgAfterScratch),li(r.button.buttonImage),e.withBadge&&t.jackpotBadge?li(t.jackpotBadge.image):Promise.resolve(null),...e.icons.map(e=>li(Yr(t.name,e)))]);await ru();let f=o.single??{},p=f.iconSize!==void 0&&f.boxSize!==void 0?f.iconSize/f.boxSize:.65,m=new Map,h=new Map;e.icons.forEach((e,t)=>{h.set(e,d[t]);let n=document.createElement(`canvas`);n.width=n.height=256;let r=n.getContext(`2d`);c&&ui(r,c,0,0,256,256);let i=d[t];if(i){let e=256*p;di(r,i,(256-e)/2,(256-e)/2,e,e)}m.set(e,au(n))}),await ru();let g=null;if(l){let e=r.button,t=document.createElement(`canvas`);t.width=l.naturalWidth,t.height=l.naturalHeight;let i=t.getContext(`2d`);i.drawImage(l,0,0);let a=t.height/n.buttonHeight;i.font=`${e.fontWeight} ${e.fontSize*n.panelWidth*a}px ${e.fontFamily}, sans-serif`,i.fillStyle=e.color,i.textAlign=`center`,i.textBaseline=`middle`;let o=(e.textOffset?.x??0)*n.panelWidth*a,s=(e.textOffset?.y??0)*n.panelWidth*a;i.fillText(e.buttonText,t.width/2+o,t.height/2+s),g={texture:au(t),aspect:t.width/t.height}}let _=null;if(u&&t.jackpotBadge){let n=u.naturalWidth/u.naturalHeight,r=document.createElement(`canvas`);r.width=512,r.height=Math.round(512/n);let i=r.getContext(`2d`);i.drawImage(u,0,0,r.width,r.height),e.jackpot&&pt(i,t.jackpotBadge,e.jackpot,0,0,r.width,r.height),_={texture:au(r),aspect:n}}await ru();let v=i??{fontFamily:`Oswald`,fontWeight:`600`},y=Math.round(Math.min(220,Math.max(96,n.amountPx*2.2))),b=ql({chars:[...new Set([...`0123456789`,...e.recap])].filter(e=>e.trim()),family:v.fontFamily,weight:v.fontWeight,fontPx:y,bevelBlur:y*.035,glowBlur:y*.16,tabular:!0});await ru();let x=r.reveal?.style===`regal`,S=null;if(e.titles.length){let t=Math.round(Math.min(260,Math.max(150,n.titlePx*1.15)));S=ql({chars:[...new Set(e.titles.join(``))].filter(e=>e.trim()),family:a.fontFamily,weight:a.fontWeight,fontPx:t,bevelBlur:t*.03,glowBlur:t*.075})}let C=await s,w=null,T=null;x&&C&&(await ru(),w=await tu(C.texture.image,C.width,C.height)),x&&r.wordings.titleData?.text.trim()&&(await ru(),T=await tl(r.wordings.titleData,r.size.height/r.size.width));let E=e.withBills?await Ls():null;return{art:C,tiles:m,icons:h,button:g,badge:_,amountAtlas:b,titleAtlas:S,amountText:i,frameMap:w,gildedTitle:T,banknote:E}}function su(e){e.art?.texture.dispose(),(e.art?.texture.image)?.close?.();for(let t of e.tiles.values())t.dispose();e.button?.texture.dispose(),e.badge?.texture.dispose(),e.amountAtlas.texture.dispose(),e.titleAtlas?.texture.dispose(),e.frameMap?.texture.dispose()}var cu=ei.remToScene/Ze*(100/(11.2/9)),lu=3.75,uu=()=>parseFloat(getComputedStyle(document.documentElement).fontSize)||16;function du(e){let t=k(null),n=k(null),r=k(!1),i=k(!1),a=k(!1),o=P(null),s=P(null),l=Qr(e),u=null,d=null,f=null,p=null,m=null,h=null,g=0,_=null,v=()=>{let e=l.rewardPopup;o.value=e?{width:e.size.width*cu,height:e.size.height*cu}:null};v();let y=()=>{g++,m?.stop(),m=null,u?.dispose(),u=null,d&&su(d),d=null,f=null,p=null,h=null,r.value=!1,i.value=!1,a.value=!1},x=async e=>{let r=l.rewardPopup,i=t.value,a=n.value;if(!r||!i||!a)return!1;let o=g;c(`scratchcard_win`),c(`scratchcard_bonus`);let m=xl(pl(e.recap,e.jackpot,r.reveal?.tiers??dl),Math.max(1,e.rows.length),r.reveal?.style??`luxury`,r.reveal?.escalation),{tier:h}=m,_=a.getBoundingClientRect(),v=uu(),y=r.wordings.textsData.find(e=>e.text.includes(`######PRIZE_STR######`)),b=await ou({theme:l,icons:[...new Set(e.rows.map(e=>e.icon))],recap:e.recap,jackpot:e.jackpot,titles:[...h.steps.map(e=>e.title),...h.title?[h.title]:[]],withBadge:m.fx.badge,withBills:m.fx.bills>0||m.fx.rainBills,sizes:{amountPx:(y?.fontSize??.075)*_.width,titlePx:window.innerHeight*.165,panelWidth:_.width,buttonHeight:lu*v}});if(o!==g)return su(b),!1;let x=Yi(i),S=ul({stage:x,assets:b,theme:l,plan:m,rows:e.rows,recap:e.recap,box:{x:_.left,y:_.top,width:_.width,height:_.height},rootFontPx:v});if(await x.warmUp(),o!==g)return x.dispose(),su(b),!1;x.onResize(()=>{let e=n.value?.getBoundingClientRect();e&&f&&f.panel.place(x.toWorld(e.left+e.width/2,e.top+e.height/2),e.width,e.height)}),u=x,d=b,f=S,p=m;let C=r.button;return s.value=b.button?{x:C.position.x,y:C.position.y,width:lu*b.button.aspect,height:lu,label:C.buttonText}:null,!0},S=e=>h||=x(e),C=async(e,t)=>{if(!await S(e)||!u||!f||!p){t.onExit();return}let n=l.scratchableAreas,o=t.boxes.map(e=>e.map(e=>n[e]?t.project(n[e].region):null).filter(e=>!!e).sort((e,t)=>e.x-t.x||e.y-t.y)),s=l.jackpotBadge,c=null;if(p.fx.badge&&s&&d?.badge){let e=l.size.width/l.size.height,n=s.size/d.badge.aspect*e;c=t.project({x:s.position.x,y:s.position.y,w:s.size,h:n})}m=Wl({stage:u,scene:f,plan:p,sounds:{slam:()=>b(`scratchcard_win`),escalate:()=>b(`scratchcard_bonus`)},onCardExit:t.onExit,onButton:()=>{a.value=!0,i.value=!1},onExited:()=>{let e=_;_=null,e?.()}}),r.value=!0,i.value=!0,m.start({tiles:o.flat(),badge:c})},w=()=>m?.skip(),T=()=>new Promise(e=>{if(!m)return e();_=e,a.value=!1,m.exit()}),E=()=>y(),D=e=>{y(),l=Qr(e),v()},O=e=>m?.setPointer(e.clientX,e.clientY);return window.addEventListener(`pointermove`,O),de(()=>{window.removeEventListener(`pointermove`,O),y()}),{stageRef:t,boxRef:n,active:r,skippable:i,buttonVisible:a,size:o,button:s,prepare:S,show:C,skip:w,claim:T,hide:E,setTheme:D,setButtonHover:e=>m?.setButtonHover(e)}}var fu={class:`absolute inset-0 flex items-center justify-center`},pu=[`aria-label`],mu={key:0,class:`pointer-events-auto`},hu=I({__name:`RewardReveal`,props:{theme:{}},emits:[`claim`],setup(e,{expose:n,emit:r}){let o=e,c=r,l=du(o.theme),{stageRef:u,boxRef:f,active:p,skippable:m,buttonVisible:h,size:g,button:v}=l,b=D(()=>p.value&&h.value),x=k(null),S={frame:()=>x.value,focus:()=>l.setButtonHover(!0),blur:()=>l.setButtonHover(!1)};async function w(){C(`close`),await l.claim(),c(`claim`)}let E=e=>{!m.value||e.key!==` `&&e.key!==`Enter`||(e.preventDefault(),l.skip())};return i(()=>window.addEventListener(`keydown`,E)),de(()=>window.removeEventListener(`keydown`,E)),n({prepare:l.prepare,show:l.show,hide:l.hide,setTheme:l.setTheme,offering:b}),(e,n)=>(a(),t(`div`,{class:R([`pointer-events-none fixed inset-0 z-30`,L(p)?`visible`:`invisible`])},[T(`div`,{ref_key:`stageRef`,ref:u,class:`absolute inset-0`},null,512),L(p)&&L(m)?(a(),t(`div`,{key:0,class:`pointer-events-auto absolute inset-0`,onPointerdown:n[0]||=e=>L(l).skip()},null,32)):_(``,!0),T(`div`,fu,[T(`div`,{ref_key:`boxRef`,ref:f,class:`relative`,style:se({width:`${L(g)?.width??29}rem`,height:`${L(g)?.height??36}rem`})},[L(p)&&L(h)&&L(v)?y((a(),t(`button`,{key:0,type:`button`,class:`pointer-events-auto absolute -translate-x-1/2 -translate-y-1/2 cursor-pointer rounded-md opacity-0`,style:se({left:`${L(v).x*100}%`,top:`${L(v).y*100}%`,width:`${L(v).width}rem`,height:`${L(v).height}rem`}),"aria-label":L(v).label,onMouseenter:n[1]||=e=>L(l).setButtonHover(!0),onMouseleave:n[2]||=e=>L(l).setButtonHover(!1),onClick:w},[ce(ue(L(v).label),1)],44,pu)),[[L(M),S]]):_(``,!0),L(p)&&L(h)&&L(v)?(a(),t(`div`,{key:1,ref_key:`closeFrame`,ref:x,class:`pointer-events-none absolute -translate-x-1/2 -translate-y-1/2 rounded-lg`,style:se({left:`${L(v).x*100}%`,top:`${L(v).y*100}%`,width:`${L(v).width+.75}rem`,height:`${L(v).height+.75}rem`})},null,4)):_(``,!0),T(`div`,{class:`pointer-events-none absolute left-1/2 mt-4 -translate-x-1/2`,style:se({top:L(v)?`max(100%, calc(${L(v).y*100}% + ${L(v).height/2}rem))`:`100%`})},[ie(s,{name:`m-rise`},{default:d(()=>[b.value?(a(),t(`div`,mu,[oe(e.$slots,`below`)])):_(``,!0)]),_:3})],4)],4)])],2))}}),gu={class:`surface-dark flex w-max flex-col gap-2 rounded-xl p-2 text-white shadow-elev-3 ring-1 ring-inset ring-tint-300 squircle`},_u={class:`flex items-center gap-3`},vu=600,yu=I({__name:`ScratchAgain`,props:{remaining:{},requesting:{type:Boolean},duration:{}},emits:[`again`,`expire`],setup(n,{emit:r}){let o=n,s=r,c=D(()=>o.remaining<=0?j(`scratch_card.no_card_left`):j(`scratch_card.cards_left`,o.remaining)),l=k(0),u;function d(){u!==void 0&&clearTimeout(u),u=void 0}function f(){d(),o.duration&&(l.value++,u=window.setTimeout(()=>s(`expire`),o.duration))}fe(()=>o.requesting,e=>e?d():f());let p=k(null),h=1/0,g={default:!0,enter:()=>{performance.now()>=h&&(p.value?.$el)?.click()}};return i(()=>{h=performance.now()+vu,f()}),de(d),(r,i)=>(a(),t(`div`,gu,[T(`div`,_u,[y(ie(L(m),{ref_key:`button`,ref:p,label:L(j)(`scratch_card.scratch_another`),icon:L(Ye),variant:`primary`,size:`sm`,class:`shrink-0 whitespace-nowrap`,disabled:n.remaining<=0,loading:n.requesting,onClick:i[0]||=e=>s(`again`)},null,8,[`label`,`icon`,`disabled`,`loading`]),[[L(M),g]]),i[1]||=T(`span`,{class:`h-6 w-px shrink-0 bg-tint-300`},null,-1),T(`p`,{class:R([`pr-2 text-xs font-light whitespace-nowrap`,n.remaining>0?`text-white/60`:`text-white/70`])},ue(c.value),3)]),n.duration?(a(),t(`div`,{key:0,class:R(n.requesting&&`invisible`)},[(a(),O(L(e),{key:l.value,variant:`thin`,duration:n.duration},null,8,[`duration`]))],2)):_(``,!0)]))}}),bu={key:2,class:`absolute left-4 top-4 z-30 flex gap-2`},xu=[`onClick`],Su={class:`relative p-8 text-center text-white`},Cu={class:`mx-auto flex size-14 items-center justify-center rounded-xl border border-primary-250 bg-primary-150 text-primary squircle`},wu={class:`mt-6 text-xl font-medium tracking-tight`},Tu={class:`mt-3 text-sm font-light leading-relaxed text-white/70`},Eu={class:`mt-8 flex gap-3`},Du=3,Ou=8e3,ku=5e3,Au=700,ju=300,Mu=I({__name:`ScratchCard`,props:{data:{}},emits:[`hideInterface`],setup(e,{emit:c}){let l=e,f=c;x();let{sendNui:v}=n(),w=N(),E=k(null),P=k(null),te=k(!0),re=k(!1),oe,F,I=k(!1),ce=k(!1),pe=k(!1),z=k(!1),B,he=D(()=>l.data.remaining??0),ge=0,_e,ve=new Map,ye=[];le(()=>!0);let{containerRef:V,currentFace:be,padDriving:xe,setTheme:Se,revealBox:Ce,highlightMatchedBoxes:we,projectFaceRect:H}=ii(l.data.theme?Qr(l.data.theme):null,void 0,{onBoxRevealThreshold:e=>Te(e),onAllBoxesScratched:()=>Ee(),padEnabled:()=>te.value&&!re.value&&!ce.value&&!I.value},()=>l.data.jackpot);function Te(e){let t=l.data.boxes[e];Ce(e,t);let n=(ve.get(t)??0)+1;if(ve.set(t,n),l.data.prizes?.[t]&&n===Du&&!ye.includes(t)){ye.push(t);let e=l.data.boxes.reduce((e,n,r)=>n===t?[...e,r]:e,[]),n=we(e);n>0&&(ge=Math.max(ge,performance.now()+n))}}function Ee(){ce.value=!0;let e=ye.map(e=>({prize:l.data.prizes?.[e]??``,icon:e,count:Du}));if(e.length===0){pe.value=!0,C(`notify`);return}let t={wins:e,recap:l.data.prizesRecapStr??``},n=ge-performance.now();n>0?_e=window.setTimeout(()=>Ae(t),n):Ae(t)}let De=D(()=>!!(Ie.value&&Qr(Ie.value).rewardPopup?.reveal));function Oe(){let e=Ie.value?Qr(Ie.value):null,t=l.data.prizes??{};return{rows:Object.keys(t).map(Number).filter(e=>l.data.boxes.filter(t=>t===e).length>=Du).sort((e,t)=>l.data.boxes.indexOf(e)-l.data.boxes.indexOf(t)).map(n=>({icon:n,label:`${Du} ${e?.iconsLabels?.[String(n)]?.plural??``}`.trim(),prize:t[n]})),recap:l.data.prizesRecapStr??``,jackpot:l.data.jackpot}}function ke(){F!==void 0&&clearTimeout(F),F=void 0,De.value&&Oe().rows.length&&(F=window.setTimeout(()=>{F=void 0,P.value?.prepare(Oe())},Au))}function Ae(e){if(v(`scratchCard_collectPrize`,{prizes:l.data.prizes??{},prizesRecapStr:l.data.prizesRecapStr??``}),De.value&&P.value){let e=Oe(),t=e.rows.map(e=>l.data.boxes.reduce((t,n,r)=>n===e.icon?[...t,r]:t,[]));P.value.show(e,{boxes:t,project:H,onExit:()=>{re.value=!0,oe=window.setTimeout(()=>{te.value=!1},ju)}})}else te.value=!1,b(`scratchcard_win`),E.value?.show(e)}function U(){f(`hideInterface`)}function je(){z.value=!1,B!==void 0&&clearTimeout(B),B=void 0}function Me(){z.value||he.value<=0||(z.value=!0,v(`scratchCard_scratchAnother`),B=window.setTimeout(je,ku),w.value&&ae()&&Ne())}fe(()=>l.data.remaining,e=>{z.value&&(e??0)<=0&&(C(`error`),je())});function Ne(){window.setTimeout(()=>{let e=[1,2,3,4,5,6,7,8,9],t=Math.random()<.5?e[Math.floor(Math.random()*e.length)]:null,n=t?[t,t,t]:[],r=new Map;for(;n.length<9;){let i=e[Math.floor(Math.random()*e.length)];i===t||(r.get(i)??0)>=2||(r.set(i,(r.get(i)??0)+1),n.push(i))}n.sort(()=>Math.random()-.5);let i=l.data.jackpot??`150 000 $`;window.postMessage({action:`setInterfaceData`,interfaceId:`scratchCard`,data:{visible:!0,theme:Ie.value,boxes:n,prizes:t?{[t]:i}:{},prizesRecapStr:t?i:``,jackpot:l.data.jackpot,remaining:he.value-1}},`*`)},400)}function Pe(){I.value=!1,f(`hideInterface`)}function Fe(){C(`back`),I.value=!1}let Ie=k(l.data.theme??null);function Le(e){e!==Ie.value&&(Ie.value=e,E.value?.hide(),P.value?.hide(),te.value=!0,re.value=!1,oe!==void 0&&(clearTimeout(oe),oe=void 0),I.value=!1,ce.value=!1,pe.value=!1,je(),ge=0,_e!==void 0&&(clearTimeout(_e),_e=void 0),Se(e),E.value?.setTheme(e),P.value?.setTheme(e),ve.clear(),ye.length=0,A(ke))}fe(()=>l.data.theme,e=>{e&&Le(e)});function Re(e){e!==Ie.value&&C(`tab`),Le(e)}let ze=e=>{e.key===`Escape`&&(pe.value?(C(`close`),f(`hideInterface`)):te.value&&!ce.value&&(C(I.value?`back`:`popup`),I.value=!I.value))},W=k(null),Be=k(null),Ve=D(()=>!!(P.value?.offering||E.value?.visible)),G=D(()=>I.value||Ve.value||pe.value),He=()=>I.value?W.value:Ve.value?(P.value??E.value)?.$el??null:Be.value,Ue=ne({root:He,enabled:()=>G.value,layer:()=>I.value?`warning`:`offer`,padOnly:!0});fe([I,Ve,pe],async()=>{if(!G.value){Ue.reset();return}if(await A(),!xe.value)return;let e=Array.from(He()?.querySelectorAll(`[data-nav]:not(:disabled)`)??[]),t=e.find(e=>ee(e).default)??e[0];t&&Ue.moveTo(t)});let We=D(()=>I.value?[{label:j(`layouts.words.navigate`),keys:[{pad:`dpad_horizontal`}]},{label:j(`layouts.words.select`),keys:[{pad:`a`}]},{label:j(`layouts.words.cancel`),keys:[{pad:`b`}]}]:Ve.value?[...he.value>0?[{label:j(`layouts.words.navigate`),keys:[{pad:`dpad_vertical`}]}]:[],{label:j(`layouts.words.select`),keys:[{pad:`a`}]}]:pe.value?[...he.value>0?[{label:j(`layouts.words.select`),keys:[{pad:`a`}]}]:[],{label:j(`close`),keys:[{pad:`b`}]}]:!te.value||re.value||ce.value?[]:[...be.value===`front`?[{label:j(`scratch_card.hints.scratch`),keys:[{pad:`stick_r`}]}]:[],{label:j(`layouts.words.flip`),keys:[{pad:`y`}]},{label:j(`layouts.words.leave`),keys:[{pad:`b`}]}]),K=D(()=>(Ie.value?Qr(Ie.value).size.height:0)*ei.remToScene/2/Ze*100),Ge=D(()=>50+K.value),Ke=D(()=>50-K.value);return i(()=>{window.addEventListener(`keydown`,ze),ke()}),de(()=>{window.removeEventListener(`keydown`,ze),_e!==void 0&&clearTimeout(_e),B!==void 0&&clearTimeout(B),oe!==void 0&&clearTimeout(oe),F!==void 0&&clearTimeout(F)}),(e,n)=>(a(),t(S,null,[y(T(`div`,{ref_key:`containerRef`,ref:V,class:R([`absolute inset-0 touch-none transition-[opacity,transform,translate,scale,rotate] duration-300 ease-exit`,re.value?`scale-[0.94] opacity-0`:``])},null,2),[[r,te.value]]),De.value?(a(),O(hu,{key:0,ref_key:`reveal`,ref:P,theme:Ie.value??``,onClaim:U},{below:d(()=>[ie(yu,{remaining:he.value,requesting:z.value,onAgain:Me},null,8,[`remaining`,`requesting`])]),_:1},8,[`theme`])):(a(),O(Ki,{key:1,ref_key:`popup`,ref:E,theme:Ie.value??``,onClaim:U},{below:d(()=>[ie(yu,{remaining:he.value,requesting:z.value,onAgain:Me},null,8,[`remaining`,`requesting`])]),_:1},8,[`theme`])),T(`div`,{ref_key:`lostOffer`,ref:Be,class:`pointer-events-none absolute left-1/2 z-30 w-max -translate-x-1/2 -translate-y-full`,style:se({top:`calc(${Ke.value}% - 1.5rem)`})},[ie(s,{name:`m-rise`},{default:d(()=>[pe.value?(a(),O(yu,{key:0,class:`pointer-events-auto`,remaining:he.value,requesting:z.value,duration:Ou,onAgain:Me,onExpire:n[0]||=e=>f(`hideInterface`)},null,8,[`remaining`,`requesting`])):_(``,!0)]),_:1})],4),T(`div`,{class:`pointer-events-none absolute left-1/2 z-30 w-max -translate-x-1/2`,style:se({top:`calc(${Ge.value}% + 1.5rem)`})},[ie(s,{name:`m-rise`},{default:d(()=>[pe.value?(a(),O(L(h),{key:0,icon:L(me),variant:`neutral`,title:L(j)(`scratch_card.no_reward`)},null,8,[`icon`,`title`])):_(``,!0)]),_:1})],4),L(w)?(a(),t(`div`,bu,[(a(!0),t(S,null,g(L(Zr),e=>(a(),t(`button`,{key:e,type:`button`,class:R([`surface rounded-md border px-3 py-1.5 text-xs font-medium text-white transition-opacity duration-150 hover:opacity-80 squircle`,e===Ie.value?`border-primary shadow-glow-primary`:`border-tint-300`]),onClick:t=>Re(e)},ue(e),11,xu))),128))])):_(``,!0),ie(s,{appear:``,name:`m-fade`},{default:d(()=>[I.value?(a(),t(`div`,{key:0,class:`fixed inset-0 z-40 grid place-items-center bg-overlay-200 p-4`,onClick:u(Fe,[`self`])},[ie(s,{appear:``,name:`m-pop`},{default:d(()=>[T(`div`,{ref_key:`warningPanel`,ref:W,class:`w-full max-w-lg rounded-2xl shadow-elev-4 border border-white/20 bg-black/80`},[T(`div`,Su,[T(`div`,Cu,[ie(L(p),{class:`size-7`})]),T(`h2`,wu,ue(L(j)(`layouts.words.warning`)),1),T(`p`,Tu,ue(L(j)(`scratch_card.warning.description`)),1),T(`div`,Eu,[y(ie(L(m),{label:L(j)(`layouts.words.cancel`),variant:`secondary`,class:`flex-auto`,sound:`back`,onClick:n[1]||=e=>I.value=!1},null,8,[`label`]),[[L(M),{default:!0}]]),y(ie(L(m),{label:L(j)(`scratch_card.warning.discard`),variant:`primary`,class:`flex-auto`,sound:`delete`,onClick:Pe},null,8,[`label`]),[[L(M)]])])])],512)]),_:1})])):_(``,!0)]),_:1}),ie(s,{name:`m-fade`},{default:d(()=>[L(xe)&&We.value.length?(a(),O(L(o),{key:0,hints:We.value,class:`absolute bottom-8 right-12 z-50`},null,8,[`hints`])):_(``,!0)]),_:1})],64))}});export{Mu as default};