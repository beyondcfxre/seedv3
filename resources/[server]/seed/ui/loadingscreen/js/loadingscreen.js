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

  const cfg = window.nuiHandoverData || {};
  const root = document.documentElement;
  const ui = root.classList.contains('ui-panel') ? 'panel' : root.classList.contains('ui-stages') ? 'stages' : 'plain';

  const el = (id) => document.getElementById(id);
  const list = (v) => (Array.isArray(v) ? v.filter((s) => typeof s === 'string' && s) : []);

  const cycler = (items, shuffle = true) => {
    const order = items.map((_, i) => i);

    if (shuffle) {
      for (let i = order.length - 1; i > 0; i--) {
        const j = Math.floor(Math.random() * (i + 1));
        const swap = order[i];
        order[i] = order[j];
        order[j] = swap;
      }
    }

    let n = -1;
    return () => items[order[++n % order.length]];
  };

  const ready = () => document.body.classList.add('is-ready');

  if (ui === 'panel') {
    const font = document.createElement('link');
    font.rel = 'stylesheet';
    font.href = 'https://fonts.googleapis.com/css2?family=Poppins:wght@400;500&display=swap';
    document.head.appendChild(font);
  }

  const music = cfg.music || {};
  const sources = list(music.urls);


  const video = el('loading-video');

  if (typeof cfg.videoUrl === 'string' && cfg.videoUrl) {
    video.hidden = false;
    video.src = cfg.videoUrl;
    video.volume = 0.2;
    video.muted = !(ui === 'plain' && !sources.length);
    video.load();
    video.play().catch(() => {});
  }


  const logo = el('logo');

  if (cfg.logo && cfg.logo.url) {
    logo.src = cfg.logo.url;
    logo.hidden = false;
  }


  const images = cfg.images || {};
  const urls = list(images.urls);

  if (urls.length) {
    const holdMs = images.holdMs || 6500;
    const fadeMs = images.fadeMs || 1200;
    const bg = el('bg');
    const nextUrl = cycler(urls, !!images.shuffle);
    let current = null;

    root.style.setProperty('--fade', fadeMs + 'ms');

    const preload = (url) =>
      new Promise((resolve) => {
        const probe = new Image();
        probe.onload = () => resolve(true);
        probe.onerror = () => resolve(false);
        probe.src = url;
      });

    let failures = 0;

    const showNextShot = async () => {
      const url = nextUrl();

      if (!(await preload(url))) {
        if (++failures < urls.length) showNextShot();
        else setTimeout(showNextShot, 30000);
        return;
      }

      failures = 0;

      const shot = document.createElement('img');
      shot.className = 'shot';
      shot.src = url;
      bg.appendChild(shot);

      void shot.offsetWidth;
      shot.classList.add('is-visible');

      const previous = current;
      current = shot;

      if (previous) {
        previous.classList.remove('is-visible');
        setTimeout(() => previous.remove(), fadeMs);
      } else {
        ready();
      }

      setTimeout(showNextShot, holdMs + fadeMs);
    };

    showNextShot();
  }

  setTimeout(ready, 2500);


  const hint = document.querySelector('.enable_music');

  if (ui !== 'panel' && sources.length) {
    const audio = el('music');

    sources.forEach((src) => {
      const source = document.createElement('source');
      source.src = src;
      audio.appendChild(source);
    });

    audio.volume = typeof music.volume === 'number' ? music.volume : 0.2;
    audio.play().catch(() => {});
    hint.innerHTML = 'Appuyez sur <strong>ESPACE</strong> pour mettre en pause la musique';

    let playing = true;

    window.addEventListener('keydown', (e) => {
      if (e.keyCode !== 32) return;

      if (playing) audio.pause();
      else audio.play().catch(() => {});

      playing = !playing;
    });
  } else if (ui === 'plain' && !video.hidden) {
    const toggleMute = (shouldMute) => {
      video.muted = shouldMute !== undefined ? shouldMute : !video.muted;
      hint.innerHTML = video.muted
        ? 'Appuyez sur <strong>ESPACE</strong> pour activer le son'
        : 'Appuyez sur <strong>ESPACE</strong> pour couper le son';
    };

    window.addEventListener('keydown', (e) => {
      if (e.keyCode === 32) toggleMute();
    });

    toggleMute(false);
  }

  window.focus();

  const engine = window.LS_ENGINES && window.LS_ENGINES[ui];
  if (engine) engine({ cfg, el, list, cycler });
})();
