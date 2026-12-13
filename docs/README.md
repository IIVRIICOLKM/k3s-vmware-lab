# K3s 실습 문서

[처음 시작하기](../README.md#시작하기) · [실험 결과](labs/README.md) · [최종 보고서](reports/final-report.md)

| 단계 | 문서 |
|---|---|
| 구축 | [VMware 구축과 복구](setup/vmware.md) · [GPU 호스트 합류와 해제](setup/gpu-host.md) |
| 운영 | [노드 배치와 메모리 예산](operations/capacity.md) · [학습·추론 실행](../README.md#4-작업-실행) · [이미지 빌드 기록](operations/image-builds.md) |
| 배포와 관측 | [Jenkins](../infra/k8s/jenkins/README.md) · [Argo CD](../infra/k8s/argocd/README.md) · [Prometheus·Grafana](../infra/k8s/monitoring/README.md) |
| 장애 검증 | [실행 절차](labs/faults/procedure.md) · [장애 8종 비교](labs/faults/results.md) · [대시보드 캡처](assets/dashboards/) |

## 스크립트 흐름

[`entry.sh`](../scripts/provision/entry.sh)는 호스트 점검부터 VM 3대의 K3s 설치까지 진행합니다. GPU 호스트 합류와 공용 서비스 배포는 별도 단계입니다.

![클러스터 구축 9단계와 실패 처리](assets/diagrams/script-flow-entry.svg)

<details>
<summary>각 단계에서 실행하는 스크립트 보기</summary>

![VM 준비부터 Ansible 적용까지 단계별 처리](assets/diagrams/script-flow-stages.svg)

</details>

<details>
<summary>이미지 빌드·실습·점검 스크립트 흐름 보기</summary>

![필요할 때 개별 실행하는 스크립트](assets/diagrams/script-flow-ops.svg)

</details>

[구축](../scripts/provision/) · [서비스](../scripts/platform/) · [작업](../scripts/workload/) · [CI/CD](../scripts/cicd/) · [검증](../scripts/verify/)

[이전 주차별 계획과 진행 기록](https://github.com/IIVRIICOLKM/k3s-vmware-lab/tree/ab97e0ba6b434bde4fc42bd09fab165a2c47ec60/docs/)에는 폴더 분리 전 스크립트 경로가 남아 있습니다.
