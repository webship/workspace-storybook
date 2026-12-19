#!/usr/bin/env bash

# Installed by the Storybook plugin (plugins.sh --install storybook); __WORKSPACE__ is the workspace it was installed into.
#
# The tools of a Storybook workshop of this workspace, in its container: what the workshop is, npm in its folder, a new
# build, a restart, the log, and its story index.

# Bootstrap.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

distribution_name="storybook";

ARGPARSE_DESCRIPTION="The tools of a Storybook workshop of __WORKSPACE__: status, npm, the build, the log, the story index"
source ${WORKSPACE_SCRIPTS}/plugins/storybook/args/arg-storybook-cli.sh || exit 1 ;

shift $#;

storybook_cli_tool ;
