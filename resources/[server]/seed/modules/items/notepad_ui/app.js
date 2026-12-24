/*
 * @SEED_LICENSE_HEADER
 * Copyright (c) 2025 SEED Project. All rights reserved.
 * 
 * This software is proprietary and confidential.
 * Unauthorized copying of this file, via any medium is strictly prohibited.
 * Use is subject to license terms and written authorization from SLANTING STUDIOS.
*/

let receivedText = undefined;

window.addEventListener('keydown', e => {
    if (e.key === 'Escape') {
        const text = document.getElementById("notepad_text").value;
        const wasTextUpdated = text !== receivedText;
        window.postMessage({ action: 'hideUi', text: wasTextUpdated ? text : undefined });
        $("#main").fadeOut();
        document.getElementById("notepad_text").value = "";
    }
});

window.onload = e => {
    window.addEventListener('message', event => {
        const data = event.data;

        switch (data.action) {
            case 'open': {
                receivedText = data.text;
                document.getElementById("notepad_text").value = data.text !== undefined ? data.text : "";
                $("#main").fadeIn();
                break;
            }
        }
    });
};