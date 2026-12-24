/*
 * @SEED_LICENSE_HEADER
 * Copyright (c) 2025 SEED Project. All rights reserved.
 * 
 * This software is proprietary and confidential.
 * Unauthorized copying of this file, via any medium is strictly prohibited.
 * Use is subject to license terms and written authorization from SLANTING STUDIOS.
*/

window.onload = e => {
    const playVideo = (fileName, playbackRate) => {
        const videoContainer = document.getElementById('video-container');
        videoContainer.style.backgroundColor = 'black';

        setTimeout(() => {
            const video = document.createElement('video');
            videoContainer.appendChild(video);

            video.src = `https://cdn.slanting.io/global/seed/events/wagner/${fileName}.mp4`
            video.autoplay = true;

            if (playbackRate) {
                video.playbackRate = playbackRate;
            }

            video.addEventListener("ended", (event) => {
                window.postMessage({ action: 'endedVideo', fileName: fileName });

                video.pause();
                video.src = '';
                video.remove();

                videoContainer.style.backgroundColor = '';
            });
        }, 2000);
    }

    let countdownTimer = null;

    window.addEventListener('message', event => {
        const data = event.data;

        switch (data.action) {
            case 'playVideo': {
                playVideo(data.fileName, data.playbackRate);
                break;
            }
            case 'startCountdown': {
                if (countdownTimer) {
                    countdownTimer.stop();
                }

                countdownTimer = new easytimer.Timer();
                countdownTimer.start({ countdown: true, startValues: { seconds: data.seconds } });

                const countdownValue = document.getElementById('values-container').firstElementChild;
                countdownValue.innerHTML = countdownTimer.getTimeValues().toString();

                countdownTimer.addEventListener('secondsUpdated', function (e) {
                    countdownValue.innerHTML = countdownTimer.getTimeValues().toString();
                });

                countdownTimer.addEventListener('targetAchieved', function (e) {
                    countdownTimer.stop();
                    const countdown = document.getElementById('countdown');
                    countdown.style.opacity = '0';
                    window.postMessage({ action: 'stoppedCountdown' });
                });

                const countdown = document.getElementById('countdown');
                countdown.style.opacity = '1';

                setTimeout(() => {
                    countdown.style.scale = '1';
                    countdown.style.top = '50px';
                    countdown.style.right = '10px';
                    countdown.style.transform = 'translate(0%, 0%)';
                }, 2000);

                break;
            }
            case 'stopCountdown': {
                if (!countdownTimer) {
                    return;
                }

                countdownTimer.stop();
                const countdown = document.getElementById('countdown');
                countdown.style.opacity = '0';
                break;
            }
            case 'toggleZombieCounter': {
                const killNumberTag = document.getElementById('kill-number');
                killNumberTag.textContent = "0";

                const toggle = data.show ? "block" : "none"
                const counter = document.getElementById('zombie-counter');
                counter.style.display = toggle;

                break;
            }
            case 'togglePurgeCounter': {
                const counter = document.getElementById('purge-counter');
                counter.style.display = data.show ? "block" : "none";
                break;
            }
            case 'setPurgeCounter': {
                const killNumberTag = document.getElementById('purge-kill-number');
                killNumberTag.textContent = data.kills.toString();
                break;
            }
            case 'incrementZombieCounter': {
                const killNumberTag = document.getElementById('kill-number');
                let killAmount = parseInt(killNumberTag.textContent);
                killAmount++;
                killNumberTag.textContent = killAmount.toString();
                break;
            }
        }
    });
};