/*
 * @SEED_LICENSE_HEADER
 * Copyright (c) 2025 SEED Project. All rights reserved.
 *
 * This software is proprietary and confidential.
 * Unauthorized copying of this file, via any medium is strictly prohibited.
 * Use is subject to license terms and written authorization from SLANTING STUDIOS.
 */

(() => {
  'use strict';

  (window.LS_ENGINES = window.LS_ENGINES || {}).panel = ({ cfg, el, list, cycler }) => {
    const STAGE_WEIGHTS = [0.13, 0.42, 0.15, 0.3];
    const STAGES = ['INIT_BEFORE_MAP_LOADED', 'MAP', 'INIT_AFTER_MAP_LOADED', 'INIT_SESSION'];
    const MAP = STAGES.indexOf('MAP');

    const fill = el('fill');
    const pct = el('pct');
    const tipBox = el('tip');
    const audio = el('music');
    const muteBtn = el('mute');
    const muteLabel = el('mute-label');

    const tips = list(cfg.tips);
    const tipHoldMs = cfg.tipHoldMs || 8500;
    const music = cfg.music || {};
    const sources = list(music.urls);
    const volume = typeof music.volume === 'number' ? music.volume : 0.28;
    const fadeInMs = typeof music.fadeInMs === 'number' ? music.fadeInMs : 2600;


    if (tips.length) {
      const nextTip = cycler(tips);
      let currentTip = null;

      const showNextTip = () => {
        const line = document.createElement('p');
        line.className = 'tip__line tip__line--enter';
        line.textContent = nextTip();
        tipBox.appendChild(line);

        void line.offsetWidth;
        line.classList.remove('tip__line--enter');

        const previous = currentTip;
        currentTip = line;

        if (previous) {
          previous.classList.add('tip__line--leave');
          setTimeout(() => previous.remove(), 500);
        }

        setTimeout(showNextTip, tipHoldMs);
      };

      showNextTip();
    }


    const sum = STAGE_WEIGHTS.reduce((a, b) => a + b, 0);
    const bounds = STAGE_WEIGHTS.reduce((acc, w) => acc.concat(acc[acc.length - 1] + w / sum), [0]);

    let stage = -1;
    let target = 0;
    let shown = 0;
    let mapSeen = 0;
    let mapTotal = 0;

    const stageEnd = () => bounds[Math.max(stage, 0) + 1];

    const setTarget = (value) => {
      if (value > target) target = Math.min(value, 1);
    };

    const easeInStage = (k) => setTarget(target + (stageEnd() - target) * k);

    const enterStage = (name) => {
      const i = STAGES.indexOf(name);
      if (i < 0 || i <= stage) return;
      stage = i;
      setTarget(bounds[i]);
    };

    const ease = (from, to, dt) => {
      const k = 1 - Math.exp(-dt / 220);
      return Math.min(to, from + Math.max((to - from) * k, dt * 0.00002));
    };

    let last = 0;

    const advance = (now) => {
      const dt = last ? Math.min(now - last, 250) : 0;
      last = now;
      if (shown >= target || dt <= 0) return;

      shown = ease(shown, target, dt);
      fill.style.width = (shown * 100).toFixed(2) + '%';
      pct.textContent = Math.round(shown * 100) + '%';
    };

    const frame = (now) => {
      advance(now);
      requestAnimationFrame(frame);
    };

    requestAnimationFrame(frame);

    setInterval(() => {
      easeInStage(0.01);
      advance(performance.now());
    }, 250);

    const handlers = {
      loadProgress: (d) => {
        if (typeof d.loadFraction === 'number') setTarget(d.loadFraction);
      },
      startInitFunction: (d) => enterStage(d.type),
      startInitFunctionOrder: (d) => enterStage(d.type),
      initFunctionInvoking: (d) => {
        enterStage(d.type);
        easeInStage(0.02);
      },
      endInitFunction: (d) => {
        enterStage(d.type);
        easeInStage(0.6);
      },
      startDataFileEntries: (d) => {
        enterStage('MAP');
        mapTotal = d.count || 0;
      },
      onDataFileEntry: () => {
        enterStage('MAP');
        mapSeen++;
        if (!mapTotal) return easeInStage(0.02);
        const f = Math.min(mapSeen / mapTotal, 1);
        setTarget(bounds[MAP] + f * (bounds[MAP + 1] - bounds[MAP]));
      },
      endDataFileEntries: () => easeInStage(0.6),
      performMapLoadFunction: () => {
        enterStage('MAP');
        easeInStage(0.02);
      },
    };


    let muted = false;
    let volumeTimer = null;

    const fadeAudio = (to, ms) => {
      clearInterval(volumeTimer);

      const from = audio.volume;
      const steps = Math.max(1, Math.round(ms / 50));
      let step = 0;

      volumeTimer = setInterval(() => {
        step++;
        audio.volume = Math.min(1, Math.max(0, from + (to - from) * (step / steps)));
        if (step >= steps) clearInterval(volumeTimer);
      }, 50);
    };

    if (sources.length) {
      sources.forEach((src) => {
        const source = document.createElement('source');
        source.src = src;
        audio.appendChild(source);
      });

      let deadSources = 0;

      audio.addEventListener(
        'error',
        () => {
          if (++deadSources < sources.length) return;
          console.warn('[loadingscreen] aucune source audio lisible :', sources);
        },
        true
      );

      audio.volume = 0;
      const startMusic = (ms) => audio.play().then(() => fadeAudio(volume, ms));

      startMusic(fadeInMs).catch(() => {
        const resume = () => startMusic(fadeInMs).catch(() => {});
        window.addEventListener('pointerdown', resume, { once: true });
      });

      const toggleMute = () => {
        muted = !muted;
        muteBtn.classList.toggle('is-muted', muted);
        muteLabel.textContent = muted ? 'Réactiver la musique' : 'Couper la musique';

        if (muted) return fadeAudio(0, 220);

        startMusic(420).catch(() => {});
      };

      muteBtn.addEventListener('click', toggleMute);

      window.addEventListener('keydown', (e) => {
        if (e.code !== 'Space' && e.keyCode !== 32) return;
        e.preventDefault();

        if (e.repeat) return;

        toggleMute();
      });
    } else {
      muteBtn.hidden = true;
    }

    window.addEventListener('message', (e) => {
      const data = e.data || {};

      if (data.type === 'CONNECTED') {
        setTarget(1);
        if (sources.length) fadeAudio(0, 400);
        document.body.classList.add('is-done');
        return;
      }

      const handler = handlers[data.eventName];
      if (handler) handler(data);
    });

    if (!window.invokeNative) {
      const timers = [];
      const at = (ms, fn) => timers.push(setTimeout(fn, ms));

      at(400, () => handlers.startInitFunction({ type: 'INIT_BEFORE_MAP_LOADED' }));
      at(2600, () => handlers.endInitFunction({ type: 'INIT_BEFORE_MAP_LOADED' }));
      at(3200, () => {
        handlers.startDataFileEntries({ type: 'MAP', count: 700 });
        let n = 0;
        const entries = setInterval(() => {
          handlers.onDataFileEntry({ type: 'MAP' });
          if (++n >= 700) clearInterval(entries);
        }, 22);
        timers.push(entries);
      });
      at(22000, () => handlers.startInitFunction({ type: 'INIT_AFTER_MAP_LOADED' }));
      at(27000, () => handlers.startInitFunction({ type: 'INIT_SESSION' }));

      window.addEventListener('message', () => timers.forEach(clearTimeout), { once: true });
    }
  };
})();
