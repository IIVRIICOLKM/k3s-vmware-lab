# VMware 클러스터 구축과 복구

[준비 사항](../../README.md#요구-사항)을 확인하고 [환경 파일과 디렉터리](../../README.md#1-준비)를 준비합니다. 아래 명령은 저장소 루트에서 실행합니다.

```bash
scripts/verify/verify-project.sh
scripts/provision/entry.sh
```

첫 구축은 ISO 다운로드를 제외하고 약 16분, 변경 없는 재실행은 1분 59초가 걸렸습니다. 단계가 실패하면 `FAILED at step N/9`에 표시된 원인을 해결하고 같은 명령을 다시 실행합니다.

## 단계별 확인

| 단계 | 처리 | 확인할 점 |
|---|---|---|
| 1–3 | vmrest 시작, Rocky 9.8 ISO 검증, 사전 점검 | vmrest는 `127.0.0.1:8697`에서만 열고 `FAIL`을 모두 해결합니다. |
| 4 | Packer로 기준 이미지 생성 | 기존 버전은 건너뜁니다. VMX·VMDK 해시가 다르면 원인을 확인합니다. |
| 5–6 | Terraform 초기화, VM 생성·기동, UI 등록 | provider 2.0.1 제약으로 전원을 끈 채 복제한 뒤 별도로 켭니다. |
| 7–9 | vmrest에서 IP 조회, SSH 확인, Ansible 적용 | `infra/ansible/inventories/lab/.generated/terraform.yml`을 자동으로 갱신합니다. |

[단계별 흐름도](../assets/diagrams/script-flow-stages.svg) · [VMware 작업 순서](../assets/diagrams/vmware-workstation-iac-workflow.png) · [그림 원본](../assets/sources/vmware-workstation-iac-workflow.dot)

## 재기동 후 확인

```bash
export KUBECONFIG=~/.config/k3s-vmware-lab/secrets/kubeconfig
kubectl get nodes -o wide
kubectl get pods -A
```

| 증상 | 조치 |
|---|---|
| 커널 업데이트 후 VMware 기동 실패 | 현재 커널은 콘솔에서 `sudo vmware-modconfig --console --install-all`로 복구합니다. 새 커널은 재부팅 전에 `scripts/provision/vmware-modules.sh --install`로 준비합니다. |
| Workstation 목록에서만 VM 누락 | `scripts/provision/register-vms.sh`로 등록 상태를 확인하고 라이브러리를 다시 엽니다. |
| 서버 IP 변경 후 GPU 노드 미접속 | `entry.sh`로 VM 설정을 갱신하고 [GPU 합류](gpu-host.md)를 다시 실행합니다. |
| GPU 파드에서 DNS·MySQL 접속 실패 | vmnet8의 VXLAN 허용 규칙(UDP 8472)과 [CoreDNS 설정](../labs/platform/dns.md)을 확인합니다. |
| Jenkins가 초기화 중 멈춤 | `jenkins-0`의 init 로그에서 플러그인 복사 오류를 확인합니다. 기존 빌드와 PVC를 확인한 뒤 해당 파드를 다시 생성합니다. |

## VM 변경 전 주의사항

- provider는 설정 변경 중 전원을 강제로 끌 수 있습니다. 작업을 마치고 데이터를 백업한 뒤 대상 게스트를 정상 종료합니다.
- Terraform은 [`tf.sh`](../../scripts/provision/tf.sh)로 실행합니다. 변경을 직렬화하고 로컬 상태 파일의 백업을 최대 30개 보관합니다.
- 상태 파일 백업에는 VM 디스크와 [서비스 데이터](../operations/capacity.md)가 포함되지 않습니다. 상태 파일은 `~/.local/state/k3s-vmware-lab/terraform/`에, 자격증명은 `~/.config/k3s-vmware-lab/secrets/`에 둡니다.

[구축 당시 작업 기록과 호환성 검토](https://github.com/IIVRIICOLKM/k3s-vmware-lab/blob/ab97e0ba6b434bde4fc42bd09fab165a2c47ec60/docs/vmware-iac-handoff.md)
