/*
 * @SEED_LICENSE_HEADER
 * Copyright (c) 2025 SEED Project. All rights reserved.
 * 
 * This software is proprietary and confidential.
 * Unauthorized copying of this file, via any medium is strictly prohibited.
 * Use is subject to license terms and written authorization from SLANTING STUDIOS.
*/

const LANGUAGES_CODES_PER_LANGUAGE_ID = {
    [0]: 'en-US',
    [1]: 'fr-FR',
    [2]: 'de-DE',
    [3]: 'it-IT',
    [4]: 'es-ES',
    [5]: 'pt-BR',
    [6]: 'pl-PL',
    [7]: 'ru-RU',
    [8]: 'ko-KR',
    [9]: 'zh-TW',
    [10]: 'ja-JP',
    [11]: 'es-MX',
    [12]: 'zh-CN'
};

const IS_SERVER = IsDuplicityVersion();
const FALLBACK_LANGUAGE = 'fr-FR';
const SERVER_LANGUAGE = GetConvar('locale', FALLBACK_LANGUAGE);
const LANGUAGE_TO_USE = !IS_SERVER ? LANGUAGES_CODES_PER_LANGUAGE_ID[GetCurrentLanguage()] : SERVER_LANGUAGE;

let languageFile = null;

(() => {
    let file = LoadResourceFile('i18n', `lang/${LANGUAGE_TO_USE}.json`);

    if (!file) {
        file = LoadResourceFile('i18n', `lang/${FALLBACK_LANGUAGE}.json`);
    }

    languageFile = JSON.parse(file);
})();

exports('getLocaleFile', () => {
    return languageFile;
});

exports('getKey', (key) => {
    if (!languageFile || typeof key !== 'string') {
        return null;
    }

    return Object.prototype.hasOwnProperty.call(languageFile, key) ? languageFile[key] : null;
});