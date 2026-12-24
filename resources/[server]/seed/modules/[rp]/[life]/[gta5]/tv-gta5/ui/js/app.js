/*
 * @SEED_LICENSE_HEADER
 * Copyright (c) 2025 SEED Project. All rights reserved.
 *
 * This software is proprietary and confidential.
 * Unauthorized copying of this file, via any medium is strictly prohibited.
 * Use is subject to license terms and written authorization from SLANTING STUDIOS.
*/

let player;
let playerData;

const CreateTwitchPlayer = (channel, apiUrl) => {
	const video = document.createElement('video');
	video.autoplay = true;
	video.volume = 0.7;
	video.style.width = '100%';
	video.style.height = '100%';
	video.style.objectFit = 'contain';
	video.style.backgroundColor = 'black';
	document.getElementById('twitch-embed').appendChild(video);

	let hls = null;
	let destroyed = false;
	let retryTimeout = null;

	const playlistUrl = apiUrl ? `${apiUrl}/playlist/${channel.toLowerCase()}.m3u8` : null;

	const start = () => {
		if (destroyed) return;

		hls = new Hls({
			manifestLoadingMaxRetry: 10,
			manifestLoadingRetryDelay: 1000,
			levelLoadingMaxRetry: 6,
			levelLoadingRetryDelay: 1000,
		});
		hls.loadSource(playlistUrl);
		hls.attachMedia(video);
		hls.on(Hls.Events.ERROR, (event, errorData) => {
			if (!errorData.fatal) return;

			hls.destroy();
			hls = null;
			$("#tv-container").show();

			clearTimeout(retryTimeout);
			retryTimeout = setTimeout(start, 5000);
		});

		video.play().catch(() => { });
	};

	video.addEventListener('playing', () => {
		if (!destroyed) $("#tv-container").hide();
	});

	if (playlistUrl && typeof Hls !== 'undefined' && Hls.isSupported()) {
		start();
	} else {
		$("#tv-container").show();
	}

	return {
		destroy() {
			destroyed = true;
			clearTimeout(retryTimeout);
			if (hls) hls.destroy();
			video.remove();
		},
		setMuted(muted) { video.muted = muted; },
		setVolume(volume) { video.volume = volume; }
	};
}

const ReturnVideoDuration = duration => {
	if (!playerData || !playerData.returnDuration || playerData.durationReported) return;
	if (!Number.isFinite(duration) || duration <= 0) return;

	playerData.durationReported = true;

	fetch(`https://seed/tv-gta5:returnVideoDuration`, {
		method: 'POST',
		headers: {
			'Content-Type': 'application/json'
		},
		body: JSON.stringify({
			tvId: playerData.tvId,
			duration,
		})
	});
}

const GetURLID = link => {
	if (link == null) return;

	let url = link.toString();
	let regExp = /^.*(youtu\.be\/|v\/|u\/\w\/|embed\/|watch\?v=|\&v=)([^#\&\?]*).*/;
	let match = url.match(regExp);

	if (match && match[2].length == 11) {
		return { type: "youtube", id: match[2] };
	} else if (url.split("twitch.tv/").length > 1) {
		let channel = url.split("twitch.tv/")[1].split(/[?#/]/)[0];
		if (channel) return { type: "twitch", id: channel };
	}
}

const ChannelDisplay = (channel, channelFound) => {
	if (channel) {
		let temp = 'CH<span style="font-size: 18pt !important;"> </span>';

		if (channel > 9) {
			temp += channel
		} else {
			temp += "0" + channel
		}

		$("#overlay span").show();
		$("#overlay span").html(temp);
	} else {
		$("#overlay span").show();
		$("#overlay span").html("");
	}

	if (channelFound) {
		$("#tv-container").hide();
	} else {
		$("#tv-container").show();
	}
}

const SetVideo = video_data => {
	let url = video_data.url;
	let channel = video_data.channel;
	let data = GetURLID(url);

	playerData = data ? {
		...data,
		tvId: video_data.tvId,
		returnDuration: video_data.returnDuration === true,
		durationReported: false,
	} : null;

	if (player) {
		player.destroy();
		player = null;
	}

	if (data) {
		if (data.type == "youtube") {
			player = new YT.Player('twitch-embed', {
				height: '100%',
				width: '100%',
				videoId: data.id,
				playerVars: {
					'playsinline': 1,
				},
				events: {
					'onReady': function (event) {
						event.target.setVolume(40);
						event.target.playVideo();

						ReturnVideoDuration(event.target.getDuration());

						if (event.target.getDuration() !== 0) {
							event.target.seekTo(video_data.time);
						}
					},
					'onStateChange': function (event) {
						if (event.data == YT.PlayerState.PLAYING) {
							ReturnVideoDuration(event.target.getDuration());
							event.target.unMute();
						}
					}
				}
			});
		} else if (data.type == "twitch") {
			player = CreateTwitchPlayer(data.id, video_data.twitchApiUrl);
		}

		$("#overlay span").hide();
		$("#tv-container").hide();
	}

	if (channel) ChannelDisplay(channel, url);
}

const SetVolume = volume => {
	if (player && playerData && player.setVolume) {
		if (playerData.type == "twitch") {
			player.setMuted(false);
			player.setVolume(volume / 100.0);
		} else if (playerData.type == "youtube") {
			if (volume === 0 && !player.isMuted()) {
				player.mute();
				return;
			}

			player.setVolume(volume);
			player.unMute();
		}
	}
}

const ShowNotification = (channel, data) => {
	$("#tv-container").addClass("notify")
	$("#tv-container div").addClass("notify")
	let display = $('#tv-container').is(':visible')
	$('#tv-container').show()
	$("#tv-container div").html("Channel #" + channel + (data ? (" (" + data.name + ")") : "") + " is now " + (data ? "live!" : "offline."))

	setTimeout(() => {
		$("#tv-container").removeClass("notify");
		$("#tv-container div").removeClass("notify");
		$("#tv-container div").html("NO SIGNAL");
		if (!display) $('#tv-container').hide();
	}, 3500)
}

window.onload = e => {
	ChannelDisplay();

	window.addEventListener("message", event => {
		const data = event.data;
		if (data.setVideo) {
			SetVideo(data.data);
		} else if (data.setVolume) {
			SetVolume(data.data)
		} else if (data.showNotification) {
			ShowNotification(data.channel, data.data)
		}
	});

	const duiId = parseInt(new URLSearchParams(window.location.search).get('duiId'));
	fetch('https://seed/tv-gta5:duiReady', { method: 'POST', body: JSON.stringify({ duiId }) });
}
