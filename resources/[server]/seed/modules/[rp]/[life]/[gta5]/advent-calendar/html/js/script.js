/*
 * @SEED_LICENSE_HEADER
 * Copyright (c) 2025 SEED Project. All rights reserved.
 *
 * This software is proprietary and confidential.
 * Unauthorized copying of this file, via any medium is strictly prohibited.
 * Use is subject to license terms and written authorization from SLANTING STUDIOS.
*/

const CELL = 220;
const GAP = 14;
const ROWS = 4;
const ARTWORK_HEIGHT = ROWS * CELL + (ROWS - 1) * GAP;

const LAYOUTS = {
	classic: {
		columns: 9,
		doors: {
			1: [0, 0, 1, 1], 2: [1, 0, 2, 1], 3: [3, 0, 1, 1], 4: [4, 0, 1, 2], 5: [5, 0, 1, 1], 6: [6, 0, 2, 1], 7: [8, 0, 1, 1],
			8: [0, 1, 1, 2], 9: [1, 1, 1, 1], 10: [2, 1, 2, 1], 11: [5, 1, 2, 1], 12: [7, 1, 1, 1], 13: [8, 1, 1, 1],
			14: [1, 2, 2, 1], 15: [3, 2, 1, 1], 16: [4, 2, 1, 2], 17: [5, 2, 1, 1], 18: [6, 2, 2, 1], 19: [8, 2, 1, 2],
			20: [0, 3, 1, 1], 21: [1, 3, 1, 1], 22: [2, 3, 2, 1], 23: [5, 3, 2, 1], 24: [7, 3, 1, 1],
		},
	},
	prestige: {
		columns: 10,
		doors: {
			24: [1, 0, 2, 2], 12: [6, 0, 2, 2], 14: [3, 2, 2, 2], 22: [8, 2, 2, 2],
			9: [0, 0, 1, 2], 3: [3, 0, 2, 1], 21: [8, 1, 2, 1], 15: [6, 3, 2, 1],
			1: [5, 0, 1, 1], 16: [8, 0, 1, 1], 7: [9, 0, 1, 1],
			20: [3, 1, 1, 1], 11: [4, 1, 1, 1], 5: [5, 1, 1, 1],
			13: [0, 2, 1, 1], 2: [1, 2, 1, 1], 18: [2, 2, 1, 1], 8: [5, 2, 1, 1], 17: [6, 2, 1, 1], 10: [7, 2, 1, 1],
			4: [0, 3, 1, 1], 19: [1, 3, 1, 1], 23: [2, 3, 1, 1], 6: [5, 3, 1, 1],
		},
	},
};

const TITLES = {
	classic: "Calendrier de l'Avent",
	prestige: 'Calendrier Prestige',
};

const ERRORS = {
	locked: "Cette case n'est <b>pas encore ouverte</b>.",
	noBankAccount: 'Il vous faut un <b>compte en banque</b> pour recevoir ce cadeau.',
	alreadyClaimed: 'Cette case est <b>déjà ouverte</b>.',
	unavailable: "Ce cadeau n'est <b>pas disponible</b> pour le moment.",
	noPhone: 'Équipez un <b>téléphone</b> pour recevoir la certification.',
	noInstapic: 'Connectez-vous à <b>Instapic</b> sur votre téléphone.',
	alreadyVerified: 'Votre compte Instapic est <b>déjà certifié</b>.',
};

const DUPLICATE_NOTICE = 'Votre calendrier est lié à votre <b>personnage</b> : vous pouvez <b>donner</b> les autres.';

const ICONS = {
	bank: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 22h18"/><path d="M6 18v-7"/><path d="M10 18v-7"/><path d="M14 18v-7"/><path d="M18 18v-7"/><path d="M12 2 20 7H4z"/></svg>',
	vehicle: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M19 17h2c.6 0 1-.4 1-1v-3c0-.9-.7-1.7-1.5-1.9C18.7 10.6 16 10 16 10s-1.3-1.4-2.2-2.3c-.5-.4-1.1-.7-1.8-.7H5c-.6 0-1.1.4-1.4.9l-1.4 2.9A3.7 3.7 0 0 0 2 12v4c0 .6.4 1 1 1h2"/><circle cx="7" cy="17" r="2"/><path d="M9 17h6"/><circle cx="17" cy="17" r="2"/></svg>',
	instapic: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3.85 8.62a4 4 0 0 1 4.78-4.77 4 4 0 0 1 6.74 0 4 4 0 0 1 4.78 4.78 4 4 0 0 1 0 6.74 4 4 0 0 1-4.77 4.78 4 4 0 0 1-6.75 0 4 4 0 0 1-4.78-4.77 4 4 0 0 1 0-6.76Z"/><path d="m9 12 2 2 4-4"/></svg>',
	item: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="8" width="18" height="4" rx="1"/><path d="M12 8v13"/><path d="M19 12v7a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2v-7"/><path d="M7.5 8a2.5 2.5 0 0 1 0-5A4.8 8 0 0 1 12 8a4.8 8 0 0 1 4.5-5 2.5 2.5 0 0 1 0 5"/></svg>',
	shop_tokens: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="8" cy="8" r="6"/><path d="M18.09 10.37A6 6 0 1 1 10.34 18"/><path d="M7 6h1v4"/><path d="m16.71 13.88.7.71-2.82 2.82"/></svg>',
};

const SPARKS = [
	{ top: '-0.9rem', left: '15%' },
	{ top: '30%', right: '-0.9rem' },
	{ bottom: '-0.9rem', left: '55%' },
	{ top: '65%', left: '-0.9rem' },
];

const board = document.getElementById('board');
const grid = document.getElementById('grid');
const errorText = document.getElementById('error');
const countdown = document.getElementById('countdown');
const countdownTime = document.getElementById('countdownTime');

document.getElementById('countdownLabel').textContent = 'Prochaine case dans';

let calendar = null;
let layout = LAYOUTS.classic;
let artworkWidth = 0;
let claimingDay = null;
let ticker = null;

let doorElements = {};

let glowElements = {};

const openSound = new Audio('sounds/open.mp3');
let volume = 1;

function playOpenSound() {
	openSound.volume = Math.min(1, 0.45 * volume);
	openSound.currentTime = 0;
	openSound.play().catch(() => {});
}

function post(message) {
	window.postMessage(message);
}

function doorRect(day) {
	const [column, row, columns, rows] = layout.doors[day];

	return {
		x: column * (CELL + GAP),
		y: row * (CELL + GAP),
		width: columns * CELL + (columns - 1) * GAP,
		height: rows * CELL + (rows - 1) * GAP,
	};
}

function placeOnGrid(element, day) {
	const { x, y, width, height } = doorRect(day);

	element.style.left = `${(x / artworkWidth) * 100}%`;
	element.style.top = `${(y / ARTWORK_HEIGHT) * 100}%`;
	element.style.width = `${(width / artworkWidth) * 100}%`;
	element.style.height = `${(height / ARTWORK_HEIGHT) * 100}%`;
}

function paintArtwork(element, day) {
	const { x, y, width, height } = doorRect(day);

	element.style.backgroundImage = `url(img/${calendar.calendar}.webp)`;
	element.style.backgroundSize = `${(artworkWidth / width) * 100}% ${(ARTWORK_HEIGHT / height) * 100}%`;
	element.style.backgroundPosition = `${(x / (artworkWidth - width)) * 100}% ${(y / (ARTWORK_HEIGHT - height)) * 100}%`;
}

const ITEM_ICONS_URL = 'https://cdn.slanting.io/global/unityrp/inventory-items/gta5/';

function itemIcon(icon, fallback) {
	const image = document.createElement('img');

	if (icon.startsWith('http')) {
		image.src = icon;

		image.addEventListener('error', () => image.replaceWith(fallback), { once: true });

		return image;
	}

	image.src = `${ITEM_ICONS_URL}v3/${icon}.webp`;

	image.addEventListener(
		'error',
		() => {
			image.src = `${ITEM_ICONS_URL}${icon}.png`;

			image.addEventListener('error', () => image.replaceWith(fallback), { once: true });
		},
		{ once: true },
	);

	return image;
}

function giftElement(gift) {
	const element = document.createElement('div');
	element.className = `gift ${gift.type}`;

	if (gift.icon) {
		const fallback = document.createElement('template');
		fallback.innerHTML = ICONS[gift.type] || ICONS.item;

		element.appendChild(itemIcon(gift.icon, fallback.content.firstChild));
	} else {
		element.insertAdjacentHTML('beforeend', ICONS[gift.type] || ICONS.item);
	}

	if (gift.amount) {
		const amount = document.createElement('span');
		amount.className = 'reward-amount';
		amount.textContent = gift.amount;
		element.appendChild(amount);
	}

	if (gift.label) {
		const label = document.createElement('span');
		label.className = 'reward-label';
		label.textContent = gift.label;
		element.appendChild(label);
	}

	return element;
}

function fillReward(container, gifts) {
	container.innerHTML = '';

	if (!gifts) return;

	container.classList.toggle('multi', gifts.length > 1);
	gifts.forEach((gift) => container.appendChild(giftElement(gift)));
}

function addGlow(day) {
	const glow = document.createElement('div');
	glow.className = 'glow';
	placeOnGrid(glow, day);

	SPARKS.forEach((position, index) => {
		const spark = document.createElement('i');
		spark.className = 'spark';
		Object.assign(spark.style, position);
		spark.style.animationDelay = `${index * 0.35}s`;
		glow.appendChild(spark);
	});

	grid.appendChild(glow);
	glowElements[day] = glow;
}

function buildDoor(door) {
	const button = document.createElement('button');
	button.type = 'button';
	button.className = 'door';
	button.disabled = door.state !== 'available' || calendar.sealed;
	button.classList.toggle('claimed', door.state === 'claimed');
	placeOnGrid(button, door.day);

	const inside = document.createElement('div');
	inside.className = 'door-inside';

	const art = document.createElement('div');
	art.className = 'door-art';
	paintArtwork(art, door.day);
	inside.appendChild(art);

	const reward = document.createElement('div');
	reward.className = 'door-reward';
	fillReward(reward, door.reward);
	inside.appendChild(reward);

	const leaf = document.createElement('div');
	leaf.className = 'door-leaf';
	paintArtwork(leaf, door.day);

	button.append(inside, leaf);
	button.addEventListener('click', () => claim(door.day));

	grid.appendChild(button);
	doorElements[door.day] = button;
}

function renderCountdown() {
	if (calendar.nextDoorAt === false) {
		countdown.classList.add('hidden');
		return;
	}

	const serverNow = calendar.now + Date.now() - calendar.receivedAt;
	const left = Math.max(0, Math.floor((calendar.nextDoorAt - serverNow) / 1000));

	countdownTime.textContent = [Math.floor(left / 3600), Math.floor((left % 3600) / 60), left % 60]
		.map((value) => String(value).padStart(2, '0'))
		.join(':');

	countdown.classList.remove('hidden');
}

const SEAL_TEXT = 'Une fois ouvert, ce calendrier sera <b>lié à votre personnage</b> : vous ne pourrez plus le <b>donner</b>.';

function buildSeal() {
	const seal = document.createElement('div');
	seal.className = 'seal';

	const text = document.createElement('p');
	text.className = 'seal-text';
	text.innerHTML = SEAL_TEXT;

	const button = document.createElement('button');
	button.type = 'button';
	button.className = 'seal-open';
	button.textContent = 'Ouvrir le calendrier';

	button.addEventListener('click', () => {
		button.disabled = true;

		post({ action: 'unseal', calendar: calendar.calendar });
	});

	seal.append(text, button);
	grid.appendChild(seal);
}

function open(data) {
	calendar = data;
	calendar.receivedAt = Date.now();
	layout = LAYOUTS[data.calendar];
	artworkWidth = layout.columns * CELL + (layout.columns - 1) * GAP;
	grid.style.aspectRatio = `${artworkWidth} / ${ARTWORK_HEIGHT}`;
	claimingDay = null;
	doorElements = {};
	glowElements = {};

	grid.innerHTML = '';
	grid.classList.toggle('sealed', data.sealed);
	errorText.classList.toggle('notice', data.hasDuplicates);
	errorText.innerHTML = data.hasDuplicates ? DUPLICATE_NOTICE : '';

	document.body.classList.toggle('prestige', data.calendar === 'prestige');
	document.getElementById('title').textContent = TITLES[data.calendar];

	data.doors.forEach(buildDoor);

	if (data.sealed) {
		buildSeal();
	} else {
		data.doors.filter((door) => door.state === 'available').forEach((door) => addGlow(door.day));
	}

	renderCountdown();
	clearInterval(ticker);
	ticker = setInterval(renderCountdown, 1000);

	board.classList.remove('hidden');
}

function hide() {
	clearInterval(ticker);
	board.classList.add('hidden');
}

function claim(day) {
	if (claimingDay !== null) return;

	claimingDay = day;
	errorText.innerHTML = '';

	post({ action: 'claim', calendar: calendar.calendar, day: day });
}

function onClaimed(data) {
	claimingDay = null;

	if (!data.claimed) {
		errorText.classList.remove('notice');
		errorText.innerHTML = ERRORS[data.error] || '';
		return;
	}

	const button = doorElements[data.day];
	const reward = button.querySelector('.door-reward');

	fillReward(reward, data.reward);
	reward.classList.add('pop');

	playOpenSound();

	button.disabled = true;
	button.classList.add('claimed', 'opening');

	glowElements[data.day].remove();
	delete glowElements[data.day];
}

function close() {
	if (board.classList.contains('hidden')) return;

	hide();
	post({ action: 'close' });
}

document.getElementById('close').addEventListener('click', close);

window.addEventListener('keydown', (event) => {
	if (event.key === 'Escape') close();
});

window.addEventListener('message', (event) => {
	const data = event.data;
	if (!data) return;

	switch (data.action) {
		case 'open':
			volume = data.volume ?? 1;
			open(data.calendar);
			break;

		case 'claimed':
			onClaimed(data);
			break;

		case 'hide':
			hide();
			break;
	}
});
