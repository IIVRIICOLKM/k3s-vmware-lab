# 실험 결과

[문서 홈](../README.md) · [최종 보고서](../reports/final-report.md) · [장애 8종 비교](faults/results.md) · [전체 실행 로그](https://github.com/IIVRIICOLKM/k3s-vmware-lab/tree/ab97e0ba6b434bde4fc42bd09fab165a2c47ec60/docs/labs)

## 정상 실행과 재현성

2026-12-12에 [시나리오 시험](../../scripts/verify/scenario-test.sh) 15개 항목을 모두 통과했습니다. [실행 명령과 원본 출력](https://github.com/IIVRIICOLKM/k3s-vmware-lab/blob/ab97e0ba6b434bde4fc42bd09fab165a2c47ec60/docs/labs/scenario-20261212-2316.md)

| 시험 | 결과 |
|---|---|
| 전체 흐름 | `job.sh` 명령 6개로 학습 등록부터 결과 확인, 추론 응답, 종료까지 19.1초. 학습은 9.3초 |
| 요청 분배 | `whoami` 파드 3개에 총 300건을 동시 10건씩 전송. 112·99·89건으로 나뉘고 실패 0건 |
| 재현성 | 작업 번호만 바꿔 3에폭씩 2회 실행. 번호를 제외한 Job 설정, 이미지 digest, 파일 7개 구조와 DB 기록 항목 일치. 두 번 모두 최종 loss 0.0009 |

## 분야별 기록

| 분야 | 실험 |
|---|---|
| 플랫폼 | [K3s 기본 동작](platform/k3s.md) · [DNS 지연](platform/dns.md) · [모니터링](platform/monitoring.md) |
| 학습·추론 | [작업 DB와 재개](workload/job-db.md) · [배치와 CPU·GPU 성능](workload/inference.md) |
| CI/CD | [Jenkins 빌드](cicd/jenkins.md) · [Argo CD 동기화](cicd/argocd.md) · [커밋부터 배포까지](cicd/end-to-end.md) |
| 장애와 복구 | [실험 절차](faults/procedure.md) · [장애별 복구 시간](faults/results.md) |

[검증 스크립트](../../scripts/verify/)를 실행하면 해당 분야의 `runs/` 폴더에 시각별 보고서가 생성됩니다. [대시보드 캡처](../assets/dashboards/)는 이미지 폴더에서 확인할 수 있습니다.
