const path = require('path');
const fs = require('fs');
const { execSync } = require('child_process');

const RESOURCE_ROOT = path.dirname(__filename);
const SERVER_ROOT = path.dirname(RESOURCE_ROOT);
const PROJECT_ROOT = path.dirname(SERVER_ROOT);

function log(msg) {
    console.log('[yarn_builder] ' + msg);
}

function runYarn(dir, args) {
    const pkg = path.join(dir, 'package.json');
    if (!fs.existsSync(pkg)) {
        log('Aucun package.json dans ' + dir + ', ignore.');
        return false;
    }

    try {
        log('Execution de yarn ' + args.join(' ') + ' dans ' + dir);
        execSync('yarn ' + args.join(' '), {
            cwd: dir,
            stdio: 'inherit',
        });
        return true;
    } catch (err) {
        log('Echec yarn dans ' + dir + ': ' + err.message);
        return false;
    }
}

function main() {
    log('Demarrage du constructeur Yarn');

    const resourcesDir = SERVER_ROOT;
    const entries = fs.readdirSync(resourcesDir, { withFileTypes: true });

    for (const entry of entries) {
        if (!entry.isDirectory()) continue;

        const resDir = path.join(resourcesDir, entry.name);
        runYarn(resDir, ['install', '--frozen-lockfile']);
        runYarn(resDir, ['build']);
    }

    log('Construction Yarn terminee.');
}

main();
