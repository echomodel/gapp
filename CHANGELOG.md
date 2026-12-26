# Changelog

Notable changes to gapp. Versions are git tags (`vX.Y.Z`); the version
source is `gapp/__init__.py`.

## Unreleased

Changed:

- **An idle instance is no longer billed.** Services are deployed with
  Cloud Run's request-based billing (`cpu_idle = true`): CPU is allocated,
  and charged, only while an instance starts, handles a request or shuts
  down. Before, an instance was charged for as long as it was up. Work an
  app does between requests now gets almost no CPU. A deployment changes at
  its first deploy with this version.

## 4.0.0

The release of 4.0.0rc20, unchanged. The 4.0.0rc entries below are what
4.0.0 changes from 3.x. A definition or deployment on an earlier 4.0.0
release candidate is brought up with `gapp upgrade --deployment <name>`
and one deploy with `--upgrade`; run `gapp ci init` first on a fleet that
deploys on GitHub Actions.

## 4.0.0rc20 (pre-release of 4.0.0)

Changed:

- **Upgrade every deployment once.** `COMPATIBLE_FROM` is 4.0.0rc20: the
  workflows run a new command on the runner (below), which earlier gapp
  versions do not have. For each deployment: `gapp upgrade --deployment
  <name>`, then `gapp ci deploy --deployment <name> --upgrade`. Run `gapp ci
  init` first to install the new workflows.
- **The workflows run `gapp deploy --json` and `gapp status --json` on the
  runner.** The hidden `gapp ci runner deploy` and `gapp ci runner status`
  commands are gone, and so is the runner's check of the workflows' version
  (`GAPP_WORKFLOWS_VERSION`); `gapp ci deploy` and `ci status --live`
  still check the workflows before starting a run.
- **`gapp deploy --json` and `gapp status --json` print only the JSON on
  stdout.** What Cloud Build and Terraform print goes to stderr. A failure
  is reported as one "Error:" line, never a traceback.

Added:

- **`gapp ci deploy --replace-domain`** (and `replace_domain` on the
  `gapp_ci_deploy` tool), as `gapp deploy` has: lets a deploy on a runner
  replace or remove the live custom domain. Before, a domain could only be
  changed or removed from a clone.

Fixed:

- **A failed Terraform apply says why**, in Terraform's words (such as
  "Caller is not authorized to administer the domain …"), instead of
  "Command terraform apply returned non-zero exit status 1".
- **A domain whose mapping never came up no longer counts as live.** A
  domain Cloud Run refused (unverified, say) can be unset or changed and
  deployed again without `--replace-domain`; only a mapping that is
  serving is guarded. When the mapping can't be read, it still counts as
  live.

## 4.0.0rc19 (pre-release of 4.0.0)

Changed:

- **A deploy no longer checks that the deploying identity has verified a
  new domain.** The check used `gcloud domains list-user-verified`, which
  needs the App Engine Admin API in the project, so every CI deploy that
  added a domain failed with "Could not list the domains this identity
  has verified". Cloud Run still refuses the mapping for an unverified
  domain, now at the end of the deploy, after the service is updated.
  Verify the domain first (Search Console; on a runner, add the project's
  `gapp-deploy` account as an owner). With `--replace-domain`, an
  unverified new domain means the old one stops serving too.

Fixed:

- **`gapp set` to a setting's default value changes nothing** ("Nothing to
  change"), instead of printing `512Mi -> 512Mi` and recording the default.

## 4.0.0rc18 (pre-release of 4.0.0)

Changed:

- **`gapp ci init` writes the workflows with git**, as one commit, the way
  fleet changes are made, instead of through GitHub's file API (one commit
  per file). It now works where those API writes are refused, such as a
  cloud agent session. It needs git push access to the fleet repo that can
  change workflows (for a token, the `workflow` scope) rather than `gh` as
  an admin, follows the repo's hooks and branch rules, and refuses a fleet
  repo whose `gapp.yaml` is in a format it does not read, writing nothing.
- A fleet change whose push the repo refuses (a hook or a branch rule)
  now reports git's reason, instead of saying the fleet changed while the
  command ran.

Removed:

- **`gapp ci sources add|remove|list` and the `gapp_ci_sources` MCP tool**,
  with the deploy workflow's check of the repository variable
  `GAPP_ALLOWED_SOURCES`. A runner now deploys whatever repo a definition
  names. The list stopped no one: whoever can change a definition can
  also push a changed workflow and run it. `gapp ci init` now names
  `gapp ci projects connect` as the next step. A fleet repo keeps
  checking the list until `gapp ci init` installs the new workflows; after
  that the variable is unused, and can be deleted with
  `gh variable delete GAPP_ALLOWED_SOURCES --repo <fleet-repo>`.

Fixed:

- **`gapp deployments scan` and `gapp remove` give add-back commands that
  restore the settings too.** "Add it back with" used to define only the
  name, repo and project, so deploying afterwards dropped the app's
  variables, secret references, domain and sizing. The commands now
  include one `gapp set`, `gapp apis add` or `gapp env set` per setting,
  from the definition the deployment was last deployed with (scan) or the
  one removed (remove). `add_again` in the MCP results carries them too.
- **`gapp ci status` finds a deployment's last deploy run among the fleet
  repo's newest 1000 deploy runs**, not only the newest 50, so a rarely
  deployed deployment in a busy fleet is no longer reported as never
  deployed. Past that it says so instead of "No deploy run yet", and
  `last_deploy.searched_all` is false.
- **`gapp project setup` on a project already set up says what it added**
  ("Added what was missing: …" or "Nothing was missing."), instead of
  "anything missing was added". The result carries `added` and `checked`.
- **The columns of `gapp list`, `gapp deployments list` and `gapp
  deployments scan` line up**, whatever the length of a project or name.
- **"Next:" hints:** `gapp config profile use` and `gapp fleet use` now
  name one; `gapp add` on a fleet in a GitHub repo names `gapp ci deploy`
  as well as a deploy from a clone; `gapp ci init` names `gapp ci deploy`
  when every project the fleet uses is connected, and the project to
  connect when GitHub confirms one is not.
- **`gapp ci deploy` and `gapp ci status --live` never ran from a machine
  that can't read GitHub Environments**, such as a cloud agent session with
  GitHub access only, or a token without that permission. Both stopped with
  "Couldn't check the Environment …" before starting a run. Now only a
  project GitHub confirms is not connected is refused up front; when the
  Environment can't be read, the run starts, and the runner itself refuses,
  before signing in, if the project's deploy identity is missing.

## 4.0.0rc17 (pre-release of 4.0.0)

Changed:

- **One rule for which gapp versions work together.** Each release names
  `COMPATIBLE_FROM` (the oldest definition, infrastructure and workflows
  it works with as they are) and `UPGRADES_FROM` (the oldest `gapp
  upgrade` and `--upgrade` can bring up). Both are 4.0.0rc15 and
  4.0.0rc13 for this release. They replace three separate rules: a
  definition is no longer refused for being on an older but compatible
  gapp (`set`, `env`, `status` and the rest work on it), the workflows'
  minimum is `COMPATIBLE_FROM`, and `gapp upgrade`'s floor is
  `UPGRADES_FROM`.
- **The infrastructure's version is checked too.** `deploy`, `status`,
  `secrets` and the runner commands refuse a deployment whose last deploy
  was by a gapp outside that range, even when its definition is in it.
- **`gapp list` and `gapp show`** say "upgrade required" or "too old for
  this gapp" as well as "upgrade available".
- **Runners check the workflows that started them.** The workflows pass
  their gapp version (`GAPP_WORKFLOWS_VERSION`), and the gapp on the
  runner refuses workflows older than its `COMPATIBLE_FROM`. Run `gapp ci
  init` after upgrading to install workflows that pass it.

- **What to do when Google Cloud refuses names the account.** Every
  command says which account gapp acted as and which case applies: no
  account signed in, no login on this machine for the account `gapp
  config account` names, an expired or revoked login, or a signed-in
  account that can't reach the project. `gapp deployments scan` that
  finds no project says whose login searched, and `gapp deployments
  list` explains unreadable deploy records once, under the list.

Unchanged: every version move is still `gapp upgrade` and then a deploy
with `--upgrade`, and a deploy builds only with the definition's version.

Added:

- **`gapp deployments list`**: every deployment in the fleet with the gapp
  of its definition and of its last deploy, and where it stands against
  this gapp. Filters (`--name`, `--repo`, `--project`, `--below`) narrow
  the fleet before anything is read; `--limit` caps the reads.
  `--below <version>` shows what a newer gapp would leave behind.
- **`gapp deployments scan`**: every deployment gapp has a deploy record
  for in its projects, found without naming them, and the commands that
  add back the ones the fleet does not hold.

Fixed:

- **A machine without gcloud got a Python traceback** from every command
  that calls Google Cloud. It now gets: "gapp needs the Google Cloud CLI
  (gcloud), and it isn't installed on this machine", with how to install
  it and that `gapp ci deploy` deploys without it.

## 4.0.0rc16 (pre-release of 4.0.0)

Added:

- **Runner deploys refuse a gapp version mismatch up front.** The
  workflows `gapp ci init` installs refuse, before installing anything, a
  definition on a gapp older than they can run, with "upgrade it first".
  `gapp ci deploy` and `gapp ci status --live` refuse it before starting a
  run, and also refuse a definition that needs newer workflows than the
  fleet repo has, with "gapp ci init". The minimum is 4.0.0rc15, where
  the fleet variable the workflows pass changed: a definition still on
  4.0.0rc14 is refused until `gapp upgrade`. Run `gapp ci init` after
  upgrading to install workflows that check.

Fixed:

- **`gapp upgrade` said "add --upgrade to that deploy" for a deployment
  no gapp had recorded a deploy of**, and that deploy was then refused
  for `--upgrade`. It now reads the deploy record when it can and says
  whether the next deploy needs `--upgrade`, or that it could not tell.

## 4.0.0rc15 (pre-release of 4.0.0)

Added:

- **`GAPP_FLEET`** names the fleet for one process, whatever the profile
  says, in any form `gapp fleet use` takes. It replaces `GAPP_FLEET_FILE`,
  which only runners set: after upgrading, run `gapp ci init` again in
  the fleet repo so its installed `gapp-status.yml` sets the new name.
- **`gapp fleet use` takes a fleet file**: a full path ending in `.yaml`
  or `.yml`. A relative path is refused, in `fleet use` and `GAPP_FLEET`.

Changed:

- **Backups of a fleet kept in a file** go to
  `~/.local/state/gapp/backups/` (`$XDG_STATE_HOME`), one per change,
  named by the time and never overwritten, instead of `gapp.yaml.bak`
  beside the fleet. Each starts with a comment naming the fleet it is a
  copy of, and is a fleet file `gapp fleet import` takes as it is.

Fixed:

- **A deploy or status read stopped when Terraform's working folder on
  the machine remembered another state location**, with "Backend
  configuration changed". That happened after moving from an earlier
  gapp, and would happen for the same deployment id in two projects. gapp
  now always starts Terraform from the location it names, and never
  moves state.
- **`gapp status` said "It is not deployed yet" when it could not read
  the Terraform state.** It now says the state could not be read, with
  the reason, and reports `deployed` as unknown (`null` with `--json`).
- **A deploy on a runner recorded no deployer.** The deploy record's
  `deployed_by` is now the identity that deployed: the configured
  account, or the one gcloud is acting as.
- **A fleet change refused by a git hook showed only the hook's last
  line.** It now shows what git and the hook said.

## 4.0.0rc14 (pre-release of 4.0.0)

One fleet. Every deployment is defined once, in your fleet, and every
command works from that definition. `docs/INTERFACE.md` lists every
command, file and MCP tool.

Breaking changes:

- **The fleet.** A deployment's definition (its repo, project, ref, the
  gapp version that wrote it, and its settings) is kept in your fleet: a
  file on this machine by default, or `gapp.yaml` at the root of a git
  repo once you choose one with `gapp fleet use <owner>/<repo>` (any git
  host; `--create` makes it on GitHub; `gapp fleet use local` brings it
  back). In a repo, every change is one commit, pushed with the git
  access the machine has; no CI is involved. `gapp fleet` says where it
  is. `gapp fleet export [<file>]` copies it out and `gapp fleet import
  <file>` replaces it, keeping the one it replaced. The file starts with
  `format: 1`: a gapp that does not know a file's format stops there and
  changes nothing.
- **Where state lives.** `gapp project setup` makes one bucket per
  project, `gapp-<project>`. Each deployment's Terraform state is there,
  with a record of each deploy: the definition as deployed, the commit,
  the image, when, by whom and from where. No app can reach it. A
  deployment's own bucket holds its data only and is made by Terraform.
  Which gapp last deployed a deployment is read from that record, not
  from a bucket label. Run `gapp project setup <project>` again on a
  project set up by an earlier release candidate; a deploy to it is
  refused until then. State already in a deployment's bucket has to be
  copied to `gs://gapp-<project>/deployments/<id>/terraform/state/`
  before its next deploy.
- **Defining deployments.** `gapp add` (with `--copy-of`), `gapp rename`,
  `gapp remove`, `gapp list`, `gapp show`, `gapp set`, `gapp unset`, `gapp apis
  add|remove`, `gapp env set|unset` and `gapp apply <file> [--dry-run]`.
  None touches the cloud. Each names its deployment with `--deployment`,
  or inside a clone takes the one its remote has; a folder's name is
  never used. A refusal changes nothing and exits 2, and every command
  takes `--json`.
- **`gapp.yaml` in an app's repo is no longer read**, and `gapp init`,
  `gapp setup` and `gapp manifest` are gone. gapp reads a repo's
  Dockerfile or Procfile, and the `env` block of its `app.json` if it has
  one. Everything a `gapp.yaml` held is a setting of the definition.
- **`app.json`** (Heroku's format, unextended) lets an app list the
  variables it reads. A deploy reads it from the commit it builds, and
  nothing else reads it. The definition wins: a `value` there is the
  default for a variable the definition does not set, and a variable it
  needs with no default (required, or `generator: "secret"`) refuses
  the deploy with the command that sets it. A variable the definition
  sets that `app.json` does not list gets a warning. `gapp deploy
  --dry-run` shows all of it.
- **`gapp secrets list`** shows each secret's state in Secret Manager in
  its own column, with what to do listed under the table. The statuses
  are `ready`, `missing`, `unattached` and `conflict`; whether a secret
  is generated is the separate `generate` field (`missing-generate` and
  `no-project` are gone).
- **Deploying.** `gapp project setup <project>` prepares a project, once.
  `gapp deploy` builds the definition's ref from a clone of its repo,
  checked out at that ref, and deploys with the definition's settings. It
  takes no `--project` and no `--ref`: a release, a rollback and trying a
  branch are `gapp set ref`. The first deploy creates the deployment's
  bucket.
- **gapp versions.** A definition records the gapp version that wrote it,
  a runner installs exactly that version, and the deployment's bucket
  records the version that last deployed it. `gapp upgrade` brings a
  definition to the installed gapp's version and changes nothing else;
  the next deploy applies it and needs `--upgrade`, which is refused when
  no upgrade is pending. `gapp show`, `gapp status` and `gapp deploy
  --dry-run` say in advance.
- **`gapp status` and `gapp secrets list|get|set`** take their deployment
  from the fleet. `status` reports which gapp last deployed it and
  whether the next deploy would apply an upgrade. `secrets set` no longer
  takes the value as an argument: it prompts, or reads stdin with
  `--from-stdin`.
- **`gapp ci`** is everything gapp does with GitHub Actions, and nothing
  else in gapp needs it. It works on a fleet kept in a GitHub repo, whose
  workflows read `gapp.yaml` there: `gapp ci init`, `gapp ci projects
  connect <project>` (which needs `gapp project setup <project>` first),
  `gapp ci projects list`, `gapp ci sources add|remove|list`, `gapp ci
  deploy [--upgrade] [--no-watch]` and `gapp ci status [--live]`. A run
  is started with the deployment's name and nothing else. `gapp ci`
  never changes the fleet. Gone: `gapp ci setup`, `gapp ci project
  setup`, `gapp ci rename`, `gapp ci list`, `gapp ci manifest`, the
  register workflow and `gapp/deployments.yaml`. Run `gapp ci init` again
  to install the two workflows this gapp uses.
- **`gapp config`** is `gapp config profile list|use|add|remove|rename`
  and `gapp config account [<email>]`. A profile is a separate fleet and
  a separate Google Cloud login on one machine. `gapp config discovery`
  is gone: nothing searches cloud projects for deployments any more.
- **MCP tools** are one per command, named after it, with the same
  arguments (`gapp_add`, `gapp_show`, `gapp_apply`, `gapp_deploy`,
  `gapp_status`, `gapp_fleet_use`, `gapp_ci_deploy` and the rest). Gone:
  `gapp_init`, `gapp_setup`, `gapp_schema`, `gapp_manifest_*`,
  `gapp_user`, `gapp_ci_setup`, `gapp_ci_project_setup`,
  `gapp_ci_rename`, `gapp_ci_list`, `gapp_ci_manifest` and
  `gapp_ci_trigger`. `gapp_secret_list` and `gapp_secret_get` are now
  `gapp_secrets_list` and `gapp_secrets_get`, and no tool takes a
  secret's value.

Other changes:

- Releasing no longer needs a tag pushed by hand: a workflow tags the
  commit and publishes the GitHub release when the version changes on
  `main`.

## 4.0.0rc13 (pre-release of 4.0.0)

- `gapp ci project setup <project>` also enables the APIs a deployment
  needs and grants Cloud Build its permissions. A project used only
  through CI, where nobody ran `gapp setup` from a machine, could not take
  its first deploy: a runner's identity may do neither. APIs an app lists
  under `apis` in gapp.yaml are still enabled only by `gapp setup` run by
  someone who may enable them.
- `gapp secrets list|get|set --deployment <name>` (MCP: `deployment=`)
  works on a deployment of your fleet from any folder: its project and
  declared secrets are read from the fleet (the fleet-side manifest merged
  over the app repo's gapp.yaml). This is how to set the secrets of a
  deployment configured only in the fleet, or of a copy made with
  `--copy-of`, neither of which has a folder that describes it. It needs
  `gh` as well as gcloud, and no runner. It is the one root command that
  reads the fleet. Without `--deployment` the commands are unchanged.
- A deploy on a runner that finds a secret missing names that command, and
  `gapp ci setup --copy-of` does too.
- `gapp ci manifest --merged` and `gapp ci init` read gapp's version from
  `gapp/__init__.py`, the version source. They read the installed
  package's metadata, which an editable install can leave stale, so
  `--merged` could warn about a version mismatch that wasn't there, and
  `ci init` could pin the fleet to an older tag.

## 4.0.0rc12 (pre-release of 4.0.0)

Breaking changes:

- `gapp_init` (MCP) and the SDK's `init_solution` no longer take `secrets`
  or `domain`; set them with `gapp manifest` (`gapp_manifest_set`,
  `gapp_manifest_env_set`). The SDK's `add_secret` and `remove_secret`,
  which wrote the older form, are removed.
- The older `service.env` mapping and `prerequisites.secrets` are removed
  from gapp.yaml. Environment variables are the `env` list, and a secret is
  an `env` entry with `secret:`. A gapp.yaml that still has either is
  refused with the key named.
- `service.port` is removed from gapp.yaml; it was accepted and ignored,
  since the service listens on `$PORT`, which Cloud Run sets. A gapp.yaml
  that still has it is refused as having an unknown key.

Other changes:

- `gapp manifest show` shows the repo's gapp.yaml settings, set or not, each
  with what it means; bare `gapp manifest` lists its commands. `gapp manifest set|unset` changes `name`, `public`,
  `domain`, `memory`, `cpu` and `max-instances`, and `gapp manifest env
  set|unset` the environment variables (a plain value, `--secret`
  with `--generate`, or `--data-path`). Each change is validated and
  written only when the file changes. A change to the deployment's name
  needs `--new-deployment`. MCP: `gapp_manifest_show`, `gapp_manifest_set`,
  `gapp_manifest_unset`, `gapp_manifest_env_set`,
  `gapp_manifest_env_unset`.
- `gapp manifest example` (MCP `gapp_manifest_example`) prints an
  annotated gapp.yaml with every key.
- A CI deployment can carry a manifest: gapp.yaml settings the deploy
  merges over the app repo's gapp.yaml, or uses as the whole file when
  the repo has none. So a repo you can't change deploys through CI with
  no fork, and one repo's deployments can differ.
  - `gapp ci manifest <name>` (MCP `gapp_ci_manifest`) prints it, as YAML
    and nothing else.
  - `gapp ci manifest <name> --merged [--ref REF]` (MCP `merged=`, `ref=`)
    prints what a deploy at REF would use: the manifest merged over the app
    repo's gapp.yaml, how the app starts, and what the deploy would refuse.
    It reads the app repo with your own GitHub login and saves nothing.
  - `gapp ci setup <name> ... --manifest FILE` (MCP `manifest=`) replaces
    it whole: the change is shown key by key and applied with `--update`,
    as a commit in the fleet repo. `name` is refused; `--domain` still
    sets the domain alone and wins over the file's.
  - `gapp manifest --file FILE` (MCP `file=`) edits such a file with the
    same commands as the repo's gapp.yaml.
- `start` in gapp.yaml (`gapp manifest set start '...'`): the start
  command for a repo with no Dockerfile or Procfile, typically set in a
  CI deployment's manifest. A Dockerfile or Procfile always wins, and
  init and status say when `start` is ignored.
- A gapp.yaml that isn't valid YAML, or has settings gapp doesn't accept,
  now stops every command with one plain message naming the line or keys
  and the two ways out (was a traceback, or a JSON dump of the whole
  schema). `gapp init --fresh` (MCP `gapp_init(fresh=True)`) starts over:
  the file is kept as gapp.yaml.bak and a new one holds only the name.
- `gapp init` says what the deployment's name is, where it came from,
  and that changing it later makes a new deployment.
- The help for `gapp`, `gapp status`, `gapp secrets` and `gapp ci init`
  now covers what was only in the repo's docs: the direct path from init
  to deploy, what status checks, how to declare secrets, and the GitHub
  App a fleet needs for private repos. A fleet register run that cannot
  read a private repo now gives those steps itself.
- The gapp.yaml schema descriptions say what each setting does and its
  default.

## 4.0.0rc11 (pre-release of 4.0.0)

Breaking changes:

- An app starts from a Procfile `web:` line or a Dockerfile.
  `service.entrypoint` and `service.cmd` are removed from gapp.yaml; a
  gapp.yaml that still has them is refused as having unknown keys. An app
  with neither file is refused before building (it used to fall back to a
  build that could not start). gapp's build template runs the Procfile's
  `web:` command and supplies no server of its own.
- `gapp init` (and the `gapp_init` MCP tool and the SDK's `init_solution`)
  no longer takes `entrypoint`.

Other changes:

- `gapp init` reports how the app starts ("Starts with: ..."), or says
  it isn't deployable yet and how to add a Procfile or Dockerfile.
  `gapp status`, `gapp setup` and `gapp deploy --dry-run` give the same
  message when an app has no start method.
- `gapp init` says "already set" for a repo that already has the
  gapp-solution topic (was "already_set").

## 4.0.0rc10 (pre-release of 4.0.0)

- `gapp ci deploy <name>` without `--ref` deploys the app repo's default
  branch, whatever it is named; it was always `main`, so an app on
  `master` failed at the clone. Output says "(default branch)" and the
  run is named `Deploy <name> (default branch) <id>`. The same default
  applies to the `gapp_ci_deploy` MCP tool and to gapp's reusable deploy
  workflow (its `ref` input now defaults to empty). Re-run
  `gapp ci init <fleet-repo>` to install the updated deploy workflow; until
  then the fleet's old workflow still defaults to `main`.

## 4.0.0rc9 (pre-release of 4.0.0)

- `gapp setup` no longer fails for a solution that has never been deployed.
  It read the Cloud Run service's labels to tell whether the solution was
  already deployed, and did not recognize gcloud's current wording for a
  missing service ("Cannot find service [name]"), so the first setup stopped
  with an access error and a hint to sign in again. Every wording gcloud has
  used now counts as "no service yet".
- `gapp ci init <owner>/<repo>` on an existing fleet (an upgrade run) no
  longer says "gapp can now deploy your apps through GitHub Actions.", and
  its next step is `gapp ci list` when the fleet has deployments (still
  `gapp ci sources add <owner>` until the allowlist exists, and
  `gapp ci project setup <project>` for a fleet with none). The
  `gapp_ci_init` MCP tool's result carries `lines`, the text the CLI prints.
- `gapp ci sources add <owner>` names `gapp ci setup <name> --repo
  <owner>/<repo> --project <project>` next (was `gapp ci project setup
  <project>`; `ci setup` itself names project setup when the project isn't
  trusted yet). The `gapp_ci_sources` MCP tool's result carries `lines`.
- `gapp ci deploy` and `gapp ci status --live` print "Deploying …" and
  "Asking the project …" only once the deployment is found, so a name that
  isn't a deployment prints just the refusal.
- `gapp ci setup` refused for an owner that isn't allowed, or a project the
  fleet isn't trusted on, leads with "<owner>/<repo> can't be set up yet."
  and no longer repeats the reason the message under it gives.

## 4.0.0rc8 (pre-release of 4.0.0)

Breaking changes:

- `gapp ci setup` changes an existing deployment's entry only with
  `--update` (the `gapp_ci_setup` MCP tool: `update=True`). Without it, a
  change (a new or removed domain, or keys gapp.yaml does not have) is
  shown as before → after and nothing is changed. The same request again
  is still "Nothing changed."; a new deployment needs no `--update`.
- `gapp ci setup` no longer takes `--config` (and the `gapp_ci_setup` MCP
  tool no longer takes `config`). It merged a local file into the entry,
  which could not be repeated or reviewed. An entry carries the
  deployment's domain (set with `--domain`); every other setting comes
  from the app repo's own `gapp.yaml`.

Other changes:

- `gapp list` counts in the singular when there is one: "Summary: 1 app
  across 1 project (this build: v-4)."
- `gapp setup`, `gapp deploy` and `gapp secrets` outside an app's folder
  say: "Not inside an app's folder. Run this in the app's repo, or run gapp
  init there first." (was "Not inside a gapp solution." for setup, "Could
  not determine solution name." for deploy, and "Not inside a gapp
  solution. Run 'gapp init' first, or cd into a solution repo." for
  secrets).
- Re-running `gapp ci setup <name> --repo <repo> --project <project>
  --update` on an existing deployment drops any key in its entry that
  gapp.yaml does not have, keeping the known keys and the domain.
- `gapp ci setup <new> --copy-of <existing>` no longer copies keys gapp.yaml
  does not have.
- `gapp ci setup --copy-of` no longer lists "Env copied" and "Secrets …
  needs set" (and its result drops `copied_env` and `secrets`): both came
  from the entry alone and missed the app's own gapp.yaml. It ends with
  "Set the secrets the app's gapp.yaml declares on <project> before the
  first deploy: gapp secrets list shows them from the app's folder."
- The header comment of `gapp/deployments.yaml` says an entry holds id,
  repo, project and domain, and every other setting comes from the app
  repo's own gapp.yaml. gapp rewrites it on the next register run.
- README and CONTRIBUTING state what names a deployment in each system,
  the rules behind it, and the known limits (among them: in CI, the app's
  repo must have a gapp.yaml; deploying a repo without one isn't
  supported yet).
- `gapp deploy --dry-run` labels the name "Deployment:" (was "Solution:").
- `gapp ci status <name>` no longer says "Deploy it" for an entry a deploy
  would refuse because it has keys gapp.yaml does not have. It says:
  "Next: rewrite the entry: gapp ci setup <name> --repo <repo> --project
  <project> --update".
- `gapp ci status <name>` no longer reports project trust: the "Project
  trust" line, its read of the project's GitHub Environment, and the
  `environment_record` field of its result (and of the `gapp_ci_status`
  MCP tool) are gone, along with the next step to run
  `gapp ci project setup` that a missing Environment used to give. Status
  says what is deployed, where, and the last deploy; the deploy run checks
  the Environment itself.
- The fleet's deploy workflow checks the entry's repo owner against
  `GAPP_ALLOWED_SOURCES` before it deploys, and refuses an owner that is
  not listed, even when the entry was added to `gapp/deployments.yaml` by
  hand. Re-run `gapp ci init <fleet-repo>` to install it.
- "'<name>' is not a deployment" from `gapp ci status` now puts "See the
  deployments: gapp ci list" on its own line.
- The `gapp_ci_setup` MCP tool's result (and `gapp ci setup --json`) carries
  `lines` and `lines_after`, the exact text the CLI prints, and its
  `next_step` is "ci deploy" (`gapp ci deploy <name>`) after a successful
  setup (it was empty). The CLI's output is unchanged.

## 4.0.0rc7 (pre-release of 4.0.0)

- **The deployment name is an argument.** `gapp status [NAME]` and
  `gapp secrets list [NAME]` take the deployment name the way
  `gapp ci status <name>` does; without it they use the checkout's, as
  before. `--solution`/`-s` is gone from every command. `gapp setup`,
  `gapp deploy`, `gapp secrets get` and `gapp secrets set` take no
  deployment name and always use the checkout: without its gapp.yaml, setup
  would skip the app's required APIs, and deploy and the secrets commands
  could never work. `gapp setup` no longer takes the project id as an
  argument: pass `--project`. The MCP tools match:
  `gapp_status(name=, project=)`, `gapp_secret_list(name=)`, and no
  `solution` argument on `gapp_setup`, `gapp_deploy`, `gapp_secret_get` or
  `gapp_secret_set`.
- `gapp status` outside a checkout now says: "No gapp.yaml here (or not
  inside a git repository). Run `gapp init` in the app's repo, or run
  `gapp status <name>` to check a deployment."
- The gapp skill's description now covers any app that serves HTTP in a
  container (web servers, APIs, MCP servers), not only Python services.

## 4.0.0rc6 (pre-release of 4.0.0)

- **Environments removed.** A deployment (its own name, project and config)
  is the unit. Gone: the `gapp projects` group (`set-env`, `clear-env`,
  `list`), `--env` on `gapp setup`, `deploy` and `status`, the MCP tools
  `gapp_projects_set_env`, `gapp_projects_clear_env` and `gapp_projects_list`,
  the `env` argument of `gapp_setup`, `gapp_deploy` and `gapp_status`, the
  `env` and `duplicate` result keys, and the Env column and duplicate warning
  of `gapp list`. gapp no longer reads or writes the `gapp-env` project label;
  removing an existing one is optional.
- With `--project` (always, in CI), gapp reads no project labels.
- A name on more than one hosted project is refused by `gapp status` and
  `gapp deploy` with: "'<name>' exists on more than one project. Pass
  --project to choose one; `gapp list` shows where each is." The search stops
  at the second match.
- `gapp ci project setup` on a project that already trusts the fleet but
  lacked the `gapp=hosted` mark no longer says "Nothing changed": it says it
  marked the project, counts the mark as a change, notes that the new mark
  can take a few minutes to be seen by the hosted-project search, and its
  `--verbose` output shows "Hosted mark (gapp=hosted): set|exists".
- `gapp list` with no deployments says "No apps found: no deployments have
  been set up on any project yet."

## 4.0.0rc5 (pre-release of 4.0.0)

Fixes found by the first real run of 4.0.0rc4:

- `gapp ci project setup` failed to mark the project `gapp=hosted`: GA
  `gcloud projects update` has no `--update-labels` flag. The mark now goes
  through the same Resource Manager read and write `gapp setup` uses,
  keeping the project's other labels.
- A gcloud failure that is not about sign-in (a command gcloud rejects, or
  an API error such as HTTP 400) no longer ends with `gcloud auth login`
  advice; it says what failed in gcloud's or the API's own words.

## 4.0.0rc4 (pre-release of 4.0.0)

A CI deploy of a 3.x deployment failed at `gapp setup` on the runner: the
v-3 to v-4 project label restamp needs a permission the deploy identity
lacks. rc4 moves every per-deployment label off the project, which is a
clean break from 3.x's project labels.

- **New label model.** A project carries at most two gapp labels:
  `gapp=hosted`, written only by an Owner (`gapp setup` from a workstation,
  once per project, or `gapp ci project setup`), and `gapp-env`. Every setup
  and deploy, in both modes, labels the deployment's own bucket (by gapp)
  and Cloud Run services (by Terraform) with `gapp-deployment=<id>` and
  `gapp-version=<major>`. A CI run never writes a project label.
- **Version guard** reads `gapp-version` from the deployment's services: a
  deployment a newer gapp deployed is refused. The 3.x floor
  (`MIN_SUPPORTED_MAJOR`) is gone.
- **Finding a deployment.** `--project` (and CI, always) skips the search.
  Otherwise gapp lists the projects marked `gapp=hosted` and asks each for
  the deployment's bucket, in parallel; `gapp status` stops at the first
  match. `gapp list` reads every hosted project's deployment buckets.
- **Clean break.** No 4.x code reads `gapp__<name>` or
  `gapp_<owner>_<name>` project labels.
- The fleet's deploy workflow passes the project from the fleet entry to
  gapp's reusable workflow, so `gapp setup` and `gapp deploy` run with
  `--project` on the runner. Re-run `gapp ci init <fleet-repo>`.
- **Owner namespaces removed.** `gapp config owner`, `gapp list --all`,
  `gapp setup --force` and setup's cross-owner check are gone, as are the
  `app_owner` argument of `gapp_user`, `all_owners` of `gapp_list` and
  `force` of `gapp_setup`. A deployment's name is unique within its project;
  teams separate by project and IAM, or by fleet. An `owner:` key in the
  user config is now an error that names the key and the file: delete it.
- **Unknown keys are refused, not ignored.** An unknown key in the user
  config (top level or in a profile) is an error naming the file, the key
  and the keys gapp knows. `gapp ci setup` (before dispatching) and the
  register run check an entry's gapp.yaml keys with the gapp.yaml
  validator, and `gapp ci status <name>` names an entry that holds an
  unknown key. `gapp status` still answers for a gapp.yaml with unknown
  fields, but returns a warning naming them (a new `warnings` list in its
  result, printed one line each).
- On a CI runner, a refused Google Cloud call no longer suggests
  `gcloud auth login`; it says signing in does not apply and names
  `gapp ci project setup <project>` as the fix.

## 4.0.0rc3 (pre-release of 4.0.0)

Fixes found by the first real run of 4.0.0rc2:

- The status workflow and gapp's reusable deploy workflow install gcloud's
  beta component. `ci status --live` for a deployment with a custom domain
  failed with "You do not currently have this command group installed":
  the domain mapping of a fully managed Cloud Run service is described with
  `gcloud beta run domain-mappings` (the GA group covers Cloud Run for
  Anthos only). Re-run `gapp ci init <fleet-repo>` to update the installed
  status workflow.
- A deploy refuses when it cannot read the Terraform state. The live-domain
  guard took an unreadable state for "no domain mapped", so a deploy could
  have removed or replaced a serving domain; it now stops before any build
  or apply and names the state bucket, even with `--replace-domain`.

## 4.0.0rc2 (pre-release of 4.0.0)

Fixes found by the first real run of 4.0.0rc1:

- Every `gapp ci` GitHub call is now a REST call through `gh api`.
  Dispatching a workflow from a Claude Code cloud session failed because
  `gh workflow run` resolves the default branch through GraphQL, which
  such sessions refuse; the dispatch now reads the default branch and
  posts to the workflow's `dispatches` endpoint. Run logs, run watching,
  the fleet repo search, repo creation and the topic go through REST too.
- A refused dispatch or write suggests `gh auth login` only when GitHub
  refused the login itself (401, not signed in); any other refusal names
  the access needed instead.
- The status workflow installs Terraform before `gapp status`, which
  reads the deployment's Terraform outputs (`ci status --live` failed with
  "No such file or directory: 'terraform'"). Re-run `gapp ci init
  <fleet-repo>` to update the installed workflow.
- `ci status --live` and `ci setup` read only the lines a step printed,
  never the step's script that GitHub echoes into the log, so a failure
  no longer quotes unexpanded templates such as `$DEPLOYMENT`.
- `ci deploy`, `ci status --live` and `ci setup` wait for the run their
  own dispatch created. They reported the result of the workflow's
  previous run when the new one was not listed yet. Each dispatch now
  passes a `request_id` input that the workflows put at the end of the
  run name; gapp accepts only a run carrying that id and created after the
  dispatch, and says plainly when none appears in time. Re-run `gapp ci
  init <fleet-repo>` to update the installed workflows; until then a
  dispatch is refused with "Unexpected inputs" and that hint.

## 4.0.0rc1 (pre-release of 4.0.0)

gapp now has two fleet systems, kept apart. The root commands (`gapp
setup`, `deploy`, `status`, `list`, `secrets`) deploy the local checkout
to GCP with gcloud, as before. The `gapp ci` commands manage a fleet
through GitHub only: they never use gcloud (except `ci project setup`)
and never read the working directory. The fleet is kept in a private
**fleet repo**: `gapp/deployments.yaml`, one entry per deployment, plus
gapp's two workflows. The `ci` group mirrors the root verbs (`setup`,
`deploy`, `status`, `list`).

Breaking changes:

- The unit of the CI system is a **deployment**: one repo deployed to one
  project under a name you choose. `gapp ci setup [<name>] --repo
  <owner>/<repo> --project <project> [--domain <d>] [--config <file>]`
  adds or updates one (the name defaults to the repo's name); `gapp ci
  deploy <name>`, `gapp ci status <name>` and `gapp ci list [--repo
  <owner>/<repo>]` take names. No `ci` command reads the working
  directory, so `--solution` and `--solution-repo` are gone.
- The fleet file is `gapp/deployments.yaml` (a mapping of names to
  entries) instead of `gapp/solutions.yaml` (a list). An entry's own
  fields are `id`, `repo` and `project`; every other key is a gapp.yaml
  key the deploy run merges over the repo's `gapp.yaml`, or writes as
  the whole file when the repo has none. `ci init` removes an empty
  `gapp/solutions.yaml` left by 3.9.0 and reports a non-empty one;
  existing apps are set up again under their current names, which keeps
  their live resources.
- `gapp ci init` is the only command that sets the fleet repo, in gapp's
  local config; no other command looks it up by topic any more. Without
  a repo it shows the saved one or finds the one tagged `gapp-ci` under
  your account (`--owner <org>` for an organization); `gapp ci init
  <owner>/<repo>` sets an existing repo and `--create` makes a new
  private one. `--local-only` is gone.
- `gapp ci setup` never uses gcloud and no longer bootstraps a project.
  The one-time per-project work (Workload Identity pool, provider,
  `gapp-deploy` service account, binding, the project's Environment)
  moved to `gapp ci project setup <project>`, the only `ci` command that
  touches GCP. A project the fleet is not yet trusted for stops with the
  one-time message.
- `gapp ci trigger` is renamed `gapp ci deploy` (the MCP tool
  `gapp_ci_trigger` likewise becomes `gapp_ci_deploy`); both old names
  remain for this one release as hidden aliases. A deployment with no
  entry is not deployed; the outcome names `gapp ci setup`.
- The fleet repo variable `GAPP_ALLOWED_OWNERS` is renamed
  `GAPP_ALLOWED_SOURCES`, with no alias, and is managed by `gapp ci
  sources add|remove|list <owner>`.
- The reusable deploy workflow takes an `overlay` input (the entry's
  gapp.yaml keys as JSON) applied by `gapp ci runner overlay`; the
  one-key `domain` input is kept for older callers. The installed deploy
  workflow's input is `deployment` (was `solution`); its runs are named
  `Deploy <name> (<ref>)`.
- Result keys: `fleet_repo` replaces `ci_repo` and `repo` in every
  `gapp ci` result and MCP tool.

Also:

- `gapp ci setup <new> --copy-of <existing> [--project <p>]` starts a new
  deployment from an existing one (same repo and gapp.yaml keys; its own
  id; no domain, history or secret values), which is how environments
  and multiple instances work. `gapp ci rename <old> <new>` changes the
  name only. `id` (what the GCP resources are keyed by) defaults to the
  name, takes the next free variant on a project, is at most 27
  characters, and shows only with `--verbose`.
- Output leads with the deployment and what happened, then
  `Next: <exact command>`; the fleet repo, files, topic, variables and
  id appear only with `--verbose` or when they are the problem. `gapp ci
  --help` and the README tell the story from nothing to first deploy.
  `--json` on every `ci` command prints the result dict (the same one
  the MCP tool returns) and nothing else.
- `gapp ci status <name>` is GitHub only and fast; `--live` dispatches a
  new read-only status workflow (`gapp-status.yml`, installed by `ci
  init`) that runs `gapp status` for the deployment on a runner with the
  project's deploy identity and returns the service state. Nothing is
  stored in the fleet repo. `gapp status` and `gapp_status` take an
  explicit `--project`.
- Every failure is a plain sentence with the exact fix. Something is
  reported missing only when GitHub confirms it; otherwise "Couldn't
  check <thing>: GitHub returned <status>: <message>" with the request
  that failed, and a 404 names both readings (it doesn't exist, or your
  login can't see it).
- `gapp status` reports the direct system only and never crashes: with
  no usable Google Cloud identity it says so and names the login command;
  without a `gapp.yaml` it says what to run.
- `scripts/release.py` accepts release candidates (`X.Y.ZrcN`, PEP 440),
  which tag as `vX.Y.ZrcN` so `gapp ci init`'s pin resolves.

## 3.9.0

- The CI repo holds one generic deploy workflow
  (`.github/workflows/gapp-deploy.yml`), one register workflow
  (`.github/workflows/gapp-register.yml`) and the data file
  `gapp/solutions.yaml`, all gapp-owned. `gapp ci init` installs them
  through the GitHub API and updates the workflows when a new gapp release
  changes them; the data file is created once and never overwritten. It
  also reports whether the repo holds `GAPP_ALLOWED_OWNERS`,
  `HOSTING_GITHUB_APP_ID` and `HOSTING_GITHUB_APP_PRIVATE_KEY`, with the
  `gh` commands to set them; it never sets them.
- `gapp ci setup --project <id> [--domain <d>]` registers a solution by
  dispatching the register workflow and reporting the run's result
  (`--no-watch` / `watch=False` returns after the dispatch). The run checks
  the project's Environment, the owner allowlist, the repo's reachability
  and that no other project holds the solution, then writes the entry
  with its own token, SHA-checked. The machine running `ci setup` needs
  neither gcloud nor a GitHub API write. Without `--project` the project
  is found by label when gcloud is present; otherwise the command stops
  and names the flag. `--out` is gone: nothing is rendered per solution
  any more.
- The first `gapp ci setup` on a project still needs gcloud: it creates
  the Workload Identity pool, provider, deploy service account and binding
  and records them in the CI repo as a GitHub Environment named after the
  project id (`GAPP_WIF_PROVIDER`, `GAPP_DEPLOY_SERVICE_ACCOUNT`). The
  deploy job runs in that Environment; the reusable deploy workflow gains
  an `environment` input and reads the two variables from it. This never
  runs from a machine without gcloud.
- `gapp ci trigger` dispatches the generic deploy workflow with the
  solution's name; a solution that still has its own per-solution
  workflow is dispatched through that file, with a note to register it.
- `gapp ci status` lists the registered solutions with project, domain
  and whether each project's Environment exists, the three variables, the
  gapp files, and solutions still on their own workflow; it names the gap.
- The hosting GitHub App's credentials have fixed names in the CI repo.
  The `--app-id-var` and `--app-key-secret` options of `gapp ci setup`
  (and the matching MCP parameters) are removed.
- Every gcloud call honours `gapp config account`: the provider, `gapp ci`
  and the secrets commands all run gcloud as the configured account, and
  the gcloud path of `gapp ci setup` stops by name when that account has
  no login instead of falling back to gcloud's active account.
- Checks a machine cannot perform (the Actions variables and secrets API
  behind a restrictive proxy) are reported as not checked rather than
  failed; the register and deploy runs perform them.

## 3.8.0

- CI deploys of private solution repos: the reusable workflow clones with a
  one-hour, read-only token minted from a GitHub App the operator installs;
  `gapp ci setup` detects a private repo and wires the app inputs.
- `gapp ci setup --domain` writes the custom domain into the workflow and
  keeps it on re-runs.
- `gapp deploy` refuses, before any build, to replace or remove a live
  domain mapping without `--replace-domain`, and to map a domain the
  deploying identity has not verified.
- `gapp status` reports the custom domain's state.
- Project label reads, project listing and token fetches raise with the
  cloud's own message instead of returning empty.
