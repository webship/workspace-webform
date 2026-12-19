@webform
Feature: A site with forms
  The first feature of a site built with cmd-webform-project.sh --install --add-users --sample-forms: a form a
  visitor sends, what the team reads afterwards, and the account that may not read the results.

  @critical
  Scenario: A visitor sends the registration form and gets the confirmation and the email
    Given I am not logged in
    When I open the "Event registration" form
    Then the "Full name" field should be required
    And the "Dietary needs" field should be hidden
    When I fill in "Full name" with "Ada Lovelace"
    And I fill in "Email address" with "ada@example.org"
    And I choose the radio button "In person"
    Then the "Dietary needs" field should be shown
    When I send the form
    Then the form should confirm "Thank you for registering, Ada Lovelace."
    And an email to "ada@example.org" with the subject "Your registration for the Webship testing day" should arrive

  Scenario: The editor reads the results of the form
    Given I am a logged in user with the "editor" user
    Then the results of the "Event registration" form should list 0 submissions
    And the "Event registration" form should have the handler "Confirmation email"

  Scenario: An account without a role may not read the results
    Given I am a logged in user with the "authenticated" user
    Then I should not be able to read the results of the "Event registration" form
