Feature: The Webform plugin on the dashboard
  Once the plugin is activated and installed, the sites folders offer the Webform builder next to the core's
  Drupal builders, each AI folder lists the items of its kind the plugin ships, and the Settings page lists the
  plugin with its own page.

  # Settings lists every plugin that was added; the package and what the plugin ships are on its own page.
  Scenario: Settings lists the plugin, and its own page names its package and what it ships
    Given I am on "/settings"
     Then I should see "Webform"
     When I go to "/settings/plugin/webform"
     Then I should see "@webship.co/workspace-webform"
      And I should see "cmd-webform-project.sh"
      And I should see "webform-site-builder"

  Scenario: A sites folder offers the Webform builder next to the core's Drupal builders
    Given I am on "/dev"
     Then "option[value='cmd-webform-project.sh']" should be attached
      And "option[value='cmd-drupal11-recommended-project.sh']" should be attached

  # The AI folders are searched by name: with every plugin on, a folder lists more than one page of items.
  Scenario: The AI Agents folder lists the agents the plugin ships
    Given I am on "/ai-agents?q=webform-"
     Then I should see "webform-site-builder"
      And I should see "webform-tester"

  Scenario: The AI Skills folder lists the skill the plugin ships
    Given I am on "/ai-skills?q=webform-scenarios"
     Then I should see "webform-scenarios"

  Scenario: The AI Commands folder lists the command the plugin ships
    Given I am on "/ai-commands?q=webform-test"
     Then I should see "webform-test"

  Scenario: The AI Prompts folder lists the prompts the plugin ships
    Given I am on "/ai-prompts?q=webform-"
     Then I should see "webform-build-and-test"
      And I should see "webform-form-from-a-brief"
