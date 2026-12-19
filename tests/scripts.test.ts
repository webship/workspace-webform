import test from 'node:test';
import assert from 'node:assert';
import fs from 'fs';
import os from 'os';
import path from 'path';
import { spawnSync } from 'child_process';

// Compiled, these tests run from dist/tests, so the package root is one folder further up.
const PKG = fs.existsSync(path.join(__dirname, '..', 'package.json')) ? path.join(__dirname, '..') : path.join(__dirname, '..', '..');
const FUNCTIONS = path.join(PKG, 'scripts', 'functions', 'fun-webform.sh');

// The cucumber.js webship-js scaffolds, as far as the testing hook reads it.
const SCAFFOLD = `module.exports = {
  default: {
    requireModule: ['ts-node/register'],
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

/** A project folder with the testing stack scaffolded, and the tooling folder the installer would have filled. */
function project(type: string, module = true) {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'webform-plugin-'));
  const dir = path.join(root, 'dev', 'site1');
  fs.mkdirSync(path.join(dir, '.ddev'), { recursive: true });
  fs.writeFileSync(path.join(dir, '.ddev', 'config.yaml'), `name: site1\ntype: ${type}\ndocroot: web\n`);
  fs.writeFileSync(path.join(dir, 'cucumber.js'), SCAFFOLD);
  fs.writeFileSync(path.join(dir, 'package.json'), JSON.stringify({ name: 'site1', devDependencies: { 'webship-js': '^2.0.21' } }, null, 2));
  if (module) {
    fs.mkdirSync(path.join(dir, 'web', 'modules', 'contrib', 'webform'), { recursive: true });
    fs.writeFileSync(path.join(dir, 'web', 'modules', 'contrib', 'webform', 'webform.info.yml'), 'name: Webform\n');
  }
  const scripts = path.join(root, 'core', 'scripts');
  fs.mkdirSync(path.join(scripts, 'plugins', 'webform'), { recursive: true });
  fs.copyFileSync(path.join(PKG, 'testing', 'site.feature'), path.join(scripts, 'plugins', 'webform', 'site.feature'));
  for (const f of fs.readdirSync(path.join(PKG, 'site'))) fs.copyFileSync(path.join(PKG, 'site', f), path.join(scripts, 'plugins', 'webform', f));
  return { root, dir, scripts };
}

/** Run bash with the plugin's functions sourced and `ddev` replaced by a recorder. */
function bash(script: string, env: Record<string, string> = {}) {
  const recorder = 'ddev() { echo "ddev $*" >> "${DDEV_LOG:-/dev/null}" ; case "$*" in "drush user:information editor --field=uid") echo 3 ;; "drush user:information administrator --field=uid") echo 1 ;; "drush user:information authenticated --field=uid") return 1 ;; "drush status --field=bootstrap") echo Successful ;; esac ; return 0 ; }';
  return spawnSync('bash', ['-c', `${recorder}\nsource ${FUNCTIONS}\n${script}`], { encoding: 'utf8', env: { ...process.env, ...env } });
}

test('the default accounts are one per role of the site, with example addresses', () => {
  const r = bash('set_webform_users ; for u in "${users[@]}" ; do n="user_${u}_name" ; m="user_${u}_mail" ; p="user_${u}_password" ; l="user_${u}_role" ; echo "${!n}|${!m}|${!p}|${!l}" ; done');
  assert.strictEqual(r.status, 0, r.stderr);
  const rows = r.stdout.trim().split('\n').map((l) => l.split('|'));
  assert.deepStrictEqual(rows.map((x) => x[0]), ['administrator', 'editor', 'authenticated']);
  assert.deepStrictEqual(rows.map((x) => x[3]), ['administrator', 'content_editor', '_none_']);
  for (const [name, mail, password] of rows) {
    assert.strictEqual(mail, `${name}@example.com`);
    assert.ok(password.length >= 8);
  }
});

test('a site with forms is a Drupal project with the module in its code base; a plain Drupal site is not', () => {
  assert.strictEqual(bash(`webform_is_project ${project('drupal11').dir}`).status, 0);
  assert.strictEqual(bash(`webform_is_project ${project('drupal').dir}`).status, 0);
  assert.strictEqual(bash(`webform_is_project ${project('drupal11', false).dir}`).status, 1);
  assert.strictEqual(bash(`webform_is_project ${project('wordpress').dir}`).status, 1);
});

test('the accounts are made with their roles, the editor\'s role gets the forms\' permissions, and they are removed again, the first account kept', () => {
  const p = project('drupal11');
  const log = path.join(p.root, 'ddev.log');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1', DDEV_LOG: log };
  let r = bash('set_webform_users ; add_webform_users', env);
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  const written = fs.readFileSync(log, 'utf8');
  assert.match(written, /^ddev drush user:create authenticated --mail=authenticated@example\.com --password=\S+$/m, 'a missing account is made');
  assert.doesNotMatch(written, /user:create editor/, 'an account that is there is kept');
  assert.match(written, /^ddev drush user:role:add content_editor editor$/m);
  assert.match(written, /^ddev drush user:role:add administrator administrator$/m);
  assert.doesNotMatch(written, /user:role:add _none_/);
  assert.match(written, /^ddev drush role:perm:add content_editor access webform overview,create webform,.*view any webform submission/m);
  fs.writeFileSync(log, '');
  r = bash('set_webform_users ; cancel_webform_users', env);
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  const cancelled = fs.readFileSync(log, 'utf8');
  assert.match(cancelled, /^ddev drush user:cancel editor --cancel-method=user_cancel_reassign --yes$/m);
  assert.doesNotMatch(cancelled, /user:cancel administrator/, 'the site\'s first account stays');
  assert.match(r.stdout, /administrator is the site's first account: kept/);
  assert.match(r.stdout, /authenticated is not there/);
});

/** Run the builder with the core's Drupal builder replaced by a stand-in that records what it was asked for. */
function build(env: Record<string, string> = {}, layer = '') {
  const p = project('drupal11');
  const log = path.join(p.root, 'ddev.log');
  const prelude = [
    'trim_project_name() { :; }',
    'build_distribution() { echo "build_distribution ${distribution_name} ${distribution_project_template}:${site_version} profile=${PROFILE[*]} require=${REQUIRE[*]} enable=${ENABLE[*]} ADD_USERS=${ADD_USERS} LAUNCH=${LAUNCH} php=${site_php_version:-}" >> "$DDEV_LOG" ; }',
    layer ? `runtime_of() { echo "${layer}" ; } ; rt_url() { echo "http://127.0.0.1:41234" ; } ; rt_claim() { echo "rt_claim $* in $(basename "$PWD")" >> "$DDEV_LOG" ; }` : '',
    'webform_build',
  ].join('\n');
  const r = bash(prelude, { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1', DDEV_LOG: log, account_name: 'webmaster',
    INSTALL: 'yes', ADD_USERS: 'yes', SAMPLE_FORMS: 'yes', LAUNCH: 'no', DRUPAL_VERSION: '11.5', WEBFORM_VERSION: '^6.3', RUNTIME: '_none_', ...env });
  const calls = fs.existsSync(log) ? fs.readFileSync(log, 'utf8').trim().split('\n') : [];
  return { r, calls, dir: p.dir };
}

test('the builder makes the site with the core\'s Drupal builder, then enables the module, adds the accounts and makes the test forms', () => {
  const b = build();
  assert.strictEqual(b.r.status, 0, b.r.stderr + b.r.stdout);
  const at = (re: RegExp) => b.calls.findIndex((l) => re.test(l));
  assert.strictEqual(b.calls[0], 'build_distribution drupal drupal/recommended-project:~11.5.0 profile=standard require=drupal/webform:^6.3 enable=webform webform_ui ADD_USERS=no LAUNCH=no php=', 'the core builds Drupal ~11.5.0 with Webform, and leaves the accounts and the browser to this builder');
  assert.ok(at(/drush pm:install webform webform_ui --yes/) > 0);
  assert.ok(at(/drush config:set system\.site mail administrator@example\.com --yes/) > 0, 'the site sends from an example address');
  assert.ok(at(/drush role:perm:add content_editor/) > at(/drush pm:install webform/), 'the accounts after the module');
  assert.ok(at(/drush php:script webship-test\/import\.php/) > at(/drush role:perm:add/), 'the test forms after the accounts');
  assert.ok(!fs.existsSync(path.join(b.dir, 'webship-test')), 'the importer and its files are gone from the project');
  const claim = fs.readFileSync(path.join(b.dir, '.ddev', 'config.webform.yaml'), 'utf8');
  assert.match(claim, /^web_environment:\n  - WEBSHIP_WORKSPACE_PLATFORM=webform$/m);
  assert.match(b.r.stdout, /Go to https:\/\/site1\.ddev\.site, the forms at https:\/\/site1\.ddev\.site\/admin\/structure\/webform as webmaster/);
});

test('the builder takes the Drupal line and the Webform release it is asked for; Drupal 12 gets PHP 8.5', () => {
  assert.match(build({ DRUPAL_VERSION: '11.4', WEBFORM_VERSION: '6.3.2' }).calls[0], /recommended-project:~11\.4\.0 .*require=drupal\/webform:6\.3\.2 /);
  assert.match(build({ DRUPAL_VERSION: '11' }).calls[0], /recommended-project:\^11 /);
  assert.match(build({ DRUPAL_VERSION: '12.0' }).calls[0], /recommended-project:~12\.0\.0 .* php=8\.5$/);
});

test('the test forms need an installed site: --sample-forms without --install is refused', () => {
  const b = build({ INSTALL: 'no' });
  assert.strictEqual(b.r.status, 1);
  assert.match(b.r.stdout, /--sample-forms needs --install/);
  assert.deepStrictEqual(b.calls, []);
});

test('on Docker Compose, Podman and Kubernetes the plugin claims the site through the core\'s layer, and the address is the runtime\'s', () => {
  for (const runtime of ['docker', 'podman', 'kubernetes']) {
    const b = build({ RUNTIME: runtime }, runtime);
    assert.strictEqual(b.r.status, 0, b.r.stderr + b.r.stdout);
    assert.strictEqual(b.calls[1], 'rt_claim webform in site1', runtime);
    assert.ok(!fs.existsSync(path.join(b.dir, '.ddev', 'config.webform.yaml')), 'no DDEV file on another runtime');
    assert.match(b.r.stdout, /Go to http:\/\/127\.0\.0\.1:41234, the forms at/);
  }
  const refused = build({ RUNTIME: 'docker' });
  assert.strictEqual(refused.r.status, 1, '--runtime on a workspace without the runtime layer is refused');
  assert.match(refused.r.stdout, /--runtime docker needs a Webship Workspace with the container runtimes/);
});

test('the testing hook adds the pack, its handles, the mail catcher and a first feature, once', () => {
  const p = project('drupal11');
  const run = () => bash(`cd ${p.dir} && testing_configure_webform ${p.dir}`, { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' });
  const r = run();
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  const pkg = JSON.parse(fs.readFileSync(path.join(p.dir, 'package.json'), 'utf8'));
  assert.strictEqual(pkg.devDependencies['@webship-js/webform-steps'], '^2.0.0');
  const cucumber = fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8');
  const lines = cucumber.split('\n');
  const core = lines.findIndex((l) => l.includes('node_modules/webship-js/tests/step-definitions'));
  assert.strictEqual(lines[core + 1], "      'node_modules/@webship-js/webform-steps/tests/step-definitions/**/*.js',", 'after webship-js: the pack loads the Drupal Core and the mail packs itself');
  assert.match(cucumber, /tags: process\.env\.CUCUMBER_TAGS \|\| 'not @wip and not @must-fail',/);
  assert.match(cucumber, /editor: \{ username: process\.env\.DRUPAL_EDITOR_USER \|\| 'editor', password: process\.env\.DRUPAL_EDITOR_PASS \|\| '[^']+', email: 'editor@example\.com' \},/);
  const loaded = spawnSync(process.execPath, ['-e', `const c = require(${JSON.stringify(path.join(p.dir, 'cucumber.js'))}).default; console.log(JSON.stringify([c.require.length, Object.keys(c.worldParameters.users), c.worldParameters.mail.url]))`], { encoding: 'utf8', env: { ...process.env, LAUNCH_URL: 'https://site1.ddev.site/' } });
  assert.strictEqual(loaded.status, 0, loaded.stderr);
  const [requires, handles, mail] = JSON.parse(loaded.stdout);
  assert.strictEqual(requires, 3);
  assert.deepStrictEqual(handles, ['admin', 'editor', 'authenticated']);
  assert.strictEqual(mail, 'https://site1.ddev.site:8026');
  assert.ok(fs.existsSync(path.join(p.dir, 'tests', 'features', 'webform-site.feature')));
  // Again, after a person changed the feature: nothing is doubled, nothing is reset.
  fs.writeFileSync(path.join(p.dir, 'tests', 'features', 'webform-site.feature'), 'Feature: mine\n');
  assert.strictEqual(run().status, 0);
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8'), cucumber);
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'tests', 'features', 'webform-site.feature'), 'utf8'), 'Feature: mine\n');
});

test('the testing hook keeps a registry the project has, and adds only the handles it lacks', () => {
  const p = project('drupal11');
  fs.writeFileSync(path.join(p.dir, 'cucumber.js'), SCAFFOLD.replace("    worldParameters: {\n", "    worldParameters: {\n      users: {\n        admin: { username: 'webmaster', password: 'x' },\n      },\n"));
  const r = bash(`cd ${p.dir} && testing_configure_webform ${p.dir}`, { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' });
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  const cucumber = fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8');
  assert.strictEqual((cucumber.match(/^\s*admin: \{/gm) || []).length, 1, 'the project\'s admin stays the only one');
  assert.match(cucumber, /admin: \{ username: 'webmaster'/);
  assert.match(cucumber, /authenticated: \{ username: process\.env\.DRUPAL_AUTHENTICATED_USER/);
});

test('the testing hook leaves a project without the module alone', () => {
  for (const p of [project('drupal11', false), project('wordpress')]) {
    const r = bash(`cd ${p.dir} && testing_configure_webform ${p.dir}`, { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' });
    assert.strictEqual(r.status, 0);
    assert.strictEqual(r.stdout, '');
    assert.strictEqual(fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8'), SCAFFOLD);
  }
});

test('the user tools refuse a project without the module', () => {
  const p = project('drupal11', false);
  const r = bash('set_webform_users ; add_webform_users', { WORKSPACE_ROOT: p.root, doc_name: 'dev', PROJECT_NAME: 'site1' });
  assert.strictEqual(r.status, 1);
  assert.match(r.stdout, /is not a site with Webform/);
});

test('the first feature names no platform in a step, and no password', () => {
  const feature = fs.readFileSync(path.join(PKG, 'testing', 'site.feature'), 'utf8');
  const steps = feature.split('\n').filter((l) => /^\s*(Given|When|Then|And|But) /.test(l));
  assert.ok(steps.length >= 10);
  for (const s of steps) assert.doesNotMatch(s, /webform|drupal/i, s);
  assert.doesNotMatch(feature, /password "/);
  assert.doesNotMatch(feature, /user:create|I register/i, 'a suite never creates an account');
});

test('the builder takes --runtime, with the runtimes of the core\'s own builders', () => {
  const args = fs.readFileSync(path.join(PKG, 'scripts', 'args', 'arg-webform.sh'), 'utf8');
  assert.match(args, /parser\.add_argument\('--runtime',\s+dest='RUNTIME',\s+default="_none_",\s+choices=\['ddev', 'docker', 'podman', 'kubernetes'\],/);
});

test('the feature of the runtimes drives a site the plugin claims, and names no platform in a step', () => {
  const feature = fs.readFileSync(path.join(PKG, 'features', 'webform-runtimes.feature'), 'utf8');
  const scenarios = feature.split(/\n(?=  @needs-runtime-)/).slice(1);
  assert.strictEqual(scenarios.length, 6);
  for (const s of scenarios) assert.match(s, /^  @needs-runtime-(docker|kubernetes) @needs-platform-webform\n  Scenario: /);
  const steps = feature.split('\n').filter((l) => /^\s*(Given|When|Then|And|But) /.test(l));
  for (const s of steps) assert.doesNotMatch(s, /webform|drupal/i, s.replace(/"\/form\/[^"]*"/, ''));
  const manifest = JSON.parse(fs.readFileSync(path.join(PKG, 'package.json'), 'utf8')).workspacePlugin;
  assert.ok(manifest.features.includes('features/webform-runtimes.feature'));
  assert.match(manifest.featuresSite, /^cmd-webform-project\.sh ci-webform( [A-Za-z0-9._=-]+)* --runtime docker$/);
});
