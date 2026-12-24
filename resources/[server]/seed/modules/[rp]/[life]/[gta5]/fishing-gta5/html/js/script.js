/*
 * @SEED_LICENSE_HEADER
 * Copyright (c) 2025 SEED Project. All rights reserved.
 *
 * This software is proprietary and confidential.
 * Unauthorized copying of this file, via any medium is strictly prohibited.
 * Use is subject to license terms and written authorization from SLANTING STUDIOS.
*/


const DEG = Math.PI / 180;

const W = 460;
const H = 200;
const CX = W / 2;
const ARC_CY = 152;

const ARC_HALF_SPAN = 92;
const R_ARC = 132;
const W_ARC = 9;

const FISH_CY = ARC_CY - 52;
const R_DISC = 33;
const R_FISH_RING = 42;
const W_FISH_RING = 2;

const BAR_Y = 180;
const BAR_HALF = 196;

const FLIP_DURATION = 0.3;

const FISH_PITCH = 0.3;

const SAFE_COLOR = '#7fd17a';

const FIXED_DT = 1 / 120;

const MAX_CATCHUP = 0.25;

const PHASE = { IDLE: 'idle', STRIKE: 'strike', REEL: 'reel' };

const OUTCOME = { CAUGHT: 'caught', ESCAPED: 'escaped', SNAPPED: 'snapped' };

const PART = {
	ARC: 'arc',
	SAFE: 'safe',
	CURSOR: 'cursor',
	FISH: 'fish',
	PROGRESS: 'progress',
	FORCE: 'force',
};

const DIMMED_ALPHA = 0.14;

const TUTORIAL = {
	[PHASE.STRIKE]: [
		{
			part: PART.FISH,
			title: 'Un poisson a mordu',
			text: ""
		},
		{
			part: PART.ARC,
			title: "L'arc, c'est le temps qu'il vous reste",
			text: "Si il se vide complètement, le poisson repart avec l'appât.",
		},
		{
			part: null,
			icon: 'mouseLeft',
			title: 'À vous de ferrer',
			text: "Ferrez le poisson avant qu'il ne soit trop tard",
		},
	],
	[PHASE.REEL]: [
		{
			part: PART.CURSOR,
			title: 'Le curseur',
			text: "Il represente votre alignement par rapport au poisson.",
		},
		{
			part: PART.SAFE,
			title: 'La zone sûre',
			text: "Gardez le curseur dans cette zone, sinon la ligne va casser.",
		},
		{
			part: PART.FISH,
			title: 'Le poisson tire',
			text: "Le visuel indique la direction du poisson.",
		},
		{
			part: PART.FORCE,
			title: 'Contrôle',
			text: "Contrez sa direction avec la souris.",
		},
		{
			part: PART.PROGRESS,
			title: 'Fatigue',
			text: "Plus vous restez en zone sûre, plus vous le fatiguer et il sera à vous.",
		},
		{
			part: null,
			icon: 'mouseLR',
			title: 'À vous de jouer',
			text: "",
		},
	],
};

const STRIKE_TICK_SLOW = 0.32;
const STRIKE_TICK_FAST = 0.08;

const DISCOVERY_HOLD = 3200;
const DISCOVERY_FADE = 420;

const stage = document.getElementById('stage');
const vignette = document.getElementById('vignette');
const veil = document.getElementById('veil');
const canvas = document.getElementById('canvas');
const tutorial = document.getElementById('tutorial');
const tutorialTitle = document.getElementById('tutorialTitle');
const tutorialText = document.getElementById('tutorialText');
const tutorialKey = document.getElementById('tutorialKey');

const TUTORIAL_ICONS = {
	mouseLeft: document.getElementById('iconMouseLeft'),
	mouseLR: document.getElementById('iconMouseLR'),
};
const tutorialStep = document.getElementById('tutorialStep');
const tutorialStart = document.getElementById('tutorialStart');
const tutorialStartLabel = document.getElementById('tutorialStartLabel');
const discovery = document.getElementById('discovery');
const discoveryCard = document.getElementById('discoveryCard');
const discoveryName = document.getElementById('discoveryName');
const discoveryRarity = document.getElementById('discoveryRarity');

canvas.width = W;
canvas.height = H;

const ctx = canvas.getContext('2d');

let cfg = null;

let tutorialEnabled = false;

let readGate = false;

let tutorialSteps = null;
let tutorialIndex = 0;

let spotlight = null;

const state = {
	phase: PHASE.IDLE,

	holding: false,
	strikeArmed: false,
	inputSeen: false,
	strikeRemaining: 0,
	strikeTickIn: 0,

	axisRate: 0,

	cursor: 0,
	force: 0,

	safeCenter: 0,
	safeHalf: 0.16,

	fishDir: 1,
	fishSide: 1,
	fishTarget: 0,
	fishDiving: false,
	fishStrength: 0,
	fishChangeIn: 0,
	fishPull: 0,
	turnFlash: 0,

	clock: 0,
	facing: 1,

	progress: 0,
	tension: 0,

	hookFlash: 0,
};

let rafId = null;
let lastFrameAt = 0;

let accumulator = 0;


const clamp = (v, lo, hi) => (v < lo ? lo : v > hi ? hi : v);
const randBetween = (min, max) => min + Math.random() * (max - min);
const randRange = (range) => randBetween(range.min, range.max);

const cursorToDeg = (pos) => pos * ARC_HALF_SPAN;

const toCanvasAngle = (deg) => (deg - 90) * DEG;

function strokeArc(cy, radius, width, fromDeg, sweepDeg, style, cap = 'butt') {
	if (sweepDeg <= 0) return;

	ctx.beginPath();
	ctx.lineWidth = width;
	ctx.lineCap = cap;
	ctx.strokeStyle = style;
	ctx.arc(CX, cy, radius, toCanvasAngle(fromDeg), toCanvasAngle(fromDeg + sweepDeg));
	ctx.stroke();
}

function announceStep() {
	window.postMessage({ action: 'fishing:step' });
}

function announceGate(open) {
	window.postMessage({ action: 'fishing:gate', open: open });
}

function releaseReadGate() {
	readGate = false;
	spotlight = null;
	tutorialStart.classList.add('hidden');
	veil.style.opacity = '0';

	announceGate(false);
}

function advanceTutorial() {
	tutorialIndex += 1;

	if (tutorialSteps && tutorialIndex < tutorialSteps.length) {
		renderTutorialStep();
		return;
	}

	releaseReadGate();
}

function resetState() {
	state.phase = PHASE.IDLE;
	state.holding = false;
	state.strikeArmed = false;
	state.inputSeen = false;
	state.strikeRemaining = 0;
	state.strikeTickIn = 0;
	state.axisRate = 0;
	state.cursor = 0;
	state.force = 0;
	state.fishPull = 0;
	state.progress = 0;
	state.tension = 0;
	state.turnFlash = 0;
	state.hookFlash = 0;
	state.clock = 0;
	state.facing = 1;

	readGate = false;
	tutorialSteps = null;
	tutorialIndex = 0;
	spotlight = null;
}

function stopLoop() {
	if (rafId !== null) {
		cancelAnimationFrame(rafId);
		rafId = null;
	}
}

function hideStage() {
	stopLoop();
	Sfx.silenceLoops();
	stage.classList.add('hidden');
	stage.classList.remove('turn');
	tutorial.classList.add('hidden');
	tutorialStart.classList.add('hidden');
	vignette.style.opacity = '0';
	veil.style.opacity = '0';
}

function renderTutorialStep() {
	const step = tutorialSteps[tutorialIndex];
	const isLast = tutorialIndex === tutorialSteps.length - 1;

	spotlight = step.part;

	tutorialStep.textContent = (tutorialIndex + 1) + ' / ' + tutorialSteps.length;
	tutorialTitle.textContent = step.title;
	tutorialText.textContent = step.text;

	for (const id in TUTORIAL_ICONS) {
		TUTORIAL_ICONS[id].classList.toggle('hidden', step.icon !== id);
	}

	tutorialKey.classList.toggle('hidden', !step.icon);

	tutorialStartLabel.textContent = isLast ? 'pour commencer' : 'suivant';
	tutorialStart.classList.remove('hidden');

	veil.style.opacity = '1';

	announceGate(true);
	announceStep();

	tutorial.classList.add('hidden');
	void tutorial.offsetWidth;
	tutorial.classList.remove('hidden');
}

function renderTutorial(phase) {
	tutorialSteps = tutorialEnabled ? TUTORIAL[phase] : null;
	tutorialIndex = 0;
	readGate = tutorialSteps !== null;

	if (!tutorialSteps) {
		spotlight = null;
		tutorial.classList.add('hidden');
		tutorialStart.classList.add('hidden');
		veil.style.opacity = '0';
		announceGate(false);
		return;
	}

	renderTutorialStep();
}

function announcePhase(phase) {
	renderTutorial(phase);

	window.postMessage({ action: 'fishing:phase', phase: phase });
}

function finish(outcome) {
	hideStage();
	resetState();

	window.postMessage({ action: 'fishing:result', outcome: outcome });
}

function startStrike() {
	state.phase = PHASE.STRIKE;
	state.strikeRemaining = cfg.strikeDuration / 1000;
	state.strikeArmed = false;

	state.fishSide = Math.random() < 0.5 ? -1 : 1;
	pickFishMove();
	state.fishDir = Math.sign(state.fishTarget) || 1;
	state.turnFlash = 0;
	state.facing = state.fishDir;

	announcePhase(PHASE.STRIKE);
}

function pickFishMove() {
	const reel = cfg.reel;

	state.fishSide = Math.random() < reel.turnChance ? -state.fishSide : state.fishSide;
	state.fishDiving = Math.random() < reel.diveChance;

	const band = state.fishDiving ? reel.fishTargetLow : reel.fishTargetHigh;
	state.fishTarget = state.fishSide * randRange(band);

	state.fishStrength = randRange(reel.fishStrength);
	state.fishChangeIn = randRange(reel.fishChangeInterval) / 1000;
	state.turnFlash = 0.25;
}

function startReel() {
	const reel = cfg.reel;

	state.phase = PHASE.REEL;
	state.progress = 0;
	state.tension = 0;

	state.cursor = 0;
	state.force = 0;
	state.axisRate = 0;
	state.fishPull = 0;

	state.safeHalf = randRange(reel.safeZoneHalfWidth);
	state.safeCenter = randRange(reel.safeZoneCenter);

	state.hookFlash = 1;

	Sfx.play('ui_hook', 0.9);

	announcePhase(PHASE.REEL);
}


function updateStrike(dt) {
	state.strikeRemaining -= dt;
	state.strikeTickIn -= dt;

	if (state.strikeTickIn <= 0 && state.strikeRemaining > 0) {
		const left = clamp(state.strikeRemaining / (cfg.strikeDuration / 1000), 0, 1);

		state.strikeTickIn = STRIKE_TICK_FAST + (STRIKE_TICK_SLOW - STRIKE_TICK_FAST) * left;
		Sfx.play('ui_tick', 0.25 + 0.35 * (1 - left), 1 + 0.25 * (1 - left));
	}

	if (state.strikeRemaining <= 0) {
		finish(OUTCOME.ESCAPED);
	}
}

function updateReel(dt) {
	const reel = cfg.reel;

	state.fishChangeIn -= dt;
	if (state.fishChangeIn <= 0) {
		pickFishMove();

		Sfx.play('ui_turn', 0.2 + 0.35 * clamp(state.fishStrength / reel.fishStrength.max, 0, 1));

		stage.classList.remove('turn');
		void stage.offsetWidth;
		stage.classList.add('turn');
	}

	state.force = clamp(state.force + state.axisRate * reel.forceSensitivity * dt, -1, 1);

	state.force -= state.force * reel.forceDecay * dt;

	const toTarget = state.fishTarget - state.cursor;
	const approach = clamp(Math.abs(toTarget) / reel.fishApproach, 0, 1);
	const targetPull = Math.sign(toTarget) * state.fishStrength * approach;

	if (Math.abs(toTarget) > 0.06) {
		state.fishDir = Math.sign(toTarget);
	}

	const pullStep = reel.fishAccel * dt;
	const pullDelta = targetPull - state.fishPull;

	state.fishPull += Math.abs(pullDelta) <= pullStep ? pullDelta : Math.sign(pullDelta) * pullStep;

	const slope = reel.slopeStrength * Math.sin(state.cursor * ARC_HALF_SPAN * DEG);

	const velocity = state.fishPull + state.force * reel.playerAuthority + slope;
	state.cursor = clamp(state.cursor + velocity * dt, -1, 1);

	const inSafe = Math.abs(state.cursor - state.safeCenter) <= state.safeHalf;

	if (inSafe) {
		state.progress += reel.progressGain * dt;
		state.tension -= reel.tensionDecay * dt;
	} else {
		state.progress -= reel.progressDecay * dt;
		state.tension += reel.tensionGainOutside * dt;

		if (Math.abs(state.cursor) >= 1) {
			state.tension += reel.tensionGainRail * dt;
		}
	}

	state.progress = clamp(state.progress, 0, 100);
	state.tension = clamp(state.tension, 0, 100);

	if (state.tension >= 100) {
		finish(OUTCOME.SNAPPED);
	} else if (state.progress >= 100) {
		finish(OUTCOME.CAUGHT);
	}
}


function withPart(part, draw) {
	ctx.save();
	ctx.globalAlpha = spotlight === null || spotlight === part ? 1 : DIMMED_ALPHA;
	draw();
	ctx.restore();
}

function demoWave() {
	return 0.5 + 0.5 * Math.sin(state.clock * 1.5);
}

function demoed(part, real, demo) {
	return spotlight === part ? demo() : real;
}

function trackColor() {
	const t = state.tension / 100;
	return `rgba(${Math.round(30 + 110 * t)}, ${Math.round(34 - 10 * t)}, ${Math.round(38 - 12 * t)}, ${0.5 + 0.25 * t})`;
}

function drawArcTrack() {
	const t = state.tension / 100;

	ctx.save();
	if (t > 0.8) {
		ctx.shadowBlur = 9 * (t - 0.8) / 0.2;
		ctx.shadowColor = 'rgba(255, 70, 70, 0.75)';
	}
	strokeArc(ARC_CY, R_ARC, W_ARC, -ARC_HALF_SPAN, ARC_HALF_SPAN * 2, trackColor());
	ctx.restore();
}

function drawSafeZone() {
	const from = cursorToDeg(state.safeCenter - state.safeHalf);
	const sweep = cursorToDeg(state.safeCenter + state.safeHalf) - from;

	strokeArc(ARC_CY, R_ARC, W_ARC, from, sweep, SAFE_COLOR);
}

function drawCursor() {
	const cursor = demoed(PART.CURSOR, state.cursor, function () {
		return state.fishDir * 0.62 * demoWave();
	});

	const a = toCanvasAngle(cursorToDeg(cursor));
	const cos = Math.cos(a);
	const sin = Math.sin(a);
	const inner = R_ARC - W_ARC / 2 - 1;
	const outer = R_ARC + W_ARC / 2 + 1;

	ctx.save();
	ctx.beginPath();
	ctx.lineWidth = 1.5;
	ctx.strokeStyle = 'rgba(255, 255, 255, 0.95)';
	ctx.moveTo(CX + cos * inner, ARC_CY + sin * inner);
	ctx.lineTo(CX + cos * outer, ARC_CY + sin * outer);
	ctx.stroke();
	ctx.restore();
}

function drawDisc() {
	ctx.save();
	ctx.beginPath();
	ctx.arc(CX, FISH_CY, R_DISC, 0, Math.PI * 2);
	ctx.fillStyle = 'rgba(255, 255, 255, 0.05)';
	ctx.fill();
	ctx.lineWidth = 1;
	ctx.strokeStyle = 'rgba(255, 255, 255, 0.2)';
	ctx.stroke();
	ctx.restore();
}

function drawFish(alpha) {
	const L = 22;
	const HH = 9.5;

	const vigour = 0.6 + state.fishStrength * 0.9;
	const wag = Math.sin(state.clock * 9 * vigour) * 0.42 * vigour;
	const bob = Math.sin(state.clock * 3.4) * 1.4;

	ctx.save();
	ctx.globalAlpha = alpha;
	ctx.translate(CX, FISH_CY + bob);
	ctx.scale(-state.facing, 1);
	const pitch = state.facing * FISH_PITCH * (state.fishDiving ? 1 : -1);

	ctx.rotate(pitch + Math.sin(state.clock * 3.4) * 0.05 + (1 - Math.abs(state.facing)) * 0.35);

	ctx.fillStyle = '#ffffff';

	ctx.save();
	ctx.translate(L * 0.78, 0);
	ctx.rotate(wag);
	ctx.beginPath();
	ctx.moveTo(0, 0);
	ctx.lineTo(L * 0.5, -HH * 0.95);
	ctx.quadraticCurveTo(L * 0.3, 0, L * 0.5, HH * 0.95);
	ctx.closePath();
	ctx.fill();
	ctx.restore();

	ctx.beginPath();
	ctx.moveTo(-L * 0.02, -HH * 0.78);
	ctx.quadraticCurveTo(L * 0.22 + wag * 4, -HH * 1.75, L * 0.46, -HH * 0.42);
	ctx.closePath();
	ctx.fill();

	ctx.beginPath();
	ctx.moveTo(-L, 0);
	ctx.quadraticCurveTo(-L * 0.4, -HH * 1.06, L * 0.42, -HH * 0.58);
	ctx.quadraticCurveTo(L * 0.7, -HH * 0.26, L * 0.8, 0);
	ctx.quadraticCurveTo(L * 0.7, HH * 0.26, L * 0.42, HH * 0.58);
	ctx.quadraticCurveTo(-L * 0.4, HH * 1.06, -L, 0);
	ctx.fill();

	ctx.save();
	ctx.globalAlpha = alpha * 0.55;
	ctx.beginPath();
	ctx.moveTo(-L * 0.24, HH * 0.18);
	ctx.quadraticCurveTo(-L * 0.02, HH * 1.15 + wag * 2, L * 0.2, HH * 0.3);
	ctx.closePath();
	ctx.fill();
	ctx.restore();

	ctx.beginPath();
	ctx.fillStyle = 'rgba(20, 26, 32, 0.95)';
	ctx.arc(-L * 0.56, -HH * 0.22, 1.5, 0, Math.PI * 2);
	ctx.fill();

	ctx.restore();
}

function drawProgressRing() {
	const progress = demoed(PART.PROGRESS, state.progress, function () {
		return 15 + 70 * demoWave();
	});

	strokeArc(FISH_CY, R_FISH_RING, W_FISH_RING, 0, 360, 'rgba(255, 255, 255, 0.1)');
	strokeArc(FISH_CY, R_FISH_RING, W_FISH_RING, 0, 360 * (progress / 100), 'rgba(255, 255, 255, 0.85)', 'round');
}

function drawChevron(x, dir) {
	ctx.save();
	ctx.beginPath();
	ctx.lineWidth = 1.5;
	ctx.lineCap = 'round';
	ctx.lineJoin = 'round';
	ctx.strokeStyle = 'rgba(255, 255, 255, 0.4)';
	ctx.moveTo(x - dir * 4, BAR_Y - 6);
	ctx.lineTo(x + dir * 4, BAR_Y);
	ctx.lineTo(x - dir * 4, BAR_Y + 6);
	ctx.stroke();
	ctx.restore();
}

function drawMouseGlyph(x) {
	const w = 13;
	const h = 19;
	const r = w / 2;

	ctx.save();
	ctx.translate(x, BAR_Y);

	ctx.beginPath();
	ctx.moveTo(-w / 2, -h / 2 + r);
	ctx.arcTo(-w / 2, -h / 2, -w / 2 + r, -h / 2, r);
	ctx.lineTo(w / 2 - r, -h / 2);
	ctx.arcTo(w / 2, -h / 2, w / 2, -h / 2 + r, r);
	ctx.lineTo(w / 2, h / 2 - r);
	ctx.arcTo(w / 2, h / 2, w / 2 - r, h / 2, r);
	ctx.lineTo(-w / 2 + r, h / 2);
	ctx.arcTo(-w / 2, h / 2, -w / 2, h / 2 - r, r);
	ctx.closePath();
	ctx.fillStyle = 'rgba(14, 18, 24, 0.55)';
	ctx.fill();
	ctx.lineWidth = 1.4;
	ctx.strokeStyle = 'rgba(255, 255, 255, 0.9)';
	ctx.stroke();

	ctx.beginPath();
	ctx.lineWidth = 1.4;
	ctx.lineCap = 'round';
	ctx.strokeStyle = 'rgba(255, 255, 255, 0.9)';
	ctx.moveTo(0, -h / 2 + 4);
	ctx.lineTo(0, -h / 2 + 8);
	ctx.stroke();

	ctx.restore();
}

function drawForceBar() {
	ctx.save();
	ctx.beginPath();
	ctx.lineWidth = 1;
	ctx.strokeStyle = 'rgba(255, 255, 255, 0.22)';
	ctx.moveTo(CX - BAR_HALF, BAR_Y);
	ctx.lineTo(CX + BAR_HALF, BAR_Y);
	ctx.stroke();
	ctx.restore();

	const force = demoed(PART.FORCE, state.force, function () {
		return Math.sin(state.clock * 1.4) * 0.72;
	});

	drawChevron(CX - BAR_HALF - 16, -1);
	drawChevron(CX + BAR_HALF + 16, 1);
	drawMouseGlyph(CX + force * BAR_HALF);
}

function drawStrike() {
	const ratio = clamp(state.strikeRemaining / (cfg.strikeDuration / 1000), 0, 1);

	withPart(PART.ARC, function () {
		strokeArc(ARC_CY, R_ARC, W_ARC, -ARC_HALF_SPAN, ARC_HALF_SPAN * 2, 'rgba(30, 34, 38, 0.5)');
		strokeArc(ARC_CY, R_ARC, W_ARC, -ARC_HALF_SPAN * ratio, ARC_HALF_SPAN * 2 * ratio, 'rgba(255, 255, 255, 0.9)');
	});

	withPart(PART.FISH, function () {
		drawDisc();
		drawFish(0.5 + 0.4 * ratio);
	});
}

function drawReel() {
	withPart(PART.ARC, drawArcTrack);
	withPart(PART.SAFE, drawSafeZone);
	withPart(PART.CURSOR, drawCursor);

	withPart(PART.FISH, function () {
		drawDisc();
		drawFish(0.92);
	});

	withPart(PART.PROGRESS, drawProgressRing);
	withPart(PART.FORCE, drawForceBar);

	if (state.hookFlash > 0) {
		ctx.save();
		ctx.globalAlpha = state.hookFlash * 0.3;
		ctx.fillStyle = '#ffffff';
		ctx.beginPath();
		ctx.arc(CX, ARC_CY, R_ARC, 0, Math.PI * 2);
		ctx.fill();
		ctx.restore();
	}
}

function updateFishAnimation(dt) {
	state.clock += dt;

	state.turnFlash = Math.max(0, state.turnFlash - dt);
	state.hookFlash = Math.max(0, state.hookFlash - dt * 2.5);

	const step = (2 / FLIP_DURATION) * dt;
	const delta = state.fishDir - state.facing;

	if (Math.abs(delta) <= step) {
		state.facing = state.fishDir;
	} else {
		state.facing += Math.sign(delta) * step;
	}
}

function updateReelSound() {
	if (state.phase !== PHASE.REEL || readGate) {
		Sfx.silenceLoops();
		return;
	}

	const inSafe = Math.abs(state.cursor - state.safeCenter) <= state.safeHalf;
	const tension = state.tension / 100;
	const pinned = Math.abs(state.cursor) >= 1;

	Sfx.setLoop('reel_loop', inSafe ? 0.5 : 0.1, 0.85 + 0.45 * (state.progress / 100));
	Sfx.setLoop('drag_loop', inSafe ? 0 : 0.25 + 0.2 * tension + (pinned ? 0.25 : 0), 0.85 + 0.35 * tension);
	Sfx.setLoop('strain_loop', 0.65 * Math.pow(clamp((tension - 0.25) / 0.75, 0, 1), 1.5), 0.9 + 0.25 * tension);
}

function render() {
	updateReelSound();

	ctx.clearRect(0, 0, W, H);

	if (state.phase === PHASE.STRIKE) {
		drawStrike();
	} else if (state.phase === PHASE.REEL) {
		drawReel();
		vignette.style.opacity = String(clamp((state.tension - 45) / 55, 0, 1) * 0.85);
	}
}


const STATE_REPORT_INTERVAL = 50;
let lastReportAt = 0;

function reportState(now) {
	if (state.phase !== PHASE.REEL || readGate || now - lastReportAt < STATE_REPORT_INTERVAL) return;

	lastReportAt = now;
	window.postMessage({
		action: 'fishing:state',
		cursor: state.cursor,
		fish: clamp(state.fishTarget, -1, 1),
		tension: state.tension / 100,
		progress: state.progress / 100,
	});
}

function frame(now) {
	accumulator += Math.min((now - lastFrameAt) / 1000, MAX_CATCHUP);
	lastFrameAt = now;

	while (accumulator >= FIXED_DT) {
		accumulator -= FIXED_DT;

		updateFishAnimation(FIXED_DT);

		if (readGate) {
			continue;
		}

		if (state.phase === PHASE.STRIKE) {
			updateStrike(FIXED_DT);
		} else if (state.phase === PHASE.REEL) {
			updateReel(FIXED_DT);
		}

		if (rafId === null) return;
	}

	reportState(now);
	render();
	rafId = requestAnimationFrame(frame);
}


let discoveryTimer = null;

function endDiscovery() {
	discoveryTimer = null;

	discovery.classList.add('hidden');
	discoveryCard.classList.remove('out');

	window.postMessage({ action: 'fishing:discoveryDone' });
}

function showDiscovery(fish) {
	if (discoveryTimer !== null) {
		clearTimeout(discoveryTimer);
	}

	discoveryName.textContent = fish.label || '';
	discoveryRarity.textContent = fish.rarityLabel || '';
	discoveryCard.style.setProperty('--rarity', fish.rarityColor || '#d7dde3');

	discovery.classList.add('hidden');
	discoveryCard.classList.remove('out');
	void discovery.offsetWidth;
	discovery.classList.remove('hidden');

	discoveryTimer = setTimeout(function () {
		discoveryCard.classList.add('out');
		discoveryTimer = setTimeout(endDiscovery, DISCOVERY_FADE);
	}, DISCOVERY_HOLD);
}


function onInput(data) {
	if (typeof data.axisRate === 'number') {
		state.axisRate = data.axisRate;
	}

	if (typeof data.holding !== 'boolean') return;

	const wasHolding = state.holding;
	const isFirst = !state.inputSeen;

	state.inputSeen = true;
	state.holding = data.holding;

	if (state.phase !== PHASE.STRIKE) return;

	if (!data.holding) {
		state.strikeArmed = true;
		return;
	}

	if (isFirst) {
		state.strikeArmed = false;
		return;
	}

	if (readGate) return;

	if (!wasHolding && state.strikeArmed) {
		startReel();
	}
}

function onStart(data) {
	cfg = { strikeDuration: data.strikeDuration, reel: data.reel };
	tutorialEnabled = data.tutorial === true;

	Sfx.setVolume(data.volume);
	Sfx.play('ui_bite', 0.7);

	resetState();
	startStrike();

	stage.classList.remove('hidden');
	vignette.style.opacity = '0';

	stopLoop();
	lastFrameAt = performance.now();
	accumulator = 0;
	rafId = requestAnimationFrame(frame);
}

window.addEventListener('message', function (event) {
	const data = event.data;
	if (!data) return;

	switch (data.action) {
		case 'fishing:start':
			onStart(data);
			break;

		case 'fishing:input':
			onInput(data);
			break;

		case 'fishing:next':
			if (readGate) advanceTutorial();
			break;

		case 'fishing:discovery':
			Sfx.setVolume(data.volume);
			Sfx.play('ui_discovery', 0.75);
			showDiscovery(data.fish || {});
			break;

		case 'fishing:stop':
			hideStage();
			resetState();
			break;
	}
});
