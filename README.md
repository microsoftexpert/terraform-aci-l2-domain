# 💙 Cisco ACI **L2 Domain** Terraform Module

> Manage a Cisco ACI **L2 domain** — a fabric-scoped access-policy object (class `l2extDomP`, DN `uni/l2dom-{name}`) that binds a VLAN encapsulation pool to a name every bridged-external-connectivity binding references — as a typed, secure-by-default building block targeting `CiscoDevNet/aci ~> 2.20`.

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.3.0-7B42BC?logo=terraform&logoColor=white)
![Provider](https://img.shields.io/badge/CiscoDevNet%2Faci-~%3E%202.20-00BCEB?logo=cisco&logoColor=white)
![Module Version](https://img.shields.io/badge/module-v1.0.0-1F6FEB)
![Type](https://img.shields.io/badge/type-standalone-8957E5)
![Resources](https://img.shields.io/badge/resources-1-2E7D32)

## 🧩 Overview

This module manages a single ACI L2 domain and its pool/interface-group bindings as one coherent, secure-by-default unit:

- 🌉 **The L2 domain** (`aci_l2_domain.this`) — a fabric-scoped access-policy object in the ACI Management Information Tree (MIT), addressed by the Distinguished Name `uni/l2dom-{name}`.
- 🏷️ **The ACI metadata tail** — `annotation` (preserved as `orchestrator:terraform` so Terraform-managed objects are identifiable in APIC) and `name_alias`. The live schema for this resource carries no `description`, `owner_key`/`owner_tag`, or `annotations`/`tags` list.
- 🔗 **Classic flat pool relations** — the VLAN pool binding that supplies this domain's encapsulation namespace, its resolved/definitive counterpart, and the (rarely used outside GOLF/multi-pod) VIP address pool and VXLAN instance pool associations.
- 🧷 **An optional direct interface-group binding** — a set of interface access-policy-group DNs bound straight to the domain, bypassing the more common Attachable Access Entity Profile path.
- 🔑 **Scope, not credentials** — the L2 domain is a fabric-root object with no parent DN; authentication and the APIC URL are the caller's provider concern and are never module variables.

> 💡 **Why it matters:** the L2 domain is the pivot between an access-policy VLAN pool and every downstream object that needs bridged external (Layer 2) connectivity — an Attachable Access Entity Profile's domain relation, or an L2Out's domain binding. A consistent, identifiable, correctly-bound L2 domain keeps that plumbing auditable.

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your support
in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules
actively maintained and continually improving. Thank you for being part of the community!

## 🗺️ Where this fits in the family

```mermaid
graph LR
  apic["Cisco APIC fabric (provider auth, out of band)"]:::ext
  vp["terraform-aci-vlan-pool"]:::sib
  ld["terraform-aci-l2-domain (this module)"]:::this
  l2["aci_l2_domain - class l2extDomP - DN uni/l2dom-{name}"]:::keystone
  aaep["terraform-aci-attachable-access-entity-profile"]:::sib
  l2out["terraform-aci-l2-outside"]:::sib

  apic -->|"provider configured by caller"| ld
  vp -->|"vlan_pool_dn"| ld
  ld -->|"manages"| l2
  ld -->|"l2_domain_dn"| aaep
  ld -->|"l2_domain_dn (domain binding)"| l2out

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef keystone fill:#0D274D,color:#fff,stroke:#0D274D;
  classDef sib fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef ext fill:#eeeeff,color:#333,stroke:#9999ff;
```

The L2 domain sits between an access-policy VLAN pool and every object that needs bridged external connectivity. It takes no parent DN, consumes a VLAN pool's DN as an optional relation, and emits an `id` (its DN, `uni/l2dom-{name}`) that Attachable Access Entity Profiles and L2Outs consume when binding bridged connectivity.

## 🧬 What this module builds

```mermaid
graph TD
  n["l2_domain.name (required, immutable)"]:::in
  meta["annotation / name_alias"]:::in
  vp["vlan_pool_dn / vlan_pool_definitive_dn"]:::in
  vip["vip_address_pool_dn / vxlan_pool_definitive_dn"]:::in
  ag["access_policy_group_dns (set)"]:::in
  this["aci_l2_domain.this (keystone, l2extDomP)"]:::this
  oid["output: id (DN uni/l2dom-{name})"]:::out
  onm["output: name"]:::out
  orel["outputs: vlan_pool_dn / vlan_pool_definitive_dn / vip_address_pool_dn / vxlan_pool_definitive_dn"]:::out
  oag["output: access_policy_group_dns"]:::out

  n --> this
  meta --> this
  vp --> this
  vip --> this
  ag --> this
  this --> oid
  this --> onm
  this --> orel
  this --> oag

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef in fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef out fill:#eeeeff,color:#333,stroke:#9999ff;
```

**Resource inventory**

| Resource | Name | Cardinality | Role |
|---|---|---|---|
| `aci_l2_domain` | `this` | 1 (keystone) | The L2 domain / access-policy pool binding (`l2extDomP`). |

## ✅ Provider / Versions

| Requirement | Value |
|---|---|
| Terraform | `>= 1.3.0` (uses `optional()` object defaults) |
| Provider | `CiscoDevNet/aci ~> 2.20` |
| Provider block | **None in this module** — the caller configures and authenticates the provider (username/password, X.509 signature, or login domain) out of band. |
| Scope | None — the L2 domain is a fabric-root object (no parent DN). |

**Schema notes that bite** (verified against the live provider schema):

- 🔒 **`l2_domain.name` is immutable.** Changing it forces replacement — a brand-new L2 domain DN, breaking every binding (AAEP, L2Out) that referenced the old one until re-pointed.
- ℹ️ **`aci_l2_domain` is a classic (SDKv2) resource.** It has not migrated to the plugin-framework typed `relation_to_*` shape — its pool bindings are flat string attributes (`relation_infra_rs_vlan_ns`, `relation_infra_rs_vlan_ns_def`, `relation_infra_rs_vip_addr_ns`, `relation_infra_rs_dom_vxlan_ns_def`), each holding a target DN directly, and its interface-group binding (`relation_extnw_rs_out`) is a flat `set(string)` of DNs.
- ⚠️ **The live schema has no `description`, `owner_key`/`owner_tag`, or `annotations`/`tags` list.** Unlike migrated resources in this suite, the metadata tail here is limited to `annotation` and `name_alias` — nothing else is invented.
- ℹ️ **`relation_infra_rs_vlan_ns_def` and `relation_infra_rs_dom_vxlan_ns_def` are `optional, computed`.** The provider typically derives them once the corresponding primary relation is set; this module exposes them as inputs only for advanced migration/import scenarios — leave them `null` in the common case.
- ℹ️ **`relation_extnw_rs_out` binds interface access policy groups directly to the domain** — a less common alternative to the Attachable Access Entity Profile path most deployments use. Left `null` (unmanaged) when `access_policy_group_dns` is empty.
- ℹ️ **`id` is the DN** (`uni/l2dom-{name}`), computed by APIC at create. It is the value downstream modules consume when binding bridged connectivity to this domain.
- ⚠️ **`validate_relation_dn` (provider default `true`)** means a `vlan_pool_dn`, `vip_address_pool_dn`, or `access_policy_group_dns` entry pointing at an object that does not yet exist will fail at apply — create the object first, or wire it by reference.

## 🔑 Required APIC Roles & Privileges

Scope the caller's APIC login to the least privilege this module needs:

- **Create / delete an L2 domain:** the `admin` role, or a custom role granted **write** privilege on fabric infrastructure/access-policy configuration (the APIC built-in `access-admin` role covers this), scoped to the `all` security domain — L2 domains are fabric-wide objects, not tenant-scoped.
- **Referenced VLAN pool / VIP address pool / interface access policy groups:** **read** on any object targeted by the relation attributes.

The module never sees a credential — authentication is a provider/caller concern supplied out of band (e.g. `ACI_USERNAME` / `ACI_PASSWORD`, or `ACI_PRIVATE_KEY` / `ACI_CERT_NAME` for signature-based auth).

## Cisco ACI Prerequisites

- A reachable Cisco APIC (`ACI_URL`) whose version is compatible with the `~> 2.20` provider, with the provider configured and authenticated by the caller.
- In production, the provider should be configured with `insecure = false` and proper CA trust — the provider's own default (`insecure = true`, skip TLS verification) is not a safe steady state.
- If you set `vlan_pool_dn`, `vip_address_pool_dn`, or any entry of `access_policy_group_dns`, the referenced object must exist (or be created in the same configuration) so the provider's DN validation passes.

## 📁 Module Structure

```
terraform-aci-l2-domain/
├── providers.tf     # terraform{} + required_providers (aci ~> 2.20); no provider block
├── variables.tf     # the l2_domain object — deeply typed, secure defaults, heredoc schema, validations
├── main.tf          # aci_l2_domain.this (keystone) + metadata tail + classic pool/interface-group relations
├── outputs.tf       # id (the DN) first, then name and the resolved relations
├── README.md        # this document
├── SCOPE.md         # cross-module contract (scope, consumes/emits, roles, prerequisites)
├── LICENSE          # MIT
└── .gitignore       # canonical library ignore set
```

## ⚙️ Quick Start

```hcl
# The caller configures the provider (authentication is out of band).
provider "aci" {
  # username / password, or private_key + cert_name for signature auth;
  # url = "https://apic.example.com"; set insecure = false in production.
}

module "l2_domain" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-l2-domain.git?ref=v1.0.0"

  l2_domain = {
    name = "l2out-trunk"
  }
}

output "l2_domain_dn" {
  value = module.l2_domain.id # pass this to AAEP / L2Out domain bindings
}
```

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | Typical source |
|---|---|---|
| `l2_domain` | `object({...})` | caller (name + metadata tail + optional pool/interface-group relations) |
| `l2_domain.vlan_pool_dn` | string (DN) | terraform-aci-vlan-pool |
| `l2_domain.access_policy_group_dns` | list(string) (DNs) | leaf/spine access-policy-group modules |

**Emits**

| Output | Description | Consumed by |
|---|---|---|
| `id` | L2 domain DN (`uni/l2dom-{name}`) — primary reference | attachable-access-entity-profile, l2-outside — any module binding bridged external connectivity |
| `name` | L2 domain name | composition / audit |
| `vlan_pool_dn` | DN of the bound VLAN pool, or null | audits / downstream reference |
| `vlan_pool_definitive_dn` | Resolved/definitive VLAN namespace association | audits |
| `vip_address_pool_dn` | DN of the bound VIP address pool, or null | audits / downstream reference |
| `vxlan_pool_definitive_dn` | Resolved/definitive VXLAN instance pool association | audits |
| `access_policy_group_dns` | DNs of interface access policy groups bound directly to this domain, or empty | audits / downstream reference |

## 📚 Example Library

<details><summary><strong>1 · Minimal — an L2 domain with secure defaults</strong></summary>

```hcl
module "l2_domain" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-l2-domain.git?ref=v1.0.0"

  l2_domain = {
    name = "l2out-trunk"
  }
}
```

> 💡 The minimal call creates only the domain. `annotation` is preserved as `orchestrator:terraform`, and no pool or interface-group relation is forced — the domain is inert until deliberately bound.
</details>

<details><summary><strong>2 · A GUI display alias</strong></summary>

```hcl
module "l2_domain" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-l2-domain.git?ref=v1.0.0"

  l2_domain = {
    name       = "l2out-trunk"
    name_alias = "External-L2-Trunk"
  }
}
```

> ℹ️ `name_alias` is a display alias shown in the APIC GUI; `name` remains the immutable identity encoded in the DN.
</details>

<details><summary><strong>3 · A custom annotation marker</strong></summary>

```hcl
module "l2_domain" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-l2-domain.git?ref=v1.0.0"

  l2_domain = {
    name       = "l2out-trunk"
    annotation = "orchestrator:terraform:network-team"
  }
}
```

> 🔒 Keep the `orchestrator:terraform` prefix so Terraform-managed objects stay identifiable in APIC. This suite defaults `annotation` to `orchestrator:terraform`; override it only to extend, not to erase, that marker.
</details>

<details><summary><strong>4 · Binding a VLAN pool by DN literal</strong></summary>

```hcl
module "l2_domain" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-l2-domain.git?ref=v1.0.0"

  l2_domain = {
    name         = "l2out-trunk"
    vlan_pool_dn = "uni/infra/vlanns-[l2out-vlans]-static"
  }
}
```

> ⚠️ The referenced VLAN pool must exist. With the provider's `validate_relation_dn` default of `true`, a dangling relation fails at apply — fix the missing pool rather than disabling validation.
</details>

<details><summary><strong>5 · Binding a VLAN pool via module reference</strong></summary>

```hcl
module "vlan_pool" {
  source    = "git::https://github.com/microsoftexpert/terraform-aci-vlan-pool.git?ref=v1.0.0"
  vlan_pool = { name = "l2out-vlans", alloc_mode = "static" }
}

module "l2_domain" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-l2-domain.git?ref=v1.0.0"

  l2_domain = {
    name         = "l2out-trunk"
    vlan_pool_dn = module.vlan_pool.id
  }
}
```

> 💡 Wiring the pool's `id` output avoids hand-typing the pool's DN and keeps the dependency explicit for Terraform's graph.
</details>

<details><summary><strong>6 · A VIP address pool relation (GOLF / multi-pod)</strong></summary>

```hcl
module "l2_domain" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-l2-domain.git?ref=v1.0.0"

  l2_domain = {
    name                = "golf-l2dom"
    vlan_pool_dn        = "uni/infra/vlanns-[golf-vlans]-static"
    vip_address_pool_dn = "uni/infra/addrinst-[golf-vip-pool]"
  }
}
```

> ℹ️ `vip_address_pool_dn` is rarely needed outside GOLF / multi-pod endpoint-tracking deployments — leave it `null` for a conventional L2 domain.
</details>

<details><summary><strong>7 · An explicit definitive VLAN namespace override (advanced)</strong></summary>

```hcl
module "l2_domain" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-l2-domain.git?ref=v1.0.0"

  l2_domain = {
    name                    = "migrated-l2dom"
    vlan_pool_dn            = "uni/infra/vlanns-[l2out-vlans]-static"
    vlan_pool_definitive_dn = "uni/infra/vlanns-[l2out-vlans]-static"
  }
}
```

> ⚠️ Leave `vlan_pool_definitive_dn` unset (`null`) in the common case — the provider derives it from `vlan_pool_dn`. Set it explicitly only when reconciling an imported or manually migrated domain.
</details>

<details><summary><strong>8 · Binding interface access policy groups directly (advanced)</strong></summary>

```hcl
module "l2_domain" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-l2-domain.git?ref=v1.0.0"

  l2_domain = {
    name         = "direct-bound-l2dom"
    vlan_pool_dn = "uni/infra/vlanns-[l2out-vlans]-static"
    access_policy_group_dns = [
      "uni/infra/funcprof/accportgrp-l2out-leaf101-eth1-1"
    ]
  }
}
```

> ℹ️ Most deployments bind interfaces to a domain through an Attachable Access Entity Profile instead of `access_policy_group_dns`. Use this direct binding only when the design specifically calls for it.
</details>

<details><summary><strong>9 · Full pool and interface-group binding</strong></summary>

```hcl
module "l2_domain" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-l2-domain.git?ref=v1.0.0"

  l2_domain = {
    name                      = "full-bound-l2dom"
    vlan_pool_dn              = "uni/infra/vlanns-[l2out-vlans]-static"
    vlan_pool_definitive_dn   = "uni/infra/vlanns-[l2out-vlans]-static"
    vip_address_pool_dn       = "uni/infra/addrinst-[golf-vip-pool]"
    vxlan_pool_definitive_dn  = "uni/infra/vxlanns-default"
    access_policy_group_dns = [
      "uni/infra/funcprof/accportgrp-l2out-leaf101-eth1-1"
    ]
  }
}
```

</details>

<details><summary><strong>10 · Least-privilege operating model (documentation variant)</strong></summary>

```hcl
# Configure the provider with a login scoped to access-policy management —
# not a full fabric admin — for day-2 changes to an existing domain.
provider "aci" {
  # username    = "svc-access-admin"    # an access-admin role, write-scoped
  #                                      # to fabric access-policy configuration
  # private_key = var.apic_private_key  # signature auth avoids login-rate limits
  # cert_name   = "terraform-cert"
  # url         = "https://apic.example.com"
  # insecure    = false
}

module "l2_domain" {
  source    = "git::https://github.com/microsoftexpert/terraform-aci-l2-domain.git?ref=v1.0.0"
  l2_domain = { name = "l2out-trunk" }
}
```

> 🔒 Creating an L2 domain is a fabric-scoped action; delegate ongoing management to an `access-admin` role. Prefer signature-based (X.509) auth for automation to avoid APIC login-rate thresholds.
</details>

<details><summary><strong>11 · Many L2 domains from one definition (caller-side for_each)</strong></summary>

```hcl
locals {
  l2_domains = {
    "l2out-trunk-a" = { name = "l2out-trunk-a", vlan_pool_dn = "uni/infra/vlanns-[l2out-a-vlans]-static" }
    "l2out-trunk-b" = { name = "l2out-trunk-b", vlan_pool_dn = "uni/infra/vlanns-[l2out-b-vlans]-static" }
    "l2out-dr-site" = { name = "l2out-dr-site", vlan_pool_dn = "uni/infra/vlanns-[l2out-dr-vlans]-static" }
  }
}

module "l2_domains" {
  source   = "git::https://github.com/microsoftexpert/terraform-aci-l2-domain.git?ref=v1.0.0"
  for_each = local.l2_domains

  l2_domain = each.value
}

output "l2_domain_dns" {
  value = { for k, m in module.l2_domains : k => m.id }
}
```

> 💡 Instantiate the module with `for_each` to manage a fleet of L2 domains from a single, auditable map.
</details>

<details><summary><strong>12 · Reading outputs for downstream wiring</strong></summary>

```hcl
module "l2_domain" {
  source    = "git::https://github.com/microsoftexpert/terraform-aci-l2-domain.git?ref=v1.0.0"
  l2_domain = { name = "l2out-trunk", vlan_pool_dn = "uni/infra/vlanns-[l2out-vlans]-static" }
}

output "l2_domain_dn" { value = module.l2_domain.id } # uni/l2dom-l2out-trunk
output "l2_domain_vlan_pool_dn" { value = module.l2_domain.vlan_pool_dn }
```

</details>

<details><summary><strong>13 · Wiring the domain DN into an Attachable Access Entity Profile</strong></summary>

```hcl
module "l2_domain" {
  source    = "git::https://github.com/microsoftexpert/terraform-aci-l2-domain.git?ref=v1.0.0"
  l2_domain = { name = "l2out-trunk", vlan_pool_dn = "uni/infra/vlanns-[l2out-vlans]-static" }
}

module "aaep" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-attachable-access-entity-profile.git?ref=v1.0.0"

  attachable_access_entity_profile = {
    name         = "l2out-aaep"
    l2_domain_dn = module.l2_domain.id # <-- the domain's DN becomes the AAEP's relation
  }
}
```

</details>

<details><summary><strong>14 · Wiring the domain DN into an L2Out's domain binding</strong></summary>

```hcl
module "l2_domain" {
  source    = "git::https://github.com/microsoftexpert/terraform-aci-l2-domain.git?ref=v1.0.0"
  l2_domain = { name = "l2out-trunk", vlan_pool_dn = "uni/infra/vlanns-[l2out-vlans]-static" }
}

module "l2out" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-l2-outside.git?ref=v1.0.0"

  tenant_dn    = module.tenant.id
  l2_outside   = { name = "l2out-trunk-conn" }
  l2_domain_dn = module.l2_domain.id # <-- binds the L2Out to this domain
}
```

</details>

<details><summary><strong>15 · 🏗️ End-to-end composition — VLAN pool → L2 domain → AAEP → tenant L2Out</strong></summary>

```hcl
provider "aci" {
  # configured + authenticated by the caller; insecure = false in production
}

# 1) A VLAN pool supplying the encapsulation namespace.
module "vlan_pool" {
  source    = "git::https://github.com/microsoftexpert/terraform-aci-vlan-pool.git?ref=v1.0.0"
  vlan_pool = { name = "l2out-vlans", alloc_mode = "static" }
}

# 2) The keystone L2 domain, bound to that pool.
module "l2_domain" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-l2-domain.git?ref=v1.0.0"

  l2_domain = {
    name         = "l2out-trunk"
    vlan_pool_dn = module.vlan_pool.id
  }
}

# 3) An Attachable Access Entity Profile binding the domain to interface policy.
module "aaep" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-attachable-access-entity-profile.git?ref=v1.0.0"

  attachable_access_entity_profile = {
    name         = "l2out-aaep"
    l2_domain_dn = module.l2_domain.id
  }
}

# 4) A tenant + L2Out bound to the same L2 domain.
module "tenant" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-tenant.git?ref=v1.0.0"
  tenant = { name = "core-prod" }
}

module "l2out" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-l2-outside.git?ref=v1.0.0"

  tenant_dn    = module.tenant.id
  l2_outside   = { name = "l2out-trunk-conn" }
  l2_domain_dn = module.l2_domain.id
}

output "l2_domain_dn" { value = module.l2_domain.id }
```

> 🏗️ One VLAN pool in; a fully-bound bridged-external-connectivity path out. The L2 domain is the pivot every access-policy and tenant-side binding wires into through `module.l2_domain.id`.
</details>

## 📥 Inputs

| Name | Type | Required | Default | Description |
|---|---|:--:|---|---|
| `l2_domain` | `object({...})` | ✅ | — | The L2 domain: `name` (required, immutable) plus the metadata tail and the classic pool/interface-group relation attributes. |

<details><summary><strong>Full input schema (from <code>variables.tf</code>)</strong></summary>

```hcl
variable "l2_domain" {
  type = object({
    name       = string                                     # REQUIRED, immutable (force-new), 1-64 chars
    annotation = optional(string, "orchestrator:terraform") # ACI annotation marker (kept identifiable)
    name_alias = optional(string, null)                     # GUI display alias

    vlan_pool_dn             = optional(string, null) # VLAN pool binding (infraRsVlanNs)
    vlan_pool_definitive_dn  = optional(string, null) # resolved/definitive VLAN namespace (infraRsVlanNsDef); provider-computed in the common case
    vip_address_pool_dn      = optional(string, null) # VIP address pool binding (infraRsVipAddrNs); GOLF / multi-pod
    vxlan_pool_definitive_dn = optional(string, null) # resolved/definitive VXLAN instance pool (infraRsDomVxlanNsDef); provider-computed in the common case

    access_policy_group_dns = optional(list(string), []) # direct interface access-policy-group bindings (extnwRsOut); rarely used
  })
  # validation: name is 1-64 chars and matches ^[a-zA-Z0-9_.:-]+$ (ACI naming rules);
  # each relation DN, if set, must begin with "uni/"; every access_policy_group_dns
  # entry must begin with "uni/"
}
```

</details>

## 🧾 Outputs

| Output | Description | Notes |
|---|---|---|
| `id` | L2 domain Distinguished Name (`uni/l2dom-{name}`) | Primary cross-module reference. |
| `name` | L2 domain name | For composition / audit. |
| `vlan_pool_dn` | DN of the bound VLAN pool, or null | Pass-through of the resolved relation. |
| `vlan_pool_definitive_dn` | Resolved/definitive VLAN namespace association | Provider-computed in the common case. |
| `vip_address_pool_dn` | DN of the bound VIP address pool, or null | Pass-through of the resolved relation. |
| `vxlan_pool_definitive_dn` | Resolved/definitive VXLAN instance pool association | Provider-computed in the common case. |
| `access_policy_group_dns` | DNs of interface access policy groups bound directly to this domain, or empty | Pass-through of the resolved relation set. |

## 🧠 Architecture Notes

- **One keystone, no children.** `aci_l2_domain.this` is the single resource. The domain is a fabric-scoped binding point; the objects that reference it (AAEPs, L2Outs) are owned by their own modules and consume this domain by DN — keeping this module small and composable.
- **Classic (SDKv2) shape.** Unlike this suite's migrated modules, the pool and interface-group relations here are flat attributes, not typed `relation_to_*` nested objects. The module surfaces the pool relations as plain `optional(string, null)` DN inputs and the interface-group relation as a `optional(list(string), [])`, converting the list to a `set(string)` (or `null` when empty) before wiring it to the provider attribute.
- **Minimal metadata tail.** The live schema exposes only `annotation` and `name_alias` — no `description`, `owner_key`/`owner_tag`, or `annotations`/`tags` list exists on this resource, so none are modeled.
- **Computed relations left alone by default.** `vlan_pool_definitive_dn` and `vxlan_pool_definitive_dn` are `optional, computed` in the schema; this module exposes them as inputs but defaults both to `null` so the provider resolves them from the primary relation rather than fighting computed state.
- **Immutable identity.** `l2_domain.name` is force-new: a rename destroys and recreates the domain, breaking every DN-based binding that referenced it until re-pointed. The `validation` blocks reject names that violate the ACI length/character rules, and relation DNs that are not well-formed, at plan time.
- **Secure by omission.** The minimal call preserves the `orchestrator:terraform` annotation and binds no pool or interface group — nothing is wired by default.

## 🧱 Design Principles

| Concern | Secure default | How to opt out (deliberately) |
|---|---|---|
| `l2_domain.annotation` | `orchestrator:terraform` — Terraform-managed objects stay identifiable in APIC | Extend the marker (e.g. add a team suffix); do not blank it. |
| `vlan_pool_dn` | `null` — no pool bound, domain is inert | Set it to bind a VLAN pool by DN. |
| `vlan_pool_definitive_dn` / `vxlan_pool_definitive_dn` | `null` — left to the provider to compute | Set explicitly only for advanced migration/import scenarios. |
| `vip_address_pool_dn` | `null` — no VIP address pool bound | Set it for GOLF / multi-pod endpoint-tracking deployments. |
| `access_policy_group_dns` | `[]` — no direct interface-group binding | Populate the list to bind interface access policy groups directly (bypassing an AAEP). |
| Transport (provider) | This suite instructs callers to set `insecure = false` with CA trust | The provider default is `insecure = true`; do not keep it as a steady state. |
| Secrets | None accepted or emitted | n/a — the L2 domain carries no secret material; credentials are provider config. |

## 🚀 Runbook

```bash
# From the module directory (offline, no credentials, no backend):
terraform init -backend=false
terraform validate
terraform fmt -check
```

- Pin the module by immutable tag: `?ref=v1.0.0` — never a branch.
- This module is plan-only from the library's perspective. A human runs `terraform plan` / `apply` against a sub-production APIC from their own pipeline, with a login scoped to the permissions above. No cloud apply happens here.

## 🧪 Testing

The offline proof gate for this module:

- ✅ `terraform validate` — parses the module, resolves the `l2_domain` object type, runs the `name` and relation-DN validations, and confirms every argument exists in the provider schema.
- ✅ `terraform fmt -check` — canonical formatting.
- ⛔ **Not exercised offline** (only a real `plan` / `apply` against an APIC covers these): DN validation of the pool and interface-group relations (server-side `validate_relation_dn`), APIC-side name-collision checks, resolution of the `_def` computed relations, and the computed DN returned as `id`.

## 💬 Example Output

```text
$ terraform output
id                       = "uni/l2dom-l2out-trunk"
name                     = "l2out-trunk"
vlan_pool_dn             = "uni/infra/vlanns-[l2out-vlans]-static"
vlan_pool_definitive_dn  = "uni/infra/vlanns-[l2out-vlans]-static"
vip_address_pool_dn      = null
vxlan_pool_definitive_dn = null
access_policy_group_dns  = []
```

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `l2_domain.name must be 1-64 characters` | Name is empty or too long | Use a 1-64 character name. |
| `l2_domain.name may contain only letters, digits, and the characters _ . : -` | Name has spaces or unsupported characters | Remove spaces/special characters (ACI naming rules). |
| `l2_domain.vlan_pool_dn must be a Distinguished Name beginning with "uni/"` | A relation DN was set to a bare name instead of a full DN | Pass the pool's `id` output (or its full `uni/...` DN), not just its name. |
| `Every l2_domain.access_policy_group_dns entry must be a Distinguished Name beginning with "uni/"` | An entry was a bare name instead of a full DN | Pass the interface policy group's full DN. |
| Changing `name` wants to destroy/recreate the domain | `l2_domain.name` is immutable (force-new) | Treat a rename as a migration; expect every binding referencing the old DN to need re-pointing. |
| Apply fails validating the VLAN pool relation | `vlan_pool_dn` targets a pool that does not exist | Create the VLAN pool first (or in the same apply); do not disable `validate_relation_dn`. |
| `Post ... 401` / authentication error | Provider not configured or wrong credentials | Configure the `aci` provider with valid credentials and `url`; prefer signature auth for automation. |
| TLS verification error against the APIC | `insecure = false` (correct) but no CA trust | Install the APIC's CA chain in the caller's trust store rather than reverting to `insecure = true`. |

## 🔗 Related Docs

- Cisco ACI provider — [`aci_l2_domain`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/l2_domain)
- Cisco ACI provider — [provider configuration & authentication](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs)
- Cisco APIC object model — class `l2extDomP` (the L2 domain access-policy object).
- Sibling modules: `terraform-aci-vlan-pool`, `terraform-aci-attachable-access-entity-profile`, `terraform-aci-l2-outside`, `terraform-aci-l3-domain`, `terraform-aci-vmm-domain`, `terraform-aci-physical-domain`.
- This module's `SCOPE.md` — the cross-module contract.

---

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*
