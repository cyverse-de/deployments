---
type: Runbook
title: Agent Substrate Local Evaluation
description: How to install Agent Substrate v1.0.0 (ate.dev) on the single-node k0s cluster with both the gVisor and microVM sandbox classes, using release images, in-cluster RustFS for snapshots, and a host registry for demo images.
resource: /ansible/files/substrate/v1.0.0-k0s-local.patch
tags: [agent-substrate, ate, sandbox, gvisor, microvm, kata, k0s, local, evaluation, rustfs]
timestamp: 2026-11-17T00:00:00Z
---

[Agent Substrate](https://ate.dev) runs sandboxed, mostly idle workloads
("actors") on a small pool of warm worker pods, snapshotting idle actors to
object storage and restoring them on demand. This page installs it on the
local single-node k0s cluster for evaluation. Every step here has been run end
to end, and the counter demo suspends and resumes on both sandbox classes:
about 120 ms to resume a suspended actor, and about 25 ms per request once it
is running.

Upstream documents two installs, kind and GKE, and its installer `ate-setup`
has no generic mode. This runbook drives `ate-setup` against k0s anyway. The
gaps are covered by the patch at `ansible/files/substrate/v1.0.0-k0s-local.patch`
and a few manual steps; each is explained under [Why each change](#why-each-change).

## Prerequisites

- **Kubernetes 1.36 or later.** Substrate supports only the two newest minors.
  On 1.35 the control plane installs, but `kubectl ate` cannot reach actors:
  the 1.35 API server rejects its `PodCertificateRequest`s with
  `spec.pkixPublicKey: Invalid value: null`. The evaluation ran on k0s
  `v1.37.2+k0s.1`.
- **The cluster built with the Substrate k0s config**, which enables the pod
  certificate feature gates — see
  [Local Single-Node Deployment](/playbooks/local-single-node-deployment.md):

  ```bash
  sudo ansible/scripts/bootstrap-local-k0s.sh --config ansible/scripts/k0s-local-substrate.yaml
  ```

- **`kube-bridge` in firewalld's trusted zone**, per the same page. Without it
  every pod-to-pod connection fails with `no route to host`.
- **A default StorageClass**: `ansible-playbook -i "$INVENTORY" local.yml --tags openebs`.
- **`/dev/kvm`** on the host, for the microVM class only.
- Go, Docker, `kubectl`, `zstd`, and a checkout of
  [agent-substrate/substrate](https://github.com/agent-substrate/substrate).

Pin the cluster in every shell; the installer and `kubectl ate` both honor
`KUBECONFIG`:

```bash
export KUBECONFIG=~/.kube/local-admin.conf
```

## 1. Check out v1.0.0 and apply the patch

Releases are tagged on the `release-1.0` branch, not `main`. A worktree keeps
the patched tree separate from the main checkout:

```bash
cd /path/to/substrate
git worktree add --detach ../substrate-v1.0.0 v1.0.0
cd ../substrate-v1.0.0
git apply /path/to/deployments/ansible/files/substrate/v1.0.0-k0s-local.patch
```

`ate-setup` reads manifests from this tree, so patching the files themselves
keeps re-runs idempotent. A patch applied to the cluster afterwards would be
reverted by the next run's server-side apply.

## 2. Start the demo image registry

Releases publish the control plane images but not the demos. These go to a
throwaway registry on the host:

```bash
docker volume create ate-registry-data
docker run -d --restart=always --name ate-registry --network host \
  --label purpose=substrate-eval \
  -e REGISTRY_HTTP_ADDR=127.0.0.1:5001 -e REGISTRY_HTTP_DEBUG_ADDR=127.0.0.1:5002 \
  -v ate-registry-data:/var/lib/registry registry:3.0.0
docker run -d --restart=always --name ate-registry-podside --network host \
  --label purpose=substrate-eval \
  alpine/socat:1.8.0.1 TCP-LISTEN:5001,bind=10.244.0.1,fork,reuseaddr TCP:127.0.0.1:5001
```

Images are referenced as `localhost:5001/...`. containerd pulls those over
plain HTTP on the host. atelet unpacks actor images itself, from inside its pod,
and the patch points its `--localhost-registry-replacement` at the forwarder on
the CNI bridge address.

Both listeners stay off public interfaces. Fedora Workstation's default zone
opens every port above 1024, so a registry on `0.0.0.0` would be
unauthenticated and reachable from the network. `registry:3` also runs a debug
server on `:5001` on all interfaces by default, hence `REGISTRY_HTTP_DEBUG_ADDR`.
At boot the forwarder fails until k0s creates `kube-bridge`, and Docker's
restart policy retries it.

## 3. Snapshot storage and telemetry

kind's install bundles these; elsewhere they are left to the operator. Use
kind's own manifests:

```bash
cd manifests/ate-install
kubectl apply -f ate-system-namespace.yaml -f kind/rustfs.yaml -f kind/otel-collector.yaml
kubectl apply -f kind/prometheus.yaml
kubectl -n ate-system wait --for=condition=complete job/rustfs-bucket-init --timeout=240s
cd ../..
```

That is RustFS with bucket `ate-snapshots` and the fixed credentials
`rustfsadmin`/`rustfsadmin`, plus an OpenTelemetry collector, Jaeger and
Prometheus in `otel-system`.

## 4. Install the control plane

```bash
go run ./cmd/ate-setup deploy ate-system \
  --kubeconfig "$KUBECONFIG" --context Default \
  --image-repo ghcr.io/agent-substrate/substrate --image-tag v1.0.0 \
  --snapshot-location gs://ate-snapshots/ \
  --snapshot-transfer-gsa-name unused-on-s3 --gcp-project-id unused-on-s3 \
  --sandbox-classes gvisor \
  --credential-provider='{"name":"k8s.io"}' \
  --ingress-allowed-spiffe-ids=spiffe://cluster.local/ns/ate-system/sa/atenet-client \
  --rollout-timeout 5m
```

It takes about a minute. Notes on the flags:

- `--context` must be set. Without it, a GCP project ID makes `ate-setup` run
  `gcloud container clusters get-credentials`.
- The GCP service account name and project ID are placeholders. Off kind,
  `ate-setup` refuses to run without them, but only the Google Cloud Storage
  credential exchange uses them. With the S3 backend the exchange is served
  as unimplemented and never reads them.
- `--sandbox-classes gvisor` only. Off kind, `ate-setup` can stage microVM
  assets only to Google Cloud Storage, so step 6 does the microVM part by hand.
- `gs://` in the snapshot location is what kind uses with the S3 backend too.
- `ate-setup` warns that `system:serviceaccount:ate-system:ate-client` is a
  bootstrap owner of the install. That is fine for a workstation; a shared
  install should set `--ateapi-authz-bootstrap-owners`.

Then install `kubectl ate` from the same tree:

```bash
go install ./cmd/kubectl-ate
```

## 5. gVisor: the counter demo

```bash
KO_DOCKER_REPO=localhost:5001 go run ./cmd/ate-setup deploy demo counter \
  --kubeconfig "$KUBECONFIG" --context Default \
  --snapshot-location gs://ate-snapshots/ \
  --snapshot-transfer-gsa-name unused-on-s3 --gcp-project-id unused-on-s3 \
  --storage-class openebs-hostpath --rollout-timeout 5m
```

Without `--image-repo`, `ate-setup` builds the demo and `ateworker-gvisor` from
this tree with ko and pushes them to the registry. It returns once the
template's golden snapshot exists, which already proves a worker started, ran
an actor, and wrote a snapshot to RustFS.

## 6. microVM: assets, SandboxConfig, and the demo

atelet must be advertising KVM to the kubelet first:

```bash
kubectl get node -o jsonpath='{.items[0].status.allocatable.ate\.dev/kvm}{"\n"}'
```

The microVM sandbox runs Kata's guest kernel and rootfs under Cloud Hypervisor,
with virtiofsd. These four assets are fetched by atelet from object storage, at
paths named by their SHA-256 in `manifests/ate-install/sandboxconfig-microvm.yaml.tmpl`.
Assemble them the way `ate-setup` does on kind (amd64 only, since that is the
only node architecture), then check every digest:

```bash
W=~/.cache/ate-microvm-assets; mkdir -p $W/download $W/extract $W/amd64
curl -fsSL -o $W/download/kata.tar.zst \
  https://github.com/kata-containers/kata-containers/releases/download/4.3.1/kata-static-4.3.1-amd64.tar.zst
curl -fsSL -o $W/amd64/cloud-hypervisor \
  https://github.com/cloud-hypervisor/cloud-hypervisor/releases/download/v53.0/cloud-hypervisor-static
tar --zstd -C $W/extract -xf $W/download/kata.tar.zst \
  ./opt/kata/share/kata-containers ./opt/kata/libexec/virtiofsd
cp -L $W/extract/opt/kata/share/kata-containers/vmlinux.container  $W/amd64/vmlinux
cp -L $W/extract/opt/kata/share/kata-containers/kata-containers.img $W/amd64/rootfs.img
cp -L $W/extract/opt/kata/libexec/virtiofsd                          $W/amd64/virtiofsd
sha256sum $W/amd64/*
```

The digests must match the template's `amd64` entries. The versions are
`defaultKataVersion` and `defaultCloudHypervisorVersion` in
`cmd/ate-setup/internal/steps/microvm.go` of the same tree.

Upload each asset under its digest. The host reaches RustFS's ClusterIP
directly; in testing, RustFS's NetworkPolicy did not block traffic from the
node itself, as it does not on kind either:

```bash
IP=$(kubectl -n ate-system get svc rustfs -o jsonpath='{.spec.clusterIP}')
AWS="docker run --rm -i --network host -e AWS_ACCESS_KEY_ID=rustfsadmin \
  -e AWS_SECRET_ACCESS_KEY=rustfsadmin -e AWS_REGION=us-east-1 \
  -e AWS_ENDPOINT_URL=http://$IP:9000 amazon/aws-cli:2.38.5"
for f in cloud-hypervisor virtiofsd vmlinux rootfs.img; do
  $AWS s3 cp - s3://ate-snapshots/microvm-assets/amd64/$(sha256sum $W/amd64/$f | cut -d' ' -f1) < $W/amd64/$f
done
```

Render the SandboxConfig with the `s3` scheme, as kind does, and deploy the
microVM demo (it takes no `--storage-class`):

```bash
BUCKET_SCHEME=s3 ASSET_BUCKET_NAME=ate-snapshots \
  envsubst '${BUCKET_SCHEME} ${ASSET_BUCKET_NAME}' \
  < manifests/ate-install/sandboxconfig-microvm.yaml.tmpl | kubectl apply -f -
KO_DOCKER_REPO=localhost:5001 go run ./cmd/ate-setup deploy demo counter-microvm \
  --kubeconfig "$KUBECONFIG" --context Default \
  --snapshot-location gs://ate-snapshots/ \
  --snapshot-transfer-gsa-name unused-on-s3 --gcp-project-id unused-on-s3 \
  --rollout-timeout 5m
```

## 7. Verify

The same check for either class; for microVM use atespace
`ate-demo-counter-microvm` and template `counter-microvm`:

```bash
kubectl ate create actor my-counter-1 -a ate-demo-counter --template counter
kubectl ate proxy actor my-counter-1 -a ate-demo-counter &   # always port 8000
curl -X POST http://localhost:8000/                           # resumes the actor
kubectl ate suspend actor my-counter-1 -a ate-demo-counter
curl -X POST http://localhost:8000/                           # resumes it again
```

Each response reports a memory, a file, and a rootfs counter. All three keep
counting across the suspend, and `kubectl ate get actors -a ate-demo-counter`
shows the actor `SUSPENDED` with no worker pod in between. A gVisor actor may
resume on a different worker pod than it left.

## Why each change

| Change | Where | Why |
| --- | --- | --- |
| atelet's CSI `plugins` hostPath to `/var/lib/k0s/kubelet/plugins` | patch, `atelet.yaml` | k0s's kubelet root directory. `device-plugins` stays at `/var/lib/kubelet/device-plugins`: the kubelet hardcodes that path whatever its root directory, and remapping it leaves atelet unable to register `ate.dev/kvm`. |
| Remove atelet's image credential provider flags and mounts | patch, `atelet.yaml` | They name GKE paths (`/home/kubernetes/bin`, `/etc/srv/kubernetes/cri_auth_config.yaml`). kind's overlay deletes them the same way. |
| `--localhost-registry-replacement=10.244.0.1:5001` | patch, `atelet.yaml` | Lets atelet pull `localhost:5001` images from inside its pod; kind sets the same flag to its registry container. |
| `ATE_STORAGE_BACKEND=s3` and `AWS_*` on the object-store plugin | patch, `atelet.yaml` and `ate-api-server.yaml` | The base manifests use Google Cloud Storage. These are the kind overlay's RustFS settings. |
| kind's `ate-otel-config.yaml` over the base one | patch | The base points at GKE's managed collector. |
| Drop `atenet-router-monitoring.yaml` from `base` | patch | A `PodMonitoring` for Google Managed Prometheus; the CRD does not exist elsewhere and the apply fails. Prometheus from step 3 scrapes instead. |
| Placeholder GCP service account and project | `ate-setup` flags | Required off kind, unused with S3. |
| Manual microVM asset staging | step 6 | Off kind, `ate-setup` stages only to Google Cloud Storage, with `gcloud`. |

## Teardown

`ate-setup delete all` removes the core system and all demos; it was not used
during the evaluation. The surest teardown is the cluster's own reset in
[Local Single-Node Deployment](/playbooks/local-single-node-deployment.md),
which also takes `otel-system` and RustFS's volume with it. The registry
containers and `~/.cache/ate-microvm-assets` survive a reset; remove them with
`docker rm -f ate-registry ate-registry-podside`,
`docker volume rm ate-registry-data`, and `rm -rf ~/.cache/ate-microvm-assets`.

## Known gaps

- RustFS runs with fixed credentials in plain environment variables, copied
  from kind.
- `--ingress-allowed-spiffe-ids` names only the client `kubectl ate proxy` uses.
  A DE service calling the router would need its own identity listed.
- Nothing here authenticates people. The API accepts the shared `ate-client`
  service account, and `kubectl ate` warns when it falls back to it.

# Citations

* `ansible/files/substrate/v1.0.0-k0s-local.patch`
* `ansible/scripts/k0s-local-substrate.yaml`
* `ansible/scripts/bootstrap-local-k0s.sh`
* [Agent Substrate](https://ate.dev)
* [agent-substrate/substrate v1.0.0](https://github.com/agent-substrate/substrate/tree/v1.0.0)
* [Operator Install guide](https://github.com/agent-substrate/substrate/blob/v1.0.0/docs/guides/operator-install.md)
