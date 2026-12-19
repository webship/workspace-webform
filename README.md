# @webship.co/workspace-webform

<!-- links:start -->
**Links:** [npm](https://www.npmjs.com/package/@webship.co/workspace-webform) · [GitHub](https://github.com/webship/workspace-webform) · [Issues](https://github.com/webship/workspace-webform/issues) · [Releases](https://github.com/webship/workspace-webform/releases) · [Docs](https://webship.co/docs/webship-workspace/1.0.x/plugins/webform) · [Webship Workspace](https://webship.co/docs/webship-workspace/1.0.x)
<!-- links:end -->

Webform for the [Webship Workspace](https://github.com/webship/workspace) dashboard: a builder that makes a real
Drupal site in a container with the [Webform](https://www.drupal.org/project/webform) module — Drupal ~11.5.0 from
the core's Drupal builder, Webform and its UI from drupal.org, the test forms the step pack names — the default
accounts, the [Webform step pack](https://github.com/webship/webform-steps) wired into the workspace's testing setup,
and its AI items — two agents, a skill, a command and two prompts — each listed in the workspace folder of its kind.

The workspace is container-based (DDEV by default): a site is a Drupal project like any other, so the row menus the
core draws (start, stop, launch, backup, clone, remove, tests) work on it unchanged. A site is also built on Docker
Compose or on a Kubernetes cluster: see [Runtimes](#runtimes).

Drupal itself is the core's: the plugin needs no other platform plugin. Only the free, open-source module
(GPL-2.0-or-later): no add-on that needs an account anywhere.

## Install

```bash
cd ~/workspace
bash core/scripts/plugins.sh --require @webship.co/workspace-webform --with-needs   # npm install into the dashboard
bash core/scripts/plugins.sh --activate webform --with-needs                         # plugins.webform in settings.yml, and what it needs
bash core/scripts/plugins.sh --install webform                                       # the builder, functions, args, AI items
bash core/scripts/plugins.sh --configure webform                                     # nothing to configure: it has no settings file
```

Or the same steps with the core's command line, from the workspace: `webship-workspace plugin require webform --with-needs`, then `plugin activate`, `plugin install` (and `plugin configure`) with the same name.

The same four steps are buttons on the dashboard's **Settings → Plugins** page. `--install` is idempotent.
`--uninstall` removes what it placed; an AI item you edited stays.

| What | Lands in |
| --- | --- |
| `cmd-webform-project.sh` | every active sites folder: `dev/`, `test/`, `sandboxes/`, `demos/` |
| The site's first feature and the test forms (with their importer) | `core/scripts/plugins/webform/`, beside its functions |
| The agents `webform-site-builder`, `webform-tester` | `ai-agents/` |
| The skill `webform-scenarios` | `ai-skills/` |
| The command `/webform-test` | `ai-commands/` |
| The prompts `webform-build-and-test`, `webform-form-from-a-brief` | `ai-prompts/` |

## What it needs

A workspace starts empty, so the manifest says what else this plugin needs (`needs`):

- one sites folder, for the builder: `dev`, `test`, `sandboxes`, `demos` (`dev` is the one added when none is there). The folder also carries `cmd-tools-testing.sh` and the Users tools this plugin's hooks answer to.
- `ai-agents`, `ai-skills`, `ai-commands` and `ai-prompts`: the AI folders its items are placed in.

No platform plugin: the site is made by the core's Drupal builder (`build_distribution`). `--with-needs` adds what is missing first. Everything the builder runs for a site runs in the site's own container (Composer and Drush in the web container); the plugin asks for no command of its own on the machine.

## What the package holds

| Path | What it is |
| --- | --- |
| `commands/cmd-webform-project.sh` | The builder, in the Build list as **Webform (forms on Drupal)**, installed into every sites folder |
| `scripts/functions/fun-webform.sh` | The bash functions behind it; the names the core's tools look for (`set_webform_users`, `add_webform_users`, `cancel_webform_users`, `testing_configure_webform`) |
| `scripts/args/arg-webform.sh` | Its argparse; the Build form draws the builder's flags from it |
| `testing/site.feature` | The first feature a site gets when testing is set up (as `tests/features/webform-site.feature`) |
| `site/webform-import.php`, `site/webform-form-*.yml` | The test forms of `--sample-forms` (the step pack's own) and the importer that makes them with the module's own API |
| `ai/agents/webform-site-builder.md` | The agent that builds and maintains sites with these commands |
| `ai/agents/webform-tester.md` | The agent that writes and runs scenarios with the site's step pack |
| `ai/skills/webform-scenarios/` | The skill: the step pack's phrases by area, the traps found on a real site, three example features |
| `ai/commands/webform-test.md` | The slash command `/webform-test <site>`: set up, match every step, run, report |
| `ai/prompts/webform-build-and-test.md`, `webform-form-from-a-brief.md` | Two prompts: whole launch commands for a new session |
| `src/index.ts` | `register(api)`: what the assistant is told about Webform here |
| `features/webform.feature` | Scenarios for the dashboard's own browser suite |
| `features/webform-runtimes.feature` | The row, the test users and the pages of a site built on Docker Compose and on Kubernetes |

## The builder

Run it from a sites folder. `--help` is safe.

```bash
cd ~/workspace/dev
bash cmd-webform-project.sh mysite --install --add-users --sample-forms
```

| Flag | What it does |
| --- | --- |
| `--install` | Installs Drupal (the Standard profile) with the workspace account as the administrator, and enables Webform and its UI; the site sends from `administrator@example.com`. Without it, the code base is ready to install. |
| `--add-users` | With `--install`: the default accounts (below). |
| `--sample-forms` | With `--install`: "Event registration" (required fields, a condition, two email handlers, a confirmation message) and "Feedback" (two pages, a preview, a confirmation page), next to the module's "Contact" form. |
| `--drupal-version <x>` | The Drupal core line: `11.5` (the default), `11.4`, `11`, or a Composer constraint. Webform 6.3 allows Drupal 10.3 and 11; no release allows Drupal 12 yet. |
| `--version <x>` | The Webform release, a Composer constraint (`^6.3` by default). |
| `--php-version <x>` | `8.5`, `8.4` or `8.3`. |
| `--launch` | Opens the forms overview of the site when it is ready. |
| `--runtime <x>` | `ddev` (the default), `docker`, `podman` or `kubernetes`. |

The site answers at `https://mysite.ddev.site`, its forms at `/admin/structure/webform`, its mail catcher at
`https://mysite.ddev.site:8026`. The module's Drush commands run in the container:

```bash
cd mysite && ddev drush webform:export event_registration --exporter=delimited --destination=/tmp/results.csv
```

### Runtimes

```bash
bash cmd-webform-project.sh mysite --install --add-users --sample-forms                        # DDEV, the default
bash cmd-webform-project.sh mysite --install --add-users --sample-forms --runtime docker       # Docker Compose
bash cmd-webform-project.sh mysite --install --add-users --sample-forms --runtime kubernetes   # a Kubernetes cluster
```

Without `--runtime` a build takes `container.runtime` of the workspace's `settings.yml`, then DDEV. It needs a
Webship Workspace with the container runtimes ([webship/workspace#694](https://github.com/webship/workspace/issues/694)),
whose Drupal builder makes the site there; on an older one the builder says so and stops.

| | DDEV | Docker Compose | Kubernetes | Podman |
| --- | --- | --- | --- | --- |
| Build and install, with the default accounts and the test forms | Yes | In the plugin's CI (the reusable browser suite) | The same code as Docker Compose, not yet run | The same code as Docker Compose, not yet run |
| A test form and the login page | Yes | In the plugin's CI | Not yet run | Not yet run |
| The row in the dashboard, with the site's test users in its Tests menu | Yes (the claim `.ddev/config.webform.yaml`) | In the plugin's CI | Not yet run | Not yet run |
| The testing setup and the suite, with the pack's features | Yes (run from the host) | Not yet run | Not yet run | Not yet run |

On Docker Compose and Kubernetes the project type is `drupal` there too, and the builder writes `platform: webform`
in the `x-webship:` block of `compose.yaml`, so the dashboard's Tests menu adds and cancels this plugin's accounts.
HTTPS and a host name are DDEV's.

### The default accounts

| Account | Address | Role | Handle in the tests |
| --- | --- | --- | --- |
| `administrator` | `administrator@example.com` | Administrator | `admin` |
| `editor` | `editor@example.com` | Content editor, with the permissions to build forms and to read, change and delete every form's results | `editor` |
| `authenticated` | `authenticated@example.com` | none: may send a form, never read its results | `authenticated` |

One account per role, with the password of the workspace's other default lists. They are for local sites and for
tests; the site's first account is the workspace account and is never written into a test.
`bash cmd-tools-add-users.sh mysite webform` adds the same list (`bash cmd-tools-cancel-users.sh mysite webform`
removes it, keeping the site's first account). The builder leaves the plugin's claim on the project
(`.ddev/config.webform.yaml` on DDEV), so the row's Tests menu adds and cancels this plugin's accounts, not the Drupal list.

### Test a site

```bash
bash cmd-tools-testing.sh mysite                 # webship-js, the step pack, the users registry, the first feature
bash cmd-tools-testing.sh mysite --run           # run the suite in the container
bash cmd-tools-testing.sh mysite --run --path tests/features/webform-site.feature
```

`cmd-tools-testing.sh` is the workspace's own. For a site with Webform, this plugin's hook adds
`@webship-js/webform-steps` to `package.json` and its step definitions to `cucumber.js` (the pack loads the Drupal
Core pack and the mail catcher's pack itself), the tags that keep the pack's assertions that must fail out of a normal
run, the handles `admin`, `editor` and `authenticated` in the users registry (overridable with `DRUPAL_<HANDLE>_USER`
and `DRUPAL_<HANDLE>_PASS`; a handle the project has already is kept), the address of the mail catcher, places
`tests/features/webform-site.feature` when the project has none, and makes sure the default accounts are on the site.
Run it again and it adds what is missing and keeps what you changed.

## The AI items

| Kind | Item | Use it to |
| --- | --- | --- |
| Agent | `webform-site-builder` | Build, update, maintain or remove a site with the builder and the module's Drush commands, in containers only |
| Agent | `webform-tester` | Set the testing stack up, look at the forms in the Playwright MCP browser first, write scenarios from the packs' steps and run them; it never creates an account in a suite and never writes a platform name into a step phrase |
| Skill | `webform-scenarios` | Write a scenario from phrases that exist: the packs' steps by area, the handles of the users registry, the traps found on a real site, and three features that pass on a fresh site with the test forms |
| Command | `/webform-test <site> [feature or @tag]` | Run the suite of a site from inside a session: set up when missing, match every step, run, report |
| Prompt | `webform-build-and-test` | Start a session that builds a site, says what it is, sets the testing stack up and runs the first feature |
| Prompt | `webform-form-from-a-brief` | Start a session that builds a form from a brief in the form builder, as a scenario, and proves what a visitor and the team see |

```bash
cd ~/workspace/ai-agents   && bash cmd-tools-ai-items.sh webform-tester --install
cd ~/workspace/ai-skills   && bash cmd-tools-ai-items.sh webform-scenarios --install
cd ~/workspace/ai-commands && bash cmd-tools-ai-items.sh webform-test --install
```

A prompt is not installed: it is the whole launch command of a new session, and the dashboard's **New screen** form
lists it as a template. The items are written for any AI CLI, with Claude Code as the default shape. Every step
phrase they show is checked against the definitions of the step pack, of the two packs it brings and of webship-js
(`tests/fixtures/step-definitions.txt`), and every command and flag against the plugin's own and the workspace's.

## Develop it

```bash
npm install     # builds dist/ (TypeScript)
npm run lint
npm test        # the manifest, the builder, the AI items, the functions against a scaffolded project
```

CI runs the same on Node.js 24 and 26, parses every shell script, and runs the plugin's features against a
dashboard with this plugin installed, with a site built on Docker Compose
(`webship/workspace/.github/workflows/plugin-browser-suite.yml`).

When the step pack's release line changes, refresh the fixture from a project whose testing stack is set up:
`node <this plugin>/tests/fixtures/refresh-step-definitions.js > <this plugin>/tests/fixtures/step-definitions.txt`.

## Languages

The strings this plugin draws are in `i18n/en.json`, written from the sources by the core's extractor, and
translated in `i18n/ar.json`, which the manifest's `translations` ships. After changing a text a person reads, run
`WORKSPACE_APP=<core>/core/workspace-app npm run i18n` and add its translation to each catalog.

## Sponsor

Webship-js, its step packs, Webship Workspace and its plugins are free and open source. If they help your team, please [sponsor Webship](https://webship.co/sponsor). Sponsorship keeps them working with every new release of the platforms they test.

## Users and roles

| User | Role | What they can do with the forms |
| --- | --- | --- |
| `administrator` | Administrator | Everything: every form, its settings and handlers, every result |
| `editor` | Content editor (with the forms' permissions) | Build their own forms; read, change and delete the results of every form |
| `authenticated` | none | Send a form; never read its results |
