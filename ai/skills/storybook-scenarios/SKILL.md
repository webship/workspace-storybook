---
name: storybook-scenarios
description: Write webship-js scenarios for a component workshop of Storybook in the Webship Workspace from phrases that exist — the Storybook step pack's steps by area (the sidebar with its tree and search, opening a story or a docs page, the canvas with its text, elements, styles, isolation and error display, the toolbar with its backgrounds, viewports and tools, the controls and the args the address keeps, the actions log, the interactions of a play function, the accessibility checks, the docs page with its args table and code, the story index), the traps found on a real workshop, and three features that pass on a workshop built with the test workshop. Use when writing or fixing a scenario for a workshop, choosing a step for a control, a panel or a docs page, or turning a manual check of a component into a feature.
---

# storybook-scenarios

Scenarios for a workshop built with the Storybook plugin (`bash cmd-storybook-project.sh <site> --install`, the test
workshop of the step pack, a static build or the development server) in a container-based workspace (DDEV by default),
tested with webship-js and `@webship-js/storybook-steps` once `bash cmd-tools-testing.sh <site>` set the project up.
Every phrase below exists in the pack or in webship-js; a scenario names no platform.

## No accounts

A workshop has no accounts: a scenario opens the workshop or one of its stories. Never create an account in a suite.

## The workshop and the sidebar

```gherkin
Given I open the component workshop
Given I open the story "Primary" of "Components/Button"
Given I open the docs page of "Button"
Given I open the story "Primary" of "Button" with the args "label:Publish now"
When I select the story "Secondary" of "Components/Button" in the sidebar
When I select the docs page of "Alert" in the sidebar
Then the story "Primary" of "Components/Button" should be open
Then the sidebar should list "Button" under "Components"
Then the sidebar should not list "Modal"
Then the sidebar should list the entries "Docs, Primary, Secondary, Danger, Disabled" of "Components/Button"
When I expand "Components/Alert" in the sidebar
Then "Components/Button" should be collapsed in the sidebar
Then "Badge" should have 3 stories
When I search the sidebar for "contrast"
Then the sidebar search should find "Low Contrast" in "Components / Badge"
When I open the search result "Low Contrast"
Then the sidebar search should find nothing
When I clear the sidebar search
Then the workshop title should be "Components / Button - Secondary"
```

## The canvas and the toolbar

```gherkin
Then the canvas should show "Save changes"
Then the canvas should not show "Welcome, editor."
Then the canvas should have the button "Save changes"
Then the canvas should not have the heading "Heads up"
When I click the "Sign in" button in the canvas
When I fill in "User name" with "editor" in the canvas
Then the "Save changes" button in the canvas should be disabled
Then the "Delete" button in the canvas should have the style "background-color" of "rgb(176, 32, 32)"
When I open the story in isolation
Then the story "Danger" of "Components/Button" should show in isolation
When I open the story id "components-button--nope"
Then the canvas should show the error "Couldn't find story matching"
Then the canvas should show no error
When I reload the story
When I choose the background "dark" in the toolbar
Then the canvas background should be "rgb(51, 51, 51)"
When I choose the viewport "Small mobile" in the toolbar
Then the canvas should be 320 by 568 pixels
When I turn on the "Outline tool" in the toolbar
Then the "Outline tool" should be on in the toolbar
Then the "Preview background" should show "dark" in the toolbar
Then the address should keep the global "backgrounds.value" as "dark"
```

## Controls, actions, interactions and accessibility

```gherkin
When I open the "Controls" panel
Then the addon panel should have the tab "Interactions" with the count 5
Then the controls should be "label, variant, size, disabled, onClick"
When I set the control "variant" to "danger"
When I set the control "disabled" to "true"
Then the control "label" should be "Publish now"
Then the control "label" should be required
Then the control "size" should offer "small, medium, large"
When I reset the controls
Then the address should keep the arg "label" as "Publish now"
Then the address should keep no args
Then the actions should log "onClick" 2 times
Then the actions should log nothing
When I clear the actions
Then the interactions should pass
Then the interactions should list the step "Sign in" as passed
When I rerun the interactions
Then the accessibility checks should find 1 violation
Then the accessibility checks should report the violation "Color contrast"
When I hide the addon panel
Then the addon panel should be hidden
```

## Docs pages and the story index

```gherkin
Then the docs page should have the title "Button"
Then the docs page should show "A button for the one action a person takes next."
Then the docs page should show the stories "Primary, Secondary, Danger, Disabled"
Then the args table should list "label, variant, size, disabled, onClick"
Then the args table should show the default "'medium'" for "size"
When I show the code of the story "Danger" on the docs page
Then the code on the docs page should contain "<Button"
Then the story index should hold 14 stories
Then the story index should hold the story "Signed In" of "Login form" with the tag "play-fn"
Then the workshop should be served from a static build
Then every story should render without an error
```

## Traps found on a real workshop

- A boolean control reads "Set boolean" until it is pressed; `I set the control "disabled" to "true"` presses it
  first. A boolean written into a link by hand (`args=disabled:!true`) did not reach the story: set it with its control.
- The panel remembers its last tab, and keeps the panels of the other tabs in the page, hidden.
- A play function runs when its story opens: the actions log its calls of the story's callbacks too.
- The accessibility checks run after the story has rendered and follow its args and background; the steps wait for
  the counts to settle.
- The search answers while one types; an empty search box that keeps the focus lists the recently opened entries.
- A story id that does not exist logs an error in the console: its scenario carries `@js-off`.
- The tabs and titles differ a little between releases (10.x has no "Code" tab, and titles a docs page "Docs"):
  check them in the browser on the release you test.

## Examples

- [`examples/sidebar.feature`](examples/sidebar.feature): the first page, the tree in order, a story from the sidebar, collapse and expand, the search.
- [`examples/controls.feature`](examples/controls.feature): the controls of a story, changing them, a range and a colour, args in the address, the actions.
- [`examples/addons.feature`](examples/addons.feature): a play function that passes and runs again, the accessibility checks, the addon panel.

Copy them into `tests/features/` of a project of a workshop built with `--install` and run them:

```bash
bash cmd-tools-testing.sh <site> --run --path tests/features/sidebar.feature
```

## The book

For any automated functional testing in this work (a Gherkin feature, a step definition, choosing a
step, a test run and its failures), read the book *Automated Functional Testing Recipes* first.

- **Where.** Use the first that exists: `.claude/automated-functional-testing-recipes/` in the project,
  `~/.claude/automated-functional-testing-recipes/` (installed by webship/webship-js-ai-agent,
  webship/webship-js-skills or webship/ai-agents), or
  https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes
- **How.** Its `README.md` first, then the chapter that matches the task (one file per chapter,
  named by its subject), not the single complete file.
- **Which wins.** The installed webship-js package and the step pack are the source of truth for
  step phrasing. When they differ from the book, follow them and say so.
- **For Storybook.** Start with `ch07-waiting-dynamic-content.md` (waiting on the workshop's own signals, never on the clock),
  `ch27-testing-spa.md` (a single-page app with a frame inside it) and `ch15-accessibility-testing.md` (what the
  accessibility checks report).
