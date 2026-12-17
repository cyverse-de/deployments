# Retiring the NVIDIA device plugin test DaemonSet

Written 2026-12-02. Prod's A16 GPU nodes run a patched NVIDIA device plugin
through a temporary DaemonSet that sits outside Helm. This note covers how to
hand them back to the Helm release once the role change that pins the patched
image is merged.

## Why it exists

The stock device plugin (v0.17.1) searches every way to split a node's free
GPUs into groups of the requested size before it allocates a multi-GPU request.
On a 24-GPU node with most GPUs free that search never finishes, and the
kubelet waits on it with no timeout, so the node stops starting and stopping
pods. It froze gpu12 after the 2026-12-01 maintenance reboot.

The fix is a patched build from the `bounded-preferred-allocation` branch of
`cyverse-de/k8s-device-plugin`, image
`harbor.cyverse.org/de/k8s-device-plugin:v0.17.1-bounded-alloc.2`. The
`kubernetes_node_feature_discovery` role now installs that image through Helm.

## What is in place

To get the fix onto the affected nodes before the role change was merged:

- gpu08, gpu09, gpu10, gpu12 and gpu13 carry the node label
  `cyverse.org/nvidia-device-plugin-test=bounded-alloc`.
- `nvidia-device-plugin-bounded-alloc-test` in `kube-system` runs the patched
  image on nodes with that label. It is a copy of the Helm DaemonSet with its
  own name and labels, and it uses the `OnDelete` update strategy.
- The Helm-managed `nvidia-device-plugin` DaemonSet was patched by hand to skip
  nodes with that label and to use `OnDelete`, so it would not restart the
  plugin on the other GPU nodes. Helm does not know about either change.

## Handing the nodes back to Helm

Do both steps together, in this order:

1. From the repo root, run
   `KUBECONFIG=~/.kube/prod.conf scripts/restore-nvidia-device-plugin-daemonset.sh`.
   It deletes the test DaemonSet, restores the Helm DaemonSet's update
   strategy and node affinity, and removes the label from every node.
2. From `ansible/`, run `kubernetes.yml` against the prod inventory with
   `--tags feature-discovery -e kubeconfig=$HOME/.kube/prod.conf`. Helm
   upgrades the DaemonSet to the patched image and rolls it out to every GPU
   node one at a time.

Running the playbook first would put the Helm DaemonSet back onto the labeled
nodes while the test DaemonSet is still there, leaving two plugins on each node
competing for the same kubelet socket.

Between the two steps the A16 nodes are back on the stock plugin, so keep the
gap short. A multi-GPU request that lands on a mostly empty A16 node in that
window can stall or freeze it. If a node freezes, `kubectl delete` cannot
remove the plugin pod; on the host, stop its container with
`crictl --runtime-endpoint unix:///run/k0s/containerd.sock stop <container id>`
and the kubelet recovers.

Restarting the plugin does not affect running analyses. New GPU pods on a node
wait a few seconds while its plugin restarts.

## Checking the result

Every `nvidia-device-plugin` pod should be running the patched image:

    kubectl -n kube-system get pods -l app.kubernetes.io/name=nvidia-device-plugin \
      -o custom-columns=NODE:.spec.nodeName,IMAGE:.spec.containers[0].image

Each GPU node should report its full GPU count and a healthy kubelet:

    kubectl get --raw /api/v1/nodes/gpu12.cyverse.org/proxy/healthz

Once this is done, delete this note and the script.
