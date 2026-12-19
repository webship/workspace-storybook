#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The name of the project: its folder, its DDEV project and its host name.')
parser.add_argument('-i', '--install',
                    action='store_true',
                    default=False,
                    help='Add the test workshop of the step pack: the components Button, Alert, Badge and Login form with their stories, play functions and docs, and a docs page of its own. Without it the workshop with no components (only its docs page), to add your own to.')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='Accepted for the Build menu: a workshop has no accounts, so nothing is added.')
parser.add_argument('-v', '--storybook-version',
                    default="",
                    help='The release of the tool and its addons, 11.0.7 (the current one) by default; the step pack is proven on 10.6.11 too. Example: --storybook-version 10.6.11')
parser.add_argument('-d', '--dev',
                    action='store_true',
                    default=False,
                    help='Serve the development server (it rebuilds on every change) instead of a static build.')
parser.add_argument('-l', '--launch',
                    action='store_true',
                    default=False,
                    help='Open the workshop in a browser when it is ready.')
ARGEOF
