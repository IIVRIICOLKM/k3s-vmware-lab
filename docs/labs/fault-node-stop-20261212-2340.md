# F3 worker VM 정지 시험 (worker-cpu-2) (2026-12-12 23:40)

- 생성: `scripts/fault-test.sh node-stop --node worker-cpu-2 --allow-other-pods --prom monitoring/prometheus:9090 --yes`
- 설계: `docs/plan-week13-verification.md`. 시각은 이 PC(gpu-host) 시계 기준이고, 측정 오차는 확인 간격(약 1초) 안팎이다.
- 노드 `worker-cpu-2` (`/home/lkm/.local/share/k3s-vmware-lab/vms/worker-cpu-2/worker-cpu-2.vmx`), tolerationSeconds `기본 300`, 분산 배치 `끔`, 정지 방식 `vmrun stop hard`(전원 강제 차단)

**worker-cpu-2 에서 도는 다른 파드 (정지하면 함께 멈춘다)**

```text
argocd/argocd-application-controller-0
argocd/argocd-redis-6cc49454d6-gsqcp
argocd/argocd-repo-server-8577b6548c-vg2w6
argocd/argocd-server-85dd7675d4-dvpbd
k3slab-lab/echo-api-84648db9c8-4slm2
k3slab-lab/echo-api-84648db9c8-6dhhw
k3slab-lab/echo-api-84648db9c8-zwlrs
k3slab-system/gitea-77868c7dc-4t42s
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

- VM 정지 시각 T0 = 23:41:19

- 📏 VM 정지 → 노드 NotReady (t1): **53.2초**

- 📏 VM 정지 → fault-api 3개가 다른 노드에서 모두 Ready (t2): **354.8초 (NotReady 이후 301.6초)**

**재배치 뒤 파드**

```text
NAME                         READY   STATUS        RESTARTS   AGE     IP           NODE           NOMINATED NODE   READINESS GATES
fault-api-5c8875f6f7-8xsqr   1/1     Running       0          2s      10.42.0.10   k3s-server     <none>           <none>
fault-api-5c8875f6f7-b8gw7   1/1     Terminating   0          6m16s   10.42.1.20   worker-cpu-2   <none>           <none>
fault-api-5c8875f6f7-f9shx   1/1     Running       0          2s      10.42.3.11   worker-cpu-1   <none>           <none>
fault-api-5c8875f6f7-ggq7g   1/1     Terminating   0          6m16s   10.42.1.22   worker-cpu-2   <none>           <none>
fault-api-5c8875f6f7-p6qg4   1/1     Terminating   0          6m16s   10.42.1.21   worker-cpu-2   <none>           <none>
fault-api-5c8875f6f7-x27sc   1/1     Running       0          2s      10.42.0.11   k3s-server     <none>           <none>
```

## 3. 복구

- 📏 VM 기동 → 노드 Ready (t3): **16.9초**

**복구 뒤 파드 (원래 노드로 돌아오지 않는다: 자동 재균형 없음)**

```text
NAME                         READY   STATUS    RESTARTS   AGE   IP           NODE           NOMINATED NODE   READINESS GATES
fault-api-5c8875f6f7-8xsqr   1/1     Running   0          39s   10.42.0.10   k3s-server     <none>           <none>
fault-api-5c8875f6f7-f9shx   1/1     Running   0          39s   10.42.3.11   worker-cpu-1   <none>           <none>
fault-api-5c8875f6f7-x27sc   1/1     Running   0          39s   10.42.0.11   k3s-server     <none>           <none>
```

복구 뒤 배치: k3s-server 2개  worker-cpu-1 1개  

**프로버 요약 (초당 약 10회 요청, 실패 = HTTP 200이 아닌 응답 또는 시간 초과 000)**

```text
total=1041 failed=592 codes=000:592,200:449
first_fail_after_t0=1.3 last_fail_after_t0=355.7 fail_window=354.4
```

- 📏 실패한 요청 수: **592 / 1041 (코드별 000:592,200:449)**

- 📏 실패 구간 (첫 실패 ~ 마지막 실패): **354.4초 (T0+1.3s ~ T0+355.7s)**

**Prometheus: 노드 Ready 지표 (정지 동안 0)  (쿼리: min_over_time(kube_node_status_condition{node="worker-cpu-2",condition="Ready",status="true"}[474s]))**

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
