/**
 * Webform for Webship Workspace: a platform plugin for the Webform module of Drupal.
 *
 * What the package carries is placed by the installer from the manifest: the builder in the sites folders, its
 * functions and argparse under core/scripts/plugins/webform/, the site's first feature and the test forms the step
 * pack names beside them, and its AI items (ai/ in this package) in the folder of their kind: the agents in AI
 * Agents, the skill in AI Skills, the command in AI Commands, the prompts in AI Prompts. Drupal is the core's: the
 * builder starts from the core's Drupal builder, so the plugin needs no other plugin. The dashboard needs nothing
 * drawn for it: the builder is in the Build list because it is a cmd-*-project.sh, the row menus are the core's,
 * the AI items are listed like any other. What register() adds is what the assistant is told.
 *
 * Everything the dashboard is asked for goes through `api`; this package requires nothing from the dashboard's own
 * files, so it can be installed from npm and removed without a trace.
 */

import type { PluginApi } from '@webship.co/workspace-plugin-api';

/** The plugin's name: the folder of its scripts and the name its functions carry. */
export const PLATFORM = 'webform';

/** The commands the installer places in every sites folder. */
export const COMMANDS = ['cmd-webform-project.sh'];

/** The agents the installer places in the AI Agents folder. */
export const AGENTS = ['webform-site-builder', 'webform-tester'];

/** The skill the installer places in the AI Skills folder (a folder each, with its SKILL.md). */
export const SKILLS = ['webform-scenarios'];

/** The slash command the installer places in the AI Commands folder. */
export const AI_COMMANDS = ['webform-test'];

/** The prompts the installer places in the AI Prompts folder: each a whole launch command for a new session. */
export const PROMPTS = ['webform-build-and-test', 'webform-form-from-a-brief'];

/** What the assistant is told about Webform in this workspace. */
export function assistantContext(): string {
  return [
    'Webform (a plugin, @webship.co/workspace-webform): a Drupal site with the Webform module is built with',
    '`bash cmd-webform-project.sh <name> --install --add-users --sample-forms` from a sites folder (dev, test, sandboxes, demos):',
    'the core\'s Drupal builder makes the site (the recommended project, Drupal ~11.5.0 or the line `--drupal-version` names) with Webform required from drupal.org,',
    'in a container like every other project: on DDEV by default, at https://<name>.ddev.site, or with `--runtime docker` or `--runtime kubernetes`',
    'on Docker Compose or a Kubernetes cluster, at the address the build prints; `--add-users` adds the default accounts (administrator, editor, authenticated),',
    '`--sample-forms` the test forms the step pack names ("Event registration" and "Feedback", next to the module\'s "Contact" form). The forms\' mail goes to the project\'s mail catcher.',
    'The module\'s Drush commands run in the container: `cd <name> && ddev drush webform:export <form>`.',
    '`bash cmd-tools-testing.sh <name>` sets up webship-js with the Webform step pack, which brings the Drupal Core pack and the mail catcher\'s pack along; `--run` runs the suite.',
    `For Webform work, hand over to the agents ${AGENTS.map((a) => `\`${a}\``).join(' and ')}.`,
    `The plugin also places the skill ${SKILLS.map((a) => `\`${a}\``).join(', ')} (the step pack's phrases, by area) in ai-skills/,`,
    `the command ${AI_COMMANDS.map((a) => `\`/${a} <site>\``).join(', ')} in ai-commands/ and the prompts ${PROMPTS.map((a) => `\`${a}\``).join(' and ')} in ai-prompts/.`,
    'The same commands work on every runtime. Never run php, drush or composer on the host for a project.',
  ].join(' ');
}

export function register(api: PluginApi): void {
  api.addAssistantContext(assistantContext);
}
