#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The Storybook project in this workspace.')
parser.add_argument('-n', '--npm',
                    default="_none_",
                    help='npm in the workshop folder of the web container, with its arguments. A value that starts with a dash is joined to the flag with =. Example: --npm "ls storybook"')
parser.add_argument('-b', '--build',
                    action='store_true',
                    default=False,
                    help='Build the workshop again (a static build, unless it serves the development server) and serve it.')
parser.add_argument('-r', '--restart',
                    action='store_true',
                    default=False,
                    help='Start the workshop\'s server again.')
parser.add_argument('--logs',
                    action='store_true',
                    default=False,
                    help='Show the end of the web container\'s log.')
parser.add_argument('--index',
                    action='store_true',
                    default=False,
                    help='List the story index (each story and docs page, and the total), to compare test runs.')
ARGEOF
