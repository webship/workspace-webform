Build a form from a short brief in the form builder, as a scenario, and prove what a visitor and the team see.

The launch command below is for Claude Code, the default; the text between the triple quotes can be given to another AI CLI as it is.

```
claude --permission-mode bypassPermissions """
Write the scenario of a form built from a brief on this site, from a new form in the form builder to the results and the email, and run it
# ~/workspace/<dev|test|sandboxes|demos>/<site> · container-based (DDEV by default) · built with cmd-webform-project.sh --install --add-users --sample-forms · the testing stack from cmd-tools-testing.sh
# look at the form builder first: in the Playwright MCP browser, in a tab of your own, build the form by hand once before you write a step
# a feature to write or a run to read: the book Automated Functional Testing Recipes first (its README.md, then the matching chapter), from .claude/automated-functional-testing-recipes/ in the project, ~/.claude/automated-functional-testing-recipes/ or https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes

The brief: <a form "Suite <what>" with <the fields: a required text field, an email field, radios with their options, a field shown only after one answer, ...>,
a confirmation message, and an email to <a team address @example.com> after each send>.

Write it in tests/features/<name>.feature from the steps of @webship-js/webform-steps and the packs it brings:
Given I am a logged in user with the "editor" user, When I make a new form titled "Suite <what>",
When I add a required "Text field" element titled "<label>", When I add a "Radios" element titled "<label>" with the options "<a, b>",
When I show the "<label>" element only when "<label>" is "<option>", When I set the confirmation of the "Suite <what>" form to the message "<text>",
When I add an email handler to the "Suite <what>" form sending to "<address>" with the subject "<subject>";
then as a visitor: When I open the "Suite <what>" form, fill it in, When I send the form, Then the form should confirm "<text>";
then as the editor: Then the results of the "Suite <what>" form should list 1 submission, Then an email to "<address>" with the subject "<subject>" should arrive.
Log in by the handle of the users registry (admin, editor, authenticated):
no password in the feature, no account created by a scenario, no platform name in a step phrase.
The new form and its submissions are removed after it by the pack itself.

Then: bash cmd-tools-testing.sh <site> --dry-run --path tests/features/<name>.feature, and --run the same.
For each failure, look at the form again in the MCP browser before you change the scenario.
Report the feature, the counts that passed, and anything the site did that you did not expect.
"""
```
