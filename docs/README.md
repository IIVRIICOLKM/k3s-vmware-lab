# K3s 실습 문서

[시작하기](../README.md#시작하기) · [최종 보고서](final-report.md) · [실험 결과](labs/README.md) · [장애 실험 비교](labs/faults.md)

## 구축과 운영

| 작업 | 안내 |
|---|---|
| VM 생성·재기동 | [VMware 구축과 복구](vmware-iac-handoff.md) |
| 물리 GPU 연결 | [호스트 합류와 해제](gpu-host-join-prep.md) |
| 서비스 배치 | [노드별 메모리 예산과 실측](plan-week11-capacity.md) |
| 학습·추론 | [작업 실행](../README.md#4-작업-실행) · [이미지 빌드 기록](image-builds.md) |
| 자동 배포 | [Jenkins](../infra/k8s/jenkins/README.md) · [Argo CD](../infra/k8s/argocd/README.md) |
| 관측과 복구 | [Prometheus·Grafana](../infra/k8s/monitoring/README.md) · [장애 실험 절차](plan-week13-verification.md) |

## 스크립트 흐름

[`entry.sh`](../scripts/provision/entry.sh)는 VM 3대에 K3s를 설치합니다. 물리 GPU 합류와 공용 서비스 배포는 따로 실행합니다.

- [전체 9단계](assets/script-flow-entry.svg) · [단계별 처리](assets/script-flow-stages.svg) · [개별 실행 예시](assets/script-flow-ops.svg)
- 현재 스크립트 목록은 [구축](../scripts/provision/) · [서비스](../scripts/platform/) · [작업](../scripts/workload/) · [CI/CD](../scripts/cicd/) · [검증](../scripts/verify/) 폴더에서 확인할 수 있습니다.

[이전 주차별 계획과 진행 기록](https://github.com/IIVRIICOLKM/k3s-vmware-lab/tree/ab97e0ba6b434bde4fc42bd09fab165a2c47ec60/docs/)에는 폴더 분리 전 스크립트 경로가 남아 있습니다.
