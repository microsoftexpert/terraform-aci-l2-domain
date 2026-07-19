variable "l2_domain" {
  description = <<-EOT
    The ACI L2 domain to manage (resource aci_l2_domain, class l2extDomP, DN
    uni/l2dom-{name}).

    An L2 domain is a fabric-scoped access-policy object that represents a class
    of bridged (Layer 2) external network connectivity in the ACI policy model —
    typically used for L2Out trunk connections to external Layer 2 networks. It
    carries no tenant scope of its own — it is bound to a VLAN pool for
    encapsulation and, from the consuming side, to an Attachable Access Entity
    Profile (AAEP) and, ultimately, to L2Out logical interface profiles that need
    bridged external connectivity. The minimal call (only `name`) produces the
    safe object: the Terraform orchestrator annotation is preserved and no pool
    or interface-group relation is forced, so the domain is inert until
    deliberately bound.

    object({
      name        = string                                     # REQUIRED. L2 domain name; immutable — a change forces replacement. 1-64 chars.
      annotation  = optional(string, "orchestrator:terraform") # ACI annotation marker; preserved so Terraform-managed objects are identifiable in APIC.
      name_alias  = optional(string, null)                     # Display alias shown in the APIC GUI.

      vlan_pool_dn = optional(string, null) # DN of a VLAN pool (fvnsVlanInstP, e.g. module.vlan_pool.id) bound as this domain's encapsulation namespace (infraRsVlanNs). null leaves the domain unbound to any pool.

      vlan_pool_definitive_dn = optional(string, null) # DN of the resolved/definitive VLAN namespace association (infraRsVlanNsDef, fvnsAInstP). The provider normally computes this from vlan_pool_dn; set it explicitly only when working around a specific migration/import scenario.

      vip_address_pool_dn = optional(string, null) # DN of a VIP address pool (fvnsAddrInst, infraRsVipAddrNs) used in GOLF / multi-pod endpoint-tracking scenarios. Rarely needed for a conventional L2 domain.

      vxlan_pool_definitive_dn = optional(string, null) # DN of the resolved/definitive VXLAN instance pool association (infraRsDomVxlanNsDef, fvnsAInstP). Provider-computed in the common case; exposed for advanced remote-leaf / multi-site scenarios.

      access_policy_group_dns = optional(list(string), []) # DNs of interface access policy groups (infraAccGrp, e.g. a leaf access port/PC/vPC policy group) bound directly to this domain (extnwRsOut). Rarely used — most deployments bind interfaces via an Attachable Access Entity Profile instead. Empty (the default) creates no direct interface-group binding.
    })
  EOT

  type = object({
    name       = string
    annotation = optional(string, "orchestrator:terraform")
    name_alias = optional(string, null)

    vlan_pool_dn = optional(string, null)

    vlan_pool_definitive_dn = optional(string, null)

    vip_address_pool_dn = optional(string, null)

    vxlan_pool_definitive_dn = optional(string, null)

    access_policy_group_dns = optional(list(string), [])
  })

  validation {
    condition     = length(var.l2_domain.name) >= 1 && length(var.l2_domain.name) <= 64
    error_message = "l2_domain.name must be 1-64 characters (the ACI managed-object name limit)."
  }

  validation {
    condition     = can(regex("^[a-zA-Z0-9_.:-]+$", var.l2_domain.name))
    error_message = "l2_domain.name may contain only letters, digits, and the characters _ . : - (ACI naming rules; no spaces)."
  }

  validation {
    condition     = var.l2_domain.vlan_pool_dn == null || can(regex("^uni/", var.l2_domain.vlan_pool_dn))
    error_message = "l2_domain.vlan_pool_dn must be a Distinguished Name beginning with \"uni/\" (e.g. uni/infra/vlanns-[pool]-static)."
  }

  validation {
    condition     = var.l2_domain.vlan_pool_definitive_dn == null || can(regex("^uni/", var.l2_domain.vlan_pool_definitive_dn))
    error_message = "l2_domain.vlan_pool_definitive_dn must be a Distinguished Name beginning with \"uni/\"."
  }

  validation {
    condition     = var.l2_domain.vip_address_pool_dn == null || can(regex("^uni/", var.l2_domain.vip_address_pool_dn))
    error_message = "l2_domain.vip_address_pool_dn must be a Distinguished Name beginning with \"uni/\" (e.g. uni/infra/addrinst-[pool])."
  }

  validation {
    condition     = var.l2_domain.vxlan_pool_definitive_dn == null || can(regex("^uni/", var.l2_domain.vxlan_pool_definitive_dn))
    error_message = "l2_domain.vxlan_pool_definitive_dn must be a Distinguished Name beginning with \"uni/\"."
  }

  validation {
    condition     = alltrue([for dn in var.l2_domain.access_policy_group_dns : can(regex("^uni/", dn))])
    error_message = "Every l2_domain.access_policy_group_dns entry must be a Distinguished Name beginning with \"uni/\" (e.g. uni/infra/funcprof/accportgrp-[name])."
  }
}
