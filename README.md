# @webship.co/workspace-storybook

<!-- links:start -->
**Links:** [npm](https://www.npmjs.com/package/@webship.co/workspace-storybook) · [GitHub](https://github.com/webship/workspace-storybook) · [Issues](https://github.com/webship/workspace-storybook/issues) · [Releases](https://github.com/webship/workspace-storybook/releases) · [Webship Workspace](https://webship.co/docs/webship-workspace/1.0.x)
<!-- links:end -->

Storybook for the [Webship Workspace](https://github.com/webship/workspace) dashboard: a builder that makes a real
component workshop of Storybook in containers (the tool and its docs and accessibility addons at a pinned release,
components on React with Vite, and the test workshop of the step pack: four components with their stories, play
functions and docs, as a static build or served by the development server), a tool that runs npm, the build and the
story index on a workshop, the [Storybook step pack](https://github.com/webship/storybook-steps) wired into the
workspace's testing setup, and its AI items (two agents, a skill, a command and two prompts), each listed in the
workspace folder of its kind.

The workspace is container-based (DDEV by default): a workshop is a row like any other, so the row menus the core draws
(start, stop, launch, clone, remove, tests) work on it unchanged. The plugin claims its workshops with a file of its own
(`.ddev/config.storybook.yaml`), so the Tests menu of the row asks the plugin for its test users, and a workshop has
none (see [No accounts](#no-accounts)).

It is made from the reference platform plugin, `@webship.co/workspace-wordpress`, and runs its workshop the way the
workspace's other JavaScript plugins run their apps: a generic project whose web container serves the workshop as a
daemon.

## Install

```bash
cd ~/workspace
bash core/scripts/plugins.sh --require @webship.co/workspace-storybook --with-needs   # npm install into the dashboard
bash core/scripts/plugins.sh --activate storybook --with-needs                        # plugins.storybook in settings.yml
bash core/scripts/plugins.sh --install storybook                                      # commands, functions, args, AI items
bash core/scripts/plugins.sh --configure storybook                                    # nothing to configure: it has no settings file
```

Or the same steps with the core's command line, from the workspace: `webship-workspace plugin require storybook --with-needs`, then `plugin activate`, `plugin install` (and `plugin configure`) with the same name.

The same four steps are buttons on the dashboard's **Settings → Plugins** page. `--install` is idempotent.
`--uninstall` removes what it placed; an AI item you edited stays. `--remove storybook` then takes the package out of
the dashboard.

Everything the plugin carries lands in the folder it belongs to, when that folder is an active workspace folder:

| What | Lands in |
| --- | --- |
| `cmd-storybook-project.sh`, `cmd-tools-storybook-cli.sh` | every active sites folder: `dev/`, `test/`, `sandboxes/`, `demos/` |
| The agents `storybook-site-builder`, `storybook-tester` | `ai-agents/` |
| The skill `storybook-scenarios` | `ai-skills/` |
| The command `/storybook-test` | `ai-commands/` |
| The prompts `storybook-build-and-test`, `storybook-scenarios-for-an-area` | `ai-prompts/` |

There they are listed like any other item of the folder, and installed into Claude Code from there.

## What it needs

A workspace starts empty, so the manifest says what else this plugin needs (`needs`):

- one sites folder, for the builder and the tool: `dev`, `test`, `sandboxes`, `demos` (`dev` is the one added when none is there). The folder also carries `cmd-tools-testing.sh` and the Users tools this plugin's hooks answer to.
- `ai-agents`, `ai-skills`, `ai-commands` and `ai-prompts`: the AI folders its agents, its skill, its command and its prompts are placed in.

`--require` says so, `--activate` and `--install` stop until the workspace has them, and `--with-needs` adds what is missing first:

```bash
bash core/scripts/plugins.sh --activate storybook --with-needs   # dev and the four AI folders are required, activated and installed first
bash core/scripts/plugins.sh --install storybook
```

Everything the builder runs for a workshop runs in containers, through the container tool the workspace already
needs: npm (which also fetches the test workshop from the step pack's package), the static build and the workshop's
server run in the web container. The plugin asks for no command of its own on the machine. Its workshops run on DDEV,
the workspace's default runtime; the builder does not offer the other runtimes of the workspace yet.

A workshop is one web container with Node.js 24, capped at 1 GB (the static build needs about 400 MB; the server about
60 MB), and no database container.

## What the package holds

| Path | What it is |
| --- | --- |
| `commands/cmd-storybook-project.sh` | The builder, in the Build list as **Storybook (a component workshop, with the test workshop)**, installed into every sites folder |
| `commands/cmd-tools-storybook-cli.sh` | The run of a workshop: what it is, npm in its folder, a new build, a restart, its log, its story index |
| `scripts/functions/fun-storybook.sh` | The bash functions behind both, sourced by bootstrap once installed; the names the core's tools look for (`set_storybook_users`, `add_storybook_users`, `cancel_storybook_users`, `testing_configure_storybook`) |
| `scripts/args/arg-storybook.sh`, `arg-storybook-cli.sh` | Their argparse; the Build form draws the builder's flags from the first |
| `testing/site.feature` | The first feature a workshop gets when testing is set up |
| `ai/agents/storybook-site-builder.md` | The agent that builds and maintains workshops with these commands |
| `ai/agents/storybook-tester.md` | The agent that writes and runs scenarios with the Storybook step pack |
| `ai/skills/storybook-scenarios/` | The skill: the step pack's phrases by area, the traps found on a real workshop, three example features |
| `ai/commands/storybook-test.md` | The slash command `/storybook-test <site>`: set up, match every step, run, report |
| `ai/prompts/storybook-build-and-test.md`, `storybook-scenarios-for-an-area.md` | Two prompts: whole launch commands for a new session |
| `src/index.ts` | `register(api)`: what the assistant is told about Storybook here |
| `features/storybook.feature` | Scenarios for the dashboard's own browser suite |

The test workshop itself (`site/` of `@webship-js/storybook-steps`) is not copied here: the builder takes it from the
step pack's package at the release line it pins (`^2.0.0`), so the workshop the workspace builds is the one the pack's
CI proves. `STORYBOOK_STEPS_SOURCE=<a package tarball or a checkout of the pack>` takes it from there instead.

The `workspacePlugin` block in `package.json` is the manifest the installer reads.

## What is different from a CMS

A component workshop ships no fixed content and has no accounts, and DDEV has no project type for it. The plugin keeps
the shape of the reference and changes only this:

| | WordPress (the reference) | Storybook |
| --- | --- | --- |
| Project | `--project-type=wordpress` | `--project-type=generic --webserver-type=generic`, no database container |
| Recognised by | The DDEV project type | The file `.ddev/config.storybook.yaml`: the workshop's server as a daemon of the web container, the router's port, the release, telemetry off, and the plugin's claim on the project |
| Getting the code | `wp core download` | The workshop of the step pack (its configuration, its static server and, with `--install`, its components), the tool and its addons pinned to the release, `npm install` in the web container |
| Install | `wp core install` | `storybook build` (a static build), or the development server with `--dev` |
| Database | MariaDB | None |
| Accounts | WP-CLI | None: a workshop has no accounts |
| Removing it | `ddev delete` | The same |
| Tests menu of the row | Reads the project type | The plugin's claim: the core asks the plugin's list (`storybook`), which is empty |

No public domain and no account anywhere: the workshop answers at `https://<name>.ddev.site` through the container
tool's router. Storybook is under the MIT licence.

## No accounts

A workshop has no accounts: nobody signs in. `set_storybook_users` gives an empty list, so **Add the test users** and
**Cancel the test users** of the row's Tests menu (and `bash cmd-tools-add-users.sh storybooksite storybook`) say so and
change nothing. `--add-users` of the builder is accepted for the Build form and adds nothing.

## The commands

Run them from a sites folder. `--help` is safe on both.

### Build a workshop

```bash
cd ~/workspace/dev
bash cmd-storybook-project.sh storybooksite --install                                 # the current release, 11.0.7, a static build
bash cmd-storybook-project.sh storybooksite --storybook-version 10.6.11 --install     # the release before
bash cmd-storybook-project.sh storybooksite --install --dev                           # the development server
bash cmd-storybook-project.sh storybookbare                                           # no components yet: add yours in src/
```

| Flag | What it does |
| --- | --- |
| `--install` | The test workshop of the step pack: the components Button, Alert, Badge and Login form, 14 stories, three play functions, one story with a contrast problem on purpose, their docs, and the docs page Introduction. Without it the same workshop with no components (only its docs page) |
| `--storybook-version <X.Y.Z>` | The release of the tool and its addons, `11.0.7` (the current one) by default; the step pack is proven on `10.6.11` too |
| `--dev` | Serve the development server (it rebuilds on every change) instead of a static build |
| `--add-users` | Accepted, and adds nothing: a workshop has no accounts |
| `--launch` | Open the workshop when it is ready |

The workshop answers at `https://storybooksite.ddev.site`. A project of the same name is deleted first. A build takes
about a minute (npm, then the static build).

`ddev config`, `ddev start` and `ddev restart` run one at a time on the machine: the builder and its tool hold the
lock the dashboard and the core's ddev wrapper hold (`.ddev-router.lock` in the workspace folder; `WORKSPACE_DDEV_LOCK`
names another file), so two builds never recreate DDEV's router at once. The builder waits for the workshop by asking it
again, not by sleeping. Two optional keys in `core/config/plugin.storybook.settings.yml` set how long: `wait` (the
seconds it waits for the workshop to answer, 240 by default) and `lock_wait` (the seconds it waits for the lock, 1800).

### Work on a workshop

```bash
bash cmd-tools-storybook-cli.sh storybooksite                           # release, address, how it is served
bash cmd-tools-storybook-cli.sh storybooksite --npm "ls storybook"      # npm in the workshop folder of the web container
bash cmd-tools-storybook-cli.sh storybooksite --build                   # a new build, served
bash cmd-tools-storybook-cli.sh storybooksite --restart                 # the workshop's server started again
bash cmd-tools-storybook-cli.sh storybooksite --logs                    # the end of the web container's log
bash cmd-tools-storybook-cli.sh storybooksite --index                   # the story index: each story and docs page, and the total
```

A value of `--npm` that starts with a dash is joined to the flag with `=`, or the tool takes it for an option of its
own.

### Test a workshop

```bash
bash cmd-tools-testing.sh storybooksite                  # webship-js, the step pack, the address, a first feature
bash cmd-tools-testing.sh storybooksite --run            # run the suite in the container
bash cmd-tools-testing.sh storybooksite --run --path tests/features/site.feature
```

`cmd-tools-testing.sh` is the workspace's own. For a workshop it also adds `@webship-js/storybook-steps` to
`package.json`, lists its step definitions in `cucumber.js` after webship-js's own, writes an empty users registry,
the tags that keep the pack's assertions that must fail out of a normal run (and the check for the other kind of
workshop: a static build leaves `@dev-server` out, the development server `@static-build`), and the workshop's address
in place of the starter's `http://localhost:8080`. It places `tests/features/site.feature` when the project has none.
Run it again and it adds what is missing and keeps what you changed.

A scenario of your own reads like this one, from the step pack's phrases (the skill `storybook-scenarios` lists them
by area):

```gherkin
Feature: The button
  Scenario: A control changes the button and the address keeps it
    Given I open the story "Primary" of "Components/Button"
    When I set the control "variant" to "danger"
    Then the "Save changes" button in the canvas should have the style "background-color" of "rgb(176, 32, 32)"
    And the address should keep the arg "variant" as "danger"
    When I reset the controls
    Then the address should keep no args
```

`tests/features/site.feature` and the features of the step pack pass on a workshop built with `--install`.

## The AI items

`ai/` in the package holds one folder per kind, the manifest's `ai` block names each item, and `--install` places
it in the workspace folder of that kind.

| Kind | Item | Use it to |
| --- | --- | --- |
| Agent | `storybook-site-builder` | Build, maintain or remove a workshop with the commands above, in containers only |
| Agent | `storybook-tester` | Set the testing stack up, look at the workshop in the Playwright MCP browser first, write scenarios from the pack's steps and run them; it never writes a platform name into a step phrase |
| Skill | `storybook-scenarios` | Write a scenario from phrases that exist: the pack's steps by area, the traps found on a real workshop, and three features that pass on a workshop with the test workshop |
| Command | `/storybook-test <site> [feature or @tag]` | Run the suite of a workshop from inside a session: set up when missing, match every step, run, report what failed and why |
| Prompt | `storybook-build-and-test` | Start a session that builds a workshop, says what it is, sets the testing stack up and runs the first feature |
| Prompt | `storybook-scenarios-for-an-area` | Start a session that writes and runs the scenarios of one area of a workshop |

After `--install` each is in its folder on the dashboard. **Install** there puts an agent, a skill or a command
into Claude Code (`~/.claude/agents`, `~/.claude/skills`, `~/.claude/commands`), or from the command line:

```bash
cd ~/workspace/ai-agents   && bash cmd-tools-ai-items.sh storybook-tester --install
cd ~/workspace/ai-skills   && bash cmd-tools-ai-items.sh storybook-scenarios --install
cd ~/workspace/ai-commands && bash cmd-tools-ai-items.sh storybook-test --install
```

A prompt is not installed: it is the whole `claude …` launch command of a new session, and the dashboard's
**New screen** form lists it as a template. By hand, fill the placeholders in and run the command of the file from
the folder it names.

The items are written for any AI CLI, with Claude Code as the default shape: the frontmatter and the file layout
are Claude Code's, the body of each item is plain Markdown that names no tool or feature of one CLI, a command says
in words what its arguments are, and the text between the triple quotes of a prompt can be given to another AI CLI
as it is.

Every step phrase the items show is checked against the definitions of the step pack and of webship-js
(`tests/fixtures/step-definitions.txt`), and every command and flag against the plugin's own.

## Develop it

```bash
npm install     # builds dist/ (TypeScript)
npm run lint
npm test        # the manifest, the commands, the AI items, the functions against a scaffolded project
```

CI runs the same on Node.js 24 and 26, parses every shell script, and runs the plugin's `features/storybook.feature`
against a dashboard with this plugin installed (`webship/workspace/.github/workflows/plugin-browser-suite.yml`).

## Languages

The strings this plugin draws are in `i18n/en.json`, written from the sources by the core's extractor, and translated in `i18n/ar.json`, which the manifest's `translations` ships. On a dashboard drawn in Arabic the plugin's menus, pages and settings labels are in Arabic; an older dashboard shows the English text.

After changing a text a person reads, run `WORKSPACE_APP=<core>/core/workspace-app npm run i18n` and add its translation to each catalog: `npm test` fails on a string that is not in the catalogs.

## Sponsor

Webship-js, its step packs, Webship Workspace and its plugins are free and open source. If they help your team, please [sponsor Webship](https://webship.co/sponsor). Sponsorship keeps them working with every new release of the platforms they test.
