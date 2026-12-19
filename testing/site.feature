Feature: The workshop answers, its sidebar lists the components, and its stories render
  As the owner of the component workshop
  I want the sidebar, a story, a control and every story to work
  So that a build that came out broken is caught before anything else is tested

  # Placed by the workspace's testing setup as a starting point: it is yours to change.
  # A workshop has no accounts: a scenario opens it, or one of its stories. It passes on a workshop built with
  # --install (the test workshop of the step pack); for your own components, change the titles, stories and args.

  @critical
  Scenario: The workshop answers with its sidebar and its first page
    Given I open the component workshop
    Then the sidebar should list "Button" under "Components"
    And the sidebar should list "Login form" under "Forms"
    And the canvas should show no error

  Scenario: A story opens from the sidebar and renders in the canvas
    Given I open the component workshop
    When I select the story "Primary" of "Components/Button" in the sidebar
    Then the story "Primary" of "Components/Button" should be open
    And the canvas should have the button "Save changes"

  Scenario: A control changes the story
    Given I open the story "Primary" of "Components/Button"
    When I set the control "label" to "Publish now"
    Then the canvas should show "Publish now"
    And the address should keep the arg "label" as "Publish now"
    When I reset the controls
    Then the canvas should show "Save changes"

  Scenario: The play function of a story passes, and its accessibility checks run
    Given I open the story "Signed In" of "Login form"
    Then the interactions should pass
    And the canvas should show "Welcome, editor."
    And the accessibility checks should find 0 violations

  Scenario: The docs page of a component documents its props
    Given I open the docs page of "Button"
    Then the docs page should have the title "Button"
    And the args table should list "label, variant, size, disabled, onClick"

  Scenario: Every story renders
    Then every story should render without an error
