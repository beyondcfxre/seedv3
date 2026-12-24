/*
 * @SEED_LICENSE_HEADER
 * Copyright (c) 2025 SEED Project. All rights reserved.
 * 
 * This software is proprietary and confidential.
 * Unauthorized copying of this file, via any medium is strictly prohibited.
 * Use is subject to license terms and written authorization from SLANTING STUDIOS.
*/

const { createApp } = Vue;

createApp({
    data() {
        return {
            youtubeVideoId: null,
            localVideoUrl: null,
            allowSkip: false,
            volume: 1,
            player: null
        }
    },
    methods: {
        messageListener(event) {
            const data = event.data;

            if (data.action === 'setVideo') {
                this.clearVideo();

                if (data.placementType === 2) {
                    document.getElementById('app').classList.add('top-right')
                }

                this.allowSkip = data.allowSkip === true;
                this.volume = typeof data.volume === 'number'
                    ? Math.max(0, Math.min(1, data.volume))
                    : 1;

                const youtubeVideoId = this.extractVideoLink(data.videoLink);
                if (youtubeVideoId) {
                    this.youtubeVideoId = youtubeVideoId;
                    this.$nextTick(() => this.createPlayer());
                } else {
                    this.localVideoUrl = data.videoLink;
                    this.$nextTick(() => this.playLocalVideo());
                }
            } else if (data.action === 'stopVideo') {
                this.stopVideo(true);
            }
        },
        extractVideoLink(url) {
            const patterns = [
                /^https?:\/\/(?:www\.)?youtube\.com\/watch\?v=([^&]+)/,
                /^https?:\/\/(?:www\.)?youtube\.com\/embed\/([^/?]+)/,
                /^https?:\/\/youtu\.be\/([^/?]+)/,
                /^([a-zA-Z0-9_-]{11})$/
            ];

            for (const pattern of patterns) {
                const match = url.match(pattern);
                if (match) return match[1];
            }
            return null;
        },
        clearVideo() {
            const player = this.player;
            this.player = null;

            if (player) {
                player.destroy();
            }

            this.youtubeVideoId = null;
            this.localVideoUrl = null;
            this.allowSkip = false;
            this.volume = 1;

            document.getElementById('app').classList.remove('top-right')
        },
        stopVideo(forceClosed) {
            this.clearVideo();
            window.postMessage({ action: 'videoDone', forceClosed: forceClosed });
        },
        playLocalVideo() {
            const video = this.$refs.localVideo;
            if (!video) {
                return;
            }

            video.volume = this.volume;
            const playback = video.play();
            if (playback) {
                playback.catch(() => this.stopVideo(true));
            }
        },
        keyDownListener(event) {
            if (this.allowSkip && event.key === "Escape") {
                event.preventDefault();
                this.stopVideo(true);
            }
        },
        createPlayer() {
            if (!this.youtubeVideoId || this.player) {
                return;
            }

            if (!window.YT || !window.YT.Player) {
                setTimeout(() => this.createPlayer(), 100);
                return;
            }

            this.player = new YT.Player('youtube-player', {
                videoId: this.youtubeVideoId,
                playerVars: {
                    controls: 0,
                    disablekb: 1,
                    fs: 0,
                    modestbranding: 1,
                    rel: 0,
                    playsinline: 1,
                    cc_load_policy: 0,
                    iv_load_policy: 3,
                },
                events: {
                    'onReady': (event) => {
                        event.target.setVolume(this.volume * 100);
                        event.target.playVideo();
                    },
                    'onStateChange': (e) => {
                        if (e.data === YT.PlayerState.ENDED) {
                            this.stopVideo();
                        }
                    }
                }
            });
        }
    },
    mounted() {
        window.addEventListener('message', this.messageListener);
        window.addEventListener('keydown', this.keyDownListener);
    },
    beforeUnmount() {
        window.removeEventListener('message', this.messageListener);
        window.removeEventListener('keydown', this.keyDownListener);
        this.clearVideo();
    }
}).mount('#app');
