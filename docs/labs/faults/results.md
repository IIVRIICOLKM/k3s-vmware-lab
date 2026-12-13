# 장애 8종과 복구 결과

2026-11-22부터 12-13까지의 실측입니다. [실험 조건과 판정 기준](procedure.md) · [전체 로그](https://github.com/IIVRIICOLKM/k3s-vmware-lab/tree/ab97e0ba6b434bde4fc42bd09fab165a2c47ec60/docs/labs)

## 워커 VM 정지 (F3)

`worker-cpu-2`를 강제로 끄고 서비스 요청과 파드 3개의 재배치를 추적했습니다. 조건별로 한 번씩 실행했습니다.

| 배치 조건 | NotReady 감지 | 복제본 3개 복구 | 첫 실패부터 마지막 실패까지 | 실패 / 전체 요청 |
|---|---:|---:|---:|---:|
| [한 노드, 기본 300초](https://github.com/IIVRIICOLKM/k3s-vmware-lab/blob/ab97e0ba6b434bde4fc42bd09fab165a2c47ec60/docs/labs/fault-node-stop-20261212-2340.md) | 53.2초 | 354.8초 | 354.4초 | 592 / 1,041 |
| [세 노드 분산, 300초](https://github.com/IIVRIICOLKM/k3s-vmware-lab/blob/ab97e0ba6b434bde4fc42bd09fab165a2c47ec60/docs/labs/fault-node-stop-20261212-2349.md) | 44.4초 | 345.6초 | 57.2초 | 35 / 3,304 |
| [한 노드, 30초](https://github.com/IIVRIICOLKM/k3s-vmware-lab/blob/ab97e0ba6b434bde4fc42bd09fab165a2c47ec60/docs/labs/fault-node-stop-20261212-2357.md) | 41.3초 | 72.3초 | 71.5초 | 97 / 548 |

**복제본을 분산하자 나머지 두 파드가 계속 응답해 일부 요청만 실패했습니다.** 재배치 시간을 가장 많이 줄인 설정은 `tolerationSeconds: 30`이었습니다. 두 설정을 함께 쓰는 경우는 측정하지 않았습니다.

VM을 켠 뒤 16.8–16.9초 만에 노드가 Ready로 돌아왔습니다. 옮겨간 파드는 자동으로 돌아오지 않았습니다. 같은 노드에 고정된 Argo CD와 Gitea도 함께 중단됐습니다.

[기본 화면](../../assets/dashboards/fault-node-stop-20261212-2340-dashboard.png) · [분산 화면](../../assets/dashboards/fault-node-stop-20261212-2349-dashboard.png) · [30초 설정 화면](../../assets/dashboards/fault-node-stop-20261212-2357-dashboard.png)

## 파드와 작업 중단

| 실험 | 결과 | 해석 |
|---|---|---|
| F1 추론 파드 종료 | 작은 모델 CPU 강제 종료 3회 1.4·1.5·1.4초, 정상 종료 1.3초, GPU 강제 종료 1.5초 | 재생성은 자동입니다. 메모리에 있던 요청은 다시 보내야 합니다. |
| F1 큰 모델 68 MB | [CPU](https://github.com/IIVRIICOLKM/k3s-vmware-lab/blob/ab97e0ba6b434bde4fc42bd09fab165a2c47ec60/docs/labs/fault-infer-kill-20261213-0004.md) 1.5초, 7/153건 실패. [GPU](https://github.com/IIVRIICOLKM/k3s-vmware-lab/blob/ab97e0ba6b434bde4fc42bd09fab165a2c47ec60/docs/labs/fault-infer-kill-20261213-0005.md) 2.7초, 8/185건 실패 | 준비 완료 시간과 실패 건수를 함께 봅니다. |
| F2 [학습 강제 종료](https://github.com/IIVRIICOLKM/k3s-vmware-lab/blob/ab97e0ba6b434bde4fc42bd09fab165a2c47ec60/docs/labs/fault-train-kill-20261123-0413.md) | 15.8초 후 에폭 2 체크포인트에서 재개, 에폭 8 완료 | 진행 중이던 에폭 3은 다시 계산했습니다. |
| F2 [학습 정상 종료](https://github.com/IIVRIICOLKM/k3s-vmware-lab/blob/ab97e0ba6b434bde4fc42bd09fab165a2c47ec60/docs/labs/fault-train-kill-20261123-0416.md) | 에폭 3의 첫 스텝을 보존하고 14.1초 후 재개, 에폭 6 완료 | [중단 시 저장한 체크포인트](https://github.com/IIVRIICOLKM/k3s-vmware-lab/blob/ab97e0ba6b434bde4fc42bd09fab165a2c47ec60/docs/labs/train-resume-20261123-0416.md)와 재개 지점이 같았습니다. |

[작은 모델](../../assets/dashboards/fault-infer-kill-20261123-0407-dashboard.png) · [큰 모델](../../assets/dashboards/fault-infer-kill-20261213-0005-dashboard.png) · [학습 중](../../assets/dashboards/fault-train-kill-20261123-0413-dashboard.png) · [학습 완료](../../assets/dashboards/fault-train-kill-20261123-0413-dashboard-done.png)

## 서비스 중단과 과부하

| 실험 | 관찰 결과 |
|---|---|
| F4 [MySQL 중단](https://github.com/IIVRIICOLKM/k3s-vmware-lab/blob/ab97e0ba6b434bde4fc42bd09fab165a2c47ec60/docs/labs/fault-mysql-down-20261123-0351.md) | 새 작업 등록은 실패했고 기존 추론 1,932건은 모두 성공했습니다. DB 복구에 6.9초가 걸렸고 작업 14건과 이벤트 84건을 보존했습니다. |
| F5 [GPU 점유](https://github.com/IIVRIICOLKM/k3s-vmware-lab/blob/ab97e0ba6b434bde4fc42bd09fab165a2c47ec60/docs/labs/fault-gpu-busy-20261123-0404.md) | GPU 요청 파드는 Pending에 머물렀습니다. CPU로 다시 배포한 뒤 6.7초에 Ready, GPU 복귀에 12.5초가 걸렸습니다. |
| F6 레지스트리 중단 | 캐시된 이미지는 1.4초 만에 실행됐습니다. 레지스트리 복구 후 이미지 재시도는 [60초 중단](https://github.com/IIVRIICOLKM/k3s-vmware-lab/blob/ab97e0ba6b434bde4fc42bd09fab165a2c47ec60/docs/labs/fault-registry-down-20261123-0346.md)에서 40.7초, [180초 중단](https://github.com/IIVRIICOLKM/k3s-vmware-lab/blob/ab97e0ba6b434bde4fc42bd09fab165a2c47ec60/docs/labs/fault-registry-down-20261213-0000.md)에서 3.3초 걸렸습니다. |
| F7 [큐 포화](https://github.com/IIVRIICOLKM/k3s-vmware-lab/blob/ab97e0ba6b434bde4fc42bd09fab165a2c47ec60/docs/labs/fault-overload-20261122-1943.md) | 요청 300건 중 101건은 200, 199건은 429였습니다. 응답 중앙값은 각각 294 ms와 4 ms였습니다. 동시 요청 설정은 150, 실측 최대 연결은 25개였습니다. |
| F8 잘못된 태그 배포 | [CPU](https://github.com/IIVRIICOLKM/k3s-vmware-lab/blob/ab97e0ba6b434bde4fc42bd09fab165a2c47ec60/docs/labs/fault-bad-deploy-20261122-2038.md)는 기존 파드가 유지돼 509건 모두 성공했습니다. [GPU](https://github.com/IIVRIICOLKM/k3s-vmware-lab/blob/ab97e0ba6b434bde4fc42bd09fab165a2c47ec60/docs/labs/fault-bad-deploy-20261123-0409.md)는 기존 파드가 먼저 종료돼 46.8초 동안 299건 중 90건이 실패했습니다. 롤백은 각각 0.3초와 9.8초 걸렸습니다. |

[MySQL](../../assets/dashboards/fault-mysql-down-20261123-0351-dashboard.png) · [GPU 점유](../../assets/dashboards/fault-gpu-busy-20261123-0404-dashboard.png) · [레지스트리 60초](../../assets/dashboards/fault-registry-down-20261123-0346-dashboard.png) · [레지스트리 180초](../../assets/dashboards/fault-registry-down-20261213-0000-dashboard.png)

초기 GPU 점유 시험에서는 종료 중인 파드를 너무 일찍 검사해 한 항목이 실패했습니다. 대기 처리를 수정하고 재시험해 11개 항목을 통과했습니다. 전체 시행 내역은 [13주](https://github.com/IIVRIICOLKM/k3s-vmware-lab/blob/ab97e0ba6b434bde4fc42bd09fab165a2c47ec60/docs/labs/fault-week13-summary-20261122.md) · [14주](https://github.com/IIVRIICOLKM/k3s-vmware-lab/blob/ab97e0ba6b434bde4fc42bd09fab165a2c47ec60/docs/labs/fault-week14-summary-20261123.md) · [15주](https://github.com/IIVRIICOLKM/k3s-vmware-lab/blob/ab97e0ba6b434bde4fc42bd09fab165a2c47ec60/docs/labs/fault-week15-summary-20261213.md) 기록에 있습니다.
