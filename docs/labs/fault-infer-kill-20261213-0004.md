# F1 추론 파드 강제 종료 시험 (2026-12-13 00:04)

- 생성: `scripts/fault-test.sh infer-kill --model-job bench-large --gpu 0 --mode force --prom monitoring/prometheus:9090 --yes`
- 설계: `docs/plan-week13-verification.md`. 시각은 이 PC(gpu-host) 시계 기준이고, 측정 오차는 확인 간격(약 1초) 안팎이다.
- 대상: 릴리스 `infer-fault`(네임스페이스 `k3slab-fault`), 모델 작업 `bench-large`, 이미지 `infer-worker:v0.2`, 장치 `cpu`(GPU 0), 종료 방식 `force`

**실험 시작: ci 네임스페이스 파드 (Jenkins 에이전트 = 빌드 중)**

```text
NAME        READY   STATUS    RESTARTS   AGE   IP           NODE           NOMINATED NODE   READINESS GATES
jenkins-0   1/1     Running   0          53m   10.42.3.10   worker-cpu-1   <none>           <none>
```

**실험 시작: gpu-host CPU·메모리 사용량 (kubectl top)**

```text
Error from server (NotFound): nodemetrics.metrics.k8s.io "gpu-host" not found
```

## 1. 평상시

- 추론 파드 `infer-fault-d5fdb8c67-cp4pk`(노드 gpu-host)가 Ready이고, 프로버 요청이 모두 200이다.

## 2. 장애

- 파드 삭제 시각 T0 = 00:04:58

- 📏 복구 시간 (T0 → 새 파드 Ready): **1.5초**

**새 파드 infer-fault-d5fdb8c67-nmrnn 의 시각 (쿠버네티스 기록, 1초 단위)**

```text
생성 2026-12-12T15:04:58Z → 스케줄 +0s → 컨테이너 시작 +0s → Ready +0s
```

- 📏 컨트롤러가 새 파드를 만들기까지 (T0 → 생성): **0초 안팎(1초 단위)**

**파드 목록 (시도한 파드 수와 상태)**

```text
infer-fault-d5fdb8c67-nmrnn  Running  node=gpu-host  restarts=0  
```

**관련 이벤트 (최근 15개)**

```text
29s         Normal    ScalingReplicaSet   deployment/infer-fault             Scaled up replica set infer-fault-d5fdb8c67 from 0 to 1
28s         Normal    SuccessfulCreate    replicaset/infer-fault-d5fdb8c67   Created pod: infer-fault-d5fdb8c67-cp4pk
27s         Warning   Unhealthy           pod/infer-fault-d5fdb8c67-cp4pk    Readiness probe failed: Get "http://10.42.2.203:8080/healthz": dial tcp 10.42.2.203:8080: connect: connection refused
27s         Normal    Created             pod/infer-fault-d5fdb8c67-cp4pk    Container created
27s         Normal    Started             pod/infer-fault-d5fdb8c67-cp4pk    Container started
27s         Normal    Pulled              pod/infer-fault-d5fdb8c67-cp4pk    Container image "registry.k3slab.local:5000/infer-worker:v0.2" already present on machine and can be accessed by the pod
20s         Normal    Started             pod/fault-probe                    Container started
20s         Normal    Created             pod/fault-probe                    Container created
20s         Normal    Pulled              pod/fault-probe                    Container image "docker.io/curlimages/curl:8.23.0" already present on machine and can be accessed by the pod
12s         Normal    Killing             pod/infer-fault-d5fdb8c67-cp4pk    Stopping container worker
12s         Normal    Pulled              pod/infer-fault-d5fdb8c67-nmrnn    Container image "registry.k3slab.local:5000/infer-worker:v0.2" already present on machine and can be accessed by the pod
12s         Normal    Created             pod/infer-fault-d5fdb8c67-nmrnn    Container created
12s         Normal    Started             pod/infer-fault-d5fdb8c67-nmrnn    Container started
12s         Warning   Unhealthy           pod/infer-fault-d5fdb8c67-nmrnn    Readiness probe failed: Get "http://10.42.2.204:8080/healthz": dial tcp 10.42.2.204:8080: connect: connection refused
12s         Normal    SuccessfulCreate    replicaset/infer-fault-d5fdb8c67   Created pod: infer-fault-d5fdb8c67-nmrnn
```

**프로버 요약 (초당 약 10회 요청, 실패 = HTTP 200이 아닌 응답 또는 시간 초과 000)**

```text
total=153 failed=7 codes=000:7,200:146
first_fail_after_t0=-0.7 last_fail_after_t0=1.0 fail_window=1.6
```

- 📏 실패한 요청 수: **7 / 153 (코드별 000:7,200:146)**

- 📏 실패 구간 (첫 실패 ~ 마지막 실패): **1.6초 (T0+-0.7s ~ T0+1.0s)**

**Prometheus: 요청 결과별 증가량  (쿼리: sum by (result) (increase(k3slab_infer_requests_total{namespace="k3slab-fault"}[89s])))**

```text
result=ok	172.30259999999998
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

- ✅ **PASS** — 새 파드의 계산 장치가 cpu (/metrics의 device)

- ✅ **PASS** — 복구 시간이 10초 이내 (작은 모델 기준: 반복 실측 1.3~1.5초, 큰 모델은 다시 정한다)

## 4. 되돌리기

- ✅ **PASS** — 실험용 네임스페이스(k3slab-fault)가 사라짐

- ✅ **PASS** — 노드 4개 모두 Ready

- ✅ **PASS** — MySQL이 1/1 Ready

- ✅ **PASS** — 레지스트리가 1/1 Ready

## 결과 요약

PASS 8, FAIL 0
