/*
 * @SEED_LICENSE_HEADER
 * Copyright (c) 2025 SEED Project. All rights reserved.
 * 
 * This software is proprietary and confidential.
 * Unauthorized copying of this file, via any medium is strictly prohibited.
 * Use is subject to license terms and written authorization from SLANTING STUDIOS.
*/

document.addEventListener('DOMContentLoaded', function () {
    let iframeElement = document.querySelector('#iframe');
    let wrapper = document.querySelector('.wrapper');
    let closeButton = document.getElementById("close");

    window.addEventListener('message', function (event) {
        const eventType = event.data.action

        if (eventType === "toggleUI") {
            wrapper.classList.remove("hidden");

            if (event.data.src) {
                setIframeSrc(event.data.src);
            }
        } else if (eventType === "forceClose") {
            wrapper.classList.add("hidden");
        }
    })

    closeButton.addEventListener("click", function() {
        wrapper.classList.add("hidden");
        window.postMessage({ action: "close" });
    });

    function setIframeSrc(src) {
        iframeElement.setAttribute('sandbox', 'allow-scripts allow-same-origin allow-forms');
        iframeElement.src = src;
    }
});