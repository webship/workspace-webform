---
name: webform-scenarios
description: Write and run webship-js scenarios for a Drupal site with the Webform module in the Webship Workspace with the Webform step pack (`@webship-js/webform-steps`, which brings the Drupal Core and the mail catcher step packs along) — the phrases of the packs by area (the form builder, the form a visitor sends, conditions, pages and preview, validation messages, the confirmation, the results and their download, the email handlers and their mail), the handles of the users registry, and the workspace command that runs them in the site's container. Use when asked to "write a scenario for a form", "test the registration form", "which step is there for the results download", "check the email a form sends", or when a `.feature` file of such a site is being written or fixed.
argument-hint: '<site> [what to cover]'
---

# webform-scenarios

Scenarios for a Drupal site with the Webform module in a Webship Workspace (`~/workspace`, container-based, DDEV
by default), written from the steps of [`@webship-js/webform-steps`](https://github.com/webship/webform-steps), of
the two packs it brings along and of [webship-js](https://github.com/webship/webship-js) itself, and run in the
site's container by the workspace's own command. It comes with the Webform plugin (`@webship.co/workspace-webform`),
like the builder (`cmd-webform-project.sh`) and the agents `webform-site-builder` and `webform-tester`.

## Where everything is

| What | Where |
| --- | --- |
| The site | `~/workspace/<folder>/<site>`, at `https://<site>.ddev.site`, its mail catcher at port 8026 (`<folder>` is a sites folder: `dev`, `test`, `sandboxes`, `demos`) |
| The suite's configuration | `<site>/cucumber.js`: the step definitions it loads, the users registry (`worldParameters.users`), the mail catcher (`worldParameters.mail`) |
| The features | `<site>/tests/features/*.feature` (`webform-site.feature` is the first one the setup wrote) |
| The forms' steps | `<site>/node_modules/@webship-js/webform-steps/tests/step-definitions/*.steps.js` |
| The login and the site | `<site>/node_modules/@webship-js/drupal-core-steps/tests/step-definitions/*.steps.js` |
| The mail | `<site>/node_modules/@webship-js/mailpit-steps/tests/step-definitions/*.steps.js` |
| The test forms | built by `cmd-webform-project.sh <site> --install --add-users --sample-forms`: "Event registration" and "Feedback", next to the module's "Contact" |

## The order of work

1. Set the stack up once: `bash cmd-tools-testing.sh <site>` (webship-js, the pack, the users registry with the
   site's handles, the mail catcher, `tests/features/webform-site.feature`).
2. Read the steps installed in the project (`grep -n "^\(Given\|When\|Then\)"` on the step files above).
3. Look at the form in the Playwright MCP browser, in a tab of your own, before you write a step.
4. Write the feature; then `--dry-run` and `--run` it with `cmd-tools-testing.sh` (below).

## The phrases, by area

| Area | Phrases |
| --- | --- |
| Log in | `Given I am not logged in`, `Given I am a logged in user with the "editor" user` |
| Open a form | `When I open the "Event registration" form`, `Given I am on the "Feedback" form` |
| Fields | `When I fill in "Full name" with "Ada Lovelace"`, `When I choose the radio button "In person"`, `When I select "Testing" from "Track"`, `When I check "Workshop"` (webship-js) |
| Required and conditions | `Then the "Full name" field should be required`, `Then the "Dietary needs" field should be shown` / `hidden` |
| Send | `When I send the form`, `Then the form should not have been sent`, `Then the "Full name" field should show the error "Full name field is required."`, `Then the "Track" field should not show an error` |
| Pages and preview | `When I go to the next page of the form`, `When I go to the preview of the form`, `Then the form should be on the "Your comments" page`, `Then the preview should show "Comments" as "A good day."` |
| Confirmation | `Then the form should confirm "Thank you for registering, Ada Lovelace."`, `Then I should be on the confirmation page "Thank you for your feedback"` |
| Results | `Then the results of the "Event registration" form should list 1 submission`, `When I open the newest submission of the "Event registration" form`, `Then the submission should show "Full name" as "Ada Lovelace"`, `When I delete the newest submission of the "Event registration" form` |
| Download | `When I download the results of the "Event registration" form`, `Then the downloaded results should hold 1 submission`, `Then the downloaded results should contain "ada@example.org" in the column "Email address"` |
| Access | `Then I should not be able to read the results of the "Event registration" form` |
| Form builder | `When I make a new form titled "Suite survey"`, `When I add a required "Email" element titled "Your email"`, `When I add a "Radios" element titled "Attending as" with the options "Business, Private"`, `When I show the "Company" element only when "Attending as" is "Business"`, `When I make the "Your name" element required`, `Then the form should have the elements "Your name, Your email"` |
| Settings and handlers | `When I set the confirmation of the "Suite survey" form to the message "Thanks."`, `When I add an email handler to the "Suite survey" form sending to "team@example.com" with the subject "New answer"`, `Then the "Event registration" form should have the handler "Confirmation email"` |
| Mail | `Then an email to "ada@example.org" with the subject "Your registration for the Webship testing day" should arrive`, `When I open the newest email to "ada@example.org"`, `Then the email body should contain "Hello Ada Lovelace"` (the mail catcher's pack) |

Three whole features that pass on a site built with `--sample-forms`: [`examples/send-a-form.feature`](examples/send-a-form.feature),
[`examples/results.feature`](examples/results.feature) and [`examples/build-a-form.feature`](examples/build-a-form.feature).

## Run them

```bash
cd ~/workspace/<folder>
bash cmd-tools-testing.sh <site> --dry-run --path tests/features/<name>.feature
bash cmd-tools-testing.sh <site> --run --path tests/features/<name>.feature
bash cmd-tools-testing.sh <site> --run --tags "@critical"
```

## Traps found on a real site

- **The browser refuses first.** On a form with the browser's own check (the default), an empty required field is
  refused before anything is sent, in the browser's words; the error step reads them. The site's own messages come
  on a form with "Disable client-side validation" ("Event registration"), or on a value the browser lets through.
- **Change new forms, not the test forms.** `When I make a new form titled "Suite <x>"` makes a form that is
  removed after the scenario.
- **Submissions are removed after each scenario**, only the ones it sent; count results within one scenario.
- **A condition's value** is the option's text in the condition builder ("In person"), as a person picks it.
- **The buttons of a form** are a row of its Build page but not an element: `the form should have the elements`
  leaves them out.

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
- **For forms.** Start with `ch06-form-testing-recipes.md` (fields, validation, sending), `ch07-waiting-dynamic-content.md`
  (conditions and AJAX), `ch40-downloads-video.md` (the results download) and `ch10-authentication-authorization.md`
  (who may read the results).
