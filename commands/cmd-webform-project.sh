#!/usr/bin/env bash

# workspace-name: Webform (forms on Drupal)

# Installed by the Webform plugin (plugins.sh --install webform); __WORKSPACE__ is the workspace it was installed into.
#
# Build a Drupal site with the Webform module in a container: on DDEV (the default) at https://<name>.ddev.site, and
# with --runtime docker, podman or kubernetes on that runtime, at the address the build prints. The core's Drupal
# builder makes the site (the recommended project, Drupal ~11.5.0 or the line --drupal-version names) with Webform
# required from drupal.org. With --install the Standard profile is installed and Webform and its UI enabled; with
# --add-users the default accounts; with --sample-forms the test forms the step pack's scenarios name. The forms'
# mail goes to the project's mail catcher. The module's Drush commands run in the container:
# cd <name> && ddev drush webform:export event_registration.

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

# Set the versions: of Webform (--version) and of Drupal core (--drupal-version).
site_version="^6.3";
drupal_version="11.5";

# Distribution.
distribution_name="webform";
distribution_title="Webform";
distribution_webroot="web";

ARGPARSE_DESCRIPTION="Build a Drupal site with ${distribution_title} in __WORKSPACE__"
# The args file comes with the plugin: core/scripts/plugins/webform/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/webform/args/arg-webform.sh || exit 1 ;

shift $#;

webform_build ;
