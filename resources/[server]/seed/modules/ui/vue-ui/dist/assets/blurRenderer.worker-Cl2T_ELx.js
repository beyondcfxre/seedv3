(function(){let e=2304;function t(t,n){let r=0;for(let i=0;i<e;i+=4)for(let e=0;e<3;e++){let a=Math.abs(t[i+e]-n[i+e]);a>r&&(r=a)}return r}function n(t){let n=0;for(let r=0;r<e;r+=4)t[r]===0&&t[r+1]===0&&t[r+2]===0&&n++;return n/576}function r(e,t,n,r,i,a,o){if(t!==i||n.length!==a.length)return!1;for(let e=0;e<a.length;e++)if(n[e]!==a[e])return!1;for(let t=0,n=i*o;t<n;t++)if(e[t]!==r[t])return!1;return!0}function i(){return{forced:!0,baseline:null,lastDrawAt:0,strided:0}}function a(e,n,r,i,a,o=1,s=!0){if(e.forced)return`forced`;if(!n||!e.baseline)return`setup`;if(t(n,e.baseline)>=i){if(o>1&&r-e.lastDrawAt<Math.min(60,a)){if(!s)return`strided`;if(e.strided+1<o)return e.strided++,`strided`}return`changed`}return r-e.lastDrawAt>=a?`stale`:null}function o(t,n,r){t.forced=!1,t.lastDrawAt=r,t.strided=0,n&&(t.baseline||=new Uint8Array(e),t.baseline.set(n))}function s(){return{previous:null,streak:0,sinceProbe:0,quiet:0,rate:1}}function c(e,t){return e.streak<6||e.rate<t||e.sinceProbe+1>=4}function l(n,r,i){let a=!1;return n.previous?(a=t(r,n.previous)>=i,n.streak=a?n.streak+1:0,a?(n.quiet<8&&(n.rate*=(1-1/60)**n.quiet),n.rate+=(1-n.rate)/60,n.quiet=0):n.quiet++):n.previous=new Uint8Array(e),n.previous.set(r),a}function u(e,t,n,r){return t>1&&e.rate>=n&&e.rate<r?t:1}function d(){return{ticks:0,presents:0,draws:0,skips:0,forced:0,setup:0,changed:0,stale:0,assumed:0,strided:0,ungated:0,probes:0,blackThumbs:0,probeMs:0,probeMaxMs:0}}let f={resolutionScale:.6,defaultBlurStrength:6,zindex:-1,renderColour:[0,0,0,0],maxBlurSize:20,separableBlurStrength:40,glassDarken:.058,glassDayDarken:.09,glassVibrance:1,glassVibranceChroma:.1,glassVibranceNeutral:.015,separableStrengthScale:.85,sourceTextureLinearFiltering:!0,blurResolutionScale:.5,renderFpsLimit:120,skipUnchanged:!0,changeThreshold:1,maxStaleMs:250,changedStride:2,strideAboveRate:.42,strideBelowRate:.9},p=`
    vec3 toLinear(vec3 c) {
        return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
    }

    vec3 toSrgb(vec3 c) {
        c = clamp(c, 0.0, 1.0);
        return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(0.0031308, c));
    }

    vec3 toOklab(vec3 c) {
        float l = pow(max(0.4122214708 * c.r + 0.5363325363 * c.g + 0.0514459929 * c.b, 0.0), 1.0 / 3.0);
        float m = pow(max(0.2119034982 * c.r + 0.6806995451 * c.g + 0.1073969566 * c.b, 0.0), 1.0 / 3.0);
        float s = pow(max(0.0883024619 * c.r + 0.2817188376 * c.g + 0.6299787005 * c.b, 0.0), 1.0 / 3.0);

        return vec3(
            0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
            1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
            0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
        );
    }

    vec3 fromOklab(vec3 c) {
        float l = c.x + 0.3963377774 * c.y + 0.2158037573 * c.z;
        float m = c.x - 0.1055613458 * c.y - 0.0638541728 * c.z;
        float s = c.x - 0.0894841775 * c.y - 1.2914855480 * c.z;
        l = l * l * l;
        m = m * m * m;
        s = s * s * s;

        return vec3(
            4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
            -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
            -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s
        );
    }
`,m=`
    #ifdef GL_FRAGMENT_PRECISION_HIGH
    precision highp float;
    #else
    precision mediump float;
    #endif
    varying vec2 v_texcoord;
    uniform sampler2D u_texture;
    uniform vec2 u_resolution;
    uniform vec2 u_direction;
    uniform float u_blurStrength;
    uniform float u_vibrance;
    uniform float u_vibranceChroma;
    uniform float u_vibranceNeutral;

    const int blurSizing = ${f.maxBlurSize};

    float gaussian(float x, float sigma) {
        return exp(-(x * x) / (2.0 * sigma * sigma)) / (sqrt(2.0 * 3.14159) * sigma);
    }
${p}
    // The taps are averaged in Oklab, not in the frame's sRGB: a mean there keeps the lightness and the hue the eye sees, where
    // an sRGB mean darkens and greys the meeting of two colours (a neon against the night sky). Each pass reads and writes sRGB.
    vec4 tap(vec2 uv) {
        vec4 c = texture2D(u_texture, uv);
        return vec4(toOklab(toLinear(c.rgb)), c.a);
    }

    bool inGamut(vec3 lab) {
        vec3 c = fromOklab(lab);

        return all(greaterThanEqual(c, vec3(-0.0005))) && all(lessThanEqual(c, vec3(1.0005)));
    }

    // The warm hues the vibrance leaves alone, in Oklab degrees: orange to yellow (GTA's sunlight casts measured at 77-91 deg),
    // fully within warmSpared of warmHue, raised again past warmSpared + warmFade (red-orange and yellow-green).
    const float warmHue = 70.0;
    const float warmSpared = 45.0;
    const float warmFade = 30.0;

    // The vibrance, on the last pass only (u_vibrance 0 on the first): a dull colour gets its chroma raised up to x (1 + u_vibrance),
    // a grey (under u_vibranceNeutral) and an already vivid colour (from u_vibranceChroma) keep their own, and the lightness never
    // moves. The orange and yellow hues keep their own too, as a photo vibrance spares the skin tones: GTA's sun is warm, and its cast
    // on asphalt, sand and walls turned the glass orange once raised (nov. 2026). A colour pushed out of the screen's gamut has its
    // chroma brought back to the edge, same lightness and hue, instead of a channel clipped (which turns a red pink).
    vec3 vibrant(vec3 lab) {
        float chroma = length(lab.yz);
        float fromWarm = abs(mod(degrees(atan(lab.z, lab.y)) - warmHue + 180.0, 360.0) - 180.0);
        float gain = 1.0 + u_vibrance
            * smoothstep(u_vibranceNeutral, 2.0 * u_vibranceNeutral, chroma)
            * (1.0 - smoothstep(0.0, u_vibranceChroma, chroma))
            * smoothstep(warmSpared, warmSpared + warmFade, fromWarm);

        if (gain <= 1.0) return lab;

        if (!inGamut(vec3(lab.x, lab.yz * gain))) {
            float low = 1.0;
            float high = gain;

            for (int i = 0; i < 6; i++) {
                float mid = (low + high) * 0.5;

                if (inGamut(vec3(lab.x, lab.yz * mid))) {
                    low = mid;
                } else {
                    high = mid;
                }
            }

            gain = low;
        }

        return vec3(lab.x, lab.yz * gain);
    }

    void main() {
        float radius = min(u_blurStrength, float(blurSizing));
        float sigma = max(u_blurStrength / 3.0, 0.0001);
        float centerWeight = gaussian(0.0, sigma);
        vec4 blurredColor = tap(v_texcoord) * centerWeight;
        float totalWeight = centerWeight;

        for (int i = 1; i <= blurSizing; i += 2) {
            float fi = float(i);
            if (fi > radius) continue;

            float fiNext = min(fi + 1.0, radius);
            float weightA = gaussian(fi, sigma);
            float weightB = fiNext > fi ? gaussian(fiNext, sigma) : 0.0;
            float pairWeight = weightA + weightB;
            if (pairWeight <= 0.0) continue;

            float lerpFactor = weightB / pairWeight;
            float sampleOffset = fi + lerpFactor;
            vec2 offset = u_direction * (sampleOffset / u_resolution);

            blurredColor += tap(v_texcoord + offset) * pairWeight;
            blurredColor += tap(v_texcoord - offset) * pairWeight;
            totalWeight += 2.0 * pairWeight;
        }

        vec4 blurred = blurredColor / max(totalWeight, 0.0001);
        vec3 lab = u_vibrance > 0.0 ? vibrant(blurred.rgb) : blurred.rgb;

        gl_FragColor = vec4(toSrgb(fromOklab(lab)), blurred.a);
    }
`,h=`
    #ifdef GL_FRAGMENT_PRECISION_HIGH
    precision highp float;
    #else
    precision mediump float;
    #endif
    varying vec2 v_texcoord;
    uniform sampler2D u_texture;
    uniform vec2 u_halfSize;
    uniform mat3 u_screenToLocal;
    uniform float u_borderRadius;
    uniform vec4 u_clipRect;
    uniform float u_opacity;
    uniform float u_fade;
    uniform vec4 u_edgeBand;
    uniform vec3 u_edgeAlpha;
    uniform float u_sector;
    uniform vec4 u_sectorRing;
    uniform vec4 u_sectorEdges;
    uniform float u_pass;
    uniform vec2 u_tintNight;
    uniform vec2 u_tintDay;
    uniform vec4 u_tapRect;
    uniform float u_darken;
    uniform float u_dayDarken;

    // How far the frame under the glass is from a dark one (0) to a bright one (1): nine points of the blurred frame, over
    // what shows of the glass. The whole glass takes one tint.
    float glassDay() {
        float sum = 0.0;

        for (int y = 0; y < 3; y++) {
            for (int x = 0; x < 3; x++) {
                vec2 at = u_tapRect.xy + u_tapRect.zw * (vec2(float(x), float(y)) * 2.0 + 1.0) / 6.0;

                sum += dot(texture2D(u_texture, at).rgb, vec3(0.2126, 0.7152, 0.0722));
            }
        }

        return smoothstep(0.15, 0.55, sum / 9.0);
    }
${p}
    // Towards black in Oklab: lightness and chroma x (1 - glassDarken) x (1 - glassDayDarken x day), which is linear light x the
    // cube of that.
    vec3 darkened(vec3 c, float day) {
        return toSrgb(toLinear(c) * pow((1.0 - u_darken) * (1.0 - u_dayDarken * day), 3.0));
    }

    float roundedBoxSDF(vec2 centerPosition, vec2 size, float radius) {
        return length(max(abs(centerPosition) - size + radius, 0.0)) - radius;
    }

    void main() {
        vec2 pixelCoord = gl_FragCoord.xy;
        if (
            pixelCoord.x < u_clipRect.x ||
            pixelCoord.x > u_clipRect.z ||
            pixelCoord.y < u_clipRect.y ||
            pixelCoord.y > u_clipRect.w
        ) {
            discard;
        }

        vec3 localHomogeneous = u_screenToLocal * vec3(pixelCoord, 1.0);
        if (abs(localHomogeneous.z) < 0.000001) discard;
        vec2 localPosition = localHomogeneous.xy / localHomogeneous.z;
        float clampedRadius = clamp(u_borderRadius, 0.0, min(u_halfSize.x, u_halfSize.y));

        float distance = roundedBoxSDF(localPosition, u_halfSize, clampedRadius);

        // A ring sector around the element's centre, its straight edges set back from the radius by the offset.
        if (u_sector > 0.5) {
            float radius = length(localPosition);
            float fromStart = u_sectorEdges.x * localPosition.y - u_sectorEdges.y * localPosition.x;
            float toEnd = localPosition.x * u_sectorEdges.w - localPosition.y * u_sectorEdges.z;
            float edge = u_sectorRing.w > 0.5 ? max(fromStart, toEnd) : min(fromStart, toEnd);
            distance = max(max(radius - u_sectorRing.x, u_sectorRing.y - radius), u_sectorRing.z - edge);
        }

        // The edge is one pixel of the canvas wide, not a hard cut: the canvas is smaller than the screen, and the tint is drawn here,
        // so a hard edge shows as steps on every glass. All of it inside the shape: past it, the tint shows as a ring round the element.
        float coverage = clamp(-distance, 0.0, 1.0);
        if (coverage <= 0.0) discard;

        // Fade-top: the blur is drawn with an alpha growing from 0 at the element's top edge (local y is -halfSize.y there, the
        // quad's corners are mapped top-first) to 1 at its bottom, so the sharp game shows through and the frame blurs progressively.
        if (u_fade > 0.5) {
            coverage *= smoothstep(0.0, 1.0, (localPosition.y + u_halfSize.y) / (2.0 * u_halfSize.y));
        }

        // The mask of a scroll box above: the same curve as useScrollFade on its two edges, the box's start and end in u_edgeBand.xy.
        if (u_edgeAlpha.z > 0.5) {
            float position = u_edgeAlpha.z > 1.5 ? pixelCoord.y : pixelCoord.x;
            coverage *= mix(u_edgeAlpha.x, 1.0, smoothstep(0.0, 1.0, abs(position - u_edgeBand.x) / u_edgeBand.w));
            coverage *= mix(u_edgeAlpha.y, 1.0, smoothstep(0.0, 1.0, abs(position - u_edgeBand.y) / u_edgeBand.z));
        }

        // The tint, drawn over the blur of every glass (premultiplied, as the canvas is). Both are darkened alike before they meet.
        if (u_pass > 0.5) {
            float day = u_tintNight == u_tintDay && u_dayDarken <= 0.0 ? 0.0 : glassDay();
            vec2 tint = mix(u_tintNight, u_tintDay, day);

            gl_FragColor = vec4(darkened(vec3(tint.x), day) * tint.y, tint.y) * (u_opacity * coverage);
            return;
        }

        vec4 game = texture2D(u_texture, v_texcoord);
        float day = u_dayDarken > 0.0 ? glassDay() : 0.0;

        gl_FragColor = vec4(darkened(game.rgb, day), game.a) * (u_opacity * coverage);
    }
`,g=`
    attribute vec2 a_position;
    attribute vec2 a_texcoord;
    // 1 for a pass that reads the game view: CFX_BIND_GAME_VIEW gives it top row first, GL reads the bottom row first.
    uniform float u_flipY;
    varying vec2 v_texcoord;
    void main() {
        gl_Position = vec4(a_position, 0.0, 1.0);
        v_texcoord = vec2(a_texcoord.x, abs(u_flipY - a_texcoord.y));
    }
`;function _(e,t,n){let r=e.createShader(t);return r?(e.shaderSource(r,n),e.compileShader(r),r):null}let v=0x47d87380;function y(e){let t=e.createTexture();if(!t)return null;let n=new Uint8Array([0,0,255,255]),r=f.sourceTextureLinearFiltering?e.LINEAR:e.NEAREST;return e.bindTexture(e.TEXTURE_2D,t),e.texImage2D(e.TEXTURE_2D,0,e.RGBA,1,1,0,e.RGBA,e.UNSIGNED_BYTE,n),e.texParameterf(e.TEXTURE_2D,e.TEXTURE_MAG_FILTER,r),e.texParameterf(e.TEXTURE_2D,e.TEXTURE_MIN_FILTER,r),e.texParameterf(e.TEXTURE_2D,e.TEXTURE_WRAP_S,e.CLAMP_TO_EDGE),e.texParameterf(e.TEXTURE_2D,e.TEXTURE_WRAP_T,e.CLAMP_TO_EDGE),e.texParameterf(e.TEXTURE_2D,e.TEXTURE_WRAP_T,v),t}function ee(e){let t=e.createBuffer();if(!t)return null;e.bindBuffer(e.ARRAY_BUFFER,t),e.bufferData(e.ARRAY_BUFFER,new Float32Array([-1,-1,1,-1,-1,1,1,1]),e.STATIC_DRAW);let n=e.createBuffer();return n?(e.bindBuffer(e.ARRAY_BUFFER,n),e.bufferData(e.ARRAY_BUFFER,new Float32Array([0,0,1,0,0,1,1,1]),e.STATIC_DRAW),{vertexBuff:t,texBuff:n}):null}function b(e,t,n,r){let i=e.createProgram();if(!i)return null;let a=r??_(e,e.VERTEX_SHADER,g),o=_(e,e.FRAGMENT_SHADER,t);return!a||!o?null:(e.attachShader(i,a),e.attachShader(i,o),e.linkProgram(i),{program:i,vertexShader:a,fragmentShader:o,uniformMap:n})}function x(e,t){if(!t)return null;let{program:n,vertexShader:r,fragmentShader:i,uniformMap:a}=t;if(!e.getProgramParameter(n,e.LINK_STATUS)){let t=e.getShaderInfoLog(r),a=e.getShaderInfoLog(i);return t&&console.error(t),a&&console.error(a),console.error(`Unable to initialize the shader program: `+e.getProgramInfoLog(n)),null}let o={};for(let t of Object.keys(a))o[t]=e.getUniformLocation(n,a[t]);return{program:n,attribLocations:{position:e.getAttribLocation(n,`a_position`),texcoord:e.getAttribLocation(n,`a_texcoord`)},uniformLocations:o}}function S(e,t,n){return x(e,b(e,t,n))}let te={texture:`u_texture`,resolution:`u_resolution`,direction:`u_direction`,blurStrength:`u_blurStrength`,vibrance:`u_vibrance`,vibranceChroma:`u_vibranceChroma`,vibranceNeutral:`u_vibranceNeutral`,flipY:`u_flipY`},ne={texture:`u_texture`,halfSize:`u_halfSize`,screenToLocal:`u_screenToLocal`,borderRadius:`u_borderRadius`,clipRect:`u_clipRect`,opacity:`u_opacity`,fade:`u_fade`,edgeBand:`u_edgeBand`,edgeAlpha:`u_edgeAlpha`,sector:`u_sector`,sectorRing:`u_sectorRing`,sectorEdges:`u_sectorEdges`,pass:`u_pass`,tintNight:`u_tintNight`,tintDay:`u_tintDay`,tapRect:`u_tapRect`,darken:`u_darken`,dayDarken:`u_dayDarken`},re={texture:`u_texture`,flipY:`u_flipY`};function C(e){let t=e.createTexture(),n=e.createFramebuffer();return!t||!n?null:(e.bindTexture(e.TEXTURE_2D,t),e.texParameteri(e.TEXTURE_2D,e.TEXTURE_MAG_FILTER,e.LINEAR),e.texParameteri(e.TEXTURE_2D,e.TEXTURE_MIN_FILTER,e.LINEAR),e.texParameteri(e.TEXTURE_2D,e.TEXTURE_WRAP_S,e.CLAMP_TO_EDGE),e.texParameteri(e.TEXTURE_2D,e.TEXTURE_WRAP_T,e.CLAMP_TO_EDGE),e.texImage2D(e.TEXTURE_2D,0,e.RGBA,1,1,0,e.RGBA,e.UNSIGNED_BYTE,null),e.bindFramebuffer(e.FRAMEBUFFER,n),e.framebufferTexture2D(e.FRAMEBUFFER,e.COLOR_ATTACHMENT0,e.TEXTURE_2D,t,0),e.bindFramebuffer(e.FRAMEBUFFER,null),{texture:t,framebuffer:n,width:1,height:1})}function w(e,t,n,r){(t.width!==n||t.height!==r)&&(t.width=n,t.height=r,e.bindTexture(e.TEXTURE_2D,t.texture),e.texImage2D(e.TEXTURE_2D,0,e.RGBA,n,r,0,e.RGBA,e.UNSIGNED_BYTE,null))}let T=/* @__PURE__ */ new Set,E=0,D=0,O=d(),ie=-1,ae=-1;function k(){let e=O;return O=d(),e}function A(e){f.skipUnchanged=e}function j(e){f.changedStride=Math.max(1,Math.round(e))}function M(e){E=0,D++;for(let t of T){let n=e-t.lastTimestamp;t.lastTimestamp===0||t.intervalMs===0?(t.lastTimestamp=e,t.render()):n>=t.intervalMs&&(t.lastTimestamp=e-n%t.intervalMs,t.render())}T.size&&!E&&(E=requestAnimationFrame(M))}function oe(e){for(let t of T)if(e.lastTimestamp===0&&t.intervalMs===e.intervalMs){e.lastTimestamp=t.lastTimestamp;break}T.add(e),E||=requestAnimationFrame(M)}function se(e){T.delete(e),!T.size&&E&&(cancelAnimationFrame(E),E=0)}let N=/* @__PURE__ */ new WeakMap;function ce(e,t,n){e.bindBuffer(e.ARRAY_BUFFER,t.vertexBuff),e.vertexAttribPointer(n.attribLocations.position,2,e.FLOAT,!1,0,0),e.enableVertexAttribArray(n.attribLocations.position),e.bindBuffer(e.ARRAY_BUFFER,t.texBuff),e.vertexAttribPointer(n.attribLocations.texcoord,2,e.FLOAT,!1,0,0),e.enableVertexAttribArray(n.attribLocations.texcoord)}function le(t){if(N.has(t))return N.get(t)??null;let{gl:n,buffers:r}=t,i=S(n,`
    #ifdef GL_FRAGMENT_PRECISION_HIGH
    precision highp float;
    #else
    precision mediump float;
    #endif
    varying vec2 v_texcoord;
    uniform sampler2D u_texture;

    const int taps = 8;
    const vec2 cellSize = vec2(1.0 / 32.0, 1.0 / 18.0);

    void main() {
        vec3 sum = vec3(0.0);
        for (int y = 0; y < taps; y++) {
            for (int x = 0; x < taps; x++) {
                vec2 offset = (vec2(float(x), float(y)) + 0.5) / float(taps) - 0.5;
                sum += texture2D(u_texture, v_texcoord + offset * cellSize).rgb;
            }
        }
        gl_FragColor = vec4(sum / float(taps * taps), 1.0);
    }
`,{texture:`u_texture`}),a=C(n),o=C(n),c=n.createBuffer(),l=n.createBuffer(),u=null;return i&&a&&o&&r&&c&&l?(w(n,a,32,18),w(n,o,32,18),n.useProgram(i.program),n.uniform1i(i.uniformLocations.texture,0),u={program:i,targets:[a,o],slot:0,pending:!1,tick:-1,thumb:null,fresh:!1,moved:!1,late:!1,tracker:s(),pixels:new Uint8Array(e),pixelBuffers:[c,l],sized:[!1,!1],fences:[null,null]}):console.error(`Failed to create the game view change probe: the glass is drawn on every tick`),N.set(t,u),u}let P=null;function ue(e){P=e}let de=typeof window<`u`,F=0;function fe(t,r){if(r.tick===D)return;r.tick=D,r.fresh=!1,r.moved=!1,r.late=!1;let{gl:i,tex:a,buffers:o}=t;if(!a||!o)return;if(!c(r.tracker,f.strideBelowRate)||r.tracker.quiet>=8&&r.tracker.sinceProbe<1){r.tracker.sinceProbe++;return}let s=performance.now(),u=r.tracker.quiet>=8?200:33;if(de&&r.pending&&s>=F&&s-F<u){r.tracker.sinceProbe++;return}let d=+(r.slot===0),p=r.pending?r.fences[d]:null;if(p){let e=i.clientWaitSync(p,0,0);if(e!==i.ALREADY_SIGNALED&&e!==i.CONDITION_SATISFIED){r.tracker.sinceProbe++,r.late=!0;return}i.deleteSync(p),r.fences[d]=null}r.tracker.sinceProbe=0,de&&(F=s);let m=r.targets[r.slot];if(r.pending){let e=performance.now();i.bindBuffer(i.PIXEL_PACK_BUFFER,r.pixelBuffers[d]),i.getBufferSubData(i.PIXEL_PACK_BUFFER,0,r.pixels),i.bindBuffer(i.PIXEL_PACK_BUFFER,null);let t=performance.now()-e;r.thumb=r.pixels,r.fresh=!0,r.moved=l(r.tracker,r.pixels,f.changeThreshold),P?.(r.pixels,t),n(r.pixels)>=.5&&O.blackThumbs++}i.disable(i.SCISSOR_TEST),i.disable(i.BLEND),i.useProgram(r.program.program),ce(i,o,r.program),i.bindFramebuffer(i.FRAMEBUFFER,m.framebuffer),i.viewport(0,0,32,18),i.activeTexture(i.TEXTURE0),i.bindTexture(i.TEXTURE_2D,a),i.drawArrays(i.TRIANGLE_STRIP,0,4);let h=r.fences[r.slot];h&&i.deleteSync(h),i.bindBuffer(i.PIXEL_PACK_BUFFER,r.pixelBuffers[r.slot]),r.sized[r.slot]||(i.bufferData(i.PIXEL_PACK_BUFFER,e,i.STREAM_READ),r.sized[r.slot]=!0),i.readPixels(0,0,32,18,i.RGBA,i.UNSIGNED_BYTE,0),i.bindBuffer(i.PIXEL_PACK_BUFFER,null),r.fences[r.slot]=i.fenceSync(i.SYNC_GPU_COMMANDS_COMPLETE,0),i.flush(),i.bindFramebuffer(i.FRAMEBUFFER,null),i.viewport(0,0,i.drawingBufferWidth,i.drawingBufferHeight),r.slot=+(r.slot===0),r.pending=!0;let g=performance.now()-s;O.probes++,O.probeMs+=g,O.probeMaxMs=Math.max(O.probeMaxMs,g)}function pe(e=f.renderFpsLimit){return Number.isFinite(e)&&e>0?1e3/e:0}let me=[0,0,255,255],I=[2,10,30,60];function he(e,t,n=!0,r=!1){let i={antialias:!1,depth:!1,stencil:!1,alpha:!r,preserveDrawingBuffer:n,failIfMajorPerformanceCaveat:!1},a=e.getContext(`webgl2`,i);if(!a)return console.error(`Failed to create WebGL context`),null;let o=a,s=_(o,o.VERTEX_SHADER,g),c=b(o,h,ne,s),l=b(o,m,te,s),u=t===`copy`?null:b(o,`
    #ifdef GL_FRAGMENT_PRECISION_HIGH
    precision highp float;
    #else
    precision mediump float;
    #endif
    varying vec2 v_texcoord;
    uniform sampler2D u_texture;

    void main() {
        gl_FragColor = texture2D(u_texture, v_texcoord);
    }
`,re,s),d=t===`mask`?null:b(o,`
    #ifdef GL_FRAGMENT_PRECISION_HIGH
    precision highp float;
    #else
    precision mediump float;
    #endif
    varying vec2 v_texcoord;
    uniform sampler2D u_texture;

    void main() {
        gl_FragColor = vec4(texture2D(u_texture, v_texcoord).rgb, 1.0);
    }
`,re,s),f=y(o),p=ee(o);return{gl:o,tex:f,maskProgramInfo:x(o,c),separableProgramInfo:x(o,l),copyProgramInfo:x(o,u),screenCopyProgramInfo:x(o,d),buffers:p}}function L(){let e=new OffscreenCanvas(1,1),t=he(e,void 0,!1);return t&&{canvas:e,shared:t,frames:/* @__PURE__ */ new Map,views:/* @__PURE__ */ new Set}}function R(e,t,n,s,c,l=!1,d=!1){let p=c?c.shared:he(e,t,!0,d);if(!p)return null;let{gl:m,tex:h,maskProgramInfo:g,separableProgramInfo:_,copyProgramInfo:v,screenCopyProgramInfo:y,buffers:ee}=p,b=l?le(p):null,x=i(),S=c?e.getContext(`2d`,{alpha:!d}):null,te=C(m),ne=C(m);if(!h||!ee||!g||!_||!te||!ne||t===`copy`&&!y||t===`mask`&&!v)return console.error(`Failed to create shader program`),null;let{vertexBuff:re,texBuff:T}=ee,E=h,k=g,A=_,j=te,M=ne;function N(e){m.bindBuffer(m.ARRAY_BUFFER,re),m.vertexAttribPointer(e.attribLocations.position,2,m.FLOAT,!1,0,0),m.enableVertexAttribArray(e.attribLocations.position),m.bindBuffer(m.ARRAY_BUFFER,T),m.vertexAttribPointer(e.attribLocations.texcoord,2,m.FLOAT,!1,0,0),m.enableVertexAttribArray(e.attribLocations.texcoord)}m.activeTexture(m.TEXTURE0),m.useProgram(k.program),N(k),m.uniform1i(k.uniformLocations.texture,0),m.useProgram(A.program),N(A),m.uniform1i(A.uniformLocations.texture,0),v&&(m.useProgram(v.program),N(v),m.uniform1i(v.uniformLocations.texture,0),m.uniform1f(v.uniformLocations.flipY,1)),y&&(m.useProgram(y.program),N(y),m.uniform1i(y.uniformLocations.texture,0),m.uniform1f(y.uniformLocations.flipY,1));function ce(e,t,n,r){v&&(w(m,t,n,r),m.useProgram(v.program),N(v),m.bindFramebuffer(m.FRAMEBUFFER,t.framebuffer),m.viewport(0,0,n,r),m.activeTexture(m.TEXTURE0),m.bindTexture(m.TEXTURE_2D,e),m.drawArrays(m.TRIANGLE_STRIP,0,4))}let P={canvas:e,quads:/* @__PURE__ */ new Float32Array,quadCount:0};c?.views.add(P);function ue(e,t,n,r,i){let a=n/e,o=r/t,s=[];for(let n of c?c.views:[P])if(n.canvas.width===e&&n.canvas.height===t)for(let e=0;e<n.quadCount;e++){let t=e*42;s.push(Math.floor(n.quads[t]*a)-2,Math.floor(n.quads[t+1]*o)-2,Math.ceil((n.quads[t]+n.quads[t+2])*a)+2,Math.ceil((n.quads[t+1]+n.quads[t+3])*o)+2)}let l=!0;for(;l;){l=!1;for(let e=0;e<s.length&&!l;e+=4)for(let t=e+4;t<s.length;t+=4)if(s[e]-2*i<s[t+2]&&s[t]-2*i<s[e+2]&&s[e+1]-2*i<s[t+3]&&s[t+1]-2*i<s[e+3]){s[e]=Math.min(s[e],s[t]),s[e+1]=Math.min(s[e+1],s[t+1]),s[e+2]=Math.max(s[e+2],s[t+2]),s[e+3]=Math.max(s[e+3],s[t+3]),s.splice(t,4),l=!0;break}}let u=0;for(let e=0;e<s.length;e+=4)u+=(s[e+2]-s[e]+2*i)*(s[e+3]-s[e+1]+2*i);return u>.6*n*r?[0,0,n,r]:s}function de(e,t,n){let r=Number.isFinite(f.separableStrengthScale)?f.separableStrengthScale:1,i=Math.max(f.separableBlurStrength*r,0);if(i<=0)return e;let a=Math.min(Math.max(f.blurResolutionScale,.1),1),o=Math.max(Math.ceil(t*a),1),s=Math.max(Math.ceil(n*a),1);w(m,j,o,s),w(m,M,o,s);let c=Math.ceil(i*a)+1,l=ue(t,n,o,s,c),u=(e,t,n)=>{for(let r=0;r<l.length;r+=4){let i=Math.max(l[r]-e,0),a=Math.max(l[r+1]-t,0);m.scissor(i,a,Math.min(l[r+2]+e,o)-i,Math.min(l[r+3]+t,s)-a),n()}};m.enable(m.SCISSOR_TEST);let d=e;(o!==t||s!==n)&&(u(c,c,()=>ce(e,M,o,s)),d=M.texture),m.useProgram(A.program),N(A),m.uniform2f(A.uniformLocations.resolution,o,s),m.uniform1f(A.uniformLocations.blurStrength,i*a),m.uniform1f(A.uniformLocations.vibranceChroma,f.glassVibranceChroma),m.uniform1f(A.uniformLocations.vibranceNeutral,f.glassVibranceNeutral),m.uniform1f(A.uniformLocations.vibrance,0);let p=()=>{m.drawArrays(m.TRIANGLE_STRIP,0,4)};return m.bindFramebuffer(m.FRAMEBUFFER,j.framebuffer),m.viewport(0,0,o,s),m.activeTexture(m.TEXTURE0),m.bindTexture(m.TEXTURE_2D,d),m.uniform2f(A.uniformLocations.direction,1,0),m.uniform1f(A.uniformLocations.flipY,+(d===e)),u(0,c,p),m.bindFramebuffer(m.FRAMEBUFFER,M.framebuffer),m.activeTexture(m.TEXTURE0),m.bindTexture(m.TEXTURE_2D,j.texture),m.uniform2f(A.uniformLocations.direction,0,1),m.uniform1f(A.uniformLocations.vibrance,Math.max(f.glassVibrance,0)),m.uniform1f(A.uniformLocations.flipY,0),u(0,0,p),m.disable(m.SCISSOR_TEST),m.bindFramebuffer(m.FRAMEBUFFER,null),m.viewport(0,0,t,n),M.texture}function F(e,t,n){y&&(m.bindFramebuffer(m.FRAMEBUFFER,null),m.viewport(0,0,t,n),m.clear(m.COLOR_BUFFER_BIT),m.useProgram(y.program),N(y),m.activeTexture(m.TEXTURE0),m.bindTexture(m.TEXTURE_2D,e),m.drawArrays(m.TRIANGLE_STRIP,0,4))}let L=/* @__PURE__ */ new Float32Array,R=0,z=/* @__PURE__ */ new Uint16Array,B=!1,ge=!1,V=!1,H=/* @__PURE__ */ new Float32Array(9);function _e(e,t,n){let r=k.uniformLocations;m.bindFramebuffer(m.FRAMEBUFFER,null),m.viewport(0,0,t,n),m.clear(m.COLOR_BUFFER_BIT),m.useProgram(k.program),N(k),m.activeTexture(m.TEXTURE0),m.bindTexture(m.TEXTURE_2D,e);let i=e=>Math.min(Math.max(e,0),1);m.uniform1f(r.darken,i(f.glassDarken)),m.uniform1f(r.dayDarken,i(f.glassDayDarken)),m.enable(m.SCISSOR_TEST);let a=e=>{for(let t=0;t<9;t++)H[t]=L[e+6+t];m.scissor(L[e],L[e+1],L[e+2],L[e+3]),m.uniform2f(r.halfSize,L[e+4],L[e+5]),m.uniformMatrix3fv(r.screenToLocal,!1,H),m.uniform1f(r.borderRadius,L[e+15]),m.uniform4f(r.clipRect,L[e+16],L[e+17],L[e+18],L[e+19]),m.uniform1f(r.opacity,L[e+20]),m.uniform1f(r.fade,L[e+21]),m.uniform4f(r.edgeBand,L[e+22],L[e+23],L[e+24],L[e+25]),m.uniform3f(r.edgeAlpha,L[e+26],L[e+27],L[e+28]),m.uniform1f(r.sector,L[e+29]),m.uniform4f(r.sectorRing,L[e+30],L[e+31],L[e+32],L[e+33]),m.uniform4f(r.sectorEdges,L[e+34],L[e+35],L[e+36],L[e+37]),m.uniform4f(r.tapRect,L[e]/t,L[e+1]/n,L[e+2]/t,L[e+3]/n),m.drawArrays(m.TRIANGLE_STRIP,0,4)};m.uniform1f(r.pass,0),m.enable(m.BLEND),m.blendFunc(m.ONE_MINUS_DST_ALPHA,m.ONE);for(let e=0;e<R;e++)a(e*42);m.uniform1f(r.pass,1),m.blendFunc(m.ONE,m.ONE_MINUS_SRC_ALPHA);for(let e=0;e<z.length;e++){let t=z[e]*42;(L[t+39]!==0||L[t+41]!==0)&&(m.uniform2f(r.tintNight,L[t+38],L[t+39]),m.uniform2f(r.tintDay,L[t+40],L[t+41]),a(t))}m.disable(m.BLEND),m.disable(m.SCISSOR_TEST)}let U=s&&v?C(m):null,ve=/* @__PURE__ */ new Uint8Array(64),W=0,G=U!==null;function K(e,t){if(W++,!I.includes(W))return;ce(E,e,4,4),m.readPixels(0,0,4,4,m.RGBA,m.UNSIGNED_BYTE,ve),m.bindFramebuffer(m.FRAMEBUFFER,null);let n=ve.some((e,t)=>e!==me[t%4]);(n||W===I[I.length-1])&&(G=!1,t(n))}function q(){if(!B||m.isContextLost())return;let n=e.width,r=e.height,i=n*65536+r;if(t===`mask`&&R===0&&ge){G&&U&&s&&K(U,s),G||(V=!0,se(J));return}if(ie!==D&&(ie=D,O.ticks++),b&&f.skipUnchanged&&!G){fe(p,b);let e=performance.now(),t=u(b.tracker,f.changedStride,f.strideAboveRate,f.strideBelowRate),n=b.fresh||b.late||!b.thumb||x.forced?a(x,b.thumb,e,f.changeThreshold,f.maxStaleMs,t,b.moved):`assumed`;if(n===null||n===`strided`){O.skips++,n&&O.strided++;return}O[n]++,o(x,n===`assumed`?null:b.thumb,e)}else O.ungated++;O.draws++,ae!==D&&(ae=D,O.presents++);let l=c?.frames.get(i);if(l?.number!==D&&(l={number:D,blurred:null},c?.frames.set(i,l)),t===`copy`?F(E,n,r):(l.blurred??=de(E,n,r),_e(l.blurred,n,r),ge=R===0),c&&S){let e=c.canvas.transferToImageBitmap();S.globalCompositeOperation=`copy`,S.drawImage(e,0,e.height-r,n,r,0,0,n,r),e.close()}G&&U&&s&&K(U,s)}let J={render:q,intervalMs:pe(n),lastTimestamp:0};function Y(){B&&(B=!1,V=!1,se(J))}function X(){if(!c)return;let e=1,t=1;for(let n of c.views)e=Math.max(e,n.canvas.width),t=Math.max(t,n.canvas.height);e<c.canvas.width&&(c.canvas.width=e),t<c.canvas.height&&(c.canvas.height=t)}return{setQuads:(e,t,n)=>{let i=!r(L,R,z,e,t,n,42);L=e,R=t,z=n,P.quads=e,P.quadCount=t,i&&(x.forced=!0),V&&t>0&&(V=!1,J.lastTimestamp=0,oe(J))},resize:(t,n)=>{e.width=t,e.height=n,x.forced=!0,c&&(c.canvas.width<t||c.canvas.height<n)&&(c.canvas.width=Math.max(c.canvas.width,t),c.canvas.height=Math.max(c.canvas.height,n)),m.viewport(0,0,t,n)},start:()=>{B||(m.clearColor(...f.renderColour),B=!0,x.forced=!0,J.lastTimestamp=0,oe(J))},stop:Y,park:()=>{Y(),e.width=1,e.height=1;for(let e of[j,M])w(m,e,1,1);X()},dispose:()=>{if(Y(),!c)m.getExtension(`WEBGL_lose_context`)?.loseContext();else{c.views.delete(P),X();for(let e of[j,M,U])m.deleteFramebuffer(e?.framebuffer??null),m.deleteTexture(e?.texture??null)}}}}let z=new Uint8Array([255,0,255,255]);function B(e,t){return(.2126*e[t]+.7152*e[t+1]+.0722*e[t+2])/255}function ge(e,t,n){for(let r=0;r<n;r++){let i=(t*n+r)*4;if(e[i]!==z[0]||e[i+1]!==z[1]||e[i+2]!==z[2])return!1}return!0}function V(e,t,n){let r=[];for(let i=0;i<n;i++)ge(e,i,t)||r.push(i);if(r.length===0)return{brightness:null,unboundSamples:n,blackCells:0};let i=new Float64Array(r.length),a=0,o=0;for(let n=0;n<t;n++){let s=0;for(let o of r){let r=(o*t+n)*4;if(e[r]===0&&e[r+1]===0&&e[r+2]===0){a++;continue}let c=B(e,r),l=s++;for(;l>0&&i[l-1]>c;)i[l]=i[l-1],l--;i[l]=c}if(s>0){let e=s>>1;o+=s%2==1?i[e]:(i[e-1]+i[e])/2}}return{brightness:o/t,unboundSamples:n-r.length,blackCells:a}}function H(e,t,n){let r=e.createShader(t);return r?(e.shaderSource(r,n),e.compileShader(r),r):null}function _e(e){let t=e.createProgram(),n=H(e,e.VERTEX_SHADER,`
    attribute vec2 a_position;
    varying vec2 v_texcoord;
    void main() {
        gl_Position = vec4(a_position, 0.0, 1.0);
        v_texcoord = a_position * 0.5 + 0.5;
    }
`),r=H(e,e.FRAGMENT_SHADER,`
    #ifdef GL_FRAGMENT_PRECISION_HIGH
    precision highp float;
    #else
    precision mediump float;
    #endif
    varying vec2 v_texcoord;
    uniform sampler2D u_gameView;

    const int taps = 8;
    const vec2 cellSize = vec2(1.0 / 32.0, 1.0 / 18.0);

    void main() {
        vec3 sum = vec3(0.0);
        for (int y = 0; y < taps; y++) {
            for (int x = 0; x < taps; x++) {
                vec2 offset = (vec2(float(x), float(y)) + 0.5) / float(taps) - 0.5;
                sum += texture2D(u_gameView, v_texcoord + offset * cellSize).rgb;
            }
        }
        gl_FragColor = vec4(sum / float(taps * taps), 1.0);
    }
`);return!t||!n||!r?null:(e.attachShader(t,n),e.attachShader(t,r),e.linkProgram(t),e.getProgramParameter(t,e.LINK_STATUS)?t:(console.error(`Unable to link the game view brightness program: `+e.getProgramInfoLog(t)),null))}function U(e){let t=e.createTexture();return t?(e.bindTexture(e.TEXTURE_2D,t),e.texImage2D(e.TEXTURE_2D,0,e.RGBA,1,1,0,e.RGBA,e.UNSIGNED_BYTE,z),e.texParameterf(e.TEXTURE_2D,e.TEXTURE_MAG_FILTER,e.LINEAR),e.texParameterf(e.TEXTURE_2D,e.TEXTURE_MIN_FILTER,e.LINEAR),e.texParameterf(e.TEXTURE_2D,e.TEXTURE_WRAP_S,e.CLAMP_TO_EDGE),e.texParameterf(e.TEXTURE_2D,e.TEXTURE_WRAP_T,e.CLAMP_TO_EDGE),e.texParameterf(e.TEXTURE_2D,e.TEXTURE_WRAP_T,v),t):null}function ve(e,t){e.width=1,e.height=1;let n=e.getContext(`webgl2`,{alpha:!1,antialias:!1,depth:!1,stencil:!1,failIfMajorPerformanceCaveat:!1});if(!n)return console.error(`Failed to create the game view brightness WebGL context`),null;let r=()=>(console.error(`Failed to set up the game view brightness probe`),n.getExtension(`WEBGL_lose_context`)?.loseContext(),null),i=_e(n),a=U(n),o=n.createTexture(),s=n.createFramebuffer(),c=n.createBuffer(),l=n.createBuffer();if(!i||!a||!o||!s||!c||!l||(n.bindTexture(n.TEXTURE_2D,o),n.texImage2D(n.TEXTURE_2D,0,n.RGBA,32,144,0,n.RGBA,n.UNSIGNED_BYTE,null),n.texParameteri(n.TEXTURE_2D,n.TEXTURE_MIN_FILTER,n.NEAREST),n.texParameteri(n.TEXTURE_2D,n.TEXTURE_MAG_FILTER,n.NEAREST),n.texParameteri(n.TEXTURE_2D,n.TEXTURE_WRAP_S,n.CLAMP_TO_EDGE),n.texParameteri(n.TEXTURE_2D,n.TEXTURE_WRAP_T,n.CLAMP_TO_EDGE),n.bindFramebuffer(n.FRAMEBUFFER,s),n.framebufferTexture2D(n.FRAMEBUFFER,n.COLOR_ATTACHMENT0,n.TEXTURE_2D,o,0),n.checkFramebufferStatus(n.FRAMEBUFFER)!==n.FRAMEBUFFER_COMPLETE))return r();n.bindBuffer(n.ARRAY_BUFFER,c),n.bufferData(n.ARRAY_BUFFER,new Float32Array([-1,-1,1,-1,-1,1,1,1]),n.STATIC_DRAW),n.useProgram(i);let u=n.getAttribLocation(i,`a_position`);n.enableVertexAttribArray(u),n.vertexAttribPointer(u,2,n.FLOAT,!1,0,0),n.uniform1i(n.getUniformLocation(i,`u_gameView`),0),n.activeTexture(n.TEXTURE0);let d=18432;return n.bindBuffer(n.PIXEL_PACK_BUFFER,l),n.bufferData(n.PIXEL_PACK_BUFFER,d,n.STREAM_READ),n.bindBuffer(n.PIXEL_PACK_BUFFER,null),e.addEventListener(`webglcontextlost`,t),{gl:n,gameView:a,framebuffer:s,pixels:new Uint8Array(d),pbo:l,fence:null,pending:!1}}function W(e,t,n){let r=null,i=!1,a=0,o=0,s=0,c=()=>{a&&=(clearInterval(a),0),o&&=(cancelAnimationFrame(o),0)},l=()=>{r=null,i=!0,c(),n()},u=()=>{if(o=0,i)return;if(!r&&(r=ve(e(),l),!r)){l();return}let{gl:n,gameView:a,framebuffer:c,pixels:u,pbo:d}=r;if(!n.isContextLost()){if(r.pending){if(r.fence){let e=n.clientWaitSync(r.fence,0,0);if(e!==n.ALREADY_SIGNALED&&e!==n.CONDITION_SATISFIED)return;n.deleteSync(r.fence),r.fence=null}r.pending=!1;let e=performance.now();n.bindBuffer(n.PIXEL_PACK_BUFFER,d),n.getBufferSubData(n.PIXEL_PACK_BUFFER,0,u),n.bindBuffer(n.PIXEL_PACK_BUFFER,null),t(V(u,576,8),performance.now()-e)}n.bindFramebuffer(n.FRAMEBUFFER,c),n.viewport(0,s*18,32,18),n.bindTexture(n.TEXTURE_2D,a),n.drawArrays(n.TRIANGLE_STRIP,0,4),++s<8||(s=0,n.bindBuffer(n.PIXEL_PACK_BUFFER,d),n.readPixels(0,0,32,144,n.RGBA,n.UNSIGNED_BYTE,0),n.bindBuffer(n.PIXEL_PACK_BUFFER,null),r.fence=n.fenceSync(n.SYNC_GPU_COMMANDS_COMPLETE,0),r.pending=!0),n.flush()}},d=()=>{o||=requestAnimationFrame(u)};return{start:()=>{a||i||(s=0,a=setInterval(d,125))},stop:c}}let G=/* @__PURE__ */ new Map,K,q,J=!1,Y,X=0,Z=0,Q=0,ye=null,be,xe=0;function $(e){self.postMessage(e)}function Se(){clearTimeout(Y),J&&(Y=setTimeout(()=>{J&&(q??=W(()=>new OffscreenCanvas(1,1),(e,t)=>$({type:`brightness`,reading:e,readbackMs:t}),()=>$({type:`brightness`,reading:null,readbackMs:0})),q.start())},1500))}function Ce(t,n){if(!J)return;q?.stop(),Se();let r=performance.now();if(r-X<125||(X=r,ye??=new Uint8Array(e*8),ye.set(t,Z*e),Q+=n,++Z<8))return;let i=V(ye,576,8),a=Q;Z=0,Q=0,$({type:`brightness`,reading:i,readbackMs:a})}self.onmessage=({data:e})=>{if(e.type===`brightness`){J=e.enabled,clearTimeout(Y),Y=void 0,Z=0,Q=0,e.enabled?(ue(Ce),Se()):(ue(null),q?.stop());return}if(e.type===`gate`){A(e.enabled);return}if(e.type===`stride`){j(e.stride);return}if(e.type===`stats`){clearInterval(be),be=void 0,e.enabled&&(k(),xe=performance.now(),be=setInterval(()=>{let e=performance.now();$({type:`glassStats`,stats:k(),ms:e-xe}),xe=e},1e3));return}if(e.type===`create`){let{id:t}=e;K===void 0&&(K=L(),K?.canvas.addEventListener(`webglcontextlost`,()=>$({type:`contextLost`})));let n=K&&R(e.canvas,e.mode,e.fpsLimit,e.expectGameView?e=>!e&&$({type:`lost`}):void 0,K,e.skipUnchanged,e.opaque);n?G.set(t,n):$({type:`lost`,id:t});return}let t=G.get(e.id);t&&(e.type===`resize`?t.resize(e.width,e.height):e.type===`quads`?t.setQuads(e.quads,e.count,e.tintOrder):e.type===`dispose`?(t.dispose(),G.delete(e.id)):t[e.type]())}})();