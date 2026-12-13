#!/usr/bin/env bash
# Final verification of the proposal's normal-run scenarios (slide 14 ①) and reproducibility (slide 15) on the live
# cluster: the whole user flow through scripts/workload/job.sh, 300 requests spread over three API pods, and the same template
# and tag run twice. Batch 1 vs 8 is measured by scripts/verify/infer-bench.sh. Report: docs/labs/workload/runs/scenario-<date>.md
# Usage: scripts/verify/scenario-test.sh [id-prefix]   (default: sc-<MMDDHHMM>; needs mysql, registry and the images)
#
# [한국어 설명] 제안서 14번 "정상 실행 시나리오"와 15번 "재현성"을 최종 검증하고 보고서로 남긴다.
#   ① 전체 흐름   : 템플릿 선택(submit train) → 진행 확인(status) → 결과 확인(result) → 추론 서빙(submit infer)
#                   → 요청 → 종료(stop). 사용자는 scripts/workload/job.sh 명령만 치고 kubectl·helm은 쓰지 않는다.
#   ② 다중 파드 분배 : API 대역(whoami) 3개에 요청 300건을 보내 세 파드가 모두 받고 실패가 0인지
#   ③ 재현성      : 같은 템플릿·이미지·인자로 두 작업 번호를 실행해 실행 환경(렌더링된 Job, 이미지 digest)과
#                   결과 구조(파일 목록, 기록 항목)가 같은지. 시드가 같으므로 최종 loss도 비교한다.
#   - 배치 1 vs 8(제안서 14번 ① 배치 처리)은 scripts/verify/infer-bench.sh가 따로 재고 그 보고서를 링크한다.
#   [인자] 작업 번호 앞부분(소문자·숫자·'-')
#
# 엄격 모드: -e 명령이 실패하면 즉시 종료 · -u 정의 안 된 변수를 쓰면 에러 · -o pipefail 파이프 중간 실패도 실패
set -euo pipefail
source "$(dirname "$0")/../lib/common.sh"

if [[ "${1:-}" == -h || "${1:-}" == --help ]]; then
  sed -n '2,5s/^# \{0,1\}//p' "$0"
  exit 0
fi
P=${1:-sc-$(date +%m%d%H%M)}
[[ "$P" =~ ^[a-z0-9-]{1,20}$ ]] || die "id prefix must be lowercase letters, digits or '-' (at most 20)"
FLOW="$P-flow"
SVC="$P-svc"
REP_A="$P-rep-a"
REP_B="$P-rep-b"
NS=k3slab-scenario
JOBSH="$REPO_ROOT/scripts/workload/job.sh"
KUBECONFIG_FILE="$LAB_SECRETS_DIR/kubeconfig"
REPORT="$REPO_ROOT/docs/labs/workload/runs/scenario-$(date +%Y%m%d-%H%M).md"
CKPT_ROOT=/var/lib/k3slab/checkpoints
TRAIN_ARGS=(--epochs 3 --epoch-sleep 1)
PASS=0
FAIL=0
mkdir -p "$(dirname "$REPORT")"

k() { K3S_CONFIG_FILE=/dev/null KUBECONFIG="$KUBECONFIG_FILE" kubectl "$@"; }
h() { K3S_CONFIG_FILE=/dev/null KUBECONFIG="$KUBECONFIG_FILE" helm "$@"; }
md() { printf '%s\n' "$@" >>"$REPORT"; }
block() { md "" "**$1**" "" '```text' "$2" '```'; }
check() {
  local desc=$1
  shift
  if "$@" >/dev/null 2>&1; then
    PASS=$((PASS + 1)); md "" "- ✅ **PASS** — $desc"; log "PASS $desc"
  else
    FAIL=$((FAIL + 1)); md "" "- ❌ **FAIL** — $desc"; log "FAIL $desc"
  fi
}
metric() { md "" "- 📏 $1: **$2**"; }
same() { [[ "$1" == "$2" ]]; }
wait_for() {
  local limit=$1 start=$SECONDS
  shift
  while ((SECONDS - start < limit)); do
    "$@" >/dev/null 2>&1 && return 0
    sleep 2
  done
  return 1
}
now() { date +%s.%N; }
elapsed() { awk -v a="$1" -v b="$2" 'BEGIN { printf "%.1f", b - a }'; }
# db SQL : 작업 상태 DB 조회 (MySQL 파드 안의 클라이언트, 비밀번호는 파드 환경변수에서만 쓴다)
db() { k -n k3slab-system exec -i deploy/mysql -- sh -c 'MYSQL_PWD="$MYSQL_PASSWORD" exec mysql -uk3slab -N -B -r k3slab' <<<"$1"; }
field() { db "SELECT $2 FROM jobs WHERE job_id = '$1'"; }
is() { [[ "$(field "$1" status)" == "$2" ]]; }
# job_done 작업번호 : DB 상태가 DONE 또는 FAILED면 성공
job_done() { local s; s=$(field "$1" status); [[ "$s" == DONE || "$s" == FAILED ]]; }
# rendered 작업번호 : Helm이 만든 매니페스트에서 작업 번호를 X로 바꾼 것 (두 실행의 환경 비교용)
rendered() { h get manifest "train-$1" -n default | sed "s/$1/X/g"; }
# image_ids 작업번호 : 그 Job 파드들의 컨테이너 이미지 digest
image_ids() { k get pods -l job-name="train-$1" -o jsonpath='{range .items[*]}{range .status.containerStatuses[*]}{.imageID}{"\n"}{end}{end}' | sort -u; }
# ckpt_tree 작업번호 : gpu-host 체크포인트 폴더의 파일 목록(이름만, 정렬)
ckpt_tree() { (cd "$CKPT_ROOT/$1" && find . -type f | sort); }
# detail_keys 작업번호 : DB detail JSON의 키 목록 (결과 기록의 구조)
detail_keys() { field "$1" "JSON_KEYS(detail)"; }
# loss_of 작업번호 : 마지막 에폭의 loss (DONE 행이 아니라 그 직전 RUNNING 이력에 있다, job.sh result와 같은 방법)
loss_of() { db "SELECT JSON_EXTRACT(detail, '\$.loss') FROM job_events WHERE job_id = '$1' AND JSON_EXTRACT(detail, '\$.loss') IS NOT NULL ORDER BY id DESC LIMIT 1"; }
all_ok() { [[ "$1" == "$2" ]]; }

cleanup() {
  k delete namespace "$NS" --ignore-not-found --wait=false >/dev/null 2>&1 || true
  "$JOBSH" stop "$SVC" >/dev/null 2>&1 || true
}
trap cleanup EXIT

{
  printf '# 정상 실행 시나리오·재현성 최종 검증 (%s)\n\n' "$(date '+%Y-%m-%d %H:%M')"
  printf -- '- 생성: `scripts/verify/scenario-test.sh %s`\n' "$P"
  printf -- '- 근거: 연구제안서 14번 ① 정상 실행 시나리오, 15번 평가 기준(재현성)\n'
  printf -- '- 이미지: 차트 기본값(`charts/k3slab-workload/values-train.yaml`, `values-infer.yaml`), 학습 인자 `%s`\n' "${TRAIN_ARGS[*]}"
} >"$REPORT"

# --- 0) 시작 전 점검 ---
md "" "## 0. 시작 전 점검"
block "노드" "$(k get nodes 2>&1)"
check "노드 4개 모두 Ready" test "$(k get nodes --no-headers | awk '$2 == "Ready"' | wc -l)" -eq 4
check "MySQL·레지스트리 1/1" test "$(k -n k3slab-system get deploy mysql registry -o jsonpath='{range .items[*]}{.status.readyReplicas}{end}')" == 11

# --- 1) ① 전체 흐름 ---
md "" "## 1. 전체 흐름 (템플릿 선택 → 실행 → 상태 → 결과 → 추론 서빙)" ""
md "사용자가 치는 명령은 아래 6개뿐이고 모두 \`scripts/workload/job.sh\`다. kubectl·helm·DB 접속은 사용자가 하지 않는다."
t0=$(now)
out=$("$JOBSH" submit train "$FLOW" "${TRAIN_ARGS[@]}" 2>&1)
block "① scripts/workload/job.sh submit train $FLOW ${TRAIN_ARGS[*]}" "$out"
wait_for 900 job_done "$FLOW" || die "$FLOW did not finish in 15 minutes"
t1=$(now)
metric "등록 → DONE" "$(elapsed "$t0" "$t1")초"
block "② scripts/workload/job.sh status $FLOW" "$("$JOBSH" status "$FLOW" 2>&1)"
res=$("$JOBSH" result "$FLOW" 2>&1)
block "③ scripts/workload/job.sh result $FLOW" "$res"
check "학습이 사람 개입 없이 DONE" is "$FLOW" DONE
check "결과 확인에 모델 파일 경로가 나온다" grep -q 'model' <<<"$res"
check "같은 작업 번호를 다시 submit하면 새로 실행하지 않는다" grep -qi 'already' <<<"$("$JOBSH" submit train "$FLOW" "${TRAIN_ARGS[@]}" 2>&1)"
out=$("$JOBSH" submit infer "$SVC" --model-job "$FLOW" 2>&1)
block "④ scripts/workload/job.sh submit infer $SVC --model-job $FLOW" "$out"
check "추론 작업 RUNNING" is "$SVC" RUNNING
answer=$(k run "curl-$SVC" --rm -i --restart=Never --quiet --image=docker.io/curlimages/curl:8.23.0 -- \
  sh -c "awk 'BEGIN { srand(1); printf \"{\\\"x\\\":[\"; for (i = 0; i < 64; i++) printf \"%s%.4f\", (i ? \",\" : \"\"), rand() * 2 - 1; print \"]}\" }' > /tmp/b.json && curl -s --max-time 10 -X POST --data @/tmp/b.json http://infer-$SVC:8080/infer" 2>/dev/null || true)
block "⑤ POST /infer 응답 (사용자 요청)" "$answer"
check "추론 응답에 클래스가 있다" grep -q '"class"' <<<"$answer"
out=$("$JOBSH" stop "$SVC" 2>&1)
block "⑥ scripts/workload/job.sh stop $SVC" "$out"
check "stop 후 추론 작업 DONE" is "$SVC" DONE
t2=$(now)
metric "전체 흐름 합계 (등록 → 추론 응답 → 종료)" "$(elapsed "$t0" "$t2")초"
block "상태 변화 이력 ($FLOW, $SVC)" "$(db "SELECT at, job_id, status FROM job_events WHERE job_id IN ('$FLOW','$SVC') ORDER BY id")"

# --- 2) ② 다중 파드 분배 ---
md "" "## 2. 다중 파드 분배 (API 대역 3개, 요청 300건)" ""
md "API·전처리 파드는 구현하지 않았고 \`traefik/whoami\`(응답에 파드 이름을 돌려줌)를 대역으로 쓴다(\`infra/k8s/labs/20-echo-api.yaml\`과 같은 이미지). 요청마다 새 연결이라 kube-proxy가 요청마다 파드를 고른다."
k create namespace "$NS" --dry-run=client -o yaml | k apply -f - >/dev/null
sed "s/namespace: k3slab-lab/namespace: $NS/; s/replicas: 1/replicas: 3/" "$REPO_ROOT/infra/k8s/labs/20-echo-api.yaml" | k apply -f - >/dev/null
k -n "$NS" rollout status deploy/echo-api --timeout=180s >/dev/null
block "API 대역 배치" "$(k -n "$NS" get pods -l app=echo-api -o wide)"
k -n "$NS" apply -f - >/dev/null <<EOF
apiVersion: batch/v1
kind: Job
metadata:
  name: load-300
spec:
  backoffLimit: 0
  template:
    spec:
      restartPolicy: Never
      containers:
        - name: curl
          image: docker.io/curlimages/curl:8.23.0
          command: [sh, -c]
          args:
            - >-
              seq 1 300 | xargs -P 10 -I{} sh -c 'h=\$(curl -s --max-time 3 http://echo-api/ | sed -n "s/^Hostname: //p");
              echo "\${h:-FAILED}"' | sort | uniq -c
EOF
k -n "$NS" wait --for=condition=complete job/load-300 --timeout=300s >/dev/null || true
counts=$(k -n "$NS" logs job/load-300 2>&1)
block "파드별 응답 수 (요청 300건, 동시 10)" "$counts"
served=$(awk '$2 != "FAILED" { s += $1 } END { print s + 0 }' <<<"$counts")
pods=$(awk '$2 != "FAILED" && $1 > 0' <<<"$counts" | wc -l)
failed=$(awk '$2 == "FAILED" { s += $1 } END { print s + 0 }' <<<"$counts")
metric "응답한 요청 / 실패" "$served / $failed"
check "세 파드가 모두 요청을 받음" test "$pods" -eq 3
check "요청 300건이 모두 응답됨 (실패 0)" test "$served" -eq 300 -a "$failed" -eq 0
k delete namespace "$NS" --wait=true >/dev/null

# --- 3) ③ 재현성 ---
md "" "## 3. 재현성 (같은 템플릿·이미지·인자로 2회)" ""
md "작업 번호만 다르게 \`scripts/workload/job.sh submit train <번호> ${TRAIN_ARGS[*]}\`를 두 번 실행한다(GPU가 1장이라 차례로). 학습 시드는 기본 0으로 같다."
for id in "$REP_A" "$REP_B"; do
  "$JOBSH" submit train "$id" "${TRAIN_ARGS[@]}" >/dev/null
  wait_for 900 job_done "$id" || die "$id did not finish in 15 minutes"
done
check "두 실행 모두 DONE" same "$(field "$REP_A" status)|$(field "$REP_B" status)" "DONE|DONE"
diff_m=$(diff <(rendered "$REP_A") <(rendered "$REP_B") || true)
block "렌더링된 Job 매니페스트 차이 (작업 번호를 X로 바꾼 뒤)" "${diff_m:-(차이 없음)}"
check "실행 환경(렌더링된 Job: 이미지·인자·자원·마운트)이 같다" test -z "$diff_m"
ia=$(image_ids "$REP_A"); ib=$(image_ids "$REP_B")
block "이미지 digest" "$REP_A: $ia"$'\n'"$REP_B: $ib"
check "두 실행의 이미지 digest가 같다" all_ok "$ia" "$ib"
ta=$(ckpt_tree "$REP_A" 2>&1 || true); tb=$(ckpt_tree "$REP_B" 2>&1 || true)
block "결과 파일 목록 ($CKPT_ROOT/<번호>)" "$REP_A:"$'\n'"$ta"$'\n\n'"$REP_B:"$'\n'"$tb"
check "결과 파일 구조가 같다" all_ok "$ta" "$tb"
check "결과 기록(DB detail)의 항목이 같다" all_ok "$(detail_keys "$REP_A")" "$(detail_keys "$REP_B")"
la=$(loss_of "$REP_A"); lb=$(loss_of "$REP_B")
metric "최종 loss (A / B)" "$la / $lb"
if [[ "$la" == "$lb" ]]; then
  md "" "- 최종 loss가 같다(시드 고정). 같은 입력이면 같은 결과가 나온다는 보조 근거다."
else
  md "" "- 최종 loss가 다르다. GPU 연산 순서의 비결정성일 수 있다. 판정은 환경과 결과 구조로 한다(제안서 15번 기준)."
fi
block "scripts/workload/job.sh list 6" "$("$JOBSH" list 6 2>&1)"

md "" "## 결과 요약" "" "PASS $PASS, FAIL $FAIL" ""
md "- 배치 1 vs 8은 같은 날 \`scripts/verify/infer-bench.sh\` 보고서(\`docs/labs/workload/runs/infer-bench-*.md\`)를 본다."
md "- DB 행과 체크포인트 폴더(\`$FLOW\`, \`$REP_A\`, \`$REP_B\`)는 증거로 남긴다. Helm 학습 릴리스는 남아 있다(다른 학습 작업과 같다)."
log "scenario test: PASS $PASS, FAIL $FAIL (prefix $P, report: $REPORT)"
((FAIL == 0))
