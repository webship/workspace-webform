#!/usr/bin/env bash

# Webform for the Webship Workspace: build a Drupal site with the Webform module, add its default accounts and
# test forms, and wire its step pack into the testing setup, next to the Drupal one it brings along.
#
# Placed by `plugins.sh --install webform` in core/scripts/plugins/webform/functions/, where bootstrap sources it
# with the core's own functions. Drupal is the core's: the site is made by the core's Drupal builder
# (build_distribution, with the recommended project), then Webform comes from drupal.org with Composer.
# Everything runs in the project's container (DDEV by default: `ddev composer …`, `ddev drush …`), never on the
# host. DDEV writes settings.ddev.php for the database, so nothing here writes database settings.
#
# The runtimes: a site is built on DDEV, or with --runtime on Docker Compose, Podman or Kubernetes, through the
# core's layer (fun-runtime.sh): `ddev <verb>` is DDEV itself on a DDEV project, and on another runtime the layer
# gives the verb its meaning there.
#
# Only the free, open-source module (GPL-2.0-or-later): no add-on that needs an account anywhere.
#
# Four names are the ones the core's tools look for:
#   set_webform_users          the default accounts        (cmd-tools-add-users.sh <project> webform)
#   add_webform_users          create them with Drush      (the same tool, and --add-users of the builder)
#   cancel_webform_users       remove them                 (cmd-tools-cancel-users.sh <project> webform)
#   testing_configure_webform  the step pack in the testing stack (cmd-tools-testing.sh <project>)
# A site is a project of the type `drupal`, which the core gives the Drupal list of accounts. The builder leaves
# the claim of this plugin on the project, by which the core's tools take this plugin's test users for it instead:
# .ddev/config.webform.yaml on DDEV, `platform: webform` in the x-webship block on another runtime.

# The step pack a site is tested with, and the release line it is required at. It brings the Drupal Core step
# pack and the mail catcher's step pack along.
readonly WEBFORM_STEPS_PACKAGE='@webship-js/webform-steps';
readonly WEBFORM_STEPS_VERSION='^2.0.0';

# The permissions the editor's role gets: build forms, and read, change and remove the results of every form.
readonly WEBFORM_EDITOR_PERMISSIONS='access webform overview,create webform,edit own webform,delete own webform,view any webform submission,edit any webform submission,delete any webform submission';

# The default accounts: one per role, the ones a scenario logs in as. Accounts are configuration, created once
# on the site; a test suite never creates or deletes one.
#   administrator  the site's administrator (a second one: the installer's is the workspace account)
#   editor         Content editor, who may also build forms and read the results of every form
#   authenticated  no role: may send a form, never read its results (the refusal)
function set_webform_users() {
  users=(administrator editor authenticated);
  local user ;
  for user in "${users[@]}" ; do
    printf -v "user_${user}_name" '%s' "${user}" ;
    printf -v "user_${user}_mail" '%s' "${user}@example.com" ;
    printf -v "user_${user}_password" '%s' 'dD.123123ddd' ;
  done
  user_administrator_role='administrator' ;
  user_editor_role='content_editor' ;
  user_authenticated_role='_none_' ;
}

# The runtime of the project in this folder, or of a new build (--runtime, else the workspace's setting, else
# DDEV). A core without the runtime layer has DDEV only.
function webform_runtime() {
  if declare -f runtime_of > /dev/null ; then runtime_of ; else echo 'ddev' ; fi
}

# The address of the site in this folder: https://<name>.ddev.site on DDEV, the runtime's address elsewhere.
function webform_url() {
  if declare -f rt_url > /dev/null ; then rt_url ; else echo "https://${PROJECT_NAME}.ddev.site" ; fi
}

# The docroot of a project, from its own container configuration.
function webform_docroot() {
  local project_path="$1" ;
  if [ ! -f "${project_path}/.ddev/config.yaml" ] && [ -f "${project_path}/compose.yaml" ] ; then
    sed -n '/^x-webship:/,/^[^ x]/s/^  docroot:[[:space:]]*//p' "${project_path}/compose.yaml" | head -1 | sed -E 's/^"?([^"]*)"?[[:space:]]*$/\1/' ;
  else
    grep -E '^docroot:' "${project_path}/.ddev/config.yaml" 2>/dev/null | head -1 | sed -E 's/^docroot:[[:space:]]*"?([^"]*)"?[[:space:]]*$/\1/' ;
  fi
}

# Is this folder a site with Webform? A Drupal project with the module in its code base: the claim of this plugin,
# or the module in modules/contrib of a Drupal project.
function webform_is_project() {
  local project_path="$1" docroot ;
  docroot="$(webform_docroot "${project_path}")" ;
  [ -f "${project_path}/${docroot:+${docroot}/}modules/contrib/webform/webform.info.yml" ] || return 1 ;
  [ -f "${project_path}/.ddev/config.webform.yaml" ] && return 0 ;
  if declare -f rt_is_platform > /dev/null ; then
    rt_is_platform "${project_path}" webform && return 0 ;
    rt_is_platform "${project_path}" drupal && return 0 ;
  fi
  grep -qE '^type:[[:space:]]*"?drupal[0-9]*"?[[:space:]]*$' "${project_path}/.ddev/config.yaml" 2>/dev/null ;
}

# Go to the project a tool was asked about, or say why not.
function webform_enter_project() {
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}";
  if [ ! -d "${project_path}" ] ; then
    echo "No project ${PROJECT_NAME} in ${WORKSPACE_ROOT}/${doc_name}." ;
    return 1 ;
  fi
  if ! webform_is_project "${project_path}" ; then
    echo "${doc_name}/${PROJECT_NAME} is not a site with Webform: a Drupal project with the module in modules/contrib/webform." ;
    return 1 ;
  fi
  cd "${project_path}" || return 1 ;
}

# The claim of this plugin on a DDEV project: a DDEV config overlay named after the plugin. The core's tools (the
# Tests menu's "Add the test users", cmd-tools-add-users.sh) take this plugin's list for a project that carries it.
# Its one key is in the environment of the web container from its next start; nothing of the site reads it.
function webform_write_claim() {
  local project_path="$1" ;
  mkdir -p "${project_path}/.ddev" || return 1 ;
  cat > "${project_path}/.ddev/config.webform.yaml" <<'YAMLEOF'
# Written by the Webform plugin of the Webship Workspace (cmd-webform-project.sh).
#
# It is the plugin's claim on this project: the workspace's tools take the test users of the forms
# (cmd-tools-add-users.sh <project> webform) instead of the Drupal list. The key below is in the environment
# of the web container from its next start; nothing of the site reads it.
web_environment:
  - WEBSHIP_WORKSPACE_PLATFORM=webform
YAMLEOF
}

# The test forms the step pack's scenarios name: "Event registration" (required fields, a condition, two email
# handlers, a confirmation message) and "Feedback" (two pages, a preview, a confirmation page), next to the
# "Contact" form the module installs. The YAML files and the importer come with the plugin (the step pack's own);
# a form that is there already is left alone.
function webform_import_sample_forms() {
  local source="${WORKSPACE_SCRIPTS}/plugins/webform" ;
  if [ ! -f "${source}/webform-import.php" ] ; then
    echo "The test forms of the plugin are missing (${source}/webform-import.php): install the plugin again." ;
    return 1 ;
  fi
  mkdir -p webship-test || return 1 ;
  cp "${WORKSPACE_SCRIPTS}/plugins/webform/webform-import.php" webship-test/import.php || return 1 ;
  cp "${WORKSPACE_SCRIPTS}/plugins/webform/webform-form-event_registration.yml" webship-test/event_registration.yml || return 1 ;
  cp "${WORKSPACE_SCRIPTS}/plugins/webform/webform-form-feedback.yml" webship-test/feedback.yml || return 1 ;
  ddev drush php:script webship-test/import.php ;
  local status=$? ;
  rm -rf webship-test ;
  return ${status} ;
}

# Build a site from nothing: the core's Drupal builder makes the site with Webform in it, then the module is set up.
function webform_build() {
  trim_project_name ;
  local base_url runtime ;
  runtime="$(webform_runtime)" ;
  if [ "${RUNTIME:-_none_}" != '_none_' ] && [ "${RUNTIME}" != "${runtime}" ] ; then
    echo "--runtime ${RUNTIME} needs a Webship Workspace with the container runtimes (webship/workspace#694): update the workspace, or build on DDEV." ;
    exit 1 ;
  fi
  if ! declare -f build_distribution > /dev/null ; then
    echo "The Webform plugin builds on the core's Drupal builder (build_distribution), which this workspace lacks: update the workspace." ;
    exit 1 ;
  fi
  if [ "${SAMPLE_FORMS}" == 'yes' ] && [ "${INSTALL}" != 'yes' ] ; then
    echo "--sample-forms needs --install: the test forms go on an installed site." ;
    exit 1 ;
  fi

  # The site, by the core's Drupal builder: the recommended project at the asked core line, Webform required with
  # Composer, and with --install the Standard profile with the workspace account as its administrator. The
  # accounts and the browser come after Webform is set up.
  local add_users="${ADD_USERS}" launch="${LAUNCH}" ;
  distribution_name='drupal' ;
  distribution_title='Drupal' ;
  distribution_webroot='web' ;
  distribution_profile_repo='drupal/core' ;
  distribution_project_template='drupal/recommended-project' ;
  case "${DRUPAL_VERSION}" in
    [0-9]*.[0-9]*) site_version="~${DRUPAL_VERSION}.0" ;;
    [0-9]*) site_version="^${DRUPAL_VERSION}" ;;
    *) site_version="${DRUPAL_VERSION}" ;;
  esac
  [ "${DRUPAL_VERSION%%.*}" == '12' ] && site_php_version='8.5' ;
  PROFILE=(standard) ;
  REQUIRE=("drupal/webform:${WEBFORM_VERSION}") ;
  ENABLE=(webform webform_ui) ;
  ADD_USERS='no' ; LAUNCH='no' ;
  ( build_distribution ) || exit 1 ;
  ADD_USERS="${add_users}" ; LAUNCH="${launch}" ;

  cd "${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}" || exit 1 ;
  [ -f web/modules/contrib/webform/webform.info.yml ] || { echo "Webform is not in the code base: composer could not require drupal/webform:${WEBFORM_VERSION}." ; exit 1 ; } ;
  base_url="$(webform_url)" ;
  # The claim: a file of the container tool's on DDEV, the x-webship block on another runtime.
  if [ "${runtime}" != 'ddev' ] ; then
    rt_claim webform || { echo "The plugin's claim on the project could not be written." ; exit 1 ; } ;
  else
    webform_write_claim "${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}" || { echo "The plugin's claim on the project could not be written." ; exit 1 ; } ;
  fi

  if [ "${INSTALL}" != 'yes' ] ; then
    [ "${ADD_USERS}" == 'yes' ] && echo "--add-users needs --install: there is no site to add accounts to yet." ;
    echo "${doc_name} ${PROJECT_NAME} is ready to install, with Webform in its code base.";
    echo "Go to ${base_url}";
    cd ${WORKSPACE_ROOT}/${doc_name};
    return 0 ;
  fi

  ddev drush pm:install webform webform_ui --yes > /dev/null || { echo "Webform could not be enabled." ; exit 1 ; } ;
  # The address the forms send from, and the site's own: an address of the site, never one of the workspace owner.
  ddev drush config:set system.site mail "administrator@example.com" --yes > /dev/null ;

  if [ "${ADD_USERS}" == 'yes' ] ; then
    set_webform_users ;
    add_webform_users ;
    cd ${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME} || exit 1 ;
  fi

  if [ "${SAMPLE_FORMS}" == 'yes' ] ; then
    webform_import_sample_forms || { echo "The test forms could not be made." ; exit 1 ; } ;
  fi

  ddev drush cache:rebuild > /dev/null 2>&1 ;
  echo "${doc_name} ${PROJECT_NAME} has been installed: Drupal $(ddev drush status --field=drupal-version 2>/dev/null), Webform $(ddev drush pm:list --filter=webform --field=version --status=enabled 2>/dev/null | head -1).";
  echo "Go to ${base_url}, the forms at ${base_url}/admin/structure/webform as ${account_name}";

  if [ "${LAUNCH}" == 'yes' ] ; then
    ddev launch /admin/structure/webform ;
  fi

  cd ${WORKSPACE_ROOT}/${doc_name};
}

# Create the default accounts with Drush, with their roles; an account that is already there keeps its password
# and gets its role. The editor's role gets the permissions of the forms. The list is loaded by the caller
# (set_webform_users): the core's add_users, the builder, the testing setup.
function add_webform_users() {
  webform_enter_project || return 1 ;
  local user user_name user_mail user_password user_role ;
  for user in "${users[@]}" ; do
    user_name="user_${user}_name"; user_mail="user_${user}_mail";
    user_password="user_${user}_password"; user_role="user_${user}_role";

    echo " ---------------------------------------------------------------- ";
    echo "      User name: ${!user_name}";
    echo "      User mail: ${!user_mail}";
    echo "  User password: ${!user_password}";
    echo "      User role: ${!user_role}";
    echo " ================================================================= ";

    if ddev drush user:information "${!user_name}" --field=uid > /dev/null 2>&1 ; then
      echo "   ${!user_name} is already there." ;
    else
      ddev drush user:create "${!user_name}" --mail="${!user_mail}" --password="${!user_password}" ;
    fi
    if [ "${!user_role}" != '_none_' ] ; then
      ddev drush user:role:add "${!user_role}" "${!user_name}" > /dev/null ;
    fi
  done
  ddev drush role:perm:add content_editor "${WEBFORM_EDITOR_PERMISSIONS}" > /dev/null ;
  cd ${WORKSPACE_ROOT}/${doc_name};
}

# Remove the default accounts. What they made (forms, submissions) goes to the anonymous account, so the test
# forms stay on the site. The site's first account (the installer's) is never removed.
function cancel_webform_users() {
  webform_enter_project || return 1 ;
  local user user_name uid ;
  for user in "${users[@]}" ; do
    user_name="user_${user}_name";
    echo " ---------------------------------------------------------------- ";
    echo "      User name: ${!user_name}";
    echo " ================================================================= ";
    uid="$(ddev drush user:information "${!user_name}" --field=uid 2>/dev/null | tr -dc 0-9)" ;
    if [ -z "${uid}" ] ; then
      echo "   ${!user_name} is not there." ;
    elif [ "${uid}" == '1' ] ; then
      echo "   ${!user_name} is the site's first account: kept." ;
    else
      ddev drush user:cancel "${!user_name}" --cancel-method=user_cancel_reassign --yes ;
    fi
  done
  cd ${WORKSPACE_ROOT}/${doc_name};
}

# The step pack in the testing stack of a site with Webform. The core's testing_configure calls this in the
# project folder once webship-js is scaffolded and before the dependencies are installed; for a project that is
# not such a site it changes nothing.
#
# It adds the pack to package.json and its step definitions to cucumber.js (the pack loads the Drupal Core pack
# and the mail catcher's pack itself), the tags that keep its assertions that must fail out of a normal run, the
# site's handles in the users registry, the address of the project's mail catcher, and a first feature for the
# site when the project has none. Every part is skipped when it is already there, so a second run adds what the
# first missed and never resets a suite.
function testing_configure_webform() {
  local project_path="$1";
  webform_is_project "${project_path}" || return 0 ;
  if [ ! -f "${project_path}/cucumber.js" ] || [ ! -f "${project_path}/package.json" ] ; then
    echo "  Webform: cucumber.js is not here yet — run the testing setup again once webship-js is scaffolded." ;
    return 1 ;
  fi

  echo "Adding the Webform step pack (${WEBFORM_STEPS_PACKAGE} ${WEBFORM_STEPS_VERSION}).";
  set_webform_users ;
  local registry="" user user_name user_mail user_password handle ;
  for user in "${users[@]}" ; do
    user_name="user_${user}_name"; user_mail="user_${user}_mail"; user_password="user_${user}_password";
    # The pack's features call the administrator "admin", as the Drupal Core pack's do.
    handle="${user}" ; [ "${user}" == 'administrator' ] && handle="admin" ;
    registry="${registry}${handle}|${!user_name}|${!user_password}|${!user_mail}"$'\n' ;
  done

  python3 - "${project_path}" "${WEBFORM_STEPS_PACKAGE}" "${WEBFORM_STEPS_VERSION}" 'DRUPAL' "${registry}" <<'PYEOF' || return 1
import json, re, sys

project, pack, version, prefix, registry = sys.argv[1:6]

# package.json: the pack as a dev dependency, at the release line this plugin was proven on.
pkg_file = project + '/package.json'
pkg = json.load(open(pkg_file))
if pack not in pkg.get('dependencies', {}) and pack not in pkg.get('devDependencies', {}):
    pkg.setdefault('devDependencies', {})[pack] = version
    open(pkg_file, 'w').write(json.dumps(pkg, indent=2) + '\n')
    print('  package.json: %s %s' % (pack, version))

cucumber_file = project + '/cucumber.js'
src = open(cucumber_file).read()
before = src

# The pack's step definitions, after webship-js's own (and the Drupal Core pack's, if the project lists it).
if ('node_modules/%s/' % pack) not in src:
    line = "'node_modules/%s/tests/step-definitions/**/*.js'," % pack
    anchor = re.search(r"^([ \t]*)'node_modules/@webship-js/drupal-core-steps/tests/step-definitions/[^']*',.*$", src, re.M) \
        or re.search(r"^([ \t]*)'node_modules/webship-js/tests/step-definitions/[^']*',.*$", src, re.M)
    opening = re.search(r"^([ \t]*)require:[ \t]*\[[ \t]*$", src, re.M)
    if anchor:
        src = src[:anchor.end()] + '\n' + anchor.group(1) + line + src[anchor.end():]
    elif opening:
        src = src[:opening.end()] + '\n' + opening.group(1) + '  ' + line + src[opening.end():]
    else:
        sys.exit("  cucumber.js has no require list this can add to. Add this line to it:\n    " + line)
    print('  cucumber.js: the step definitions of %s' % pack)

# The pack's assertions that must fail are no part of a normal run.
if not re.search(r"^[ \t]*tags:", src, re.M):
    default = re.search(r"^([ \t]*)default:[ \t]*\{[ \t]*$", src, re.M)
    if default:
        pad = default.group(1) + '  '
        src = src[:default.end()] + '\n' + pad + "// Work in progress and the assertions that must fail (@must-fail) stay out of a normal run.\n" \
            + pad + "tags: process.env.CUCUMBER_TAGS || 'not @wip and not @must-fail'," + src[default.end():]
        print('  cucumber.js: the tags that keep the assertions that must fail out of a normal run')

world = re.search(r"^([ \t]*)worldParameters:[ \t]*\{[ \t]*$", src, re.M)
if not world:
    sys.exit("  cucumber.js has no worldParameters block to add the users registry to.")
pad = world.group(1) + '  '

# The project's mail catcher: a DDEV project serves it at port 8026 of the site.
if not re.search(r"^[ \t]*mail:[ \t]*\{", src, re.M):
    block = pad + "// The project's mail catcher (Mailpit, at port 8026 of the site on DDEV), where the mail steps read what the forms send.\n" \
        + pad + "mail: { url: process.env.MAIL_URL || `${(process.env.LAUNCH_URL || process.env.DDEV_PRIMARY_URL || '').replace(/\\/+$/, '')}:8026`, wait: 20 },"
    src = src[:world.end()] + '\n' + block + src[world.end():]
    print('  cucumber.js: the address of the mail catcher')
    world = re.search(r"^([ \t]*)worldParameters:[ \t]*\{[ \t]*$", src, re.M)

rows = [r.split('|') for r in registry.splitlines() if r.strip()]
entry = lambda handle, name, password, mail: "%s: { username: process.env.%s_%s_USER || '%s', password: process.env.%s_%s_PASS || '%s', email: '%s' }," % (
    handle, prefix, handle.upper(), name, prefix, handle.upper(), password, mail)
users = re.search(r"^([ \t]*)users:[ \t]*\{[ \t]*$", src, re.M)
if users:
    # A registry the project has already: the site's handles it does not have go in at its start.
    missing = [r for r in rows if not re.search(r"^[ \t]*%s:[ \t]*\{" % re.escape(r[0]), src, re.M)]
    if missing:
        inner = users.group(1) + '  '
        src = src[:users.end()] + '\n' + '\n'.join(inner + entry(*r) for r in missing) + src[users.end():]
        print('  cucumber.js: the site\'s accounts in the users registry (%s)' % ', '.join(r[0] for r in missing))
else:
    block = [
        pad + "// The users registry: a handle a scenario reads, mapped to an account of this site (the default",
        pad + "// accounts: cmd-tools-add-users.sh <project> webform). Override one with %s_<HANDLE>_USER and %s_<HANDLE>_PASS." % (prefix, prefix),
        pad + "users: {",
    ] + [pad + '  ' + entry(*r) for r in rows] + [pad + "},"]
    src = src[:world.end()] + '\n' + '\n'.join(block) + src[world.end():]
    print('  cucumber.js: the users registry (%s)' % ', '.join(r[0] for r in rows))

if src != before:
    open(cucumber_file, 'w').write(src)
PYEOF

  # A first feature for the site, when the project has none: a form sent as a visitor, its results as the editor,
  # the refusal of an account without a role.
  local feature="${WORKSPACE_SCRIPTS}/plugins/webform/site.feature" ;
  if [ -f "${feature}" ] && [ ! -f "${project_path}/tests/features/webform-site.feature" ] ; then
    mkdir -p "${project_path}/tests/features" && cp "${feature}" "${project_path}/tests/features/webform-site.feature" \
      && echo "  tests/features/webform-site.feature: a first feature for the site" ;
  fi

  # The scenarios log in as the default accounts: make sure an installed site has them.
  if ddev drush status --field=bootstrap 2>/dev/null | grep -q Successful ; then
    ( add_webform_users > /dev/null ) && echo "  the site's default accounts are on the site (${users[*]})" ;
  fi
}
