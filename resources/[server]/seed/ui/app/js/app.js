/*
 * @SEED_LICENSE_HEADER
 * Copyright (c) 2025 SEED Project. All rights reserved.
 * 
 * This software is proprietary and confidential.
 * Unauthorized copying of this file, via any medium is strictly prohibited.
 * Use is subject to license terms and written authorization from SLANTING STUDIOS.
*/

(() => {
    const RESOURCE_NAME = GetParentResourceName();

    const frames = {};
    let focusedFrameName = null;

    const NON_TEXT_INPUTS = ['button', 'checkbox', 'color', 'file', 'hidden', 'image', 'radio', 'range', 'reset', 'submit'];

    const isTextField = el => !!el && (el.isContentEditable || el.tagName === 'TEXTAREA'
        || (el.tagName === 'INPUT' && !NON_TEXT_INPUTS.includes(el.type)));

    const sendFrameMessage = (name, data) => {
        let dataStr;

        if (typeof data === 'string') {
            if (data === "") {
                return;
            }

            dataStr = data;
            data = JSON.parse(data);

            if (!data || !data.action) {
                return;
            }
        } else {
            if (!data || !data.action) {
                return;
            }

            dataStr = JSON.stringify(data);
        }

        return fetch(`https://${RESOURCE_NAME}/frame:${name}:message`, {
            headers: { "Content-Type": "application/json" },
            method: "POST",
            body: dataStr
        });
    };

    const showFrame = name => {
        if (frames[name]) frames[name].style.display = 'block';
    };
    const hideFrame = name => {
        const frame = frames[name];
        if (!frame) return;
        frame.resetTyping?.();
        frame.style.display = 'none';
    };
    const topFrame = name => {
        if (frames[name]) frames[name].style.zIndex = '999999';
    };

    const focusFrame = name => {
        if (focusedFrameName) {
            if (focusedFrameName === name)
                return;

            const focusedFrame = frames[focusedFrameName];

            if (focusedFrame) {
                focusedFrame.contentWindow.blur();
                focusedFrame.contentWindow.removeEventListener("blur", focusedFrame.escapeFn);
                focusedFrame.style.pointerEvents = 'none';
            }
        }

        const frame = frames[name];
        focusedFrameName = name;

        frame.style.pointerEvents = 'all';

        frame.contentWindow.addEventListener("blur", frame.escapeFn);

        setTimeout(() => { frame.contentWindow.focus() }, 32);
    }

    const blurFrame = name => {
        const frame = frames[name];
        focusedFrameName = null;
        if (!frame) return;

        frame.resetTyping?.();
        frame.contentWindow.blur();
        frame.contentWindow.removeEventListener("blur", frame.escapeFn);
        frame.style.pointerEvents = 'none';
    }

    const createFrame = (name, url, visible = true, initLocale, initServerTheme, initMasterApiUrl, initLanguage, initCdnUrl) => {
        const frame = document.createElement('iframe');

        frame.name = name;
        frame.style.pointerEvents = 'none';
        frame.src = url;
        frame.tabIndex = -1;

        frames[name] = frame;

        document.querySelector('#frames').appendChild(frame);

        if (!visible)
            hideFrame(name);

        frame.contentWindow.addEventListener('message', e => {
            if (e.source && e.source !== frame.contentWindow && e.source !== window)
                return;

            if (e.data?.__internal !== true)
                sendFrameMessage(name, e.data)
        });

        let typing = false;

        const removedFieldObserver = new MutationObserver(() => setTyping(isTextField(frame.contentDocument?.activeElement)));

        const setTyping = state => {
            if (state === typing)
                return;

            typing = state;
            removedFieldObserver.disconnect();

            if (state)
                removedFieldObserver.observe(frame.contentDocument, { childList: true, subtree: true });

            fetch(`https://${RESOURCE_NAME}/frame:${name}:typing`, {
                headers: { "Content-Type": "application/json" },
                method: "POST",
                body: JSON.stringify({ typing: state })
            });
        };

        frame.resetTyping = () => setTyping(false);

        frame.contentWindow.addEventListener('focusin', e => setTyping(isTextField(e.target)));
        frame.contentWindow.addEventListener('focusout', e => setTyping(isTextField(e.relatedTarget)));

        frame.contentWindow.addEventListener('DOMContentLoaded', () => {
            fetch(`https://${RESOURCE_NAME}/frame:${name}:load`, { method: "POST" });
        }, true);

        frame.escapeFn = () => {
            setTimeout(() => {
                if (document.activeElement === document.body && frames[name] && frame.contentWindow) {
                    frame.contentWindow.focus();
                }
            }, 32);
        }

        frame.contentWindow.GetParentResourceName = () => RESOURCE_NAME;
        frame.contentWindow.GetFrameName = () => name;
        frame.contentWindow.GetNuiMessageUrl = () => `https://${RESOURCE_NAME}/frame:${name}:message`;

        frame.contentWindow.SendNuiMessage = (action, data) => {
            return sendFrameMessage(name, { action, ...data })
                .then(response => response.json())
                .catch((err) => console.error(action, err));
        }

        if (initLocale) {
            frame.contentWindow.locale = initLocale;
        }

        frame.contentWindow.language = initLanguage;

        if (initServerTheme) {
            frame.contentWindow.serverTheme = initServerTheme;
        }

        frame.contentWindow.masterApiUrl = initMasterApiUrl;

        frame.contentWindow.cdnUrl = initCdnUrl;

        frame.onload = function() {
            if (initServerTheme) {
                for (let id in initServerTheme) {
                    frame.contentDocument.documentElement.style.setProperty(`--${id}`, initServerTheme[id], 'important');
                }
            }
        }

        function strFormat(format, ...args) {
            if (!format) return null;

            let i = 0;
            return format.replace(/%[sd f]/g, match => {
                let arg = args[i++];
                switch (match) {
                    case '%d': return parseInt(arg);
                    case '%f': return parseFloat(arg);
                    case '%s': return String(arg);
                    default: return match;
                }
            });
        }

        frame.contentWindow.getLocale = (key, args) => {
            const locale = frame.contentWindow.locale;
            if (!locale) {
                return 'INFO: Locale not loaded';
            }

            return strFormat(locale[key], args) ?? `Locale "${key}" does not exist.`;
        }

        frame.contentWindow.getLocaleU = (key, args) => {
            const locale = frame.contentWindow.locale;
            if (!locale) {
                return 'INFO: Locale not loaded';
            }

            const localeStr = locale[key];
            if (localeStr) {
                return strFormat(localeStr.charAt(0).toUpperCase() + localeStr.slice(1), args);
            }

            return `Locale "${key}" does not exist.`;
        }

        frame.contentWindow.whenLocaleUpdate = (cb) => {
            if (frame.contentWindow.locale) {
                cb();
            }
        }

        return frame;
    }

    const destroyFrame = name => {
        const frame = frames[name];
        if (!frame) {
            return;
        }

        if (focusedFrameName === name) {
            focusedFrameName = null;
        }

        frame.resetTyping?.();
        frame.remove();
        delete frames[name];
    }

    const onMessage = msg => {
        if (msg.target) {
            if (frames[msg.target]) {
                msg.data.__internal = true;
                frames[msg.target].contentWindow.postMessage(msg.data, '*');
            } else {
                console.error(`[nui] cannot find frame : ${msg.target}`);
            }
        } else {
            switch (msg.action) {
                case 'create_frame': {
                    createFrame(msg.name, msg.url, msg.visible, msg.locale, msg.serverTheme, msg.masterApiUrl, msg.language, msg.cdnUrl);
                    break;
                }

                case 'focus_frame': {
                    focusFrame(msg.name);
                    break;
                }

                case 'blur_frame': {
                    blurFrame(msg.name);
                    break;
                }

                case 'show_frame': {
                    showFrame(msg.name);
                    break;
                }

                case 'hide_frame': {
                    hideFrame(msg.name);
                    break;
                }

                case 'top_frame': {
                    topFrame(msg.name);
                    break;
                }

                case 'destroy_frame': {
                    destroyFrame(msg.name);
                    break;
                }

                case 'play_sound': {
                    const audio = new Audio(msg.sound);

                    if (msg.volume)
                        audio.volume = msg.volume;

                    audio.play();
                    break;
                }

                case 'open_url': {
                    window.invokeNative('openUrl', msg.url);
                    break;
                }

                case 'set_local_storage': {
                    window.localStorage.setItem(msg.key, msg.value);
                    break;
                }

                case 'get_local_storage': {
                    fetch(`https://${RESOURCE_NAME}/nui:get_local_storage:response`, {
                        headers: { "Content-Type": "application/json" },
                        method: "POST",
                        body: JSON.stringify({
                            requestId: msg.requestId,
                            value: window.localStorage.getItem(msg.key)
                        })
                    });

                    break;
                }

                case 'copy_to_clipboard': {
                    const requestId = msg.requestId ?? msg.loanId;
                    const respondCopied = (copied) => {
                        if (requestId === undefined || requestId === null) {
                            return;
                        }

                        fetch(`https://${RESOURCE_NAME}/nui:copy_to_clipboard:response`, {
                            headers: { "Content-Type": "application/json" },
                            method: "POST",
                            body: JSON.stringify({ requestId, copied })
                        });
                    };

                    if (!msg.text || typeof msg.text != 'string') {
                        respondCopied();
                        return;
                    }

                    const copy = () => {
                        const textArea = document.createElement('textarea');
                        textArea.textContent = msg.text;
                        document.body.appendChild(textArea);

                        textArea.focus();
                        textArea.select();

                        const copied = document.execCommand('copy');
                        document.body.removeChild(textArea);

                        if (focusedFrameName && frames[focusedFrameName]?.contentWindow) {
                            frames[focusedFrameName].contentWindow.focus();
                        }

                        respondCopied(copied);
                    };

                    const focusDeadline = performance.now() + 250;

                    const copyOnceFocused = () => {
                        if (document.hasFocus() || performance.now() >= focusDeadline) {
                            copy();
                            return;
                        }

                        setTimeout(copyOnceFocused, 16);
                    };

                    copyOnceFocused();

                    break;
                }

                case 'img_to_base64': {
                    const respondImgToBase64 = (payload) => {
                        fetch(`https://${RESOURCE_NAME}/nui:img_to_base64:response`, {
                            headers: { "Content-Type": "application/json" },
                            method: "POST",
                            body: JSON.stringify({ requestId: msg.requestId, ...payload })
                        });
                    };

                    const blobToDataUrl = (blob) =>
                        new Promise((resolve, reject) => {
                            const reader = new FileReader();
                            reader.onloadend = () => {
                                if (reader.error) {
                                    reject(reader.error);
                                } else {
                                    resolve(reader.result);
                                }
                            };
                            reader.readAsDataURL(blob);
                        });

                    (async () => {
                        const { img, width, height, quality, mime, autoCenter } = msg;
                        try {
                            const res = await fetch(img);
                            if (!res.ok) {
                                throw new Error(`HTTP ${res.status}`);
                            }

                            const blob = await res.blob();

                            if ((width == null || height == null) && mime == 'image/png') {
                                respondImgToBase64({ base64: await blobToDataUrl(blob) });
                                return;
                            }

                            const objectUrl = URL.createObjectURL(blob);
                            try {
                                const loadedImg = await new Promise((resolve, reject) => {
                                    const image = new Image();
                                    image.onload = () => resolve(image);
                                    image.onerror = () => reject(new Error('Failed to load image'));
                                    image.src = objectUrl;
                                });

                                const canvas = document.createElement('canvas');
                                canvas.width = width || loadedImg.width;
                                canvas.height = height || loadedImg.height;
                                const ctx = canvas.getContext('2d');
                                if (!ctx) {
                                    throw new Error('Failed to get canvas context');
                                }

                                let srcX = 0, srcY = 0, srcW = loadedImg.width, srcH = loadedImg.height;
                                let dstX = 0, dstY = 0, dstW = canvas.width, dstH = canvas.height;
                                if (width && height) {
                                    const imgRatio = loadedImg.width / loadedImg.height;
                                    const targetRatio = width / height;

                                    if (autoCenter) {
                                        if (imgRatio > targetRatio) {
                                            dstH = width / imgRatio;
                                            dstY = (height - dstH) / 2;
                                        } else {
                                            dstW = height * imgRatio;
                                            dstX = (width - dstW) / 2;
                                        }
                                    } else if (imgRatio > targetRatio) {
                                        srcW = loadedImg.height * targetRatio;
                                        srcX = (loadedImg.width - srcW) / 2;
                                    } else {
                                        srcH = loadedImg.width / targetRatio;
                                        srcY = (loadedImg.height - srcH) / 2;
                                    }
                                }


                                ctx.drawImage(loadedImg, srcX, srcY, srcW, srcH, dstX, dstY, dstW, dstH);

                                if (mime) {
                                    respondImgToBase64({ base64: canvas.toDataURL(mime, quality || 0.95) });
                                    return;
                                }

                                const pixels = ctx.getImageData(0, 0, canvas.width, canvas.height).data;
                                const png = await encodePalettePng(pixels, canvas.width, canvas.height);

                                respondImgToBase64({ base64: await blobToDataUrl(png) });
                            } finally {
                                URL.revokeObjectURL(objectUrl);
                            }
                        } catch (err) {
                            respondImgToBase64({
                                base64: null,
                                error: err instanceof Error ? err.message : 'Unknown error'
                            });
                        }
                    })();

                    break;
                }

                default:
                    break;
            }
        }
    };

    window.addEventListener('message', e => {
        if (e.source && e.source !== window && e.source !== window.parent && e.source !== window.top)
            return;

        onMessage(e.data)
    });

    fetch(`https://${RESOURCE_NAME}/nui:ready`, {
        headers: { "Content-Type": "application/json" },
        method: "POST",
        body: '{}'
    });
})();
