#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The name of the project: its folder, and its name on the container runtime (on DDEV its host name too).')
parser.add_argument('--runtime',
                    dest='RUNTIME',
                    default="_none_",
                    choices=['ddev', 'docker', 'podman', 'kubernetes'],
                    help='The container runtime to build on: ddev (the default, or container.runtime of settings.yml), docker (Docker Compose), podman or kubernetes.')
parser.add_argument('-v', '--version',
                    dest='WEBFORM_VERSION',
                    default="${site_version}",
                    help='The Webform release to require from drupal.org, a Composer constraint. Example: --version 6.3.2 [default %(default)s]')
parser.add_argument('-c', '--drupal-version',
                    default="${drupal_version}",
                    help='The Drupal core line of the recommended project: 11.5, 11.4, 11, or a Composer constraint. Example: --drupal-version 11.4 [default %(default)s]')
parser.add_argument('-i', '--install',
                    action='store_true',
                    default=False,
                    help='Install Drupal (the Standard profile) with the workspace account as the administrator, and enable Webform and its UI.')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='With --install, add the default accounts: administrator, editor and authenticated, the ones the test scenarios log in as.')
parser.add_argument('-s', '--sample-forms',
                    action='store_true',
                    default=False,
                    help='With --install, make the test forms the step pack names: "Event registration" and "Feedback", next to the "Contact" form of the module.')
parser.add_argument('-l', '--launch',
                    action='store_true',
                    default=False,
                    help='Open the forms of the site in a browser when it is ready.')
parser.add_argument('--php-version',
                    default="",
                    choices=['8.5', '8.4', '8.3'],
                    help='PHP version for the project container; empty means the builder default (8.5 for Drupal 12, else the container tool\'s). Example: --php-version 8.4')
ARGEOF
