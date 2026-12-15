# Wiki Update Log

## 2026-12-15

* **Update**: [vice-operator](/services/vice-operator.md) — new "Analysis egress" section. The
  operator now always blocks the private, shared and link-local ranges instead of a `/8` guessed
  from the kubernetes Service IP, which only protected the cluster when its pods and nodes fell in
  that `/8`. Site hosts on public addresses go in the new `vice_operator_blocked_cidrs`, and
  in-cluster targets in the new `vice_operator_egress_pod_exceptions`.
* **Update**: [substrate-operator](/services/substrate-operator.md) — the role installs a
  `de-agent-egress` NetworkPolicy on Substrate's egress gateway, so agents can no longer reach the
  DE's internal services; agents block the same site hosts as VICE.
* **Update**: [VICE Troubleshooting](/playbooks/vice-troubleshooting.md) — an in-cluster Keycloak
  is reached with a pod exception for the ingress controller rather than the whole pod CIDR, and
  existing analyses pick up a changed policy through `POST /regenerate-network-policies`.

## 2026-12-14

* **Update**: [Build and Deploy](/playbooks/build-and-deploy.md) — `build_release.yml` reads a
  descriptor's ref by repository path, so descriptors from a build pushed to a registry other than
  Harbor still rebuild. Services built from another service's repo are mapped in
  `service_source_repos`, which release rebuilds now honor too.
* **Update**: [substrate-operator](/services/substrate-operator.md) — the deploy refuses
  placeholder or short edge HMAC keys, passes `--user-suffix=@<uid_domain>`, and takes its
  certificate provider and PEMs from `substrate_operator_tls_*`, defaulting to the VICE settings.

## 2026-12-08

* **Update**: [Build and Deploy](/playbooks/build-and-deploy.md) — a build pushed to a registry
  other than Harbor now keeps the descriptor's `imageName` on `harbor.cyverse.org`. The deploy
  failed with "no tag provided for image" otherwise, since skaffold matches the descriptor to the
  role's `skaffold.yaml` artifact by that name.
* **New**: [substrate-operator](/services/substrate-operator.md) — the role that deploys
  substrate-operator, which runs interactive analyses as Agent Substrate actors so they can be
  suspended and resumed. Built from the app-exposer repo with its own Dockerfile path, deployed
  only on request since it needs Substrate in the cluster, and registered with app-exposer through
  vice-operator's registration tasks. `buildx-build.sh` now takes an optional Dockerfile path for
  images whose Dockerfile isn't at the root of the build context.

## 2026-11-17

* **New**: [Agent Substrate Local Evaluation](/playbooks/agent-substrate-local.md) — runbook for
  installing Agent Substrate v1.0.0 on the local k0s cluster with the gVisor and microVM sandbox
  classes: release images from ghcr.io, a host registry for demo images, in-cluster RustFS for
  snapshots, the `v1.0.0-k0s-local.patch` manifest changes and why each is needed, and manual
  microVM asset staging (upstream's installer stages them only to Google Cloud Storage off kind).
  Records that the kubelet's device-plugin directory ignores k0s's kubelet root directory.
* **Update**: [Local Single-Node Deployment](/playbooks/local-single-node-deployment.md) — added the
  firewalld step: `kube-bridge` must be in a trusted zone, or pod-to-pod traffic is rejected with
  `no route to host` while pod-to-host traffic still works, which makes it look like a
  NetworkPolicy fault. Also recorded that Agent Substrate v1.0.0 needs Kubernetes 1.36 or later
  (its `PodCertificateRequest`s are rejected by 1.35), that k0s 1.37 brings containerd 2.x whose
  drop-ins must use the version 3 config format, and that the bootstrap script can now be re-run
  after a failed start.
* **Update**: [Local Single-Node Deployment](/playbooks/local-single-node-deployment.md) — documented
  `bootstrap-local-k0s.sh --config`, which installs a k0s `ClusterConfig` at k0s's default path
  `/etc/k0s/k0s.yaml`, and `k0s-local-substrate.yaml`, which enables the pod-certificate feature
  gates Agent Substrate needs. Records the two failures that shaped it: a service naming a config
  in `/tmp` that vanished on reboot, and an etcd-backed `--single` cluster that would not start
  after a DHCP change (`peer not found`), hence the explicit `storage.type: kine`. Also records
  that applying a config to a running cluster takes two restarts before the kubelet picks up its
  feature gates.

## 2026-11-13

* **Update**: [Certificate Management](/playbooks/certificate-management.md) — removed the
  claim that the DE breaks without HAProxy in front of Traefik, which stopped being true
  with the move to the Gateway API: Traefik routes VICE hostnames itself instead of relying
  on the proxy to extract the subdomain. The DE UI, VICE, and user portal rows also no
  longer say those endpoints are inaccessible when Traefik is exposed directly; they now say
  an expired certificate is rejected by browsers wherever Traefik terminates TLS, which
  includes HAProxy in TCP passthrough mode. The
  HAProxy combined certificate section no longer describes HAProxy as the entry point for
  every bare-metal deployment, and the inventory no longer says Traefik's internal
  certificates must be valid behind HAProxy, which connects with `verify none`.

## 2026-11-12

* **Update**: [cert-manager](/infrastructure/cert-manager.md),
  [Certificate Management](/playbooks/certificate-management.md), and
  [ai-sandboxes-ui](/services/ai-sandboxes-ui.md) — new `certinext` certificate provider
  (ACME with external account binding, one-time manual DNS TXT validation), selectable per endpoint.

## 2026-11-10

* **Add**: [ai-sandbox-authenticator](/services/ai-sandbox-authenticator.md) — new page for
  the custom Keycloak first-login provider that creates CyVerse accounts for AI Sandbox
  users via portal-conductor.
* **Add**: [AI Sandbox Authenticator Keycloak Setup](/playbooks/ai-sandbox-authenticator-keycloak-setup.md)
  — admin-console steps (IdP mappers, first-login flow, execution config, login theme)
  that were previously undocumented anywhere.
* **Update**: [Keycloak](/infrastructure/keycloak.md) — cross-links to the new
  ai-sandbox-authenticator pages; notes that this piece of authentication config lives in
  the admin console, not Ansible.
* **Update**: [portal-conductor](/services/portal-conductor.md) — notes
  ai-sandbox-authenticator as a second consumer of the `/portal/*` endpoints, alongside portal2.

## 2026-11-09

* **Update**: [data-info](/services/data-info.md) — records the 1 GiB request and 2 GiB limit
  from #125, the Go runtime's soft memory limit at 85% of the container's, and the
  loopback-only pprof listener (`pprofaddr`) and how to take a heap profile through it.

## 2026-10-17

* **Update**: [data-info](/services/data-info.md) — a job killed mid-drain keeps its paths
  locked only until async-tasks' ten-minute stall timeout, not indefinitely.

## 2026-10-15

* **Remove**: data-info-next — the Go rewrite now deploys as [data-info](/services/data-info.md),
  so the side-by-side role, its page, its `source_repos` entry and its `source_repo_urls`
  override are gone.

## 2026-10-14

* **Update**: [data-info](/services/data-info.md) — the role now deploys the Go rewrite:
  `data-info.yml.j2` replaces `data-info.properties.j2`, the manifest takes data-info-next's
  probes, grace period and resources, and the JVM and `OTEL_*` settings are gone. The build
  ref is `data_info_git_ref` (default `main`). The iRODS pool is capped at six connections per
  replica (`maxtotalconnections`), with idle connections closed after a minute, because the
  Data Store's HAProxy refuses a node's connections past ten. Readiness no longer probes iRODS.

* **Update**: [VICE Image Caching](/playbooks/vice-image-cache.md) — added the manual-mirror
  mode used on EKS: `setup-ecr-repos.sh` and `mirror-images-to-ecr.sh` copy images into ECR,
  vice-operator rewrites mapped image refs at launch, and `repos.json` drives both. Notes the
  rollout restart needed after a mapping change.

## 2026-10-12

* **Update**: [ai-sandboxes-ui](/services/ai-sandboxes-ui.md) — added AMQP env vars
  (`AI2S_AMQP_URI`, `AI2S_AMQP_EXCHANGE_NAME`) to the config secret for notification
  support. The URI is built from the shared `de_amqp_*` variables; the exchange name
  defaults to `de` via `ai2s_amqp_exchange_name`.

## 2026-10-07

* **Update**: [data-info](/services/data-info.md) and [terrain](/services/terrain.md) — both
  Deployments now append `-XX:AOTMode=off` to `JAVA_TOOL_OPTIONS`. Their images ship a JDK 25
  AOT cache built on an AVX-512 host, and data-info was crashing with `SIGILL` on the pre-AVX2
  prod workers.
* **Update**: [data-info](/services/data-info.md) — the startup, liveness, and readiness probes
  now hit `/admin/config` instead of `/`, which opens an iRODS connection on every call.

## 2026-10-06

* **Update**: [ai-sandboxes-ui](/services/ai-sandboxes-ui.md) — added two new group vars for
  configuration settings: `ai2s_sandbox_attr` and `ai2s_sandbox_value`. These variables can
  be set to non-empty strings to filter apps displayed in the AI Discovery Lab by AVU.

## 2026-10-02

* **Update**: [cert-manager](/infrastructure/cert-manager.md) — the `external` provider now
  creates the endpoint's TLS Secret from a certificate and key supplied in inventory, and removes
  any leftover cert-manager Certificate of the same name.
  [Certificate Management](/playbooks/certificate-management.md) covers renewing them, and
  [Harbor](/infrastructure/harbor.md), [Keycloak](/infrastructure/keycloak.md), and
  [Grafana](/infrastructure/grafana.md) name their certificate and key variables.
* **Update**: [cert-manager](/infrastructure/cert-manager.md) — each public endpoint can now
  override `cert_manager_provider` with its own `*_tls_provider` variable, so a deployment can
  use Let's Encrypt for some hostnames and externally issued certificates for others. The Let's
  Encrypt ClusterIssuer is created when any endpoint uses it, and the portal and AI Discovery
  Lab create the DE's self-signed chain themselves when they need it.
  [Certificate Management](/playbooks/certificate-management.md),
  [Harbor](/infrastructure/harbor.md), [Keycloak](/infrastructure/keycloak.md),
  [Grafana](/infrastructure/grafana.md), and [Ingress](/infrastructure/ingress.md) name the
  per-endpoint variable. `cluster_issuers` validates every provider variable up front so a
  typo in a rarely run endpoint's provider is caught early.

## 2026-10-01

* **Update**: [cert-manager](/infrastructure/cert-manager.md) — described the new shared
  `tls_certificate` role that the ingress, Harbor, Keycloak, and Grafana roles now use to
  create their endpoint certificates. [Harbor](/infrastructure/harbor.md) cites it in place
  of the removed `certs.yml`, and [Grafana](/infrastructure/grafana.md) notes that the
  `external` provider no longer creates a Let's Encrypt certificate for Grafana.

## 2026-09-25

* **Update**: [Grafana](/infrastructure/grafana.md) — both dashboards now split usage into
  University of Arizona and other users (a verified portal email at `arizona.edu` or a
  subdomain), with fixed colors and new by-affiliation panels. The portal data reaches the
  DE datasource through `postgres_fdw` and a `grafana.ua_users` view in a `grafana` schema
  of the DE database; nothing is created in the portal database, and `grafana_ro` can read
  the view but not the email addresses behind it. [PostgreSQL](/infrastructure/postgresql.md)
  mentions the new schema in its Grafana pass.

## 2026-09-23

* **Update**: [Grafana](/infrastructure/grafana.md) — added the DE Resource Usage
  dashboard: jobs started and CPU hours consumed, stacked by job type. CPU hours are
  recomputed from `jobs` with `resource-usage-api`'s formula and split into hourly
  slices, so they can differ from what the subscriptions service billed; a job with no
  end date counts only while `Running`, after stuck `Submitted` jobs put a false
  192-hour daily baseline under QA. GPU hours are not recorded anywhere yet. The read-only role gained `job_types` and a column-level
  grant on `jobs` (`grafana_ro_db_columns`) that keeps job parameters and paths out of
  Explore. [PostgreSQL](/infrastructure/postgresql.md) describes the wider grant, and
  [cert-manager](/infrastructure/cert-manager.md) now lists the Grafana certificate
  that external access added.

* **Update**: [Keycloak](/infrastructure/keycloak.md) — added the Grafana client to
  the secret-rotation table, with a note that its secret is not pushed by
  `configure-services`: re-run `grafana.yml` and restart the Grafana Deployment.
  [Certificate Management](/playbooks/certificate-management.md) gained the Grafana
  TLS certificate in its inventory and namespace notes. The source docs
  (`docs/keycloak.md`, `docs/certificate-management.md`) and `ansible/README.md`
  were updated to match.

## 2026-09-22

* **Update**: [Grafana](/infrastructure/grafana.md) — documented
  `grafana_external_access`, which serves Grafana at `grafana_hostname` through
  its own Gateway and HTTPRoute and adds Keycloak login restricted to users whose
  `entitlement` claim includes one of `admin_groups`, with optional Admin and
  Editor group mappings. Notes that the Keycloak client has to be created by hand
  outside local deployments, and that group changes only apply at the next login.
  [Keycloak](/infrastructure/keycloak.md) gained the Grafana client in its
  client table.

## 2026-09-10

* **Update**: [Harbor](/infrastructure/harbor.md) — documented that the CyVerse
  registry runs in Harbor's `oidc_auth` mode, so `docker login` takes the per-user
  CLI secret from the Harbor UI's User Profile page rather than an account
  password. An account password fails with a bare `unauthorized:` and no detail,
  as does a username that differs from the one Harbor derived from the OIDC
  claim, so both are called out. Noted that the `harbor` role configures no
  authentication mode at all — `auth_mode` is set in Harbor, not through
  Ansible — and that automation should prefer a project-scoped robot account
  over a personal CLI secret, which breaks when regenerated.
  [Building and Deploying Services](/playbooks/build-and-deploy.md),
  `ansible/BUILD_DEPLOY.md`, and the `building-de-service-images` and
  `rebuilding-a-de-release` skills gained a pointer, since each told the reader
  to have a `docker login` in place without saying how to get one.

* **New**: [Running the Ansible Playbooks](/playbooks/running-ansible.md) — the
  repo root became a `uv` project (`pyproject.toml`, `uv.lock`) pinning
  `ansible`, `ansible-lint`, `kubernetes`, and `psycopg2-binary`, so
  `uv run ansible-playbook …` now works from anywhere in the repo with no
  install step. Recorded it alongside the two pre-existing options — a system
  Ansible install and the macOS system-Python `ansible_python_interpreter`
  override — since all three remain supported. Also captured that the `ansible`
  PyPI bundle already ships `community.crypto` and `community.postgresql`, which
  `ansible/requirements.yml` does not list, so under uv the `ansible-galaxy` run
  only supplies the two Galaxy roles. Linked from the runbooks that invoke
  `ansible-playbook` from a control machine:
  [Building and Deploying Services](/playbooks/build-and-deploy.md),
  [Deploying a Full DE Environment](/playbooks/full-deployment.md),
  [Local Single-Node Deployment](/playbooks/local-single-node-deployment.md),
  [General Operations Runbook](/playbooks/ops-runbook.md), and
  [Production Release Procedure](/playbooks/production-release.md).

## 2026-09-01

* **Update**: [Building and Deploying Services](/playbooks/build-and-deploy.md)
  — documented that cloning and building both assume a checkout's `origin`
  remote is the `cyverse-de` repository. Added a "Fork checkouts build from the
  fork" section: `source_repo_dir` defaults to the directory containing this
  repo, so a fork-based development tree is picked up by default, where missing
  upstream release tags and locally-resolved branch refs make builds fail or
  build the wrong tree. `ansible/BUILD_DEPLOY.md` and `ansible/clone_sources.yml`
  gained the same warning.

## 2026-08-28

* **Update**: [notifications](/services/notifications.md) — the service gained
  `email.smtp*` settings for reaching authenticated and TLS-only relays, so
  `smtpHost` is no longer hardcoded to `local-exim`. Added a "Reaching the
  relay" section covering the new `notifications_smtp_*` inventory variables,
  the two mutually exclusive pairs the service rejects at startup, why
  authentication requires one of the TLS settings, and why certificate
  verification usually needs nothing configured given `SSL_CERT_FILE`.
* **Update**: [Miscellaneous Utility Playbooks](/playbooks/misc-utility-playbooks.md)
  — local-exim is now the default path for outbound DE mail rather than the
  only one, since `notifications_smtp_*` can point notifications at an external
  relay directly.

## 2026-08-27

* **Update**: [portal2](/services/portal2.md) — recorded the deferred
  follow-ups from the August 2026 security audit: no CSRF synchronizer token
  (and logout CSRF via `GET /logout`), per-IP rate limiting that is
  best-effort because the edge forwards no usable client IP, container
  hardening without `readOnlyRootFilesystem`, seven dependency advisories
  needing breaking major bumps, and the inert honeypot fake-field detection.

## 2026-08-21

* **Update**: [Building and Deploying Services](/playbooks/build-and-deploy.md)
  — `git_ref` is now resolved to a commit, falling back to `origin/<ref>`,
  before the build worktree is created. A branch that existed only on the remote
  used to fail outright, because a bare name never resolves under
  `refs/remotes/origin/<name>`; only tags and the clone's default branch did.
  The source checkout still gains no local branch.

* **Creation**: Added data-info-next (removed 2026-10-15) — the Go
  rewrite of data-info, deployed beside the Clojure service with nothing routed
  to it so the shadow/diff harness can compare the two against a real data
  store. Temporary: at cutover the data-info role adopts its config template and
  manifest and this role goes away. Records the one thing it does differently
  and why — its pod gets a 120-second grace period and a `preStop` sleep,
  because on SIGTERM the service has to let each in-flight job post the terminal
  status that releases its path lock. Everything else is the house pattern: it
  builds through the shared `buildx-build.sh`, with `data-info` building from
  `main` where the Clojure tree lives and `data-info-next` from `golang` where
  the Go tree does, so neither branch carries the other's Dockerfile. Also notes
  that it is gated on
  `data_info_next_enabled`, which defaults to false, and is deliberately absent
  from the deploy-all list.

* **Update**: [Continuous Integration Builds](/playbooks/ci-to-qa.md) (was
  "Continuous Integration to QA"), plus the `build_json_dir` notes in
  [Building and Deploying Services](/playbooks/build-and-deploy.md),
  [Full DE Deployment](/playbooks/full-deployment.md) and
  [Operations Runbook](/playbooks/ops-runbook.md) — the `de-releases`
  repository is retired. Build descriptors are committed straight into each
  service role's `files/` directory in the deployments repo, which is also
  where deploys read them, so the `build_json_dir` override the QA inventory
  used to set is gone. Read the shared `skaffold-build.yml` at `v0.4.0` to
  describe what it actually does now, which turned up a second stale claim: it
  no longer emits the webhook that triggered the GoCD deploy, so a tag push
  builds and commits but does not deploy. That gap is flagged on the page
  rather than papered over.

## 2026-08-20

* **Creation**: Added [Production Release Procedure](/playbooks/production-release.md), summarizing the new `docs/production-release.md` — a scrubbed, repo-maintained version of the internal production release document. Corrected three points that had gone stale in the original: build descriptors now live in this repo rather than a `de-releases` checkout, there is no `deploy_service.yml`, and `timelord` / `vice-status-listener` are no longer deploy tags.

## 2026-08-18

* **Update**: [data-info](/services/data-info.md) — documents why a share can
  succeed without granting anything. `share-path` skips when the recipient
  already holds the requested permission, but it tests the aggregated
  (group-inclusive) permission while the share it skips would have written a
  direct ACL. Since every account is in `public` and home directories inherit a
  `public` read ACL, sharing under a home directory at read routinely skips: the
  request succeeds, the UI notifies, and the recipient never appears in the
  shared-with list. Records the consequence beyond the display — the access
  rests on the group membership that suppressed the ACL, so it disappears
  silently if that membership changes — plus how to confirm it from the
  `already-shared` reason, and why statting as the recipient is not a valid
  check.

* **Update**: [notifications](/services/notifications.md) — `notifications.db.uri`
  now renders from `de_db_name` rather than `notifications_db_name`. The
  username-qualification change had shipped without the repoint that is
  supposed to travel with it, so the service was still writing to the
  standalone database while qualifying usernames. Corrects the opening
  paragraph and the configuration section, which both still described the
  dedicated database as the one the service connects to.
* **Update**: [Merging the Notifications Database into DE](/playbooks/notifications-db-merge.md)
  — adds a recovery section for a half-completed cutover: what a
  qualification-without-repoint deploy does to the standalone database, why it
  then trips the `colliding_users` check on the next run, and how
  `notes/notifications-merge-collision-repair.sql` folds the duplicate user row
  back onto the bare one so the merge can be re-run. Notes that the service has
  to be repointed first or the duplicate returns.

## 2026-08-14

* **Add**: [Merging the Notifications Database into DE](/playbooks/notifications-db-merge.md)
  — covers `notifications_db_merge.yml`, which moves the standalone
  notifications database into `public.notifications` in the DE database.
  Documents the two identifier remappings the move requires: users by
  qualified username, which truncates at the first `@` before appending
  `uid_domain` the way `apps.user/append-username-suffix` does — so an account
  already named as an address resolves to its real DE account rather than to a
  `name@elsewhere.edu@iplantcollaborative.org` stray — and preferring the
  single-`@` row where the malformed double-`@` duplicate also exists;
  notification types by name against the lookup table that `de-database`
  migration `000055` puts in place of the old enum. Also covers the staging
  schema and why the rows are streamed rather than restored from the
  `pg_dump`, the handling of notification accounts the DE has never seen (real
  people are created, iplant-groups subject IDs are discarded), and the
  collision check that fails the load rather than merging two people's
  histories under one DE user. The username-qualification change to the
  service is called out as a precondition the playbook cannot itself check.
* **Update**: [notifications](/services/notifications.md) — noted that the
  dedicated database is being retired, and documented the new required
  `notifications.uid.domain` setting the service qualifies usernames with
  before any database lookup, along with the reason `outgoing_json` keeps the
  bare username the caller sent and why the change ships in the same deploy as
  the repoint rather than ahead of it.
* **Update**: [PostgreSQL](/infrastructure/postgresql.md) — flagged the
  `notifications` database as being folded into `de` in the database table.

## 2026-08-12

* **Remove**: `services/de-mailer.md` — de-mailer has been merged into
  [notifications](/services/notifications.md) and its role is gone from this
  repo. notifications was already the only publisher on `email.requests` and
  de-mailer the only consumer, so the pair was a closed loop across two
  deployments; de-mailer also had no database of its own, so absorbing it
  leaves notifications talking to just the notifications database.
* **Update**: [notifications](/services/notifications.md) — added an
  `## Email delivery` section covering the absorbed HTTP intake (now `POST
  /mail`, with `baseurls_iplant_email` repointed at
  `http://notifications/mail` so terrain, apps, and requests needed no
  change), the retained `email_requests` queue and why the broker hop was kept
  rather than short-circuited, the templates now shipped in the image, the
  three new required settings, and the `SIGTERM` drain that keeps a rolling
  deploy from re-sending mail that already went out. Carried over de-mailer's
  local-exim guidance, which has no other home: the placeholder `exim_*`
  defaults, the `host::port` host-list gotcha, and the SNAT/allowlist note.
* **Update**: [Miscellaneous Utility Playbooks](/playbooks/misc-utility-playbooks.md)
  — `local-exim.yml`'s description now names notifications as the service
  relaying through the deployment.
* **Update**: [resource-usage-api](/services/resource-usage-api.md) — the role
  now deletes the retired data-usage-api Deployment, Service, and config secret
  on deploy, matching the cleanup the other service merges do. Without it a
  leftover data-usage-api keeps competing for the data usage queues, whose
  names carried over, and nothing else would ever remove it now that its role
  is gone.
* **Remove**: `services/data-usage-api.md` — the service has been merged into
  [resource-usage-api](/services/resource-usage-api.md) and its role is gone
  from this repo. The two had converged on the same framework, the same DE
  database, and the same [subscriptions](/services/subscriptions.md) client
  written twice, and resource-usage-api already called data-usage-api over HTTP
  to build its `/summary` response — a round trip that is now an in-process
  call.
* **Update**: [resource-usage-api](/services/resource-usage-api.md) — documented
  the absorbed data usage endpoints, which kept their paths, and the two data
  usage queues, which kept their names so the existing durable queues carry
  over. Its config gains the ICAT database URI, zone, and root resources, so the
  `resource-usage-api-configs` secret now holds the ICAT password; the service
  validates at startup and exits on a missing setting, so the secret has to land
  before the pod rolls. Both services can run at once during cut-over: they act
  as competing consumers on the shared queues and the usage write is an
  idempotent `SET`. CPU limit raised from 100m to 500m and a 330s termination
  grace period added, since the pod now holds two database pools and runs data
  usage batches — which can occupy ICAT for minutes — alongside the
  latency-sensitive `/summary` endpoint. The OpenTelemetry env vars are gone;
  the service never installed a tracer provider, so they did nothing.
* **Update**: [terrain](/services/terrain.md) — added a
  `terrain.data-usage-api.base-uri` config line pointing at
  `baseurls_resource_usage_api`. Terrain's compiled-in default is
  `http://data-usage-api`, so without it terrain would keep calling a service
  that no longer exists. Its data usage routes are otherwise unchanged and stay
  gated on `data_usage_api_enabled`.
* Dropped data-usage-api from [subscriptions](/services/subscriptions.md)'s
  caller list and from the [service index](/services/index.md), and reworded the
  historical NATS reference in
  [Miscellaneous Utility Playbooks](/playbooks/misc-utility-playbooks.md).
* **Remove**: `services/event-recorder.md` — the service has been retired and
  its role is gone from this repo. Its consumer moved into
  [notifications](/services/notifications.md), which already published the
  events it was recording, so the queue hop between the two is now in-process.
  The role was removed separately; this catches the wiki up with it.
* **Update**: [notifications](/services/notifications.md) — documented the
  absorbed recording half: the v1 API publishes to the `de` exchange on
  `events.notification.update.<type>`, and an in-process consumer reads the
  durable `event_listener` queue, writes to the notifications database, and
  publishes both the `email.requests` message `de-mailer` consumes and the
  `notification.<user>` message the UI listens for. The queue
  name and binding still match the retired service, so the two are competing
  consumers during a rollout — deploy notifications and confirm it is recording
  before scaling event-recorder down. Also noted `email.request`
  (`email_support_dest`), now a required setting the service validates at
  startup. The role additionally deletes the orphaned `event-recorder`
  Deployment and `event-recorder-configs` secret, which the role removal left
  behind in running clusters.
* **Update**: `de-mailer` — the sole publisher on the `email.requests` routing
  key is now notifications rather than event-recorder.

## 2026-08-11

* **Remove**: `services/vice-status-listener.md` — the service has been retired
  and its role is gone from this repo. Its Deployment informer moved into
  [vice-operator](/services/vice-operator.md) in May, so every cluster now
  publishes its own VICE status updates instead of one worker covering only the
  local cluster — which is what multi-cluster required. The two ran side by side
  in QA for about three months; the standalone listener was emitting four or
  five duplicate `Running` updates per analysis against the operator's one.
* **Update**: [vice-operator](/services/vice-operator.md) — documented the
  status publisher behind `--status-listener-url`: a leader-elected informer on
  `app-type=interactive` that POSTs `Running` once a Deployment has an available
  replica and `Succeeded` when it is deleted, gated on the
  `vice-operator-status-publisher` lease so extra replicas don't duplicate
  updates. One behavior change came with the retirement: the old listener
  published `Running` the moment the Deployment object appeared, so analyses now
  stay in `Submitted` through image pull and report `Running` when the pod is
  actually ready. [app-exposer](/services/app-exposer.md)'s reconciler remains
  the five-minute backstop.
* **Update**: [app-exposer](/services/app-exposer.md) — the role now deletes the
  retired `vice-status-listener` Deployment and `vice-status-listener-configs`
  secret; those cleanup tasks can be dropped once every deployment has rolled
  past the merge release. There was no Service to remove.
* Dropped vice-status-listener from the cut-over redeploy list in
  [job-status](/services/job-status.md) — only app-exposer's config embeds
  `vice.job-status.base` now — and swapped it for vice-operator as the
  `replicas: 1` example in the
  [Operations Runbook](/playbooks/ops-runbook.md).

## 2026-08-10

- Removed `services/email-requests.md`: the email-requests service has been
  merged into `de-mailer`, which now consumes the `email_requests` AMQP queue
  directly, and its role is gone from this repo.
  Rewrote `services/de-mailer.md` to cover the absorbed consumer, the new
  `amqp:` config block, the dropped OpenTelemetry wiring, and the role's
  cleanup tasks for the retired Deployment and Secret. Noted in
  `services/event-recorder.md` that it is the sole publisher of
  `email.requests` and now feeds de-mailer directly.
* **Remove**: `services/timelord.md` — timelord has been merged into
  [app-exposer](/services/app-exposer.md), which now enforces VICE analysis
  time limits from a background worker in its own process, and the role is gone
  from this repo. timelord was already an app-exposer satellite: it held no
  Kubernetes client of its own, ran under the `app-exposer` service account,
  and called back into app-exposer over HTTP to terminate anything. Its Service
  existed only for expvar probes and nothing in the DE called it.
* **Update**: [app-exposer](/services/app-exposer.md) — added the analysis
  time-limit section covering the expiry warnings, the periodic reminder, the
  save-and-exit termination path, and marking vanished analyses Completed. The
  config template needed no change: it already carried the `amqp`,
  `iplant_groups`, and `notification_agent` sections, since every job-services
  config in this repo renders from the same shared template. The role now also
  deletes the retired `timelord` Deployment, Service, and `timelord-configs`
  secret; those cleanup tasks can be dropped once every deployment has rolled
  past the merge release. The `timelord` AMQP queue name is deliberately kept so
  the existing queue and its bindings carry over.
* Repointed the timelord references in [job-status](/services/job-status.md)
  (both the caller list and the cut-over redeploy list) at app-exposer, and
  dropped the stale "identical to the user-info/timelord copy" note from the
  since-deleted `vice-status-listener` page.

## 2026-08-07

- Removed `services/qms.md`: the QMS service has been merged into
  [subscriptions](/services/subscriptions.md), and its role is gone from this
  repo. Updated `services/subscriptions.md` to cover the merged `/v1` API, the
  `terrain.qms.base-uri` wiring, and the migrations that now live in the
  subscriptions repo.
- Documented `qms_cleanup.yml` in `playbooks/misc-utility-playbooks.md`.
- Repointed QMS links in `services/app-exposer.md` and `services/async-tasks.md`
  at subscriptions; noted the dropped `baseurls_qms` in
  `services/resource-usage-api.md`; named the new migration source in
  `infrastructure/postgresql.md`.

## 2026-08-06

* **Remove**: apply-labels, check-resource-access, and get-analysis-id — the three build-only service roles are retired from the deployments repo (never wired into `deploy_it.yml`; nothing consumes their images). Their `build_it.yml` blocks, `source_repos` entries, role directories, and wiki pages are gone, and deleting the role directories also drops them from `build_release.yml`'s auto-discovery.
* **Add**: [job-status](/services/job-status.md) — the job-status-listener, job-status-recorder, and job-status-to-apps-adapter services were merged into a single `job-status` service (new `cyverse-de/job-status` repo, one deployment running api/recorder/propagator components). The three per-service pages are retired. The new role renders a trimmed `job-status.yml` config instead of the shared jobservices template, and the propagator now claims rows with `FOR UPDATE SKIP LOCKED`, so `replicas: 2` is safe for the whole pipeline. Cross-references updated in [app-exposer](/services/app-exposer.md), [async-tasks](/services/async-tasks.md), the since-deleted `vice-status-listener` page, [Ingress](/infrastructure/ingress.md), [Kubernetes Cluster](/infrastructure/kubernetes-cluster.md), [Keycloak](/infrastructure/keycloak.md), [Argo Resources](/playbooks/argo-resources.md), [Batch Analyses Troubleshooting](/playbooks/batch-analyses-troubleshooting.md), [Local Single-Node Deployment](/playbooks/local-single-node-deployment.md), and [Operations Runbook](/playbooks/ops-runbook.md); `baseurls_job_status_listener` is now `baseurls_job_status` and the NodePort variable is `job_status_nodeport` (still 31342).

## 2026-08-04

* **Update**: [PostgreSQL](/infrastructure/postgresql.md) — the locale pre-flight is scoped to runs that create databases again. It had been given `apply: tags: update-databases` on the reading that a dynamic include needs it for its children to run under `--tags`, which is true in general but wrong here: every `postgresql_db` task the check guards is untagged and so is filtered out of a `--tags update-databases` run anyway. The result was a migrations-only pass against production aborting on a `keycloak` database created before the switch to ICU — over a reconciliation no task in scope was going to attempt. The check now carries no tags of its own and inherits the play's. Also recorded that `grafana.yml` is the exception on the other side: its create task is tagged `update-databases` while `grafana_db_name` is absent from `postgresql_init_managed_databases`, so it is neither checked nor deferred.

## 2026-08-03

* **Update**: [vice-operator](/services/vice-operator.md) — `vice_operator_ca_bundle_configmap` now records which images can honour it. Merging `main` took the app-exposer and vice-operator build descriptors back to the `v2026.08.04` release, which predates the CA-bundle merge (app-exposer PR #164), so the flag the role renders does not exist in the image it pins: the operator exits at startup on an unknown flag and crash-loops. Nothing here is wrong for QA or production, where `de_ca_bundle_configmap` is empty and the flag is never rendered, but a deployment with a private CA sets it and gets a failure whose message names neither the release nor the variable. The page previously described the flag as unconditionally available.

## 2026-07-31

* **Update**: [Local Single-Node Deployment](/playbooks/local-single-node-deployment.md) and [VICE Troubleshooting](/playbooks/vice-troubleshooting.md) — from a second rebuild. The teardown's grace period was time-based and so could not tell a slow namespace from a wedged one: the DE namespace takes minutes on its own, because the database's volumes go with it, so the period expired on every run, printed twenty `FAILED - RETRYING` lines and an `[ERROR]` for an outcome that was expected and already handled, and spent five minutes doing it. What distinguishes wedged from slow is whether anything still holds a finalizer, which the next task reads directly, so the wait is now only long enough for controllers to finish — the phase went from five minutes and an error to fifty-six seconds and none. Also recorded that polling `/loading/status` is what performs the VICE route swap: a browser does it because the loading page polls, and `curl` against `/` alone shows the loading page forever and looks exactly like a stuck launch.
* **Update**: [Local Single-Node Deployment](/playbooks/local-single-node-deployment.md) and [vice-operator](/services/vice-operator.md) — a full teardown-and-rebuild, taken through to a working VICE analysis, turned up four more. app-exposer schedules onto the rows in the `operators` table and does not discover anything, so the deployed, healthy vice-operator was invisible and a launch failed with `no operators configured`; `vice_operators_values` had been declared for exactly this and never had a consumer, so the vice-operator role now registers through app-exposer's admin API. terrain's Keycloak admin client has to live in the **master** realm, since terrain builds its token URL against `realms/master` by name — a client of the same name in the DE realm is never used, and the mismatch surfaces as `session: invalid_client` inside `/secured/bootstrap`. `postgresql_init` connects to the database's ClusterIP from the control machine, which works only after kube-proxy programs the rule, so the `cnpg` role now waits on the connection rather than on an object's status. And released PersistentVolumes are deleted while their provisioner still exists, since the infra phase removes it moments later.
* **Update**: [Copying Apps Between DE Instances](/playbooks/app-export-import.md) — two things found by running the imported `DE Word Count` end to end. Its `FileOutput` parameter was appended to the command line as a positional argument, so the step ran `wc <input> wc.out`, GNU `wc` exited 1 on the file that did not exist yet, and the analysis failed at the exit handler reporting `sending final status` — a message about the step after the one that actually failed. Removing the parameter makes it complete, with the counts in `logs/step-0.stdout.log`. Separately, an edited bundle cannot be re-imported: the exported parameter IDs are carried verbatim and collide on `parameter_values_pkey` even under a new app version, so an edit to `roles/de_apps/files/apps/*.json` only reaches a DE that has not imported that app yet.
* **Update**: [Local Single-Node Deployment](/playbooks/local-single-node-deployment.md) — `local.yml` now runs `argo_resources`. `de_apps` imports `DE Word Count` by default and that tool mounts the `wc-data` secret, so without it a freshly built DE accepted an analysis and failed it with `secrets "wc-data-latest" not found`, naming neither the tool nor the missing role. The local inventory already set `argo_resources_secrets`, which had no effect while nothing ran the role.
* **Update**: [Local Single-Node Deployment](/playbooks/local-single-node-deployment.md) — three teardown failures found by running it, all of which left the cluster in a state the next `local.yml` could not install onto. `argo-events` wedged permanently, because its `EventBus`, `EventSource` and `Sensor` finalizers are cleared only by a controller the namespace deletion had already removed; the 600-second wait then failed the task, and with it every task after it, so the CRD cleanup never ran. `tasks/teardown-namespaces.yml` now deletes those resources while their controllers are alive and, for anything left, patches the finalizers away — which also recovers a namespace an earlier run already wedged. The Gateway API `ValidatingAdmissionPolicy` survived too and refuses CRDs older than v1.5.0, so the next run died inside the traefik chart with a message naming neither the policy nor the teardown; `hub.traefik.io` CRDs survived because the group list is matched exactly and only named `traefik.io`. Both are now removed by name.
* **Update**: [Local Single-Node Deployment](/playbooks/local-single-node-deployment.md) — recorded that a dynamic `include_tasks` needs `apply: tags:` for its children to run under `--tags`. Without it the include is evaluated, prints `included: ...`, and every task inside is filtered out, so `--tags de`/`--tags infra` reported success having deleted nothing.
* **Update**: [Deploying a Full DE Environment](/playbooks/full-deployment.md) — how the `kubeconfig` var actually selects a cluster, and that a cluster-touching task with neither `environment: KUBECONFIG` nor a `kubeconfig` argument silently falls through to the operator's shell. `kubernetes_irods_csi_driver` was doing exactly that for its helm release and both restart tasks — installing the CSI driver into whichever cluster the environment named while the rest of the play worked on the intended one.
* **Update**: [Local Single-Node Deployment](/playbooks/local-single-node-deployment.md) — the CA blocks are now shared partials under `ansible/templates/partials/` rather than a copy per manifest, and the section records why that resolves: `<playbook_dir>/templates/` is on the Jinja search path for every template rendered during a play, whichever role owns the `.j2` file. It also records the coupling the extraction exposed. `service_configurations` appends `-Djavax.net.ssl.trustStore` to the shared `java-tool-options` keys, reaching every JVM service at once, but only terrain carried the init container that builds that trust store — and a JVM pointed at a trust store that is not there falls back to its image's `cacerts` silently, so nine services had the CA mounted and ignored. All ten now carry it, and `grouper` is dropped from the keys that get the flags because `grouper_init` hardcodes its own `JAVA_TOOL_OPTIONS` and never reads that key.
* **Update**: [PostgreSQL](/infrastructure/postgresql.md) — the locale pre-flight now runs once per database server. Keycloak's database is created against `keycloak_db_login_host`, which need not be `db_login_host`, and a database absent from the server being queried simply does not come back — so a single pass reported the other host's databases as fine whatever state they were in. `local-teardown.yml` drives its database and role drops from the same per-server structure.
* **Update**: [Building and Deploying Services](/playbooks/build-and-deploy.md) — documented `deploy_wait`, `deploy_continue_on_error` and `deploy_wait_timeout`, which `deploy_it.yml` reads but nothing described. The second matters most: a role failing inside a `roles:` list aborts the play, so without it one broken service leaves everything after it undeployed while the run reads as a partial success.
* **Update**: [vice-operator](/services/vice-operator.md) — the VICE namespace's CA ConfigMap has one owner again. `k8s_de_reqs` was publishing it into `vice_ns` as well as the DE namespace while the vice-operator role published the same object under its own variable and a hardcoded `ca.crt` key; with the two names allowed to differ that is one object reconciled by two roles. `k8s_de_reqs` now covers only the DE namespace, and the operator's key, mount path and `--ca-bundle-key` flag all derive from `de_ca_bundle_key`/`de_ca_bundle_mount_path`.
* **Update**: [vice-operator](/services/vice-operator.md) and [VICE Troubleshooting](/playbooks/vice-troubleshooting.md) — the third failure mode behind the first local VICE launch, and the one that needed a code change: `vice-proxy` reached Keycloak but rejected its certificate, because the CA distribution the DE services get is templated in this repo while an analysis pod's spec is built by the operator, which had no way to express a mount. app-exposer now takes `--ca-bundle-configmap`/`--ca-bundle-key` and mounts the CA into the sidecar at `/etc/de-ca` with `SSL_CERT_FILE`; vice-proxy itself needed nothing, being a cgo-free Go binary that sets no `RootCAs` of its own. `vice_operator_ca_bundle_configmap` now feeds both the operator and the sidecars, which works because the ConfigMap already lives in `vice_ns` and analyses run there too. Unset, no volume, mount or variable is added, so nothing changes for a deployment with publicly trusted certificates. Also noted in the [local runbook](/playbooks/local-single-node-deployment.md), whose CA section otherwise implies the service manifests cover everything.

## 2026-07-30

* **Update**: [VICE Troubleshooting](/playbooks/vice-troubleshooting.md) — two failure modes found while launching the first VICE analysis on a local cluster, both of which leave a perfectly healthy analysis unreachable. First, the route-to-Gateway attachment: the operator creates its own `vice` Gateway when `vice_operator_skip_gateway_creation` is unset, and that Gateway has only an HTTP listener, so every analysis URL is unreachable over `https://`, falls through to the wildcard route's default backend, and the loading page's status endpoint — which is what performs the swap from the loading service to the analysis service — is never called. The page then waits forever. Second, `vice-proxy` failing to reach Keycloak: analysis pods run under a default-deny egress policy, and because a NetworkPolicy is evaluated after DNAT, an `ipBlock` naming a Service's ClusterIP never matches — the new `vice_operator_egress_cidr_exceptions` exists for deployments where a DE hostname resolves to an in-cluster address. Both are recorded with the commands to tell them apart.

* **Update**: [Copying Apps Between DE Instances](/playbooks/app-export-import.md) — documented the new `de_apps` role and `import_apps.yml`, which import a set of app bundles into a deployment so a new install has something runnable: the app listing is otherwise empty, because the three apps the `de-database` migrations seed have no rows in the permissions service and appear nowhere. The bundles moved from `scripts/appei/` into `ansible/roles/de_apps/files/apps/`, `de_apps_bundles` chooses which to import and how public each is, and the role must follow `bootstrap_portal_admin.yml` — creating an app needs an account that already has a DE workspace. Also recorded that `requests` reads its own CA bundle rather than the system trust store, so a private-CA deployment has to set `de_apps_ca_bundle`. Added it to the [local runbook's](/playbooks/local-single-node-deployment.md) bring-up sequence and prerequisites (`uv`), and to the [utility playbook catalog](/playbooks/misc-utility-playbooks.md).

* **Update**: [Local Single-Node Deployment](/playbooks/local-single-node-deployment.md) — corrected the CA distribution section: `SSL_CERT_FILE` is an OpenSSL variable, so Node needs `NODE_EXTRA_CA_CERTS` and python-requests `REQUESTS_CA_BUNDLE`, and setting only the first leaves those services with the certificate mounted and ignored. Records the symptom, since it names nothing about certificates — sonora's authorization-code exchange fails and login ends at a bare `403 Access denied` after Keycloak has already accepted the credentials — plus a one-liner for checking a running pod directly.
* **Update**: [RabbitMQ](/infrastructure/rabbitmq.md) — documented why `rabbitmq_k8s_version` is pinned to 3.x: RabbitMQ 4 raised the minimum negotiated `frame_max` to 8192 while sonora's client proposes 4096, so every connection is closed during negotiation and only the broker logs why.
* **Update**: [Local Single-Node Deployment](/playbooks/local-single-node-deployment.md) — rewrote the private-CA consequence now that it is handled rather than hypothetical. `de_ca_bundle_configmap` publishes the certificate and mounts it into the ~20 services that call a DE endpoint over HTTPS; without it terrain rejects every authenticated request with a `SunCertPathBuilderException` that surfaces as a 500 naming no certificate. Records that Go services use `SSL_CERT_FILE` while JVM services need an init container building a `cacerts` copy, since a JVM cannot read a PEM. Also documented the two follow-up playbooks: `argo_resources_secrets` selecting which per-tool secrets an inventory can actually create, and `bootstrap_portal_admin.yml` writing to LDAP, the portal database, iRODS and the DE in turn — plus `portal_conductor_irods_admin_user`, whose default of `rods` does not exist in the reused zone and fails after the user has already been created.
* **Correction**: [Local Single-Node Deployment](/playbooks/local-single-node-deployment.md) — the TLS section claimed `trust anchor --store` also covered the NSS store Firefox and Chrome read through p11-kit. That holds only for distro-packaged builds; a Flatpak or Snap browser is sandboxed away from `/etc` and cannot see the host's trust configuration at all, so the root has to be imported into each browser profile with `certutil`. Added the command and the note that a browser warning while `curl` verifies is this rather than a deployment fault. `scripts/generate-local-ca.sh` printed the same wrong claim and now prints both steps.
* **Update**: [Building and Deploying Services](/playbooks/build-and-deploy.md) — documented why a deploy always restarts its service even with nothing to change: skaffold stamps a per-invocation UUID `skaffold.dev/run-id` onto the pod template, which is a spec change and therefore a rollout, so an untagged `deploy_it.yml` restarts the whole DE. Recorded as behaviour to know rather than something to suppress — redeploying to restart is often what is wanted, since changing the `configs` Secret does not restart anything by itself — with a note on how to override the label if a no-op re-run needs to be free.
* **Update**: [Local Single-Node Deployment](/playbooks/local-single-node-deployment.md) — the bring-up sequence now leads with the single untagged `ansible-playbook -i "$INVENTORY" local.yml`, which is what the play ordering was built for; the tag table is presented as the way to re-run a part of it, or to go step by step the first time on a machine. This followed a fix: `keycloak_install` and `keycloak_config` were gated on `'keycloak' in ansible_run_tags`, which is false on an untagged run (Ansible sets the variable to `['all']`), so a full run brought up the entire DE with no Keycloak behind it. `image-cache` remains the one thing an untagged run skips, and the page now says so explicitly.
* **Update**: [Local Single-Node Deployment](/playbooks/local-single-node-deployment.md) — added a "Tearing down" section covering the two teardowns and when each is right: `local-teardown.yml` keeps the cluster and its ~11 GiB image cache and is the fast loop, while `scripts/bootstrap-local-k0s.sh --reset` is the only one that proves a bring-up works from nothing. Records why namespace ordering matters — deleting them before the storage provider lets the hostpath provisioner reclaim each volume, which `k0s reset` cannot do, so the reset script now clears `/var/openebs/local` itself.
* **Update**: [Local Single-Node Deployment](/playbooks/local-single-node-deployment.md) — added a "The database" section for the new `local_db_provider`, which chooses between running PostgreSQL in the cluster under CloudNativePG (the default) and using one on the workstation. The `cnpg` path removes the host PostgreSQL preparation entirely, including the `ip_nonlocal_bind` trap, and ties database lifetime to cluster lifetime. Documents why the role publishes its own Service rather than the operator's `<cluster>-rw` — the name has to match `groups['dbms'][0]` and the ClusterIP has to be pinnable — and corrects the bring-up table, where `de-reqs` now has to precede `setup-databases` because it creates the database server.
* **Update**: [RabbitMQ](/infrastructure/rabbitmq.md) — explained why the `rabbitmq_k8s` pod template pins `spec.hostname`. RabbitMQ keys its Mnesia database on the node name, which derives from the hostname, so a default (pod-name) hostname meant every reschedule started from an empty database and orphaned the previous one on the volume; clients then failed with `(403) username or password not allowed`, which points at credentials rather than a broker that lost its state.
* **Update**: [Local Single-Node Deployment](/playbooks/local-single-node-deployment.md) — rewritten host preparation after rebuilding the cluster from bare metal to test the runbook end to end. The k0s install, kubeconfig, and kubelet plugin directories collapse into `scripts/bootstrap-local-k0s.sh`; the root CA into `scripts/generate-local-ca.sh`; the `/etc/hosts` entry disappears with `db_login_host`; and the stale-database check becomes a pre-flight assertion. Records the one genuine failure the rebuild exposed: PostgreSQL cannot bind the CNI bridge address at boot because the interface does not exist yet, warns rather than failing, and silently serves loopback only — so `net.ipv4.ip_nonlocal_bind` is now a documented requirement. The portal `account_*` seeding step is gone: `portal2` migration `00003_reference_data` covers it.
* **Update**: [PostgreSQL](/infrastructure/postgresql.md) — documented `db_login_host`/`keycloak_db_login_host`, which separate the name the control machine connects to from the one rendered into pod database URIs (both default to the `groups[...][0]` value), and the new `postgresql_init` pre-flight that fails naming any database whose locale provider it cannot reconcile instead of aborting on `Changing ICU_LOCALE is not supported`. Every role the pass creates is now declared `role_attr_flags: LOGIN`.

## 2026-07-29

* **Update**: [Grafana](/infrastructure/grafana.md) — fixed the provisioned DE datasource, which had `database` at the top level of the datasource entry instead of under `jsonData`. That populates only the deprecated `data_source.database` column, and while Grafana's backend falls back to it (so queries and the health check both passed), the UI reads `jsonData.database` — so the datasource showed up with no database configured and couldn't be used from a dashboard. Added a "Where the datasource is" section covering that trap, the assertion that actually catches it, and the fact that a provisioned dashboard has no datasource picker in its top bar because the datasource is pinned per panel. Same note added to the Grafana section of `ansible/README.md`.

## 2026-07-28

* **Addition**: [Local Single-Node Deployment](/playbooks/local-single-node-deployment.md) — a runbook for the new `local.yml` playbook, which stands up a full DE on a pre-existing single-node k0s cluster. Covers why it is a separate playbook rather than `kubernetes.yml` with things switched off (several of that playbook's plays build the cluster, reconfigure nodes over SSH, or need sudo), the three new roles that stand in for out-of-cluster infrastructure (`local_node_prep`, `local_db_endpoint`, `rabbitmq_k8s`), the host preparation that can't be automated, the tag-by-tag bring-up order, and the two consequences worth knowing up front: data search stays empty because no iRODS instance publishes to the local broker, and analyses write into whatever zone is reused.
* **Update**: [Miscellaneous Utility Playbooks](/playbooks/misc-utility-playbooks.md) and `de-mailer` — documented the new `local-exim.yml` playbook, which deploys the local-exim mail relay on its own instead of through `--tags de-reqs` (which also re-runs the namespace, cert-issuer, timezone, and Harbor pull-secret tasks). It imports the same task file the `k8s_de_reqs` role uses, so the two paths can't drift. Recorded the hazard that prompted it on the de-mailer page: the `exim_*` role defaults are non-functional placeholders, and `exim_smarthost`'s `127.0.0.1:25` default points exim at itself, so an environment that never set it accepts mail from de-mailer and then fails to route it. The playbook asserts a non-loopback smarthost before applying.
* **Update**: `de-mailer` and [Portal Exim Mail Relay](/playbooks/portal-exim.md) — corrected the documented `exim_smarthost` format. It feeds exim's `route_list ... byname`, so it is a host list in which a single colon separates hosts and a port needs a second one (`host::port`); the previously documented `host:port` form silently appends a bogus second host that exim resolves to `0.0.0.25` and tries on failover. Fixed the same guidance in the `exim_smarthost` role default and the example inventory. Also recorded on the de-mailer page that the relay pods reach the smarthost SNAT'd as their node IP, so the upstream allowlist must cover the cluster nodes.
* **Update**: [cert-manager](/infrastructure/cert-manager.md) — documented the new `cluster_issuer_default_type` variable (`selfSigned` default, or `ca`). With `ca`, `default-cluster-issuer` is backed by an existing CA keypair loaded from the control machine instead of a generated root, so the ordinary `selfsigned` chain issues certificates that chain to a root the clients already trust. It is orthogonal to `cert_manager_provider`, and it puts the CA private key in a Secret in the `cert-manager` namespace.
* **Update**: [RabbitMQ](/infrastructure/rabbitmq.md) — noted that `rabbitmq.yml` and `rabbitmq_configure.yml` both act on a host (packages plus `rabbitmqctl` over SSH under become) and so cannot target a broker running as a pod, and documented the new `rabbitmq_k8s` role as the in-cluster alternative, including what happens to [dewey](/services/dewey.md)/[infosquito2](/services/infosquito2.md)/info-typer when `irods_amqp_host` points at a broker no iRODS instance publishes to.
* **Update**: [OpenEBS](/infrastructure/openebs.md) — the `openebs-hostpath` StorageClass is not annotated as the cluster default, and [openldap-docker](/services/openldap-docker.md)'s volume claim template omits `storageClassName`, so its PVC pends forever on a cluster with no default class. [Longhorn](/infrastructure/longhorn.md) sets `persistence.defaultClass`, which is why it only shows up after switching.
* **Update**: [OpenSearch](/infrastructure/opensearch.md) — flagged that `opensearch_storage_class` defaults to `longhorn` and must be overridden on OpenEBS clusters; the failure mode is a silently pending PVC.
* **Update**: [PostgreSQL](/infrastructure/postgresql.md) — `groups['dbms'][0]` is interpolated into every rendered database URI *and* used as `login_host` from the control machine, so it has to resolve to the same server in both places. Documented the selector-less Service plus EndpointSlice and `/etc/hosts` arrangement that satisfies both when the database runs on a cluster node.
* **Update**: [HAProxy](/infrastructure/haproxy.md) — added the TLS passthrough variant. `ui_haproxy` terminates TLS, which prevents Traefik from seeing SNI and therefore from routing per-analysis VICE hostnames; `mode tcp` straight through to `traefik_https_port` is required, at the cost of HAProxy no longer setting `X-Forwarded-*`.
* **Update**: [Ingress](/infrastructure/ingress.md) — `traefik_http_port`/`traefik_https_port` are overridable, and because the Helm release name and namespace match, the role upgrades an existing Traefik install in place rather than installing a second one.
* **Update**: [Full Deployment](/playbooks/full-deployment.md) — pointed at `local.yml` for clusters that already exist.
* **Update**: [Bootstrap Portal Admin](/playbooks/bootstrap-portal-admin.md) — documented that the play fails on a fresh portal database because the `account_*` lookup tables are empty (the migrations are schema-only), with the list of tables that need a `Not Provided` row. Self-registration hits the same tables and returns a 500.

## 2026-07-27

* **New**: [Grafana](/infrastructure/grafana.md) — first metrics dashboards for the DE. The new `grafana` role installs the upstream Helm chart opt-in (`when: "'grafana' in ansible_run_tags"`, plus a standalone `grafana.yml`), with a bootstrap admin account, a read-only PostgreSQL datasource on the DE database, and a provisioned DE Logins dashboard built from `public.logins`. Grafana keeps its own state in a `grafana` database rather than a PVC, so the pod is disposable. Documented the two database roles and why they're separate, the `$__env{}` indirection that keeps both passwords out of the chart's ConfigMaps, and the timezone reasoning behind pinning the dashboard to UTC — `logins.login_time` is a naive `America/Phoenix` wall clock, and converting it to true instants would push post-17:00 logins into the next day's bucket. Added `grafana` to the opt-in tag list in [Full Deployment](/playbooks/full-deployment.md).
* **Update**: [PostgreSQL](/infrastructure/postgresql.md) — added the Grafana database to the `setup-databases` feature-toggle list and the operator database table, and noted that the Grafana pass is the only one that grants table privileges rather than just creating a role and a database.

## 2026-07-24

* **Removal**: Deleted the NATS infrastructure page — NATS has been retired from the DE. It carried the QMS request/reply traffic between terrain, data-usage-api, resource-usage-api, and [subscriptions](/services/subscriptions.md), and all four now use the subscriptions HTTP API, so the `nats` role, the `nats_urls`/`NATS_URLS` config plumbing, and subscriptions' NATS mounts are gone. Dropped the NATS section from [Certificate Management](/playbooks/certificate-management.md) and the NATS check from the [Ops Runbook](/playbooks/ops-runbook.md), removed the NATS references from [Kubernetes Cluster](/infrastructure/kubernetes-cluster.md), [Building and Deploying Services](/playbooks/build-and-deploy.md), and [Full Deployment](/playbooks/full-deployment.md), and documented the new `nats_cleanup.yml` in [Miscellaneous Utility Playbooks](/playbooks/misc-utility-playbooks.md). The argo-events EventBus is a separate NATS instance and is untouched.
* **Update**: `services/data-usage-api.md` and [resource-usage-api](/services/resource-usage-api.md) — both now reach [subscriptions](/services/subscriptions.md) over HTTP instead of NATS, so removed their NATS secret mounts, the `nats-configuration` volume, and the `DISCOENV_NATS_CLUSTER` env from the deployments, passing `--subscriptions-base-uri` (from `baseurls_subscriptions`) instead. Rewrote [Certificate Management](/playbooks/certificate-management.md)'s NATS section: subscriptions is now the only NATS consumer, and since every caller uses its HTTP API, an expired NATS certificate no longer breaks QMS operations.

## 2026-07-23

* **Removal**: Deleted the qms-adapter service page — the service was retired from the repo. Nothing publishes to the `qms.usages` AMQP routing key it consumed; usage updates moved to NATS and the [subscriptions](/services/subscriptions.md) service in 2022. Dropped the cross-reference and the stale "exchanging updates over AMQP" description from the since-deleted `qms` page, and documented the new `qms_adapter_cleanup.yml` in [Miscellaneous Utility Playbooks](/playbooks/misc-utility-playbooks.md).
* **Update**: [terrain](/services/terrain.md) — terrain now reaches the QMS add-on operations on the [subscriptions](/services/subscriptions.md) service over HTTP instead of NATS, so removed its three NATS secret mounts and the `terrain.nats.urls` property from the deployment, added a `baseurls_subscriptions` default and the `terrain.subscriptions.base-uri` config line, and dropped the now-consumerless `nats-client-tls-pkcs8` generation from the `nats` role. Removed terrain from [Certificate Management](/playbooks/certificate-management.md)'s NATS consumer and restart lists. NATS clients are now data-usage-api, resource-usage-api, and subscriptions.
* **Removal**: Deleted the jex-adapter service page — the service was retired from the repo. Its HTTP job-submission role was folded into app-exposer's `/batch` endpoint, and apps and terrain now point their JEX base URL there. Dropped jex-adapter from [Certificate Management](/playbooks/certificate-management.md)'s NATS consumer and restart lists and from the [Keycloak](/infrastructure/keycloak.md) VICE-client list, trimmed the stale `(jex-adapter)` attribution in the [Ops Runbook](/playbooks/ops-runbook.md), and documented the new `jex_adapter_cleanup.yml` in [Miscellaneous Utility Playbooks](/playbooks/misc-utility-playbooks.md).
* **Update**: [app-exposer](/services/app-exposer.md) — removed the NATS client TLS/creds mounts and `NATS_URLS` env wiring from the deployment; the app-exposer source no longer connects to NATS. Also dropped app-exposer from [Certificate Management](/playbooks/certificate-management.md)'s NATS consumer and restart lists.

## 2026-07-22

* **Removal**: Deleted the discoenv-users service page — the service was retired from the repo (no deployed DE service consumed its NATS lookups). Removed it from [Certificate Management](/playbooks/certificate-management.md)'s NATS consumer and restart lists, and documented the new `discoenv_users_cleanup.yml` in [Miscellaneous Utility Playbooks](/playbooks/misc-utility-playbooks.md).
* **Removal**: Deleted the discoenv-analyses service page — the service was retired from the repo (no deployed DE service consumed its NATS lookups). Removed it from [Certificate Management](/playbooks/certificate-management.md)'s NATS consumer and restart lists, and documented the new `discoenv_analyses_cleanup.yml` in [Miscellaneous Utility Playbooks](/playbooks/misc-utility-playbooks.md).
* **Update**: [Miscellaneous Utility Playbooks](/playbooks/misc-utility-playbooks.md) and [openldap-docker](/services/openldap-docker.md) — documented the new `openldap_community_group.yml` playbook that backfills the `community` group on already-deployed OpenLDAP instances (the seed LDIF only loads on a fresh volume).

## 2026-07-21

* **Update**: [openldap-docker](/services/openldap-docker.md) — seed.ldif.j2 now also seeds the `community` group that portal-conductor adds new portal users to; its absence made registration 500 with LDAP "No Such Object".
* **Update**: [portal2](/services/portal2.md) — documented the new `portal_disable_require_new_user_email_confirmation` var (default `false`) feeding `features.disableRequireNewUserEmailConfirmation` in the rendered config.
* **Update**: [Longhorn](/infrastructure/longhorn.md) — documented the new `longhorn_tolerations` default (vice/analysis NoSchedule taints) and how it feeds `global.tolerations` and `defaultSettings.taintToleration` so the CSI plugin registers on tainted analysis nodes.
* **Update**: [Copying Apps Between DE Instances](/playbooks/app-export-import.md) — documented the new appei behavior: private-app export via temporary admin self-share, imports staying private by default with `--publish`/`--feature` opt-ins, and empty-documentation publishing for undocumented apps.

## 2026-07-20

* **Creation**: Added [Copying Apps Between DE Instances](/playbooks/app-export-import.md) documenting the rebuilt uv-managed `scripts/appei` tool for exporting/importing apps and tools via the Terrain API.
* **Creation**: Populated the services section with a page per DE microservice role under `ansible/roles/services/` (49 pages, from [analyses](/services/analyses.md) to the since-deleted `vice-status-listener` page).
* **Creation**: Added infrastructure pages for [cert-manager](/infrastructure/cert-manager.md), [HTCondor](/infrastructure/condor.md), [GoCD](/infrastructure/gocd.md), [GPU Workers](/infrastructure/gpu-workers.md), [Grouper](/infrastructure/grouper.md), [Harbor](/infrastructure/harbor.md), [Ingress](/infrastructure/ingress.md), [Jaeger](/infrastructure/jaeger.md), [Kubernetes Cluster](/infrastructure/kubernetes-cluster.md), [Longhorn](/infrastructure/longhorn.md), and [OpenSearch](/infrastructure/opensearch.md).
* **Creation**: Added playbook pages for [Full Deployment](/playbooks/full-deployment.md), [CI to QA](/playbooks/ci-to-qa.md), [Bootstrap Portal Admin](/playbooks/bootstrap-portal-admin.md), [Node Maintenance](/playbooks/node-maintenance.md), [portal-exim](/playbooks/portal-exim.md), [VICE Image Cache](/playbooks/vice-image-cache.md), [Argo Resources](/playbooks/argo-resources.md), and [Misc Utility Playbooks](/playbooks/misc-utility-playbooks.md).
* **Migration**: Migrated the top-level ops guides: [Ops Runbook](/playbooks/ops-runbook.md), [Admin Procedures](/playbooks/admin-procedures.md), [Batch Analyses Troubleshooting](/playbooks/batch-analyses-troubleshooting.md), [VICE Troubleshooting](/playbooks/vice-troubleshooting.md), and [Certificate Management](/playbooks/certificate-management.md) from docs/; [Keycloak](/infrastructure/keycloak.md) and [iRODS](/infrastructure/irods.md) migrated as infrastructure pages.
* **Update**: Repointed `resource` fields on [RabbitMQ](/infrastructure/rabbitmq.md), [OpenLDAP](/infrastructure/ldap.md), [HAProxy](/infrastructure/haproxy.md), NATS, [PostgreSQL](/infrastructure/postgresql.md), and [Deploying TLS Certificates](/playbooks/deploy-tls-certs.md) from the removed `ansible/docs/` paths to the current docs/ locations, folding in the newer doc content.
* **Update**: Documented the updating-the-wiki skill and CLAUDE.md-driven staleness check in [Maintaining This Wiki](/maintaining-the-wiki.md).
* **Creation**: Added [Maintaining This Wiki](/maintaining-the-wiki.md) and a Meta section in the root index.
* **Migration**: Migrated [RabbitMQ](/infrastructure/rabbitmq.md), [OpenLDAP](/infrastructure/ldap.md), and [HAProxy](/infrastructure/haproxy.md) from ansible/docs.
* **Migration**: Migrated [Deploying TLS Certificates](/playbooks/deploy-tls-certs.md) from ansible/docs/tls_certs.md.
* **Migration**: Split notes/storage.md into [OpenEBS](/infrastructure/openebs.md) and [Longhorn Teardown](/playbooks/longhorn-teardown.md).
* **Initialization**: Created the wiki bundle (OKF 0.1) with infrastructure, playbooks, and services sections.
* **Creation**: Seeded [PostgreSQL](/infrastructure/postgresql.md) and NATS from ansible/docs.
* **Creation**: Seeded [Building and Deploying Services](/playbooks/build-and-deploy.md) from ansible/BUILD_DEPLOY.md.
