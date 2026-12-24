import{$d as e,$f as t,$u as n,Bf as r,Cf as i,Df as a,Ef as o,Eo as s,Fd as c,Gf as l,Hf as u,Jf as d,Kf as f,Ko as p,Lf as m,Nf as h,Qd as g,Vs as _,Wd as v,Wf as y,Xd as b,Xf as x,Xo as S,Yd as C,Zd as w,Zf as T,_f as E,ap as D,bc as O,df as k,ef as A,ep as j,gf as M,ha as N,if as P,ip as F,kf as I,lf as ee,lp as L,mf as R,np as te,of as z,op as B,sf as V,sp as H,ts as U,uf as ne,wf as re,zf as W}from"./index-Dth1_32w.js";import{$ as ie,A as ae,B as G,C as oe,D as se,E as ce,F as le,G as ue,H as de,I as fe,K as pe,L as me,M as K,N as q,Q as he,R as ge,S as _e,T as ve,U as ye,V as be,W as xe,X as Se,Y as J,Z as Ce,a as we,at as Y,ct as Te,d as X,et as Ee,g as De,i as Z,it as Oe,j as ke,k as Ae,l as je,m as Me,n as Ne,nt as Pe,ot as Q,q as Fe,rt as Ie,s as Le,st as Re,t as ze,tt as Be,u as Ve,v as He,x as Ue,y as We,z as Ge}from"./three.module-fajIvb2s.js";function Ke(e,t){return l()?(d(e,t),!0):!1}function qe(){let e=new Set,t=t=>{e.delete(t)};return{on:n=>{e.add(n);let r=()=>t(n);return Ke(r),{off:r}},off:t,trigger:(...t)=>Promise.all(Array.from(e).map(e=>e(...t))),clear:()=>{e.clear()}}}var Je=new WeakMap,Ye=(...e)=>{let t=e[0],n=V()?.proxy??l();if(n==null&&!ne())throw Error(`injectLocal must be called in setup`);return n&&Je.has(n)&&t in Je.get(n)?Je.get(n)[t]:k(...e)};function Xe(e,t){let n=V()?.proxy??l();if(n==null)throw Error(`provideLocal must be called in setup`);Je.has(n)||Je.set(n,Object.create(null));let r=Je.get(n);return r[e]=t,a(e,t)}function Ze(e,t){let n=t?.injectionKey||Symbol(e.name||`InjectionState`),r=t?.defaultValue;return[(...t)=>{let r=e(...t);return Xe(n,r),r},()=>Ye(n,r)]}var Qe=typeof window<`u`&&typeof document<`u`;typeof WorkerGlobalScope<`u`&&globalThis instanceof WorkerGlobalScope;var $e=Object.prototype.toString,et=e=>$e.call(e)===`[object Object]`,tt=()=>{};function nt(e,t){function n(...n){return new Promise((r,i)=>{Promise.resolve(e(()=>t.apply(this,n),{fn:t,thisArg:this,args:n})).then(r).catch(i)})}return`cancel`in e&&Object.assign(n,{cancel:e.cancel,flush:e.flush,isPending:e.isPending}),n}function rt(e,n={}){let r,i,a=tt,o=tt,s=j(!1),c=e=>{clearTimeout(e),a(),a=tt},l;return Object.assign(t=>{let u=F(e),d=F(n.maxWait);return r&&c(r),u<=0||d!==void 0&&d<=0?(i&&=(c(i),void 0),s.value=!1,Promise.resolve(t())):(s.value=!0,new Promise((e,f)=>{a=n.rejectOnCancel?f:e,o=e,l=t,d&&!i&&(i=setTimeout(()=>{r&&c(r),i=void 0,s.value=!1,e(l())},d)),r=setTimeout(()=>{i&&c(i),i=void 0,s.value=!1,e(t())},u)}))},{cancel:()=>{r&&=(c(r),void 0),i&&=(c(i),void 0),s.value=!1,o=tt},flush:()=>{if(s.value){r&&=(clearTimeout(r),void 0),i&&=(clearTimeout(i),void 0),s.value=!1;let e=o;a=tt,o=tt,e(l())}},isPending:t(s)})}function it(e,t=!1,n=`Timeout`){return new Promise((r,i)=>{t?setTimeout(i,e,n):setTimeout(r,e)})}function at(e){return e.endsWith(`rem`)?Number.parseFloat(e)*16:Number.parseFloat(e)}function ot(e){return Array.isArray(e)?e:[e]}function st(e){return e||V()}function ct(e,t=200,n={}){return nt(rt(t,n),e)}function lt(e,n=200,r={}){let i=T(F(e)),a=ct(()=>{i.value=e.value},n,r);return W(e,()=>a()),t(i)}function ut(e,t=!0,n){st(n)?i(e,n):t?e():E(e)}function dt(e,n,r={}){let{immediate:i=!0,immediateCallback:a=!1}=r,o=j(!1),s;function c(){s&&=(clearTimeout(s),void 0)}function l(){o.value=!1,c()}function u(...t){a&&e(),c(),o.value=!0,s=setTimeout(()=>{o.value=!1,s=void 0,e(...t)},F(n))}return i&&(o.value=!0,Qe&&u()),Ke(l),{isPending:t(o),start:u,stop:l}}function ft(e=1e3,t={}){let{controls:n=!1,callback:r}=t,i=dt(r??tt,e,t),a=C(()=>!i.isPending.value);return n?{ready:a,...i}:a}function pt(e,t,n){return W(e,t,{...n,immediate:!0})}var mt=Qe?window:void 0;Qe&&window.document,Qe&&window.navigator,Qe&&window.location;function ht(e){let t=F(e);return t?.$el??t}function gt(...e){let t=(e,t,n,r)=>(e.addEventListener(t,n,r),()=>e.removeEventListener(t,n,r)),n=C(()=>{let t=ot(F(e[0])).filter(e=>e!=null);return t.every(e=>typeof e!=`string`)?t:void 0});return pt(()=>[n.value?.map(e=>ht(e))??[mt].filter(e=>e!=null),ot(F(n.value?e[1]:e[0])),ot(B(n.value?e[2]:e[1])),F(n.value?e[3]:e[2])],([e,n,r,i],a,o)=>{if(!e?.length||!n?.length||!r?.length)return;let s=et(i)?{...i}:i,c=e.flatMap(e=>n.flatMap(n=>r.map(r=>t(e,n,r,s))));o(()=>{c.forEach(e=>e())})},{flush:`post`})}function _t(){let e=j(!1),t=V();return t&&i(()=>{e.value=!0},t),e}function vt(e){let t=_t();return C(()=>(t.value,!!e()))}function yt(e,n={}){let{immediate:r=!0,fpsLimit:i=null,window:a=mt,once:o=!1}=n,s=j(!1),c=C(()=>{let e=F(i);return e?1e3/e:null}),l=0,u=null;function d(t){if(!s.value||!a)return;l||=t;let n=t-l;c.value&&n<c.value?u=a.requestAnimationFrame(d):(l=t,e({delta:n,timestamp:t}),o?(s.value=!1,u=null):u=a.requestAnimationFrame(d))}function f(){!s.value&&a&&(s.value=!0,l=0,u=a.requestAnimationFrame(d))}function p(){s.value=!1,u!=null&&a&&(a.cancelAnimationFrame(u),u=null)}return r&&f(),Ke(p),{isActive:t(s),pause:p,resume:f}}var bt=Symbol(`vueuse-ssr-width`);function xt(){let e=ne()?Ye(bt,null):null;return typeof e==`number`?e:void 0}function St(e,t={}){let{window:n=mt,ssrWidth:i=xt()}=t,a=vt(()=>n&&`matchMedia`in n&&typeof n.matchMedia==`function`),o=j(typeof i==`number`),s=j(),c=j(!1);return r(()=>{if(o.value){o.value=!a.value;let t=F(e).split(`,`);c.value=t.some(e=>{let t=e.includes(`not all`),n=e.match(/\(\s*min-width:\s*(-?\d+(?:\.\d*)?[a-z]+\s*)\)/),r=e.match(/\(\s*max-width:\s*(-?\d+(?:\.\d*)?[a-z]+\s*)\)/),a=!!(n||r);return n&&a&&(a=i>=at(n[1])),r&&a&&(a=i<=at(r[1])),t?!a:a})}else a.value&&(s.value=n.matchMedia(F(e)),c.value=s.value.matches)}),gt(s,`change`,e=>{c.value=e.matches},{passive:!0}),C(()=>c.value)}function Ct(e={}){let{window:n=mt}=e,r=j(1),i=St(()=>`(resolution: ${r.value}dppx)`,e),a=tt;return n&&(a=pt(i,()=>r.value=n.devicePixelRatio)),{pixelRatio:t(r),stop:a}}function wt(e,t,n={}){let{window:r=mt,...i}=n,a,o=vt(()=>r&&`ResizeObserver`in r),s=()=>{a&&=(a.disconnect(),void 0)},c=C(()=>{let t=F(e);return Array.isArray(t)?t.map(e=>ht(e)):[ht(t)]}),l=W(c,e=>{if(s(),o.value&&r){a=new ResizeObserver(t);for(let t of e)t instanceof Element&&a.observe(t,i)}},{immediate:!0,flush:`post`}),u=()=>{s(),l()};return Ke(u),{isSupported:o,stop:u}}function Tt(e,t={width:0,height:0},n={}){let{window:r=mt,box:i=`content-box`}=n,a=C(()=>{var t;return(t=ht(e))==null||(t=t.namespaceURI)==null?void 0:t.includes(`svg`)}),o=j(t.width),s=j(t.height),{stop:c}=wt(e,([t])=>{let n=i===`border-box`?t.borderBoxSize:i===`content-box`?t.contentBoxSize:t.devicePixelContentBoxSize;if(r&&a.value){let t=ht(e);if(t){let e=t.getBoundingClientRect();o.value=e.width,s.value=e.height}}else if(n){let e=ot(n);o.value=e.reduce((e,{inlineSize:t})=>e+t,0),s.value=e.reduce((e,{blockSize:t})=>e+t,0)}else o.value=t.contentRect.width,s.value=t.contentRect.height},n);ut(()=>{let n=ht(e);if(n&&`offsetWidth`in n){if(i===`content-box`&&r){let e=r.getComputedStyle(n),t=Number.parseFloat(e.paddingLeft)+Number.parseFloat(e.paddingRight),i=Number.parseFloat(e.paddingTop)+Number.parseFloat(e.paddingBottom),a=Number.parseFloat(e.borderLeftWidth)+Number.parseFloat(e.borderRightWidth),c=Number.parseFloat(e.borderTopWidth)+Number.parseFloat(e.borderBottomWidth);o.value=n.offsetWidth-t-a,s.value=n.offsetHeight-i-c}else o.value=n.offsetWidth,s.value=n.offsetHeight}else n&&(o.value=t.width,s.value=t.height)});let l=W(()=>ht(e),e=>{o.value=e?t.width:0,s.value=e?t.height:0});function u(){c(),l()}return{width:o,height:s,stop:u}}function Et(e={}){let{window:t=mt,initialWidth:n=1/0,initialHeight:r=1/0,listenOrientation:i=!0,includeScrollbar:a=!0,type:o=`inner`}=e,s=j(n),c=j(r),l=()=>{if(t){if(o===`outer`)s.value=t.outerWidth,c.value=t.outerHeight;else if(o===`visual`&&t.visualViewport){let{width:e,height:n,scale:r}=t.visualViewport;s.value=Math.round(e*r),c.value=Math.round(n*r)}else a?(s.value=t.innerWidth,c.value=t.innerHeight):(s.value=t.document.documentElement.clientWidth,c.value=t.document.documentElement.clientHeight)}};l(),ut(l);let u={passive:!0};if(gt(`resize`,l,u),t&&o===`visual`&&t.visualViewport&&gt(t.visualViewport,`resize`,l,u),i){let e=St(`(orientation: portrait)`);W(e,()=>l())}return{width:s,height:c}}function Dt(e){let t=(e?.replace(/([A-Z])+/g,Ot))?.split(/(?=[A-Z])|[\.\-\s_]/).map(e=>e.toLowerCase())??[];return t.length===0?``:t.length===1?t[0]:t.reduce((e,t)=>`${e}${t.charAt(0).toUpperCase()}${t.slice(1)}`)}function Ot(e){if(!e||e.length===0)return``;let t=e.toLowerCase();return t.substring(0,1).toUpperCase()+t.substring(1,t.length)}new Map(Object.entries({Æ:`Ae`,Ð:`D`,Ø:`O`,Þ:`Th`,ß:`ss`,æ:`ae`,ð:`d`,ø:`o`,þ:`th`,Đ:`D`,đ:`d`,Ħ:`H`,ħ:`h`,ı:`i`,Ĳ:`IJ`,ĳ:`ij`,ĸ:`k`,Ŀ:`L`,ŀ:`l`,Ł:`L`,ł:`l`,ŉ:`'n`,Ŋ:`N`,ŋ:`n`,Œ:`Oe`,œ:`oe`,Ŧ:`T`,ŧ:`t`,ſ:`s`}));function kt(e,t){if(Object.is(e,t))return!0;if(e instanceof Date&&t instanceof Date)return e.getTime()===t.getTime();if(e instanceof RegExp&&t instanceof RegExp)return e.toString()===t.toString();if(typeof e!=`object`||!e||typeof t!=`object`||!t)return!1;let n=Reflect.ownKeys(e),r=Reflect.ownKeys(t);if(n.length!==r.length)return!1;for(let r=0;r<n.length;r++)if(!Reflect.has(t,n[r])||!kt(e[n[r]],t[n[r]]))return!1;return!0}function At(e){return typeof e==`function`}function jt(e){return typeof e==`number`&&!Number.isNaN(e)}function Mt(e){return Pt(e,`[object Object]`)}function Nt(e){return typeof e==`string`}function Pt(e,t){return Object.prototype.toString.call(e)===t}function Ft(e){return e===void 0}var It=class{nativeEvent;NONE=0;CAPTURING_PHASE=1;AT_TARGET=2;BUBBLING_PHASE=3;relatedTarget=null;get altKey(){return this.getFromNative(`altKey`,!1)}get button(){return this.getFromNative(`button`,0)}get buttons(){return this.getFromNative(`buttons`,0)}get clientX(){return this.getFromNative(`clientX`,0)}get clientY(){return this.getFromNative(`clientY`,0)}get ctrlKey(){return this.getFromNative(`ctrlKey`,!1)}get layerX(){return this.getFromNative(`layerX`,0)}get layerY(){return this.getFromNative(`layerY`,0)}get metaKey(){return this.getFromNative(`metaKey`,!1)}get movementX(){return this.getFromNative(`movementX`,0)}get movementY(){return this.getFromNative(`movementY`,0)}get offsetX(){return this.getFromNative(`offsetX`,0)}get offsetY(){return this.getFromNative(`offsetY`,0)}get pageX(){return this.getFromNative(`pageX`,0)}get pageY(){return this.getFromNative(`pageY`,0)}get screenX(){return this.getFromNative(`screenX`,0)}get screenY(){return this.getFromNative(`screenY`,0)}get shiftKey(){return this.getFromNative(`shiftKey`,!1)}get x(){return this.getFromNative(`x`,0)}get y(){return this.getFromNative(`y`,0)}get detail(){return this.getFromNative(`detail`,0)}get view(){return this.getFromNative(`view`,null)}get which(){return this.getFromNative(`which`,0)}get cancelBubble(){return this.getFromNative(`cancelBubble`,!1)}get composed(){return this.getFromNative(`composed`,!1)}get eventPhase(){return this.getFromNative(`eventPhase`,0)}get isTrusted(){return this.getFromNative(`isTrusted`,!1)}get returnValue(){return this.getFromNative(`returnValue`,!1)}get timeStamp(){return this.getFromNative(`timeStamp`,0)}get cancelable(){return this.getFromNative(`cancelable`,!1)}get defaultPrevented(){return this.getFromNative(`defaultPrevented`,!1)}constructor(e){this.nativeEvent=e}getFromNative(e,t){return e in this.nativeEvent?this.nativeEvent[e]:t}},Lt=new Q,Rt=class e extends It{type;bubbles;internalPointer;intersection;camera;currentObject;object;propagationState;get pointerId(){return this.internalPointer.id}get pointerType(){return this.internalPointer.type}get pointerState(){return this.internalPointer.state}get distance(){return this.intersection.distance}get distanceToRay(){return this.intersection.distanceToRay}get point(){return this.intersection.point}get index(){return this.intersection.index}get face(){return this.intersection.face}get faceIndex(){return this.intersection.faceIndex}get uv(){return this.intersection.uv}get uv1(){return this.intersection.uv1}get normal(){return this.intersection.normal}get instanceId(){return this.intersection.instanceId}get pointOnLine(){return this.intersection.pointOnLine}get batchId(){return this.intersection.batchId}get pointerPosition(){return this.intersection.pointerPosition}get pointerQuaternion(){return this.intersection.pointerQuaternion}get pointOnFace(){return this.intersection.pointOnFace}get localPoint(){return this.intersection.localPoint}get details(){return this.intersection.details}get target(){return this.object}get currentTarget(){return this.currentObject}get eventObject(){return this.currentObject}get srcElement(){return this.currentObject}_pointer;get pointer(){return this._pointer??=(Lt.copy(this.intersection.point).project(this.camera),new Y(Lt.x,Lt.y)),this._pointer}_ray;get ray(){if(this._ray!=null)return this._ray;switch(this.intersection.details.type){case`screen-ray`:case`ray`:case`sphere`:return this._ray=new ue(this.intersection.pointerPosition,new Q(0,0,-1).applyQuaternion(this.intersection.pointerQuaternion));case`lines`:return this._ray=new ue(this.intersection.details.line.start,this.intersection.details.line.end.clone().sub(this.intersection.details.line.start).normalize())}}_intersections=[];get intersections(){return this._intersections??=[{...this.intersection,eventObject:this.currentObject}],this._intersections}_unprojectedPoint;get unprojectedPoint(){if(this._unprojectedPoint==null){let e=this.pointer;this._unprojectedPoint=new Q(e.x,e.y,0).unproject(this.camera)}return this._unprojectedPoint}get stopped(){return this.propagationState.stoppedImmediate||this.propagationState.stopped}get stoppedImmediate(){return this.propagationState.stoppedImmediate}get delta(){throw Error(`not supported`)}constructor(e,t,n,r,i,a,o=i.object,s=o,c={stopped:!t,stoppedImmediate:!1}){super(n),this.type=e,this.bubbles=t,this.internalPointer=r,this.intersection=i,this.camera=a,this.currentObject=o,this.object=s,this.propagationState=c}stopPropagation(){this.propagationState.stopped=!0}stopImmediatePropagation(){this.propagationState.stoppedImmediate=!0}retarget(t){return new e(this.type,this.bubbles,this.nativeEvent,this.internalPointer,this.intersection,this.camera,t,this.target,this.propagationState)}},zt=class e extends Rt{get deltaX(){return this.nativeEvent.deltaX}get deltaY(){return this.nativeEvent.deltaY}get deltaZ(){return this.nativeEvent.deltaZ}constructor(e,t,n,r,i,a){super(`wheel`,!0,e,t,n,r,i,a)}retarget(t){return new e(this.nativeEvent,this.internalPointer,this.intersection,this.camera,t,this.target)}};function $(e){Bt(e,e.currentObject)}function Bt(e,t){if(t==null)return;let n=Ut(t,e.type);if(n!=null&&n.length>0){let r=e.retarget(t),i=n.length;for(let e=0;e<i&&!r.stoppedImmediate;e++)n[e](r)}e.stopped||Bt(e,t.parent)}var Vt={click:`onClick`,contextmenu:`onContextMenu`,dblclick:`onDoubleClick`,pointercancel:`onPointerCancel`,pointerdown:`onPointerDown`,pointerenter:`onPointerEnter`,pointerleave:`onPointerLeave`,pointermove:`onPointerMove`,pointerout:`onPointerOut`,pointerover:`onPointerOver`,pointerup:`onPointerUp`,wheel:`onWheel`},Ht=Object.keys(Vt);function Ut(e,t){if(e._listeners!=null&&t in e._listeners)return e._listeners[t];let n;if(e.isVoidObject&&t===`click`&&e.parent?.__r3f!=null&&(n=e.parent.__r3f.root.getState().onPointerMissed),e.__r3f!=null&&(n=e.__r3f.handlers[Vt[t]]),n!=null)return[n]}var Wt=new Be(1e10),Gt=new Map;function Kt(e){let t=Gt.get(e);return t??(t=new K(Wt),t.isVoidObject=!0,t.parent=e,t.pointerEventsOrder=-1/0,Gt.set(e,t)),t}function qt(e,t,n){let r=t.normal??t.face?.normal;return r!=null&&(e.setFromNormalAndCoplanarPoint(r,t.localPoint),e.applyMatrix4(n),!0)}function Jt(e,t,n){if(t===`none`||t===`listener`&&!e)return!1;if(n===`all`)return!0;if(typeof n==`function`)return({id:e,type:t,state:r})=>n(e,t,r);let r,i;return`deny`in n?(i=!0,r=n.deny):(i=!1,r=n.allow),Array.isArray(r)?e=>Yt(r.includes(e.type),i):e=>Yt(r===e.type,i)}function Yt(e,t){return t?!e:e}function Xt(e,t,n,r=!1,i,a,o){let s=r||Zt(e,t),c=t.pointerEvents??i,l=c??t.defaultPointerEvents??`listener`,u=t.pointerEventsType??a??`all`,d=t.pointerEventsOrder??o??0,f=Jt(s,l,u),p=n.length;if(p===1)(f===!0||typeof f==`function`&&f(n[0]))&&Qt(n[0],t,l,u,d);else if(f===!0)for(let e=0;e<p;e++)Qt(n[e],t,l,u,d);else if(typeof f==`function`)for(let e=0;e<p;e++){let r=n[e];f(r)&&Qt(r,t,l,u,d)}if(t.children.length===0||t.intersectChildren===!1)return;let m=t.interactableDescendants??t.children,h=m.length;for(let t=0;t<h;t++)Xt(e,m[t],n,s,c,u,d)}function Zt(e,t){if(t.ancestorsHaveListeners||e===`pointer`&&t.ancestorsHavePointerListeners||e===`wheel`&&t.ancestorsHaveWheelListeners||t.__r3f!=null&&t.__r3f?.eventCount>0&&(e===`wheel`&&t.__r3f.handlers.onWheel!=null||e===`pointer`&&Object.keys(t.__r3f.handlers).some(e=>e!=`onWheel`)))return!0;if(t._listeners==null)return!1;if(e===`wheel`){let e=t._listeners.wheel;return e!=null&&e.length>0}let n=Object.entries(t._listeners),r=n.length;for(let e=0;e<r;e++){let t=n[e];if(t[0]!==`wheel`&&Ht.includes(t[0])&&t[1]!=null&&t[1].length>0)return!0}return!1}function Qt({intersector:e,options:t},n,r,i,a){t.filter?.(n,r,i,a)!==!1&&e.executeIntersection(n,a)}function $t(e,t,{customSort:n=en}={},r){let i,a,o,s=e.length;for(let c=0;c<s;c++){let s=e[c];if(r?.(s)===!1)continue;let l=t?.[c];(i==null||n(s,l,i,a)<0)&&(o=c,i=s,a=l)}return o}function en(e,t=0,n,r=0){return t==r?e.distance-n.distance:r-t}var tn=1e7;function nn(e,t,n,r,i,a=0){let o=t.direction.clone().multiplyScalar(tn),s=tn;return{distance:s+a,object:Kt(e),point:o,normal:t.origin.clone().sub(o).normalize(),details:n(o,s),pointerPosition:r,pointerQuaternion:i,pointOnFace:o,localPoint:o}}function rn(e,t,n){for(;n>0;)e.push(t),--n}var an=Symbol(`buttonsDownTime`),on=Symbol(`buttonsClickTime`);globalThis.pointerEventspointerMap??=new Map,fe.prototype.setPointerCapture=function(e){sn(e)?.setCapture(this)},fe.prototype.releasePointerCapture=function(e){let t=sn(e);t!=null&&t.hasCaptured(this)&&t.setCapture(void 0)},fe.prototype.hasPointerCapture=function(e){return sn(e)?.hasCaptured(this)??!1};function sn(e){return globalThis.pointerEventspointerMap?.get(e)}var cn=class{id;type;state;intersector;getCamera;onMoveCommited;parentSetPointerCapture;parentReleasePointerCapture;options;prevIntersection;intersection;prevEnabled=!0;enabled=!0;wheelIntersection;pointerEntered=[];pointerEnteredHelper=[];pointerCapture;buttonsDownTime=new Map;buttonsDown=new Set;wasMoved=!1;onFirstMove=[];constructor(e,t,n,r,i,a,o,s,c={}){this.id=e,this.type=t,this.state=n,this.intersector=r,this.getCamera=i,this.onMoveCommited=a,this.parentSetPointerCapture=o,this.parentReleasePointerCapture=s,this.options=c,globalThis.pointerEventspointerMap?.set(e,this)}getPointerCapture(){return this.pointerCapture}hasCaptured(e){return this.pointerCapture?.object===e}setCapture(e){this.pointerCapture?.object!==e&&(this.clearPointerCapture(),e!=null&&this.intersection!=null&&(this.pointerCapture={object:e,intersection:this.intersection},this.parentSetPointerCapture?.()))}getButtonsDown(){return this.buttonsDown}getIntersection(){return this.intersection}getEnabled(){return this.enabled}setEnabled(e,t,n=!0){this.enabled!==e&&(!e&&this.pointerCapture!=null&&this.clearPointerCapture(),this.enabled=e,n&&this.commit(t,!1))}computeIntersection(e,t,n){return this.pointerCapture==null?(this.intersector.startIntersection(n),Xt(e,t,[this]),this.intersector.finalizeIntersection(t)):this.intersector.intersectPointerCapture(this.pointerCapture,n)}setIntersection(e){this.intersection=e}commit(e,t){let n=this.getCamera(),r=this.prevEnabled?this.prevIntersection:void 0,i=this.enabled?this.intersection:void 0;r!=null&&r.object!=i?.object&&$(new Rt(`pointerout`,!0,e,this,r,n));let a=this.pointerEntered;this.pointerEntered=[],this.pointerEnteredHelper.length=0,ln(i?.object,this.pointerEntered,a,this.pointerEnteredHelper);let o=a.length;for(let t=0;t<o;t++){let i=a[t];$(new Rt(`pointerleave`,!1,e,this,r,n,i))}i!=null&&r?.object!=i.object&&$(new Rt(`pointerover`,!0,e,this,i,n));for(let t=this.pointerEnteredHelper.length-1;t>=0;t--){let r=this.pointerEnteredHelper[t];$(new Rt(`pointerenter`,!1,e,this,i,n,r))}if(t&&i!=null&&$(new Rt(`pointermove`,!0,e,this,i,n)),this.prevIntersection=this.intersection,this.prevEnabled=this.enabled,!this.wasMoved&&this.intersector.isReady()){this.wasMoved=!0;let e=this.onFirstMove.length;for(let t=0;t<e;t++)this.onFirstMove[t](n);this.onFirstMove.length=0}this.onMoveCommited?.(this)}move(e,t){this.intersection=this.computeIntersection(`pointer`,e,t),this.commit(t,!0)}over(e,t){this.wasMoved||(this.intersection=this.computeIntersection(`pointer`,e,t),this.commit(t,!1))}emitMove(e){this.intersection!=null&&$(new Rt(`pointermove`,!0,e,this,this.intersection,this.getCamera()))}down(e){if(this.buttonsDown.add(e.button),!this.enabled)return;if(!this.wasMoved){this.onFirstMove.push(this.down.bind(this,e));return}if(this.intersection==null)return;$(new Rt(`pointerdown`,!0,e,this,this.intersection,this.getCamera()));let{object:t}=this.intersection;t[an]??=new Map,t[an].set(e.button,e.timeStamp),this.buttonsDownTime.set(e.button,e.timeStamp)}up(e){if(this.buttonsDown.delete(e.button),!this.enabled)return;if(!this.wasMoved){this.onFirstMove.push(this.up.bind(this,e));return}if(this.intersection==null)return;let{clickThesholdMs:t,contextMenuButton:n=2,dblClickThresholdMs:r=500,clickThresholdMs:i=t??300}=this.options;this.clearPointerCapture();let a=un(this.buttonsDownTime,this.intersection.object[an],e.button,e.timeStamp,i),o=this.getCamera();if(a&&e.button===n&&$(new Rt(`contextmenu`,!0,e,this,this.intersection,o)),$(new Rt(`pointerup`,!0,e,this,this.intersection,o)),!a||e.button===n)return;$(new Rt(`click`,!0,e,this,this.intersection,o));let{object:s}=this.intersection,c=s[on]??=new Map,l=c.get(e.button);l==null||e.timeStamp-l>r?c.set(e.button,e.timeStamp):($(new Rt(`dblclick`,!0,e,this,this.intersection,o)),c.delete(e.button))}cancel(e){this.buttonsDown.clear(),this.buttonsDownTime.clear(),this.clearPointerCapture(),this.onFirstMove.length=0,this.enabled&&this.wasMoved&&this.intersection!=null&&$(new Rt(`pointercancel`,!0,e,this,this.intersection,this.getCamera()))}wheel(e,t,n=!1){if(!this.enabled)return;if(!this.wasMoved&&n){this.onFirstMove.push(this.wheel.bind(this,e,t,n));return}n||(this.wheelIntersection=this.computeIntersection(`wheel`,e,t));let r=n?this.intersection:this.wheelIntersection;r!=null&&$(new zt(t,this,r,this.getCamera()))}emitWheel(e,t=!1){if(!this.enabled)return;if(!this.wasMoved&&t){this.onFirstMove.push(this.emitWheel.bind(this,e,t));return}let n=t?this.intersection:this.wheelIntersection;n!=null&&$(new zt(e,this,n,this.getCamera()))}exit(e){(this.buttonsDown.size>0||this.pointerCapture!=null)&&this.cancel(e),this.wasMoved&&(this.intersection=void 0,this.commit(e,!1)),this.onFirstMove.length=0,this.wasMoved=!1}clearPointerCapture(){this.pointerCapture!=null&&(this.parentReleasePointerCapture?.(),this.pointerCapture=void 0)}};function ln(e,t,n,r){if(e==null)return;let i=n.indexOf(e);i==-1?r.push(e):n.splice(i,1),t.push(e),ln(e.parent,t,n,r)}function un(e,t,n,r,i){if(t==null)return!1;let a=t.get(n);return!(a==null||r-a>i||a!=e.get(n))}var dn=new Oe,fn=new Oe,pn=new Y,mn=new Y,hn=new Y,gn=new Q,_n=new ke,vn=new Q;function yn(e,t,n){vn.copy(t).applyMatrix4(_n.copy(n.matrixWorld).invert());let r=n.geometry.attributes.uv;if(r==null||!(r instanceof Z))return!1;let i;return bn(n,(e,t,a)=>{n.getVertexPosition(e,dn.a),n.getVertexPosition(t,dn.b),n.getVertexPosition(a,dn.c);let o=dn.closestPointToPoint(vn,gn).distanceTo(vn);i!=null&&o>=i||(i=o,fn.copy(dn),pn.fromBufferAttribute(r,e),mn.fromBufferAttribute(r,t),hn.fromBufferAttribute(r,a))}),i!=null&&(fn.closestPointToPoint(vn,gn),fn.getInterpolation(gn,pn,mn,hn,e),!0)}function bn(e,t){let n=e.geometry.drawRange;if(e.geometry.index!=null){let r=e.geometry.index,i=Math.max(0,n.start),a=Math.min(r.count,n.start+n.count);for(let e=i;e<a;e+=3)t(r.getX(e),r.getX(e+1),r.getX(e+2));return}let r=e.geometry.attributes.position;if(r==null)return;let i=Math.max(0,n.start),a=Math.min(r.count,n.start+n.count);for(let e=i;e<a;e+=3)t(e,e+1,e+2)}new ke,new ce,new Q,new Ge,new ue,new Y,new Q(0,0,0),new Q(0,0,1);var xn=new ke,Sn=new Q;new Q(0,0,-1),new Ge;var Cn=new Y,wn=new Q,Tn=class{prepareTransformation;options;raycaster=new pe;cameraQuaternion=new ye;fromPosition=new Q;fromQuaternion=new ye;coords=new Y;viewPlane=new Ge;intersects=[];pointerEventsOrders=[];constructor(e,t){this.prepareTransformation=e,this.options=t}isReady(){return!0}intersectPointerCapture({intersection:e,object:t},n){let r=e.details;if(r.type!=`screen-ray`)throw Error(`unable to process a pointer capture of type "${e.details.type}" with a camera ray intersector`);if(!this.startIntersection(n))return e;this.viewPlane.constant-=r.distanceViewPlane;let i=this.raycaster.ray.intersectPlane(this.viewPlane,new Q);if(i==null)return e;e.object.updateWorldMatrix(!0,!1),qt(this.viewPlane,e,e.object.matrixWorld);let a=e.uv;return e.object instanceof K&&yn(Cn,i,e.object)&&(a=Cn.clone()),{...e,details:{...r,direction:this.raycaster.ray.direction.clone(),screenPoint:this.coords.clone()},uv:a,object:t,point:i,pointOnFace:i,pointerPosition:this.raycaster.ray.origin.clone(),pointerQuaternion:this.cameraQuaternion.clone()}}startIntersection(e){let t=this.prepareTransformation(e,this.coords);return t!=null&&(t.updateWorldMatrix(!0,!1),t.matrixWorld.decompose(this.fromPosition,this.fromQuaternion,Sn),this.raycaster.setFromCamera(this.coords,t),this.viewPlane.setFromNormalAndCoplanarPoint(t.getWorldDirection(wn),this.raycaster.ray.origin),!0)}executeIntersection(e,t){let n=this.intersects.length;e.raycast(this.raycaster,this.intersects),rn(this.pointerEventsOrders,t,this.intersects.length-n)}finalizeIntersection(e){let t=this.fromPosition.clone(),n=this.cameraQuaternion.clone(),r=this.raycaster.ray.direction.clone(),i=$t(this.intersects,this.pointerEventsOrders,this.options),a=i==null?void 0:this.intersects[i];return this.intersects.length=0,this.pointerEventsOrders.length=0,a==null?nn(e,this.raycaster.ray,(e,t)=>({type:`screen-ray`,distanceViewPlane:t,screenPoint:this.coords.clone(),direction:r}),t,n):(a.object.updateWorldMatrix(!0,!1),xn.copy(a.object.matrixWorld).invert(),Object.assign(a,{details:{type:`screen-ray`,distanceViewPlane:this.viewPlane.distanceToPoint(a.point),screenPoint:this.coords.clone(),direction:r},pointOnFace:a.point,pointerPosition:t,pointerQuaternion:n,localPoint:a.point.clone().applyMatrix4(xn)}))}};new Q,new Y,new ke,new Q,new ye,new Ge,new Ee,new Q,new Q,new Q,new Q(1e-4,1e-4,1e-4),new ke;var En=23412;function Dn(){return En++}function On(e,t,n){if(!(t instanceof globalThis.MouseEvent))return n.set(0,0);let{width:r,height:i,top:a,left:o}=e.getBoundingClientRect(),s=t.clientX-o,c=t.clientY-a;return n.set(s/r*2-1,-(c/i)*2+1)}function kn(e,t,n,r){return An(e,typeof t==`function`?t:()=>t,n,On.bind(null,e),e.setPointerCapture.bind(e),t=>{e.hasPointerCapture(t)&&e.releasePointerCapture(t)},{pointerTypePrefix:`screen-`,...r})}function An(e,t,n,r,i,a,o={}){let s=o?.forwardPointerCapture??!0,c=new Map,l=o.pointerTypePrefix??`forward-`,u=(e,u)=>{let d=c.get(e.pointerId);return d??(d=new cn(Dn(),`${l}${e.pointerType}`,e.pointerState,new Tn((e,n)=>(r(e,n),t()),o),t,void 0,s?i.bind(null,e.pointerId):void 0,s?a.bind(null,e.pointerId):void 0,o),u!=`move`&&u!=`wheel`&&(d.setIntersection(d.computeIntersection(`pointer`,n,e)),d.commit(e,!1)),c.set(e.pointerId,d)),d},d=new Map,f=new Map,p=[],m=[],h=(e,t,r)=>{switch(e){case`move`:case`over`:r.move(n,t);return;case`wheel`:r.wheel(n,t);return;case`cancel`:r.cancel(t);return;case`down`:if(!jn(t))return;r.down(t);return;case`up`:if(!jn(t))return;r.up(t);return;case`exit`:f.delete(r),d.delete(r),r.exit(t);return}},g=(e,t)=>{let n=u(t,e);e===`move`&&f.set(n,t),e===`wheel`&&d.set(n,t),o.batchEvents??!0?m.push({type:e,event:t}):h(e,t,n)},_=g.bind(null,`move`),v=g.bind(null,`over`),y=g.bind(null,`cancel`),b=g.bind(null,`down`),x=g.bind(null,`up`),S=g.bind(null,`wheel`),C=g.bind(null,`exit`);return e.addEventListener(`pointermove`,_),e.addEventListener(`pointerover`,v),e.addEventListener(`pointercancel`,y),e.addEventListener(`pointerdown`,b),e.addEventListener(`pointerup`,x),e.addEventListener(`wheel`,S),e.addEventListener(`pointerleave`,C),{destroy(){e.removeEventListener(`pointermove`,_),e.removeEventListener(`pointerover`,v),e.removeEventListener(`pointercancel`,y),e.removeEventListener(`pointerdown`,b),e.removeEventListener(`pointerup`,x),e.removeEventListener(`wheel`,S),e.removeEventListener(`pointerleave`,C),f.clear(),d.clear()},update(){let e=m.length;for(let t=0;t<e;t++){let{type:e,event:n}=m[t],r=u(n,e);e===`move`&&(p.push(r),f.get(r)!=n)?r.emitMove(n):e===`wheel`&&d.get(r)!=n?r.emitWheel(n):h(e,n,r)}if(m.length=0,o.intersectEveryFrame??!1)for(let[e,t]of f.entries())p.includes(e)||e.move(n,t);p.length=0}}}function jn(e){return e.button!=null}function Mn(e){let t=Object.create(null);for(let n of e.split(`,`))t[n]=1;return e=>e in t}var Nn=Mn(`html,body,base,head,link,meta,style,title,address,article,aside,footer,header,hgroup,h1,h2,h3,h4,h5,h6,nav,section,div,dd,dl,dt,figcaption,figure,picture,hr,img,li,main,ol,p,pre,ul,a,b,abbr,bdi,bdo,br,cite,code,data,dfn,em,i,kbd,mark,q,rp,rt,ruby,s,samp,small,span,strong,sub,sup,time,u,var,wbr,area,audio,map,track,video,embed,object,param,source,canvas,script,noscript,del,ins,caption,col,colgroup,table,thead,tbody,td,th,tr,button,datalist,fieldset,form,input,label,legend,meter,optgroup,option,output,progress,select,textarea,details,dialog,menu,summary,template,blockquote,iframe,tfoot`),Pn=e=>t=>Mt(t)&&e in t&&!!t[e],Fn=Pn(`isObject3D`),In=Pn(`isCamera`),Ln=Pn(`isOrthographicCamera`),Rn=Pn(`isPerspectiveCamera`),zn=Pn(`isColor`),Bn=e=>Nt(e)||jt(e)||zn(e),Vn=e=>e instanceof ve,Hn=Pn(`isBufferGeometry`),Un=Pn(`isMaterial`),Wn=Pn(`isNodeMaterial`),Gn=Pn(`isNode`),Kn=Pn(`isFog`),qn=Pn(`isScene`),Jn=e=>typeof e==`object`&&!!e&&`set`in e&&typeof e.set==`function`,Yn=e=>Jn(e)&&`copy`in e&&typeof e.copy==`function`,Xn=e=>!!e?.constructor,Zn=e=>In(e)||Ln(e)||Rn(e),Qn=e=>Fn(e)||Hn(e)||Un(e)||Kn(e),$n=Pn(`isPrimitive`),er=e=>Qn(e)&&`__tres`in e,tr=Pn(`isRenderer`),nr=Pn(`isWebGLRenderer`),rr=(e,t,n)=>{if(!At(e.setPixelRatio))return;let r=0;if(n&&Array.isArray(n)&&n.length>=2){let[e,i]=n;r=ae.clamp(t,e,i)}else r=jt(n)?n:t;r!==e.getPixelRatio?.()&&e.setPixelRatio(r)},ir=`[TresJS ▲ ■ ●] `;function ar(...e){typeof e[0]==`string`?e[0]=ir+e[0]:e.unshift(ir),console.error(...e)}function or(...e){typeof e[0]==`string`?e[0]=ir+e[0]:e.unshift(ir),console.warn(...e)}var sr=Number.parseInt(`187`),cr=179;function lr(){if(sr>=cr){let e=new Ie;return{getDelta:()=>e.getDelta(),getElapsed:()=>e.getElapsed(),update:()=>e.update(),start:()=>{typeof document<`u`&&e.connect(document)},stop:()=>e.disconnect()}}{let e=new Ve;return{getDelta:()=>e.getDelta(),getElapsed:()=>e.elapsedTime,update:()=>{},start:()=>e.start(),stop:()=>e.stop()}}}var ur=(e,{fpsLimit:t}={})=>{let n=lr(),r={before:qe(),after:qe()},{pause:i,resume:a,isActive:o}=yt(()=>{n.update();let t={delta:n.getDelta(),elapsed:n.getElapsed()};r.before.trigger(t),e(),r.after.trigger(t)},{immediate:!1,fpsLimit:t});return{start:()=>{n.start(),a()},stop:()=>{n.stop(),i()},isActive:o,onBeforeLoop:r.before.on,onLoop:r.after.on}},dr=class extends Error{code;name=`TresRendererError`;constructor(e,t,n){super(e,n),this.code=t}},fr=186;function pr({scene:e,canvas:t,options:n,fpsLimit:i,contextParts:{sizes:a,camera:o}},s){let c={sizes:a,scene:e,camera:o,canvas:t},l=(()=>{if(At(n.renderer))return n.renderer(c);if(s)return s(c,n);throw Error("No renderer: set the `renderer` option or pass a default renderer factory.")})(),u=T(F(n.renderMode)===`manual`?0:1),d=C(()=>F(n.renderMode)===`on-demand`&&u.value===0),f=()=>e.value.traverse(e=>{e instanceof K&&e.material instanceof Ae&&(e.material.needsUpdate=!0)}),p=(e=1)=>{d.value&&(u.value=Math.min(60,u.value+e))},m=()=>{if(F(n.renderMode)!==`manual`)throw Error(`advance can only be called in manual render mode.`);u.value=1},h=()=>{F(n.renderMode)===`on-demand`&&p()},g=C(()=>F(n.renderMode)===`always`),_=qe(),v=qe(),y=!1,b=T(!1),x=T(null),S=async()=>{try{tr(l)&&await l.init(),b.value=!0}catch(e){let t=new dr(e instanceof Error?e.message:`Unknown error`,`INITIALIZATION_FAILED`,{cause:e instanceof Error?e:void 0});x.value=t,console.error(`[TresJS] Renderer initialization failed. This may occur if:
  - WebGPU is not supported by your browser
  - GPU is not available or lacks required features
  - GPU drivers are outdated
Error details: ${t.message}`,t),v.trigger(t)}},w=qe(),D=()=>{u.value=g.value?1:Math.max(0,u.value-1),w.trigger(l)},O=t=>{o.activeCamera.value&&(l.render(e.value,o.activeCamera.value),t())},k=e=>{let t=O;return O=e,()=>{O===e&&(O=t)}},A=ur(()=>{u.value&&O(D)},{fpsLimit:i});_.on(()=>{b.value&&A.start()}),W([a.width,a.height,b],()=>{b.value&&(l.setSize(a.width.value,a.height.value),!y&&l.domElement.width&&l.domElement.height&&(y=!0,E(()=>{_.trigger(l)})),h())},{immediate:!0}),r(()=>{b.value&&rr(l,a.pixelRatio.value,F(n.dpr))}),S(),F(n.renderMode)===`on-demand`&&p(),F(n.renderMode)===`manual`&&ft(100,{callback:m});let j=C(()=>{let e=F(n.clearColor),t=F(n.clearAlpha),r=typeof e==`string`&&e.length===9&&e.startsWith(`#`);return r&&t!==void 0&&or(`clearColor with alpha (e.g. ${e}) and clearAlpha cannot both be set, using clearColor as source of truth`),r?{alpha:Number.parseInt(e.slice(7,9),16)/255,color:e.slice(0,7)}:{alpha:t,color:e}});return r(()=>{if(!b.value)return;let e=j.value;e.color!==void 0&&e.alpha!==void 0&&l.setClearColor(e.color,e.alpha)}),r(()=>{if(!b.value)return;let e=n.toneMapping;e!=null&&(l.toneMapping=e)}),r(()=>{if(!b.value)return;let e=n.toneMappingExposure;e!=null&&(l.toneMappingExposure=e)}),r(()=>{if(!b.value)return;let e=n.outputColorSpace;e!=null&&(e!==``||tr(l))&&(l.outputColorSpace=e)}),r(()=>{if(!b.value)return;let e=n.shadows;e!==void 0&&(l.shadowMap.enabled=e,f())}),r(()=>{if(!b.value)return;let e=tr(l)&&sr<fr?2:1;l.shadowMap.type=n.shadowMapType??e,f()}),re(()=>{l.dispose(),`forceContextLoss`in l&&l.forceContextLoss()}),{loop:A,instance:l,advance:m,onReady:_.on,onRender:w.on,onError:v.on,invalidate:p,canBeInvalidated:d,mode:F(n.renderMode),replaceRenderFunction:k,isInitialized:b,error:x}}var mr=new Map,hr=new Map,gr=(e,t,n)=>{n?e.set(t,n):e.delete(t)},_r=(e,t)=>{gr(mr,e,t?.attach),gr(hr,e,t?.assign?.length?t.assign:void 0)},vr=e=>e?.type&&!e.primitive?e.type:void 0,yr=(e,t)=>{if(e!=null)return e;let n=vr(t);return n?mr.get(n):void 0},br=(e,t)=>{if(hr.size===0)return!1;let n=vr(e);return!!n&&!!hr.get(n)?.includes(t)},xr=T({}),Sr=e=>Mt(e)&&At(e.object),Cr=e=>{for(let[t,n]of Object.entries(e)){let e=Sr(n)?n:void 0;xr.value[t]=e?.object??n,_r(t,e)}return xr.value},wr=({sizes:e})=>{let t=j([]),n=C(()=>t.value[0]),i=e=>{let n=In(e)?e:t.value.find(t=>t.uuid===e);if(!n)return;let r=t.value.filter(({uuid:e})=>e!==n.uuid);t.value=[n,...r]};return r(()=>{e.aspectRatio.value&&t.value.forEach(t=>{Rn(t)&&(t.aspect=e.aspectRatio.value,t.updateProjectionMatrix())})}),{activeCamera:n,cameras:t,registerCamera:(e,n=!1)=>{t.value.some(({uuid:t})=>t===e.uuid)||(t.value.push(e),D(t),n&&i(e.uuid))},deregisterCamera:e=>{t.value=t.value.filter(({uuid:t})=>t!==e.uuid)},setActiveCamera:i}};function Tr(e,t,n=10){let{pixelRatio:r}=Ct(),i=F(e)?Et():Tt(C(()=>F(t).parentElement)),a=x(lt(i.width,n)),o=x(lt(i.height,n));return{width:a,height:o,pixelRatio:r,aspectRatio:C(()=>a.value/o.value)}}function Er({canvas:e,contextParts:{scene:t,camera:n,renderer:r}}){let{update:i,destroy:a}=kn(F(e),()=>F(n.activeCamera),t.value),{off:o}=r.loop.onLoop(i);re(a),re(o);let s=Kt(t.value),c=qe();return s.addEventListener(`click`,c.trigger),{onPointerMissed:c.on}}var Dr=`useTres`,Or=new WeakMap,kr=e=>{let t=Or.get(e);Or.delete(e),t?.forEach(e=>e())},[Ar,jr]=Ze(({scene:e,canvas:t,fpsLimit:n,windowSize:r,rendererOptions:i},a)=>{let o=j(e),s=Tr(r,t),c=wr({sizes:s}),l=pr({scene:o,canvas:t,options:i,fpsLimit:n,contextParts:{sizes:s,camera:c}},a),u=Er({canvas:t,contextParts:{scene:o,camera:c,renderer:l}}),d=new Set,f={sizes:s,scene:o,camera:c,renderer:l,isWebGPU:C(()=>tr(l.instance)),controls:T(null),extend:Cr,events:u,onUnmount:e=>(d.add(e),()=>d.delete(e))};return Or.set(f,d),f.scene.value.__tres={root:f,objects:[],isUnmounting:!1},f},{injectionKey:`useTres`}),Mr=()=>{let e=jr();if(!e)throw Error(`useTresContext must be used together with useTresContextProvider.
 You probably tried to use it above or on the same level as a TresCanvas component.
 It should be used in child components of a TresCanvas instance.`);return e},Nr=()=>Cr(Ne),Pr=(e,t)=>new ze({...t,canvas:ht(e.canvas)}),Fr=`5.12.0`,Ir=(e,t)=>{let n=0;for(let r=0;r<e.length;r++)t(e[r],r)&&(e[n]=e[r],n++);return e.length=n,e};function Lr(e){(e=>`map`in e&&!!e.map)(e)&&e.map.dispose(),e.dispose()}function Rr(e){if(e.parent&&e.removeFromParent?.(),delete e.__tres,[...e.children].forEach(e=>Rr(e)),!(e instanceof Se)){let t=e;e&&e.dispose?.(),t.geometry&&t.geometry.dispose(),Array.isArray(t.material)?t.material.forEach(e=>Lr(e)):t.material&&Lr(t.material)}}function zr(e,t){let n=e;if(t.includes(`-`)){let e=t.split(`-`),r=e.shift();for(;n&&e.length;)r in n?(n=n[r],r=e.shift()):r=Br(r,e.shift());return{target:n,key:Br(r,...e)}}return{target:n,key:t}}function Br(...e){return e.map((e,t)=>t===0?e:e.charAt(0).toUpperCase()+e.slice(1)).join(``)}function Vr(e,t,n){let r=/-\d+$/;if(Nt(n)){if(r.test(n)){let{target:t,key:i}=zr(e,n.replace(r,``));if(!Array.isArray(t[i])){let e=t[i],n=[];n.__tresDetach=()=>{n.every(e=>Ft(e))&&(t[i]=e)},t[i]=n}}let{target:i,key:a}=zr(e,n);t.__tres.previousAttach=i[a],i[a]=Kr(t)}else t.__tres.previousAttach=n(e,t)}function Hr(e,t,n){if(Nt(n)){let{target:r,key:i}=zr(e,n),a=t.__tres.previousAttach;a===void 0?delete r[i]:r[i]=a,`__tresDetach`in r&&r.__tresDetach()}else t.__tres?.previousAttach?.(e,t);delete t.__tres?.previousAttach}function Ur(e,t,n){let r=e;return r.__tres={type:`unknown`,root:n,memoizedProps:{},objects:[],parent:null,previousAttach:null,...t},r.__tres.attach||(Un(r)?r.__tres.attach=`material`:Hn(r)?r.__tres.attach=`geometry`:Kn(r)&&(r.__tres.attach=`fog`)),r}function Wr(e){let t=e?.__tres?.root;t?.renderer&&queueMicrotask(()=>{t.renderer.canBeInvalidated.value&&t.renderer.invalidate()})}function Gr(e,t,n,r,i){let a=[...t.__tres.objects],o=Kr(t);if(e=Kr(e),o===e)return!0;let s=Ur(e,t.__tres??{},i),c=t.parent??t.__tres.parent??null,l={...t.__tres.memoizedProps};delete l.object;for(let e of a)qr(e,i),Jr(e,i);o.__tres.objects=[],r.remove(t);for(let[e,t]of Object.entries(l))r.patchProp(s,e,void 0,t);n(e),r.insert(t,c);for(let e of a)r.insert(e,t);return!0}function Kr(e){if($n(e)){let t=e;return t.object.__tres=t.__tres,t.object}return e}function qr(e,t){let n=e.__tres?.parent||t.scene.value;e.__tres&&(e.__tres.parent=null),n&&n.__tres&&`objects`in n.__tres&&Ir(n.__tres.objects,t=>t!==e),e.__tres?.attach?Hr(n,e,e.__tres.attach):(e.parent?.remove?.(Kr(e)),e.parent=null)}function Jr(e,t){e.traverse?.(e=>{Zn(e)&&t.camera.deregisterCamera(e)}),Zn(e)&&t.camera.deregisterCamera(e),Wr(e)}function Yr(e,t={},n={}){let r=e,i=e=>{r=e},a=new Proxy({},{});return a=new Proxy({},{has(e,n){return n in t||n in r},get(e,n,i){return n in t?t[n](r):r[n]},set(e,t,o){return n[t]?n[t](o,r,a,i):r[t]=o,!0}})}var Xr=new WeakMap,Zr=(e,t,n)=>{let r=Xr.get(e);return r?.root===t&&r.key===n},Qr=(e,t)=>{for(let n=e;n;n=Object.getPrototypeOf(n)){let e=Object.getOwnPropertyDescriptor(n,t);if(e)return e}},$r=e=>typeof e==`object`&&!!e&&!Array.isArray(e),ei=e=>`clone`in e&&typeof e.clone==`function`,ti=(e,t)=>{let n=Qr($n(e)?e.object:e,t);return!n||!!n.writable||!!n.set},ni=(e,t,n,r,i)=>$r(n)&&(n===r||Zr(n,e,t)||br(i,t))&&ti(e,t),ri=(e,t,n)=>{if(Zr(n,e,t)||!ei(n))return n;let r=n.clone();return Xr.set(r,{root:e,key:t}),e[t]=r,r},ii=[`onClick`,`onContextmenu`,`onPointermove`,`onPointerenter`,`onPointerleave`,`onPointerover`,`onPointerout`,`onDblclick`,`onPointerdown`,`onPointerup`,`onPointercancel`,`onLostpointercapture`,`onWheel`],ai={onClick:`click`,onContextmenu:`contextmenu`,onPointermove:`pointermove`,onPointerenter:`pointerenter`,onPointerleave:`pointerleave`,onPointerover:`pointerover`,onPointerout:`pointerout`,onDblclick:`dblclick`,onPointerdown:`pointerdown`,onPointerup:`pointerup`,onPointercancel:`pointercancel`,onLostpointercapture:`lostpointercapture`,onWheel:`wheel`},oi=e=>ii.includes(e),si=Symbol(`tresTextNode`),ci=Symbol(`tresComment`),li=(e,t,n,r)=>{Vn(n)&&Vn(r)?n.mask=r.mask:zn(n)&&Bn(r)?n.set(r):Yn(n)&&Xn(r)&&n.constructor===r.constructor?n.copy(r):Jn(n)&&Array.isArray(r)?`fromArray`in n&&typeof n.fromArray==`function`?n.fromArray(r):n.set(...r):Jn(n)&&typeof r==`number`?`setScalar`in n&&typeof n.setScalar==`function`?n.setScalar(r):n.set(r):e[t]=r},ui=({context:e,options:t={primitivePrefix:``}})=>{let n=e.scene.value,r=()=>{if(!n?.__tres?.isUnmounting)return{[si]:!0,__tres:{parent:null}}},i=()=>({[ci]:!0,__tres:{parent:null}}),a=e=>!!e&&typeof e==`object`&&si in e,o=e=>!!e&&typeof e==`object`&&ci in e;function s(n,r,i,a){if(a||={},a.args||(a.args=[]),Nn(n))return null;n.includes(`-`)&&(n=n.replace(/-([a-z])/g,(e,t)=>t.toUpperCase()).replace(/^[a-z]/,e=>e.toUpperCase()));let o=n.replace(`Tres`,``),s,u=n===`${t?.primitivePrefix??``}primitive`;if(u){(!Mt(a.object)||f(a.object))&&ar(`Tres primitives need an 'object' prop, whose value is an object or shallowRef<object>`),o=a.object.type;let t={};s=Yr(a.object,{object:e=>e,isPrimitive:()=>!0,__tres:()=>t},{object:(t,n,r,i)=>{Gr(t,r,i,{patchProp:d,remove:l,insert:c},e)},__tres:e=>{Object.assign(t,e)}})}else{let e=xr.value[o];e||ar(`${o} is not defined on the THREE namespace. Use extend to add it to the catalog.`),s=new e(...a.args)}return s?(Zn(s)&&(a?.position||s.position.set(3,3,3),a?.lookAt||s.lookAt(0,0,0)),s=Ur(s,{...er(s)?s.__tres:{},type:o,memoizedProps:a,primitive:u,attach:yr(a.attach,{type:o,primitive:u})},e)):null}function c(t,r,i){if(!t)return;if(r||=n,a(t)||o(t)){let n=r.__tres?r:Ur(r,{},e);if(t.__tres.parent=n,n.__tres.objects){let e=i?n.__tres.objects.findIndex(e=>e===i):-1;e>=0?n.__tres.objects.splice(e,0,t):n.__tres.objects.push(t)}return}let s=t.__tres?t:Ur(t,{},e),c=r.__tres?r:Ur(r,{},e);if(t=Kr(s),r=Kr(c),Zn(t)&&e.camera?.registerCamera(t),s.__tres.attach?Vr(c,s,s.__tres.attach):Fn(t)&&Fn(c)&&(c.add(t),t.dispatchEvent({type:`added`})),s.__tres.parent=c,c.__tres.objects&&!c.__tres.objects.includes(s)){let e=i?c.__tres.objects.findIndex(e=>e===i):-1;~e?c.__tres.objects.splice(e,0,s):c.__tres.objects.push(s)}}function l(t,n){if(!t)return;if(a(t)||o(t)){let e=t.__tres.parent;e?.__tres?.objects&&Ir(e.__tres.objects,e=>e!==t),t.__tres.parent=null;return}n=Ft(n)?`default`:n;let r=t.__tres?.dispose;Ft(r)||(n=r!==null&&r);let i=t.__tres?.primitive,s=n==="default"?!i:!!n;if(t.__tres&&`objects`in t.__tres&&[...t.__tres.objects].forEach(e=>l(e,n)),s&&t.children&&[...t.children].forEach(e=>l(e,n)),qr(t,e),Jr(t,e),s&&!qn(t)){if(At(n))n(t);else if(At(t.dispose))try{t.dispose()}catch{}}`__tres`in t&&delete t.__tres}function u(e,t,n){Wn(e)&&(Gn(t)||Gn(n))&&(e.needsUpdate=!0)}function d(t,n,r,i){if(!t)return;let a=t,o=n;if(t.__tres&&(t.__tres.memoizedProps[n]=i),n===`attach`){let n=t.__tres?.parent||t.parent,r=t.__tres?.type,a=t.__tres?.primitive;l(t),Ur(t,{type:r,primitive:a,attach:yr(i,{type:r,primitive:a})},e),n&&c(t,n);return}if(n===`dispose`){t.__tres||(t=Ur(t,{},e)),t.__tres.dispose=i;return}oi(n)&&At(i)&&t.addEventListener(ai[n],i);let s=Dt(o),d=a?.[s];if(o===`args`){let e=t,n=r??[],o=i??[],s=t.__tres?.type||t.type;if(s&&n.length&&!kt(n,o)){let t=new xr.value[s](...i),n=Object.getOwnPropertyDescriptors(t);Object.entries(n).forEach(([n,r])=>{if((r.writable||r.set)&&n in e)try{e[n]=t[n]}catch(e){console.warn(`Could not set property ${n} on ${s}:`,e)}}),a=e}return}if(a.type===`BufferGeometry`){if(o===`args`)return;a.setAttribute(Dt(o),new Z(...i));return}if(o.includes(`-`)&&d===void 0){let e=zr(a,o);if(d=e.target,a=e.target,s=e.key,d&&s){d[s]=i,u(d,r,i),Zn(t)&&t.updateProjectionMatrix(),Wr(t);return}}let f=i;if(f===``&&(f=!0),At(d)){oi(n)||(Array.isArray(f)?t[s](...f):t[s](f)),s.startsWith(`on`)&&At(f)&&(a[s]=f);return}let p=ni(a,s,d,r,t.__tres);p&&(f==null||$r(f))?a[s]=f:li(a,s,p?ri(a,s,d):d,f),u(a,r,f),Zn(t)&&t.updateProjectionMatrix(),Wr(t)}function p(e){return e?.__tres?.parent||null}function m(e){if(!e||!(`__tres`in e))return null;let t=p(e)?.__tres?.objects||[],n=t.findIndex(t=>t===e);return n<0||n>=t.length-1?null:t[n+1]}let h=()=>{};return{insert:c,remove:l,createElement:s,patchProp:d,parentNode:p,createText:r,createComment:i,setText:h,setElementText:h,nextSibling:m,querySelector:h,setScopeId:h,cloneNode:h,insertStaticContent:h}},di=new Map,fi=e=>di.get(e),pi=(e,t)=>{di.set(e,t)},mi=e=>di.delete(e),hi=z({__name:`Context`,props:{camera:{type:null,required:!1},windowSize:{type:Boolean,required:!1},fpsLimit:{type:Number,required:!1},enableProvideBridge:{type:Boolean,required:!1},customRendererOptions:{type:Object,required:!1},antialias:{type:Boolean,required:!1},stencil:{type:Boolean,required:!1},depth:{type:Boolean,required:!1},precision:{type:String,required:!1},logarithmicDepthBuffer:{type:Boolean,required:!1},preserveDrawingBuffer:{type:Boolean,required:!1},powerPreference:{type:null,required:!1},alpha:{type:Boolean,required:!1},premultipliedAlpha:{type:Boolean,required:!1},failIfMajorPerformanceCaveat:{type:Boolean,required:!1},clearColor:{type:[Object,String,Number],required:!1},clearAlpha:{type:Number,required:!1},shadows:{type:Boolean,required:!1},toneMapping:{type:null,required:!1},shadowMapType:{type:null,required:!1},useLegacyLights:{type:Boolean,required:!1},outputColorSpace:{type:null,required:!1},toneMappingExposure:{type:Number,required:!1},renderMode:{type:String,required:!1},dpr:{type:[Number,Array],required:!1},renderer:{type:Function,required:!1},canvas:{type:null,required:!0}},emits:[`ready`,`error`,`pointermissed`,`render`,`beforeLoop`,`loop`,`click`,`contextmenu`,`pointermove`,`pointerenter`,`pointerleave`,`pointerover`,`pointerout`,`dblclick`,`pointerdown`,`pointerup`,`pointercancel`,`lostpointercapture`,`wheel`],setup(e,{expose:t,emit:n}){let o=e,s=n,c=m(),l=j(new Se),u=V(),d=(e,t)=>z({setup(){let n=V()?.appContext;n&&(n.app=u?.appContext.app);let r={};function i(e){e&&(e.parent&&i(e.parent),e.provides&&Object.assign(r,e.provides))}return u?.parent&&o.enableProvideBridge&&(i(u.parent),Reflect.ownKeys(r).forEach(e=>{a(e,r[e])})),a(Dr,e),a(`extend`,Cr),()=>(t.value,ee(v,null,c.default?.()??[]))}}),f=e=>{let t=o.canvas;if(fi(t))return;let n=T(0),r=d(e,n),i=A(ui({context:e,options:o.customRendererOptions}));i.render(ee(r),l.value),pi(t,{renderer:i,internalComponent:r,hmrTick:n,context:e})},p=(e,t=!1)=>{Rr(e.scene.value),t&&(e.renderer.instance.dispose(),nr(e.renderer.instance)&&(e.renderer.instance.renderLists.dispose(),e.renderer.instance.forceContextLoss())),l.value.__tres={root:e,objects:[],isUnmounting:!0}},h=j(Ar({scene:l.value,canvas:o.canvas,fpsLimit:()=>o.fpsLimit??1/0,windowSize:o.windowSize??!1,rendererOptions:o}));t({context:h,dispose:()=>p(h.value,!0)});let g=()=>{let e=fi(o.canvas);e&&((e=>qn(e)&&`__tres`in e)(l.value)&&(l.value.__tres.isUnmounting=!0),e.renderer.render(null,l.value),p(h.value),kr(h.value),mi(o.canvas))},{camera:_,renderer:y}=h.value,{registerCamera:b,cameras:x,activeCamera:S,deregisterCamera:C}=_,w=()=>{let e=new ge(45,window.innerWidth/window.innerHeight,.1,1e3);e.position.set(3,3,3),e.lookAt(0,0,0),b(e);let t=r(()=>{x.value.length>=2&&(e.removeFromParent(),C(e),t?.())})};return h.value.events.onPointerMissed(e=>{s(`pointermissed`,e)}),W(()=>o.camera,(e,t)=>{e&&b(F(e),!0),t&&(F(t).removeFromParent(),C(F(t)))},{immediate:!0}),y.onRender(()=>{h.value&&s(`render`,h.value)}),y.loop.onLoop(e=>{h.value&&s(`loop`,{...h.value,...e})}),y.loop.onBeforeLoop(e=>{h.value&&s(`beforeLoop`,{...h.value,...e})}),y.onReady(()=>{f(h.value),s(`ready`,h.value),S.value||w()}),y.onError(e=>{s(`error`,e)}),i(async()=>{await it(3e3),h.value.sizes.width&&h.value.sizes.height.value||console.warn(`TresCanvas: The canvas has no area, so nothing can be rendered. Set it manually on the parent element or use the prop windowSize.`)}),re(g),()=>{}}}),gi={ready:!0,error:!0,pointermissed:!0,render:!0,beforeLoop:!0,loop:!0,click:!0,contextmenu:!0,pointermove:!0,pointerenter:!0,pointerleave:!0,pointerover:!0,pointerout:!0,dblclick:!0,pointerdown:!0,pointerup:!0,pointercancel:!0,lostpointercapture:!0,wheel:!0},_i=e=>Object.fromEntries(Object.keys(gi).map(t=>[t,(...n)=>e(t,...n)])),vi=(e,t)=>({listeners:_i(e),exposed:{get context(){return t.value?.context},dispose:()=>t.value?.dispose()}}),yi={alpha:void 0,depth:void 0,shadows:void 0,stencil:void 0,antialias:!0,windowSize:void 0,useLegacyLights:void 0,preserveDrawingBuffer:void 0,logarithmicDepthBuffer:void 0,failIfMajorPerformanceCaveat:void 0,renderMode:`always`,clearColor:`#000000`,clearAlpha:1,enableProvideBridge:!0,toneMapping:4,shadowMapType:void 0,customRendererOptions:()=>({primitivePrefix:``})},bi=[`data-scene`,`data-tres`],xi=z({__name:`BaseCanvas`,props:R({camera:{type:null,required:!1},windowSize:{type:Boolean,required:!1},fpsLimit:{type:Number,required:!1},enableProvideBridge:{type:Boolean,required:!1},customRendererOptions:{type:Object,required:!1},antialias:{type:Boolean,required:!1},stencil:{type:Boolean,required:!1},depth:{type:Boolean,required:!1},precision:{type:String,required:!1},logarithmicDepthBuffer:{type:Boolean,required:!1},preserveDrawingBuffer:{type:Boolean,required:!1},powerPreference:{type:null,required:!1},alpha:{type:Boolean,required:!1},premultipliedAlpha:{type:Boolean,required:!1},failIfMajorPerformanceCaveat:{type:Boolean,required:!1},clearColor:{type:[Object,String,Number],required:!1},clearAlpha:{type:Number,required:!1},shadows:{type:Boolean,required:!1},toneMapping:{type:null,required:!1},shadowMapType:{type:null,required:!1},useLegacyLights:{type:Boolean,required:!1},outputColorSpace:{type:null,required:!1},toneMappingExposure:{type:Number,required:!1},renderMode:{type:String,required:!1},dpr:{type:[Number,Array],required:!1},renderer:{type:Function,required:!1}},yi),emits:[`ready`,`error`,`pointermissed`,`render`,`beforeLoop`,`loop`,`click`,`contextmenu`,`pointermove`,`pointerenter`,`pointerleave`,`pointerover`,`pointerout`,`dblclick`,`pointerdown`,`pointerup`,`pointercancel`,`lostpointercapture`,`wheel`],setup(t,{expose:n,emit:r}){let i=t,a=_i(r),s=T(),c=j();return n({get context(){return c.value?.context},dispose:()=>c.value?.dispose()}),(n,r)=>(o(),e(`canvas`,{ref_key:`canvasRef`,ref:s,"data-scene":c.value?.context?.scene.value.uuid,class:H(n.$attrs.class),"data-tres":`tresjs ${B(Fr)}`,style:L({display:`block`,width:`100%`,height:`100%`,position:t.windowSize?`fixed`:`relative`,top:0,left:0,pointerEvents:`auto`,touchAction:`none`,...n.$attrs.style})},[s.value?(o(),w(hi,M({key:0,ref_key:`contextRef`,ref:c,canvas:s.value},i,h(B(a))),{default:u(()=>[I(n.$slots,`default`)]),_:3},16,[`canvas`])):g(`v-if`,!0)],14,bi))}}),Si=z({__name:`TresCanvas`,props:R({camera:{type:null,required:!1},windowSize:{type:Boolean,required:!1},fpsLimit:{type:Number,required:!1},enableProvideBridge:{type:Boolean,required:!1},customRendererOptions:{type:Object,required:!1},antialias:{type:Boolean,required:!1},stencil:{type:Boolean,required:!1},depth:{type:Boolean,required:!1},precision:{type:String,required:!1},logarithmicDepthBuffer:{type:Boolean,required:!1},preserveDrawingBuffer:{type:Boolean,required:!1},powerPreference:{type:null,required:!1},alpha:{type:Boolean,required:!1},premultipliedAlpha:{type:Boolean,required:!1},failIfMajorPerformanceCaveat:{type:Boolean,required:!1},clearColor:{type:[Object,String,Number],required:!1},clearAlpha:{type:Number,required:!1},shadows:{type:Boolean,required:!1},toneMapping:{type:null,required:!1},shadowMapType:{type:null,required:!1},useLegacyLights:{type:Boolean,required:!1},outputColorSpace:{type:null,required:!1},toneMappingExposure:{type:Number,required:!1},renderMode:{type:String,required:!1},dpr:{type:[Number,Array],required:!1},renderer:{type:Function,required:!1}},yi),emits:[`ready`,`error`,`pointermissed`,`render`,`beforeLoop`,`loop`,`click`,`contextmenu`,`pointermove`,`pointerenter`,`pointerleave`,`pointerover`,`pointerout`,`dblclick`,`pointerdown`,`pointerup`,`pointercancel`,`lostpointercapture`,`wheel`],setup(e,{expose:t,emit:n}){let r=e,i=n,a=j(),{listeners:s,exposed:c}=vi(i,a);t(c),Nr();let l=e=>Pr(e,r);return(e,t)=>(o(),w(xi,M({ref_key:`child`,ref:a},r,{renderer:r.renderer??l},h(B(s))),{default:u(()=>[I(e.$slots,`default`)]),_:3},16,[`renderer`]))}});function Ci(){let e=new Map,t=new Set,n=0,r=!1,i=()=>{let n=Array.from(e.entries()).sort((e,t)=>e[1].priority-t[1].priority||e[1].tiebreak-t[1].tiebreak||e[1].addI-t[1].addI);t.clear(),n.forEach(e=>t.add(e[0]))},a=n=>{e.delete(n),t.delete(n)};return{on:(t,i=0,o=0)=>{e.set(t,{priority:i,tiebreak:o,addI:n++});let s=()=>a(t);return Ke(s),r=!0,{off:s}},off:a,trigger:(...e)=>(r&&=(i(),!1),Promise.all(Array.from(t).map(t=>t(...e)))),dispose:()=>{e.clear(),t.clear()},get count(){return e.size}}}function wi(){let{scene:e,renderer:t,camera:n,sizes:r,controls:i,extend:a,events:o,isWebGPU:s}=Mr();return{scene:e,renderer:t.instance,camera:n.activeCamera,sizes:r,controls:i,extend:a,events:o,isWebGPU:s,invalidate:t.invalidate,advance:t.advance}}var Ti=new WeakMap,Ei=(e,t)=>{let n=Ti.get(e);if(n)return n;n={beforeRender:Ci(),render:Ci(),useLoopCallCount:0};let{beforeRender:r,render:i}=n,a=e=>n=>e.trigger({...t,...n});return y(!0).run(()=>{e.onBeforeLoop(a(r)),e.onLoop(a(i))}),Ti.set(e,n),n},Di=()=>{let e=wi(),{renderer:t}=Mr(),n=Ei(t.loop,e),r=n.useLoopCallCount++,i=new Set,a=!1;Ke(()=>{a=!0,i.forEach(e=>e())});let o=e=>(t,n=0)=>{if(a)return{off:()=>{}};let{off:o}=e.on((...e)=>t(...e),n,r),s=()=>{o(),i.delete(s)};return i.add(s),Ke(s),{off:s}},s=t.replaceRenderFunction;return{stop:t.loop.stop,start:t.loop.start,isActive:t.loop.isActive,onBeforeRender:o(n.beforeRender),onRender:o(n.render),render:s}};function Oi(){let{renderer:e,scene:t,camera:n}=Mr(),r=e.instance;if(!(r instanceof ze))return;let i=t.value,a=r.dispose.bind(r);r.dispose=()=>{e.loop.stop();let t=n.activeCamera.value,r=globalThis.pointerEventspointerMap;if(t&&r)for(let[e,n]of r)n.getCamera?.()===t&&r.delete(e);a(),queueMicrotask(()=>{delete i.__tres})}}var ki={angle:30,intensity:1,flashColor:`#eaf9ff`,seam:{coreColor:`#ffffff`,glowColor:`#3ec9ff`},warpLines:{headColor:`#eaf9ff`,bodyColor:`#3ec9ff`,tailColor:`#6b5bff`},sweeps:{coreColor:`#eaf9ff`,color:`#3ec9ff`},stream:{colors:[`#3ec9ff`,`#6b5bff`,`#eaf9ff`],count:5,burstDuration:3,idleInterval:5,speed:1.8,width:1,length:1,shimmer:.5,intensity:1},contours:{lineColor:`#123f57`,glowColor:`#3ec9ff`,hotColor:`#eaf9ff`,intensity:1}},Ai={angle:30,intensity:1,flashColor:`#ffe6ea`,seam:{coreColor:`#ffffff`,glowColor:`#ff2e4d`},warpLines:{headColor:`#fff1f3`,bodyColor:`#ff3355`,tailColor:`#c8102e`},sweeps:{coreColor:`#fff1f3`,color:`#ff3355`},stream:{colors:[`#ff3355`,`#c8102e`,`#fff1f3`],count:3,burstDuration:2.5,idleInterval:8,speed:1.6,width:.6,length:.8,shimmer:.3,intensity:.5},contours:{lineColor:`#6a1020`,glowColor:`#ff2e4d`,hotColor:`#fff1f3`,intensity:1}},ji={name:`unity-1`,dimensions:{width:24,height:39,depth:.5},"card-model":{dimensions:{width:24,height:33.6,depth:.5},"card-model-back":`card-model-back.webp`,"card-model-back-logo":{blank:`card-model-back-blank.webp`,pos:{x:.4995,y:.488},width:.42,height:.2064,color:`#2c2c2c`},mainImg:{pos:{x:.5,y:.494},scale:1.331}},texture:{front:`front.webp`,back:`back.webp`,sealingTop:`sealing.webp`,sealingBottom:`sealing.webp`,frontLogo:{blank:`front-blank.webp`,pos:{x:.5005,y:.4993},width:.45,height:.2279,color:`#262626`},backLogo:{blank:`back-blank.webp`,pos:{x:.8921,y:.9121},width:.11,height:.0573}},tearline:{shape:`sawtooth`,position:{y:.22},openDistance:20,openTilt:15,amplitude:.07,teeth:12,glow:{coreColor:`#787878`,color:`red`,width:.75},halo:{coreColor:`#ffffff`,color:`red`,radius:2.8,maxScale:1.8},strip:{color:`#ffffff`,height:1.6,opacity:.85,slashGap:1.2,label:`ouvrir ici`,fontFamily:`Oswald`,fontWeight:`600`},explosion:{color:`#ff3355`,count:40,size:1,radius:40,gravity:50,life:2.25}},rift:{preset:`red`}},Mi=new URL(`back-blank-D-EBzUhS.webp`,import.meta.url).href,Ni=new URL(`back-x6w91tbE.webp`,import.meta.url).href,Pi=new URL(`card-model-back-blank-CxF_A9Fg.webp`,import.meta.url).href,Fi=new URL(`card-model-back-BukFK1TT.webp`,import.meta.url).href,Ii=new URL(`card-model-front-lPFmABvk.webp`,import.meta.url).href,Li=new URL(`front-blank-C6w4I8CU.webp`,import.meta.url).href,Ri=new URL(`front-DG3ohoaN.webp`,import.meta.url).href,zi=new URL(`sealing-B6mHBKsV.webp`,import.meta.url).href,Bi=349/360,Vi=40/360,Hi=.15;function Ui(e,t){let n=Math.abs(e-t)%1;return Math.min(n,1-n)}function Wi(){let e=window.serverTheme?.primary;if(!e)return null;let t={h:0,s:0,l:0};return new X().setStyle(e,J).getHSL(t,J),Ui(t.h,Bi)<2/360?null:t.h}var Gi=Wi();function Ki(e,t){return t>=Hi&&Ui(e,Bi)<=Vi}function qi(e){if(Gi===null)return e;let t=new X().setStyle(e,J),n={h:0,s:0,l:0};return t.getHSL(n,J),Ki(n.h,n.s)?(t.setHSL(Gi+n.h-Bi,n.s,n.l,J),`#${t.getHexString(J)}`):e}function Ji(e){if(Array.isArray(e))return e.map(Ji);if(!e||typeof e!=`object`)return e;let t={};for(let[n,r]of Object.entries(e)){let e=/colou?rs?$/i.test(n);t[n]=e&&typeof r==`string`?qi(r):e&&Array.isArray(r)?r.map(e=>typeof e==`string`?qi(e):e):Ji(r)}return t}function Yi(e){if(Gi===null)return!1;let t=new X,n={h:0,s:0,l:0},r={r:0,g:0,b:0},i=!1;for(let a=0;a<e.length;a+=4){let o=e[a],s=e[a+1],c=e[a+2];Math.max(o,s,c)-Math.min(o,s,c)<8||(t.setRGB(o/255,s/255,c/255,J).getHSL(n,J),Ki(n.h,n.s)&&(t.setHSL(Gi+n.h-Bi,n.s,n.l,J),t.getRGB(r,J),e[a]=Math.round(r.r*255),e[a+1]=Math.round(r.g*255),e[a+2]=Math.round(r.b*255),i=!0))}return i}var Xi=Object.assign({"./rift-presets/blue.json":ki,"./rift-presets/red.json":Ai}),Zi=`red`;function Qi(e){return Xi[`./rift-presets/${e}.json`]||(console.error(`[SinglePack] Unknown rift preset "${e}"; using "${Zi}".`),Xi[`./rift-presets/${Zi}.json`])}function $i(e){let t=e??{},n=Qi(t.preset??Zi);return{angle:t.angle??n.angle,intensity:t.intensity??n.intensity,flashColor:t.flashColor??n.flashColor,seam:{...n.seam,...t.seam},warpLines:{...n.warpLines,...t.warpLines},sweeps:{...n.sweeps,...t.sweeps},stream:{...n.stream,...t.stream},contours:{...n.contours,...t.contours}}}var ea=Object.assign({"./unity-1.json":ji}),ta=Object.assign({"/src/assets/images/booster-packs/pack-themes/unity-1/back-blank.webp":Mi,"/src/assets/images/booster-packs/pack-themes/unity-1/back.webp":Ni,"/src/assets/images/booster-packs/pack-themes/unity-1/card-model-back-blank.webp":Pi,"/src/assets/images/booster-packs/pack-themes/unity-1/card-model-back.webp":Fi,"/src/assets/images/booster-packs/pack-themes/unity-1/card-model-front.webp":Ii,"/src/assets/images/booster-packs/pack-themes/unity-1/front-blank.webp":Li,"/src/assets/images/booster-packs/pack-themes/unity-1/front.webp":Ri,"/src/assets/images/booster-packs/pack-themes/unity-1/sealing.webp":zi}),na=`/src/assets/images/booster-packs/pack-themes`,ra=window.serverTheme?.logo_url;function ia(e,t){if(!ra||!t)return;let n=ta[`${e}/${t.blank}`];if(!n)console.error(`[SinglePack] Missing logo-free face "${t.blank}" in ${e}.`);else return{...t,blank:n,url:ra}}function aa(e){let t=ea[`./${e}.json`];if(!t)return null;let n=`${na}/${e}`,r=ta[`${n}/${t.texture.front}`],i=ta[`${n}/${t.texture.back}`];if(!r||!i)return null;let a=t.texture.sealingTop?ta[`${n}/${t.texture.sealingTop}`]:void 0,o=t.texture.sealingBottom?ta[`${n}/${t.texture.sealingBottom}`]:void 0,s=t[`card-model`],c=s[`card-model-front`],l=c?ta[`${n}/${c}`]:void 0;if(c&&!l)return null;let u=s[`card-model-back`],d=u?ta[`${n}/${u}`]:void 0,f=d?ia(n,s[`card-model-back-logo`]):void 0;return{name:e,dimensions:t.dimensions,textures:{front:r,back:i,sealingTop:a,sealingBottom:o,frontLogo:ia(n,t.texture.frontLogo),backLogo:ia(n,t.texture.backLogo)},tearline:Ji(t.tearline),rift:Ji($i(t.rift)),cardModel:{dimensions:s.dimensions,frameImg:l,backImg:d,backLogo:f,mainImg:{pos:s.mainImg.pos,scale:s.mainImg.scale},title:s.title}}}var oa=24,sa=200,ca=.55,la=24,ua=.75;async function da(e){let t=await fetch(e);if(!t.ok)throw Error(`HTTP ${t.status} for ${e}`);return createImageBitmap(await t.blob(),{premultiplyAlpha:`none`})}function fa(e,t){let{width:n,height:r}=e,i=new OffscreenCanvas(n,r),a=i.getContext(`2d`,{willReadFrequently:!0});if(!a)return null;a.drawImage(e,0,0);let o=a.getImageData(0,0,n,r),s=o.data,c=e=>.2126*s[e]+.7152*s[e+1]+.0722*s[e+2],l=n,u=0,d=r,f=0,p=255,m=0,h=new Int32Array(n).fill(r),g=new Int32Array(n).fill(-1);for(let e=0;e<r;e++)for(let t=0;t<n;t++){let r=(e*n+t)*4;s[r+3]<oa||(l=Math.min(l,t),u=Math.max(u,t+1),d=Math.min(d,e),f=Math.max(f,e+1),h[t]=Math.min(h[t],e),g[t]=e,s[r+3]<sa||(p=Math.min(p,c(r)),m=Math.max(m,c(r))))}if(l>=u||d>=f)return null;let _=0;for(let e=l;e<u;e++)_=Math.max(_,g[e]-h[e]+1);let v=u,y=l;for(let e=l;e<u;e++)g[e]-h[e]+1<ua*_||(v=Math.min(v,e),y=Math.max(y,e+1));let b=((v+y)/2-l)/(u-l);if(t){let e={r:0,g:0,b:0};new X().setStyle(t,J).getRGB(e,J);let n=m-p,r=n<la;for(let t=0;t<s.length;t+=4){if(s[t+3]===0)continue;let i=r?1:ca+.44999999999999996*ae.clamp((c(t)-p)/n,0,1);s[t]=e.r*255*i,s[t+1]=e.g*255*i,s[t+2]=e.b*255*i}a.putImageData(o,0,0)}let x=new OffscreenCanvas(u-l,f-d);return x.getContext(`2d`)?.drawImage(i,l,d,u-l,f-d,0,0,u-l,f-d),{art:x,centerX:b}}async function pa(e,t){let[n,r]=await Promise.all([da(e.blank),da(e.url)]);try{let i=fa(r,e.color);if(!i)throw Error(`The logo ${e.url} has no visible pixel`);let{art:a,centerX:o}=i,{width:s,height:c}=n,l=new OffscreenCanvas(s,c),u=l.getContext(`2d`,{willReadFrequently:t});if(!u)throw Error(`No 2D context`);if(u.drawImage(n,0,0),t){let e=u.getImageData(0,0,s,c);Yi(e.data)&&u.putImageData(e,0,0)}let d=e.width*s,f=e.height*c,p=a.width/a.height,m=p>d/f?d:f*p,h=m/p;return u.imageSmoothingQuality=`high`,u.drawImage(a,e.pos.x*s-m*o,e.pos.y*c-h/2,m,h),await createImageBitmap(l,{imageOrientation:`flipY`,premultiplyAlpha:`none`})}finally{n.close(),r.close()}}async function ma(e){let t=new OffscreenCanvas(e.width,e.height),n=t.getContext(`2d`,{willReadFrequently:!0});if(!n)return e;n.drawImage(e,0,0);let r=n.getImageData(0,0,e.width,e.height);return Yi(r.data)?(n.putImageData(r,0,0),e.close(),createImageBitmap(t,{premultiplyAlpha:`none`})):e}function ha(e,t){let n=new Ue;return n.setOptions({imageOrientation:`flipY`,premultiplyAlpha:`none`}),new Promise((r,i)=>{n.load(e,e=>r(t?ma(e):e),void 0,i)})}function ga(e,t,n=!1,r){let i=new Pe;i.flipY=!1,i.colorSpace=J;let a=!1;return i.addEventListener(`dispose`,()=>{a=!0,i.image?.close?.()}),{texture:i,ready:(r?pa(r,n).catch(t=>(console.error(`[BoosterPacks] Could not draw the server logo ${r.url} on ${r.blank}`,t),ha(e,n))):ha(e,n)).then(e=>{a?e.close():(i.image=e,i.needsUpdate=!0,t?.(i))},t=>{console.error(`[BoosterPacks] Could not load image ${e}`,t)})}}function _a(e,t){let n=ga(e.front,t,!1,e.frontLogo);n.texture.anisotropy=8;let r=ga(e.back,t,!0,e.backLogo);return r.texture.anisotropy=8,r.texture.center.set(.5,.5),r.texture.repeat.x=-1,{front:n.texture,back:r.texture,ready:Promise.all([n.ready,r.ready]).then(()=>void 0)}}var va=256,ya=128;function ba(e){if(!e?.width||!e.height)return null;let t={u0:0,v0:0,u1:1,v1:1,aspect:e.width/e.height},n=Math.min(1,va/Math.max(e.width,e.height)),r=Math.max(1,Math.round(e.width*n)),i=Math.max(1,Math.round(e.height*n)),a;try{let n=new OffscreenCanvas(r,i).getContext(`2d`,{willReadFrequently:!0});if(!n)return t;n.drawImage(e,0,0,r,i),a=n.getImageData(0,0,r,i).data}catch{return t}let o=r,s=0,c=i,l=0;for(let e=0;e<i;e++)for(let t=0;t<r;t++)a[(e*r+t)*4+3]<ya||(t<o&&(o=t),t+1>s&&(s=t+1),e<c&&(c=e),e+1>l&&(l=e+1));return o>=s||c>=l?t:{u0:o/r,u1:s/r,v0:c/i,v1:l/i,aspect:(s-o)/r*e.width/((l-c)/i*e.height)}}var xa=new Map,Sa=null;function Ca(e,t){let n=t?`${e}#${t.url}`:e,r=xa.get(n);return r||(r=ga(e,e=>Sa?.initTexture(e),!1,t),xa.set(n,r)),r}function wa(e,t){return Ca(e,t).texture}function Ta(e,t){let n=Ca(e,t);return n.content??=n.ready.then(()=>ba(n.texture.image)),n.content}function Ea(e,t){return Sa=t,Promise.all(e.map(e=>{let{texture:n,ready:r}=typeof e==`string`?Ca(e):Ca(e.url,e.logo);return t&&n.image&&t.initTexture(n),r})).then(()=>void 0)}function Da(){for(let{texture:e}of xa.values())e.dispose();xa.clear(),Sa=null}var Oa=`#ffffff`,ka=.55,Aa=.22,ja=24,Ma=240,Na=6,Pa=`
varying vec2 vUv;
void main() {
	vUv = uv;
	gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
}`,Fa=`
uniform vec3 uColor;
uniform float uProgress;
uniform float uOpacity;
uniform float uBand;
uniform sampler2D uMask;
uniform vec4 uMaskRect;
varying vec2 vUv;
void main() {
	float d = (vUv.x + (1.0 - vUv.y)) * 0.5;
	float t = (d - uProgress) / uBand;
	float band = exp(-t * t);
	float mask = texture2D(uMask, mix(uMaskRect.xy, uMaskRect.zw, vUv)).a;
	gl_FragColor = vec4(uColor, band * uOpacity * mask);
}`,Ia=new Map,La=new Map;function Ra(e,t=ja,n=0){let r=`${t}/${n}:${e}`,i=Ia.get(r);if(i)return i;let a=document.createElement(`canvas`);a.width=1,a.height=1;let o=new Le(a);Ia.set(r,o);let s=e=>{let r=e.width,i=e.height,s=document.createElement(`canvas`);s.width=r,s.height=i;let c=s.getContext(`2d`,{willReadFrequently:!0});if(!c)return;c.drawImage(e,0,0);let l=c.getImageData(0,0,r,i).data;a.width=r,a.height=i;let u=a.getContext(`2d`);if(!u)return;u.clearRect(0,0,r,i),u.fillStyle=`#ffffff`;let d=(e,n)=>l[(n*r+e)*4+3]>t,f=[];for(let e=0;e<i;e++){let t=0;for(;t<r&&!d(t,e);)t++;if(t===r){f.push(null);continue}let n=r-1;for(;!d(n,e);)n--;f.push([t,n])}for(let e=0;e<i;e++){let t=0,a=r-1;for(let r=e-n;r<=e+n&&t<=a;r++){let e=r>=0&&r<i?f[r]:null;if(!e){t=1,a=0;break}t=Math.max(t,e[0]),a=Math.min(a,e[1])}t+=n,a-=n,t<=a&&u.fillRect(t,e,a-t+1,1)}o.dispose(),o.needsUpdate=!0},c=fetch(e).then(e=>e.blob()).then(e=>createImageBitmap(e)).then(e=>{s(e),e.close()}).catch(()=>void 0);return La.set(r,c),o}function za(e){return Ra(e,Ma,Na)}function Ba(e){let t=[...La].filter(([t])=>t.endsWith(`:${e}`)).map(([,e])=>e);return Promise.all(t).then(()=>void 0)}function Va(){for(let e of Ia.values())e.dispose()}function Ha({width:e,height:t,z:n,mask:r}){let i=new G(e,t),a=new Ce({uniforms:{uColor:{value:new X(Oa)},uProgress:{value:-1},uOpacity:{value:ka},uBand:{value:Aa},uMask:{value:typeof r==`string`?Ra(r):r},uMaskRect:{value:new Re(0,0,1,1)}},vertexShader:Pa,fragmentShader:Fa,transparent:!0,depthWrite:!1,blending:2}),o=new K(i,a);return o.position.set(0,0,n),o.visible=!1,{mesh:o,setProgress:e=>{a.uniforms.uProgress.value=-.22+e*1.44},setVisible:e=>{o.visible=e},setMaskRect:({u0:e,v0:t,u1:n,v1:r})=>{a.uniforms.uMaskRect.value.set(e,t,n,r)},dispose:()=>{i.dispose(),a.dispose()}}}function Ua({shape:e,width:t,teeth:n,amplitude:r,tearYBase:i}){let a=t/2,o=i-r/2,s=i+r/2,c=[],l=n*2;for(let e=0;e<=l;e++){let n=-a+e/l*t;c.push({x:n,y:e%2==0?o:s})}return c}function Wa(e,t,n){return new Ce({uniforms:n,vertexShader:e,fragmentShader:t,transparent:!0,depthWrite:!1,blending:5,blendEquation:100,blendSrc:201,blendDst:201,blendEquationAlpha:100,blendSrcAlpha:200,blendDstAlpha:201})}var Ga=.06,Ka=.14,qa=qi(`#fff1f3`),Ja=`
varying vec2 vUv;
void main() {
	vUv = uv;
	gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
}`,Ya=`
uniform vec3 uCore;
uniform vec3 uEdge;
uniform vec3 uHot;
uniform float uIntensity;
uniform float uProgress;
uniform float uFeather;
uniform float uHotLen;
uniform float uHeat;
uniform float uTime;
varying vec2 vUv;
float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}
float vnoise1(float x) {
	float i = floor(x);
	float f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(hash11(i), hash11(i + 1.0), f);
}
void main() {
	float d = abs(vUv.y - 0.5) * 2.0;           // 0 on the seam → 1 at the ribbon edge
	float dn = min(d * 2.0, 1.0);               // across the configured glow width (the inner half)
	float glow = exp(-dn * dn * 4.0) * step(d, 0.5);
	float lit = 1.0 - smoothstep(uProgress - uFeather, uProgress, vUv.x);
	float behind = max(uProgress - vUv.x, 0.0);
	float hot = exp(-behind / uHotLen) * uHeat;
	float hotGlow = exp(-d * d * 5.0) * hot;
	float burn = 0.8 + 0.2 * vnoise1(vUv.x * 70.0 - uTime * 4.0);
	float glint = step(0.965, hash11(floor(vUv.x * 140.0) + floor(uTime * 14.0) * 7.3)) * exp(-dn * dn * 9.0) * (1.0 - hot);
	vec3 col = mix(uCore, uEdge, dn) * glow * burn + uHot * hotGlow * 1.4 + uHot * glint * 0.8;
	gl_FragColor = vec4(col * lit * uIntensity, 0.0);
}`;function Xa({edge:e,depth:t,config:n}){let r=new He;r.visible=!1;let i=t/2+.1,a=n.width,o=e.length,s=new Float32Array(o*2*3),c=new Float32Array(o*2*2);for(let t=0;t<o;t++){let{x:n,y:r}=e[t],l=o>1?t/(o-1):0;s[t*6+0]=n,s[t*6+1]=r+a,s[t*6+2]=i,c[t*4+0]=l,c[t*4+1]=1,s[t*6+3]=n,s[t*6+4]=r-a,s[t*6+5]=i,c[t*4+2]=l,c[t*4+3]=0}let l=[];for(let e=0;e<o-1;e++){let t=e*2,n=e*2+1,r=(e+1)*2,i=(e+1)*2+1;l.push(t,n,r,i,r,n)}let u=new we;u.setAttribute(`position`,new Z(s,3)),u.setAttribute(`uv`,new Z(c,2)),u.setIndex(l);let d=Wa(Ja,Ya,{uCore:{value:new X(n.coreColor)},uEdge:{value:new X(n.color)},uHot:{value:new X(qa)},uIntensity:{value:0},uProgress:{value:0},uFeather:{value:Ga},uHotLen:{value:Ka},uHeat:{value:0},uTime:{value:0}}),f=new K(u,d);return f.renderOrder=3,r.add(f),{group:r,update:({progress:e,intensity:t,heat:n,time:i})=>{r.visible=t>.01&&e>.001,r.visible&&(d.uniforms.uIntensity.value=t,d.uniforms.uProgress.value=e,d.uniforms.uHeat.value=n,d.uniforms.uTime.value=i)},dispose:()=>{u.dispose(),d.dispose()}}}function Za(){let e=document.createElement(`canvas`);e.width=128,e.height=128;let t=e.getContext(`2d`);if(t){let e=t.createRadialGradient(64,64,0,64,64,64);e.addColorStop(0,`rgba(255,255,255,1)`),e.addColorStop(.4,`rgba(255,255,255,0.55)`),e.addColorStop(1,`rgba(255,255,255,0)`),t.fillStyle=e,t.fillRect(0,0,128,128)}let n=new Le(e);return n.colorSpace=J,n}function Qa({depth:e,config:t}){let n=Math.max(1,Math.floor(t.count)),r=e/2+.05,i=new Float32Array(n*3),a=new Float32Array(n*3),o=new we;o.setAttribute(`position`,new Z(i,3)),o.setAttribute(`color`,new Z(a,3));let s=Za(),c=new de({map:s,size:t.size,sizeAttenuation:!0,transparent:!0,depthWrite:!1,blending:2,vertexColors:!0}),l=new be(o,c);l.frustumCulled=!1,l.visible=!1;let u=new X(t.color),d=new Float32Array(n),f=new Float32Array(n),p=new Float32Array(n),m=new Float32Array(n),h=new Float32Array(n),g=new Float32Array(n),_=!1,v=0;return{points:l,explode:(e,o)=>{v=0;for(let s=0;s<n;s++){let n=Math.random()*Math.PI*2,c=Math.acos(2*Math.random()-1),l=Math.sin(c)*Math.cos(n),_=Math.sin(c)*Math.sin(n)+.35,v=Math.abs(Math.cos(c))*.6+.3,y=t.radius/t.life*(.5+Math.random()*.7);i[s*3+0]=e,i[s*3+1]=o,i[s*3+2]=r,d[s]=l*y,f[s]=_*y,p[s]=v*y,m[s]=0,h[s]=t.life*(.6+Math.random()*.4),g[s]=Math.random()*Math.PI*2,a[s*3+0]=u.r,a[s*3+1]=u.g,a[s*3+2]=u.b}_=!0,l.visible=!0},update:e=>{if(!_)return;v+=e;let r=!1;for(let o=0;o<n;o++){if(m[o]>=h[o])continue;if(m[o]+=e,m[o]>=h[o]){a[o*3+0]=0,a[o*3+1]=0,a[o*3+2]=0;continue}r=!0;let n=Math.max(0,1-1.5*e);d[o]*=n,p[o]*=n,f[o]=f[o]*n-t.gravity*e,i[o*3+0]+=d[o]*e,i[o*3+1]+=f[o]*e,i[o*3+2]+=p[o]*e;let s=1-m[o]/h[o],c=.55+.45*Math.sin(v*22+g[o]),l=Math.max(0,c-.7)/.3,_=s*c;a[o*3+0]=(u.r+(1-u.r)*l)*_,a[o*3+1]=(u.g+(1-u.g)*l)*_,a[o*3+2]=(u.b+(1-u.b)*l)*_}o.attributes.position.needsUpdate=!0,o.attributes.color.needsUpdate=!0,r||(_=!1,l.visible=!1)},dispose:()=>{o.dispose(),c.dispose(),s.dispose()}}}var $a=.43,eo=.9,to=.3,no=.6,ro=.08,io=3,ao=.5,oo=.35,so=1.2,co=.85,lo=`
varying vec2 vUv;
void main() {
	vUv = uv;
	gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
}`,uo=`
uniform vec3 uCore;
uniform vec3 uRing;
uniform float uRingStop;
uniform float uCoreAlpha;
uniform float uRingAlpha;
uniform float uOpacity;
uniform float uBoost;
uniform float uWhite;
varying vec2 vUv;
void main() {
	float d = length(vUv - 0.5) * 2.0;
	float k = clamp(d / uRingStop, 0.0, 1.0);
	vec3 col = mix(mix(uCore, uRing, k), vec3(1.0), uWhite);
	float rim = clamp((d - uRingStop) / (1.0 - uRingStop), 0.0, 1.0);
	float a = d < uRingStop ? mix(uCoreAlpha, uRingAlpha, k) : uRingAlpha * (1.0 - rim);
	gl_FragColor = vec4(col * (1.0 + uBoost) * a * uOpacity, 0.0);
}`;function fo({edge:e,depth:t,config:n}){let r=1/0,i=-1/0;for(let t of e)t.y<r&&(r=t.y),t.y>i&&(i=t.y);let a=(r+i)/2,o=e[0].x,s=e[e.length-1].x,c=t/2+.25,l=new G(2,2),u=Wa(lo,uo,{uCore:{value:new X(n.coreColor)},uRing:{value:new X(n.color)},uRingStop:{value:$a},uCoreAlpha:{value:eo},uRingAlpha:{value:to},uOpacity:{value:0},uBoost:{value:0},uWhite:{value:0}});u.depthTest=!1;let d=new K(l,u);d.position.set(o,a,c),d.renderOrder=2,d.visible=!1;let f=0,p=n.radius,m=e=>{f=e,d.position.x=o+(s-o)*e,p=n.radius*(1+(n.maxScale-1)*e),u.uniforms.uRingAlpha.value=to+.15000000000000002*e};return m(0),{mesh:d,setProgress:m,update:({intensity:e,hover:t,pulse:n,flare:r,time:i})=>{let a=Math.max(e,r);if(d.visible=a>.01,!d.visible)return;let o=1+ro*n*Math.sin(i*io),s=p*o*(1+oo*r);d.scale.set(s,s,1);let c=no+.20000000000000007*f;u.uniforms.uOpacity.value=c*a,u.uniforms.uBoost.value=ao*t+so*r,u.uniforms.uWhite.value=co*r},dispose:()=>{l.dispose(),u.dispose()}}}var po=128,mo=3,ho=.08;function go(e,t){let n=po,r=Math.min(4096,Math.max(1,Math.round(n*e))),i=document.createElement(`canvas`);i.width=r,i.height=n;let a=new Le(i);a.colorSpace=J,a.anisotropy=8;let o=()=>{let e=i.getContext(`2d`);if(!e)return;e.clearRect(0,0,r,n),e.fillStyle=t.color,e.strokeStyle=t.color,e.lineCap=`round`,e.lineJoin=`round`;let o=n*.16,s=n*.84,c=n*.5,l=t.slashGap/t.height*(n*.75),u=n*.3;e.lineWidth=n*.05,e.beginPath(),e.moveTo(92.16,o),e.lineTo(u,c),e.lineTo(92.16,s),e.lineTo(120.32,s),e.lineTo(66.56,c),e.lineTo(120.32,o),e.closePath(),e.fill(),e.stroke();let d=120.32+l*.6;if(t.label){e.font=`${t.fontWeight} ${Math.round(n*.6)}px ${t.fontFamily}`,e.textAlign=`left`,e.textBaseline=`alphabetic`;let r=e.measureText(t.label),i=c+(r.actualBoundingBoxAscent-r.actualBoundingBoxDescent)/2;e.fillText(t.label,d,i),d+=r.width+l}e.lineWidth=n*.09;let f=n*.5;for(let t=d;t<r-f*.2;t+=l)e.beginPath(),e.moveTo(t,s),e.lineTo(t+f,o),e.stroke();a.needsUpdate=!0};return o(),{texture:a,repaint:o}}function _o({width:e,depth:t,tearYBase:n,pivotX:r,pivotY:i,config:a}){let o=a.height,{texture:s,repaint:c}=go(e/o,a),l=!1;typeof document<`u`&&document.fonts?.ready&&document.fonts.ready.then(()=>{l||c()});let u=new q({map:s,transparent:!0,opacity:a.opacity,depthWrite:!1}),d=t/2+ho,f=-e/2-r,p=e/2-r,m=n-i,h=(e,t,n,r)=>{let i=new we,a=new Float32Array([f,e,d,p,e,d,p,t,d,f,t,d]),o=new Float32Array([0,n,1,n,1,r,0,r]);return i.setAttribute(`position`,new Z(a,3)),i.setAttribute(`uv`,new Z(o,2)),i.setIndex([0,1,2,0,2,3]),i},g=h(m,m+o/2,.5,1),_=h(m-o/2,m,0,.5),v=new K(g,u),y=new K(_,u),b=Math.max(mo,o*2),x=new G(e,b),S=new q,C=new K(x,S);return C.position.set(0,n,d),C.visible=!1,{headMesh:v,bodyMesh:y,hitMesh:C,dispose:()=>{l=!0,g.dispose(),_.dispose(),x.dispose(),u.dispose(),S.dispose(),s.dispose()}}}var vo=220,yo=42,bo=1.9,xo=[.3,.75],So=[10,30],Co=[.2,.38],wo=.045,To=qi(`#fff1f3`),Eo=`
attribute vec3 aP0;   // launch position (pack space)
attribute vec3 aV0;   // launch velocity
attribute vec3 aMisc; // birth time, life, width
uniform float uTime;
uniform float uGravity;
uniform float uDrag;
uniform float uStreak;
varying vec2 vQuad;
varying float vAge;   // 0 at birth → 1 at death
void main() {
	float age = uTime - aMisc.x;
	float life = aMisc.y;
	if (life <= 0.0 || age < 0.0 || age > life) {
		gl_Position = vec4(0.0, 0.0, 2.0, 1.0); // clipped away
		vQuad = vec2(0.0);
		vAge = 1.0;
		return;
	}
	vec3 g = vec3(0.0, -uGravity, 0.0);
	float e = exp(-uDrag * age);
	vec3 terminal = g / uDrag;
	vec3 pos = aP0 + terminal * age + (aV0 - terminal) * (1.0 - e) / uDrag;
	vec3 vel = terminal + (aV0 - terminal) * e;
	vec4 mv = modelViewMatrix * vec4(pos, 1.0);
	vec2 vv = (mat3(modelViewMatrix) * vel).xy;
	float speed = length(vv);
	vec2 dir = speed > 1e-4 ? vv / speed : vec2(0.0, 1.0);
	vec2 perp = vec2(-dir.y, dir.x);
	float w = aMisc.z * (1.0 - 0.5 * age / life);
	float len = speed * uStreak + w;
	mv.xy += dir * (position.x - 1.0) * len + perp * position.y * w;
	gl_Position = projectionMatrix * mv;
	vQuad = vec2(position.x, position.y * 2.0);
	vAge = age / life;
}`,Do=`
uniform vec3 uHot;
uniform vec3 uMid;
uniform vec3 uCool;
varying vec2 vQuad;
varying float vAge;
void main() {
	if (vAge >= 1.0) discard;
	float heat = 1.0 - vAge;
	vec3 col = mix(uCool, uMid, smoothstep(0.1, 0.55, heat));
	col = mix(col, uHot, smoothstep(0.6, 0.95, heat));
	float along = pow(vQuad.x, 1.6);
	float across = 1.0 - smoothstep(0.2, 1.0, abs(vQuad.y));
	float fade = pow(heat, 1.3);
	gl_FragColor = vec4(col * along * across * fade * 1.6, 0.0);
}`;function Oo({depth:e,coolColor:t,midColor:n}){let r=new oe;r.setAttribute(`position`,new Z(new Float32Array([0,-.5,0,1,-.5,0,1,.5,0,0,.5,0]),3)),r.setIndex([0,1,2,0,2,3]);let i=new Float32Array(660),a=new Float32Array(660),o=new Float32Array(660),s=[new _e(i,3),new _e(a,3),new _e(o,3)];s.forEach(e=>e.setUsage(Me)),r.setAttribute(`aP0`,s[0]),r.setAttribute(`aV0`,s[1]),r.setAttribute(`aMisc`,s[2]),r.instanceCount=vo;let c=Wa(Eo,Do,{uTime:{value:0},uGravity:{value:yo},uDrag:{value:bo},uStreak:{value:wo},uHot:{value:new X(To)},uMid:{value:new X(n)},uCool:{value:new X(t)}});c.depthTest=!1;let l=new K(r,c);l.frustumCulled=!1,l.renderOrder=6,l.visible=!1;let u=e/2+.3,d=0,f=0,p=-1,m=!1,h=1/60;return{mesh:l,emit:(e,t,n,r,s=1)=>{for(let c=0;c<n;c++){let n=f;f=(f+1)%vo;let c=(.15+Math.random()*1.9)*(Math.random()<.8?1:-1),l=(So[0]+(So[1]-So[0])*Math.random()**1.5)*s,m=xo[0]+(xo[1]-xo[0])*Math.random();i[n*3]=e+(Math.random()-.5)*.8,i[n*3+1]=t+(Math.random()-.5)*.4,i[n*3+2]=u,a[n*3]=Math.cos(c)*l*r,a[n*3+1]=Math.abs(Math.sin(c))*l+3,a[n*3+2]=2+Math.random()*8,o[n*3]=d-Math.random()*h,o[n*3+1]=m,o[n*3+2]=Co[0]+(Co[1]-Co[0])*Math.random(),p=Math.max(p,d+m)}n>0&&(m=!0,l.visible=!0)},update:e=>{d+=e,h=e>0?e:h,c.uniforms.uTime.value=d,m&&=(s.forEach(e=>e.needsUpdate=!0),!1),l.visible&&d>p&&(l.visible=!1)},dispose:()=>{r.dispose(),c.dispose()}}}var ko=qi(`#fff1f3`),Ao=qi(`#ff2e4d`),jo=.5,Mo=44,No=4.5,Po=.4,Fo=24,Io=`
varying vec2 vPos;
void main() {
	vPos = position.xy;
	gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
}`,Lo=`
uniform float uAngle;
uniform float uIntensity;
uniform float uMouth;
uniform vec3 uHot;
uniform vec3 uWarm;
varying vec2 vPos;
void main() {
	float r = length(vPos);
	float phi = atan(vPos.y, -vPos.x);               // 0 along the seam, growing toward the lifted head
	float soft = 0.03 + 0.35 * uAngle;                // soft edges, wider as the gap opens
	float wedge = smoothstep(-soft, soft * 0.3, phi) * (1.0 - smoothstep(uAngle - soft * 0.3, uAngle + soft, phi));
	float beyond = max(r - uMouth, 0.0);
	float spill = exp(-beyond / ${No.toFixed(1)});               // a soft glow, gone within a few rem
	float mouth = exp(-((r - uMouth) * (r - uMouth)) / 12.0);  // a small bloom where it leaves the pack
	float inside = 1.0 - smoothstep(uMouth - 2.0, uMouth, r);  // seen through the gap
	vec3 col = mix(uWarm, uHot, 0.55 * exp(-beyond / 3.0));   // pale red near the gap, red beyond
	float light = wedge * (spill * 0.3 + mouth * 0.2 + inside * 0.4);
	gl_FragColor = vec4(col * light * uIntensity, 0.0);
}`;function Ro({mouth:e,depth:t}){let n=[0,0,0];for(let e=0;e<=Fo;e++){let t=-.12+.77*e/Fo;n.push(-Math.cos(t)*Mo,Math.sin(t)*Mo,0)}let r=[];for(let e=1;e<=Fo;e++)r.push(0,e+1,e);let i=new we;i.setAttribute(`position`,new Z(new Float32Array(n),3)),i.setIndex(r);let a=Wa(Io,Lo,{uAngle:{value:0},uIntensity:{value:0},uMouth:{value:e},uHot:{value:new X(ko)},uWarm:{value:new X(Ao)}});a.side=2;let o=new K(i,a);return o.position.z=-t/2-.05,o.renderOrder=-2,o.frustumCulled=!1,o.visible=!1,{mesh:o,update:(e,t)=>{o.visible=t>.002&&e>.002,o.visible&&(a.uniforms.uAngle.value=Math.min(e,jo),a.uniforms.uIntensity.value=t*Po)},dispose:()=>{i.dispose(),a.dispose()}}}var zo=`#ffffff`,Bo=.55,Vo=.22,Ho=`
varying vec2 vUv;
void main() {
	vUv = uv;
	gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
}`,Uo=`
uniform vec3 uColor;
uniform float uProgress;
uniform float uOpacity;
uniform float uBand;
varying vec2 vUv;
void main() {
	float d = (vUv.x + (1.0 - vUv.y)) * 0.5;
	float t = (d - uProgress) / uBand;
	float band = exp(-t * t);
	gl_FragColor = vec4(uColor, band * uOpacity);
}`;function Wo({width:e,height:t,center:n,z:r,geometry:i}){let a=i??new G(e,t),o=new Ce({uniforms:{uColor:{value:new X(zo)},uProgress:{value:-1},uOpacity:{value:Bo},uBand:{value:Vo}},vertexShader:Ho,fragmentShader:Uo,transparent:!0,depthWrite:!1,blending:2}),s=new K(a,o);return s.position.set(n.x,n.y,r),s.visible=!1,{mesh:s,setProgress:e=>{o.uniforms.uProgress.value=-.22+e*1.44},setVisible:e=>{s.visible=e},setOpacity:e=>{o.uniforms.uOpacity.value=Bo*e},dispose:()=>{a.dispose(),o.dispose()}}}function Go({width:e,height:t,depth:n,part:r,tearEdge:i,pivotX:a,pivotY:o}){let s=e/2,c=t/2,l=new he;if(r===`body`){l.moveTo(-s,-c),l.lineTo(s,-c);for(let e=i.length-1;e>=0;e--)l.lineTo(i[e].x,i[e].y)}else{l.moveTo(i[0].x,i[0].y);for(let e=1;e<i.length;e++)l.lineTo(i[e].x,i[e].y);l.lineTo(s,c),l.lineTo(-s,c)}let u=new De(l,{depth:n,bevelEnabled:!1,curveSegments:1});u.translate(0,0,-n/2),u.index&&(u=u.toNonIndexed()),u.computeVertexNormals();let d=u.attributes.position,f=u.attributes.normal,p=new Float32Array(d.count*2);for(let n=0;n<d.count;n++)p[n*2]=(d.getX(n)+s)/e,p[n*2+1]=(d.getY(n)+c)/t;u.setAttribute(`uv`,new Z(p,2));let m=e=>{let t=f.getZ(e*3);return t>.5?0:t<-.5?2:1};u.clearGroups();let h=d.count/3,g=0,_=m(0);for(let e=1;e<=h;e++){let t=e<h?m(e):-1;t!==_&&(u.addGroup(g*3,(e-g)*3,_),g=e,_=t)}return u.translate(-a,-o,0),u}var Ko=`
{
	float s = vMapUv.x * 0.55 + (1.0 - vMapUv.y) * 0.45 - uSheenPhase;
	outgoingLight += vec3(exp(-pow((s - 0.5) / 0.12, 2.0)) * uSheen);
}
`;function qo(){let e={uSheen:{value:0},uSheenPhase:{value:0}};return{uniforms:e,apply:t=>{t.onBeforeCompile=t=>{Object.assign(t.uniforms,e),t.fragmentShader=t.fragmentShader.replace(`#include <common>`,`#include <common>
uniform float uSheen;
uniform float uSheenPhase;`).replace(`#include <opaque_fragment>`,`${Ko}\n#include <opaque_fragment>`)},t.customProgramCacheKey=()=>`booster-pack-face`}}}var Jo=1052688,Yo=.125;function Xo(e,t){let n=new q({map:e.front}),r=new q({color:Jo}),i=new q({map:e.back});return t.apply(n),t.apply(i),{array:[n,r,i],all:[n,r,i]}}function Zo(e,t){let{width:n,height:r,depth:i}=e.dimensions,a=r/2-e.tearline.position.y*r,o=Ua({shape:e.tearline.shape,width:n,teeth:e.tearline.teeth,amplitude:e.tearline.amplitude,tearYBase:a}),s=o[o.length-1],c=s.x,l=s.y,u=Go({width:n,height:r,depth:i,part:`body`,tearEdge:o,pivotX:c,pivotY:l}),d=Go({width:n,height:r,depth:i,part:`head`,tearEdge:o,pivotX:c,pivotY:l}),f=qo(),p=Xo(t,f),m=Xo(t,f),h=new K(u,p.array),g=new K(d,m.array),_=new He;_.position.set(c,l,0),_.add(h);let v=new He;v.position.set(c,l,0),v.add(g);let y=new He;y.add(_,v);let b=o.map(e=>({x:e.x-c,y:e.y-l})),x=Xa({edge:b,depth:i,config:e.tearline.glow});v.add(x.group);let S=Xa({edge:b,depth:i,config:e.tearline.glow});_.add(S.group);let C=Qa({depth:i,config:e.tearline.explosion});y.add(C.points);let w=fo({edge:o,depth:i,config:e.tearline.halo});y.add(w.mesh);let T=Oo({depth:i,coolColor:e.tearline.glow.color,midColor:e.tearline.explosion.color});y.add(T.mesh);let E=o.reduce((e,t)=>e+t.y,0)/o.length,D=o[0].x,O=Ro({mouth:n,depth:i});_.add(O.mesh);let k=_o({width:n,depth:i,tearYBase:a,pivotX:c,pivotY:l,config:e.tearline.strip});v.add(k.headMesh),_.add(k.bodyMesh),y.add(k.hitMesh);let A=r/2-l,j=new he;j.moveTo(b[0].x,b[0].y);for(let e=1;e<b.length;e++)j.lineTo(b[e].x,b[e].y);j.lineTo(0,A),j.lineTo(-n,A),j.closePath();let M=new ie(j);M.computeBoundingBox();let N=M.boundingBox,P=M.attributes.position,F=new Float32Array(P.count*2),I=N.max.x-N.min.x||1,ee=N.max.y-N.min.y||1;for(let e=0;e<P.count;e++)F[e*2]=(P.getX(e)-N.min.x)/I,F[e*2+1]=(P.getY(e)-N.min.y)/ee;M.setAttribute(`uv`,new Z(F,2));let L=Wo({width:n,height:A+e.tearline.amplitude,center:{x:0,y:0},z:i/2+.15,geometry:M});v.add(L.mesh);let R={emergeY:0,z:-i/2-.2},te=[],z=[],B=[],V=[],H=-c;function U(e,t,r,a){let o=[],{texture:s,ready:c}=ga(t,e=>{let t=e.image,i=t&&t.width>0?n*(t.height/t.width):n;for(let e of o)e.scale.set(a?-n:n,a?-i:i,1),e.position.y=a?r-i/2+Yo:r+i/2-Yo});s.anisotropy=8,te.push(s),z.push(c);for(let t of[1,-1]){let n=new G(1,1),a=new q({map:s,transparent:!0,depthWrite:!1}),c=new K(n,a);c.renderOrder=1,t<0&&(c.rotation.y=Math.PI),c.position.set(H,r,t*(i/2+.12)),e.add(c),o.push(c),B.push(n),V.push(a)}}e.textures.sealingTop&&U(v,e.textures.sealingTop,A,!1),e.textures.sealingBottom&&U(_,e.textures.sealingBottom,-r/2-l,!0);let ne={update:({progress:e,intensity:t,heat:n,time:r,dt:i})=>{x.update({progress:e,intensity:t,heat:n,time:r}),S.update({progress:e,intensity:t,heat:n,time:r}),T.update(i),C.update(i)},sparks:(e,t,n)=>T.emit(D+(s.x-D)*e,E,t,1,n),explode:()=>C.explode(s.x,s.y),dispose:()=>{x.dispose(),S.dispose(),T.dispose(),C.dispose()}};return{group:y,bodyPivot:_,headPivot:v,bodyMesh:h,headMesh:g,tearFx:ne,lightLeak:O,tearHalo:w,tearStrip:k,headShimmer:L,revealAnchor:R,tearPoint:new Q(s.x,E,i/2),look:f,ready:Promise.all(z).then(()=>void 0),dispose:()=>{u.dispose(),d.dispose(),[...p.all,...m.all].forEach(e=>e.dispose()),ne.dispose(),w.dispose(),k.dispose(),O.dispose(),L.dispose(),B.forEach(e=>e.dispose()),V.forEach(e=>e.dispose()),te.forEach(e=>e.dispose())}}}function Qo(e){let[t,n,r,i]=e;if(t===n&&r===i)return e=>e;let a=3*t,o=3*(r-t)-a,s=1-a-o,c=3*n,l=3*(i-n)-c,u=1-c-l,d=e=>((s*e+o)*e+a)*e,f=e=>((u*e+l)*e+c)*e,p=e=>(3*s*e+2*o)*e+a,m=e=>{let t=e;for(let n=0;n<8;n++){let n=d(t)-e;if(Math.abs(n)<1e-6)return t;let r=p(t);if(Math.abs(r)<1e-6)break;t-=n/r}let n=0,r=1;for(t=e;n<r;){let i=d(t);if(Math.abs(i-e)<1e-6)return t;if(i<e?n=t:r=t,t=(n+r)/2,r-n<1e-6)break}return t};return e=>e<=0?0:e>=1?1:f(m(e))}var $o=16,es=e=>`${e.fontWeight} ${e.fontSize}px ${e.fontFamily}`;function ts(e){if(typeof document>`u`||!document.fonts)return Promise.resolve();let t=[...new Set(e.filter(e=>e.text).map(e=>es(e.style)))].map(e=>{try{return document.fonts.load(e)}catch{return Promise.resolve([])}});return Promise.allSettled(t).then(()=>void 0)}function ns(e,t,n,r){let i=document.createElement(`canvas`);i.width=Math.max(1,Math.round(e*$o)),i.height=Math.max(1,Math.round(t*$o));let a=i.getContext(`2d`),o=new Le(i);o.colorSpace=J,o.anisotropy=4;let s=new q({map:o,transparent:!0,depthWrite:!1}),c=new G(e,t),l=new K(c,s);l.position.z=n,l.renderOrder=2;let u=0,d=!1,f=e=>{if(a){a.clearRect(0,0,i.width,i.height),a.textBaseline=`middle`;for(let{text:t,style:n}of e)t&&(a.font=es(n),a.fillStyle=n.color,a.textAlign=n.textAlign,a.fillText(t,n.pos.x*i.width,n.pos.y*i.height));o.needsUpdate=!0,r?.()}};return{mesh:l,setEntries:e=>{let t=++u;f(e),ts(e).then(()=>{!d&&t===u&&f(e)})},setOpacity:e=>{s.opacity=e},setRenderOrder:e=>{l.renderOrder=e},dispose:()=>{d=!0,c.dispose(),s.dispose(),o.dispose()}}}var rs=.72,is=`#0b0e0f`;function as(e,t,n){return{x:(e.x-.5)*t,y:(.5-e.y)*n}}function os(e){return new q({map:e,transparent:!0,depthWrite:!1})}function ss(e,t,n){let r=Math.min(1,n/t.aspect),i=Math.min(1,t.aspect/n),a=(t.u1-t.u0)*r/2,o=(t.v1-t.v0)*i/2,s=(t.u0+t.u1)/2,c=(t.v0+t.v1)/2,l=e.getAttribute(`uv`);for(let e=0;e<l.count;e++)l.setXY(e,s-a+l.getX(e)*2*a,c-o+l.getY(e)*2*o);l.needsUpdate=!0}function cs({title:e,artwork:t,cardModel:n,parallax:r=0,onChange:i}){let{width:a,height:o}=n.dimensions,{frameImg:s}=n,c=new He,l=null,u=null,d=null;s&&(u=new G(a,o),d=new q({color:is,alphaMap:za(s),transparent:!0,depthWrite:!1}),l=new K(u,d),l.position.z=-.15,l.renderOrder=0,c.add(l));let f=s?a*rs*n.mainImg.scale:a,p=s?o*rs*n.mainImg.scale:o,m=s?as(n.mainImg.pos,a,o):{x:0,y:0},h=s?r:0,g=t?wa(t):null,_=new G(1,1),v=new q({map:g,transparent:!0,depthWrite:!1}),y=new K(_,v);y.position.set(m.x,m.y,-.1),y.renderOrder=.5,y.visible=!1,c.add(y);let b=f-2*h,x=p-2*h,S=0,C=0,w=!1;t&&Ta(t).then(e=>{if(!e||w)return;let t=e.aspect>b/x;y.scale.set(t?b:x*e.aspect,t?b/e.aspect:x,1);let n=_.getAttribute(`uv`);for(let t=0;t<n.count;t++)n.setXY(t,e.u0+n.getX(t)*(e.u1-e.u0),e.v0+n.getY(t)*(e.v1-e.v0));n.needsUpdate=!0,y.visible=!0,A&&!s&&(A.mesh.scale.copy(y.scale),A.setMaskRect(e)),i?.()});let T=null,E=null,D=null;s&&(E=new G(a,o),D=os(wa(s)),T=new K(E,D),T.renderOrder=1,c.add(T));let O=n.title?ns(a,o,.1,i):null;O&&n.title&&(O.setEntries([{text:e,style:n.title}]),c.add(O.mesh));let k=s??g,A=k?Ha({width:s?a:1,height:s?o:1,z:.2,mask:k}):null;A&&(A.mesh.position.x=m.x,A.mesh.position.y=m.y,A.mesh.renderOrder=20,c.add(A.mesh));let j=null,M=null,N=null,P=null;if(n.backImg){let{backImg:e,backLogo:t}=n;N=wa(e,t),P=new G(a,o),M=os(N),j=new K(P,M),j.rotation.y=Math.PI,j.renderOrder=1,c.add(j);let r=P;Ta(e,t).then(e=>{e&&!w&&ss(r,e,a/o)})}let F=e=>{d&&(d.opacity=e),v.opacity=e,D&&(D.opacity=e),O?.setOpacity(e),M&&(M.opacity=e)},I=e=>{let t=e?10:0;l&&(l.renderOrder=t),y.renderOrder=t+.5,T&&(T.renderOrder=t+1),O?.setRenderOrder(t+2),j&&(j.renderOrder=t+1)},ee=e=>{c.rotation.y=Math.PI*(1-e)};return ee(0),{group:c,setOpacity:F,setFront:I,setFlip:ee,setShimmer:(e,t)=>{A&&(A.setVisible(t),t&&A.setProgress(e))},setParallax:(e,t)=>{let n=ae.clamp(e,-r,r),i=ae.clamp(t,-r,r);(n!==S||i!==C)&&(S=n,C=i,y.position.set(m.x+n,m.y+i,-.1))},dispose:()=>{w=!0,u?.dispose(),_.dispose(),E?.dispose(),d?.dispose(),v.dispose(),D?.dispose(),O?.dispose(),A?.dispose(),P?.dispose(),M?.dispose()}}}function ls({count:e,cols:t,cardW:n,cardH:r,gap:i}){let a=Math.ceil(e/t),o=(a*r+(a-1)*i)/2-r/2,s=[];for(let a=0;a<e;a++){let c=Math.floor(a/t),l=a%t,u=Math.min(t,e-c*t),d=-(u*n+(u-1)*i)/2+n/2;s.push({x:d+l*(n+i),y:o-c*(r+i)})}return s}var us={color:qi(`#ff2436`),intensity:.35,opacity:1,size:3,radius:0,feather:.25},ds=`
varying vec2 vPos;
void main() {
	vPos = position.xy; // plane-local position, in rem (the plane is built at rem size)
	gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
}`,fs=`
uniform vec3 uColor;
uniform float uIntensity;
uniform float uOpacity;
uniform vec2 uHalf;    // card half-extent, in rem
uniform float uRadius; // corner radius, in rem
uniform float uShadow; // shadow reach, in rem
varying vec2 vPos;

// Signed distance to a rounded rectangle centred at the origin (ext is the half-extent).
float sdRoundRect(vec2 p, vec2 ext, float r) {
	vec2 d = abs(p) - ext + vec2(r);
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - r;
}

void main() {
	float d = sdRoundRect(vPos, uHalf, uRadius);    // rem; d > 0 is outside the card
	float band = 1.0 - smoothstep(0.0, uShadow, d); // full at the edge, gone by the shadow reach
	gl_FragColor = vec4(uColor * (band * uIntensity * uOpacity), 0.0); // alpha 0: light only, never an opaque box
}`;function ps({width:e,height:t,center:n,z:r}){let i=us.size+us.feather,a=new G(e+2*i,t+2*i),o=Wa(ds,fs,{uColor:{value:new X(us.color)},uIntensity:{value:0},uOpacity:{value:us.opacity},uHalf:{value:new Y(e/2.4,t/2.2)},uRadius:{value:us.radius},uShadow:{value:us.size}}),s=new K(a,o);return s.position.set(n.x,n.y,r),s.renderOrder=-1,s.visible=!1,{mesh:s,setIntensity:e=>{o.uniforms.uIntensity.value=e,s.visible=e>.001},dispose:()=>{a.dispose(),o.dispose()}}}var ms=.45,hs=.9,gs=1.4,_s=.13,vs=2.2,ys=3.45,bs=`
varying vec2 vP;
void main() {
	vP = position.xy;
	gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
}`,xs=`
uniform float uTime;
uniform float uLevel;
uniform float uHover;
uniform vec2 uHalf;      // the outline's half extents (rem)
uniform float uRadius;
uniform float uQuarter;  // a quarter of its perimeter (rem)
uniform vec3 uPale;
uniform vec3 uRed;
varying vec2 vP;
float sdRoundRect(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
// How far round the outline (rem) the point nearest p lies, counter-clockwise from the middle of the
// right side, so the lights run at one even speed along the straight sides and round the corners.
float arcPos(vec2 p) {
	vec2 inner = uHalf - uRadius;
	vec2 q = abs(p);
	float s;
	if (q.x > inner.x && q.y > inner.y) s = inner.y + uRadius * atan(q.y - inner.y, q.x - inner.x);
	else if (q.x - inner.x > q.y - inner.y) s = q.y;
	else s = inner.y + 1.5707963 * uRadius + inner.x - q.x;
	if (p.y >= 0.0) return p.x >= 0.0 ? s : 2.0 * uQuarter - s;
	return p.x < 0.0 ? 2.0 * uQuarter + s : 4.0 * uQuarter - s;
}
void main() {
	float d = sdRoundRect(vP, uHalf, uRadius);   // rem from the outline, > 0 outside
	float w = max(0.06, fwidth(d) * 0.8);          // the line's width, never under a pixel
	if (d < -2.0) discard;                         // under the card
	float P = 4.0 * uQuarter;
	float s = arcPos(vP);
	float run = uTime / ${gs.toFixed(2)} * P;     // how far each light has gone (rem)
	float drawn = 0.0;
	float tail = 0.0;
	float headSpot = 0.0;
	float bloom = 0.0;
	float warm = 0.0;
	for (int k = 0; k < 2; k++) {
		// Clockwise, the second light half a lap on.
		float start = float(k) * 0.5 * P;
		float fromStart = mod(start - s, P);       // how far a light from start runs to reach s
		float shown = 1.0 - smoothstep(run - 0.6, run, fromStart);
		drawn = max(drawn, shown);
		float delta = mod(fromStart - run + 0.5 * P, P) - 0.5 * P; // < 0: the head has passed s by -delta
		float behind = -delta;
		float t = behind >= 0.0 ? exp(-behind / (${_s.toFixed(2)} * P)) : exp(-behind * behind / 0.12);
		tail += t * shown;
		float r2 = behind * behind + d * d;
		headSpot += exp(-r2 / 0.3);
		bloom += exp(-sqrt(r2) / 1.3);
		warm += t * exp(-max(behind, 0.0) / 3.0);
	}
	// The line: thin, its brightness kept when it widens to a pixel.
	float line = exp(-d * d / (w * w)) * 0.06 / w;
	float glow = exp(-abs(d) / 0.9);
	float gain = 1.0 + ${vs.toFixed(2)} * uHover;
	vec3 tailCol = mix(uRed, uPale, 0.55 * min(warm, 1.0));
	vec3 col = uRed * line * 0.32 * drawn + tailCol * line * 1.1 * tail
		+ mix(uRed, uPale, 0.75) * line * headSpot * 1.6
		+ (uRed * glow * (0.05 * drawn + 0.22 * tail) + mix(uRed, uPale, 0.4) * bloom * 0.22) * gain;
	gl_FragColor = vec4(col * uLevel, 0.0);
}`;function Ss({width:e,height:t,pale:n,red:r}){let i=new Y(e/2+ms,t/2+ms),a=i.x+i.y-(2-Math.PI/2)*hs,o=new G(e+ys*2,t+ys*2),s=Wa(bs,xs,{uTime:{value:0},uLevel:{value:0},uHover:{value:0},uHalf:{value:i},uRadius:{value:hs},uQuarter:{value:a},uPale:{value:new X(n)},uRed:{value:new X(r)}}),c=new K(o,s);c.renderOrder=-2,c.frustumCulled=!1,c.visible=!1;let l=0;return{mesh:c,setLevel:e=>{s.uniforms.uLevel.value=e,c.visible=e>.002,c.visible||(l=0)},setHover:e=>{s.uniforms.uHover.value=e},update:e=>{c.visible&&(l+=Math.max(0,e),s.uniforms.uTime.value=l)},dispose:()=>{o.dispose(),s.dispose()}}}var Cs=1/120;function ws(e,t,n,r,i){if(i<=0)return;let a=Math.ceil(i/Cs),o=i/a;for(let i=0;i<a;i++){let i=n*n*(t-e.value)-2*r*n*e.velocity;e.velocity+=i*o,e.value+=e.velocity*o}}function Ts(e,t,n,r){return e+(t-e)*(1-Math.exp(-n*r))}function Es(e,t){return Math.sin(e*61.7+t*12.9)*.5+Math.sin(e*89.3+t*4.1)*.3+Math.sin(e*137.1+t*7.7)*.2}var Ds={color:qi(`#ff3355`),count:90,size:1,radius:18,gravity:26,life:1.1},Os=7,ks=2,As=1,js=.9,Ms=.9,Ns=.8,Ps=.5,Fs=.6,Is=9,Ls=1,Rs=8,zs=Qo([.22,1,.36,1]),Bs={y:1.4,z:7},Vs={omega:6.5,zeta:.82},Hs=.35,Us=4.4,Ws=.018,Gs=.15,Ks={omega:7,zeta:.8},qs=2.6,Js=.9,Ys=3,Xs=8,Zs=qi(`#fff1f3`),Qs=qi(`#ff2e4d`),$s=e=>e*e*(3-2*e);function ec({cards:e,theme:t,cardModel:n,emergeY:r,z:i,depth:a,onFaceShown:o}){let s=new He;s.visible=!1;let c=n.dimensions.width,l=n.dimensions.height,u=As,d=ls({count:e.length,cols:Os,cardW:c,cardH:l,gap:ks}),f=new Q(0,r,i),p=e.map((e,t)=>{let r=cs({title:e.title,artwork:e.mainImg??null,cardModel:n,parallax:Gs*qs});r.setOpacity(0),r.group.position.copy(f),r.group.scale.setScalar(u),s.add(r.group);let a=new Q(f.x+t*Ps,f.y+t*Fs,f.z+t*.02),o=new Q(d[t].x,a.y,i);return{card:r,p0:a,c1:new Q(a.x,a.y,i),c2:new Q(o.x,a.y,i),p3:o,launched:!1,t:0,faceShown:!1,rise:{value:0,velocity:0}}}),m=null,h=new Q,g={value:0,velocity:0},_={value:0,velocity:0},v=null,y=0,b=ps({width:c,height:l,center:f,z:i-.05});s.add(b.mesh);let x=Ss({width:c,height:l,pale:Zs,red:Qs});x.mesh.position.set(f.x,f.y,i-.04),s.add(x.mesh);let S=0,C=Qa({depth:a,config:Ds});C.points.position.z=i-a/2-.05+1,C.points.renderOrder=30,s.add(C.points);let w=new G(c*u*1.2,l*u*1.2),T=new K(w,new q);T.position.copy(f),T.visible=!1,s.add(T);let E=!1,D=0,O=0,k=0,A=0,j=new Q;function M(e,t,n){let r=1-e,i=r*r*r,a=3*r*r*e,o=3*r*e*e,s=e*e*e;n.set(i*t.p0.x+a*t.c1.x+o*t.c2.x+s*t.p3.x,i*t.p0.y+a*t.c1.y+o*t.c2.y+s*t.p3.y,i*t.p0.z+a*t.c1.z+o*t.c2.z+s*t.p3.z)}let N=()=>{E=!0,s.visible=!0},P=()=>E&&D<p.length;return{group:s,hitMesh:T,start:N,launchNext:()=>{if(!P())return null;let e=p.find(e=>!e.launched);return e?(e.launched=!0,e.t=0,D++,C.explode(e.p0.x,e.p0.y),{from:e.p0.clone(),to:e.p3.clone()}):null},hasNext:P,setHover:e=>{k=+!!e},setPointer:e=>{v=e},heroPosition:()=>m?h:null,update:e=>{if(!E)return;y+=e,C.update(e);let t=m?m.rise.value:0;ws(g,v?-.15*v.y*t:0,Ks.omega,Ks.zeta,e),ws(_,v?Gs*v.x*t:0,Ks.omega,Ks.zeta,e),O+=(k-O)*Math.min(1,e*Is);let n=D<p.length;A+=((n?us.intensity:0)-A)*Math.min(1,e*Rs),b.setIntensity(A*(1+Ls*O));let r=n&&y>Js?1:0;S=Ts(S,r,r>S?Ys:Xs,e),x.setLevel(S),x.setHover(O),x.update(e);for(let t of p){if(!t.launched){t.card.setFront(!1),t.card.setFlip(0),t.card.setOpacity(1),t.card.setShimmer(0,!1),t.card.group.position.copy(t.p0),t.card.group.scale.setScalar(u);continue}t.t+=e;let n=t.t/js,r=n>=1?1:zs(n);t.card.setOpacity(1),t.card.setFront(!0);let i=$s(Math.min(1,n/Ns));t.card.setFlip(i),M(r,t,j),!t.faceShown&&i>=.5&&(t.faceShown=!0,m=t,o?.(j.clone())),ws(t.rise,+(n>=Ns),Vs.omega,Vs.zeta,e);let a=t.rise.value,s=Math.sin(2*Math.PI*y/Us)*Hs*Math.min(1,Math.max(0,a));j.y+=Bs.y*a+s,j.z+=Bs.z*a,t.card.group.position.copy(j),t.card.group.scale.setScalar(u+0*r);let c=t===m;t.card.group.rotation.x=c?g.value:0,t.card.group.rotation.z=c?Math.sin(2*Math.PI*y/(Us*1.3)+1)*Ws*a:0,t.card.group.rotation.y+=c?_.value:0,t.card.setParallax(c?-_.value*qs:0,c?g.value*qs:0),c&&h.copy(t.card.group.position);let l=(t.t-js)/Ms;t.card.setShimmer(l,l>=0&&l<=1)}},dispose:()=>{p.forEach(e=>e.card.dispose()),b.dispose(),x.dispose(),C.dispose(),w.dispose(),T.material.dispose()}}}var tc=1600,nc=6,rc=[.07,.1,.17,.24,.28,.3],ic=[.16,.24,.3,.32],ac=4.5,oc=[.4,.85],sc=[.1,.26],cc=16,lc=[.012,.045],uc=[.035,.09],dc=[13,18],fc=0,pc=1,mc=2,hc=3,gc=`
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
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x), mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}
float vnoise1(float x) {
	float i = floor(x);
	float f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(hash11(i), hash11(i + 1.0), f);
}`,_c=`
attribute vec4 aSeg;  // A.xy, B.xy (screen units)
attribute vec4 aArc;  // arc at A, arc at B (along its own branch), main reach at which it starts growing, branch length
attribute vec4 aRib;  // seed, kind (0 main, 1 fork, 2 sub-fork, 3 feeler), side (+1 / -1), growth per unit of main reach
attribute vec4 aWid;  // width scale at A, at B, layer (0 core, 1 glow), feeler life
uniform vec2 uCover;
uniform float uTime;
uniform float uReachPos;
uniform float uReachNeg;
uniform float uForkFull;
uniform float uFeelers;
uniform float uCoreW;
uniform float uGlowW;
uniform float uJitter;
uniform float uLeader;
uniform float uPixel; // one screen pixel, in screen units
varying vec2 vP;
varying vec4 vSeg;
varying vec4 vArcs;  // arc at A, arc at B, visible limit, branch length
varying vec4 vInfo;  // seed, kind, layer, alive
varying vec2 vWid;
${gc}
vec2 crackle(vec2 p) {
	float t = uTime * 7.0;
	return vec2(vnoise(p * 90.0 + vec2(t, 3.1)), vnoise(p * 90.0 + vec2(17.3, -t))) - 0.5;
}
void main() {
	float kind = aRib.y;
	float reach = aRib.z > 0.0 ? uReachPos : uReachNeg;
	float limit = reach;
	float alive = 1.0;
	if (kind > 0.5) {
		float since = reach - aArc.z;
		limit = clamp(since * aRib.w, 0.0, aArc.w);
		if (kind > 2.5) {
			alive = step(0.0, since) * (1.0 - smoothstep(aWid.w * 0.5, aWid.w, since)) * uFeelers;
		} else {
			limit = mix(limit, aArc.w, uForkFull);
			alive = max(step(0.0, since), uForkFull);
		}
	}
	if (limit <= aArc.x || alive < 0.001) {
		gl_Position = vec4(0.0, 0.0, 2.0, 1.0); // clipped away
		vP = vec2(0.0);
		vSeg = vec4(0.0);
		vArcs = vec4(0.0);
		vInfo = vec4(0.0);
		vWid = vec2(0.0);
		return;
	}
	// Keyed on the rest position, so a vertex shared by two segments (or by a fork root) boils as one.
	vec2 A = aSeg.xy + crackle(aSeg.xy) * uJitter;
	vec2 B = aSeg.zw + crackle(aSeg.zw) * uJitter;
	vec2 ab = B - A;
	vec2 t = ab / max(length(ab), 1e-5);
	vec2 n = vec2(-t.y, t.x);
	float wmax = max(aWid.x, aWid.y);
	// Just past where the core / glow fades out (the leader's burning head widens the core by up to 1.7×).
	float hw = aWid.z < 0.5
		? max(uCoreW * wmax * (3.2 + 2.2 * uLeader), uPixel * 3.0) + uPixel
		: max(uGlowW * wmax, uPixel * 1.5) * 4.2;
	vec2 p = mix(A - t * hw, B + t * hw, position.x) + n * (position.y * hw);
	vP = p;
	vSeg = vec4(A, B);
	vArcs = vec4(aArc.x, aArc.y, limit, aArc.w);
	vInfo = vec4(aRib.x, kind, aWid.z, alive);
	vWid = aWid.xy;
	gl_Position = projectionMatrix * modelViewMatrix * vec4(p * uCover.y, 0.0, 1.0);
}`,vc=`
uniform float uTime;
uniform float uLeader;
uniform float uIntensity;
uniform float uForks;
uniform float uHeat;
uniform float uCoreW;
uniform float uGlowW;
uniform float uDissolve;
uniform float uPixel;
uniform vec3 uCoreColor;
uniform vec3 uGlowColor;
varying vec2 vP;
varying vec4 vSeg;
varying vec4 vArcs;
varying vec4 vInfo;
varying vec2 vWid;
${gc}
void main() {
	if (vInfo.w < 0.001) discard;
	// Exact distance to the segment, cut where the leader has got to.
	vec2 A = vSeg.xy;
	float cut = clamp((vArcs.z - vArcs.x) / max(vArcs.y - vArcs.x, 1e-6), 0.0, 1.0);
	vec2 ba = (vSeg.zw - A) * cut;
	vec2 pa = vP - A;
	float h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-12), 0.0, 1.0);
	float dist = length(pa - ba * h);
	float arc = vArcs.x + (vArcs.y - vArcs.x) * cut * h;
	float w = mix(vWid.x, vWid.y, h * cut);
	float seed = vInfo.x;
	float kind = vInfo.y;
	// The burning head of a branch that is still growing (only while the leader crawls).
	float behind = (vArcs.z - arc) / 0.035;
	float head = uLeader * step(vArcs.z, vArcs.w - 0.001) * exp(-behind * behind);
	// Branches are dimmer than the main channels and go out in a random order as uForks falls.
	float lvl = 1.0;
	if (kind > 0.5) {
		float fk = clamp((uForks - hash11(seed * 3.1) * 0.6) / 0.4, 0.0, 1.0);
		lvl = fk * (kind > 2.5 ? 0.75 : (kind > 1.5 ? 0.6 : 0.85));
	}
	// ~30 Hz flicker while the leader crawls: branches blink hard, the main channels shimmer.
	float fl = hash11(seed * 17.0 + floor(uTime * 30.0));
	float flick = kind > 0.5
		? mix(1.0, (0.35 + 0.65 * fl) * step(0.25, fl), uLeader)
		: mix(1.0, 0.82 + 0.18 * fl, uLeader);
	// The final break-up: fragments along the channel go out in a random order.
	float keep = smoothstep(uDissolve - 0.15, uDissolve, vnoise1(arc * 22.0 + seed * 7.0));
	float k = uIntensity * lvl * flick * keep * vInfo.w;
	// Lines thinner than a pixel are drawn a pixel wide at proportionally lower brightness, so thin
	// branch tips stay continuous instead of breaking into dots.
	vec3 col;
	if (vInfo.z < 0.5) {
		float cwTrue = uCoreW * w * (1.0 + 0.7 * head);
		float cw = max(cwTrue, uPixel * 0.75);
		float core = exp(-(dist * dist) / (cw * cw)) * (cwTrue / cw);
		col = mix(uGlowColor, uCoreColor, clamp(uHeat + head, 0.0, 1.0)) * core * (k + head * 1.2 * lvl);
	} else {
		float gwTrue = uGlowW * w;
		float gw = max(gwTrue, uPixel * 1.5);
		float glow = exp(-dist / gw) * (1.0 - smoothstep(3.2 * gw, 4.2 * gw, dist)) * (gwTrue / gw);
		col = uGlowColor * glow * (k + head * 0.8 * lvl) * 0.85;
	}
	gl_FragColor = vec4(col, 0.0);
}`;function yc(e){let t=e>>>0;return()=>{t=t+0x6d2b79f5|0;let e=Math.imul(t^t>>>15,1|t);return e=e+Math.imul(e^e>>>7,61|e)^e,((e^e>>>14)>>>0)/4294967296}}function bc(e,t,n,r,i,a,o){let s=[e,t,n,r];for(let e=0;e<i;e++){let t=a[Math.min(e,a.length-1)],n=[s[0],s[1]];for(let e=0;e+3<s.length;e+=2){let r=s[e],i=s[e+1],a=s[e+2],c=s[e+3],l=(o()+o()-1)*t;n.push((r+a)/2-(c-i)*l,(i+c)/2+(a-r)*l,a,c)}s=n}return Float32Array.from(s)}function xc(e){let t=e.length/2,n=new Float32Array(t);for(let r=1;r<t;r++)n[r]=n[r-1]+Math.hypot(e[2*r]-e[2*r-2],e[2*r+1]-e[2*r-1]);return n}function Sc(e,t,n){let r=e.length/2,i=Math.max(0,t-2),a=Math.min(r-1,t+2);return n.set(e[2*a]-e[2*i],e[2*a+1]-e[2*i+1]).normalize()}function Cc(e,t){let n=dc[0]+Math.floor(e()*(dc[1]-dc[0]+1)),r=[],i=[],a=0,o=0;for(let t=0;t<n;t++){a+=.5+e(),r.push(a);let s=(.5+e())*(.6+.9*t/n);i.push(s),o+=s}let s=new Float32Array(n*2),c=0;for(let e=0;e<n;e++)c+=i[e]/o,s[2*e]=.01+(r[e]-r[0])/(r[n-1]-r[0])*(t-.01),s[2*e+1]=e===n-1?1:c;return s}function wc(e,t){let n=0;for(let r=0;r<e.length;r+=2){let i=e[r];if(t<i)return n;let a=e[r+1],o=Math.min(1,(t-i)/.014);if(o<1)return n+(a-n)*o;n=a}return n}function Tc(e,t){let n=new oe;n.setAttribute(`position`,new Z(new Float32Array([0,-1,0,1,-1,0,1,1,0,0,1,0]),3)),n.setIndex([0,1,2,0,2,3]);let r=new Float32Array(tc*4),i=new Float32Array(tc*4),a=new Float32Array(tc*4),o=new Float32Array(tc*4),s=[[`aSeg`,r],[`aArc`,i],[`aRib`,a],[`aWid`,o]].map(([e,t])=>{let r=new _e(t,4);return r.setUsage(Me),n.setAttribute(e,r),r});n.instanceCount=0;let c=new Ce({uniforms:{uCover:{value:new Y(1,1)},uTime:{value:0},uReachPos:{value:0},uReachNeg:{value:0},uLeader:{value:1},uIntensity:{value:0},uForks:{value:1},uForkFull:{value:0},uFeelers:{value:1},uHeat:{value:1},uCoreW:{value:.003},uGlowW:{value:.01},uDissolve:{value:0},uJitter:{value:0},uPixel:{value:1/1080},uCoreColor:{value:e},uGlowColor:{value:t}},vertexShader:_c,fragmentShader:vc,transparent:!0,depthWrite:!1,blending:5,blendEquation:104,blendSrc:201,blendDst:201,blendEquationAlpha:100,blendSrcAlpha:200,blendDstAlpha:201}),l=new K(n,c);l.frustumCulled=!1,l.visible=!1;let u=new Y,d=new Y(1,0),f=null,p=null,m=new Float32Array([0,1]),h=new Float32Array([0,1]),g=0,_=e=>{let t=e.pts.length/2,n=e.arcs[t-1],s=(t,s,c)=>{if(g>=tc)return;let l=g*4;r[l]=e.pts[2*t],r[l+1]=e.pts[2*t+1],r[l+2]=e.pts[2*s],r[l+3]=e.pts[2*s+1],i[l]=e.arcs[t],i[l+1]=e.arcs[s],i[l+2]=e.forkAt,i[l+3]=n,a[l]=e.seed,a[l+1]=e.kind,a[l+2]=e.side,a[l+3]=e.grow,o[l]=e.w0+(e.w1-e.w0)*(e.arcs[t]/n),o[l+1]=e.w0+(e.w1-e.w0)*(e.arcs[s]/n),o[l+2]=c,o[l+3]=e.life,g++};for(let e=0;e<t-1;e++)s(e,e+1,0);if(e.glowStride>0)for(let n=0;n<t-1;n+=e.glowStride)s(n,Math.min(n+e.glowStride,t-1),1)};return{mesh:l,build:({origin:e,dir:t,lengthPos:r,lengthNeg:i,leaderDuration:a,seed:o})=>{let c=yc(o);u.copy(e),d.copy(t).normalize(),g=0;let l=new Y,v=[];for(let t of[1,-1]){let n=t>0?r:i,a=bc(e.x,e.y,e.x+d.x*t*n,e.y+d.y*t*n,nc,rc,c),o=xc(a),s={pts:a,arcs:o,kind:fc,side:t,forkAt:0,grow:1,life:0,w0:1,w1:.75,glowStride:6,seed:c()*100};t>0?f=s:p=s,v.push(s);let u=a.length/2,m=o[u-1],h=Math.max(2,Math.round(ac*n*(.8+.4*c())));for(let e=0;e<h;e++){let n=Math.floor(u*(.08+.8*((e+c())/h)));Sc(a,n,l);let r=(oc[0]+(oc[1]-oc[0])*c())*(c()<.5?-1:1),i=Math.cos(r),s=Math.sin(r),d=l.x*i-l.y*s,f=l.x*s+l.y*i,p=m*(sc[0]+(sc[1]-sc[0])*c())*(1-.4*n/u),g=a[2*n],_=a[2*n+1],y=bc(g,_,g+d*p,_+f*p,4,ic,c),b={pts:y,arcs:xc(y),kind:pc,side:t,forkAt:o[n],grow:.9+.7*c(),life:0,w0:.7,w1:.2,glowStride:6,seed:c()*100};v.push(b);let x=Math.floor(c()*3);for(let e=0;e<x;e++){let e=3+Math.floor(c()*9);Sc(y,e,l);let n=(.35+.45*c())*(c()<.5?-1:1),r=Math.cos(n),i=Math.sin(n),a=p*(.25+.3*c()),o=y[2*e],s=y[2*e+1],u=bc(o,s,o+(l.x*r-l.y*i)*a,s+(l.x*i+l.y*r)*a,3,ic,c);v.push({pts:u,arcs:xc(u),kind:mc,side:t,forkAt:b.forkAt+b.arcs[e]/b.grow,grow:1.2+.8*c(),life:0,w0:.45,w1:.15,glowStride:0,seed:c()*100})}}let g=Math.round(cc*n);for(let e=0;e<g;e++){let e=1+Math.floor(c()*(u-2));Sc(a,e,l);let n=(.6+.8*c())*(c()<.5?-1:1),r=Math.cos(n),i=Math.sin(n),s=lc[0]+(lc[1]-lc[0])*c(),d=a[2*e],f=a[2*e+1],p=bc(d,f,d+(l.x*r-l.y*i)*s,f+(l.x*i+l.y*r)*s,2,ic,c);v.push({pts:p,arcs:xc(p),kind:hc,side:t,forkAt:o[e],grow:4,life:uc[0]+(uc[1]-uc[0])*c(),w0:.5,w1:.2,glowStride:0,seed:c()*100})}}for(let e of v)_(e);n.instanceCount=g;for(let e of s)e.clearUpdateRanges(),e.addUpdateRange(0,g*4),e.needsUpdate=!0;m=Cc(c,a),h=Cc(c,a)},reachAt:e=>({pos:wc(m,e),neg:wc(h,e)}),tipAlong:(e,t)=>{let n=e>0?f:p;if(!n)return 0;let r=n.arcs.length,i=Math.max(0,Math.min(1,t))*n.arcs[r-1],a=0;for(;a<r-2&&n.arcs[a+1]<i;)a++;let o=n.arcs[a],s=n.arcs[a+1],c=s>o?(i-o)/(s-o):0,l=n.pts[2*a]+(n.pts[2*a+2]-n.pts[2*a])*c,m=n.pts[2*a+1]+(n.pts[2*a+3]-n.pts[2*a+1])*c;return Math.max(0,((l-u.x)*d.x+(m-u.y)*d.y)*e)},setState:e=>{let t=c.uniforms,n=f?f.arcs[f.arcs.length-1]:0,r=p?p.arcs[p.arcs.length-1]:0;t.uTime.value=e.time,t.uReachPos.value=e.reachPos>=1?n+1:e.reachPos*n,t.uReachNeg.value=e.reachNeg>=1?r+1:e.reachNeg*r,t.uLeader.value=e.leader,t.uIntensity.value=e.intensity,t.uForks.value=e.forks,t.uForkFull.value=e.forkFull,t.uFeelers.value=e.feelers,t.uHeat.value=e.heat,t.uCoreW.value=e.coreW,t.uGlowW.value=e.glowW,t.uDissolve.value=e.dissolve,t.uJitter.value=e.jitter},setCover:(e,t,n)=>{c.uniforms.uCover.value.set(e,t),c.uniforms.uPixel.value=1/Math.max(1,n)},dispose:()=>{n.dispose(),c.dispose()}}}var Ec=1,Dc=-3.1,Oc=-3,kc=-3,Ac=-2.6,jc=-2.5,Mc=-2.4,Nc=1.04,Pc=.44,Fc=.46,Ic=[{at:0,peak:1.6,flash:.8,shake:1},{at:.12,peak:.9,flash:.32,shake:.35},{at:.25,peak:.55,flash:.18,shake:.18}],Lc=.05,Rc=.03,zc=.08,Bc=.3,Vc=.7,Hc=[.06,.4],Uc=.4,Wc=.9,Gc=1.5,Kc=.5,qc=.02,Jc=.3,Yc=.5,Xc=[.6,1.5],Zc=.72,Qc=.12,$c=.3,el=.06,tl=10,nl=.6,rl=.85,il=.4,al=.0022,ol=.0045,sl=.003,cl=.0018,ll=.007,ul=.016,dl=.011,fl=.006,pl=.35,ml=.0035,hl=.0018,gl=.06,_l=.03,vl=.05,yl=.1,bl=.012,xl=.3,Sl=.35,Cl=8,wl=.004,Tl=.4,El=.75,Dl=.15,Ol=.9,kl=1e9,Al=.8,jl=1,Ml=3,Nl=.22,Pl=[.5,.3],Fl=.35,Il=.25,Ll=.75,Rl=4,zl=64,Bl=.15,Vl=.2,Hl=.25,Ul=.3,Wl=3,Gl=new X(1,1,1),Kl=e=>e<0?0:e>1?1:e,ql=(e,t,n)=>e+(t-e)*n,Jl=(e,t,n)=>{let r=Kl((n-e)/(t-e));return r*r*(3-2*r)},Yl=e=>Number.isInteger(e)?`${e}.0`:`${e}`,Xl=`
varying vec2 vUv;
void main() {
	vUv = uv;
	gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
}`,Zl=`
float hash21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}`,Ql=`
uniform float uIntensity;
uniform float uAspect;
uniform vec2 uCenter;
uniform vec3 uColor;
varying vec2 vUv;
void main() {
	vec2 p = (vUv - 0.5) * vec2(uAspect, 1.0) - uCenter;
	float c = 0.75 + 0.25 * exp(-dot(p, p) * 3.0);
	gl_FragColor = vec4(uColor * uIntensity * c, 0.0);
}`,$l=`
uniform vec2 uCover;    // viewport size (rem) at the glow's Z
uniform vec2 uDir;      // unit bolt direction
uniform vec2 uOrigin;   // the tear point (screen units)
uniform vec2 uSpan;     // reach along -dir (x) and +dir (y) from the origin
uniform float uBand;    // half-width of the band across the line (screen units)
varying vec2 vSQ;       // (along, across) relative to the origin
void main() {
	vec2 n = vec2(-uDir.y, uDir.x);
	float s = mix(-uSpan.x - uBand, uSpan.y + uBand, position.x + 0.5);
	float q = position.y * 2.0 * uBand;
	vSQ = vec2(s, q);
	vec2 p = uOrigin + uDir * s + n * q;
	gl_Position = projectionMatrix * modelViewMatrix * vec4(p * uCover.y, 0.0, 1.0);
}`,eu=`
uniform float uTime;
uniform float uIntensity;
uniform float uGlowW;
uniform float uHot;     // flare at the tear point
uniform float uBand;
uniform vec2 uSpan;
uniform vec3 uCoreColor;
uniform vec3 uGlowColor;
varying vec2 vSQ;
${Zl}
void main() {
	float s = vSQ.x;
	float d = abs(vSQ.y);
	float reach = s >= 0.0 ? uSpan.y : uSpan.x;
	float ends = 1.0 - smoothstep(reach * 0.7, reach + 0.02, abs(s));
	float glow = exp(-d / uGlowW) * 0.6;
	float wide = exp(-d / (uGlowW * 3.0)) * 0.12 * (1.0 - smoothstep(uBand * 0.7, uBand, d));
	float flick = 0.9 + 0.1 * vnoise(vec2(s * 3.0 - uTime * 1.5, uTime * 0.3));
	float hot = exp(-(s * s) / 0.012 - (d * d) / 0.004) * uHot;
	vec3 col = uGlowColor * (glow + wide) * ends * flick * uIntensity + mix(uGlowColor, uCoreColor, 0.7) * hot;
	gl_FragColor = vec4(col, 0.0);
}`,tu=`
#define SWEEPS ${Wl}
uniform float uAspect;
uniform float uTime;
uniform float uIntensity;
uniform vec4 uSweepA[SWEEPS]; // t0 (< 0 = idle), duration, intensity, from
uniform vec4 uSweepB[SWEEPS]; // n.x, n.y, to, unused
uniform vec3 uCoreColor;
uniform vec3 uGlowColor;
varying vec2 vUv;
void main() {
	vec2 p = (vUv - 0.5) * vec2(uAspect, 1.0);
	vec3 col = vec3(0.0);
	for (int i = 0; i < SWEEPS; i++) {
		vec4 A = uSweepA[i];
		vec4 B = uSweepB[i];
		float age = uTime - A.x;
		if (A.x < 0.0 || age < 0.0 || age > A.y) continue;
		float a = age / A.y;
		float ea = 1.0 - (1.0 - a) * (1.0 - a);
		float q0 = mix(A.w, B.z, ea);
		float sgn = sign(B.z - A.w);
		float e = (dot(p, B.xy) - q0) * sgn;
		float band = e >= 0.0 ? exp(-e / 0.012) : exp(e / 0.09);
		float env = 1.0 - smoothstep(0.55, 1.0, a);
		col += mix(uGlowColor, uCoreColor, band * band) * band * env * A.z;
	}
	gl_FragColor = vec4(col * uIntensity, 0.0);
}`,nu=`
#define STARS ${Cl}
attribute float aSlot;       // 0..STARS-1 burst slots, STARS..STARS+1 idle slots
uniform float uTime;
uniform int uCount;
uniform float uSpeed;        // base racing speed (screen units / s)
uniform float uWidth;        // base core half-width (screen units)
uniform float uLength;       // base tail length (screen units)
uniform float uShimmer;      // chance (0..1) that a shot shimmers
uniform float uBurstEnd;     // stream clock at which the burst rhythm ends (huge while it lasts)
uniform float uIdleInterval; // seconds between idle lines
uniform float uReachS;       // half travel along the flight direction (spawn / despawn, off-screen)
uniform float uReachQ;       // half spread of the lanes across the flight direction
uniform vec2 uDir;           // unit flight direction
uniform vec2 uCover;         // viewport size (rem) at the stream's Z
uniform vec3 uColors[4];
uniform int uColorCount;
varying vec2 vSQ;            // this fragment's (along, across) screen coordinates
varying vec4 vShot;          // lane, head, tail length, core half-width
varying vec3 vColor;
varying vec3 vMisc;          // flight progress 0..1, shimmer flag, burst flag
float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}
vec3 palette(float h) {
	int ci = int(floor(h * float(uColorCount)));
	vec3 c = uColors[0];
	if (ci == 1) c = uColors[1];
	if (ci == 2) c = uColors[2];
	if (ci == 3) c = uColors[3];
	return c;
}
void main() {
	int slot = int(aSlot + 0.5);
	float count = float(uCount);
	float flightBase = 2.0 * uReachS / uSpeed;
	bool burst = slot < STARS;
	float a = -1.0;
	float lane = 0.0;
	float len = 0.0;
	float w = 0.0;
	float hCol = 0.0;
	float hShim = 1.0;
	if (burst) {
		if (slot < uCount) {
			float fi = float(slot);
			float gapMax = fi < ceil(count * 0.5) ? ${Yl(Dl)} : ${Yl(Ol)};
			float period = flightBase * 1.05 + gapMax;
			float phase = hash11(fi + 3.7) * period;
			float tt = uTime + phase;
			float k = floor(tt / period);
			float tau = tt - k * period;
			float seed = fi * 97.0 + k * 13.0;
			float gap = hash11(seed + 1.0) * gapMax;
			// A shot that would fire after the burst never happens; one already in flight finishes.
			if (k * period + gap - phase < uBurstEnd) {
				float flight = flightBase / mix(0.85, 1.25, hash11(seed + 5.0));
				a = (tau - gap) / flight;
				float band = mod(fi + k, count);
				lane = mix(-uReachQ, uReachQ, (band + 0.15 + 0.7 * hash11(seed + 2.0)) / count);
				len = uLength * mix(0.6, 1.5, hash11(seed + 4.0));
				float hW = hash11(seed + 3.0);
				w = uWidth * mix(0.35, 2.5, hW * hW);          // hairlines are common, fat streaks rare
				hCol = hash11(seed + 6.0);
				hShim = hash11(seed + 7.0);
			}
		}
	} else {
		// Idle: one line every uIdleInterval, two alternating slots; the clock starts at the burst end.
		float fj = float(slot - STARS);
		float period = 2.0 * uIdleInterval;
		float tt = uTime - uBurstEnd - fj * uIdleInterval;
		if (tt >= 0.0) {
			float k = floor(tt / period);
			float tau = tt - k * period;
			float seed = 1000.0 + fj * 97.0 + k * 13.0;
			float flight = flightBase / mix(0.85, 1.25, hash11(seed + 5.0));
			a = tau / flight;
			float band = mod(fj + k, count);
			lane = mix(-uReachQ, uReachQ, (band + 0.15 + 0.7 * hash11(seed + 2.0)) / count);
			len = uLength * mix(0.8, 1.6, hash11(seed + 4.0));
			w = uWidth * mix(0.5, 1.4, hash11(seed + 3.0));
			hCol = hash11(seed + 6.0);
			hShim = hash11(seed + 7.0);
		}
	}
	if (a < 0.0 || a > 1.0) {
		gl_Position = vec4(0.0, 0.0, 2.0, 1.0);     // nothing in flight: clipped away
		vSQ = vec2(0.0);
		vShot = vec4(0.0);
		vColor = vec3(0.0);
		vMisc = vec3(0.0);
		return;
	}
	float head = mix(-uReachS, uReachS, a);
	// Quad: from just past the tail end to just ahead of the head, a few core widths to each side.
	float s0 = head - len - 0.02;
	float s1 = head + 0.05;
	float halfAcross = w * 6.0 + 0.005;
	vec2 n = vec2(-uDir.y, uDir.x);
	float s = mix(s0, s1, position.x);
	float q = lane + position.y * 2.0 * halfAcross;
	vSQ = vec2(s, q);
	vShot = vec4(lane, head, len, w);
	vColor = palette(hCol);
	vMisc = vec3(a, hShim < uShimmer ? 1.0 : 0.0, burst ? 1.0 : 0.0);
	vec2 sp = uDir * s + n * q;
	gl_Position = projectionMatrix * modelViewMatrix * vec4(sp * uCover.y, 0.0, 1.0);
}`,ru=`
uniform float uTime;
uniform float uIntensity;
varying vec2 vSQ;
varying vec4 vShot;
varying vec3 vColor;
varying vec3 vMisc;
void main() {
	float s = vSQ.x;
	float lane = vShot.x;
	float head = vShot.y;
	float len = vShot.z;
	float w = vShot.w;
	float a = vMisc.x;
	float d = abs(vSQ.y - lane);
	float along = head - s;                           // 0 at the head, +len at the end of the tail
	if (along < -0.04 || along > len) discard;
	float across = exp(-(d * d) / (w * w)) + 0.3 * exp(-d / (w * 3.0));
	float fade = smoothstep(0.0, 0.06, a) * (1.0 - smoothstep(0.94, 1.0, a));
	vec3 c = vColor;
	float body;
	if (vMisc.z > 0.5) {
		float headGlow = exp(-(along * along) / 0.0006);
		body = pow(clamp(1.0 - along / len, 0.0, 1.0), 2.2) + headGlow * 0.9;
		c = mix(c, vec3(1.0), headGlow * 0.5);       // a pale head
	} else {
		body = smoothstep(0.0, len * 0.2, along) * (1.0 - smoothstep(len * 0.8, len, along));
	}
	float shimAmp = vMisc.z > 0.5 ? 0.55 : 0.4;
	float shim = vMisc.y > 0.5 ? 1.0 + shimAmp * sin(s * 90.0 + uTime * 30.0) * sin(s * 41.0 - uTime * 17.0) : 1.0;
	gl_FragColor = vec4(c * body * across * fade * shim * uIntensity, 0.0);
}`,iu=`
#define SLOTS ${Rl}
attribute vec4 aSeed;
attribute float aSlot;
uniform float uTime;
uniform vec2 uCover;        // viewport size (rem) at the lines' Z
uniform vec2 uSeamDir;      // unit rift direction
uniform vec2 uSeamOrigin;   // a point of the rift line (the tear point)
uniform vec2 uSeamSpan;     // how far the rift runs along -dir (x) / +dir (y) from that point
uniform vec4 uBurstA[SLOTS]; // t0 (< 0 = idle), kind (1 seam, 2 point, 3 ambient), side (±1, 0 = both), spread (rad)
uniform vec4 uBurstO[SLOTS]; // point bursts: origin.xy, unit dir.xy
varying float vU;
varying float vV;
varying float vAlpha;
vec2 rot(vec2 v, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec2(c * v.x - s * v.y, s * v.x + c * v.y);
}
void main() {
	vec4 A = vec4(-1.0, 0.0, 0.0, 0.0);
	vec4 O = vec4(0.0);
	int slot = int(aSlot + 0.5);
	for (int i = 0; i < SLOTS; i++) {
		if (i == slot) {
			A = uBurstA[i];
			O = uBurstO[i];
		}
	}
	bool ambient = A.y > 2.5;
	bool point = A.y > 1.5 && !ambient;
	float depth = aSeed.w;
	float life = mix(1.0, 0.65, depth);
	float age = uTime - A.x - aSeed.x * ${Yl(Bl)};
	if (ambient) {
		float period = life * 4.0;
		age = fract((uTime - A.x) / period + aSeed.x) * period;
	}
	if (A.x < 0.0 || age < 0.0 || age > life) {
		gl_Position = vec4(0.0, 0.0, 2.0, 1.0); // clipped away
		vU = 0.0;
		vV = 0.0;
		vAlpha = 0.0;
		return;
	}
	float jitter = (fract(aSeed.z * 7.31) - 0.5) * 2.0;
	vec2 start;
	vec2 dir;
	if (point) {
		vec2 perp = vec2(-O.w, O.z);
		start = O.xy + perp * (aSeed.y - 0.5) * 0.06 + O.zw * aSeed.z * 0.04;
		dir = rot(O.zw, jitter * A.w);
	} else {
		vec2 n = vec2(-uSeamDir.y, uSeamDir.x);
		float s = mix(-uSeamSpan.x, uSeamSpan.y, aSeed.y);
		float side = A.z != 0.0 ? A.z : (aSeed.z < 0.5 ? -1.0 : 1.0);
		start = uSeamOrigin + uSeamDir * s + n * side * 0.015;
		dir = rot(normalize(n * side + uSeamDir * s * 0.45), jitter * A.w);
	}
	float vmax = mix(0.8, 2.4, depth) * (0.8 + 0.4 * fract(aSeed.y * 5.17));
	if (ambient) vmax *= 0.35;
	float accel = 0.18;
	float prog = age < accel ? 0.5 * vmax * age * age / accel : 0.5 * vmax * accel + vmax * (age - accel);
	float vel = min(age / accel, 1.0);
	vec2 head = start + dir * prog;
	float len = mix(0.05, 0.18, depth) * (0.25 + 0.75 * vel);
	if (ambient) len *= 0.5;
	float width = mix(0.0022, 0.0045, depth);
	vec2 perp2 = vec2(-dir.y, dir.x);
	vec2 sp = head - dir * len * (1.0 - position.x) + perp2 * position.y * width;
	vec3 wp = vec3(sp * uCover.y, 0.0);
	gl_Position = projectionMatrix * modelViewMatrix * vec4(wp, 1.0);
	vU = position.x;
	vV = position.y;
	float fadeIn = smoothstep(0.0, 0.05, age);
	float fadeOut = 1.0 - smoothstep(life * 0.55, life, age);
	vAlpha = fadeIn * fadeOut * mix(0.4, 1.0, depth) * (ambient ? ${Yl(Ul)} : 1.0);
}`,au=`
uniform float uIntensity;
uniform vec3 uCoreColor;
uniform vec3 uGlowColor;
uniform vec3 uTailColor;
varying float vU;
varying float vV;
varying float vAlpha;
void main() {
	if (vAlpha <= 0.0) discard;
	float body = pow(vU, 2.0);
	float edge = 1.0 - smoothstep(0.15, 0.5, abs(vV));
	vec3 col = mix(uTailColor, mix(uGlowColor, uCoreColor, pow(vU, 6.0)), pow(vU, 1.5));
	gl_FragColor = vec4(col * body * edge * vAlpha * uIntensity, 0.0);
}`;function ou(e,t,n){let r=new K(new G(1,1),e);return r.position.z=t,r.renderOrder=n,r.frustumCulled=!1,r}function su(e,t,n,r){let i=n/2+r,a=.5+r,o=t.x>1e-6?(i-e.x)/t.x:t.x<-1e-6?(-i-e.x)/t.x:1/0,s=t.y>1e-6?(a-e.y)/t.y:t.y<-1e-6?(-a-e.y)/t.y:1/0;return Math.max(.05,Math.min(o,s))}function cu(e,t={}){let n=new He;n.visible=!1;let r=e.angle*Math.PI/180,i=new Y(Math.cos(r),Math.sin(r)),a=i.clone().negate(),o=new Y(-i.y,i.x),s=new X(e.seam.coreColor),c=new X(e.seam.glowColor),l=new X(e.flashColor),u=e.stream.colors.slice(0,4).map(e=>new X(e));for(u.length===0&&u.push(c.clone());u.length<4;)u.push(u[u.length-1].clone());let d=Wa(nu,ru,{uTime:{value:0},uIntensity:{value:0},uCount:{value:Math.max(1,Math.min(Cl,Math.round(e.stream.count)))},uSpeed:{value:Math.max(.05,e.stream.speed)},uWidth:{value:wl*Math.max(.05,e.stream.width)},uLength:{value:Tl*Math.max(.05,e.stream.length)},uShimmer:{value:Kl(e.stream.shimmer)},uBurstEnd:{value:kl},uIdleInterval:{value:Math.max(.2,e.stream.idleInterval)},uReachS:{value:1},uReachQ:{value:1},uDir:{value:i},uCover:{value:new Y(1,1)},uColors:{value:u},uColorCount:{value:Math.min(4,Math.max(1,e.stream.colors.length))}}),f=new oe;f.setAttribute(`position`,new Z(new Float32Array([0,-.5,0,1,-.5,0,1,.5,0,0,.5,0]),3)),f.setIndex([0,1,2,0,2,3]),f.setAttribute(`aSlot`,new _e(Float32Array.from({length:10},(e,t)=>t),1)),f.instanceCount=10;let p=new K(f,d);p.position.z=Dc,p.renderOrder=-22,p.frustumCulled=!1,p.visible=!1,n.add(p);let m=Tc(s,c);m.mesh.position.z=Oc,m.mesh.renderOrder=-20,n.add(m.mesh);let h=Wa($l,eu,{uTime:{value:0},uIntensity:{value:0},uGlowW:{value:_l},uHot:{value:0},uSpan:{value:new Y(0,0)},uBand:{value:.1},uDir:{value:i},uOrigin:{value:new Y(0,0)},uCover:{value:new Y(1,1)},uCoreColor:{value:s.clone()},uGlowColor:{value:c}}),g=new K(new G(1,1),h);g.position.z=kc,g.renderOrder=-19,g.frustumCulled=!1,g.visible=!1,n.add(g);let _=new oe;_.setAttribute(`position`,new Z(new Float32Array([0,-.5,0,1,-.5,0,1,.5,0,0,.5,0]),3)),_.setIndex([0,1,2,0,2,3]);let v=new Float32Array(1024),y=new Float32Array(256);for(let e=0;e<256;e++)v[e*4+0]=Math.random(),v[e*4+1]=Math.random(),v[e*4+2]=Math.random(),v[e*4+3]=Math.random(),y[e]=Math.floor(e/zl);_.setAttribute(`aSeed`,new _e(v,4)),_.setAttribute(`aSlot`,new _e(y,1)),_.instanceCount=256;let b=Array.from({length:Rl},()=>new Re(-1,0,0,0)),x=Array.from({length:Rl},()=>new Re(0,0,0,0)),S=Wa(iu,au,{uTime:{value:0},uIntensity:{value:0},uCover:{value:new Y(1,1)},uSeamDir:{value:i},uSeamOrigin:{value:new Y(0,0)},uSeamSpan:{value:new Y(1,1)},uBurstA:{value:b},uBurstO:{value:x},uCoreColor:{value:new X(e.warpLines.headColor)},uGlowColor:{value:new X(e.warpLines.bodyColor)},uTailColor:{value:new X(e.warpLines.tailColor)}}),C=new K(_,S);C.position.z=Ac,C.renderOrder=-18,C.frustumCulled=!1,C.visible=!1,n.add(C);let w=Array.from({length:Wl},()=>new Re(-1,1,0,0)),T=Array.from({length:Wl},()=>new Re(0,1,0,0)),E=Wa(Xl,tu,{uAspect:{value:1},uTime:{value:0},uIntensity:{value:0},uSweepA:{value:w},uSweepB:{value:T},uCoreColor:{value:new X(e.sweeps.coreColor)},uGlowColor:{value:new X(e.sweeps.color)}}),D=ou(E,jc,-17);D.visible=!1,n.add(D);let O=Wa(Xl,Ql,{uIntensity:{value:0},uAspect:{value:1},uCenter:{value:new Y(0,0)},uColor:{value:l}}),k=ou(O,Mc,-16);k.visible=!1,n.add(k);let A=!1,j=!1,M=0,N=0,P=0,F=0,I=0,ee=0,L=16/9,R=new Y,te=1,z=1,B=1,V=[],H=(e,t)=>{V.push({at:M+e,fire:t}),V.sort((e,t)=>e.at-t.at)},U=Array.from({length:Rl},()=>-1/0),ne=0,re=(e,t,n,r,i)=>{let a=0;for(let e=1;e<3;e++)U[e]<U[a]&&(a=e);U[a]=N,b[a].set(N,e,t,n),r&&i&&x[a].set(r.x,r.y,i.x,i.y)},W=()=>{b[3].set(N,3,0,Vl)},ie=-1,ae=(e,t,n,r,i)=>{let a=ne;ne=(ne+1)%Wl,w[a].set(N,i,r,t),T[a].set(e.x,e.y,n,0),ie=Math.max(ie,N+i)},se=()=>{te=su(R,i,L,gl),z=su(R,a,L,gl),S.uniforms.uSeamOrigin.value.copy(R),S.uniforms.uSeamSpan.value.set(z,te),h.uniforms.uOrigin.value.copy(R),O.uniforms.uCenter.value.copy(R)},ce=(t,n,r,a)=>{L=n>0?t/n:1;let s=e=>{let i=(r-e)/r;return[t*i,n*i]};for(let[e,t,n]of[[D,E,jc],[k,O,Mc]]){let[r,i]=s(n);e.scale.set(r*Nc,i*Nc,1),t.uniforms.uAspect&&(t.uniforms.uAspect.value=L)}for(let[e,t]of[[S,Ac],[d,Dc],[h,kc]]){let[n,r]=s(t);e.uniforms.uCover.value.set(n,r)}let[c,l]=s(Oc);m.setCover(c,l,a);let u=.5*(L*Math.abs(i.x)+Math.abs(i.y)),f=.5*(L*Math.abs(o.x)+Math.abs(o.y));B=f*1.15,d.uniforms.uReachS.value=u+Tl*Math.max(.05,e.stream.length)*1.2,d.uniforms.uReachQ.value=f*El,se()},le=()=>{j=!0,t.onStrike?.(),H(qc,()=>{re(1,0,Vl),re(1,0,Vl)});let e=R.dot(o);H(Jc,()=>ae(o,e,B,Pl[0],Nl)),H(Yc,()=>ae(o,e,-B,Pl[1],Nl))},ue=e=>{A=!0,j=!1,F=0,M=0,R.set(e.x,e.y),se(),m.build({origin:R,dir:i,lengthPos:te,lengthNeg:z,leaderDuration:Pc,seed:Math.floor(Math.random()*0x7fffffff)}),P=Qc,H(Fc,le)},de=()=>{P=Math.max(P,$c),I=Math.max(I,Al),ae(o,R.dot(o),B,Fl,Nl*1.4),W()},fe=new Y,pe=new Y,me=e=>{pe.set(e?.from.x??0,e?.from.y??0);let t=!1;e&&Math.hypot(e.dir.x,e.dir.y)>.001?(fe.set(e.dir.x,e.dir.y).normalize(),t=!0):fe.copy(o),t&&re(2,0,Hl,pe,fe),P=Math.max(P,el),I=Math.max(I,jl);let n=fe.clone(),r=pe.dot(n);H(Zc,()=>ae(n,r,r+Ll,Il,Nl))},q=e=>{let t=0,n=0;for(let r of Ic){let i=e-r.at;i>=0?t+=r.peak*Math.exp(-i/Lc):r.at>0&&i>-.03&&(n=Math.max(n,1+i/Rc))}return{spike:t,dip:n}};return{group:n,setViewport:ce,start:ue,reveal:de,flip:me,update:r=>{if(N+=r,n.visible=A,!A)return;for(M+=r;V.length&&V[0].at<=M;)V.shift()?.fire();P*=Math.exp(-r*tl),I*=Math.exp(-r*Ml),ee+=r*(1+1.5*I);let i=M,a=i-Fc,o=Ec*e.intensity;for(;j&&F<Ic.length&&a>=Ic[F].at;){let e=Ic[F++];P=Math.max(P,e.flash),t.onShake?.(e.shake)}k.visible=P>.002,O.uniforms.uIntensity.value=P*o;let{pos:c,neg:l}=m.reachAt(Math.min(i,Pc)),u=+!j,{spike:f,dip:_}=q(a),v=Jl(0,Uc,a),y=Jl(Uc,Wc,a),b=Jl(Wc,Gc,a),x=Jl(Bc,Vc,a);if(m.mesh.visible=b<1,m.mesh.visible){let e=j?Math.exp(-Math.max(0,a)/.12):0;m.setState({time:N,reachPos:j?1:c,reachNeg:j?1:l,leader:u,intensity:(j?ql(rl,il,y)*(1-.8*_)+f:nl)*o,forks:j?1-Jl(Hc[0],Hc[1],a):1,forkFull:+!!j,feelers:+!j,heat:j?ql(1,pl,x):.75,coreW:j?ql(ql(sl,ol,e),cl,y):al,glowW:j?ql(ql(dl,ul,e),fl,y):ll,dissolve:b*1.15,jitter:j?hl:ml})}if(g.visible=b<1,g.visible){h.uniforms.uSpan.value.set(j?z:m.tipAlong(-1,l),j?te:m.tipAlong(1,c)),h.uniforms.uTime.value=N;let e=j?ql(ql(vl,yl,v),bl,y):_l;h.uniforms.uGlowW.value=e;let t=Jl(0,zc,i),n=j?1.4*(1-Jl(0,Kc,a))+.4*f:t*(.7+.15*Math.sin(N*60));h.uniforms.uHot.value=n*o,h.uniforms.uBand.value=Math.max(e*9+.01,n>.02?.13:0);let r=j?ql(1,Sl,y)*(1-.6*_)+.5*f:xl;h.uniforms.uIntensity.value=r*(1-b)*o,h.uniforms.uCoreColor.value.copy(Gl).lerp(s,x)}a>=e.stream.burstDuration&&d.uniforms.uBurstEnd.value===kl&&(d.uniforms.uBurstEnd.value=ee);let w=Jl(Xc[0],Xc[1],a);p.visible=w>.001,d.uniforms.uTime.value=ee,d.uniforms.uIntensity.value=w*(1+.6*I)*e.stream.intensity*o,C.visible=j,S.uniforms.uTime.value=N,S.uniforms.uIntensity.value=o,D.visible=N<ie,E.uniforms.uTime.value=N,E.uniforms.uIntensity.value=o},dispose:()=>{for(let e of[g,D,k])e.geometry.dispose();for(let e of[d,h,S,E,O])e.dispose();m.dispose(),_.dispose(),f.dispose()}}}var lu=`
vec3 snoisePermute(vec3 x) {
	return mod(((x * 34.0) + 1.0) * x, 289.0);
}
float snoise(vec2 v) {
	const vec4 C = vec4(0.211324865405187, 0.366025403784439, -0.577350269189626, 0.024390243902439);
	vec2 i = floor(v + dot(v, C.yy));
	vec2 x0 = v - i + dot(i, C.xx);
	vec2 i1 = x0.x > x0.y ? vec2(1.0, 0.0) : vec2(0.0, 1.0);
	vec4 x12 = x0.xyxy + C.xxzz;
	x12.xy -= i1;
	i = mod(i, 289.0);
	vec3 p = snoisePermute(snoisePermute(i.y + vec3(0.0, i1.y, 1.0)) + i.x + vec3(0.0, i1.x, 1.0));
	vec3 m = max(0.5 - vec3(dot(x0, x0), dot(x12.xy, x12.xy), dot(x12.zw, x12.zw)), 0.0);
	m = m * m;
	m = m * m;
	vec3 x = 2.0 * fract(p * C.www) - 1.0;
	vec3 hh = abs(x) - 0.5;
	vec3 ox = floor(x + 0.5);
	vec3 a0 = x - ox;
	m *= 1.79284291400159 - 0.85373472095314 * (a0 * a0 + hh * hh);
	vec3 g;
	g.x = a0.x * x0.x + hh.x * x0.y;
	g.yz = a0.yz * x12.xz + hh.yz * x12.yw;
	return 130.0 * dot(m, g);
}
`;function uu(){return{uTime:{value:0},uLights:{value:Array.from({length:4},()=>new Re(0,0,0,1))},uLightI:{value:Array.from({length:4},()=>new Y(0,0))},uLightS:{value:Array.from({length:4},()=>new Y(1,1))},uRipA:{value:Array.from({length:6},()=>new Re(0,0,-1,0))},uRipB:{value:Array.from({length:6},()=>new Re(0,1,1,0))}}}var du=`
#define STAGE_LIGHTS 4
#define STAGE_RIPPLES 6
uniform float uTime;
uniform vec4 uLights[STAGE_LIGHTS];
uniform vec2 uLightI[STAGE_LIGHTS];
uniform vec2 uLightS[STAGE_LIGHTS];
uniform vec4 uRipA[STAGE_RIPPLES];
uniform vec4 uRipB[STAGE_RIPPLES];
`,fu=-6,pu=1.06,mu=16,hu=4,gu=`
varying vec2 vUv;
void main() {
	vUv = uv;
	gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
}`,_u=`
${du}
uniform vec4 uView;        // visible width, height (rem at z = 0), cover margin, contour density
uniform vec2 uParallax;    // rem
uniform vec4 uReveal;      // centre x, y (rem), start (stage clock; < 0 = not yet), duration (s)
uniform vec2 uRevealR;     // radius the front starts at, radius it runs to (rem)
uniform float uHaze;
uniform float uIntensity;
uniform vec3 uDeep;
uniform vec3 uRed;
uniform vec3 uPale;
varying vec2 vUv;
${lu}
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
// Line tones at an even brightness, cycling deep red -> red -> pink -> pale -> red; brightness is
// applied separately, so a tone change never makes a line jump out.
vec3 hueOf(vec3 c) {
	return c / max(c.r, 1e-3);
}
vec3 tone(float x) {
	x = fract(x);
	vec3 deep = hueOf(uDeep);
	vec3 red = hueOf(uRed);
	vec3 pale = hueOf(uPale);
	vec3 pink = mix(red, pale, 0.42);
	if (x < 0.3) return mix(deep, red, x / 0.3);
	if (x < 0.5) return mix(red, pink, (x - 0.3) / 0.2);
	if (x < 0.62) return mix(pink, pale, (x - 0.5) / 0.12);
	if (x < 0.78) return mix(pale, pink, (x - 0.62) / 0.16);
	return mix(pink, deep, (x - 0.78) / 0.22);
}
// Pixel distance from here to the nearest level of f (an integer), that level, and f's screen slope.
float levelDist(float f, out float level, out float fw) {
	fw = fwidth(f);
	level = floor(f + 0.5);
	return abs(f - level) / max(fw, 1e-5);
}
void main() {
	vec2 pr = (vUv - 0.5) * uView.xy * uView.z;
	float t = uTime;

	// Stage lights: the lines catch them within a couple of reaches, the air glows closer in.
	float lit = 0.0;
	float hot = 0.0;
	float haze = 0.0;
	float hazeHot = 0.0;
	for (int i = 0; i < STAGE_LIGHTS; i++) {
		float k = uLightI[i].x;
		if (k <= 0.0) continue;
		vec3 dl = vec3(pr, 0.0) - uLights[i].xyz;
		dl.xy /= uLightS[i];
		float r = uLights[i].w;
		float d2 = dot(dl, dl);
		float fall = (r * r) / (r * r + d2);
		fall *= fall;
		lit += k * fall;
		hot += k * uLightI[i].y * fall * fall;
		float glow = exp(-sqrt(d2) / (r * 0.5));
		haze += k * glow;
		hazeHot += k * uLightI[i].y * glow * glow;
	}
	float air = 0.72 + 0.28 * snoise(pr / uView.y * 2.4 + vec2(t * 0.035, -t * 0.022));
	vec3 col = (uRed * haze * air * 0.22 + uPale * hazeHot * 0.25) * uHaze;

	if (uReveal.z >= 0.0) {
		// The reveal: lines fill in behind a front running out from the tear point, flaring as it passes.
		float ra = clamp((t - uReveal.z) / uReveal.w, 0.0, 1.0);
		float R = mix(uRevealR.x, uRevealR.y, 1.0 - pow(1.0 - ra, 3.0));
		float rr = length(pr - uReveal.xy);
		// (Anything the front missed — the screen grew since — fills in as it ends.)
		float shown = max(1.0 - smoothstep(R - 16.0, R, rr), smoothstep(0.85, 1.0, ra));
		float flare = exp(-pow((rr - R) / 2.8, 2.0)) * (1.0 - ra);
		if (shown + flare > 0.002) {
			// Shock waves: the terrain heaves up ahead of each front and sinks behind it; the front glows.
			float heave = 0.0;
			float front = 0.0;
			for (int i = 0; i < STAGE_RIPPLES; i++) {
				vec4 A = uRipA[i];
				if (A.z < 0.0) continue;
				vec4 B = uRipB[i];
				float age = t - A.z;
				if (age < 0.0 || age > B.z) continue;
				float a = age / B.z;
				float Rw = mix(B.x, B.y, 1.0 - pow(1.0 - a, 3.0));
				float x = (length(pr - A.xy) - Rw) / (1.6 + 5.0 * a);
				float env = (1.0 - a) * (1.0 - a);
				float g = exp(-x * x);
				heave += A.w / uView.w * env * x * g;
				front += B.w * env * g * (0.35 + 0.65 * smoothstep(-0.2, 0.6, x));
			}

			// Near layer: crisp lines on a slowly drifting, warped terrain.
			vec2 q = (pr + uParallax) / uView.y;
			vec2 a = vec2(q.x * 0.85 + q.y * 0.32, q.y * 1.12 - q.x * 0.24);
			float w = snoise(a * 0.62 + vec2(t * 0.011, t * 0.006) + 3.7);
			a += vec2(0.3 * w, -0.2 * w);
			float h = snoise(a * 1.1 + vec2(t * 0.012, -t * 0.008)) * 0.8;
			h += snoise(a * 2.3 + vec2(-t * 0.011, t * 0.014) + 7.31) * 0.16;
			h += snoise(a * 21.0 + 1.7) * 0.0028;
			float levelN;
			float fwN;
			float dN = levelDist((h + heave) * uView.w, levelN, fwN);
			float lineN = exp(-dN * dN / 0.75) * (1.0 - smoothstep(0.22, 0.5, fwN));
			// Where a light falls on them the lines also glow softly, a blurred halo round each.
			float haloN = exp(-dN * dN / 20.0) * (1.0 - smoothstep(0.12, 0.35, fwN));

			// Far layer: larger forms, out of focus, dimmer, moving less with the pointer.
			vec2 qf = (pr + uParallax * 0.45) / uView.y;
			vec2 af = vec2(qf.x * 0.7 - qf.y * 0.4, qf.y * 0.9 + qf.x * 0.3) + vec2(0.5 * w, 0.25 * w);
			float hf = snoise(af * 0.7 + vec2(-t * 0.008, t * 0.006) + 15.2) * 0.85;
			hf += snoise(af * 1.6 + vec2(t * 0.009, t * 0.007) + 2.9) * 0.15;
			float levelF;
			float fwF;
			float dF = levelDist((hf + heave * 0.5) * uView.w * 0.8, levelF, fwF);
			float lineF = exp(-dF * dF / 6.0) * (1.0 - smoothstep(0.12, 0.3, fwF));

			// Each line its own opacity (most faint, a few stronger) and tone; broad patches fade the
			// whole map in and out across the screen.
			float opN = mix(0.12, 1.0, pow(hash11(levelN * 1.731 + 0.37), 1.6));
			float opF = mix(0.2, 1.0, hash11(levelF * 2.113 + 5.1));
			float patchy = mix(0.1, 1.0, smoothstep(-0.5, 0.6, snoise(q * 0.75 + vec2(t * 0.018, -t * 0.012) + 21.7)));
			float drift = snoise(q * 0.55 + vec2(-t * 0.03, t * 0.022) + 4.4);
			vec3 hueN = tone(hash11(levelN * 7.13 + 1.1) * 0.55 + drift * 0.32 + t * 0.012);
			vec3 hueF = tone(hash11(levelF * 3.37 + 0.6) * 0.4 + drift * 0.25 + 0.05);

			// Comets of light sliding along about half of the near lines: where the line crosses the moving
			// levels of a second field, a bright head with a fading tail.
			float gl = snoise(q * 1.2 + 31.0) * 1.6 + dot(q, vec2(0.8, 0.45)) * 2.2;
			float carries = step(0.55, hash11(levelN * 4.7 + 9.0));
			float pace = mix(0.18, 0.5, hash11(levelN * 9.1 + 3.0));
			float v = 1.0 - fract(gl * 0.6 - t * pace + hash11(levelN * 2.9) * 7.0);
			float comet = exp(-v / 0.09) * carries;

			// A broad sheen sweeping across the map every 9 s.
			float sweepPos = -1.3 + mod(t + 3.0, 9.0) * 0.52;
			float sheen = exp(-pow((dot(q, vec2(0.857, -0.514)) - sweepPos) / 0.15, 2.0));

			float grain = 0.82 + 0.36 * hash21(floor(gl_FragCoord.xy));
			float restN = 0.1 * opN * patchy * (1.0 + 1.6 * sheen);
			vec3 near = lineN * grain * (
				hueN * restN
				+ mix(hueN, hueOf(uPale), 0.55) * comet * 0.3
				+ hueOf(uPale) * sheen * 0.025
				+ uRed * (lit * 0.26 + front * 0.6)
				+ uPale * (hot * 0.45 + front * 0.2)
			);
			vec3 far = lineF * (hueF * 0.045 * opF * patchy * (1.0 + 0.8 * sheen) + uRed * lit * 0.1);
			vec3 halo = haloN * (uRed * lit * 0.1 + uPale * hot * 0.08);
			col += (near + far + halo) * shown + (lineN + 0.5 * lineF) * (uRed * 0.25 + uPale * 0.12) * flare;
		}
	}
	gl_FragColor = vec4(col * uIntensity, 0.0);
}`;function vu(e,t){let n=Wa(gu,_u,{...t,uView:{value:new Re(1,1,pu,mu)},uParallax:{value:new Y(0,0)},uReveal:{value:new Re(0,0,-1,1)},uRevealR:{value:new Y(hu,100)},uHaze:{value:1},uIntensity:{value:e.intensity},uDeep:{value:new X(e.lineColor)},uRed:{value:new X(e.glowColor)},uPale:{value:new X(e.hotColor)}}),r=new K(new G(1,1),n);r.position.z=fu,r.renderOrder=-40,r.frustumCulled=!1;let i=n.uniforms;return{mesh:r,setViewport:(e,t,n)=>{let a=(n-fu)/n;r.scale.set(e*a*pu,t*a*pu,1),i.uView.value.set(e,t,pu,mu)},reveal:(e,t,n,r)=>{i.uReveal.value.set(e.x,e.y,t,Math.max(.05,n)),i.uRevealR.value.set(hu,Math.max(5,r))},setParallax:(e,t)=>{i.uParallax.value.set(e,t)},setHaze:e=>{i.uHaze.value=e},dispose:()=>{r.geometry.dispose(),n.dispose()}}}var yu=240,bu=-75,xu=46,Su=.003,Cu=.02,wu=1.15,Tu=.05,Eu=.9,Du=2.5,Ou=qi(`#ff2e4d`),ku=qi(`#ffe9ec`),Au=`
${du}
// Light from the stage lights (soft inverse square, half at each light's reach), with depth counted 2.5x:
// the lights sit on the pack's plane, which hides them from the dust in front of it and behind it.
vec2 moteLight(vec3 p) {
	vec2 acc = vec2(0.0);
	for (int i = 0; i < STAGE_LIGHTS; i++) {
		float k = uLightI[i].x;
		if (k <= 0.0) continue;
		vec3 d = p - uLights[i].xyz;
		d.xy /= uLightS[i];
		d.z *= 2.5;
		float r = uLights[i].w;
		float fall = (r * r) / (r * r + dot(d, d));
		acc.x += k * fall;
		acc.y += k * uLightI[i].y * fall * fall;
	}
	return acc;
}
attribute vec3 aPos;
attribute vec3 aVel;
attribute vec4 aInfo;   // size (rem), brightness, whiteness, unused
uniform float uPresence;
uniform vec2 uBlur;      // per rem behind / in front of the pack plane
uniform float uFocalPx;  // focal length in px: screen radius = world radius * uFocalPx / distance
uniform float uStreak;
varying vec2 vQuad;     // along (in radii, streak half-length excluded), across
varying float vLen;     // streak half-length in radii
varying float vBright;
varying float vSoft;
varying float vWhite;
void main() {
	vec4 mv = modelViewMatrix * vec4(aPos, 1.0);
	float blur = aPos.z > 0.0 ? aPos.z * uBlur.y : -aPos.z * uBlur.x;
	float r = aInfo.x + blur;
	// Never thinner than a pixel or so: widen and dim (same light, spread wider), so specks don't alias.
	float rMin = ${wu.toFixed(2)} * max(-mv.z, 1.0) / uFocalPx;
	float thin = r < rMin ? (r / rMin) * (r / rMin) : 1.0;
	r = max(r, rMin);
	vec3 vv = mat3(modelViewMatrix) * aVel;
	float sp = length(vv.xy);
	vec2 dir = sp > 1e-4 ? vv.xy / sp : vec2(0.0, 1.0);
	vec2 perp = vec2(-dir.y, dir.x);
	float stretch = sp * uStreak * 0.5 / r;
	// The quad hugs a capsule: the disc of radius r stretched back along the motion.
	mv.xy += dir * (position.x * (1.0 + stretch) - stretch) * r + perp * position.y * r;
	gl_Position = projectionMatrix * mv;
	vQuad = vec2(position.x * (1.0 + stretch) - stretch, position.y);
	vLen = stretch;
	vec2 L = moteLight(aPos);
	// Out-of-focus discs spread their light over a larger area, so they read dimmer and softer.
	float focus = clamp(aInfo.x / (aInfo.x + blur), 0.0, 1.0);
	vBright = aInfo.y * (0.5 * uPresence + 1.1 * L.x) * pow(focus, 1.5) * thin * 1.5 / (1.0 + stretch);
	vSoft = 1.0 - focus;
	vWhite = clamp(aInfo.z + L.y * 1.5, 0.0, 1.0);
}`,ju=`
uniform vec3 uRed;
uniform vec3 uWhite;
varying vec2 vQuad;
varying float vLen;
varying float vBright;
varying float vSoft;
varying float vWhite;
void main() {
	if (vBright < 0.002) discard;
	float du = max(abs(vQuad.x + vLen) - vLen, 0.0);
	float d = length(vec2(du, vQuad.y));
	if (d > 1.0) discard;
	float speck = exp(-d * d * 4.0);
	float disc = (1.0 - smoothstep(0.72, 1.0, d)) * (0.55 + 0.45 * d * d);
	float shape = mix(speck, disc * 0.5, vSoft);
	vec3 col = mix(uRed, uWhite, vWhite);
	gl_FragColor = vec4(col * shape * vBright, 0.0);
}`;function Mu(e){let t=new oe;t.setAttribute(`position`,new Z(new Float32Array([-1,-1,0,1,-1,0,1,1,0,-1,1,0]),3)),t.setIndex([0,1,2,0,2,3]);let n=new Float32Array(720),r=new Float32Array(720),i=new Float32Array(960),a=new _e(n,3).setUsage(Me),o=new _e(r,3).setUsage(Me);t.setAttribute(`aPos`,a),t.setAttribute(`aVel`,o),t.setAttribute(`aInfo`,new _e(i,4)),t.instanceCount=yu;let s=Wa(Au,ju,{...e,uPresence:{value:0},uBlur:{value:new Y(Su,Cu)},uFocalPx:{value:1e3},uStreak:{value:Tu},uRed:{value:new X(Ou)},uWhite:{value:new X(ku)}}),c=new K(t,s);c.frustumCulled=!1,c.renderOrder=8;let l=new Float32Array(480),u=new Float32Array(yu),d=.41,f=16/9,p=90,m=0,h=!1,g=e=>(p-e)*d*1.08,_=(e,t)=>{let i=bu+121*Math.random()**1.3,a=g(i);n[e*3]=(Math.random()*2-1)*a*f,n[e*3+1]=t?(Math.random()*2-1)*a:-a,n[e*3+2]=i,r[e*3]=l[e*2],r[e*3+1]=l[e*2+1],r[e*3+2]=0};for(let e=0;e<yu;e++){l[e*2]=(Math.random()-.5)*.6,l[e*2+1]=.5+Math.random()*1.3,u[e]=Math.random()*Math.PI*2;let t=Math.random()<.18;i[e*4]=.11+Math.random()**2*.14,i[e*4+1]=.45+Math.random()*.55,i[e*4+2]=t?.75:Math.random()*.15}return{mesh:c,setViewport:(e,t,n,r)=>{if(p=n,d=n>0?t/2/n:.41,s.uniforms.uFocalPx.value=r/2/Math.max(d,.001),f=t>0?e/t:16/9,!h){for(let e=0;e<yu;e++)_(e,!0);h=!0,a.needsUpdate=!0}},setPresence:e=>{s.uniforms.uPresence.value=e},push:(e,t,i)=>{for(let a=0;a<yu;a++){let o=n[a*3]-e.x,s=n[a*3+1]-e.y,c=(n[a*3+2]-e.z)*.35,l=Math.hypot(o,s,c)||1,u=t*Math.exp(-l/i)/l;r[a*3]+=o*u,r[a*3+1]+=s*u,r[a*3+2]+=c*u*.5}},update:(e,t)=>{if(e<=0||!h)return;m+=e;let i=1-Math.exp(-e*Eu),s=1-Math.exp(-e*Du);for(let a=0;a<yu;a++){let o=a*3,c=l[a*2]+Math.sin(m*.37+u[a])*.35,d=l[a*2+1];if(r[o]+=(c-r[o])*i,r[o+1]+=(d-r[o+1])*i,r[o+2]+=-r[o+2]*i,t){let e=n[o]-t.pos.x,i=n[o+1]-t.pos.y,a=n[o+2]-t.pos.z,c=Math.exp(-(e*e+i*i+a*a*.25)/(t.radius*t.radius))*s;c>1e-4&&(r[o]+=(t.vel.x*.45-r[o])*c,r[o+1]+=(t.vel.y*.45-r[o+1])*c)}n[o]+=r[o]*e,n[o+1]+=r[o+1]*e,n[o+2]+=r[o+2]*e;let p=Math.min(xu,Math.max(bu,n[o+2]));n[o+2]=p;let h=g(p),v=h*f*1.05;n[o+1]>h?_(a,!1):n[o+1]<-h*1.3&&(n[o+1]=h),n[o]>v?n[o]-=2*v:n[o]<-v&&(n[o]+=2*v)}a.needsUpdate=!0,o.needsUpdate=!0},dispose:()=>{t.dispose(),s.dispose()}}}var Nu=1.15,Pu=160,Fu=4,Iu=20,Lu=.8,Ru=34,zu=.8,Bu=.6,Vu=4,Hu=8,Uu=60,Wu=8,Gu=1,Ku=2.6,qu=1.2,Ju=.8,Yu=3.6,Xu=.85,Zu=.3,Qu=2.6,$u=2,ed=.4,td=.8,nd=3,rd=3,id=qi(`#ff2e4d`),ad=-9,od=1.06,sd=`
uniform vec2 uTexel;
varying vec2 vUv;
varying vec2 vL;
varying vec2 vR;
varying vec2 vT;
varying vec2 vB;
void main() {
	vUv = uv;
	vL = vUv - vec2(uTexel.x, 0.0);
	vR = vUv + vec2(uTexel.x, 0.0);
	vT = vUv + vec2(0.0, uTexel.y);
	vB = vUv - vec2(0.0, uTexel.y);
	gl_Position = vec4(position.xy, 0.0, 1.0);
}`,cd=`
varying vec2 vUv;
varying vec2 vL;
varying vec2 vR;
varying vec2 vT;
varying vec2 vB;
`,ld=`${cd}
uniform sampler2D uVelocity;
void main() {
	float l = texture2D(uVelocity, vL).y;
	float r = texture2D(uVelocity, vR).y;
	float t = texture2D(uVelocity, vT).x;
	float b = texture2D(uVelocity, vB).x;
	gl_FragColor = vec4(0.5 * (r - l - t + b), 0.0, 0.0, 1.0);
}`,ud=`${cd}
uniform sampler2D uVelocity;
uniform sampler2D uCurl;
uniform float uCurlStrength;
uniform float uDt;
void main() {
	float l = texture2D(uCurl, vL).x;
	float r = texture2D(uCurl, vR).x;
	float t = texture2D(uCurl, vT).x;
	float b = texture2D(uCurl, vB).x;
	float c = texture2D(uCurl, vUv).x;
	vec2 force = 0.5 * vec2(abs(t) - abs(b), abs(r) - abs(l));
	force /= length(force) + 1e-4;
	force *= uCurlStrength * c;
	force.y = -force.y;
	vec2 vel = texture2D(uVelocity, vUv).xy + force * uDt;
	gl_FragColor = vec4(clamp(vel, -1000.0, 1000.0), 0.0, 1.0);
}`,dd=`${cd}
uniform sampler2D uVelocity;
void main() {
	vec2 c = texture2D(uVelocity, vUv).xy;
	float l = vL.x < 0.0 ? -c.x : texture2D(uVelocity, vL).x;
	float r = vR.x > 1.0 ? -c.x : texture2D(uVelocity, vR).x;
	float t = vT.y > 1.0 ? -c.y : texture2D(uVelocity, vT).y;
	float b = vB.y < 0.0 ? -c.y : texture2D(uVelocity, vB).y;
	gl_FragColor = vec4(0.5 * (r - l + t - b), 0.0, 0.0, 1.0);
}`,fd=`${cd}
uniform sampler2D uSource;
uniform float uScale;
void main() {
	gl_FragColor = texture2D(uSource, vUv) * uScale;
}`,pd=`${cd}
uniform sampler2D uPressure;
uniform sampler2D uDivergence;
void main() {
	float l = texture2D(uPressure, vL).x;
	float r = texture2D(uPressure, vR).x;
	float t = texture2D(uPressure, vT).x;
	float b = texture2D(uPressure, vB).x;
	float div = texture2D(uDivergence, vUv).x;
	gl_FragColor = vec4((l + r + t + b - div) * 0.25, 0.0, 0.0, 1.0);
}`,md=`${cd}
uniform sampler2D uPressure;
uniform sampler2D uVelocity;
void main() {
	float l = texture2D(uPressure, vL).x;
	float r = texture2D(uPressure, vR).x;
	float t = texture2D(uPressure, vT).x;
	float b = texture2D(uPressure, vB).x;
	vec2 vel = texture2D(uVelocity, vUv).xy - vec2(r - l, t - b);
	gl_FragColor = vec4(vel, 0.0, 1.0);
}`,hd=`${cd}
uniform sampler2D uVelocity;
uniform sampler2D uSource;
uniform vec2 uAirTexel;
uniform float uDt;
uniform vec2 uDissipation;
void main() {
	vec2 from = vUv - uDt * texture2D(uVelocity, vUv).xy * uAirTexel;
	vec4 v = texture2D(uSource, from);
	v.xy /= 1.0 + uDissipation * uDt;
	gl_FragColor = v;
}`,gd=`${cd}
uniform sampler2D uVelocity;
uniform sampler2D uSource;
uniform sampler2D uForward;
uniform sampler2D uBackward;
uniform vec2 uAirTexel;
uniform vec2 uDyeTexel;
uniform float uDt;
uniform vec2 uDissipation;
void main() {
	vec2 from = vUv - uDt * texture2D(uVelocity, vUv).xy * uAirTexel;
	// The result stays within the four texels it was carried from (no new extremes, no ringing).
	vec2 base = (floor(from / uDyeTexel - 0.5) + 0.5) * uDyeTexel;
	vec4 a = texture2D(uSource, base);
	vec4 b = texture2D(uSource, base + vec2(uDyeTexel.x, 0.0));
	vec4 c = texture2D(uSource, base + vec2(0.0, uDyeTexel.y));
	vec4 d = texture2D(uSource, base + uDyeTexel);
	vec4 v = texture2D(uForward, vUv) + 0.5 * (texture2D(uSource, vUv) - texture2D(uBackward, vUv));
	v = clamp(v, min(min(a, b), min(c, d)), max(max(a, b), max(c, d)));
	v.xy /= 1.0 + uDissipation * uDt;
	gl_FragColor = v;
}`,_d=`
uniform vec2 uDomain;
uniform vec2 uCenter;
uniform vec2 uHalf;
uniform float uAngle;
// Signed distance (rem) to the pack's silhouette; normal: its outward direction there (world).
float silhouette(out vec2 normal) {
	vec2 d = (vUv - 0.5) * uDomain - uCenter;
	float c = cos(uAngle);
	float s = sin(uAngle);
	d = vec2(c * d.x + s * d.y, -s * d.x + c * d.y);
	vec2 q = abs(d) - uHalf;
	vec2 n = q.x > 0.0 && q.y > 0.0 ? normalize(q) : (q.x > q.y ? vec2(1.0, 0.0) : vec2(0.0, 1.0));
	n *= sign(d + 1e-6);
	normal = vec2(c * n.x - s * n.y, s * n.x + c * n.y);
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);
}`,vd=`${cd}${_d}
uniform sampler2D uVelocity;
uniform vec2 uVel;
uniform float uSoft;
void main() {
	vec2 normal;
	float inside = 1.0 - smoothstep(-uSoft, uSoft, silhouette(normal));
	vec2 v = texture2D(uVelocity, vUv).xy;
	gl_FragColor = vec4(mix(v, uVel, inside), 0.0, 1.0);
}`,yd=`${cd}${_d}
uniform sampler2D uDye;
uniform vec3 uLay;      // shadow along the edge, shadow inside, glow along the edge (this frame)
uniform float uEdge;
uniform vec2 uHeading; // the way the pack moves (unit)
uniform float uChurn;  // the turbulence's clock
float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + 1.0), f.x), f.y);
}
void main() {
	vec2 normal;
	float sd = silhouette(normal);
	float trailing = 0.25 + 0.75 * smoothstep(-0.2, 0.8, -dot(normal, uHeading));
	float edge = exp(-max(sd, 0.0) / uEdge) * smoothstep(-0.6, 0.2, sd) * trailing;
	float body = 1.0 - smoothstep(-1.0, 0.5, sd);
	// Laid in turbulent puffs, not an even sheet, so the smoke has structure from the start.
	vec2 w = (vUv - 0.5) * uDomain / ${nd.toFixed(1)};
	float churn = vnoise(w + vec2(uChurn, -0.6 * uChurn)) * 0.65 + vnoise(w * 2.3 - vec2(0.7 * uChurn, uChurn) + 5.2) * 0.35;
	churn = smoothstep(0.25, 0.85, churn) * 1.8;
	vec4 dye = texture2D(uDye, vUv);
	dye.x += (uLay.x * edge + uLay.y * body) * churn;
	dye.y += uLay.z * edge * (0.5 + 0.5 * churn);
	gl_FragColor = vec4(min(dye.xy, vec2(3.0)), 0.0, 1.0);
}`,bd=`
uniform float uProj;
varying vec2 vP;
void main() {
	vec4 world = modelMatrix * vec4(position, 1.0);
	vP = world.xy * uProj;   // where this point lands on the pack's plane, as the camera sees it
	gl_Position = projectionMatrix * viewMatrix * world;
}`,xd=`
${du}
uniform sampler2D uDye;
uniform vec2 uDomain;
uniform vec3 uGlow;
varying vec2 vP;
void main() {
	vec2 dye = max(texture2D(uDye, vP / uDomain + 0.5).xy, 0.0);
	float a = (1.0 - exp(-dye.x * ${Qu.toFixed(2)})) * ${Xu.toFixed(2)};
	float glow = (1.0 - exp(-dye.y * ${$u.toFixed(2)})) * ${Zu.toFixed(2)};
	// Thin shadow scatters the backlight (most at a moderate density: too thin holds little, dense absorbs).
	vec4 back = uLights[0];
	float lit = exp(-length(back.xy - vP) / (back.w * ${td.toFixed(2)}));
	float scatter = dye.x * exp(-dye.x * 4.0) * lit * ${ed.toFixed(2)};
	gl_FragColor = vec4(uGlow * (glow * (1.0 - a) + scatter), a);
}`,Sd=(e,t,n)=>{let r=Math.min(1,Math.max(0,(n-e)/(t-e)));return r*r*(3-2*r)};function Cd(e){return!!e&&(e.extensions.has(`EXT_color_buffer_float`)||e.extensions.has(`EXT_color_buffer_half_float`))}function wd(e,t){let n=new Y(1,1),r=new Ce({uniforms:{...e,uProj:{value:1},uDye:{value:null},uDomain:{value:n},uGlow:{value:new X(id)}},vertexShader:bd,fragmentShader:xd,transparent:!0,depthWrite:!1,blending:5,blendEquation:100,blendSrc:201,blendDst:205,blendEquationAlpha:100,blendSrcAlpha:201,blendDstAlpha:205}),i=new K(new G(1,1),r);i.position.z=ad,i.renderOrder=-30,i.frustumCulled=!1,i.visible=!1;let a=Cd(t),o=new Y,s=new Y,c=(e,t,n)=>new Ce({uniforms:{uTexel:{value:n},...t},vertexShader:sd,fragmentShader:e,depthTest:!1,depthWrite:!1,blending:0}),l={uDomain:{value:n},uCenter:{value:new Y},uHalf:{value:new Y(1,1)},uAngle:{value:0}},u=new Y,d=new Q,f=c(ld,{uVelocity:{value:null}},o),p=c(ud,{uVelocity:{value:null},uCurl:{value:null},uCurlStrength:{value:Ru},uDt:{value:0}},o),m=c(dd,{uVelocity:{value:null}},o),h=c(fd,{uSource:{value:null},uScale:{value:Lu}},o),g=c(pd,{uPressure:{value:null},uDivergence:{value:null}},o),_=c(md,{uPressure:{value:null},uVelocity:{value:null}},o),v=c(hd,{uVelocity:{value:null},uSource:{value:null},uAirTexel:{value:o},uDt:{value:0},uDissipation:{value:new Y(zu,zu)}},o),y=c(hd,{uVelocity:{value:null},uSource:{value:null},uAirTexel:{value:o},uDt:{value:0},uDissipation:{value:new Y}},s),b=c(gd,{uVelocity:{value:null},uSource:{value:null},uForward:{value:null},uBackward:{value:null},uAirTexel:{value:o},uDyeTexel:{value:s},uDt:{value:0},uDissipation:{value:new Y(Bu,Vu)}},s),x=c(vd,{...l,uVelocity:{value:null},uVel:{value:u},uSoft:{value:Ju}},o),S=new Y(0,-1),C=c(yd,{...l,uDye:{value:null},uLay:{value:d},uEdge:{value:qu},uHeading:{value:S},uChurn:{value:0}},s),w=[f,p,m,h,g,_,v,y,b,x,C],T=new Se,E=new me(-1,1,1,-1,0,1),D=new K(new G(2,2),f);D.frustumCulled=!1,T.add(D);let O=null,k=null,A=null,j=null,M=null,N=null,P=null,F=(e,t,n,r)=>new Te(e,t,{type:We,format:n,minFilter:r,magFilter:r,wrapS:je,wrapT:je,depthBuffer:!1,stencilBuffer:!1,generateMipmaps:!1}),I=(e,t,n,r)=>{let i={read:F(e,t,n,r),write:F(e,t,n,r),swap:()=>{let e=i.read;i.read=i.write,i.write=e}};return i},ee=()=>{let e=Pu,t=Math.max(8,Math.round(Pu*n.y/n.x));O=I(e,t,xe,se),k=I(e,t,Fe,le),N=F(e,t,Fe,le),P=F(e,t,Fe,le),A=I(640,t*Fu,xe,se),j=F(640,t*Fu,xe,se),M=F(640,t*Fu,xe,se),o.set(1/e,1/t),s.set(1/640,1/(t*Fu))},L={pos:new Y,vel:new Y,halfW:0,halfH:0,angle:0},R=!1,te=1/0,z=0,B=(e,t,o)=>{n.set(e*Nu,t*Nu);let s=o/Math.max(1,o-ad);r.uniforms.uProj.value=s,i.scale.set(e/s*od,t/s*od,1),a&&!O&&ee()},V=e=>{L.pos.set(e.pos.x,e.pos.y),L.vel.set(e.vel.x,e.vel.y),L.halfW=e.halfW,L.halfH=e.halfH,L.angle=e.angle,R=!0},H=e=>{te=R?0:te+Math.max(0,e);let s=te<Yu;if(i.visible=s&&!!A,!s||e<=0||!t||!a||!O||!k||!A||!j||!M||!N||!P){R=!1;return}let c=t,w=(e,t)=>{D.material=e,c.setRenderTarget(t),c.render(T,E)},F=Math.min(e,1/30),I=c.getRenderTarget(),ee=c.autoClear;if(c.autoClear=!1,R){let e=Sd(Hu,Uu,L.vel.length());l.uCenter.value.copy(L.pos),l.uHalf.value.set(L.halfW,L.halfH),l.uAngle.value=L.angle,u.set(L.vel.x/(o.x*n.x),L.vel.y/(o.y*n.y)),x.uniforms.uVelocity.value=O.read.texture,w(x,O.write),O.swap(),d.set(Wu*F*e,Gu*F*e,Ku*F*e),L.vel.lengthSq()>1e-6&&S.copy(L.vel).normalize(),z+=F*rd,C.uniforms.uChurn.value=z,C.uniforms.uDye.value=A.read.texture,w(C,A.write),A.swap()}f.uniforms.uVelocity.value=O.read.texture,w(f,P),p.uniforms.uVelocity.value=O.read.texture,p.uniforms.uCurl.value=P.texture,p.uniforms.uDt.value=F,w(p,O.write),O.swap(),m.uniforms.uVelocity.value=O.read.texture,w(m,N),h.uniforms.uSource.value=k.read.texture,w(h,k.write),k.swap(),g.uniforms.uDivergence.value=N.texture;for(let e=0;e<Iu;e++)g.uniforms.uPressure.value=k.read.texture,w(g,k.write),k.swap();_.uniforms.uPressure.value=k.read.texture,_.uniforms.uVelocity.value=O.read.texture,w(_,O.write),O.swap(),v.uniforms.uVelocity.value=O.read.texture,v.uniforms.uSource.value=O.read.texture,v.uniforms.uDt.value=F,w(v,O.write),O.swap(),y.uniforms.uVelocity.value=O.read.texture,y.uniforms.uSource.value=A.read.texture,y.uniforms.uDt.value=F,w(y,j),y.uniforms.uSource.value=j.texture,y.uniforms.uDt.value=-F,w(y,M),b.uniforms.uVelocity.value=O.read.texture,b.uniforms.uSource.value=A.read.texture,b.uniforms.uForward.value=j.texture,b.uniforms.uBackward.value=M.texture,b.uniforms.uDt.value=F,w(b,A.write),A.swap(),r.uniforms.uDye.value=A.read.texture,c.setRenderTarget(I),c.autoClear=ee,R=!1},U=null;return{mesh:i,setViewport:B,record:V,update:H,warmUp:async()=>{if(!t||!a)return;let e=new He;for(let t of w)e.add(new K(D.geometry,t));U??=new Te(1,1,{type:We,depthBuffer:!1});let n=t.getRenderTarget();t.setRenderTarget(U);let r=t.compileAsync(e,E,T);t.setRenderTarget(n),await r.catch(()=>void 0)},warmDraw:()=>{if(!t||!U)return;let e=t.getRenderTarget(),n=t.autoClear;t.autoClear=!1,t.setRenderTarget(U);for(let e of w)D.material=e,t.render(T,E);t.setRenderTarget(e),t.autoClear=n,U.dispose(),U=null},dispose:()=>{i.geometry.dispose(),r.dispose(),D.geometry.dispose(),w.forEach(e=>e.dispose()),U?.dispose(),[O,k,A].forEach(e=>{e?.read.dispose(),e?.write.dispose()}),j?.dispose(),M?.dispose(),N?.dispose(),P?.dispose()}}}var Td=.7,Ed=2.4,Dd=20,Od=4.5,kd=12,Ad={x:1.9,y:.5},jd=.55,Md=1.15,Nd=4.2,Pd=.12,Fd=.28,Id=1.8,Ld=1.1,Rd=3;function zd(e,t){let n=new He,r=uu(),i=vu(e,r),a=Mu(r),o=wd(r,t);n.add(i.mesh,o.mesh,a.mesh);let s=0,c=0,l=0,u=new Y,d=1,f=1,p=r.uLights.value,m=r.uLightI.value,h=(e,t,n,i,a,o)=>{let c=l;l=(l+1)%6,r.uRipA.value[c].set(e.x,e.y,s,t),r.uRipB.value[c].set(n,i,a,o)},g=(e,t,n,r)=>{p[2].set(e.x,e.y,e.z,n),c=Math.max(c,t),m[2].y=r};return{group:n,uniforms:r,setViewport:(e,t,n,r)=>{d=e,f=t,i.setViewport(e,t,n),o.setViewport(e,t,n),a.setViewport(e,t,n,r)},update:(e,t)=>{let n=Math.max(0,e);s+=n,r.uTime.value=s;let l=Math.min(1,s/Td),d=l*l*(3-2*l);a.setPresence(d);let f=t.pointer?t.pointer.x*Id:0,h=t.pointer?t.pointer.y*Ld:0;u.x=Ts(u.x,f,Rd,n),u.y=Ts(u.y,h,Rd,n),i.setParallax(-u.x,-u.y);let g=t.subject;if(g){let e=1+Pd*Math.sin(2*Math.PI*s/Nd);p[0].set(g.pos.x,g.pos.y,-3,Math.hypot(g.halfW,g.halfH)*Md),m[0].set(g.glow*e*d,.08),t.trail&&o.record(g)}else m[0].x=Ts(m[0].x,0,4,n);t.seam?(p[1].set(t.seam.pos.x,t.seam.pos.y,t.seam.pos.z,t.seam.reach),m[1].set(t.seam.intensity,t.seam.heat)):m[1].x=0,c*=Math.exp(-n/Fd),m[2].x=c>.002?c:0,a.update(n,g?{pos:g.pos,vel:g.vel,radius:Math.max(g.halfW,g.halfH)*1.1}:null),o.update(n)},impact:(e,t)=>{h(e,3.6*t,4,120,1.4+.5*t,1.1*t),g(e,1.1*t,34,.6),a.push(e,48*t,26)},revealMap:e=>{let t=d/2+Math.abs(e.x),n=f/2+Math.abs(e.y);i.reveal(e,s,Ed,Math.hypot(t,n)+Dd)},setFloorLight:(e,t)=>{e&&p[3].set(e.pos.x,e.pos.y-e.halfH-Od,0,kd),m[3].set(e?t*jd:0,.12),r.uLightS.value[3].set(Ad.x,Ad.y)},warmUp:o.warmUp,warmDraw:o.warmDraw,dispose:()=>{i.dispose(),o.dispose(),a.dispose()}}}var Bd=new URL(`unwrap-Dl3as_-F.ogg`,import.meta.url).href,Vd=`data:audio/ogg;base64,T2dnUwACAAAAAAAAAAC/AMMSAAAAAMFz1j4BE09wdXNIZWFkAQI4AYC7AAAAAABPZ2dTAAAAAAAAAAAAAL8AwxIBAAAAY6N48wE8T3B1c1RhZ3MMAAAATGF2ZjYxLjEuMTAwAQAAABwAAABlbmNvZGVyPUxhdmM2MS4zLjEwMCBsaWJvcHVzT2dnUwAEf1IAAAAAAAC/AMMSAgAAAFDzK+8Y/zX/AKaSjoyKgIeGXmvRhX6FcGlnW11c/H433LztCTbKBR06CSrFyE0p0/KE+S/WfuXKSrxTLnBOlfNXTZnrfjRhUTHcevczPeFbkKG4Me+3Xb+9GVwGiFhoHrpK0Es4SpGzqxrLzh4zXI4PjUqOjPyly/F4iMr6YxYb7fDJ3WgM6nBmjUyk/WuhkZR3RxCzncmoKAwzi3zEU7ApMdfP11jLu1SjJ9ri1zIYoRCGR8g3qWFj7cbqxeniOlqcj2F6J6DVo58b6Nlje6lPd+GJwy+owZ7FZbsIVsyqELqpi2bLFOdqG1M+RxsdiftCXsmrgnl6XmNn5GYzut0ryOdECRW4K17Ad72G+Yl3YBXk+OOUSAKqFxfdLC9KcV4keoVxXmYiSwvDH560AMhRkxCigHIFVV6genIpF8jKW5HVuq/2t/At/2oAkUKWgk/8c1dWcdIzizPjSdslMd+pERAyS74IPS+QIG5B8oW8yt7pZJiN0zNCLIKp2B7Tgg/TBH7ch6NCt0KCkm/qEzbgwghRFa/ja5FvuUkdPjP+TdgMJokyujpeUZN6FbWjzKqZ2UccBX6vCeVM45e8IQjQXYNTgZY9FOo3mlkO8djZ7ZI1YLQyCtIdra9nwIqILmHyqtcYbmpKZEohTzPQRR/eahw6Ig0wh+hjGU6En4FoLfIIRf+uAZ/svH3nbREOwGtoK5oBXC9fM8WjwOjUiR73LSbNbEcF7B068HOsLJjGq5DUiexAfmbdMQRMLjmZr41S7/7ZPyZEqX/9f0qSkbX8U5QqD2VLYDwn+NY7h+fvPSsKdHoxjFnr/gWYsWHhmxcApXKNcfwT0/2hxs+z1EehGYwo9EChVEQFXkDBq4XOD6vx8O/Oovsj7DFWzWBPdQR36yqOKeuy5/7zV3Q1m5nSqoDLQ5rR0OOkA1rB+Q2bgB9WKy7i11A4F4q9Jf+hMvyEvh8x/bwrRBv1ULu5t57Xgx9gSyUnxJi/JosluRSfCgBQDBKv/BcsI8hbbZOSLOSMpH+mSnGRWw4+0s4K6H+iohBkibRISyokszMRUdu1P+4/rOO1uhxi6GQm3pq/70A3DTXcRRP65VJBPxptRAHoB8jUA0s4mLYx7tgEjXitxgm1Gy1vvBfPITUAptOklYT0axVdRS6zP7yEaBlRG8dojt6CbdK2mQJ61j9wvOoACf1CvA18DAr8AVXS9SnNTnaNOGDNOR8LRkPnN/PvHcPHUX+s8FSbH47lItbPh6aB3qghzm+73UR5XqY6fogCxOerPimZwVNkDlR0yLc8ovqxUgh4dmP1YjPKJFNyj+THXRuZjLARImBin60724mH9ORt5JLl0WAs7VBmp0UcAoGIyz2hOytqSCYYCwIR///1oAAADAPA/BQtAGgd4X5JzPfwdycEyzyU856tkEmjjFuKj65Y5N+NiEZ1uo1E4G53xj9l5dfXG4OEAwkiOAVmXyyaL6tKRtMStKSRUZREF4r2oJ2yyGi5z78rcz9Ee79sbgteWXtfyIbmDMNcP2HMd9G3LDaHR00tuZWu6H/QYID/D2DhC2+35jQbbt8PrwqgDrX8AVYMBwKMbeeiS7JrMAccOd8R8AR6DTwy9W19gsqsvGdVH8uF7MWRF8CEMaanLrSm5klIa0AaODxgz/8OLlZfsH2A7eieqUk6GVm0H6KTUFEIBYjFwSUdYfc6kng6xp+tD40Cysv8bHYUURRXENVnYwunqKkxK9omL/CXuW+GPsuPbbZfCv/w/8/8QYWQ/0pd5rnFyQyVbT4uvH92YEY0Tk90Cnj5cTqaksHPY/oUqDtwBq0aQT6ZNwFWAPbEZWPwdSCOmNIPGyTZPrV3wV3mXs38Zzhj0XRDwB8NNK2eQYee9ukGizAa/U4W3Xs66osfmcDWW0a2p33JOhBT1OmmDzIb/UPoAMoDP/xBhpylavp9FzboeXqdu07j7dP7o3gnqLvoq659a5PIft+lPUWKRKBcvgwxmPNRW1Ij1ozXP4WugPQ1+YbE7qXTNUKp1ycOHakCvX56KOHvunk/ZYD480Cnwk7JJRaeaCMoQ1dnkJSyItz9KJ/O9uS49RR0RwbHoYhIQfM8WTJJBfoKAPwO0/wV0RgBOR13GrCrYDAtuASSjlLHAFHH0zN+4J3ZwE4C8MwpmzgrC0OnQyS/WA3+AFqVF054QpEHUzVZkh48G+/N58KvGHgcSekbUkXZIVAl9QsXXoG3EOazVo5+f06HBEihbtqIchQ9xVNPFvSo9mJYKku87vFFxSScTEt1aQCgD6X0voz//EHvosAjiy0TlSITrOtBzZBUjmFLKVAdag5A7P+9sfNRlUwInvqZGl43+WkoVBx8x3hcEcEnuP9DiO2Cslp4VFzr+BH31ka6qPQH/4qxvUg2WR4RCkofP6VVVQM/w/xB8eCIvQ437N1+XcVBYWuBOaQnPt52ecPqN8bCKr+dnLHH0JP0Qv6oolDq6pAwo0yHz4Nc0WEe3A/K1Uuvy7uvAvczDuGVUk+CclPmlObv4qYCq3CfFBrDWlq5QiIY8jC0DkNqqqBf/Myf/HBHwzDOmoMalsXposGgcEvHrHo96rNnX2qcx/6V+3urOvH9D5vUG8PbnrL8YZvhaqTmg1MSrTKRh/yESh79K1BhWqe4IDA5TWSKodR+A0gwRBLpJbIOFUmqRekP6TyNrtPTNKYvZnB/Khxygdf7uBKOAF17cUmJKPhCxnxlQPtIfNzBFJeRR28iyxBfTL6ELszzbLKk1DEO5zNjgXeqGjy4Y28lh/zCCbW573lpt5f4MQbx2vHU9sq6t1m43xMqbUPJJ8vP0m0rQClAAkA8Eg/8QWyPrXZ8yCLNYyFFGJjVuM/K7zfb4g2rTD6pEdLmzAZavv7lVTdaJlGQLf12guiw65eT8Jt2xQReqw1zq5cNpX+gnTeEhFKu7JVgmQC8TN4PV+gyeWFMn+qnoaSawhPtmzZmnZCL2YjWybGHNUuFQrdi6FtEGSapyfm0MBuRaUA8KwwA/GehuZHN+wCNDAFOl1QzTilXsFNrGTKd4H6fNoZ4j8eT9e4B9WTNbDt5aFB1lCmpLn70qYHLrEVuvz1a/6jvXfEqYqAGcioRdpX//etbEoZoUcDDH/foCVTxdj9fENY1cQr57P+lBdCJKy9XWa2o89tAF8s+OS21fpQ8PzDM/EF7vvXuHIAGxj8TNt8R3LEeYIxkiaK/swo7xmpnkqZq7JgerGSKYHMDPBUUgjIX3JQYnPA5LIyjumNyJkioS4wShyJQqTmXysMg9ax8PmfHXES48iY8BQSgVcK/GS7XiNOMF9HVyRv66IHzFIc80P112N6JwqO9p5q3fr/tAVaoD/w8xfxBZvR93MAD259t1X0AYBrEaXhLnVXfC+eblNMcevm3eiDDyznPDMpNhUowhrQLW5fnzFhCUo6UYEnx/dvVECc10X58S1YLDviU7vJ9CgGW1jf7xoPDxpXXJ9RGLm7DjHn4sScVM4OtAD+qpaX8DPD8FdfUigVRwIKSwY1l1TY+Qzugat/o8IWQHHoCZXRJzwgxHMJFfILiiWylrgnGCZVSW9EBUXYaHmZcVvsnGmqLi3OwD5pZ2Bkhg5kiSyybOmaeuU6ruMJoqIbZmBQwHEGzi0kPr6UMAMD8QeXJeIUpaZRBCOTATg5eGWqdvb2PilRV6AMI8W7FIfAS/TY88Qz8ldqeAye6gVP0YlkcSBvgp35rXN/H/Afp5pYcxZ53FyLb8itA8XvKq7MJkaCbVHltGsjqOj2HqcS2UPVQAz8z/BXXR2gJtai8mLn+8L5U48xJROTBxjQFCLZT9JPMiU7nIJ5V3yXbqgAFjSFtNa1R1KyONOgPf+vCqcBUsxsdYYPdMXzSMOmbDcd77MktRx6zD5Y3Ngpfr/AMAPxTuTTPgmacEl++Zby2q6/+Vp/fkw7H60VpzmmRcNEWoOITQHmu/963dQUzNuc1QLVnIYVQ6n8kgG2srswT+FDnuGjENyMNJP3HjLWoK3L2h5MEmQXEP/9aVfA/A/xB4+izSrUVctCC/CEivAiQjLKN65BdRvqloG6xhB0DPuDa5kHl5jDLQFwGSH0kz3LMRU4xX1Bm/c5lhE8lEjzPC4B4AmDjcX5E+w4lAMeTGxXyqsM2+l9azAMA`,Hd=new URL(`tonal_e-BsqDsOj9.ogg`,import.meta.url).href,Ud=new URL(`shine-D5n4hcZS.mp3`,import.meta.url).href,Wd=new URL(`cave-s2w4V5ow.ogg`,import.meta.url).href,Gd=new URL(`swish-pVrgxc-5.ogg`,import.meta.url).href,Kd={unwrap:.3,wrench:.4,tonal:.05,shine:.15,swish:.3,cave:1},qd=120,Jd=80;function Yd(){let e=new Audio(Bd);e.loop=!0,e.preload=`auto`,e.volume=Kd.unwrap;for(let e of[Vd,Hd,Gd,Wd,Ud])new Audio(e).preload=`auto`;let t=!1,n,r;function i(){n!==void 0&&(clearTimeout(n),n=void 0)}function a(){r!==void 0&&(cancelAnimationFrame(r),r=void 0),e.volume=Kd.unwrap}function o(n){if(!t){n&&(e.currentTime=0);return}t=!1,i(),r!==void 0&&cancelAnimationFrame(r);let a=e.volume,o=performance.now(),s=()=>{let t=Math.min(1,(performance.now()-o)/Jd);e.volume=a*(1-t),t<1?r=requestAnimationFrame(s):(r=void 0,e.pause(),n&&(e.currentTime=0),e.volume=Kd.unwrap)};r=requestAnimationFrame(s)}function s(){t||(t=!0,a(),e.play().catch(()=>{})),i(),n=window.setTimeout(()=>o(!1),qd)}function c(){o(!0)}function l(e,t){let n=new Audio(e);n.volume=t,n.play().catch(()=>{})}function u(){o(!0),l(Vd,Kd.wrench)}function d(){l(Gd,Kd.swish),l(Ud,Kd.shine)}function f(){l(Wd,Kd.cave)}function p(){t=!1,i(),r!==void 0&&cancelAnimationFrame(r),r=void 0,e.pause(),e.src=``}return{tearTick:s,tearReset:c,opened:u,strike:d,cardLaunch:f,dispose:p}}function Xd(){let e=new pe,t=new Y;return{hits:(n,r,i,a)=>{let o=r.getBoundingClientRect();return o.width===0||o.height===0?!1:(t.x=(n.clientX-o.left)/o.width*2-1,t.y=-((n.clientY-o.top)/o.height*2-1),e.setFromCamera(t,i),e.intersectObject(a,!1).length>0)}}}var Zd=``,Qd=16;function $d(){let e=`${window.innerWidth}x${window.innerHeight}`;if(e!==Zd){let t=parseFloat(getComputedStyle(document.documentElement).fontSize);Qd=Number.isFinite(t)&&t>0?t:16,Zd=e}return Qd}function ef(e,t,n){return{width:e/n,height:t/n}}function tf(e,t=45){let n=t*Math.PI/180/2;return e/2/Math.tan(n)}var nf=.9,rf=Qo([.32,0,.67,0]),af=1.23,of={omega:20,zeta:.8},sf={omega:15,zeta:.45},cf=.32,lf=.32,uf=.12,df=.75,ff=.1,pf=.02,mf=26,hf=380,gf=240,_f=36,vf=1.5,yf=.85,bf=14,xf=.3,Sf=.35,Cf=3.6,wf=.012,Tf=.12,Ef={omega:7,zeta:.85},Df=5,Of=13,kf=17,Af=3,jf=.7,Mf=.3,Nf=.55,Pf=.45,Ff=.14,If=.6,Lf=e=>e<0?0:e>1?1:e,Rf=(e,t,n)=>{let r=Lf((n-e)/(t-e));return r*r*(3-2*r)};function zf(e,t){let n=Xd(),r=e.headPivot.position.y,i=e.bodyPivot.position.y,a=0,o={value:0,velocity:0},s=!1,c=!1,l=0,u=0,d=1,f=0,p=!1,m=0,h=0,g=0,_=0,v=performance.now()*.001,y=`none`,b=0,x=0,S=1,C=!1,w=0,T=0,E={value:0,velocity:0},D={value:0,velocity:0},O=new Y,k=!1,A=!1,j=-1,M=0,N=!1,P=!1,F=null,I=``;function ee(e){F&&e!==I&&(I=e,F.style.cursor=e)}function L(r){let i=t.getCanvas(),a=t.getCamera();return!!i&&!!a&&n.hits(r,i,a,e.tearGrab)}function R(r){let i=e.getCardReveal(),a=t.getCanvas(),o=t.getCamera();return!!i&&!!a&&!!o&&n.hits(r,a,o,i.hitMesh)}function te(){if(A){A=!1,s=!1;try{F?.releasePointerCapture?.(j)}catch{}}}function z(){if(y!==`done`)return;let n=e.getCardReveal()?.launchNext();n&&t.onLaunch?.(n)}function B(n){y===`done`?e.getCardReveal()?.hasNext()&&R(n)&&z():t.canInteract()&&!p&&!P&&L(n)&&(A=!0,j=n.pointerId,M=n.clientX,t.getCanvas()?.setPointerCapture(j))}function V(e){let t=F?.getBoundingClientRect();t&&t.width!==0&&t.height!==0&&(O.set((e.clientX-t.left)/t.width*2-1,1-(e.clientY-t.top)/t.height*2),k=!0)}function H(n){if(V(n),A){if(n.pointerId!==j||p)return;let e=(n.clientX-M)/$d();M=n.clientX;let r=1-.35*a,i=Lf(a+e/t.openDistanceRem*r);i!==a&&(a=i,t.onTearMove?.())}else if(y===`done`){let t=e.getCardReveal(),r=!!t&&R(n);t?.setHover(r),c=r&&!!t?.hasNext()}else s=t.canInteract()&&!p&&L(n)}function U(){A&&(te(),a<1&&(a=0,t.onTearRelease?.()))}function ne(){k=!1,A||(s=!1),y===`done`&&(c=!1,e.getCardReveal()?.setHover(!1))}function re(e){e.defaultPrevented||e.ctrlKey||e.metaKey||e.altKey||(e.key===`ArrowRight`?(e.preventDefault(),N=!0):e.key===`Enter`&&(e.preventDefault(),e.repeat||z()))}function W(e){e.key===`ArrowRight`&&(N=!1)}function ie(){N=!1}function ae(e){let n=N&&!A&&!p&&y===`none`&&t.canInteract();if(n){let n=1-.35*a,r=Lf(a+af*n*e);r!==a&&(a=r,t.onTearMove?.())}else P&&!A&&a<1&&(a=0,t.onTearRelease?.());P=n}function G(){y===`charge`&&(y=`project`,x=0,e.tearFx.explode())}function oe(n){let j=performance.now()*.001,M=Math.min(.05,Math.max(0,n??j-v));v=j,ae(M);let N=A||P,F=N||p?of:sf;ws(o,a,F.omega,F.zeta,M),o.value<0&&(o.value=0,o.velocity<0&&(o.velocity=-o.velocity*cf));let I=o.value,L=Lf(I),R=0;y===`charge`&&(b+=M,R=Lf(b/Math.max(.05,t.strikeDelay)),S=1+uf*R,b>t.strikeDelay+If&&G());let z=0,B=0,V=1;if(y===`project`){let n=Lf(x/nf),r=t.getExitDistanceRem()*rf(n);z=r,B=r,V=1+-.050000000000000044*Math.sin(Math.PI*n),e.headShimmer.setVisible(!0),e.headShimmer.setOpacity(1),e.headShimmer.setProgress(n),x+=M,x>=nf&&(y=`done`,e.headPivot.visible=!1,e.bodyPivot.visible=!1,e.headShimmer.setVisible(!1),t.onReveal?.())}else if(y===`none`||y===`charge`){let t=xf*Rf(0,.35,L);e.headShimmer.setVisible(t>.005),e.headShimmer.setOpacity(t),e.headShimmer.setProgress(.2+.5*L+.08*R)}if(y===`project`||y===`done`){let t=e.getCardReveal();t&&(C||=(t.start(),!0),t.setPointer(k?O:null),t.update(M))}e.headPivot.rotation.z=-t.maxTiltRad*I*S,e.headPivot.rotation.y=lf*I*S,e.headPivot.position.y=r+z,e.bodyPivot.position.y=i-B;let H=y===`none`&&!N&&I<.01&&t.canInteract();w=Ts(w,+!!H,Df,M),T+=M,ws(E,H&&k?-.12*O.y:0,Ef.omega,Ef.zeta,M),ws(D,H&&k?Tf*O.x:0,Ef.omega,Ef.zeta,M);let U=2*Math.PI*T/Cf,ne=Math.sin(U)*Sf*w,re=Math.sin(U*.63+.3)*wf*w,W=Math.sin(U*.75+1.1)*wf*w,ie=0;y===`none`?ie=ff*Rf(df,1,I):y===`charge`&&(ie=ff+.19999999999999998*R);let oe=ie*Es(j,1),se=ie*Es(j,2);e.packGroup.position.set(oe,ne+se,0),e.packGroup.rotation.set(E.value+re,D.value,W+pf*ie*Es(j,3)),e.packGroup.scale.setScalar(V),l=Ts(l,y===`none`&&t.canInteract()?1:0,Of,M),u=Ts(u,N||s?1:0,Of,M),d=Ts(d,N||I>.01?0:1,Of,M),f*=Math.exp(-M/Ff),e.tearHalo.setProgress(L),e.tearHalo.update({intensity:l,hover:u,pulse:d,flare:f,time:j});let ce=a-h,le=ce>1e-5;h=a,m=Ts(m,+!!le,le?kf:Af,M);let ue=y===`none`||y===`charge`?jf+Mf*Math.max(m,R):m,de=Nf+Pf*Math.max(m,R);if(e.tearFx.update({progress:L,intensity:ue,heat:de,time:j,dt:M}),le&&N&&M>0){g+=Math.min(gf,mf+ce/M*hf)*M;let t=Math.floor(g);g-=t,t>0&&e.tearFx.sparks(L,t)}let fe=y===`none`?Rf(.02,.6,L):y===`charge`?1-yf*R:0;_=y===`project`||y===`done`?Ts(_,0,bf,M):fe,e.lightLeak.update(-e.headPivot.rotation.z,_),ee(y===`done`?c?`pointer`:`default`:A?`grabbing`:s?`grab`:`default`),a>=1&&!p&&(p=!0,te(),y=`charge`,b=0,f=1,e.tearFx.sparks(1,_f,vf),t.onOpened?.())}function se(e){F=e,e.addEventListener(`pointerdown`,B),e.addEventListener(`pointermove`,H),e.addEventListener(`pointerup`,U),e.addEventListener(`pointercancel`,U),e.addEventListener(`pointerleave`,ne),window.addEventListener(`keydown`,re),window.addEventListener(`keyup`,W),window.addEventListener(`blur`,ie)}function ce(){let e=F;e&&(e.removeEventListener(`pointerdown`,B),e.removeEventListener(`pointermove`,H),e.removeEventListener(`pointerup`,U),e.removeEventListener(`pointercancel`,U),e.removeEventListener(`pointerleave`,ne),window.removeEventListener(`keydown`,re),window.removeEventListener(`keyup`,W),window.removeEventListener(`blur`,ie),F=null)}return{onFrame:oe,attach:se,detach:ce,tearProgress:()=>a,shownTear:()=>o.value,strike:G,pointer:()=>k?{x:O.x,y:O.y}:null,leakLevel:()=>_}}var Bf=1300,Vf={omega:6.5,zeta:.85},Hf={omega:7,zeta:.8},Uf={omega:6,zeta:.9},Wf=8,Gf=3,Kf=1.5,qf=.8,Jf={x:-.3,y:.16,z:-.1},Yf={pitch:.0016,yaw:.003,roll:-.004},Xf={omega:9,zeta:.55},Zf=.2,Qf=1/480,$f=e=>{let t=e<0?0:e>1?1:e;return t*t*(3-2*t)};function ep(e,t,n,r,i){e.velocity+=(n*n*(t-e.value)-2*r*n*e.velocity)*i,e.value+=e.velocity*i}function tp(e,t){return{value:e,velocity:-t.omega*e*qf/(2*t.zeta)}}function np({visibleHeightRem:e,silhouetteHeightRem:t}){let n=Bf/1e3,r=e/2+t/2+Kf,i=tp(Wf,Vf),a=tp(r,Hf),o=tp(Gf,Uf),s={value:Jf.x,velocity:0},c={value:Jf.y,velocity:0},l={value:Jf.z,velocity:0},u=0,d=0;return{advance:e=>{if(!(e<=0||u>=n))for(d+=e;d>=Qf&&u<n;)d-=Qf,u+=Qf,ep(i,0,Vf.omega,Vf.zeta,Qf),ep(a,0,Hf.omega,Hf.zeta,Qf),ep(o,0,Uf.omega,Uf.zeta,Qf),ep(s,Yf.pitch*a.velocity,Xf.omega,Xf.zeta,Qf),ep(c,Yf.yaw*i.velocity,Xf.omega,Xf.zeta,Qf),ep(l,Yf.roll*i.velocity,Xf.omega,Xf.zeta,Qf)},pose:e=>{let t=1-$f((u/n-.8)/Zf);return e.position.set(i.value*t,a.value*t,o.value*t),e.rotation.set(s.value*t,c.value*t,l.value*t),e.scale.set(1,1,1),e},done:()=>u>=n}}var rp=.6,ip=9,ap=2.4,op=.45,sp=.38,cp={lead:.26,scale:.22,ramp:.06,hold:.34,release:.45},lp=.075,up={omega:5,zeta:.9},dp=1.6,fp=.3,pp=.011,mp=1.5,hp=1.1,gp=1/15,_p=3e3,vp=250;function yp(e){let t=new Set;for(let n of e)n.traverse(e=>{let n=e.material;for(let e of Array.isArray(n)?n:n?[n]:[]){for(let n of Object.values(e))n instanceof Pe&&t.add(n);for(let n of Object.values(e.uniforms??{}))n?.value instanceof Pe&&t.add(n.value)}});return t}function bp(e){return new Promise(t=>{let n=e.getContext(),r=n.fenceSync(n.SYNC_GPU_COMMANDS_COMPLETE,0);if(!r)return t();n.flush();let i=()=>{n.clientWaitSync(r,0,0)===n.TIMEOUT_EXPIRED?requestAnimationFrame(i):(n.deleteSync(r),t())};requestAnimationFrame(i)})}function xp(e,t){let{sizes:n,camera:r,renderer:a,scene:o}=Mr(),{onBeforeRender:s,start:c,stop:l}=Di();Oi();let u=j(null),d=j(null),f=T(`loading`),p=T(0),m=C(()=>f.value===`idle`?`tear`:f.value===`revealed`?p.value>0?`flip`:`done`:`wait`),h=C(()=>{let e=$d();return ef(n.width.value,n.height.value,e)}),g=C(()=>tf(h.value.height)),_=null,v=null,y=null,b=null,x=null,S=null,w=null,D=null,O=null,k=null,A={position:new Q,rotation:new Q,scale:new Q(1,1,1)},M=0,N=0,P={pos:new Q,vel:new Q,halfW:1,halfH:1,angle:0,glow:0},F=new Q,I=!1,ee=!1,L=-1,R=-1,te={value:0,velocity:0},z=0,B=!1,V=0,H=new Q,U={pos:new Q,intensity:0,heat:.45,reach:18};function ne(e,t){e.position.copy(t.position),e.rotation.set(t.rotation.x,t.rotation.y,t.rotation.z),e.scale.copy(t.scale)}function ie(){let e=$d(),{height:t}=ef(n.width.value,n.height.value,e);return np({visibleHeightRem:t,silhouetteHeightRem:(y?.dimensions.height??0)+ap*2})}function ae(e){M=Math.max(M,rp*e)}function G(){let e=$d(),{height:t}=ef(n.width.value,n.height.value,e);return t+(y?.dimensions.height??0)}let oe=new Q,se=new Q;function ce(e){let t=u.value;t?(t.localToWorld(oe.copy(e.from)),t.localToWorld(se.copy(e.to))):(oe.copy(e.from),se.copy(e.to));let r=$d(),{height:i}=ef(n.width.value,n.height.value,r),a=i>0?1/i:0;return{from:{x:oe.x*a,y:oe.y*a},dir:{x:(se.x-oe.x)*a,y:(se.y-oe.y)*a}}}let le=new Q;function ue(){return _?(_.group.updateWorldMatrix(!0,!1),_.group.localToWorld(le.copy(_.tearPoint))):le.set(0,0,0)}let de=new Q;function fe(){let e=r.activeCamera.value;if(!_||!e||n.height.value<=0)return{x:0,y:0};_.group.updateWorldMatrix(!0,!1),_.group.localToWorld(de.copy(_.tearPoint)),de.project(e);let t=n.width.value/n.height.value;return{x:de.x*.5*t,y:de.y*.5}}function pe(e){!D&&_&&y&&e.length!==0&&(D=ec({cards:e,theme:y.name,cardModel:y.cardModel,emergeY:_.revealAnchor.emergeY,z:_.revealAnchor.z,depth:y.dimensions.depth,onFaceShown:ye}),p.value=e.length,_.group.add(D.group),O?.dispose(),O=null)}let me=null,K=null,q=()=>{me!==null&&(clearTimeout(me),me=null),K!==null&&(clearTimeout(K),K=null)};async function he(e,t){await E();let n=a.instance,i=o.value,s=r.activeCamera.value;if(!n||!i||!s||!_||!x||!v)return;let c=_.group,l=x,u=ve(n),d=[l.warmUp(),v.ready,_.ready,u.ready],p=(async()=>{if(await Promise.all([n.compileAsync(c,s,i).catch(()=>void 0),n.compileAsync(e,s,i).catch(()=>void 0),u.standIn?n.compileAsync(u.standIn,s,i).catch(()=>void 0):void 0,...d]),!_)return;for(let e of n.info.programs??[])e.getUniforms();let r=u.standIn?[c,e,u.standIn]:[c,e];for(let e of yp(r))!e.isRenderTargetTexture&&e.image&&n.initTexture(e);let a=Math.max(0,t+vp-performance.now());a>0&&await new Promise(e=>{me=window.setTimeout(()=>{me=null,e()},a)}),_&&f.value===`loading`&&(ge(n,i,s,c,e),l.warmDraw(),await bp(n))})(),m=new Promise(e=>{K=window.setTimeout(()=>{K=null,e()},_p)});await Promise.race([p,m]),q()}function ge(e,t,n,r,i){r.position.set(0,0,0),r.rotation.set(0,0,0),r.visible=!0,i.visible=!0,e.setScissor(0,0,1,1),e.setScissorTest(!0),e.render(t,n),e.setScissorTest(!1),r.visible=!1,i.visible=!1}function _e(e){_&&(k=ie(),ne(_.group,k.pose(A)),_.group.visible=!0,e.visible=!0,f.value=`intro`,c())}function ve(e){if(!y||!_)return{standIn:null,ready:Promise.resolve()};let{frameImg:t,backImg:n,backLogo:r}=y.cardModel,i=[];t&&i.push(t),n&&i.push({url:n,logo:r});let a=Ea(i,e);if(D)return{standIn:null,ready:a};O=ec({cards:[{id:`warm-up`,title:y.name,mainImg:t??n}],theme:y.name,cardModel:y.cardModel,emergeY:_.revealAnchor.emergeY,z:_.revealAnchor.z,depth:y.dimensions.depth});let o=Promise.all([a,t?Ba(t):void 0]).then(()=>void 0);return{standIn:O.group,ready:o}}W(t,e=>pe(e));function ye(e){_&&(_.group.updateWorldMatrix(!0,!1),_.group.localToWorld(H.copy(e)),x?.impact(H,.22),z=lp,B=!0)}function be(e){if(L>=0)return L-=e,L<0&&(R=0),1;if(R<0)return 1;R+=e;let{scale:t,ramp:n,hold:r,release:i}=cp;if(R<n)return 1+(t-1)*(R/n);if(R<n+r)return t;let a=(R-n-r)/i;return a>=1?(R=-1,1):t+(1-t)*a*a*(3-2*a)}function xe(e,t){if(y&&_){if(ee){let n=y.cardModel.dimensions,r=D?.heroPosition();e.updateWorldMatrix(!0,!1),r?e.localToWorld(P.pos.copy(r)):e.localToWorld(P.pos.set(0,_.revealAnchor.emergeY,_.revealAnchor.z)),P.halfW=n.width/2,P.halfH=n.height/2,P.angle=0,V=Ts(V,+!!B,dp,Math.max(0,t)),x?.setFloorLight(V>.001?P:null,V)}else P.pos.copy(e.position),P.halfW=y.dimensions.width/2*e.scale.x,P.halfH=(y.dimensions.height/2+ap)*e.scale.y,P.angle=e.rotation.z;I&&t>0?P.vel.copy(P.pos).sub(F).divideScalar(t):P.vel.set(0,0,0),F.copy(P.pos),I=!0,P.glow=ee?sp:op}}function Se(e){if(!_)return;let t=_.look.uniforms;t.uSheen.value=pp,t.uSheenPhase.value=e.rotation.y*mp-e.rotation.x*hp}function J(e){let t=b?.leakLevel()??0;return!_||!y||t<=.001?null:(e.updateWorldMatrix(!0,!1),e.localToWorld(U.pos.set(-y.dimensions.width/2-3,_.tearPoint.y,0)),U.intensity=t*fp,U)}let Ce=-1,we=-1,Y=-1,Te=-1;return s(({delta:e})=>{let t=u.value;if(!t||!y||f.value===`loading`)return;let i=e*be(e),a=f.value===`intro`;a?(k&&(k.advance(Math.min(i,gp)),ne(t,k.pose(A))),(!k||k.done())&&(f.value=`idle`)):b?.onFrame(i);let{width:o,height:s}=h.value,c=g.value,l=n.height.value;(o!==Ce||s!==we||c!==Y||l!==Te)&&(Ce=o,we=s,Y=c,Te=l,x?.setViewport(o,s,c,l),S?.setViewport(o,s,c,l)),xe(t,i),Se(t),x&&x.update(i,{subject:P,pointer:b?.pointer()??null,seam:J(t),trail:a}),S&&S.update(i),N+=i,M*=Math.exp(-i*ip),ws(te,z,up.omega,up.zeta,Math.min(e,.05));let d=r.activeCamera.value;if(d){let e=M>.003?M:0;d.position.x=e*Es(N*.6,4),d.position.y=e*Es(N*.6,5),d.position.z=g.value*(1-te.value)}}),i(()=>{if(y=aa(e),!y){console.error(`[SinglePack] Unknown pack theme "${e}".`);return}v=_a(y.textures),_=Zo(y,v),_.group.visible=!1,u.value=_.group,w=Yd(),x=zd(y.rift.contours,a.instance??null),S=cu(y.rift,{onStrike:()=>{let e=ue();x?.impact(e,1),x?.revealMap(e),ee=!0,b?.strike(),w?.strike()},onShake:ae});let n=new He;n.add(x.group,S.group),n.visible=!1,d.value=n,pe(t.value),l(),he(n,performance.now()).then(()=>_e(n)),b=zf({packGroup:_.group,headPivot:_.headPivot,bodyPivot:_.bodyPivot,tearFx:_.tearFx,lightLeak:_.lightLeak,tearHalo:_.tearHalo,tearGrab:_.tearStrip.hitMesh,headShimmer:_.headShimmer,getCardReveal:()=>D},{getCanvas:()=>a.instance?.domElement??null,getCamera:()=>r.activeCamera.value??null,openDistanceRem:y.tearline.openDistance,maxTiltRad:y.tearline.openTilt*Math.PI/180,getExitDistanceRem:G,strikeDelay:Fc,canInteract:()=>f.value===`idle`||f.value===`opened`||f.value===`revealed`,onTearMove:()=>w?.tearTick(),onTearRelease:()=>w?.tearReset(),onOpened:()=>{f.value=`opened`,S?.start(fe()),w?.opened()},onReveal:()=>{f.value=`revealed`,S?.reveal()},onLaunch:e=>{p.value=Math.max(0,p.value-1),S?.flip(ce(e)),L=cp.lead,w?.cardLaunch()}});let i=a.instance?.domElement;i&&b.attach(i)}),re(()=>{q(),b?.detach(),b=null,u.value=null,d.value=null,x?.dispose(),x=null,S?.dispose(),S=null,w?.dispose(),w=null,D?.dispose(),D=null,O?.dispose(),O=null,_?.dispose(),v?.front.dispose(),v?.back.dispose(),Da(),Va(),_=null,v=null,y=null}),{packGroup:u,fxGroup:d,phase:f,stage:m,cameraZ:g,fov:45}}var Sp=[`position`,`fov`],Cp=[`object`],wp=[`object`],Tp=z({__name:`PackScene`,props:{theme:{},cards:{}},emits:[`opened`,`stage`],setup(t,{emit:n}){let r=t,i=n,{packGroup:a,fxGroup:s,cameraZ:c,fov:l,phase:u,stage:d}=xp(r.theme,te(r,`cards`));return W(u,e=>{e===`opened`&&i(`opened`)}),W(d,e=>i(`stage`,e),{immediate:!0}),(t,n)=>(o(),e(v,null,[b(`TresPerspectiveCamera`,{position:[0,0,B(c)],fov:B(l),near:.1,far:1e4},null,8,Sp),B(s)?(o(),e(`primitive`,{key:0,object:B(s)},null,8,Cp)):g(``,!0),B(a)?(o(),e(`primitive`,{key:1,object:B(a)},null,8,wp)):g(``,!0)],64))}}),Ep={class:`absolute inset-0`},Dp=z({__name:`SinglePack`,props:{theme:{},cards:{}},emits:[`opened`,`stage`],setup(t,{emit:n}){let r=n;function i(){r(`opened`)}return(n,a)=>(o(),e(`div`,Ep,[P(c,{appear:``,name:`m-fade`},{default:u(()=>[...a[1]||=[b(`div`,{class:`absolute inset-0 bg-black/80`},null,-1)]]),_:1}),P(B(Si),{alpha:!0,"premultiplied-alpha":!0,antialias:!1,"clear-alpha":0,"tone-mapping":B(0),"output-color-space":B(J),dpr:1,"fps-limit":60,"render-mode":`always`},{default:u(()=>[P(Tp,{theme:t.theme,cards:t.cards,onOpened:i,onStage:a[0]||=e=>r(`stage`,e)},null,8,[`theme`,`cards`])]),_:1},8,[`tone-mapping`,`output-color-space`])]))}}),Op=.08;function kp(e){let{sizes:t,renderer:n}=Mr(),{invalidate:a}=n;Oi();let o=j(null),s=null,c=null,l=C(()=>{let e=$d(),{height:n}=ef(t.width.value,t.height.value,e);return tf(n)});return r(()=>{let e=o.value;if(!e||!c)return;let n=$d(),{width:r}=ef(t.width.value,t.height.value,n);e.position.x=-r/2+Op*r+c.cardModel.dimensions.width/2,a()}),i(()=>{if(c=aa(e.theme),!c){console.error(`[CardVisualizer] Unknown pack theme "${e.theme}".`);return}let t=e.mainImg??null;Ea([c.cardModel.frameImg,t].filter(e=>!!e),n.instance??null).then(()=>a()),s=cs({title:e.title,artwork:t,cardModel:c.cardModel,onChange:()=>a()}),c.cardModel.frameImg&&Ba(c.cardModel.frameImg).then(()=>a()),s.setFlip(1),o.value=s.group}),re(()=>{o.value=null,s?.dispose(),Da(),Va(),s=null,c=null}),{cardGroup:o,cameraZ:l,fov:45}}var Ap=[`position`,`fov`],jp=[`object`],Mp=z({__name:`CardScene`,props:{card:{}},setup(t){let{cardGroup:n,cameraZ:r,fov:i}=kp(t.card);return(t,a)=>(o(),e(v,null,[b(`TresPerspectiveCamera`,{position:[0,0,B(r)],fov:B(i),near:.1,far:1e4},null,8,Ap),B(n)?(o(),e(`primitive`,{key:0,object:B(n)},null,8,jp)):g(``,!0)],64))}}),Np={class:`absolute inset-0`},Pp=z({__name:`CardVisualizer`,props:{card:{}},setup(t){return(n,r)=>(o(),e(`div`,Np,[P(B(Si),{alpha:!0,"premultiplied-alpha":!0,antialias:!1,"clear-alpha":0,"tone-mapping":B(0),"output-color-space":B(J),dpr:1,"render-mode":`on-demand`},{default:u(()=>[P(Mp,{card:t.card},null,8,[`card`])]),_:1},8,[`tone-mapping`,`output-color-space`])]))}}),Fp=new Set([`Shift`,`Control`,`Alt`,`AltGraph`,`Meta`,`CapsLock`]),Ip=T(!1),Lp=!1;typeof window<`u`&&(window.addEventListener(`keydown`,e=>{Fp.has(e.key)||(Lp=!Ip.value,Ip.value=!0)},{capture:!0}),window.addEventListener(`pointermove`,()=>{N()&&(Ip.value=!1)},{passive:!0}),window.addEventListener(`pointerdown`,()=>{Ip.value=!1},{capture:!0,passive:!0}));function Rp(){return S().scheme===`gamepad`&&(Ip.value=!0),{driving:Ip,tookOver:()=>Lp}}var zp={class:`fixed inset-0 z-interface`},Bp={class:`absolute inset-x-0 top-0 mx-auto aspect-video h-full max-w-full`},Vp={class:`absolute bottom-[15%] left-[calc(8%+12rem)] z-10 -translate-x-1/2`},Hp={key:0,class:`pointer-events-none absolute inset-x-0 top-0 mx-auto aspect-video h-full max-w-full`},Up={class:`pointer-events-auto absolute bottom-10 left-1/2 z-10 -translate-x-1/2`},Wp={class:`pointer-events-none absolute inset-x-0 top-(--frame-offset-y) mx-auto aspect-video h-[calc(var(--safezone)*100%)] max-w-[calc(var(--safezone)*100%)]`},Gp=z({__name:`BoosterPacks`,props:{pack:{},card:{}},emits:[`hideInterface`],setup(t,{emit:r}){let a=t,l=r;_(),U(()=>!0);let{sendNui:d}=n(),f=C(()=>a.pack?.theme??`unity-1`),m=T([]),h=T(!1),y=T(`wait`),{driving:x}=Rp(),S={key:`Escape`,pad:`b`},E=C(()=>{let e={label:a.card||h.value?O(`close`):O(`layouts.words.leave`),keys:[S]};return a.card?[e]:y.value===`tear`?[{label:O(`booster_packs.hints.tear`),keys:[{key:`ArrowRight`,pad:`dpad_right`}]},e]:y.value===`flip`?[{label:O(`layouts.words.flip`),keys:[{key:`Enter`,pad:`a`}]},e]:[e]}),D=async()=>{h.value=!0;let e=await d(`boosterPack_collectCards`,{packId:a.pack?.id??``},{mockData:{cards:a.pack?.cards??[]}});m.value=e.data?.cards??a.pack?.cards??[]},k=()=>l(`hideInterface`),A=e=>{e.key===`Escape`&&l(`hideInterface`)};return i(()=>window.addEventListener(`keydown`,A)),re(()=>window.removeEventListener(`keydown`,A)),(n,r)=>(o(),e(`div`,zp,[t.card?(o(),e(v,{key:0},[r[1]||=b(`div`,{class:`absolute inset-y-0 left-0 w-2/3 bg-gradient-to-r from-black/80 to-transparent`},null,-1),b(`div`,Bp,[P(Pp,{card:t.card},null,8,[`card`]),b(`div`,Vp,[P(B(p),{label:B(O)(`booster_packs.close`),variant:`light`,size:`lg`,sound:`close`,onClick:k},null,8,[`label`])])])],64)):(o(),e(v,{key:1},[P(Dp,{theme:f.value,cards:m.value,onOpened:D,onStage:r[0]||=e=>y.value=e},null,8,[`theme`,`cards`]),P(c,{appear:``,name:`m-fade`},{default:u(()=>[h.value?(o(),e(`div`,Hp,[b(`div`,Up,[P(B(p),{label:B(O)(`booster_packs.close`),variant:`light`,size:`lg`,sound:`close`,onClick:k},null,8,[`label`])])])):g(``,!0)]),_:1})],64)),b(`div`,Wp,[P(c,{name:`m-fade`},{default:u(()=>[B(x)?(o(),w(B(s),{key:0,hints:E.value,class:`absolute bottom-8 right-12 z-10`},null,8,[`hints`])):g(``,!0)]),_:1})])]))}});export{Gp as default};