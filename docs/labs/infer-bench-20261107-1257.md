# 추론 배치와 CPU·GPU 비교

`infer-worker:v0.2` · [11월 7일 로그](https://github.com/IIVRIICOLKM/k3s-vmware-lab/blob/ab97e0ba6b434bde4fc42bd09fab165a2c47ec60/docs/labs/infer-bench-20261107-1257.md) · [12월 12일 재시험](https://github.com/IIVRIICOLKM/k3s-vmware-lab/blob/ab97e0ba6b434bde4fc42bd09fab165a2c47ec60/docs/labs/infer-bench-20261212-2318.md)

## ① 배치 처리

요청 400건, 동시 요청 설정 100, 큐 500, 스레드 1개로 측정했습니다. 배치마다 `WORK_MS=20`의 고정 비용을 넣었습니다.

| 날짜 | 배치 1 | 배치 8 |
|---|---:|---:|
| 2026-11-07 | 8.08초 | 1.28초 |
| 2026-12-12 | 8.09초 | 1.45초 |

## ② 과부하

큐 20, 배치 4, `WORK_MS=50`, 동시 요청 설정 150에서 300건을 전송했습니다. 큐가 가득 차서 HTTP 429로 거절한 요청은 11월에 211건, 12월에 203건이었습니다.

## CPU와 RTX 3090

[실제 계산 시험](https://github.com/IIVRIICOLKM/k3s-vmware-lab/blob/ab97e0ba6b434bde4fc42bd09fab165a2c47ec60/docs/labs/infer-gpu-bench-20261107-1246.md)은 고정 비용을 빼고 배치 8, 스레드 2개로 조건별 400건씩 처리했습니다. 모두 성공했습니다.

| 모델 | CPU 계산 합계 | GPU 계산 합계 | CPU 총 경과 | GPU 총 경과 |
|---|---:|---:|---:|---:|
| 소형 | 0.003초 | 0.076초 | 1.27초 | 1.21초 |
| 대형 | 4.488초 | 0.111초 | 2.30초 | 1.25초 |

계산 합계는 두 스레드의 배치 계산 시간을 더한 값이라 총 경과 시간보다 클 수 있습니다. 대형 모델의 계산 시간은 GPU에서 약 40분의 1로 줄었고, 전체 요청 처리 시간은 2.30초에서 1.25초로 줄었습니다.
