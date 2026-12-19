/**
 * Storybook for Webship Workspace: a platform plugin.
 *
 * What the package carries is placed by the installer from the manifest: the builder and the CLI tool in the sites
 * folders, their functions and argparse under core/scripts/plugins/storybook/ (with the first feature of a workshop),
 * and its AI items (ai/ in this package) in the folder of their kind: the agents in AI Agents, the skill in AI Skills,
 * the command in AI Commands, the prompts in AI Prompts. The dashboard needs nothing drawn for it: the builder is in
 * the Build list because it is a cmd-*-project.sh, the row menus are the core's, the AI items are listed like any
 * other. What register() adds is what the assistant is told.
 *
 * Everything the dashboard is asked for goes through `api`; this package requires nothing from the dashboard's own
 * files, so it can be installed from npm and removed without a trace.
 */

import type { PluginApi } from '@webship.co/workspace-plugin-api';

/**
 * The plugin's name. A Storybook workshop is a DDEV project of type generic: the plugin claims it with
 * .ddev/config.storybook.yaml, and the core's tools call its functions under storybook.
 */
export const PLATFORM = 'storybook';

/** The commands the installer places in every sites folder. */
export const COMMANDS = ['cmd-storybook-project.sh', 'cmd-tools-storybook-cli.sh'];

/** The agents the installer places in the AI Agents folder. */
export const AGENTS = ['storybook-site-builder', 'storybook-tester'];

/** The skill the installer places in the AI Skills folder (a folder each, with its SKILL.md). */
export const SKILLS = ['storybook-scenarios'];

/** The slash command the installer places in the AI Commands folder. */
export const AI_COMMANDS = ['storybook-test'];

/** The prompts the installer places in the AI Prompts folder: each a whole launch command for a new session. */
export const PROMPTS = ['storybook-build-and-test', 'storybook-scenarios-for-an-area'];

/** What the assistant is told about Storybook in this workspace. */
export function assistantContext(): string {
  return [
    'Storybook (a plugin, @webship.co/workspace-storybook): a component workshop is built with',
    '`bash cmd-storybook-project.sh <name> --install` from a sites folder (dev, test, sandboxes, demos):',
    'the tool and its docs and accessibility addons (release 11.0.7 by default, with `--storybook-version`), components on React with Vite,',
    'in a DDEV project of type generic (the web container capped at 1 GB), built as a static build and served at https://<name>.ddev.site;',
    '`--dev` serves the development server instead.',
    '`--install` adds the test workshop of the step pack @webship-js/storybook-steps (the components Button, Alert, Badge and Login form,',
    '14 stories with their play functions and docs, and the docs page Introduction); without it the workshop has no components yet.',
    'A workshop has no accounts: nobody signs in, and --add-users adds nothing.',
    '`bash cmd-tools-storybook-cli.sh <name>` says what the workshop is; `--npm <args>` runs npm in its folder of the web container,',
    '`--build` builds and serves it again, `--restart` starts its server again, `--logs` shows its log, `--index` lists its story index.',
    '`bash cmd-tools-testing.sh <name>` sets up webship-js with the Storybook step pack; `--run` runs the suite.',
    `For Storybook work, hand over to the agents ${AGENTS.map((a) => `\`${a}\``).join(' and ')}.`,
    `The plugin also places the skill ${SKILLS.map((a) => `\`${a}\``).join(', ')} (the step pack's phrases, by area) in ai-skills/,`,
    `the command ${AI_COMMANDS.map((a) => `\`/${a} <site>\``).join(', ')} in ai-commands/ and the prompts ${PROMPTS.map((a) => `\`${a}\``).join(' and ')} in ai-prompts/.`,
    'Only the open-source tool and its own addons: never a hosted service, a paid add-on or a sign-in to any vendor.',
  ].join(' ');
}

export function register(api: PluginApi): void {
  api.addAssistantContext(assistantContext);
}
