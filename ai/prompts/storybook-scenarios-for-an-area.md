Write and run the webship-js scenarios of one area of a component workshop of Storybook (the sidebar, a story in the canvas, the controls, the actions and interactions, the accessibility checks, a docs page), from the step pack's own phrases.

The launch command below is for Claude Code, the default; the text between the triple quotes can be given to another AI CLI as it is.

```
claude --permission-mode bypassPermissions """
Write and run the scenarios of <area> for the Storybook workshop <site> of this sites folder
# ~/workspace/<dev|test|sandboxes|demos> · https://<site>.ddev.site · container-based (DDEV by default)
# the area: <the sidebar|a story in the canvas|the controls|the actions and interactions|the accessibility checks|a docs page>
# every phrase from the step pack or webship-js (the storybook-scenarios skill lists them by area): never invent a step, never name the platform in a step phrase
# a workshop has no accounts: never create one; the suite only reads the workshop, and what a control or a tool changes stays in the browser
# a feature to write or a run to read: the book Automated Functional Testing Recipes first (its README.md, then the matching chapter), from .claude/automated-functional-testing-recipes/ in the project, ~/.claude/automated-functional-testing-recipes/ or https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes

1. bash cmd-tools-testing.sh <site>
   (once: webship-js, the step pack, the address)
2. Open the stories of the area in the Playwright MCP browser, in a tab of your own; note the names of the components, stories and controls, the texts the canvas shows, the counts of the panel's tabs and what the workshop does while a story renders.
3. Write tests/features/<area>.feature from those notes: one scenario per behaviour.
4. bash cmd-tools-storybook-cli.sh <site> --index
5. bash cmd-tools-testing.sh <site> --dry-run --path tests/features/<area>.feature
6. bash cmd-tools-testing.sh <site> --run --path tests/features/<area>.feature
7. Run it a second time, then bash cmd-tools-storybook-cli.sh <site> --index again: it must pass again, and the index must match step 4.

If a scenario fails, read its message and its screenshot, look at the story again in the browser, then fix the scenario, not the step pack.
When the feature is green twice: the scenarios, the steps, and anything the workshop did that surprised you.
"""
```
