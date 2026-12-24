import{B as e,I as t,R as n,a as r,n as i,o as a,t as o}from"./VoiceListener-C6p8NyV8.js";import{fd as s,zs as c}from"./index-Dth1_32w.js";import{n as l,r as u,t as d}from"./mediabunnyLoader-ByWdWFbb.js";var f=e=>e instanceof HTMLCanvasElement,p=`precision mediump float;

varying highp vec2 texture_coords;

uniform sampler2D u_image;
uniform vec2 u_texel;

void main()
{
		vec3 sum = vec3(0.0);

		for (int x = 0; x < 4; x++) {
				for (int y = 0; y < 4; y++) {
						sum += texture2D(u_image, texture_coords + (vec2(float(x), float(y)) - 1.5) * 2.0 * u_texel).rgb;
				}
		}

		gl_FragColor = vec4(sum / 16.0, 1.0);
}
`,m=`precision highp float;

varying highp vec2 texture_coords;

uniform sampler2D u_image;
uniform sampler2D u_blur;
uniform vec4 u_p[6];
uniform vec2 u_blur_texel;
uniform vec2 u_resolution;
uniform float u_time;

float luma(vec3 c)
{
		return dot(c, vec3(0.2126, 0.7152, 0.0722));
}

float hash(vec2 p)
{
		vec3 p3 = fract(vec3(p.xyx) * 0.1031);
		p3 += dot(p3, p3.yzx + 33.33);
		return fract((p3.x + p3.y) * p3.z);
}

vec3 soft(vec2 uv)
{
		vec3 sum = vec3(0.0);

		for (int x = -1; x <= 1; x++) {
				for (int y = -1; y <= 1; y++) {
						sum += texture2D(u_blur, uv + vec2(float(x), float(y)) * u_blur_texel * 1.5).rgb;
				}
		}

		return sum / 9.0;
}

vec3 chroma(vec4 tint)
{
		return (tint.rgb - luma(tint.rgb)) * tint.a;
}

void main()
{
		vec2 uv = texture_coords;
		vec2 q = gl_FragCoord.xy / u_resolution;
		float glow = u_p[4].x;
		float miniature = u_p[4].y;
		float leak = u_p[4].z;
		float grain = u_p[4].w;
		float vignette = u_p[5].x;
		float retro = u_p[5].y;
		vec3 c;

		if (retro > 0.0) {
				float line = floor(gl_FragCoord.y / 3.0);
				uv.x += (hash(vec2(line, floor(u_time * 24.0))) - 0.5) * retro * 0.004;
				vec2 shift = vec2(retro * 0.005, 0.0);
				c = vec3(texture2D(u_image, uv + shift).r, texture2D(u_image, uv).g, texture2D(u_image, uv - shift).b);
		} else {
				c = texture2D(u_image, uv).rgb;
		}

		vec3 blurred = (glow > 0.0 || miniature > 0.0) ? soft(uv) : c;

		if (miniature > 0.0) {
				float band = smoothstep(0.08, 0.38, abs(q.y - 0.5));
				c = mix(c, blurred, band * miniature);
				c = mix(vec3(luma(c)), c, 1.0 + miniature * 0.35);
		}

		c = max(c, 0.0) * exp2(u_p[0].x * 1.5);

		float l = luma(c);
		c += u_p[0].z * 0.35 * smoothstep(0.4, 1.0, l);
		c += u_p[0].w * 0.8 * l * (1.0 - smoothstep(0.0, 0.6, l));

		vec3 cc = clamp(c, 0.0, 1.0);
		c = u_p[0].y >= 0.0 ? mix(c, cc * cc * (3.0 - 2.0 * cc), u_p[0].y) : mix(c, vec3(0.5), -u_p[0].y * 0.5);

		float saturation = u_p[1].x;
		if (saturation > 0.0) {
				float spread = max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b));
				saturation *= 1.3 - clamp(spread, 0.0, 1.0);
		}
		c = mix(vec3(luma(c)), c, 1.0 + saturation);
		c *= vec3(1.0 + u_p[1].y * 0.12, 1.0, 1.0 - u_p[1].y * 0.12);
		c *= vec3(1.0 + u_p[1].z * 0.05, 1.0 - u_p[1].z * 0.08, 1.0 + u_p[1].z * 0.05);

		l = clamp(luma(c), 0.0, 1.0);
		c += chroma(u_p[2]) * (1.0 - l) * 0.7;
		c += chroma(u_p[3]) * l * 0.7;
		c = mix(c, c * 0.82 + 0.1, u_p[1].w);

		if (glow > 0.0) {
				vec3 bright = max(blurred - 0.5, 0.0) * 2.0;
				c += bright * vec3(1.15, 0.95, 0.85) * glow;
				c = mix(c, 1.0 - (1.0 - c) * (1.0 - blurred), glow * 0.3);
		}

		if (leak > 0.0) {
				float t = u_time * 0.07;
				vec2 a = vec2(-0.05 + 0.08 * sin(t), 0.75 + 0.15 * cos(t * 1.3));
				vec2 b = vec2(1.05, 0.2 + 0.15 * sin(t * 0.8));
				float spot = exp(-dot(q - a, q - a) * 5.0) + 0.7 * exp(-dot(q - b, q - b) * 7.0);
				c = 1.0 - (1.0 - clamp(c, 0.0, 1.0)) * (1.0 - vec3(1.0, 0.42, 0.12) * spot * leak);
		}

		if (retro > 0.0) {
				c *= 1.0 - retro * 0.3 * (0.5 + 0.5 * sin(gl_FragCoord.y * 2.0944));
				c = mix(c, vec3(luma(c)), retro * 0.25) + vec3(0.02, 0.0, 0.04) * retro;
		}

		vec2 p = (q - 0.5) * 1.41421;
		c *= 1.0 - vignette * 0.85 * smoothstep(0.35, 1.0, length(p));

		if (grain > 0.0) {
				vec2 seed = gl_FragCoord.xy + mod(floor(u_time * 24.0), 61.0) * vec2(37.0, 17.0);
				float noise = hash(seed) + hash(seed + 71.3) - 1.0;
				float lg = clamp(luma(c), 0.0, 1.0);
				c += noise * grain * 0.2 * (1.0 - abs(lg * 2.0 - 1.0) * 0.6);
		}

		gl_FragColor = vec4(clamp(c, 0.0, 1.0), 1.0);
}
`,h=`attribute vec2 a_position;
attribute vec2 a_texcoord;

// 1 for the pass that reads the game view: CFX_BIND_GAME_VIEW gives it top row first, GL reads the bottom row first.
uniform float u_flip_y;

varying vec2 texture_coords;

void main() {
	gl_Position = vec4(a_position, 0.0, 1.0);

	texture_coords = vec2(a_texcoord.x, abs(u_flip_y - a_texcoord.y));
}`,g=`precision mediump float;

varying highp vec2 texture_coords;

uniform sampler2D external_texture;

void main()
{
		gl_FragColor = texture2D(external_texture, texture_coords);
}
`,_=24,v=8,y=5,b=6,x=0,S=1,C=new Float32Array([-1,-1,1,-1,-1,1,1,1]),w=new Float32Array([0,0,1,0,0,1,1,1]),T=new Uint8Array([255,0,0,255]);function E(e,t,n){let r=e.createShader(t);if(!r)throw Error(`Could not create shader`);if(e.shaderSource(r,n),e.compileShader(r),!e.getShaderParameter(r,e.COMPILE_STATUS)){let t=e.getShaderInfoLog(r)??`Unknown shader compile error`;throw e.deleteShader(r),Error(t)}return r}function D(e){let t=e.createTexture();if(!t)throw Error(`Could not create main texture`);return e.bindTexture(e.TEXTURE_2D,t),e.texImage2D(e.TEXTURE_2D,0,e.RGBA,1,1,0,e.RGBA,e.UNSIGNED_BYTE,T),e.texParameterf(e.TEXTURE_2D,e.TEXTURE_MAG_FILTER,e.NEAREST),e.texParameterf(e.TEXTURE_2D,e.TEXTURE_MIN_FILTER,e.NEAREST),e.texParameterf(e.TEXTURE_2D,e.TEXTURE_WRAP_S,e.CLAMP_TO_EDGE),e.texParameterf(e.TEXTURE_2D,e.TEXTURE_WRAP_T,e.CLAMP_TO_EDGE),e.texParameterf(e.TEXTURE_2D,e.TEXTURE_WRAP_T,c),t}function O(e,t){let n=e.createTexture(),r=e.createFramebuffer();if(!n||!r)throw Error(`Could not create render target`);return e.activeTexture(e.TEXTURE0+t),e.bindTexture(e.TEXTURE_2D,n),e.texImage2D(e.TEXTURE_2D,0,e.RGBA,1,1,0,e.RGBA,e.UNSIGNED_BYTE,null),e.texParameteri(e.TEXTURE_2D,e.TEXTURE_MIN_FILTER,e.LINEAR),e.texParameteri(e.TEXTURE_2D,e.TEXTURE_MAG_FILTER,e.LINEAR),e.texParameteri(e.TEXTURE_2D,e.TEXTURE_WRAP_S,e.CLAMP_TO_EDGE),e.texParameteri(e.TEXTURE_2D,e.TEXTURE_WRAP_T,e.CLAMP_TO_EDGE),e.bindFramebuffer(e.FRAMEBUFFER,r),e.framebufferTexture2D(e.FRAMEBUFFER,e.COLOR_ATTACHMENT0,e.TEXTURE_2D,n,0),e.bindFramebuffer(e.FRAMEBUFFER,null),e.activeTexture(e.TEXTURE0),{texture:n,framebuffer:r}}function k(e){let t=e.createBuffer(),n=e.createBuffer();if(!t||!n)throw Error(`Could not create render buffers`);return e.bindBuffer(e.ARRAY_BUFFER,t),e.bufferData(e.ARRAY_BUFFER,C,e.STATIC_DRAW),e.bindBuffer(e.ARRAY_BUFFER,n),e.bufferData(e.ARRAY_BUFFER,w,e.STATIC_DRAW),{vertexBuffer:t,texcoordBuffer:n}}function A(e,t){let n=E(e,e.VERTEX_SHADER,h),r=E(e,e.FRAGMENT_SHADER,t),i=e.createProgram();if(!i)throw Error(`Could not create program`);if(e.attachShader(i,n),e.attachShader(i,r),e.bindAttribLocation(i,x,`a_position`),e.bindAttribLocation(i,S,`a_texcoord`),e.linkProgram(i),e.deleteShader(n),e.deleteShader(r),!e.getProgramParameter(i,e.LINK_STATUS)){let t=e.getProgramInfoLog(i)??`Unknown program link error`;throw e.deleteProgram(i),Error(t)}return i}var j=class{quality=1;xOffset=0;yOffset=0;viewport={x:0,y:0,width:0,height:0};canvasSize={width:0,height:0};canvas=null;gl=null;mainProgram=null;mainTexture=null;paused=!1;animationFrame=null;recording=!1;destroyed=!1;ready=!1;vertexBuffer=null;texcoordBuffer=null;effects=new Float32Array(_);fxProgram=null;blurProgram=null;imageTarget=null;blurTarget=null;blurWidth=1;blurHeight=1;fxUniforms=null;blurTexelUniform=null;imageWidth=0;imageHeight=0;_stopRecording=null;constructor(e){if(l(),!e)throw Error(`No canvas`);let t=e.getContext(`webgl2`,{antialias:!1,depth:!1,alpha:!1,stencil:!1,desynchronized:!1,preserveDrawingBuffer:!0,powerPreference:`high-performance`});if(!t)throw Error(`Could not get WebGL context`);this.gl=t,this.canvas=e;let n=A(t,g);this.mainTexture=D(t);let{vertexBuffer:r,texcoordBuffer:i}=k(t);this.mainProgram=n,this.vertexBuffer=r,this.texcoordBuffer=i,t.useProgram(n),t.uniform1i(t.getUniformLocation(n,`external_texture`),0),t.uniform1f(t.getUniformLocation(n,`u_flip_y`),1);let a=A(t,m),o=A(t,p);this.fxProgram=a,this.blurProgram=o,t.useProgram(a),t.uniform1i(t.getUniformLocation(a,`u_image`),y),t.uniform1i(t.getUniformLocation(a,`u_blur`),b),this.fxUniforms={params:t.getUniformLocation(a,`u_p[0]`),blurTexel:t.getUniformLocation(a,`u_blur_texel`),resolution:t.getUniformLocation(a,`u_resolution`),time:t.getUniformLocation(a,`u_time`)},t.useProgram(o),t.uniform1i(t.getUniformLocation(o,`u_image`),y),this.blurTexelUniform=t.getUniformLocation(o,`u_texel`),this.imageTarget=O(t,y),this.blurTarget=O(t,b),t.bindBuffer(t.ARRAY_BUFFER,r),t.vertexAttribPointer(x,2,t.FLOAT,!1,0,0),t.enableVertexAttribArray(x),t.bindBuffer(t.ARRAY_BUFFER,i),t.vertexAttribPointer(S,2,t.FLOAT,!1,0,0),t.enableVertexAttribArray(S),this.resize(window.innerWidth,window.innerHeight),this.animationFrame=requestAnimationFrame(this.render)}pause(){this.paused=!0,this.animationFrame&&=(cancelAnimationFrame(this.animationFrame),null)}resume(){this.paused&&(this.paused=!1,this.animationFrame=requestAnimationFrame(this.render))}resize(e,t){let{gl:n}=this;if(!n)return;let r=window.innerWidth,i=window.innerHeight,a=Math.min(r/e,i/t),o=e*a,s=t*a,c=(o-r)/2,l=(s-i)/2;n.canvas.width=r,n.canvas.height=i,this.viewport={x:c,y:l,width:r,height:i},n.viewport(c,l,r,i),n.canvas.width=e,n.canvas.height=t,this.canvasSize={width:e,height:t},this.imageWidth=r,this.imageHeight=i,this.blurWidth=Math.max(1,Math.ceil(r/v)),this.blurHeight=Math.max(1,Math.ceil(i/v));for(let[e,t,a,o]of[[this.imageTarget,y,r,i],[this.blurTarget,b,this.blurWidth,this.blurHeight]])e&&(n.activeTexture(n.TEXTURE0+t),n.bindTexture(n.TEXTURE_2D,e.texture),n.texImage2D(n.TEXTURE_2D,0,n.RGBA,a,o,0,n.RGBA,n.UNSIGNED_BYTE,null));n.activeTexture(n.TEXTURE0),this.mainTexture&&n.bindTexture(n.TEXTURE_2D,this.mainTexture),this.applyQuality(),this.applyOffset()}resizeByAspect(e){let t=window.innerWidth,n=window.innerHeight,r=n*e,i=t/e;r>t?r=t:i=n,this.resize(r,i)}setQuality(e){let{canvasSize:t}=this;this.quality=e,this.resize(t.width,t.height)}setXOffset(e){let{canvasSize:t}=this;this.xOffset=-e,this.resize(t.width,t.height)}setYOffset(e){let{canvasSize:t}=this;this.yOffset=e,this.resize(t.width,t.height)}applyQuality(){let{gl:e,quality:t,viewport:n,canvasSize:r}=this;if(!e)return;let i=n.x*t,a=n.y*t,o=n.width*t,s=n.height*t;e.viewport(i,a,o,s),e.canvas.width=r.width*t,e.canvas.height=r.height*t}applyOffset(){let{gl:e,xOffset:t,yOffset:n}=this;if(!e)return;let r=window.innerWidth,i=window.innerHeight,[a,o,s,c]=e.getParameter(e.VIEWPORT),l=a*2+r,u=o*2+i,d=a+(r-l)*t,f=o+(i-u)*n;this.viewport={x:d,y:f,width:s,height:c},e.viewport(d,f,s,c)}destroy(t=!1){if(this.destroyed=!0,this.animationFrame&&=(cancelAnimationFrame(this.animationFrame),null),this._stopRecording&&(e(`info`,`GameRender destroyed, stopping recording`),this._stopRecording()),!t&&this.gl?.canvas&&`remove`in this.gl.canvas&&this.gl.canvas.remove(),this.gl){let e=this.gl;this.mainTexture&&e.deleteTexture(this.mainTexture),this.vertexBuffer&&e.deleteBuffer(this.vertexBuffer),this.texcoordBuffer&&e.deleteBuffer(this.texcoordBuffer),this.mainProgram&&e.deleteProgram(this.mainProgram);for(let t of[this.fxProgram,this.blurProgram])t&&e.deleteProgram(t);for(let t of[this.imageTarget,this.blurTarget])t&&(e.deleteFramebuffer(t.framebuffer),e.deleteTexture(t.texture));e.getExtension(`WEBGL_lose_context`)?.loseContext(),this.gl=null,this.mainProgram=null,this.mainTexture=null,this.vertexBuffer=null,this.texcoordBuffer=null,this.fxProgram=null,this.blurProgram=null,this.imageTarget=null,this.blurTarget=null,this.fxUniforms=null}}async takePhoto(){let{gl:e,canvas:t,destroyed:r}=this;if(r)throw Error(`GameRender is destroyed; can't take photo`);if(!e||!t)throw Error(`GameRender has not yet been initialized`);await n(`Camera`,{action:`toggleHud`,toggled:!1});let i=s.value?.imageOptions,a=await new Promise(e=>{t.toBlob(e,i?.mime||`image/webp`,i?.quality||.95)});return n(`Camera`,{action:`toggleHud`,toggled:!0}),a}startRecording(c){let{gl:p,canvas:m,destroyed:h}=this;if(h){console.error(`GameRender is destroyed; can't record video`);return}if(!p||!m){console.warn(`GameRender has not yet been initialized`);return}if(this.recording){console.error(`Already recording`);return}let g=d();if(!g){console.warn(`GameRender: video encoder is still loading; try again`),l();return}let{AudioBufferSource:_,BufferTarget:v,CanvasSource:y,Output:b,WebMOutputFormat:x}=g,S=s.value?.videoOptions,C=S?.fps??24,w=(S?.bitrate??400)*1e3,T=(S?.audioBitrate??128)*1e3,E=S?.size??25,D=S?.duration??60,O=S?.variableBitrate!==!1,k=m,A=null,j=!1;if(!f(m)){let e=new OffscreenCanvas(m.width,m.height);if(k=e,A=e.getContext(`2d`,{alpha:!1}),!A){console.error(`GameRender: Failed to create recording canvas`);return}}let M=new AudioContext,N=new MediaStreamAudioDestinationNode(M),P=M.createGain(),F=M.createOscillator(),I=M.createGain(),L=M.createGain(),R=null;I.gain.value=0,L.gain.value=0,F.connect(I),I.connect(P),P.connect(N),L.connect(M.destination),F.start(),r(`GameRender`).then(e=>{e&&!j&&M.createMediaStreamSource(e).connect(P)}).catch(e=>{console.warn(`GameRender: Failed to attach microphone stream`,e)});let z=o(`GameRender`,M,P).catch(e=>{console.warn(`GameRender: Failed to start nearby voice listener`,e)}),B=N.stream.getAudioTracks()[0],V=new y(k,{codec:`vp9`,bitrate:w,bitrateMode:O?`variable`:`constant`}),H=new _({codec:`opus`,bitrate:T}),U=new v,W=new b({format:new x,target:U});W.addVideoTrack(V,{frameRate:C}),W.addAudioTrack(H),this.recording=!0;let G=null,K=null,q=!1,J=Promise.resolve(),Y=[],X=0,Z=0,ee=e=>{J=J.then(()=>H.add(e)).catch(e=>{console.warn(`GameRender: Audio encoder error`,e)})},Q=()=>{if(!Y.length)return;let e=Y[0].numberOfChannels,t=Y[0].sampleRate,n=Y.reduce((e,t)=>e+t.length,0),r=M.createBuffer(e,n,t),i=0;for(let t of Y){for(let n=0;n<e;n++)r.copyToChannel(t.getChannelData(n),n,i);i+=t.length}Y=[],X=0,ee(r)},te=u(M,e=>{q&&!j&&(Y.length&&(e.numberOfChannels!==Y[0].numberOfChannels||e.sampleRate!==Y[0].sampleRate)&&(console.warn(`GameRender: Audio buffer format changed, flushing current batch`),Q()),Y.push(e),X+=e.duration,X>=.1&&Q())}).then(e=>(R=e,j?(e.port.onmessage=null,e):(P.connect(e),e.connect(L),e))).catch(e=>{throw console.warn(`GameRender: Failed to create audio processor`,e),e}),$=async()=>{if(j)return;j=!0,q=!1,G&&clearInterval(G),K&&clearTimeout(K),z.then(()=>i(`GameRender`)).catch(e=>{console.warn(`GameRender: Failed to stop nearby voice listener`,e)}),a(`GameRender`),R&&(R.port.onmessage=null,R.disconnect()),L.disconnect(),P.disconnect(),I.disconnect(),F.disconnect(),B.stop();let e=!1;try{Q(),await J,W.state===`started`?(await W.finalize(),e=!0):console.warn(`GameRender: Output state is ${W.state}, skipping finalize`)}catch(e){console.warn(`GameRender: Failed to finalize recording output`,e)}M.close().catch(e=>{console.warn(`GameRender: Failed to close audio context`,e)}),this.recording=!1,this._stopRecording=null,n(`Camera`,{action:`toggleHud`,toggled:!0}).catch(e=>{console.warn(`GameRender: Failed to restore HUD after recording`,e)}),e&&U.buffer&&U.buffer.byteLength>0?c(new Blob([U.buffer],{type:`video/webm`})):console.warn(e?`GameRender: Recording output buffer is empty`:`GameRender: Recording output was not finalized, skipping callback`)};return this._stopRecording=()=>void $(),U.onwrite=(n,r)=>{let i=r/1e3/1e3;i>=E&&(e(`info`,`Video file size limit reached (${t(i,2)}mb)`),$(),U.onwrite=null)},n(`Camera`,{action:`toggleHud`,toggled:!1}).then(async()=>{try{if(await te,j)return;if(M.state===`suspended`){try{await M.resume()}catch(e){console.warn(`GameRender: Failed to resume audio context`,e)}M.state===`suspended`&&console.warn(`GameRender: Audio context is still suspended after resume attempt`)}await W.start(),q=!0,G=setInterval(()=>{j||(A&&(k.width!==m.width&&(k.width=m.width),k.height!==m.height&&(k.height=m.height),A.drawImage(m,0,0,k.width,k.height)),V.add(Z/C,1/C).catch(e=>{console.warn(`GameRender: Video encoder error`,e),$()}),Z++)},1e3/C),K=setTimeout(()=>{e(`info`,`Recording reached duration limit, stopping it...`),$()},D*1e3)}catch(e){console.warn(`GameRender: Failed to start recording output`,e),$()}}).catch(e=>{console.warn(`GameRender: Failed to hide HUD before recording`,e),$()}),{stop:()=>this.stopRecording(),state:`recording`,stream:N.stream,videoBitsPerSecond:w}}stopRecording(){this._stopRecording&&this._stopRecording()}isReady(){return this.ready}checkReady(){let{gl:e,destroyed:t}=this;if(this.ready)return!0;if(!e||t)return!1;let n=e.drawingBufferWidth,r=e.drawingBufferHeight;if(!n||!r)return!1;let i=new Uint8Array(20),a=[[.5,.5],[.25,.25],[.75,.25],[.25,.75],[.75,.75]];for(let t=0;t<a.length;t++){let[o,s]=a[t];e.readPixels(Math.floor(n*o),Math.floor(r*s),1,1,e.RGBA,e.UNSIGNED_BYTE,i.subarray(t*4,t*4+4))}for(let e=0;e<i.length;e+=4){let t=i[e],n=i[e+1],r=i[e+2],a=i[e+3];if(a>0&&(t!==0||n!==0||r!==0)&&(t!==T[0]||n!==T[1]||r!==T[2]||a!==T[3]))return this.ready=!0,!0}return!1}render=()=>{let{gl:e,mainProgram:t,mainTexture:n,viewport:r,paused:i,destroyed:a}=this;if(!e||!t||!n||i||a)return;e.useProgram(t);let{fxProgram:o,blurProgram:s,imageTarget:c,blurTarget:l,fxUniforms:u}=this;o&&s&&c&&l&&u&&this.effects.some(e=>e!==0)&&(e.bindFramebuffer(e.FRAMEBUFFER,c.framebuffer),e.viewport(0,0,this.imageWidth,this.imageHeight),e.drawArrays(e.TRIANGLE_STRIP,0,4),e.useProgram(s),e.uniform2f(this.blurTexelUniform,1/this.imageWidth,1/this.imageHeight),e.bindFramebuffer(e.FRAMEBUFFER,l.framebuffer),e.viewport(0,0,this.blurWidth,this.blurHeight),e.drawArrays(e.TRIANGLE_STRIP,0,4),e.bindFramebuffer(e.FRAMEBUFFER,null),e.useProgram(o),e.uniform4fv(u.params,this.effects),e.uniform2f(u.blurTexel,1/this.blurWidth,1/this.blurHeight),e.uniform2f(u.resolution,e.drawingBufferWidth,e.drawingBufferHeight),e.uniform1f(u.time,performance.now()/1e3%1e3)),e.viewport(r.x,0,r.width,r.height),e.drawArrays(e.TRIANGLE_STRIP,0,4),e.flush(),this.animationFrame=requestAnimationFrame(this.render)}};export{A as i,m as n,j as r,p as t};