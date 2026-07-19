output "id" {
  description = <<-EOT
    Distinguished Name (DN) of the L2 domain — uni/l2dom-{name}. This is the
    primary cross-module reference: pass it to modules that bind bridged
    external connectivity to this domain (e.g. an Attachable Access Entity
    Profile's domain relation, or an L2Out's domain binding).
  EOT
  value       = aci_l2_domain.this.id
}

output "name" {
  description = "The L2 domain name (l2extDomP.name)."
  value       = aci_l2_domain.this.name
}

output "vlan_pool_dn" {
  description = "DN of the VLAN pool bound to this domain (infraRsVlanNs), or null if unbound."
  value       = aci_l2_domain.this.relation_infra_rs_vlan_ns
}

output "vlan_pool_definitive_dn" {
  description = "Resolved/definitive VLAN namespace association (infraRsVlanNsDef), as computed by the provider."
  value       = aci_l2_domain.this.relation_infra_rs_vlan_ns_def
}

output "vip_address_pool_dn" {
  description = "DN of the VIP address pool bound to this domain (infraRsVipAddrNs), or null if unbound."
  value       = aci_l2_domain.this.relation_infra_rs_vip_addr_ns
}

output "vxlan_pool_definitive_dn" {
  description = "Resolved/definitive VXLAN instance pool association (infraRsDomVxlanNsDef), as computed by the provider."
  value       = aci_l2_domain.this.relation_infra_rs_dom_vxlan_ns_def
}

output "access_policy_group_dns" {
  description = "DNs of interface access policy groups bound directly to this domain (extnwRsOut), or an empty set if none."
  value       = aci_l2_domain.this.relation_extnw_rs_out
}
