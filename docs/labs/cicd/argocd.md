# Argo CD 동기화와 롤백

2026-11-22 · 23개 항목 통과 · [운영 방법](../../../infra/k8s/argocd/README.md) · [전체 로그](https://github.com/IIVRIICOLKM/k3s-vmware-lab/blob/ab97e0ba6b434bde4fc42bd09fab165a2c47ec60/docs/labs/argocd-20261122-1612.md)

| 동작 | 소요 시간 |
|---|---:|
| Application 생성 → Synced + Healthy | 21초 |
| 수동으로 바꾼 복제본 수 복원 | 2초 |
| 삭제한 Service 재생성 | 1초 |
| 배포 설정 커밋 → 새 파드 Ready | 55초 |
| 롤백 → 이전 설정의 파드 Ready | 22초 |

롤백 직후 Git과 실행 상태가 달라 `OutOfSync`가 표시됐습니다. Git 변경을 되돌리고 자동 동기화를 다시 켜자 기존 파드를 유지하면서 `Synced`로 돌아왔습니다.

측정 시 Argo CD 파드 4개는 226 MiB, Gitea는 109 MiB를 사용했습니다. 시험 후 Application 삭제와 GPU 반납을 확인했습니다.

[DNS 수정 후 재측정](end-to-end.md)
