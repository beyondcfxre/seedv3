/*
 * @SEED_LICENSE_HEADER
 * Copyright (c) 2025 SEED Project. All rights reserved.
 *
 * This software is proprietary and confidential.
 * Unauthorized copying of this file, via any medium is strictly prohibited.
 * Use is subject to license terms and written authorization from SLANTING STUDIOS.
*/


const Sfx = (function () {
	const AudioContextClass = window.AudioContext || window.webkitAudioContext;

	if (!AudioContextClass) {
		const noop = function () {};
		return { setVolume: noop, play: noop, setLoop: noop, silenceLoops: noop };
	}

	const ctx = new AudioContextClass();
	const master = ctx.createGain();
	master.connect(ctx.destination);

	const MASTER_VOLUME = 0.15;

	const ONE_SHOTS = ['ui_bite', 'ui_tick', 'ui_hook', 'ui_turn', 'ui_discovery'];

	const LOOPS = { reel_loop: 1.0, drag_loop: 1.0, strain_loop: 2.0 };

	const LOOP_SMOOTHING = 0.06;

	const buffers = {};
	const loops = {};

	function load(name) {
		return fetch('../sounds/' + name + '.ogg')
			.then(function (response) { return response.arrayBuffer(); })
			.then(function (data) { return ctx.decodeAudioData(data); })
			.then(function (buffer) { buffers[name] = buffer; })
			.catch(function () {});
	}

	ONE_SHOTS.forEach(load);

	Object.keys(LOOPS).forEach(function (name) {
		load(name).then(startLoop.bind(null, name));
	});

	function startLoop(name) {
		const buffer = buffers[name];
		if (!buffer) return;

		const source = ctx.createBufferSource();
		source.buffer = buffer;
		source.loop = true;
		source.loopStart = 0;
		source.loopEnd = Math.min(LOOPS[name], buffer.duration);

		const gain = ctx.createGain();
		gain.gain.value = 0;

		source.connect(gain);
		gain.connect(master);
		source.start();

		loops[name] = { source: source, gain: gain, volume: 0, rate: 1 };
	}

	function rampLoop(loop, volume, rate, smoothing) {
		if (Math.abs(volume - loop.volume) < 0.01 && Math.abs(rate - loop.rate) < 0.01) return;

		loop.volume = volume;
		loop.rate = rate;

		const now = ctx.currentTime;
		loop.gain.gain.setTargetAtTime(volume, now, smoothing);
		loop.source.playbackRate.setTargetAtTime(rate, now, smoothing);
	}

	function resume() {
		if (ctx.state === 'suspended') ctx.resume();
	}

	return {
		setVolume: function (volume) {
			master.gain.value = MASTER_VOLUME * (typeof volume === 'number' ? Math.max(0, Math.min(1, volume)) : 1);
			resume();
		},

		play: function (name, volume, rate) {
			const buffer = buffers[name];
			if (!buffer) return;

			resume();

			const source = ctx.createBufferSource();
			source.buffer = buffer;
			source.playbackRate.value = rate || 1;

			const gain = ctx.createGain();
			gain.gain.value = volume === undefined ? 1 : volume;

			source.connect(gain);
			gain.connect(master);
			source.start();
		},

		setLoop: function (name, volume, rate) {
			const loop = loops[name];
			if (!loop) return;

			rampLoop(loop, volume, rate || 1, LOOP_SMOOTHING);
		},

		silenceLoops: function () {
			for (const name in loops) {
				rampLoop(loops[name], 0, loops[name].rate, LOOP_SMOOTHING / 2);
			}
		},
	};
})();
