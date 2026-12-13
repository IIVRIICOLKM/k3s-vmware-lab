# MySQL 작업 상태와 재개

2026-11-07 · 18개 항목 통과 · [시험 스크립트](../../../scripts/verify/job-db-test.sh) · [전체 로그](https://github.com/IIVRIICOLKM/k3s-vmware-lab/blob/ab97e0ba6b434bde4fc42bd09fab165a2c47ec60/docs/labs/job-db-20261107-1258.md)

| 단계 | 확인한 동작 |
|---|---|
| 1. 등록 | 파드 생성 전 PENDING을 기록하고 실행 후 RUNNING으로 전환 |
| 2. 중복 요청 | 같은 번호를 다시 제출하면 기존 상태를 반환하고 Job 1개 유지 |
| 3. 재개 | SIGTERM으로 INTERRUPTED와 체크포인트를 기록하고 재시도 파드가 이어서 실행 |

## 4. 학습 중 DB 중단

DB가 멈춘 사이에도 학습은 에폭 3에서 5까지 진행했습니다. 복구 후 보류한 기록을 반영해 에폭 1–8 이력이 모두 남았고 최종 상태는 DONE이었습니다.

완료한 작업 번호로 다시 요청해도 새 파드는 생성되지 않았습니다. 없는 데이터 파일은 재시도 없이 FAILED로 끝났고, 업로드한 `.npz`로 학습한 모델은 추론 요청에 클래스와 버전을 반환했습니다.

[신규 등록과 기존 추론에 미친 영향](../faults/results.md)
