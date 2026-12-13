# F3 worker VM 정지 시험 (worker-cpu-2) (2026-12-12 23:57)

- 생성: `scripts/fault-test.sh node-stop --node worker-cpu-2 --toleration-seconds 30 --allow-other-pods --prom monitoring/prometheus:9090 --yes`
- 설계: `docs/plan-week13-verification.md`. 시각은 이 PC(gpu-host) 시계 기준이고, 측정 오차는 확인 간격(약 1초) 안팎이다.
- 노드 `worker-cpu-2` (`/home/lkm/.local/share/k3s-vmware-lab/vms/worker-cpu-2/worker-cpu-2.vmx`), tolerationSeconds `30`, 분산 배치 `끔`, 정지 방식 `vmrun stop hard`(전원 강제 차단)

**worker-cpu-2 에서 도는 다른 파드 (정지하면 함께 멈춘다)**

```text
argocd/argocd-application-controller-0
argocd/argocd-redis-6cc49454d6-fb8xg
argocd/argocd-repo-server-8577b6548c-966gs
argocd/argocd-server-85dd7675d4-45gbw
k3slab-system/gitea-77868c7dc-mzsw8
```

## 1. 평상시

- fault-api 배치: worker-cpu-2 3개  
- 프로버가 worker-cpu-2 가 아닌 노드에서 초당 약 10번 GET 요청을 보낸다.

**정지 전 노드 상태**

```text
NAME           STATUS   ROLES           AGE   VERSION
gpu-host       Ready    <none>          67d   v1.36.4+k3s1
k3s-server     Ready    control-plane   85d   v1.36.4+k3s1
worker-cpu-1   Ready    <none>          85d   v1.36.4+k3s1
worker-cpu-2   Ready    <none>          85d   v1.36.4+k3s1
```

## 2. 장애

- VM 정지 시각 T0 = 23:57:22

- 📏 VM 정지 → 노드 NotReady (t1): **41.3초**

- 📏 VM 정지 → fault-api 3개가 다른 노드에서 모두 Ready (t2): **72.3초 (NotReady 이후 31.0초)**

**재배치 뒤 파드**

```text
NAME                        READY   STATUS        RESTARTS   AGE   IP           NODE           NOMINATED NODE   READINESS GATES
fault-api-9b9bcdccc-9rgww   1/1     Terminating   0          88s   10.42.1.10   worker-cpu-2   <none>           <none>
fault-api-9b9bcdccc-jn6d6   1/1     Terminating   0          88s   10.42.1.9    worker-cpu-2   <none>           <none>
fault-api-9b9bcdccc-m4dbf   1/1     Running       0          1s    10.42.0.17   k3s-server     <none>           <none>
fault-api-9b9bcdccc-rb7zx   1/1     Running       0          1s    10.42.0.18   k3s-server     <none>           <none>
fault-api-9b9bcdccc-tsw5n   1/1     Running       0          1s    10.42.3.14   worker-cpu-1   <none>           <none>
fault-api-9b9bcdccc-vqjh2   1/1     Terminating   0          88s   10.42.1.11   worker-cpu-2   <none>           <none>
```

## 3. 복구

- 📏 VM 기동 → 노드 Ready (t3): **16.8초**

**복구 뒤 파드 (원래 노드로 돌아오지 않는다: 자동 재균형 없음)**

```text
NAME                        READY   STATUS    RESTARTS   AGE   IP           NODE           NOMINATED NODE   READINESS GATES
fault-api-9b9bcdccc-m4dbf   1/1     Running   0          38s   10.42.0.17   k3s-server     <none>           <none>
fault-api-9b9bcdccc-rb7zx   1/1     Running   0          38s   10.42.0.18   k3s-server     <none>           <none>
fault-api-9b9bcdccc-tsw5n   1/1     Running   0          38s   10.42.3.14   worker-cpu-1   <none>           <none>
```

복구 뒤 배치: k3s-server 2개  worker-cpu-1 1개  

**프로버 요약 (초당 약 10회 요청, 실패 = HTTP 200이 아닌 응답 또는 시간 초과 000)**

```text
total=548 failed=97 codes=000:97,200:451
first_fail_after_t0=0.4 last_fail_after_t0=71.8 fail_window=71.5
```

- 📏 실패한 요청 수: **97 / 548 (코드별 000:97,200:451)**

- 📏 실패 구간 (첫 실패 ~ 마지막 실패): **71.5초 (T0+0.4s ~ T0+71.8s)**

**Prometheus: 노드 Ready 지표 (정지 동안 0)  (쿼리: min_over_time(kube_node_status_condition{node="worker-cpu-2",condition="Ready",status="true"}[186s]))**

```text
condition=Ready,instance=10.42.3.3:8080,job=kube-state-metrics,node=worker-cpu-2,status=true	0
```

## 4. 판정

- ✅ **PASS** — VM 정지 뒤 노드가 NotReady로 감지됨

- ✅ **PASS** — fault-api 3개가 사람 개입 없이 다른 노드에서 Ready

- ✅ **PASS** — VM을 켠 뒤 노드가 다시 Ready

## 5. 되돌리기

- ✅ **PASS** — 실험용 네임스페이스(k3slab-fault)가 사라짐

- ✅ **PASS** — 노드 4개 모두 Ready

- ✅ **PASS** — MySQL이 1/1 Ready

- ✅ **PASS** — 레지스트리가 1/1 Ready

## 결과 요약

PASS 7, FAIL 0
