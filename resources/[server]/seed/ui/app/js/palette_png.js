/*
 * @SEED_LICENSE_HEADER
 * Copyright (c) 2025 SEED Project. All rights reserved.
 * 
 * This software is proprietary and confidential.
 * Unauthorized copying of this file, via any medium is strictly prohibited.
 * Use is subject to license terms and written authorization from SLANTING STUDIOS.
*/

(() => {
    const PALETTE_MAX_COLORS = 255;
    const PALETTE_SAMPLE_PIXELS = 16384;
    const PALETTE_REFINE_PASSES = 4;

    const toPaletteSpace = (data, i) => {
        const factor = data[i + 3] / 255;

        return [data[i] * factor, data[i + 1] * factor, data[i + 2] * factor, data[i + 3]];
    };

    const nearestPaletteIndex = (palette, color) => {
        let bestDistance = Infinity;
        let bestIndex = 0;

        for (let k = 0; k < palette.length; k++) {
            const entry = palette[k];
            const distance = (entry[0] - color[0]) ** 2 + (entry[1] - color[1]) ** 2 + (entry[2] - color[2]) ** 2 + (entry[3] - color[3]) ** 2;

            if (distance < bestDistance) {
                bestDistance = distance;
                bestIndex = k;
            }
        }

        return bestIndex;
    };

    const toPaletteBox = colors => {
        let score = -1;
        let channel = 0;

        if (colors.length > 1) {
            for (let c = 0; c < 4; c++) {
                let low = Infinity;
                let high = -Infinity;

                for (const color of colors) {
                    low = Math.min(low, color[c]);
                    high = Math.max(high, color[c]);
                }

                const spread = (high - low) ** 2 * colors.length;

                if (spread > score) {
                    score = spread;
                    channel = c;
                }
            }
        }

        return { colors, score, channel };
    };

    const averageColor = colors => {
        const sum = [0, 0, 0, 0];

        for (const color of colors) {
            for (let c = 0; c < 4; c++) {
                sum[c] += color[c];
            }
        }

        return sum.map(value => value / colors.length);
    };

    const buildPalette = data => {
        let opaqueCount = 0;

        for (let i = 3; i < data.length; i += 4) {
            if (data[i] !== 0) {
                opaqueCount++;
            }
        }

        const step = Math.max(1, Math.floor(opaqueCount / PALETTE_SAMPLE_PIXELS));
        const sample = [];
        let opaqueIndex = 0;

        for (let i = 0; i < data.length; i += 4) {
            if (data[i + 3] !== 0 && opaqueIndex++ % step === 0) {
                sample.push(toPaletteSpace(data, i));
            }
        }

        if (sample.length === 0) {
            return [];
        }

        const boxes = [toPaletteBox(sample)];

        while (boxes.length < PALETTE_MAX_COLORS) {
            let target = 0;

            for (let b = 1; b < boxes.length; b++) {
                if (boxes[b].score > boxes[target].score) {
                    target = b;
                }
            }

            const box = boxes[target];

            if (box.score <= 0) {
                break;
            }

            const sorted = box.colors.sort((a, b) => a[box.channel] - b[box.channel]);
            const middle = sorted.length >> 1;

            boxes.splice(target, 1, toPaletteBox(sorted.slice(0, middle)), toPaletteBox(sorted.slice(middle)));
        }

        let palette = boxes.map(box => averageColor(box.colors));

        for (let pass = 0; pass < PALETTE_REFINE_PASSES; pass++) {
            const groups = palette.map(() => []);

            for (const color of sample) {
                groups[nearestPaletteIndex(palette, color)].push(color);
            }

            palette = palette.map((entry, k) => groups[k].length > 0 ? averageColor(groups[k]) : entry);
        }

        return palette;
    };

    const CRC_TABLE = Array.from({ length: 256 }, (_, n) => {
        let crc = n;

        for (let k = 0; k < 8; k++) {
            crc = crc & 1 ? 0xedb88320 ^ (crc >>> 1) : crc >>> 1;
        }

        return crc >>> 0;
    });

    const toPngChunk = (type, body) => {
        const chunk = new Uint8Array(12 + body.length);
        const view = new DataView(chunk.buffer);

        view.setUint32(0, body.length);

        for (let i = 0; i < 4; i++) {
            chunk[4 + i] = type.charCodeAt(i);
        }

        chunk.set(body, 8);

        let crc = 0xffffffff;

        for (let i = 4; i < 8 + body.length; i++) {
            crc = CRC_TABLE[(crc ^ chunk[i]) & 0xff] ^ (crc >>> 8);
        }

        view.setUint32(8 + body.length, (crc ^ 0xffffffff) >>> 0);

        return chunk;
    };

    window.encodePalettePng = async (data, width, height) => {
        const palette = buildPalette(data);
        const rows = new Uint8Array(height * (width + 1));
        const indexByColor = new Map();

        for (let y = 0; y < height; y++) {
            for (let x = 0; x < width; x++) {
                const i = (y * width + x) * 4;

                if (data[i + 3] === 0) {
                    continue;
                }

                const key = ((data[i] << 24) | (data[i + 1] << 16) | (data[i + 2] << 8) | data[i + 3]) >>> 0;
                let index = indexByColor.get(key);

                if (index === undefined) {
                    index = nearestPaletteIndex(palette, toPaletteSpace(data, i)) + 1;
                    indexByColor.set(key, index);
                }

                rows[y * (width + 1) + 1 + x] = index;
            }
        }

        const header = new Uint8Array(13);
        const headerView = new DataView(header.buffer);

        headerView.setUint32(0, width);
        headerView.setUint32(4, height);
        header[8] = 8;
        header[9] = 3;

        const colors = new Uint8Array((palette.length + 1) * 3);
        const alphas = new Uint8Array(palette.length + 1);

        palette.forEach((entry, k) => {
            const alpha = Math.round(entry[3]);

            for (let c = 0; c < 3; c++) {
                colors[(k + 1) * 3 + c] = alpha > 0 ? Math.min(255, Math.round(entry[c] * 255 / alpha)) : 0;
            }

            alphas[k + 1] = alpha;
        });

        const compressed = await new Response(new Blob([rows]).stream().pipeThrough(new CompressionStream('deflate'))).arrayBuffer();

        return new Blob([
            new Uint8Array([137, 80, 78, 71, 13, 10, 26, 10]),
            toPngChunk('IHDR', header),
            toPngChunk('PLTE', colors),
            toPngChunk('tRNS', alphas),
            toPngChunk('IDAT', new Uint8Array(compressed)),
            toPngChunk('IEND', new Uint8Array(0))
        ], { type: 'image/png' });
    };
})();
