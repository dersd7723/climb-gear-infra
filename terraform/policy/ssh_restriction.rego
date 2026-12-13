package user.cloudstack.ssh

deny[msg] {
  res := input.cloudstack_firewall[_]
  rule := res.rule[_]
  rule.protocol == "tcp"
  rule.ports[_] == "22"
  rule.cidr_list[_] == "0.0.0.0/0"
  msg := "POLICY-01: SSH(22) 포트는 0.0.0.0/0 전체 개방을 허용하지 않습니다."
}
