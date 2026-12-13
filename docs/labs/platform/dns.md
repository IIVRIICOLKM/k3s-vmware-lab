# VM 파드의 서비스 이름 조회 지연

2026-11-22 · [CoreDNS 설정](../../../infra/k8s/coredns-custom.yaml) · [측정 로그와 복구 절차](https://github.com/IIVRIICOLKM/k3s-vmware-lab/blob/ab97e0ba6b434bde4fc42bd09fab165a2c47ec60/docs/labs/dns-localdomain-20261122-1625.md)

VM 파드에서 레지스트리와 MySQL의 전체 서비스 이름을 조회하는 데 각각 **6.01초**가 걸렸습니다. CoreDNS 설정 변경 후 두 이름 모두 **0.01초**에 응답했습니다.

- 파드의 `ndots:5`와 DHCP 검색 도메인 때문에 `.localdomain`을 덧붙인 질의가 먼저 나갔습니다. VMware NAT DNS가 이 질의에 응답하지 않아 다음 조회가 지연됐습니다.
- [서버 역할](../../../infra/ansible/roles/k3s_server/tasks/main.yml)이 배포하는 `coredns-custom`에서 이 영역에 즉시 `NXDOMAIN`을 반환하도록 했습니다.
- 외부 이름 `quay.io`와 `registry-1.docker.io`도 0.01초에 응답했습니다. GPU 호스트 파드는 변경 전후 모두 0.01초였습니다.

실제 `localdomain` 이름을 쓰는 환경에서는 해당 이름까지 차단됩니다. [Argo CD 동기화 시간 비교](../cicd/end-to-end.md)
