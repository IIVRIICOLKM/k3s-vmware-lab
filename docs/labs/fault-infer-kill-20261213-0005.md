# F1 추론 파드 강제 종료 시험 (2026-12-13 00:05)

- 생성: `scripts/fault-test.sh infer-kill --model-job bench-large --gpu 1 --tag git-760a534 --mode force --prom monitoring/prometheus:9090 --yes`
- 설계: `docs/plan-week13-verification.md`. 시각은 이 PC(gpu-host) 시계 기준이고, 측정 오차는 확인 간격(약 1초) 안팎이다.
- 대상: 릴리스 `infer-fault`(네임스페이스 `k3slab-fault`), 모델 작업 `bench-large`, 이미지 `infer-worker:git-760a534`, 장치 `cuda`(GPU 1), 종료 방식 `force`

**실험 시작: ci 네임스페이스 파드 (Jenkins 에이전트 = 빌드 중)**

```text
NAME        READY   STATUS    RESTARTS   AGE   IP           NODE           NOMINATED NODE   READINESS GATES
jenkins-0   1/1     Running   0          55m   10.42.3.10   worker-cpu-1   <none>           <none>
```

**실험 시작: gpu-host CPU·메모리 사용량 (kubectl top)**

```text
Error from server (NotFound): nodemetrics.metrics.k8s.io "gpu-host" not found
```

## 1. 평상시

- 추론 파드 `infer-fault-7bc7f5fb46-v7n4c`(노드 gpu-host)가 Ready이고, 프로버 요청이 모두 200이다.

## 2. 장애

- 파드 삭제 시각 T0 = 00:06:16

- 📏 복구 시간 (T0 → 새 파드 Ready): **2.7초**

**새 파드 infer-fault-7bc7f5fb46-qkdhw 의 시각 (쿠버네티스 기록, 1초 단위)**

```text
생성 2026-12-12T15:06:16Z → 스케줄 +0s → 컨테이너 시작 +1s → Ready +2s
```

- 📏 컨트롤러가 새 파드를 만들기까지 (T0 → 생성): **0초 안팎(1초 단위)**

**파드 목록 (시도한 파드 수와 상태)**

```text
infer-fault-7bc7f5fb46-qkdhw  Running  node=gpu-host  restarts=0  
```

**관련 이벤트 (최근 15개)**

```text
31s         Normal    ScalingReplicaSet   deployment/infer-fault              Scaled up replica set infer-fault-7bc7f5fb46 from 0 to 1
30s         Normal    SuccessfulCreate    replicaset/infer-fault-7bc7f5fb46   Created pod: infer-fault-7bc7f5fb46-v7n4c
28s         Normal    Started             pod/infer-fault-7bc7f5fb46-v7n4c    Container started
28s         Normal    Pulled              pod/infer-fault-7bc7f5fb46-v7n4c    Container image "registry.k3slab.local:5000/infer-worker:git-760a534" already present on machine and can be accessed by the pod
28s         Normal    Created             pod/infer-fault-7bc7f5fb46-v7n4c    Container created
28s         Warning   Unhealthy           pod/infer-fault-7bc7f5fb46-v7n4c    Readiness probe failed: Get "http://10.42.2.205:8080/healthz": dial tcp 10.42.2.205:8080: connect: connection refused
21s         Normal    Started             pod/fault-probe                     Container started
21s         Normal    Created             pod/fault-probe                     Container created
21s         Normal    Pulled              pod/fault-probe                     Container image "docker.io/curlimages/curl:8.23.0" already present on machine and can be accessed by the pod
13s         Normal    Created             pod/infer-fault-7bc7f5fb46-qkdhw    Container created
13s         Normal    Pulled              pod/infer-fault-7bc7f5fb46-qkdhw    Container image "registry.k3slab.local:5000/infer-worker:git-760a534" already present on machine and can be accessed by the pod
13s         Normal    Killing             pod/infer-fault-7bc7f5fb46-v7n4c    Stopping container worker
13s         Normal    SuccessfulCreate    replicaset/infer-fault-7bc7f5fb46   Created pod: infer-fault-7bc7f5fb46-qkdhw
12s         Normal    Started             pod/infer-fault-7bc7f5fb46-qkdhw    Container started
12s         Warning   Unhealthy           pod/infer-fault-7bc7f5fb46-qkdhw    Readiness probe failed: Get "http://10.42.2.206:8080/healthz": dial tcp 10.42.2.206:8080: connect: connection refused
```

**프로버 요약 (초당 약 10회 요청, 실패 = HTTP 200이 아닌 응답 또는 시간 초과 000)**

```text
total=185 failed=8 codes=000:8,200:177
first_fail_after_t0=0.8 last_fail_after_t0=2.6 fail_window=1.8
```

- 📏 실패한 요청 수: **8 / 185 (코드별 000:8,200:177)**

- 📏 실패 구간 (첫 실패 ~ 마지막 실패): **1.8초 (T0+0.8s ~ T0+2.6s)**

**Prometheus: 요청 결과별 증가량  (쿼리: sum by (result) (increase(k3slab_infer_requests_total{namespace="k3slab-fault"}[92s])))**

```text
result=ok	124.413
result=rejected	0
result=timeout	0
result=bad_request	0
result=failed	0
```

**Prometheus: 컨테이너 재시작 횟수  (쿼리: max(kube_pod_container_status_restarts_total{namespace="k3slab-fault"}))**

```text
	0
```

## 3. 판정

- ✅ **PASS** — 새 파드가 사람 개입 없이 Ready

- ✅ **PASS** — 복구 뒤 마지막 30개 요청이 모두 200

- ✅ **PASS** — 새 파드의 계산 장치가 cuda (/metrics의 device)

- ✅ **PASS** — 복구 시간이 10초 이내 (작은 모델 기준: 반복 실측 1.3~1.5초, 큰 모델은 다시 정한다)

## 4. 되돌리기

- ✅ **PASS** — 실험용 네임스페이스(k3slab-fault)가 사라짐

- ✅ **PASS** — 노드 4개 모두 Ready

- ✅ **PASS** — MySQL이 1/1 Ready

- ✅ **PASS** — 레지스트리가 1/1 Ready

- ✅ **PASS** — GPU를 쓰는 파드가 남아 있지 않음 (GPU 반납)

## 결과 요약

PASS 9, FAIL 0
