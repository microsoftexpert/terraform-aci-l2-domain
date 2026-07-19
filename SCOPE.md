# SCOPE.md — terraform-aci-l2-domain

## Design intent

This module manages a single Cisco ACI **L2 domain** (`aci_l2_domain`, class `l2extDomP`, DN
`uni/l2dom-{name}`) — a fabric-scoped access-policy object that represents a class of bridged (Layer 2)
external network connectivity in the ACI policy model, typically used to trunk an external Layer 2 network
into the fabric via an L2Out. An L2 domain owns no tenant-scoped configuration of its own; its purpose is to
bind a VLAN (and, in specialized deployments, VIP address and VXLAN instance) pool to a name that downstream
access-policy and tenant objects can reference by DN. This module keeps that binding small, identifiable
(the `orchestrator:terraform` annotation is preserved), and inert by default — the domain is unbound to any
pool or interface group until deliberately configured.

## In scope

- `aci_l2_domain.this` — the L2 domain (single keystone). Includes the metadata tail (`annotation`,
  `name_alias`) and the five classic (SDKv2) flat relation attributes: the VLAN pool binding, its
  resolved/definitive counterpart, the VIP address pool binding, the resolved/definitive VXLAN instance pool
  association, and the direct interface-access-policy-group binding set.

## Out of scope / consumed by DN

- The VLAN pool (and, where used, the VIP address pool) referenced by this domain's relations is owned by
  `terraform-aci-vlan-pool` (or the fabric's VIP address pool provisioning) and consumed here **by DN**.
- The interface access policy groups referenced by `access_policy_group_dns` are owned by the leaf/spine
  access-policy modules (e.g. `terraform-aci-leaf-access-port-policy-group`) and consumed here **by DN**.
- Everything that binds *to* this domain — an Attachable Access Entity Profile's domain relation, or an
  L3Out/L2Out logical interface profile's domain binding — is owned by its own module and consumes this
  domain's `id` (DN) by reference. This module does not create those bindings.

## Consumes

| Input | Type | Source module |
|---|---|---|
| `l2_domain` | `object({ name, annotation, name_alias, vlan_pool_dn, vlan_pool_definitive_dn, vip_address_pool_dn, vxlan_pool_definitive_dn, access_policy_group_dns })` | caller |
| `l2_domain.vlan_pool_dn` | string (DN) | terraform-aci-vlan-pool |
| `l2_domain.vip_address_pool_dn` | string (DN) | fabric VIP address pool provisioning |
| `l2_domain.access_policy_group_dns` | list(string) (DNs) | leaf/spine access-policy-group modules |

The L2 domain is a fabric-scoped access-policy object — it takes **no** parent DN (it composes directly
under `uni`, not under a tenant), and it never takes credentials or the APIC URL (those are provider/caller
configuration).

## 🔑 Required APIC Roles & Privileges

- **Create / delete an L2 domain:** the `admin` role, or a custom role granted **write** privilege on fabric
  infrastructure/access-policy configuration (the APIC built-in `access-admin` role covers this), scoped to
  the `all` security domain — L2 domains are fabric-wide objects, not tenant-scoped.
- **Referenced VLAN pool / VIP address pool / interface access policy groups:** **read** on any object
  targeted by the relation attributes.

## Cisco ACI Prerequisites

- A reachable APIC (`ACI_URL`) whose version is compatible with the `~> 2.20` provider, configured and
  authenticated by the caller (never in this module).
- In production, the provider set with `insecure = false` and proper CA trust.
- Any VLAN pool referenced by `vlan_pool_dn` (and any VIP address pool referenced by
  `vip_address_pool_dn`, or interface access policy groups referenced by `access_policy_group_dns`) must
  exist so the provider's DN validation passes.

## Emits

| Output | Description | Consumed by |
|---|---|---|
| `id` | L2 domain DN (`uni/l2dom-{name}`) | attachable-access-entity-profile, l2-outside — any module binding bridged external connectivity to this domain |
| `name` | L2 domain name | composition / audit |
| `vlan_pool_dn` | DN of the bound VLAN pool, or null | audits / downstream reference |
| `vlan_pool_definitive_dn` | Resolved/definitive VLAN namespace association | audits |
| `vip_address_pool_dn` | DN of the bound VIP address pool, or null | audits / downstream reference |
| `vxlan_pool_definitive_dn` | Resolved/definitive VXLAN instance pool association | audits |
| `access_policy_group_dns` | DNs of interface access policy groups bound directly to this domain, or empty | audits / downstream reference |

## Provider gotchas

- `name` is immutable (force-new) — a change replaces the L2 domain and, server-side, breaks every binding
  that references its DN until they are re-pointed.
- `aci_l2_domain` is a **classic (SDKv2) resource** — it has not migrated to the plugin-framework typed
  `relation_to_*` shape. Its bindings are flat attributes: `relation_infra_rs_vlan_ns`,
  `relation_infra_rs_vlan_ns_def`, `relation_infra_rs_vip_addr_ns`, `relation_infra_rs_dom_vxlan_ns_def`
  (each a string holding the target object's DN directly), and `relation_extnw_rs_out` (a `set(string)` of
  interface access-policy-group DNs).
- The resource carries **no `description`, `owner_key`/`owner_tag`, or `annotations`/`tags` list** in the
  live schema — the metadata tail here is limited to `annotation` and `name_alias`. Do not add fields the
  schema does not expose.
- `relation_infra_rs_vlan_ns_def` and `relation_infra_rs_dom_vxlan_ns_def` are `optional, computed` — the
  provider normally derives them once `relation_infra_rs_vlan_ns` (and, where applicable, the VXLAN instance
  pool) is set; only override them for specific migration/import scenarios.
- `relation_extnw_rs_out` is a direct interface-access-policy-group binding, distinct from — and far less
  common than — the Attachable Access Entity Profile path most deployments use to associate a domain with
  interfaces.
- `validate_relation_dn` (provider default `true`) fails apply if a relation points at a DN that does not
  exist — fix the missing object rather than disabling validation.
- Password authentication is subject to APIC login-rate thresholds; signature-based (X.509) auth is
  preferred for automation.

## Design decisions

- Per this module suite's standalone-keystone convention, the single resource is `aci_l2_domain.this` and
  the domain `id` (its DN) is emitted first for cross-module wiring.
- Per this suite's secure-by-default convention, the minimal call preserves the `orchestrator:terraform`
  annotation and forces no pool or interface-group relation — the domain is inert until deliberately bound.
- Per this suite's type-is-the-contract convention, `name` is length/character validated at plan time, and
  every relation DN input (including each entry of `access_policy_group_dns`) is validated to begin with
  `uni/` at plan time.
- Per this suite's scope convention, the L2 domain takes no parent DN and no provider configuration — it is
  a fabric-root object, and authentication is the caller's concern.
