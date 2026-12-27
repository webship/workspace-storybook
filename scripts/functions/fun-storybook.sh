#!/usr/bin/env bash

# Storybook for the Webship Workspace: make a component workshop in containers (the tool and its
# docs and accessibility addons at a pinned release, components on React with Vite), add the test
# workshop of the step pack (its components, stories, play functions and docs), build it as a static
# build and serve it (or serve the development server), run npm on it, and wire its step pack into
# the testing setup.
#
# Placed by `plugins.sh --install storybook` in core/scripts/plugins/storybook/functions/, where
# bootstrap sources it after the core's own functions. Everything runs in the project's container
# (DDEV by default), never on the host: the workshop is the project folder (package.json,
# .storybook/, src/), its static build in storybook-static/, and the web container serves it as a
# daemon. The router sends the project's address to it.
#
# DDEV has no project type for Storybook, so a Storybook project is recognised by a file
# (.ddev/config.storybook.yaml, written by the builder), and four names are the ones the core's
# tools look for:
#   set_storybook_users          an empty list: a workshop has no accounts  (cmd-tools-add-users.sh <project> storybook)
#   add_storybook_users          says so, and adds nothing                  (the same tool)
#   cancel_storybook_users       says so, and removes nothing               (cmd-tools-cancel-users.sh <project> storybook)
#   testing_configure_storybook  the step pack in the testing stack         (cmd-tools-testing.sh <project>)

# The step pack a workshop is tested with, the release line it is required at, and where the test
# workshop comes from: the pack's site/ folder, from npm, or from the tarball or folder
# STORYBOOK_STEPS_SOURCE names.
readonly STORYBOOK_STEPS_PACKAGE='@webship-js/storybook-steps';
readonly STORYBOOK_STEPS_VERSION='^2.0.0';

# The release of the tool a workshop is made with (the release the step pack was proven on).
readonly STORYBOOK_DEFAULT_RELEASE='11.0.7';

# The port the workshop's server listens on in the web container.
readonly STORYBOOK_PORT='6006';

# A workshop has no accounts: nobody signs in. The list is empty, so the core's tools find the
# plugin's list and add or remove nothing.
function set_storybook_users() {
  users=();
}

# Is this folder a Storybook project? The builder leaves .ddev/config.storybook.yaml in it.
function storybook_is_project() {
  [ -f "${1}/.ddev/config.storybook.yaml" ] ;
}

# Was the test workshop of the step pack added (--install)? It brings its Button stories.
function storybook_is_installed() {
  [ -f "${1}/src/components/Button.stories.tsx" ] ;
}

# Static build or development server: what the builder wrote into the serve script.
function storybook_mode() {
  sed -n 's/^STORYBOOK_MODE=\(.*\)$/\1/p' "${1}/.ddev/storybook-serve.sh" 2>/dev/null | head -n 1 ;
}

# Go to the project a tool was asked about, or say why not.
function storybook_enter_project() {
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}";
  if [ ! -d "${project_path}" ] ; then
    echo "No project ${PROJECT_NAME} in ${WORKSPACE_ROOT}/${doc_name}." ;
    return 1 ;
  fi
  if ! storybook_is_project "${project_path}" ; then
    echo "${doc_name}/${PROJECT_NAME} is not a Storybook project (it has no .ddev/config.storybook.yaml)." ;
    return 1 ;
  fi
  cd "${project_path}" || return 1 ;
}

# What the container tool is told about the workshop: the router sends the project's address to the
# workshop's server on port 6006, which the web container runs as a daemon. The web container is
# capped at 1 GB (the static build needs about 400 MB).
function storybook_write_ddev_config() {
  local project_path="$1" release="$2" mode="$3";
  mkdir -p "${project_path}/.ddev" || return 1 ;
  cat > "${project_path}/.ddev/config.storybook.yaml" <<YAMLEOF
# Storybook in this project. Written by the Storybook builder of the workspace; build again rather
# than editing by hand. The web container serves no files of its own: the router sends ports 80 and
# 443 of the project's address to the workshop's server on port ${STORYBOOK_PORT}, which the web
# container runs as a daemon.
web_extra_exposed_ports:
  - name: workshop
    container_port: ${STORYBOOK_PORT}
    http_port: 80
    https_port: 443
web_extra_daemons:
  - name: workshop
    command: "bash /var/www/html/.ddev/storybook-serve.sh"
    directory: /var/www/html
web_environment:
  - STORYBOOK_RELEASE=${release}
  - STORYBOOK_DISABLE_TELEMETRY=1
YAMLEOF
  cat > "${project_path}/.ddev/docker-compose.storybook-memory.yaml" <<'YAMLEOF'
# A memory cap, so a build on a shared machine never takes more than its share.
# Written by the Storybook builder of the workspace.
services:
  web:
    mem_limit: 1g
YAMLEOF
  cat > "${project_path}/.ddev/storybook-serve.sh" <<SHEOF
#!/usr/bin/env bash
# Serves the workshop on port ${STORYBOOK_PORT}: its static build (storybook-static/) with the small
# static server of the step pack, or the development server. Before the tool or the build is there
# it stops at once: the builder starts it again when they are. Written by the Storybook builder of
# the workspace.
STORYBOOK_MODE=${mode}
cd /var/www/html && [ -x node_modules/.bin/storybook ] || exit 1
if [ "\${STORYBOOK_MODE}" = dev ]; then
  exec node_modules/.bin/storybook dev --port ${STORYBOOK_PORT} --host 0.0.0.0 --no-open --ci --disable-telemetry
fi
[ -f storybook-static/index.html ] && [ -f serve.mjs ] || exit 1
export PORT=${STORYBOOK_PORT} HOST=0.0.0.0 ROOT=/var/www/html/storybook-static
exec node serve.mjs
SHEOF
  chmod +x "${project_path}/.ddev/storybook-serve.sh" ;
}

# A command in the web container, with stdin closed: an open stdin pipe keeps some tools waiting for
# input when a builder runs in the background.
function storybook_exec() {
  ddev exec "$*" < /dev/null ;
}

# The release of the tool in the project.
function storybook_release() {
  storybook_exec "node -p \"require('/var/www/html/node_modules/storybook/package.json').version\"" 2>/dev/null | tr -d '\r' ;
}

# Start the workshop's server again.
function storybook_restart() {
  ddev exec "supervisorctl restart webextradaemons:workshop >/dev/null 2>&1; true" < /dev/null ;
}

# Wait until the workshop answers its story index on its own port: curl asks again every two seconds
# until it answers, for up to plugin_storybook_wait seconds (core/config/plugin.storybook.settings.yml,
# 240 by default).
function storybook_wait() {
  local limit="${plugin_storybook_wait:-240}" ;
  [[ "${limit}" =~ ^[1-9][0-9]*$ ]] || limit=240 ;
  if ddev exec "curl -fsS -o /dev/null --retry ${limit} --retry-delay 2 --retry-all-errors --retry-max-time ${limit} --max-time 10 http://127.0.0.1:${STORYBOOK_PORT}/index.json" < /dev/null > /dev/null 2>&1 ; then
    return 0 ;
  fi
  echo "The workshop did not answer within ${limit} s; the last lines of the web container:" ;
  ddev logs -s web --tail 40 < /dev/null 2>&1 | tail -40 ;
  return 1 ;
}

# The test workshop of the step pack (its site/ folder) into .webship-test-workshop/ of the project:
# from the tarball or folder STORYBOOK_STEPS_SOURCE names, else from npm at the release line of this
# plugin (npm runs in the web container).
function storybook_fetch_test_workshop() {
  local project_path="$1" dir="$1/.webship-test-workshop" ;
  rm -rf "${dir}" && mkdir -p "${dir}" || return 1 ;
  if [ -n "${STORYBOOK_STEPS_SOURCE:-}" ] && [ -d "${STORYBOOK_STEPS_SOURCE}/site" ] ; then
    tar -C "${STORYBOOK_STEPS_SOURCE}/site" --exclude=./node_modules --exclude=./storybook-static -cf - . | tar -xf - -C "${dir}" || return 1 ;
  elif [ -n "${STORYBOOK_STEPS_SOURCE:-}" ] && [ -f "${STORYBOOK_STEPS_SOURCE}" ] ; then
    tar -xzf "${STORYBOOK_STEPS_SOURCE}" -C "${dir}" --strip-components=2 package/site || return 1 ;
  else
    ddev exec "cd /tmp && rm -f webship-js-storybook-steps-*.tgz && npm pack --silent '${STORYBOOK_STEPS_PACKAGE}@${STORYBOOK_STEPS_VERSION}' > /dev/null && tar -xzf webship-js-storybook-steps-*.tgz -C /var/www/html/.webship-test-workshop --strip-components=2 package/site && rm -f webship-js-storybook-steps-*.tgz" < /dev/null || return 1 ;
  fi
  [ -f "${dir}/.storybook/main.ts" ] && [ -f "${dir}/serve.mjs" ] || { echo "The test workshop of ${STORYBOOK_STEPS_PACKAGE} has no .storybook/main.ts or serve.mjs." ; return 1 ; } ;
}

# Put the workshop in the project: the test workshop of the step pack, with its components (--install),
# or the same configuration with no components of its own (only its docs page), and the tool and its
# addons pinned to the release asked for.
function storybook_add_workshop() {
  local project_path="$1" release="$2" install="$3" ;
  storybook_fetch_test_workshop "${project_path}" || { echo "The test workshop could not be fetched from ${STORYBOOK_STEPS_PACKAGE}." ; return 1 ; } ;
  rm -rf "${project_path}/.storybook" "${project_path}/src" ;
  cp -a "${project_path}/.webship-test-workshop/." "${project_path}/" || return 1 ;
  rm -rf "${project_path}/.webship-test-workshop" ;
  if [ "${install}" != 'yes' ] ; then
    # The tool as it comes: no components, only the docs page, to add components of your own to.
    find "${project_path}/src/components" -name '*.tsx' -delete ;
  fi
  python3 - "${project_path}/package.json" "${release}" <<'PYEOF' || return 1
import json, os, sys
path, release = sys.argv[1:3]
pkg = json.load(open(path))
changed = False
for name in list(pkg.get('devDependencies', {})):
    if (name == 'storybook' or name.startswith('@storybook/')) and pkg['devDependencies'][name] != release:
        pkg['devDependencies'][name] = release
        changed = True
json.dump(pkg, open(path, 'w'), indent=2)
open(path, 'a').write('\n')
# The lock file holds the step pack's release: another release resolves afresh.
if changed and os.path.exists(os.path.join(os.path.dirname(path), 'package-lock.json')):
    os.remove(os.path.join(os.path.dirname(path), 'package-lock.json'))
PYEOF
}

# Build the workshop (a static build, unless it serves the development server) and serve it.
function storybook_build_and_serve() {
  local mode ;
  mode="$(storybook_mode .)" ;
  if [ "${mode}" != 'dev' ] ; then
    echo "Building the workshop (a static build)." ;
    storybook_exec 'cd /var/www/html && rm -rf storybook-static && npx storybook build --output-dir storybook-static --quiet --disable-telemetry' \
      || { echo "The static build failed." ; return 1 ; } ;
  fi
  storybook_restart ;
  storybook_wait ;
}

# Build a workshop from nothing: the container, the workshop with the tool at a pinned release, with
# --install the test workshop of the step pack, built as a static build and served (or served by the
# development server with --dev).
function storybook_build() {
  trim_project_name ;
  local release="${STORYBOOK_VERSION:-${STORYBOOK_DEFAULT_RELEASE}}" mode='static' ;
  [ "${DEV}" == 'yes' ] && mode='dev' ;
  if ! [[ "${release}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] ; then
    echo "--storybook-version takes a release of the tool such as ${STORYBOOK_DEFAULT_RELEASE}, not \"${release}\"." ;
    exit 1 ;
  fi
  if ! [[ "${PROJECT_NAME}" =~ ^[a-z0-9]([a-z0-9-]*[a-z0-9])?$ ]] ; then
    echo "The project name \"${PROJECT_NAME}\" must be small letters, digits and dashes: it is the host name of the workshop." ;
    exit 1 ;
  fi
  [ "${ADD_USERS}" == 'yes' ] && echo "--add-users: a workshop has no accounts; nothing is added." ;
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}" ;

  cd ${WORKSPACE_ROOT}/${doc_name} || exit 1 ;

  storybook_ddev_locked drop_database ;
  rm -rf "${PROJECT_NAME}" ;
  mkdir -p "${PROJECT_NAME}" ;
  cd "${project_path}" || exit 1 ;

  # A generic web server with no database container: the workshop's own server answers.
  storybook_ddev_locked ddev config --project-type=generic --webserver-type=generic --docroot="" --project-name=${PROJECT_NAME} \
    --omit-containers=db --nodejs-version=$(ddev_nodejs_version) < /dev/null || exit 1 ;
  storybook_write_ddev_config "${project_path}" "${release}" "${mode}" || exit 1 ;
  storybook_ddev_locked ddev_up start -y || exit 1 ;

  storybook_add_workshop "${project_path}" "${release}" "${INSTALL}" || exit 1 ;
  echo "Installing the workshop (the tool and its addons at ${release})." ;
  storybook_exec 'cd /var/www/html && npm install --no-audit --no-fund' || { echo "npm could not install the workshop." ; exit 1 ; } ;
  storybook_build_and_serve || exit 1 ;

  if [ "${INSTALL}" == 'yes' ] ; then
    echo "${doc_name} ${PROJECT_NAME} has been built and is served: Storybook $(storybook_release), the test workshop of ${STORYBOOK_STEPS_PACKAGE}, $( [ "${mode}" == dev ] && echo 'the development server' || echo 'a static build')." ;
  else
    echo "${doc_name} ${PROJECT_NAME} has been built and is served: Storybook $(storybook_release), with no components yet (add yours in src/), $( [ "${mode}" == dev ] && echo 'the development server' || echo 'a static build')." ;
  fi
  echo "Go to https://${PROJECT_NAME}.ddev.site" ;

  if [ "${LAUNCH}" == 'yes' ] ; then
    ddev launch ;
  fi

  cd ${WORKSPACE_ROOT}/${doc_name};
}

# A workshop has no accounts: say so, and add nothing.
function add_storybook_users() {
  echo "A Storybook workshop has no accounts: nobody signs in, so there is nothing to add." ;
  return 0 ;
}

# A workshop has no accounts: say so, and remove nothing.
function cancel_storybook_users() {
  echo "A Storybook workshop has no accounts: nobody signs in, so there is nothing to remove." ;
  return 0 ;
}

# What the story index holds, one line each (type and id), and the total: to compare test runs.
function storybook_index() {
  storybook_exec "curl -fsS http://127.0.0.1:${STORYBOOK_PORT}/index.json" \
    | node -e 'let s="";process.stdin.on("data",(d)=>s+=d).on("end",()=>{const e=Object.values(JSON.parse(s).entries);for(const x of e)console.log(`${x.type} ${x.id}`);console.log(`total ${e.length}`);});' ;
}

# What cmd-tools-storybook-cli.sh does: the first of --npm, --build, --restart, --logs, --index that
# was asked for; with none of them, what the workshop is.
function storybook_cli_tool() {
  trim_project_name ;
  storybook_enter_project || exit 1 ;

  if ! ddev describe -j 2>/dev/null | grep -q '"status":"running"' ; then
    storybook_ddev_locked ddev start -y < /dev/null || exit 1 ;
  fi

  if [ ! "${NPM}" == '_none_' ] ; then
    # Unquoted on purpose: --npm "ls storybook" is a command and its arguments.
    storybook_exec "cd /var/www/html && npm ${NPM}" ;
    exit $? ;
  fi

  if [ "${BUILD}" == 'yes' ] ; then
    storybook_build_and_serve || exit 1 ;
    echo "Storybook $(storybook_release): served again at https://${PROJECT_NAME}.ddev.site" ;
  elif [ "${RESTART}" == 'yes' ] ; then
    storybook_restart ;
    storybook_wait || exit 1 ;
    echo "Storybook $(storybook_release): served again at https://${PROJECT_NAME}.ddev.site" ;
  elif [ "${LOGS}" == 'yes' ] ; then
    ddev logs -s web --tail 100 < /dev/null ;
  elif [ "${INDEX}" == 'yes' ] ; then
    storybook_index || exit 1 ;
  else
    echo "${doc_name}/${PROJECT_NAME}: Storybook $(storybook_release) at https://${PROJECT_NAME}.ddev.site" ;
    echo "" ;
    if storybook_is_installed . ; then echo "Components: the test workshop of ${STORYBOOK_STEPS_PACKAGE}" ; else echo "Components: none of the step pack (add yours in src/)" ; fi
    if [ "$(storybook_mode .)" == 'dev' ] ; then
      echo "Served by: the development server" ;
    elif [ -f storybook-static/index.html ] ; then
      echo "Served by: the static build in storybook-static/, built $(date -r storybook-static/index.html '+%Y-%m-%d %H:%M')" ;
    else
      echo "Served by: nothing yet; build it with --build" ;
    fi
    echo "Answering: $(ddev exec "curl -fsS -o /dev/null http://127.0.0.1:${STORYBOOK_PORT}/index.json" < /dev/null > /dev/null 2>&1 && echo 'yes' || echo 'no: serve it again with --restart, or build it with --build')" ;
  fi
  cd ${WORKSPACE_ROOT}/${doc_name};
}

# The step pack in the testing stack of a Storybook project. The core's testing_configure calls this
# in the project folder once webship-js is scaffolded and before the dependencies are installed; for a
# project that is not Storybook it changes nothing.
#
# It adds the pack to package.json, lists its step definitions in cucumber.js after webship-js's own,
# gives cucumber.js the tags that keep the pack's assertions that must fail (and the check for a
# development server, or for a static build) out of a normal run, an empty users registry (a workshop
# has no accounts) and the address of the workshop, and writes a first feature when the project has
# none of its own. Every part is skipped when it is already there, so a second run adds what the first
# missed and never resets a suite. The suite is the project's: its package.json is the workshop's, a
# CommonJS package, so the cucumber.js of the scaffold loads as it is.
function testing_configure_storybook() {
  local project_path="$1";
  storybook_is_project "${project_path}" || return 0 ;
  if [ ! -f "${project_path}/cucumber.js" ] || [ ! -f "${project_path}/package.json" ] ; then
    echo "  Storybook: cucumber.js is not here yet — run the testing setup again once webship-js is scaffolded." ;
    return 1 ;
  fi

  echo "Adding the Storybook step pack (${STORYBOOK_STEPS_PACKAGE} ${STORYBOOK_STEPS_VERSION}).";
  local site_name mode skip ;
  site_name="$(sed -n 's/^name:[[:space:]]*"\{0,1\}\([A-Za-z0-9._-]*\)"\{0,1\}[[:space:]]*$/\1/p' "${project_path}/.ddev/config.yaml" | head -n 1)" ;
  mode="$(storybook_mode "${project_path}")" ;
  if [ "${mode}" == 'dev' ] ; then skip='@static-build' ; else skip='@dev-server' ; fi

  python3 - "${project_path}" "${STORYBOOK_STEPS_PACKAGE}" "${STORYBOOK_STEPS_VERSION}" "https://${site_name:-${PROJECT_NAME}}.ddev.site" "${skip}" <<'PYEOF' || return 1
import json, os, re, sys

project, pack, version, address, skip = sys.argv[1:6]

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

if ('node_modules/%s/' % pack) not in src:
    line = "'node_modules/%s/tests/step-definitions/**/*.js'," % pack
    core = re.search(r"^([ \t]*)'node_modules/webship-js/tests/step-definitions/[^']*',.*$", src, re.M)
    opening = re.search(r"^([ \t]*)require:[ \t]*\[[ \t]*$", src, re.M)
    if core:
        src = src[:core.end()] + '\n' + core.group(1) + line + src[core.end():]
    elif opening:
        src = src[:opening.end()] + '\n' + opening.group(1) + '  ' + line + src[opening.end():]
    else:
        sys.exit("  cucumber.js has no require list this can add to. Add this line to it:\n    " + line)
    print('  %s: the step definitions of %s' % (os.path.basename(cucumber_file), pack))

if not re.search(r"^[ \t]*tags:", src, re.M):
    default = re.search(r"^([ \t]*)default:[ \t]*\{[ \t]*$", src, re.M)
    if default:
        pad = default.group(1) + '  '
        block = [
            pad + "// The pack's assertions that must fail are no part of a normal run, nor the check for the other kind",
            pad + "// of workshop (a static build or the development server).",
            pad + "tags: process.env.CUCUMBER_TAGS || 'not @wip and not @must-fail and not %s'," % skip,
        ]
        src = src[:default.end()] + '\n' + '\n'.join(block) + src[default.end():]
        print('  %s: the tags that keep the assertions that must fail out of a normal run' % os.path.basename(cucumber_file))

world = re.search(r"^([ \t]*)worldParameters:[ \t]*\{[ \t]*$", src, re.M)
if not world:
    sys.exit("  cucumber.js has no worldParameters block to add the users registry to.")
if not re.search(r"^[ \t]*users:[ \t]*\{", src, re.M):
    pad = world.group(1) + '  '
    src = src[:world.end()] + '\n' + pad + '// A workshop has no accounts: nobody signs in.\n' + pad + 'users: {},' + src[world.end():]
    print('  %s: an empty users registry (a workshop has no accounts)' % os.path.basename(cucumber_file))

# The address the suite opens when LAUNCH_URL is not set: the placeholder of the scaffold becomes the workshop's.
placeholder = "process.env.LAUNCH_URL || 'http://localhost:8080'"
if placeholder in src:
    src = src.replace(placeholder, "process.env.LAUNCH_URL || '%s'" % address)
    print('  %s: the address of the workshop (%s)' % (os.path.basename(cucumber_file), address))

if src != before:
    open(cucumber_file, 'w').write(src)
PYEOF

  # A first feature, when the project has none for the workshop yet.
  local feature="${WORKSPACE_SCRIPTS}/plugins/storybook/site.feature" ;
  if [ -f "${feature}" ] && [ ! -f "${project_path}/tests/features/site.feature" ] ; then
    mkdir -p "${project_path}/tests/features" && cp "${feature}" "${project_path}/tests/features/site.feature" \
      && echo "  tests/features/site.feature: a first feature for the sidebar, a story, a control and every story rendered" ;
  fi
  if ! storybook_is_installed "${project_path}" ; then
    echo "  the workshop was built without --install: it has none of the step pack's components, and site.feature needs them" ;
  fi
}

# One ddev config, start, restart or delete at a time on this machine: each one can recreate DDEV's shared router,
# and two at once can leave it removed, taking every *.ddev.site address down. The lock is the one the dashboard and
# the core's ddev wrapper hold (WORKSPACE_DDEV_LOCK names another file); a caller that holds it already says so with
# DDEV_ROUTER_LOCK_HELD, and then it is not taken again. The wait for it is plugin_storybook_lock_wait seconds
# (core/config/plugin.storybook.settings.yml, 1800 by default). With no flock on the machine the command runs as before.
function storybook_ddev_locked() {
  local lock="${WORKSPACE_DDEV_LOCK:-${WORKSPACE_ROOT}/.ddev-router.lock}" wait="${plugin_storybook_lock_wait:-1800}" fd rc ;
  [[ "${wait}" =~ ^[0-9]+$ ]] || wait=1800 ;
  if [ -n "${DDEV_ROUTER_LOCK_HELD:-}" ] || ! command -v flock > /dev/null 2>&1 || ! { exec {fd}>> "${lock}" ; } 2> /dev/null ; then
    "$@" ;
    return $? ;
  fi
  if ! flock -x -n "${fd}" ; then
    echo "Waiting for another ddev config or start on this machine to finish (${lock})." ;
    if ! flock -x -w "${wait}" "${fd}" ; then
      exec {fd}>&- ;
      echo "The ddev lock ${lock} was not free after ${wait} s." ;
      return 1 ;
    fi
  fi
  ( exec {fd}>&- ; export DDEV_ROUTER_LOCK_HELD=1 ; "$@" ) ;
  rc=$? ;
  exec {fd}>&- ;
  return ${rc} ;
}
