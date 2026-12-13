# k3s-vmware-lab

데스크톱 한 대에서 VMware 가상머신 3대와 물리 GPU 호스트를 K3s 클러스터로 묶습니다. 학습이 중단되면 체크포인트에서 재개하고, 완성된 모델로 추론 서비스를 배포합니다.

> 2026학년도 2학기 개별연구 과제

![K3s](https://img.shields.io/badge/K3s-v1.36.4-FFC61C?style=flat-square&logo=k3s&logoColor=black)
![Terraform](https://img.shields.io/badge/Terraform-1.16.3-7B42BC?style=flat-square&logo=terraform&logoColor=white)
![Packer](https://img.shields.io/badge/Packer-1.16.0-02A8EF?style=flat-square&logo=packer&logoColor=white)
![Ansible](https://img.shields.io/badge/Ansible-2.21.4-EE0000?style=flat-square&logo=ansible&logoColor=white)
![Helm](https://img.shields.io/badge/Helm-4.3.1-0F1689?style=flat-square&logo=helm&logoColor=white)

[요구 사항](#요구-사항) · [시작하기](#시작하기) · [셸 스크립트](#셸-스크립트) · [문서 구조](#문서-구조) · [실험 결과](docs/labs/README.md) · [최종 보고서](docs/reports/final-report.md)

## 개요

![VMware 가상머신 3대와 GPU 호스트로 구성한 K3s 클러스터](docs/assets/diagrams/architecture.svg)

| 노드 | 역할 |
|---|---|
| `k3s-server` | 클러스터 상태 관리와 파드 스케줄링 |
| `worker-cpu-1` | 이미지 레지스트리, MySQL, Jenkins 컨트롤러, Prometheus, Grafana |
| `worker-cpu-2` | Gitea와 Argo CD |
| `gpu-host` | RTX 3090 학습·추론, CPU 기반 Jenkins 에이전트, GPU 지표 수집 |

[노드별 자원 예산](docs/operations/capacity.md) · [기술 스택](docs/assets/diagrams/tech-stack.svg)

## 워크플로우

Packer로 Rocky Linux 기준 이미지를 만들고, Terraform으로 VM을 복제한 뒤 Ansible로 K3s를 설치합니다. 물리 GPU 호스트는 콘솔에서 별도로 합류시킵니다.

<details>
<summary>인프라 구축 흐름도 보기</summary>

![Packer에서 Terraform과 Ansible까지의 구축 순서](docs/assets/diagrams/iac-workflow.svg)

</details>

[스크립트 실행 흐름](docs/README.md#스크립트-흐름) · [학습 중단과 재개](docs/labs/workload/job-db.md) · [추론 성능](docs/labs/workload/inference.md) · [자동 배포](docs/labs/cicd/end-to-end.md)

## 프로젝트 구조

[앱](apps/) · [Helm 차트](charts/k3slab-workload/) · [인프라](infra/) · [단위 시험](tests/) · [Jenkins 파이프라인](Jenkinsfile)

### 셸 스크립트

[전체 스크립트](scripts/) · [클러스터 구축](scripts/provision/entry.sh) · [작업 실행](scripts/workload/job.sh) · [저장소 점검](scripts/verify/verify-project.sh)

```text
scripts/
├── provision/   # VM 생성과 K3s 구축  ─ entry.sh, preflight.sh
├── platform/    # 공용 서비스 배포    ─ mysql-deploy.sh, argocd-deploy.sh 등
├── workload/    # 이미지 빌드와 작업  ─ image-build.sh, job.sh
├── cicd/        # CI와 GitOps 연동    ─ jenkins-run.sh, argocd-source.sh 등
├── verify/      # 점검과 실험         ─ verify-project.sh, fault-test.sh 등
└── lib/         # 공통 함수           ─ common.sh
```

### 문서 구조

[문서 홈](docs/README.md)에서 구축 절차와 흐름도를, [실험 목록](docs/labs/README.md)에서 분야별 결과를 볼 수 있습니다.

```text
docs/
├── README.md
├── setup/             # VMware 구축과 GPU 합류
├── operations/        # 메모리 예산과 이미지 빌드 기록
├── labs/
│   ├── README.md      # 실험 결과와 재현성 검증
│   ├── platform/      # K3s, DNS, 모니터링
│   ├── workload/      # 작업 DB, 학습 재개, 추론 성능
│   ├── cicd/          # Jenkins, Argo CD, 배포 시간
│   └── faults/        # 장애 실험 절차와 복구 결과
├── reports/           # 최종 보고서
└── assets/
    ├── diagrams/      # 구성도와 흐름도
    ├── dashboards/    # Grafana 캡처
    └── sources/       # 도식 원본
```

실험을 다시 실행하면 `docs/labs/<분야>/runs/`에 시각별 보고서가 생성됩니다.

## 요구 사항

| 항목 | 검증 환경 및 준비 기준 |
|---|---|
| 호스트 | Linux x86_64, Ubuntu 26.04 LTS, Ryzen 7 5700X, RAM 32 GB |
| 여유 공간 | 가용 메모리 14 GB 이상, 데이터 경로 디스크 40 GB 이상 |
| GPU | RTX 3090 24 GB, NVIDIA 드라이버 580 계열, CUDA 13.0 |
| 가상화 | VMware Workstation Pro 26.0.0, vmrest 1.3.1, NAT `vmnet8` (`172.16.133.0/24`) |
| 도구 | Packer 1.16.0, Terraform 1.16.3, Helm 4.3.1, Python 3.12 이상, ansible-core 2.21.4 |
| 기타 CLI | `jq`, `curl`, `gpg`, `gpgv`, `openssl`, `xorriso`, `ip`, `ss`, `ssh-keygen` |

### 환경 파일

`scripts/lib/pinned-versions.env`와 인증서·키·접속 정보는 Git에서 제외합니다. 파일 준비 방법은 [저장소 담당자](mailto:djrlee1@naver.com)에게 문의하세요.

## 시작하기

아래 명령은 저장소 루트에서 실행합니다. 이미 구축한 클러스터는 [재기동 점검](docs/setup/vmware.md#재기동-후-확인)부터 확인하세요.

### 1. 준비

```bash
lab="$HOME/.local/share/k3s-vmware-lab"
python3 -m venv --without-pip "$lab/ansible-venv"
python3 -m pip --python "$lab/ansible-venv/bin/python" install -r infra/ansible/requirements.txt
mkdir -p "$lab"/{images,vms,iso-cache}
install -d -m 0700 ~/.local/state/k3s-vmware-lab/terraform ~/.config/k3s-vmware-lab/secrets
```

- `~/.vmware/preferences`의 `prefvmx.defaultVMPath`에 `$lab/vms`의 **절대 경로**를 지정합니다.
- `~/.config/k3s-vmware-lab/secrets/`에 `vmrest.env`, `vmrest.crt`, `vmrest.key`, `ansible_ed25519`, `ansible_ed25519.pub`, `golden-console.env`를 두고 각 파일 권한을 `0600`으로 설정합니다.

### 2. 클러스터 구성

```bash
scripts/verify/verify-project.sh
scripts/provision/entry.sh
```

도중에 멈추면 [VMware 복구 절차](docs/setup/vmware.md)에 따라 원인을 해결한 뒤 `entry.sh`를 다시 실행합니다.

### 3. GPU 노드 합류

호스트 네트워크와 방화벽 설정이 바뀌므로 **호스트 콘솔에서** 실행합니다. [합류와 해제 절차](docs/setup/gpu-host.md)

```bash
source ~/.local/share/k3s-vmware-lab/ansible-venv/bin/activate
(cd infra/ansible && ansible-playbook playbooks/gpu-host.yml -e host_changes_allowed=true -K)
export KUBECONFIG=~/.config/k3s-vmware-lab/secrets/kubeconfig
kubectl get nodes -o wide
```

### 4. 작업 실행

노드 4대가 모두 `Ready` 상태가 되면 내부 레지스트리와 MySQL을 준비합니다. [학습](charts/k3slab-workload/values-train.yaml)·[추론](charts/k3slab-workload/values-infer.yaml) 이미지 중 **레지스트리에 없는 태그만** 빌드합니다.

```bash
kubectl apply -f infra/k8s/registry.yaml
kubectl -n k3slab-system rollout status deployment/registry
scripts/platform/mysql-deploy.sh
scripts/workload/image-build.sh apps/train train-worker v0.4
scripts/workload/image-build.sh apps/infer infer-worker v0.2
```

새 작업 번호로 학습을 시작합니다. 같은 번호를 다시 제출하면 기존 상태를 반환합니다.

```bash
scripts/workload/job.sh submit train exp-001 --epochs 10
scripts/workload/job.sh status exp-001
```

학습 상태가 **`DONE`**이면 결과를 확인하고 추론 서비스를 시작합니다.

```bash
scripts/workload/job.sh result exp-001
scripts/workload/job.sh submit infer exp-001-svc --model-job exp-001
```

- GPU가 사용 중이면 추론 명령에 `--device cpu`를 추가합니다. GPU 작업의 최소 가용 VRAM은 `K3SLAB_GPU_MIN_FREE_MIB`로 지정합니다. 기본값은 4096 MiB입니다.
- 추론을 마치면 `scripts/workload/job.sh stop exp-001-svc`로 서비스를 종료합니다.
- 자체 데이터는 `scripts/workload/job.sh upload sample.npz`로 등록하고 학습 명령에 `--dataset npz:/data/sample.npz`를 추가합니다.

### 5. CI/CD와 모니터링

```bash
scripts/platform/monitoring-deploy.sh
scripts/platform/argocd-deploy.sh up
scripts/cicd/argocd-source.sh ci-init
scripts/platform/jenkins-deploy.sh
```

Jenkins는 클러스터 내부 Gitea의 `main`을 1분마다 확인하고 검사와 빌드에 성공하면 새 이미지 태그를 커밋합니다. Argo CD가 이 태그를 반영하려면 추론 Application을 별도로 등록해야 합니다. 이때 GPU 한 장이 필요합니다.

[코드 등록과 Jenkins 설정](infra/k8s/jenkins/README.md) · [Argo CD 배포](infra/k8s/argocd/README.md) · [Grafana 접속](infra/k8s/monitoring/README.md) · [장애 실험 절차](docs/labs/faults/procedure.md)
