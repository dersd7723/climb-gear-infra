package user.cloudstack.sizing

deny[msg] {
  res := input.cloudstack_instance[_]
  not contains(lower(res.service_offering), "small")
  not contains(lower(res.service_offering), "medium")
  not contains(lower(res.service_offering), "micro")
  msg := sprintf("POLICY-02: 비용 통제를 위해 허용되지 않은 인스턴스 규격(%s) 사용이 차단되었습니다.", [res.service_offering])
}
