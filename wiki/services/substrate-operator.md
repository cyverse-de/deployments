---
type: Service
title: substrate-operator
description: Operator that runs interactive analyses as Agent Substrate actors, so they can be suspended and resumed; built from the app-exposer repo and deployed only on request.
resource: /ansible/roles/services/substrate-operator
tags: [vice, operator, app-exposer, substrate, rbac, gateway]
timestamp: 2026-12-15T00:00:00Z
---

substrate-operator implements the same operator API as
[vice-operator](/services/vice-operator.md), but runs each analysis as an
[Agent Substrate](/playbooks/agent-substrate-local.md) actor instead of a
Deployment. Substrate can snapshot an actor and restore it later, so these
analyses can be suspended — on request through terrain, by the operator after
`substrate_operator_default_idle_timeout` without user traffic, or by
[app-exposer](/services/app-exposer.md) when the time limit runs out — and
resumed. The DE shows them as `Suspended` meanwhile, and their time limit and
CPU-hour accounting pause.

The operator has no database. Its analysis records are ConfigMaps in its own
namespace, and its replicas elect a leader through a Lease; only the leader
publishes status to [job-status](/services/job-status.md) at
`https://<de_hostname>/job`. It also serves analysis traffic itself: an edge
proxy on port 60002 handles every analysis subdomain, logs users in through
Keycloak, and resumes a suspended analysis when its user opens it.

## Building

The binary is a nested Go module in the
[cyverse-de/app-exposer](https://github.com/cyverse-de/app-exposer) repo, with
its Dockerfile at `substrate-operator/Dockerfile`. `service_source_repos` in
`roles/common/defaults/main.yml` maps the service to the app-exposer checkout,
so both `build_it.yml` and `build_release.yml` build from there while keeping
the role's own `files/skaffold.yaml`, whose build command passes that
Dockerfile path to `buildx-build.sh`. The build context is the whole repository, because the
module's `go.mod` replaces app-exposer with its parent directory.

```bash
ansible-playbook -i "$INVENTORY" build_it.yml --tags substrate-operator
```

## Deploying

`deploy_it.yml` tags the role `never`, so it runs only when asked for:

```bash
ansible-playbook -i "$INVENTORY" deploy_it.yml --tags substrate-operator
```

It needs Agent Substrate in the cluster, which nothing in this repo installs;
`kubernetes.yml` and `local.yml` leave it out for that reason. The role creates:

* the namespace, labeled `ate.dev/api-access=true` — Substrate's API server
  admits only pods from namespaces with that label;
* the ServiceAccount, a Role for ConfigMaps and Leases, and Roles reading pods
  in `ate-system` (atelet metrics, for CPU use) and in each of
  `substrate_operator_worker_namespaces` (analysis logs);
* the private CA ConfigMap, when `de_ca_bundle_configmap` is set, mounted with
  `SSL_CERT_FILE` so OIDC discovery against Keycloak succeeds;
* a certificate for `*.<substrate_operator_base_domain>` through the
  [tls_certificate](/playbooks/certificate-management.md) role, using the VICE
  provider settings unless the `substrate_operator_tls_*` variables say
  otherwise, and a Gateway and HTTPRoute sending that wildcard to the
  edge proxy;
* the `de-agent-egress` NetworkPolicy on Substrate's egress gateway (see
  below);
* the Secret, Deployment and Service from `templates/substrate_operator.yml.j2`.

The pod authenticates to Substrate with a projected ServiceAccount token and
pod identity certificate, and trusts Substrate's API through its cluster trust
bundle. atenet-router, which carries traffic to the actors, accepts only the
ServiceAccounts on its allowlist, so `substrate_operator_ns` has to be the
namespace named there.

Agents reach the network only through Substrate's egress gateway, the
`atenet-egress` pods in `substrate_operator_egress_namespace`. Without a limit
on the gateway, an agent allowed HTTP egress could call the DE's internal
services, which trust in-cluster callers. `de-agent-egress` (from
`templates/agent_egress_policy.yml.j2`) allows the gateway DNS, any address
outside `substrate_operator_egress_private_cidrs` and
`substrate_operator_egress_blocked_cidrs` (by default
`vice_operator_blocked_cidrs`, so agents and VICE block the same site hosts),
and the pods in `substrate_operator_egress_system_peers` — Substrate's API
server, IdP and credential provider, and the trace collector, which the
gateway itself calls. In-cluster targets agents may use, such as an ingress
controller where DE hostnames resolve inside the cluster, go in
`substrate_operator_egress_extra_peers`. Each peer needs a namespace and at
least one label; the deploy refuses an empty label set, which would open every
pod in the namespace. Blocked requests get a 503 from the gateway.

Finally the role registers the operator with app-exposer as
`substrate_operator_registration`, reusing vice-operator's `register.yml`. The
default name is `<cluster name>-substrate`, reached in-cluster at
`http://substrate-operator.<namespace>`.

## Configuration

| Variable                                  | Default                       | Meaning
| ----------------------------------------- | ----------------------------- | -------
| `substrate_operator_ns`                   | `substrate-operator`          | Namespace; must match atenet-router's allowlist
| `substrate_operator_base_domain`          | `agents.<vice_base_domain>`   | Analyses are served at `<subdomain>.<this>`
| `substrate_operator_worker_selector`      | `workload=vice`               | Labels selecting the Substrate worker pools
| `substrate_operator_worker_namespaces`    | `[]`                          | Namespaces the worker pools' pods run in
| `substrate_operator_default_idle_timeout` | `10m`                         | Idle time before an analysis is suspended
| `substrate_operator_edge_client_id`       | `keycloak_vice_client_id`     | Keycloak client for analysis logins
| `substrate_operator_edge_state_secret`    | `replace_me`                  | HMAC key for the OAuth state, at least 32 bytes
| `substrate_operator_edge_cookie_secret`   | `replace_me`                  | HMAC key for session cookies, at least 32 bytes
| `substrate_operator_tls_provider`         | `vice_tls_provider`           | Provider of the analysis wildcard certificate
| `substrate_operator_tls_cert_pem`         | `vice_tls_cert_pem`           | Certificate PEM, for an external provider
| `substrate_operator_tls_cert_key_pem`     | `vice_tls_cert_key_pem`       | Key PEM, for an external provider
| `substrate_operator_egress_blocked_cidrs` | `vice_operator_blocked_cidrs` | Site hosts agents must not reach
| `substrate_operator_egress_extra_peers`   | `[]`                          | In-cluster pods agents may reach

The deploy refuses to run while either HMAC key is still `replace_me` or
shorter than 32 bytes; set both in the inventory, for example to the output of
`openssl rand -base64 32`. The operator completes usernames with
`@<uid_domain>`, passed as `--user-suffix`, the same suffix app-exposer uses.

Edge logins reuse the VICE Keycloak client, whose redirect URIs already allow
any HTTPS host, with the callback at
`https://login.<substrate_operator_base_domain>/auth/callback`. The API
accepts the same tokens as vice-operator: issuer
`vice_operator_api_auth_issuer_url`, client `vice_api_keycloak_client_id`,
and the `vice-operator` realm role. The edge client secret and the two HMAC
keys reach the pod as environment variables from the Secret, never as flags.

# Citations

* `ansible/roles/services/substrate-operator/`
* `ansible/roles/build-service/files/buildx-build.sh`
* `ansible/roles/common/defaults/main.yml`
* `ansible/roles/services/vice-operator/tasks/register.yml`
* `ansible/build_it.yml`
* `ansible/deploy_it.yml`
