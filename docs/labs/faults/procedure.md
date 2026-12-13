# 장애 실험 절차와 판정 기준

[결과 비교](results.md) · [실험 스크립트](../../../scripts/verify/fault-test.sh) · [설계 원문](https://github.com/IIVRIICOLKM/k3s-vmware-lab/blob/ab97e0ba6b434bde4fc42bd09fab165a2c47ec60/docs/plan-week13-verification.md)

## 1. 시작 전 확인

저장소 루트에서 실험 목록과 절차를 확인합니다. `--dry-run`은 클러스터나 VM을 변경하지 않습니다.

```bash
scripts/verify/fault-test.sh list
scripts/verify/fault-test.sh infer-kill --model-job exp-001 --dry-run
```

`exp-001`은 예시입니다. `--model-job`에는 `DONE` 상태이고 `model.k3sm`이 남아 있는 작업 번호를 사용합니다. Prometheus 지표도 수집하려면 `--prom monitoring/prometheus:9090`을 지정합니다.

## 2. 장애 범위

`scripts/verify/fault-test.sh inspect`로 노드, 볼륨, 단일 복제본, GPU 할당을 확인합니다. 물리 호스트 전체 중단, 단일 제어 노드 장애와 복제되지 않은 디스크의 손실은 복구 시험 범위 밖입니다.

## 3. 실험 조건

노드 4대가 `Ready`이고 MySQL과 레지스트리가 각각 1/1이어야 합니다. `k3slab-fault` 네임스페이스가 남아 있으면 원인을 확인합니다. GPU 실험은 다른 GPU 작업이 없을 때 하나씩 진행합니다.

## 4. 실험별 성공 기준

| ID | 명령 | 확인할 결과 |
|---|---|---|
| F1 | `infer-kill` | 새 파드가 10초 안에 Ready, 장치 일치, 마지막 30건 모두 200. 기준은 모델이 작고 이미지가 캐시된 조건 |
| F2 | `train-kill` | 정상 종료 시 중단 체크포인트에서 재개, 강제 종료 시 완료 에폭 보존. 최종 DONE과 모델 파일 확인 |
| F3 | `node-stop` | NotReady 감지, 다른 노드에서 복제본 3개 Ready, VM 기동 뒤 노드 4대 Ready |
| F4 | `mysql-down` | 새 작업 등록 차단, 기존 추론 실패 0건, 복구 후 작업 이력과 PVC 유지 |
| F5 | `gpu-busy` | GPU 요청 파드가 Pending, CPU 재배포 후 응답, GPU 반납 후 CUDA로 복귀 |
| F6 | `registry-down` | 캐시된 이미지로 기동, 레지스트리 확인이 필요한 파드는 복구 후 자동 재시도 |
| F7 | `overload` | 200과 429만 발생, 429 응답 중앙값이 더 짧고 부하 종료 후 큐가 비어 정상 응답 |
| F8 | `bad-deploy` | 새 이미지 받기 실패, CPU는 기존 서비스 유지, 롤백 후 Ready와 200 확인. GPU 중단 시간은 별도 기록 |

## 5. 측정 방법

파드·노드 상태는 약 1초 간격으로 확인합니다. 요청 실패 구간은 첫 실패부터 마지막 실패까지입니다. 짧은 포화는 대시보드에서 누락될 수 있어 클라이언트의 HTTP 코드별 건수도 기록합니다.

## 6. 실행 순서와 승인

1. `inspect` → F7 → F8 CPU → F1 CPU 순으로 시작합니다. 중단·삭제 실험은 건별로 승인받고 터미널에서 `yes`를 입력하거나 승인 후 `--yes`를 사용합니다.
2. Jenkins·Kaniko 빌드가 없을 때 F6, DB를 쓰는 작업이 없을 때 F4를 진행합니다.
3. F5 → F2 → F1·F8 GPU 순으로 진행하고 매번 GPU가 반납됐는지 확인합니다.
4. F3은 마지막에 진행합니다. **VM 전원을 강제로 끄면 해당 노드의 다른 서비스도 멈춥니다.** `worker-cpu-2`의 Argo CD와 Gitea 중단 영향을 확인하고, 다른 파드가 있을 때는 영향 범위를 승인받은 경우에만 `--allow-other-pods`를 사용합니다.

## 7. 복구 확인

종료 시 스크립트가 복구를 시도합니다. 노드·서비스 상태, 시험 네임스페이스와 릴리스 삭제, GPU 반납을 확인합니다. 중간에 끊겼다면 먼저 `scripts/verify/fault-test.sh cleanup --node worker-cpu-2 --dry-run`으로 대상을 검토합니다.

실제 `cleanup`은 시험 네임스페이스와 `train-fault-*` 릴리스를 삭제하고, 중단된 MySQL·레지스트리와 대상 VM을 기동합니다. 다른 실험이 진행 중이면 실행하지 않습니다.
