function getYoutubeUrlId(url) {
    if (typeof url !== "string" || url.length === 0) {
        return "";
    }

    try {
        const parsed = new URL(url);
        const host = parsed.hostname.toLowerCase();

        if (host === "youtu.be" || host.endsWith(".youtu.be")) {
            const seg = parsed.pathname.split("/").filter(Boolean)[0] || "";
            return seg.substring(0, 11);
        }

        if (
            host === "youtube.com" ||
            host.endsWith(".youtube.com") ||
            host === "youtube-nocookie.com" ||
            host.endsWith(".youtube-nocookie.com")
        ) {
            const v = parsed.searchParams.get("v");
            if (v) {
                return v.substring(0, 11);
            }

            const parts = parsed.pathname.split("/").filter(Boolean);
            if (parts.length >= 2 && (parts[0] === "shorts" || parts[0] === "embed" || parts[0] === "live" || parts[0] === "v")) {
                return parts[1].substring(0, 11);
            }
        }
    } catch (_) {
        const m = url.match(/(?:youtube\.com\/(?:watch\?(?:.*&)?v=|shorts\/|embed\/|live\/)|youtu\.be\/)([A-Za-z0-9_-]{11})/);
        if (m) {
            return m[1];
        }
    }

    return "";
}

function isReady(soundOrId, howler) {
    const sound = typeof soundOrId === "object" && soundOrId !== null ? soundOrId : soundsById.get(soundOrId);
    if (!sound || sound.destroyed) {
        return;
    }

    const soundId = sound.getId();
    if (soundsById.get(soundId) !== sound) {
        return;
    }

    const nuiGen = sound.getNuiGen();

    if (howler) {
        if (!sound.loaded()) {
            sound.setLoaded(true);

            let time = 0;
            if (sound.getAudioPlayer() != null) {
                time = sound.getAudioPlayer()._duration;
            }

            sound.setVolume((sound.isDynamic() && !sound.isSpatial()) ? 0 : sound.getVolume());

            window.postMessage({
                action: "maxDuration",
                id: soundId,
                nuiGen: nuiGen,
                time: time
            });

            addToCache();
            updateVolumeSounds();
        }

        return;
    }

    let time = 0;
    if (sound.getYoutubePlayer() != null) {
        time = sound.getYoutubePlayer().getDuration();
    }

    if (sound.isDynamic() && !sound.isSpatial()) sound.setVolume(0);
    sound.setLoaded(true);

    window.postMessage({
        action: "maxDuration",
        id: soundId,
        nuiGen: nuiGen,
        time: time
    });

    sound.isYoutubeReady(true);

    addToCache();
    updateVolumeSounds();

    if (!sound.isDynamic() || sound.isSpatial()) sound.setVolume(sound.getVolume());
}

function ended(soundOrId) {
    const sound = typeof soundOrId === "object" && soundOrId !== null ? soundOrId : soundsById.get(soundOrId);
    if (!sound || sound.destroyed) {
        return;
    }

    const soundId = sound.getId();
    if (soundsById.get(soundId) !== sound) {
        return;
    }

    const isHowlerLoop = !sound.isYoutube && sound.isLoop();
    if (!sound.isPlaying() || isHowlerLoop) {
        let time = 0;

        if (sound.getAudioPlayer() != null) {
            time = sound.getAudioPlayer()._duration;
        } else if (sound.getYoutubePlayer() != null) {
            time = sound.getYoutubePlayer().getDuration();
        }

        window.postMessage({ action: "finished", id: soundId, nuiGen: sound.getNuiGen(), time: time });

        if (sound.isLoop() && sound.isYoutube) {
            sound.play();
        }
    }
}