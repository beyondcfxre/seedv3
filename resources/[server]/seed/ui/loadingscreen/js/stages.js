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

  (window.LS_ENGINES = window.LS_ENGINES || {}).stages = ({ el }) => {
    const STAGES = ['INIT_BEFORE_MAP_LOADED', 'MAP', 'INIT_AFTER_MAP_LOADED', 'INIT_SESSION'];
    const WEIGHTS = [1.3 / 10, 4.2 / 10, 1.5 / 10, 3 / 10];
    const TOTALS = [70, 70, 70, 220];
    const TOTAL_WIDTH = 99.1;
    const MAX_LENGTHS = WEIGHTS.map((w) => w * TOTAL_WIDTH);

    const progress = [0, 0, 0, 0];
    const visible = [false, false, false, false];
    let stage = 0;
    let count = 0;

    const update = () => {
      for (let i = 0; i <= stage; i++) {
        const label = el(STAGES[i] + '-label');
        const bar = el(STAGES[i] + '-bar');

        if ((progress[i] > 0 || !progress[i - 1]) && !visible[i]) {
          label.style.display = 'inline-block';
          bar.style.display = 'inline-block';
          visible[i] = true;
        }

        bar.style.width = progress[i] * MAX_LENGTHS[i] + '%';
        label.style.width = MAX_LENGTHS[i] + '%';
      }
    };

    const doProgress = (type) => {
      const idx = STAGES.indexOf(type);
      if (idx < 0) return;

      if (idx > stage) {
        while (stage < idx) progress[stage++] = 1;
        count = 1;
        return;
      }

      count++;
      progress[stage] = Math.min(count / TOTALS[idx], 1);
      update();
    };

    update();

    const bump = (d) => {
      if (d.type) doProgress(d.type);
    };

    const handlers = {
      startInitFunction: bump,
      startInitFunctionOrder: bump,
      initFunctionInvoking: bump,
      initFunctionInvoked: bump,
      endInitFunction: bump,
      startDataFileEntries: bump,
      onDataFileEntry: (d) => {
        doProgress(d.type);
        bump(d);
      },
      performMapLoadFunction: () => doProgress('MAP'),
    };

    window.addEventListener('message', (e) => {
      const handler = handlers[(e.data || {}).eventName];
      if (handler) handler(e.data);
    });

    if (!window.invokeNative) {
      const open = (type) => () => {
        handlers.startInitFunction({ type });
        handlers.startInitFunctionOrder({ type });
      };
      const invoke = (type) => () => {
        handlers.initFunctionInvoking({ type });
        handlers.initFunctionInvoked({ type });
      };

      const steps = [
        open('MAP'),
        ...Array(5).fill(invoke('MAP')),
        () => handlers.startInitFunctionOrder({ type: 'MAP' }),
        invoke('MAP'),
        invoke('MAP'),
        open('INIT_SESSION'),
        ...Array(4).fill(invoke('INIT_SESSION')),
      ];

      setInterval(() => steps.length && steps.shift()(), 350);
    }
  };
})();
