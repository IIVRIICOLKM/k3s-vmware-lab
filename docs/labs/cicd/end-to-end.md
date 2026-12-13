# Gitea 커밋부터 추론 배포까지

두 시험 모두 62개 항목을 통과했습니다. Jenkins가 내부 Gitea의 `main`을 1분마다 확인하고, 검사와 빌드가 성공하면 배포 태그를 커밋합니다. Argo CD가 이 값을 반영한 뒤 새 파드의 이미지 digest를 대조했습니다.

| 측정 구간 | [2026-11-22](https://github.com/IIVRIICOLKM/k3s-vmware-lab/blob/ab97e0ba6b434bde4fc42bd09fab165a2c47ec60/docs/labs/cicd-e2e-20261122-2141.md) | [2026-12-12](https://github.com/IIVRIICOLKM/k3s-vmware-lab/blob/ab97e0ba6b434bde4fc42bd09fab165a2c47ec60/docs/labs/cicd-e2e-20261212-2319.md) |
|---|---:|---:|
| 코드 커밋 → 새 파드 이미지 확인 | 320.1초 | 288.6초 |
| 단위 시험이 실패하는 커밋 → 빌드 실패 | 25.9초 | 32.0초 |
| 되돌림 커밋 → 재배포 | 243.0초 | 279.9초 |

두 번 모두 단위 시험에 실패하면 새 이미지와 태그 커밋이 생성되지 않았고 기존 배포가 유지됐습니다. 봇의 태그 커밋은 Jenkins에서 `NOT_BUILT`로 끝나 반복 빌드를 막았습니다.

## 추론 지연 (원문 2-2절)

11월 [대시보드](../../assets/dashboards/cicd-e2e-20261122-dashboard-infer.png)의 p50은 약 0.25 ms, p95는 약 0.475 ms였습니다. 두 값 모두 첫 히스토그램 구간(0.5 ms 이하) 안에서 보간한 추정치입니다.

## DNS 수정 전후 동기화 (원문 6절)

이미지가 노드에 있는 상태에서 Application 생성부터 Synced + Healthy까지 [수정 전](argocd.md) 21초, [수정 후](../platform/dns.md) 3.9초와 4.0초가 걸렸습니다. 새 커밋의 전체 배포 시간에는 폴링 대기와 빌드 시간도 포함됩니다.
