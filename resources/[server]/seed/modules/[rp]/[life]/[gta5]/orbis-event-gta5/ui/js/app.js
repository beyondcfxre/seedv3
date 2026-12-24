/*
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.
*/

const root = document.getElementById("root");
const wakeupImage = document.getElementById("wakeup-image");
const imageZone = document.getElementById("image-zone");
const citation = document.getElementById("citation");
const eyelids = Array.from(document.querySelectorAll(".eyelid"));
const vortexCanvas = document.getElementById("vortex-canvas");
const vortexGl =
  vortexCanvas?.getContext("webgl", {
    alpha: true,
    antialias: true,
    preserveDrawingBuffer: false,
  }) ||
  vortexCanvas?.getContext("experimental-webgl", {
    alpha: true,
    antialias: true,
    preserveDrawingBuffer: false,
  });
const vortex2dCtx = vortexGl
  ? null
  : vortexCanvas?.getContext("2d", { alpha: true });
const vortexAudio = new Audio("vortex.ogg");
vortexAudio.preload = "auto";
const vortexAudioDefaultVolume = 0.7;
const vortexAudioFadeMs = 3000;
let vortexAudioFadeRafId = 0;
vortexAudio.volume = vortexAudioDefaultVolume;

const FINAL_TEXT = "Welcome";
const CITATION_TELEPORT_DELAY_MS = FINAL_TEXT.length * 140 + 2000;

let runToken = 0;
let vortexRafId = 0;
let vortexLastTs = 0;
let vortexTime = 0;
let vortexSpinPhase = 0;

const vortexState = {
  running: false,
  w: 0,
  h: 0,
  pxW: 0,
  pxH: 0,
  stars: [],
  surge: 1,
  centerX: 0.5,
  centerY: 0.5,
  glReady: false,
  glProgram: null,
  glBuffer: null,
  glUniforms: null,
};

const wait = (ms) => new Promise((resolve) => setTimeout(resolve, ms));
const nextFrame = () =>
  new Promise((resolve) => requestAnimationFrame(resolve));

const prefetchedCitationImages = Array.from({ length: 6 }, (_, index) => {
  const image = new Image();
  image.src = `https://cdn.slanting.io/global/unityrp/events/orbis/orbis_${index + 1}.png`;
  return image;
});
const CITATION_GLITCH_CHARS = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789@#$%&*";
let citationScrambleInterval = 0;

function getScrambledText(length, resolvedText = "") {
  return Array.from({ length }, (_, index) => {
    if (index < resolvedText.length) {
      return resolvedText[index];
    }

    return CITATION_GLITCH_CHARS[
      Math.floor(Math.random() * CITATION_GLITCH_CHARS.length)
    ];
  }).join("");
}

function stopCitationScramble() {
  clearInterval(citationScrambleInterval);
  citationScrambleInterval = 0;
}

function startCitationScramble() {
  const scramble = () => {
    citation.textContent = getScrambledText(FINAL_TEXT.length);
  };

  scramble();
  citationScrambleInterval = setInterval(scramble, 80);
}

function resolveCitationScramble() {
  let resolvedLength = 0;

  stopCitationScramble();
  citationScrambleInterval = setInterval(() => {
    resolvedLength = resolvedLength + 1;
    citation.textContent = getScrambledText(
      FINAL_TEXT.length,
      FINAL_TEXT.slice(0, resolvedLength),
    );

    if (resolvedLength == FINAL_TEXT.length) {
      stopCitationScramble();
    }
  }, 140);
}

function loadCitationImage(imageUrl) {
  if (wakeupImage.src === imageUrl && wakeupImage.complete) {
    return Promise.resolve();
  }

  return new Promise((resolve) => {
    const finish = () => {
      wakeupImage.removeEventListener("load", finish);
      wakeupImage.removeEventListener("error", finish);
      resolve();
    };

    wakeupImage.addEventListener("load", finish);
    wakeupImage.addEventListener("error", finish);
    wakeupImage.src = imageUrl;
  });
}

function randomInRange(min, max) {
  return min + Math.random() * (max - min);
}

function compileShader(gl, type, source) {
  const shader = gl.createShader(type);
  if (!shader) return null;
  gl.shaderSource(shader, source);
  gl.compileShader(shader);
  if (!gl.getShaderParameter(shader, gl.COMPILE_STATUS)) {
    gl.deleteShader(shader);
    return null;
  }
  return shader;
}

function initVortexGl() {
  if (!vortexGl || vortexState.glReady) return vortexState.glReady;

  const vertexSource = `
		attribute vec2 a_position;
		void main() {
			gl_Position = vec4(a_position, 0.0, 1.0);
		}
	`;

  const fragmentSource = `
		precision highp float;

		uniform vec2 u_resolution;
		uniform float u_time;
		uniform vec2 u_center;

		float hash21(vec2 p) {
			p = fract(p * vec2(123.34, 345.45));
			p += dot(p, p + 34.345);
			return fract(p.x * p.y);
		}

		float noise2(vec2 p) {
			vec2 i = floor(p);
			vec2 f = fract(p);
			float a = hash21(i);
			float b = hash21(i + vec2(1.0, 0.0));
			float c = hash21(i + vec2(0.0, 1.0));
			float d = hash21(i + vec2(1.0, 1.0));
			vec2 u = f * f * (3.0 - 2.0 * f);
			return mix(a, b, u.x) + (c - a) * u.y * (1.0 - u.x) + (d - b) * u.x * u.y;
		}

		float fbm(vec2 p) {
			float v = 0.0;
			float amp = 0.55;
			mat2 rot = mat2(0.8, 0.6, -0.6, 0.8);
			for (int i = 0; i < 5; i++) {
				v += amp * noise2(p);
				p = rot * p * 2.03 + 11.7;
				amp *= 0.5;
			}
			return v;
		}

		void main() {
			vec2 uv = gl_FragCoord.xy / u_resolution;
			vec2 p = uv - u_center;
			p.x *= u_resolution.x / max(1.0, u_resolution.y);

			float t = u_time * 0.9;
			float r = length(p);
			float ang = atan(p.y, p.x);

			// fly into tunnel: depth grows toward the center
			float depth = 0.32 / (r + 0.06) + t * 3.4;
			// walls swirl and twist with depth
			float swirl = ang + depth * 0.42 + t * 0.5;

			// seam-free coords: sample noise on a circle
			vec2 circ = vec2(cos(swirl), sin(swirl));
			// independent drift axes prevent visible pattern repetition
			float clouds = fbm(circ * 1.9 + vec2(depth * 0.5 + t * 0.07, depth * 0.33 - t * 0.11));
			float wisps = fbm(circ * 3.6 + vec2(-depth * 0.72 + t * 0.13, depth * 0.21 + t * 0.05) + 6.4);
			float detail = fbm(circ * 6.5 + vec2(depth * 1.1 - t * 0.09, -depth * 0.4 + t * 0.17) + 17.2);

			float density = clouds * 0.62 + wisps * 0.42 + detail * 0.22;

			// tunnel wall shading
			float wall = smoothstep(1.45, 0.12, r);
			float ridges = pow(max(0.0, density), 2.4);
			float highlights = pow(max(0.0, density), 6.0);

			// bright core: end of the tunnel
			float core = exp(-r * r * 22.0);
			float haze = exp(-r * 4.6);

			vec3 deep = vec3(0.004, 0.018, 0.055);
			vec3 mid = vec3(0.03, 0.26, 0.68);
			vec3 bright = vec3(0.35, 0.75, 1.0);
			vec3 white = vec3(0.85, 0.95, 1.0);

			vec3 col = deep;
			col += mid * ridges * wall * 1.7;
			col += bright * highlights * wall * 1.5;
			col += mid * haze * 0.85;
			col += white * core * (1.05 + 0.15 * sin(t * 4.0));

			// slow energy flicker
			col *= 0.94 + 0.06 * noise2(vec2(t * 2.6, 3.7));

			// darken rim
			float vig = smoothstep(1.55, 0.5, r);
			col *= vig;

			gl_FragColor = vec4(col, 1.0);
		}
	`;

  const vs = compileShader(vortexGl, vortexGl.VERTEX_SHADER, vertexSource);
  const fs = compileShader(vortexGl, vortexGl.FRAGMENT_SHADER, fragmentSource);
  if (!vs || !fs) return false;

  const program = vortexGl.createProgram();
  if (!program) return false;
  vortexGl.attachShader(program, vs);
  vortexGl.attachShader(program, fs);
  vortexGl.linkProgram(program);
  vortexGl.deleteShader(vs);
  vortexGl.deleteShader(fs);

  if (!vortexGl.getProgramParameter(program, vortexGl.LINK_STATUS)) {
    vortexGl.deleteProgram(program);
    return false;
  }

  const buffer = vortexGl.createBuffer();
  if (!buffer) {
    vortexGl.deleteProgram(program);
    return false;
  }
  vortexGl.bindBuffer(vortexGl.ARRAY_BUFFER, buffer);
  vortexGl.bufferData(
    vortexGl.ARRAY_BUFFER,
    new Float32Array([-1, -1, 1, -1, -1, 1, -1, 1, 1, -1, 1, 1]),
    vortexGl.STATIC_DRAW,
  );

  vortexState.glProgram = program;
  vortexState.glBuffer = buffer;
  vortexState.glUniforms = {
    resolution: vortexGl.getUniformLocation(program, "u_resolution"),
    time: vortexGl.getUniformLocation(program, "u_time"),
    center: vortexGl.getUniformLocation(program, "u_center"),
  };
  vortexState.glReady = true;
  return true;
}

function drawVortexFrameGl() {
  if (
    !vortexGl ||
    !vortexState.glReady ||
    !vortexState.glProgram ||
    !vortexState.glBuffer ||
    !vortexState.glUniforms
  ) {
    return false;
  }

  vortexGl.viewport(0, 0, vortexState.pxW, vortexState.pxH);
  vortexGl.clearColor(0, 0, 0, 0);
  vortexGl.clear(vortexGl.COLOR_BUFFER_BIT);
  vortexGl.useProgram(vortexState.glProgram);

  vortexGl.bindBuffer(vortexGl.ARRAY_BUFFER, vortexState.glBuffer);
  const positionLoc = vortexGl.getAttribLocation(
    vortexState.glProgram,
    "a_position",
  );
  vortexGl.enableVertexAttribArray(positionLoc);
  vortexGl.vertexAttribPointer(positionLoc, 2, vortexGl.FLOAT, false, 0, 0);

  vortexGl.uniform2f(
    vortexState.glUniforms.resolution,
    vortexState.w,
    vortexState.h,
  );
  vortexGl.uniform1f(vortexState.glUniforms.time, vortexTime);
  vortexGl.uniform2f(
    vortexState.glUniforms.center,
    vortexState.centerX,
    vortexState.centerY,
  );

  vortexGl.drawArrays(vortexGl.TRIANGLES, 0, 6);
  return true;
}

function resizeVortex() {
  if (!vortexCanvas) return;

  const rect = vortexCanvas.getBoundingClientRect();
  const dpr = Math.min(window.devicePixelRatio || 1, 2);
  const width = Math.max(1, rect.width);
  const height = Math.max(1, rect.height);
  const pxWidth = Math.round(width * dpr);
  const pxHeight = Math.round(height * dpr);

  if (vortexCanvas.width !== pxWidth || vortexCanvas.height !== pxHeight) {
    vortexCanvas.width = pxWidth;
    vortexCanvas.height = pxHeight;
  }

  vortexState.w = width;
  vortexState.h = height;
  vortexState.pxW = pxWidth;
  vortexState.pxH = pxHeight;
  if (vortex2dCtx) {
    vortex2dCtx.setTransform(dpr, 0, 0, dpr, 0, 0);
  }
}

function createVortexStar() {
  const radius = randomInRange(0.08, 1.05);
  return {
    angle: randomInRange(0, Math.PI * 2),
    radius,
    z: randomInRange(0.06, 1.0),
    speed: randomInRange(0.42, 1.55),
    twist: randomInRange(0.7, 2.4),
    hue: randomInRange(188, 214),
    prevX: 0,
    prevY: 0,
    hasPrev: false,
  };
}

function ensureVortexStars() {
  const baseCount = Math.floor((vortexState.w * vortexState.h) / 1650);
  const targetCount = Math.min(1700, Math.max(680, baseCount));

  if (vortexState.stars.length === targetCount) return;

  vortexState.stars = Array.from({ length: targetCount }, createVortexStar);
}

function resetVortexStar(star, fromFar = true) {
  star.angle = randomInRange(0, Math.PI * 2);
  star.radius = randomInRange(0.08, 1.06);
  star.z = fromFar ? randomInRange(0.9, 1.03) : randomInRange(0.03, 0.16);
  star.speed = randomInRange(0.42, 1.55);
  star.twist = randomInRange(0.7, 2.4);
  star.hue = randomInRange(188, 214);
  star.hasPrev = false;
}

function drawVortexRings(ctx, cx, cy, maxRadius, t, flow, swirlPhase, surge) {
  for (let i = 0; i < 26; i++) {
    const directionBias = flow >= 0 ? 1 : -1;
    const wave =
      (((t * (0.21 + surge * 0.09) * directionBias + i * 0.07) % 1) + 1) % 1;
    const z = 1 - wave;
    const perspective = 1 / (z * (1.45 + Math.abs(flow) * 0.34) + 0.14);
    const r = maxRadius * (0.14 + z * 0.86) * perspective * 0.43;
    const alpha = Math.max(0, 0.3 * (1 - z) * (1 - z));
    if (alpha <= 0.005) continue;

    ctx.lineWidth = Math.max(0.4, (1 - z) * 1.55);
    ctx.strokeStyle = `hsla(${198 + (i % 5) * 3 + Math.sin(swirlPhase + i * 0.2) * 4}, 96%, ${55 + (1 - z) * 28}%, ${alpha})`;
    ctx.beginPath();
    ctx.ellipse(
      cx,
      cy,
      r * (1 + Math.sin(t * 2.1 + i) * 0.04),
      r * (1 + Math.cos(t * 1.7 + i) * 0.04),
      swirlPhase * 0.35 + i * 0.2,
      0,
      Math.PI * 2,
    );
    ctx.stroke();
  }
}

function drawVortexFrame(ts) {
  if (!vortexState.running) return;

  if (vortexLastTs === 0) vortexLastTs = ts;
  const dt = Math.min(0.05, Math.max(0.001, (ts - vortexLastTs) / 1000));
  vortexLastTs = ts;
  vortexTime += dt;

  const flow = 1;
  const surge = 10;
  vortexState.surge = surge;
  vortexSpinPhase = vortexTime * 0.4;

  resizeVortex();

  const w = vortexState.w;
  const h = vortexState.h;
  const driftRadius = Math.max(w, h) * 0.02;
  const cx =
    w * 0.5 +
    Math.sin(vortexTime * 0.37) * driftRadius +
    Math.sin(vortexTime * 1.093) * driftRadius * 0.45;
  const cy =
    h * 0.5 +
    Math.cos(vortexTime * 0.293) * driftRadius * 0.8 +
    Math.sin(vortexTime * 0.871) * driftRadius * 0.4;
  vortexState.centerX = cx / Math.max(1, w);
  vortexState.centerY = cy / Math.max(1, h);
  const maxRadius = Math.max(w, h) * 0.52;

  if (drawVortexFrameGl()) {
    vortexRafId = requestAnimationFrame(drawVortexFrame);
    return;
  }

  if (!vortex2dCtx) {
    vortexRafId = requestAnimationFrame(drawVortexFrame);
    return;
  }

  ensureVortexStars();

  const ctx = vortex2dCtx;

  ctx.clearRect(0, 0, w, h);
  ctx.globalCompositeOperation = "source-over";
  ctx.fillStyle = "rgba(2, 7, 14, 0.36)";
  ctx.fillRect(0, 0, w, h);

  ctx.globalCompositeOperation = "lighter";
  drawVortexRings(
    ctx,
    cx,
    cy,
    maxRadius,
    vortexTime,
    flow,
    vortexSpinPhase,
    surge,
  );

  const spinOffset = vortexSpinPhase;
  for (let i = 0; i < vortexState.stars.length; i++) {
    const star = vortexState.stars[i];
    const depthStep = dt * star.speed * (0.62 + Math.max(0.12, surge));
    star.z -= depthStep * flow;
    if (star.z <= 0.02) {
      resetVortexStar(star, true);
    }
    if (star.z >= 1.06) {
      resetVortexStar(star, false);
    }

    star.angle += dt * (0.28 + star.twist * (1.15 - star.z) * 0.54);
    const angle = star.angle + spinOffset * (0.2 + (1 - star.z) * 1.1);
    const perspective = 1 / (star.z * 1.6 + 0.095);
    const radial = maxRadius * star.radius;
    const x = cx + Math.cos(angle) * radial * perspective * 0.66;
    const y = cy + Math.sin(angle) * radial * perspective * 0.66;

    if (x < -40 || x > w + 40 || y < -40 || y > h + 40) {
      resetVortexStar(star);
      continue;
    }

    const intensity = Math.min(1, (1 - star.z) * 1.45);
    const alpha = 0.07 + intensity * 0.72;
    const lineWidth = Math.max(0.55, intensity * 2.6);
    const hue =
      star.hue + Math.sin(vortexTime * 2.5 + i * 0.013 + flow * 0.6) * 9;

    ctx.strokeStyle = `hsla(${hue}, 100%, ${55 + intensity * 28}%, ${alpha})`;
    ctx.fillStyle = `hsla(${hue + 8}, 100%, ${74 + intensity * 16}%, ${Math.min(1, alpha + 0.12)})`;

    if (star.hasPrev) {
      ctx.lineWidth = lineWidth;
      ctx.beginPath();
      ctx.moveTo(star.prevX, star.prevY);
      ctx.lineTo(x, y);
      ctx.stroke();
    }

    ctx.beginPath();
    ctx.arc(x, y, Math.max(0.5, lineWidth * 0.45), 0, Math.PI * 2);
    ctx.fill();

    star.prevX = x;
    star.prevY = y;
    star.hasPrev = true;
  }

  vortexRafId = requestAnimationFrame(drawVortexFrame);
}

function startVortexAnimation() {
  if (!vortexCanvas || vortexState.running) return;
  vortexState.running = true;
  if (vortexAudioFadeRafId) {
    cancelAnimationFrame(vortexAudioFadeRafId);
    vortexAudioFadeRafId = 0;
  }
  vortexAudio.volume = vortexAudioDefaultVolume;
  vortexAudio.currentTime = 0;
  vortexAudio.play().catch(() => {});
  vortexLastTs = 0;
  vortexTime = 0;
  vortexSpinPhase = 0;
  if (vortexGl) {
    initVortexGl();
  }
  resizeVortex();
  ensureVortexStars();
  vortexRafId = requestAnimationFrame(drawVortexFrame);
}

function stopVortexAnimation() {
  if (!vortexState.running) return;
  vortexState.running = false;
  const startVolume = vortexAudio.volume;
  const fadeStartedAt = performance.now();

  const fadeAudio = (now) => {
    const progress = Math.min(1, (now - fadeStartedAt) / vortexAudioFadeMs);
    vortexAudio.volume = startVolume * (1 - progress);

    if (progress < 1) {
      vortexAudioFadeRafId = requestAnimationFrame(fadeAudio);
      return;
    }

    vortexAudio.pause();
    vortexAudio.currentTime = 0;
    vortexAudioFadeRafId = 0;
  };

  vortexAudioFadeRafId = requestAnimationFrame(fadeAudio);
  if (vortexRafId) {
    cancelAnimationFrame(vortexRafId);
    vortexRafId = 0;
  }
  if (vortexGl) {
    vortexGl.viewport(0, 0, vortexState.pxW, vortexState.pxH);
    vortexGl.clearColor(0, 0, 0, 0);
    vortexGl.clear(vortexGl.COLOR_BUFFER_BIT);
  }
  if (vortex2dCtx && vortexCanvas) {
    vortex2dCtx.clearRect(0, 0, vortexCanvas.width, vortexCanvas.height);
  }
  for (let i = 0; i < vortexState.stars.length; i++) {
    vortexState.stars[i].hasPrev = false;
  }
}

function syncVortexAnimation() {
  const shouldRun =
    root.classList.contains("visible") &&
    root.classList.contains("mode-vortex") &&
    root.classList.contains("tunnel-active");

  if (shouldRun) {
    startVortexAnimation();
    return;
  }

  stopVortexAnimation();
}

function setEyelidDuration(ms) {
  const value = `${Math.max(0, Math.floor(ms))}ms`;
  eyelids.forEach((el) => {
    el.style.transitionDuration = value;
  });
}

function setOpenState(isOpen) {
  root.classList.toggle("open", isOpen);
}

function clearModes() {
  stopCitationScramble();
  root.classList.remove(
    "mode-citation",
    "mode-wakeup",
    "mode-vortex",
    "quote-visible",
    "fade-lid-blur",
    "tunnel-active",
    "citation-teleport-fade-prep",
    "citation-teleport-fade-out",
  );
  syncVortexAnimation();
}

function setOpenPercent(percent) {
  const safePercent = Math.min(100, Math.max(0, Number(percent) || 0));
  const openRatio = safePercent / 100;
  const overflowPercent = Math.round(safePercent * 0.12);
  root.style.setProperty("--open-pct", String(safePercent));
  root.style.setProperty("--open-ratio", String(openRatio));
  root.style.setProperty("--open-overflow-pct", String(overflowPercent));
}

function setWakeupBlur(blurVh) {
  const safeBlur = Math.min(20, Math.max(0, Number(blurVh) || 0));
  root.style.setProperty(
    "--wakeup-blur-vh",
    `${Math.min(10, 0.55 + safeBlur * 0.35)}vh`,
  );
  root.style.setProperty(
    "--wakeup-blur-strong-vh",
    `${Math.min(16, 1.1 + safeBlur * 0.6)}vh`,
  );
  root.style.setProperty(
    "--wakeup-halo-mid-vh",
    `${Math.min(8, 0.8 + safeBlur * 0.45)}vh`,
  );
  root.style.setProperty(
    "--wakeup-halo-wide-vh",
    `${Math.min(12, 1.5 + safeBlur * 0.8)}vh`,
  );
}

const IMAGE_ZONE_SUFFIX = "orbis_6.png";
let imageZoneActive = false;

function setImageZone(image, zone, isDebug) {
  imageZoneActive =
    typeof image === "string" && image.endsWith(IMAGE_ZONE_SUFFIX);
  imageZone.classList.toggle("debug", imageZoneActive && isDebug);

  if (!imageZoneActive) {
    imageZone.classList.remove("active");
    return;
  }

  const rect = zone || {};
  const width = Number(rect.w ?? 2.0);
  const frameRect = imageZone.parentElement.getBoundingClientRect();
  imageZone.style.left = `${Number(rect.x ?? 57)}%`;
  imageZone.style.top = `${Number(rect.y ?? 44.1)}%`;
  imageZone.style.width = `${width}%`;
  imageZone.style.height = `${(width * frameRect.width) / frameRect.height}%`;
  imageZone.classList.add("active");
}

imageZone.addEventListener("click", () => {
  if (!imageZoneActive) return;

  setImageZone(null);
  resolveCitationScramble();

  setTimeout(() => {
    root.classList.add("citation-teleport-fade-prep");
    void root.offsetWidth;

    requestAnimationFrame(() => {
      root.classList.remove("citation-teleport-fade-prep");
      root.classList.add("citation-teleport-fade-out");
    });

    if (typeof SendNuiMessage === "function") {
      SendNuiMessage("easterEggZoneClicked", { image: wakeupImage.src });
    }
  }, CITATION_TELEPORT_DELAY_MS);
});

async function showCitation(payload) {
  const token = ++runToken;
  const image =
    typeof payload.image === "string" && payload.image.length > 0
      ? payload.image
      : null;

  if (image) {
    await loadCitationImage(image);
  }

  if (token !== runToken) {
    return;
  }

  setImageZone(image, payload.zone, Boolean(payload.debug));
  clearModes();

  const citationText =
    typeof payload.citation === "string" ? payload.citation : "";
  if (citationText === "<glitch>") {
    startCitationScramble();
  } else {
    citation.textContent = citationText;
  }

  root.classList.remove("visible");
  setEyelidDuration(0);
  setOpenPercent(100);
  setOpenState(true);
  void root.offsetWidth;
  root.classList.add("visible");

  await nextFrame();
  if (token !== runToken) {
    return;
  }

  root.classList.add("mode-citation");
  syncVortexAnimation();

  await wait(500);
  if (token === runToken) {
    root.classList.add("quote-visible");
  }
}

function closeCitation(notifyClient = true) {
  runToken++;
  setImageZone(null);
  clearModes();
  root.classList.remove("visible");
  syncVortexAnimation();

  if (notifyClient && typeof SendNuiMessage === "function") {
    SendNuiMessage("closeCitation", {});
  }
}

function showVortex(payload = {}) {
  runToken++;

  const image = payload.image;
  if (typeof image === "string" && image.length > 0) {
    wakeupImage.src = image;
  }

  clearModes();
  setEyelidDuration(0);
  setOpenPercent(100);
  setOpenState(true);
  root.classList.add("mode-vortex", "visible", "tunnel-active");
  syncVortexAnimation();
}

function hideUi() {
  runToken++;
  clearModes();
  root.classList.remove("visible");
  syncVortexAnimation();
}

async function playWakeup(payload) {
  const token = ++runToken;

  const preBlackMs = Number(payload.preBlackMs ?? 1000);
  const openSlowMs = Number(payload.openSlowMs ?? 3200);
  const openSlowPercent = Number(payload.openSlowPercent ?? 50);
  const closeMs = Number(payload.closeMs ?? 900);
  const finalOpenMs = Number(payload.finalOpenMs ?? 2200);
  const holdMs = Number(payload.holdMs ?? 1800);
  const wakeupBlurVh = Number(payload.wakeupBlurVh ?? 1);

  clearModes();
  setEyelidDuration(0);
  setOpenPercent(0);
  setWakeupBlur(wakeupBlurVh);
  setOpenState(false);
  root.classList.add("mode-wakeup", "visible");
  root.classList.remove("fade-lid-blur");
  syncVortexAnimation();

  await wait(Math.max(0, preBlackMs));
  if (token !== runToken) return;

  setEyelidDuration(openSlowMs);
  setOpenPercent(openSlowPercent);
  setOpenState(true);

  await wait(Math.max(0, openSlowMs + 120));
  if (token !== runToken) return;

  setEyelidDuration(closeMs);
  root.classList.remove("fade-lid-blur");
  setOpenState(false);

  await wait(Math.max(0, closeMs + 80));
  if (token !== runToken) return;

  setEyelidDuration(finalOpenMs);
  setOpenPercent(100);
  setOpenState(true);

  await wait(Math.min(220, Math.max(100, finalOpenMs * 0.2)));
  if (token !== runToken) return;

  root.classList.add("fade-lid-blur");

  await wait(
    Math.max(
      0,
      finalOpenMs + holdMs - Math.min(220, Math.max(100, finalOpenMs * 0.2)),
    ),
  );
  if (token !== runToken) return;

  clearModes();
  root.classList.remove("visible");
  syncVortexAnimation();
}

window.addEventListener("message", (event) => {
  const data = event.data || {};

  if (data.action === "playWakeup") {
    playWakeup(data);
    return;
  }

  if (data.action === "showCitation") {
    showCitation(data);
    return;
  }

  if (data.action === "showVortex") {
    showVortex(data);
    return;
  }

  if (data.action === "hideVortex" || data.action === "hideUI") {
    hideUi();
  }
});

window.addEventListener("keydown", (event) => {
  if (
    !root.classList.contains("visible") ||
    !root.classList.contains("mode-citation")
  ) {
    return;
  }

  if (event.key === "Escape" || event.key === "Backspace") {
    event.preventDefault();
    event.stopPropagation();
    closeCitation();
  }
});

window.addEventListener("resize", () => {
  if (vortexState.running) {
    resizeVortex();
    ensureVortexStars();
  }
});

window.orbisUiDebug = {
  showVortex,
  showCitation,
  playWakeup,
  hideUi,
  state() {
    return {
      classes: root.className,
      vortexRunning: vortexState.running,
      vortexCanvasReady: Boolean(vortexCanvas && (vortexGl || vortex2dCtx)),
      renderer: vortexGl ? "webgl" : "2d",
      vortexStars: vortexState.stars.length,
    };
  },
};
