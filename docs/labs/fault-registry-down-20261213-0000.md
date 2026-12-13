# F6 레지스트리 중단 시험 (180초) (2026-12-13 00:00)

- 생성: `scripts/fault-test.sh registry-down --down-seconds 180 --prom monitoring/prometheus:9090 --yes`
- 설계: `docs/plan-week13-verification.md`. 시각은 이 PC(gpu-host) 시계 기준이고, 측정 오차는 확인 간격(약 1초) 안팎이다.
- 대상 `k3slab-system/registry`, 확인용 이미지 `registry.k3slab.local:5000/infer-worker:v0.2`, 확인용 파드는 worker-cpu-2(role=app)

**실험 시작: ci 네임스페이스 파드 (Jenkins 에이전트 = 빌드 중)**

```text
NAME        READY   STATUS    RESTARTS   AGE   IP           NODE           NOMINATED NODE   READINESS GATES
jenkins-0   1/1     Running   0          49m   10.42.3.10   worker-cpu-1   <none>           <none>
```

**실험 시작: gpu-host CPU·메모리 사용량 (kubectl top)**

```text
Error from server (NotFound): nodemetrics.metrics.k8s.io "gpu-host" not found
```

## 1. 레지스트리가 없는 동안

- 레지스트리 중단 00:00:40 (파드가 사라지기까지 1.3초)

**확인용 파드 상태**

```text
NAME                READY   STATUS         RESTARTS   AGE   IP           NODE           NOMINATED NODE   READINESS GATES
fault-pull-always   0/1     ErrImagePull   0          6s    10.42.1.11   worker-cpu-2   <none>           <none>
fault-pull-cached   1/1     Running        0          7s    10.42.1.10   worker-cpu-2   <none>           <none>
Always 파드 대기 사유: ErrImagePull
```

**Always 파드 이벤트**

```text
6s          Normal    Scheduled   pod/fault-pull-always   Successfully assigned k3slab-fault/fault-pull-always to worker-cpu-2
6s          Normal    Pulling     pod/fault-pull-always   Pulling image "registry.k3slab.local:5000/infer-worker:v0.2"
1s          Warning   Failed      pod/fault-pull-always   Failed to pull image "registry.k3slab.local:5000/infer-worker:v0.2": failed to pull and unpack image "registry.k3slab.local:5000/infer-worker:v0.2": failed to resolve reference "registry.k3slab.local:5000/infer-worker:v0.2": failed to do request: Head "http://10.43.0.50:5000/v2/infer-worker/manifests/v0.2?ns=%5BREDACTED%5D": dial tcp 10.43.0.50:5000: connect: connection refused
1s          Warning   Failed      pod/fault-pull-always   Error: ErrImagePull
0s          Normal    BackOff     pod/fault-pull-always   Back-off pulling image "registry.k3slab.local:5000/infer-worker:v0.2"
0s          Warning   Failed      pod/fault-pull-always   Error: ImagePullBackOff
```

- 📏 이미지가 노드에 있을 때(IfNotPresent) 중단 시작 → Running: **1.4초 (레지스트리 없이도 시작)**

## 2. 복구

- 📏 replicas 1 → 레지스트리 Ready (t_reg, rollout 대기 포함): **1.8초**

- 📏 레지스트리 Ready → Always 파드 Running (t_pull, 재시도 간격 포함): **3.3초**

- ✅ **PASS** — 이미지가 노드에 있으면 레지스트리 없이도 파드가 시작 (IfNotPresent)

- ✅ **PASS** — 레지스트리 확인이 필요한 파드는 이미지 받기 실패 (ErrImagePull/ImagePullBackOff)

- ✅ **PASS** — 레지스트리 복구 뒤 사람 개입 없이 파드가 Running

- ✅ **PASS** — 복구 뒤 카탈로그에 infer-worker가 있음 (local-path 데이터 보존)

**Prometheus: 레지스트리 준비된 복제본 (중단 동안 0)  (쿼리: min_over_time(kube_deployment_status_replicas_available{namespace="k3slab-system",deployment="registry"}[262s]))**

```text
deployment=registry,instance=10.42.3.3:8080,job=kube-state-metrics,namespace=k3slab-system	0
```

**Prometheus: 이미지 받기 대기 파드  (쿼리: max_over_time(kube_pod_container_status_waiting_reason{namespace="k3slab-fault",reason=~"ErrImagePull|ImagePullBackOff"}[263s]))**

```text
container=c,instance=10.42.3.3:8080,job=kube-state-metrics,namespace=k3slab-fault,pod=fault-pull-always,reason=ErrImagePull,uid=b0c0af19-19c6-4f48-83e1-eeb0bf57a371	1
container=c,instance=10.42.3.3:8080,job=kube-state-metrics,namespace=k3slab-fault,pod=fault-pull-always,reason=ImagePullBackOff,uid=b0c0af19-19c6-4f48-83e1-eeb0bf57a371	1
```

## 3. 되돌리기

- ✅ **PASS** — 실험용 네임스페이스(k3slab-fault)가 사라짐

- ✅ **PASS** — 노드 4개 모두 Ready

- ✅ **PASS** — MySQL이 1/1 Ready

- ✅ **PASS** — 레지스트리가 1/1 Ready

## 결과 요약

PASS 8, FAIL 0
