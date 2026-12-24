/*
 * @SEED_LICENSE_HEADER
 * Copyright (c) 2025 SEED Project. All rights reserved.
 * 
 * This software is proprietary and confidential.
 * Unauthorized copying of this file, via any medium is strictly prohibited.
 * Use is subject to license terms and written authorization from SLANTING STUDIOS.
*/

let GovTerritory = null;
let POB = null;

let GovTerritories = null;
let Pobs = null;
let Labels = {};

let Documents = null;

const urlParams = new URLSearchParams(window.location.search);
const isTextureMode = urlParams.get('texture') === '1';

const dateToString = date => `${date.getDate().toString().padStart(2, '0')}/${(date.getMonth() + 1).toString().padStart(2, '0')}/${date.getFullYear()}`

const photoElement = document.getElementById('doc_photo');
let photoUrl = null;

photoElement.addEventListener('load', () => photoElement.classList.add('loaded'));
photoElement.addEventListener('error', () => {
	photoElement.classList.remove('loaded');
	photoUrl = null;
});

const setPhoto = url => {
	const nextUrl = url || null;

	if (nextUrl === photoUrl) {
		return;
	}

	photoUrl = nextUrl;
	photoElement.classList.remove('loaded');

	if (nextUrl) {
		photoElement.src = nextUrl;
	} else {
		photoElement.removeAttribute('src');
	}
};

const DRIVER_CATEGORIES_ICONS = {
	['c:car']: 'fa-solid fa-car',
	['c:bike']: 'fa-solid fa-motorcycle',
	['c:truck']: 'fa-solid fa-truck'
};

(() => {
	if (isTextureMode) {
		document.body.classList.add('texture');

		const naturalHeight = window.innerWidth * 2 / 3;
		document.documentElement.style.setProperty('--texture-squash', window.innerHeight / naturalHeight);
	}

	window.addEventListener('message', event => {
		const data = event.data;

		switch (data.action) {
			case 'init': {
				GovTerritory = data.GovTerritory;
				POB = data.POB;
				Labels = data.labels;

				$('[data-label]').each(function () {
					$(this).text(Labels[$(this).data('label')]);
				});

				if (data.MAP === 'gta5') {
					GovTerritories = {
						[GovTerritory.LOS_SANTOS_COUNTY]: {
							name: 'Los Santos County',
							font: 'Abhaya Libre',
							background: 'img/background-lsc.webp',
							crest: 'img/crest-lsc.webp',
						},
						[GovTerritory.BLAINE_COUNTY]: {
							name: 'Blaine County',
							font: 'Allerta',
							background: 'img/background-bc.webp',
							crest: 'img/crest-bc.webp',
						},
						[GovTerritory.CAYO_PERICO]: {
							name: 'Cayo Perico',
							font: 'ABeeZee',
							background: 'img/background-cp.webp',
							crest: 'img/crest-cp.webp',
						},
					};

					Pobs = {
						[POB.LosSantos]: 'Los Santos',
						[POB.SandyShores]: 'Sandy Shores',
						[POB.PaletoBay]: 'Paleto Bay',
						[POB.CayoPerico]: 'Cayo Perico',
						[POB.Other]: Labels.pobOther,
					}
				} else if (data.MAP === 'london') {
					GovTerritories = {
						[GovTerritory.LONDON]: {
							name: 'Londres',
							font: 'Abhaya Libre',
							background: 'img/background-london.webp',
							crest: 'img/crest-london.webp',
						},
					};

					Pobs = {
						[POB.London]: 'Londres',
						[POB.Other]: Labels.pobOther,
					}
				}

				Documents = data.documents;
				break;
			}
			case 'open': {
				const documentCfg = Documents.find(doc => doc.name === data.name);
				const isBlank = !data.doc;
				const doc = data.doc || {};
				const territory = (GovTerritories && GovTerritories[doc.territory]) || Object.values(GovTerritories || {})[0];
				if (!territory) {
					console.error('Cannot render document: no government territory is configured.');
					break;
				}

				$('h2, h3').css("font-family", `${territory.font}, serif`);

				const docWrapper = $("#doc_wrapper");
				docWrapper.css("background-image", "url(" + territory.background + ")");
				$("#doc_crest").attr('src', territory.crest);

				$("#doc_name").text(documentCfg.label);
				$("#doc_issuer").text(Labels.issuer.replace('%s', territory.name));

				setPhoto(doc.photo);

				$("#doc_lastname").text(doc.lastname ?? '');
				$("#doc_firstname").text(doc.firstname ?? '');
				$("#doc_sex").text(Labels.sexes[doc.sex] ?? '');
				$("#doc_dob").text(doc.dob ?? '');
				$("#doc_height").text(doc.height ?? '');
				$("#doc_pob").text(Pobs[doc.pob] ?? '');

				$("#doc_createdDate").text(isBlank ? '' : dateToString(new Date(doc.createdAt * 1000)));

				if (doc.expireAt) {
					$("#doc_expireDate").parent().show();
					const expireDate = new Date(doc.expireAt * 1000);
					$("#doc_expireDate").text(dateToString(expireDate));
				} else {
					$("#doc_expireDate").parent().hide();
				}

				const element = $("#driver_license_categories");

				if (element.length) {
					element.remove();
				}

				if (data.name === 'driver_license') {
					let categoryStr = ``;

					for (let category in DRIVER_CATEGORIES_ICONS) {
						categoryStr += `
                            <div class="category">
                                <i class="${DRIVER_CATEGORIES_ICONS[category]}"></i>
                                <div class="checkbox">
                                    ${doc[category] ? '<div class="checkmark"></div>' : ''}
                                </div>
                            </div>`
					}

					$("#second_column").append($(`
                        <div class="singleInfoCellContainer" id="driver_license_categories">
                            <p>${Labels.categories}</p>

                            <div class="categories-container">
                                ${categoryStr}
                            </div>
                        </div>
                    `))
				}

				isTextureMode ? docWrapper.show() : docWrapper.fadeIn();
				break;
			}
			case 'close': {
				isTextureMode ? $("#doc_wrapper").hide() : $("#doc_wrapper").fadeOut();
				break;
			}
		};
	});

	if (isTextureMode) {
		fetch(`https://${urlParams.get('resource')}/government:documentDuiReady`, {
			method: 'POST',
			body: JSON.stringify({ page: Number(urlParams.get('page')) })
		});
	}
})();
