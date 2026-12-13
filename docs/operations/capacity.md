# 노드 배치와 메모리 예산

VM 3대에 총 12 GB를 배정했습니다. 빌드 에이전트와 학습·추론 파드는 VM을 실행하는 물리 PC에서 함께 동작합니다.

## 2026-11-22 측정 결과

단위는 MiB입니다. 요청량과 한도는 배포 전 계획값이고 사용량은 배포 후 `kubectl top` 표본입니다.

| 노드 | 주요 서비스 | 요청 합계 | 한도 합계 | 실제 사용량 |
|---|---|---:|---:|---:|
| k3s-server (3 GB) | 제어 평면 | 172 | 234 | 1,903–1,982 |
| worker-cpu-1 (6 GB) | 레지스트리, MySQL, Jenkins, 모니터링 | 2,016 | 약 3,650 | 2,098–2,196 |
| worker-cpu-2 (3 GB) | Argo CD, Gitea | 656 | 1,728 | 998–1,111 |

`gpu-host`에는 VM 메모리 사용량까지 고려해 파드 요청 합계를 8 GiB 이내로 잡고 Jenkins 에이전트를 한 번에 하나만 실행합니다. 예상 최대 요청량은 약 5.3 GiB입니다.

## 배치 기준

- VM별 메모리 요청 합계는 할당 가능량의 70% 이내로 잡습니다. 한도 합계는 할당 가능량에서 OS 기본 사용량과 여유 300 MiB를 뺀 값과 비교합니다.
- `worker-cpu-2`에 모니터링까지 올리면 한도가 3,008 MiB로 예산 1,860 MiB를 넘습니다. 모니터링을 `worker-cpu-1`에 두었고, 배포 후 `worker-cpu-2`의 한도 합계는 1,600 MiB였습니다.
- 설정을 늘리기 전 [자원 점검](../../scripts/verify/capacity-report.sh)으로 다시 측정합니다. 12월 대시보드 촬영 중 Grafana는 한도 512 MiB에 근접한 420–473 MiB를 사용했습니다.

## 데이터 위치

| 위치 | 로컬 저장 데이터 |
|---|---|
| worker-cpu-1 | 레지스트리 20 Gi, MySQL 5 Gi, Jenkins 5 Gi, Prometheus 3 Gi |
| worker-cpu-2 | Gitea 1 Gi |
| gpu-host | `/var/lib/k3slab/checkpoints`, `/var/lib/k3slab/datasets` |

VM을 재생성하면 해당 노드의 로컬 볼륨을 잃을 수 있습니다. 디스크 교체나 VM 재구축 전에 별도로 백업합니다.

[배치 결정(원문 4.5절)과 증설 검토](https://github.com/IIVRIICOLKM/k3s-vmware-lab/blob/ab97e0ba6b434bde4fc42bd09fab165a2c47ec60/docs/plan-week11-capacity.md) · [서비스별 실측](../labs/README.md)
