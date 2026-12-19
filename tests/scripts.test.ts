import test from 'node:test';
import assert from 'node:assert';
import fs from 'fs';
import os from 'os';
import path from 'path';
import { spawnSync } from 'child_process';

// Compiled, these tests run from dist/tests, so the package root is one folder further up.
const PKG = fs.existsSync(path.join(__dirname, '..', 'package.json')) ? path.join(__dirname, '..') : path.join(__dirname, '..', '..');
const FUNCTIONS = path.join(PKG, 'scripts', 'functions', 'fun-storybook.sh');

// The cucumber.js webship-js scaffolds, as far as the testing hook reads it.
const SCAFFOLD = `module.exports = {
  default: {
    requireModule: ['tsx/cjs'],
    require: [
      'node_modules/webship-js/tests/step-definitions/**/*.js',          // Webship-js core step definitions.
      'tests/step-definitions/**/*.js',                                  // Your custom step definitions.
    ],
    paths: ['tests/features/**/*.feature'],
    worldParameters: {
      launchUrl: process.env.LAUNCH_URL || 'http://localhost:8080',
    },
  },
};
`;

/**
 * A project folder with the testing stack scaffolded, and the tooling folder the installer would have filled. A workshop
 * of this plugin has the builder's .ddev/config.storybook.yaml and its serve script; `installed` says whether it was
 * built with --install (the test workshop's components), `mode` whether it serves a static build or the development
 * server.
 */
function project(kind: 'storybook' | 'drupal', installed = true, mode: 'static' | 'dev' = 'static') {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'storybook-plugin-'));
  const dir = path.join(root, 'dev', 'site1');
  fs.mkdirSync(path.join(dir, '.ddev'), { recursive: true });
  fs.writeFileSync(path.join(dir, '.ddev', 'config.yaml'), `name: site1\ntype: ${kind === 'drupal' ? 'drupal11' : 'generic'}\n`);
  if (kind === 'storybook') {
    fs.writeFileSync(path.join(dir, '.ddev', 'config.storybook.yaml'), 'web_environment:\n  - STORYBOOK_RELEASE=11.0.7\n');
    fs.writeFileSync(path.join(dir, '.ddev', 'storybook-serve.sh'), `#!/usr/bin/env bash\nSTORYBOOK_MODE=${mode}\n`);
    if (installed) {
      fs.mkdirSync(path.join(dir, 'src', 'components'), { recursive: true });
      fs.writeFileSync(path.join(dir, 'src', 'components', 'Button.stories.tsx'), '');
    }
  }
  fs.writeFileSync(path.join(dir, 'cucumber.js'), SCAFFOLD);
  fs.writeFileSync(path.join(dir, 'package.json'), JSON.stringify({ name: 'site1', devDependencies: { 'webship-js': '^2.0.21' } }, null, 2));
  const scripts = path.join(root, 'core', 'scripts');
  const plugin = path.join(scripts, 'plugins', 'storybook');
  fs.mkdirSync(plugin, { recursive: true });
  fs.copyFileSync(path.join(PKG, 'testing/site.feature'), path.join(plugin, 'site.feature'));
  return { root, dir, scripts };
}

/** Run bash with the plugin's functions sourced and `ddev` replaced by a recorder of its command lines. */
function bash(script: string, env: Record<string, string> = {}) {
  const fake = [
    'ddev() {',
    '  echo "ddev $*" >> "${DDEV_LOG:-/dev/null}" ;',
    '  if [ ! -t 0 ] ; then cat > /dev/null ; fi ;',
    '  return 0 ;',
    '}',
  ].join('\n');
  return spawnSync('bash', ['-c', `${fake}\nsource ${FUNCTIONS}\n${script}`], { encoding: 'utf8', env: { ...process.env, ...env } });
}

test('a workshop has no accounts: the list is empty, and the core\'s tools add and remove nothing', () => {
  const p = project('storybook');
  const log = path.join(p.root, 'ddev.log');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1', DDEV_LOG: log };
  const list = bash('users=(x) ; set_storybook_users ; echo "${#users[@]}"', env);
  assert.strictEqual(list.status, 0, list.stderr);
  assert.strictEqual(list.stdout.trim(), '0', 'the list is empty');
  const add = bash('set_storybook_users ; add_storybook_users', env);
  assert.strictEqual(add.status, 0, add.stderr);
  assert.match(add.stdout, /has no accounts: nobody signs in, so there is nothing to add/);
  const cancel = bash('set_storybook_users ; distribution_name=storybook ; declare -f cancel_${distribution_name}_users > /dev/null && cancel_${distribution_name}_users', env);
  assert.strictEqual(cancel.status, 0, cancel.stderr);
  assert.match(cancel.stdout, /nothing to remove/);
  assert.ok(!fs.existsSync(log), 'nothing ran in the container');
});

test('the builder refuses a release that is not one and a bad name, before it changes anything', () => {
  const p = project('storybook');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', DDEV_LOG: path.join(p.root, 'ddev.log') };
  const fn = 'trim_project_name() { : ; } ; drop_database() { echo dropped ; } ; ddev_nodejs_version() { echo 24 ; } ; ddev_up() { : ; } ;';
  const tag = bash(`${fn} storybook_build`, { ...env, PROJECT_NAME: 'site2', STORYBOOK_VERSION: 'latest' });
  assert.notStrictEqual(tag.status, 0);
  assert.match(tag.stdout, /takes a release of the tool such as 11\.0\.7/);
  const name = bash(`${fn} storybook_build`, { ...env, PROJECT_NAME: 'My_Site' });
  assert.notStrictEqual(name.status, 0);
  assert.match(name.stdout, /must be small letters, digits and dashes/);
  for (const r of [tag, name]) assert.doesNotMatch(r.stdout, /dropped/, 'nothing was dropped');
});

test('the serve script serves the static build, or the development server, and says which', () => {
  const p = project('storybook');
  for (const mode of ['static', 'dev']) {
    const r = bash(`storybook_write_ddev_config "${p.dir}" 11.0.7 ${mode} && storybook_mode "${p.dir}"`);
    assert.strictEqual(r.status, 0, r.stderr);
    assert.strictEqual(r.stdout.trim(), mode);
    const serve = fs.readFileSync(path.join(p.dir, '.ddev', 'storybook-serve.sh'), 'utf8');
    assert.match(serve, /exec node_modules\/\.bin\/storybook dev --port 6006 --host 0\.0\.0\.0/);
    assert.match(serve, /export PORT=6006 HOST=0\.0\.0\.0 ROOT=\/var\/www\/html\/storybook-static\nexec node serve\.mjs/);
    const r2 = spawnSync('bash', ['-n', path.join(p.dir, '.ddev', 'storybook-serve.sh')], { encoding: 'utf8' });
    assert.strictEqual(r2.status, 0, r2.stderr);
  }
});

test('the testing hook adds the pack, the tags, an empty users registry and the address, once', () => {
  const p = project('storybook');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' };
  const first = bash(`testing_configure_storybook "${p.dir}"`, env);
  assert.strictEqual(first.status, 0, first.stderr + first.stdout);
  const pkg = JSON.parse(fs.readFileSync(path.join(p.dir, 'package.json'), 'utf8'));
  assert.strictEqual(pkg.devDependencies['@webship-js/storybook-steps'], '^2.0.0');
  const cucumber = fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8');
  assert.match(cucumber, /'node_modules\/webship-js\/tests\/step-definitions\/\*\*\/\*\.js',.*\n\s+'node_modules\/@webship-js\/storybook-steps\/tests\/step-definitions\/\*\*\/\*\.js',/, 'the pack after webship-js');
  assert.match(cucumber, /tags: process\.env\.CUCUMBER_TAGS \|\| 'not @wip and not @must-fail and not @dev-server',/, 'a static build leaves the check for a development server out');
  assert.match(cucumber, /users: \{\},/, 'an empty users registry');
  assert.match(cucumber, /process\.env\.LAUNCH_URL \|\| 'https:\/\/site1\.ddev\.site'/, 'the address of the workshop');
  const feature = fs.readFileSync(path.join(p.dir, 'tests', 'features', 'site.feature'), 'utf8');
  assert.match(feature, /Given I open the component workshop/, 'a first feature');
  // A second run adds nothing and resets nothing.
  const again = bash(`testing_configure_storybook "${p.dir}"`, env);
  assert.strictEqual(again.status, 0, again.stderr);
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8'), cucumber, 'the second run changes nothing in cucumber.js');
});

test('on a development server the testing hook leaves the check for a static build out instead', () => {
  const p = project('storybook', true, 'dev');
  const r = bash(`testing_configure_storybook "${p.dir}"`, { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' });
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  assert.match(fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8'), /'not @wip and not @must-fail and not @static-build'/);
});

test('a workshop built without --install: the hook says its first feature needs the test workshop', () => {
  const p = project('storybook', false);
  const r = bash(`testing_configure_storybook "${p.dir}"`, { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' });
  assert.strictEqual(r.status, 0, r.stderr);
  assert.match(r.stdout, /built without --install/);
});

test('the testing hook leaves a project of another platform alone', () => {
  const p = project('drupal');
  const r = bash(`testing_configure_storybook "${p.dir}"`, { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' });
  assert.strictEqual(r.status, 0, r.stderr);
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8'), SCAFFOLD);
  assert.strictEqual(r.stdout, '');
});
