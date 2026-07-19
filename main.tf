# ── Keystone: the L2 domain ──────────────────────────────────────────────────
# The L2 domain (l2extDomP) is a fabric-scoped access-policy object; its id is
# the Distinguished Name uni/l2dom-{name}. It takes no parent DN — it composes
# directly under uni, not under a tenant. `name` is immutable — a change forces
# a new L2 domain. The pool and interface-group relations are the provider's
# classic (SDKv2) flat relation_* attributes (not yet migrated to a typed
# relation_to_* shape).
resource "aci_l2_domain" "this" {
  name = var.l2_domain.name

  annotation = var.l2_domain.annotation
  name_alias = var.l2_domain.name_alias

  # VLAN pool binding (infraRsVlanNs) — the encapsulation namespace this domain
  # draws from. null leaves the domain unbound to any pool.
  relation_infra_rs_vlan_ns = var.l2_domain.vlan_pool_dn

  # Resolved/definitive VLAN namespace association (infraRsVlanNsDef). The
  # provider computes this from relation_infra_rs_vlan_ns in the common case;
  # only set explicitly for advanced migration/import scenarios.
  relation_infra_rs_vlan_ns_def = var.l2_domain.vlan_pool_definitive_dn

  # VIP address pool binding (infraRsVipAddrNs) — GOLF / multi-pod scenarios.
  relation_infra_rs_vip_addr_ns = var.l2_domain.vip_address_pool_dn

  # Resolved/definitive VXLAN instance pool association (infraRsDomVxlanNsDef).
  relation_infra_rs_dom_vxlan_ns_def = var.l2_domain.vxlan_pool_definitive_dn

  # Direct interface access-policy-group bindings (extnwRsOut, N_TO_M to
  # infraAccGrp). Left unmanaged (null) when empty so the module never fights
  # provider-computed state; most deployments bind interfaces through an
  # Attachable Access Entity Profile instead.
  relation_extnw_rs_out = length(var.l2_domain.access_policy_group_dns) > 0 ? toset(var.l2_domain.access_policy_group_dns) : null
}
