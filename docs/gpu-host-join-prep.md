# 물리 GPU 호스트 합류와 해제

[VM 3대 구축](vmware-iac-handoff.md)을 마친 뒤 **호스트 콘솔**에서 실행합니다. 플레이북이 관리자 권한으로 NVIDIA Container Toolkit과 K3s 에이전트를 설치하고 NetworkManager·방화벽 설정을 변경합니다.

## 합류

저장소 루트에서 시작합니다. NVIDIA 드라이버와 VMware NAT 어댑터 `vmnet8`이 먼저 동작해야 합니다.

```bash
source ~/.local/share/k3s-vmware-lab/ansible-venv/bin/activate
cd infra/ansible
ansible-playbook playbooks/gpu-host.yml -e host_changes_allowed=true -K
```

## 확인

```bash
export KUBECONFIG=~/.config/k3s-vmware-lab/secrets/kubeconfig
kubectl get nodes -o wide
kubectl describe node gpu-host | grep -A1 'nvidia.com/gpu'
kubectl -n kube-system get pods -l name=nvidia-device-plugin-ds -o wide
```

- 노드 4대가 `Ready`이고 `gpu-host`의 내부 IP가 `172.16.133.1`인지 확인합니다. GPU 할당 가능 수는 1이며 스모크 테스트에서 `nvidia-smi`와 클러스터 DNS 조회가 성공해야 합니다.
- [노드 설정](../infra/ansible/inventories/lab/group_vars/gpu_nodes.yml)은 일반 파드 배치를 제한합니다. 서버 IP가 바뀌면 VM 구성을 갱신한 뒤 합류 절차를 반복합니다.
- 통신에 문제가 있으면 vmnet8의 TCP 10250, UDP 8472와 파드·서비스 대역에 대한 [방화벽 규칙](../infra/ansible/roles/gpu_host_prep/tasks/main.yml)을 확인합니다.
- 데스크톱과 VRAM을 공유합니다. GPU 작업 시작 전 가용량 기준은 `K3SLAB_GPU_MIN_FREE_MIB`로 조정합니다. 기본값은 4096 MiB입니다.

## 합류 해제

GPU 노드에서 실행 중인 학습·추론과 CI 빌드를 먼저 종료합니다. 위 환경변수를 유지하고 `infra/ansible`에서 실행합니다.

```bash
sudo systemctl disable --now k3s-agent
kubectl delete node gpu-host
ansible k3s_server -b -m ansible.builtin.file -a 'path=/var/lib/rancher/k3s/server/manifests/k3slab-nvidia-device-plugin.yaml state=absent'
ansible k3s_server -b -m ansible.builtin.command -a '/usr/local/bin/k3s kubectl -n kube-system delete ds nvidia-device-plugin-daemonset --ignore-not-found'
```

에이전트 파일, 방화벽 규칙, NetworkManager 설정과 Toolkit 패키지는 남습니다. [최초 설치 기록과 추가 제거 절차](https://github.com/IIVRIICOLKM/k3s-vmware-lab/blob/ab97e0ba6b434bde4fc42bd09fab165a2c47ec60/docs/gpu-host-join-prep.md)를 참고하세요.
