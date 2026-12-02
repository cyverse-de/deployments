#!/usr/bin/env bash
#
# Removes the temporary nvidia-device-plugin-bounded-alloc-test DaemonSet and
# restores the Helm-managed nvidia-device-plugin DaemonSet to the chart's
# settings. See notes/nvidia-device-plugin-test-daemonset.md for when to run it.

set -o errexit -o nounset -o pipefail

readonly NAMESPACE=kube-system
readonly TEST_DAEMONSET=nvidia-device-plugin-bounded-alloc-test
readonly HELM_DAEMONSET=nvidia-device-plugin
readonly TEST_LABEL=cyverse.org/nvidia-device-plugin-test

# The chart 0.17.1 update strategy and node affinity, which were patched to
# OnDelete and to skip nodes carrying the test label.
readonly RESTORE_PATCH='{
  "spec": {
    "updateStrategy": {"type": "RollingUpdate", "rollingUpdate": {"maxSurge": 0, "maxUnavailable": 1}},
    "template": {"spec": {"affinity": {"nodeAffinity": {"requiredDuringSchedulingIgnoredDuringExecution": {
      "nodeSelectorTerms": [
        {"matchExpressions": [{"key": "feature.node.kubernetes.io/pci-10de.present", "operator": "In", "values": ["true"]}]},
        {"matchExpressions": [{"key": "feature.node.kubernetes.io/cpu-model.vendor_id", "operator": "In", "values": ["NVIDIA"]}]},
        {"matchExpressions": [{"key": "nvidia.com/gpu.present", "operator": "In", "values": ["true"]}]}
      ]
    }}}}}
  }
}'

main() {
  if [[ -z "${KUBECONFIG:-}" ]]; then
    printf 'KUBECONFIG must be set to the cluster running the test DaemonSet\n' >&2
    return 1
  fi
  printf 'Using context %s from %s\n' "$(kubectl config current-context)" "$KUBECONFIG"

  kubectl --namespace "$NAMESPACE" delete daemonset "$TEST_DAEMONSET" --ignore-not-found
  kubectl --namespace "$NAMESPACE" patch daemonset "$HELM_DAEMONSET" --type merge --patch "$RESTORE_PATCH"
  kubectl label nodes --selector "$TEST_LABEL" "$TEST_LABEL"-

  kubectl --namespace "$NAMESPACE" get daemonset "$HELM_DAEMONSET" \
    --output jsonpath='{.metadata.name}: {.spec.updateStrategy.type}{"\n"}'
  kubectl --namespace "$NAMESPACE" get pods \
    --selector app.kubernetes.io/name="$HELM_DAEMONSET" --output wide
}

main "$@"
