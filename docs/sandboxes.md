# Agentic AI Sandboxes

Agentic AI sandboxes provide a secure and efficient environment in which to run AI agent systems.

This project would provide the following new features:
* Suspending and resuming agents.
* In-sandbox filesystem policy enforcement.
* In-sandbox program execution policy enforcement.
* Network egress policy enforcement.
* Per-agent Linux kernels in a microVM (requires KVM on the cluster nodes).
* Agent-to-agent (a2a) communication with access policy enforcement.

Each agent sandbox would run in its own microVM, with its own Linux kernel, and have a set of in-VM and orchestrator-enforced policies for networking, filesystem access, and program execution.

The microVM sandbox class requires KVM on the cluster nodes. Our QA environment doesn't currently have suitable hardware, so it would need nested virtualization enabled on its VMs, or we would use Substrate's other sandbox class, gVisor, there. gVisor runs agents on a user-space kernel rather than a per-agent guest kernel.

To implement the above features, two new projects would be added to the Discovery Lab:
* [Agent Substrate](https://ate.dev)
* [nono](https://nono.sh)


## A note on terminology

Agent Substrate refers to sandboxes as Actors. Actors in Substrate contain more than simply the container; they can also have volumes, resource limits, and worker selectors (from the actor's template), as well as an egress policy. The egress policy is a separate per-actor resource that is created after the actor and can be changed at any time. This document will sometimes use the terms actor, sandbox, and agent interchangeably.


## Agent Substrate - [https://ate.dev](https://ate.dev)

Agent Substrate provides zero-trust sandboxed environments for AI agents running inside a Kubernetes cluster. It supports:
* Suspend and resume with full state persistence (RAM + filesystem), enabling rescheduling across cluster nodes and more efficient usage of computing resources.
* Harder boundaries between sandboxes for compute, networking, and storage. With the microVM sandbox class, each agent gets its own Linux kernel in a microVM.
* Per-sandbox cryptographic identities.
* Credentials outside the sandbox. The provided egress gateway can inject credentials into outbound requests.
* Pluggable network policies enforced by the egress gateway.

What Agent Substrate doesn't provide:
* Authorization for agent-to-agent communication. Calls to an agent go through the atenet router, which admits the callers on an operator-configured allowlist. Any caller the router admits can reach any agent. Substrate's own security documentation lists actor-to-actor authorization as a future feature.
* Modeling of harnesses, LLMs, agents, agent templates, workspaces, etc.

To fill in those gaps, we can:
* Add a communication broker that sits between the egress gateway and the atenet router that enforces our agent-to-agent communication policies.
* Model the harness, LLMs, agents, etc ourselves. kagent (see https://kagent.dev) provides some of this, but it doesn't support multitenancy: its open-source authorizer allows every request, user identity comes from an unverified header or JWT, and worker pools and credential policies are configured per Kubernetes namespace. We would end up mapping users to Kubernetes namespaces, which isn't as scalable as the `atespaces` provided by Substrate.


## nono - [https://nono.sh](https://nono.sh)

nono provides kernel-enforced sandboxes at the process level. It would provide:
* Filesystem policy enforcement: which files and directories the agent can read and write.
* Program execution enforcement: which programs the agent can run.
* (Optionally) additional egress policy enforcement. This may need privileges that Substrate doesn't grant to agents, and Substrate's egress policies already cover it, so we would probably not use it.

We wouldn't use nono for resource limits. Its memory limits rely on cgroups, which aren't available inside a Substrate actor, and Substrate already enforces each actor's resource limits.

We haven't tested nono inside a Substrate actor yet. It relies on two Linux kernel features, Landlock and seccomp user notification. We haven't confirmed that the guest kernel used by the microVM sandbox class enables them, and gVisor probably doesn't support them. A proof-of-concept on our local cluster would settle this before we commit to nono.

The Discovery Lab would add a policy file to each agent and ensure that `nono` is run as the entrypoint for the agent.


## Suspending and resuming agents

Agent Substrate provides the ability to suspend and resume agents. Both RAM and the filesystem state are written to an S3-compatible object store, allowing users to resume work from where they left off when the agent is suspended. Agents can also move from one node to another within the Kubernetes cluster, with the operation being transparent to the user.

In addition to the state stored in the object store, a local snapshot can be kept on the originating node, and a suspended agent stays associated with that node while the local snapshot exists. If the agent resumes while the local snapshot exists and it can get scheduled on that node, the state can be loaded from it instead of from the object store, which should be faster. We haven't yet confirmed how long local snapshots are kept or measured the difference in resume time.

A limitation of the feature is that a suspended agent can only resume on a node whose CPU offers every CPU feature that the original node exposed to the agent. Substrate also requires all of the worker pools used by an actor template to share a CPU architecture. In practice, an agent can usually migrate from a node with an older processor to one with a newer processor, but not vice-versa, and even that can break if the newer CPU drops a feature the older one had. To be safe, the nodes that run agents should use the same CPU model, if possible.


## In-sandbox policy enforcement

As mentioned above, `nono` would be used to enforce filesystem and program execution policies within the sandbox. We would have an image containing `nono` that is listed in each of the Substrate ActorTemplates as an image volume. The `nono` CLI tool would be added to the front of the entrypoint for the container running the harness in the actor.

Similarly, we could provide the policy file in a volume included in the ActorTemplate and have the `nono` invocation in the entrypoint refer to it.

For this to be enforceable, the Discovery Lab must create every ActorTemplate itself rather than accepting templates from users. The template's command overrides the entrypoint in the agent's image, so an agent image can't remove `nono` or substitute its own. The `nono` binary and the policy files would come from images that we build and reference by digest, not from the agent's image, so a modified agent image can't replace them either.


## Agent-to-Agent communication (a2a protocol)

Agent Substrate denies all network egress from an agent by default. Each actor can have an egress policy, a separate resource that can be created or updated at any time after the actor is created. Its rules allow access by hostname (with single-label `*` wildcards) and port. Ingress to agents is controlled separately: the atenet router admits the callers on an operator-configured allowlist, and any admitted caller can reach any agent in the system.

This won't work for us. As mentioned above, we would need to add a broker between Substrate's egress gateway and the atenet router that enforces agent-to-agent access policies for us. Substrate doesn't provide the broker, so we would write and run it ourselves, but Substrate provides the pieces it needs:
* An egress policy for each agent that allows it to reach only the broker.
* Actor identity tokens (JWTs) that the egress gateway injects into the agent's requests, which tell the broker which agent and atespace the request came from.
* The router's caller allowlist, which would admit only the broker and the Discovery Lab itself.

The broker needs to know enough about each agent to decide whether one agent may call another. Substrate doesn't currently support attaching labels or other metadata to an Actor; an Actor has only its atespace, name, unique ID, and timestamps. We can work around this in two ways:
* Give each user their own atespace. The broker can then enforce the basic policy, which allows agents to call only other agents owned by the same user, using only the atespace in the caller's identity token. Atespaces are cheap, because worker pools are shared across them.
* Store any additional metadata in the Discovery Lab's own database, keyed by each actor's atespace, name, and unique ID. The Discovery Lab creates every actor, so it can record the metadata at the same time. Including the unique ID guards against a deleted actor being recreated under the same name.

Native labels on Actors would be a reasonable feature request for the Substrate project.


## Prerequisites

Several things need to be in place before Agent Substrate can run in our QA and production environments:
* **Kubernetes upgrade:** Substrate supports only the two newest Kubernetes minor versions (currently 1.36 and 1.37). QA and production both run 1.33, so both clusters would need to be upgraded first.
* **S3-compatible object store:** Substrate stores suspended agents' snapshots in an S3-compatible object store, and we don't have one in QA or production yet. The candidates are RustFS and Ceph's RADOS Gateway (via Rook).
* **Installer changes:** Substrate's setup tool (`ate-setup`) only supports kind and Google Kubernetes Engine clusters. We have a patch to its manifests that works on our local k0s cluster, and we would need to maintain it (or contribute a generic mode upstream) for QA and production.
* **KVM:** the microVM sandbox class needs KVM on the nodes that run agents, as described in the overview. QA would need nested virtualization or the gVisor sandbox class.
