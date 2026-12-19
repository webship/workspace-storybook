#!/usr/bin/env bash

# workspace-name: Storybook (a component workshop, with the test workshop)

# Installed by the Storybook plugin (plugins.sh --install storybook); __WORKSPACE__ is the workspace it was installed into.
#
# Build a component workshop of Storybook in containers: the tool and its docs and accessibility addons at a pinned
# release, components on React with Vite, in a generic project at https://<name>.ddev.site, built as a static build and
# served (or the development server with --dev). With --install the test workshop of the step pack (four components with
# their stories, play functions and docs). A workshop has no accounts.

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

# Distribution.
distribution_name="storybook";
distribution_title="Storybook";
distribution_webroot="";

ARGPARSE_DESCRIPTION="Build a ${distribution_title} project in __WORKSPACE__"
# The args file comes with the plugin: core/scripts/plugins/storybook/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/storybook/args/arg-storybook.sh || exit 1 ;

shift $#;

storybook_build ;
