# Jenkins 이미지 빌드와 실패 차단

2026-11-22 · 42개 항목 통과 · [운영 방법](../../../infra/k8s/jenkins/README.md) · [전체 로그와 재시도 내역](https://github.com/IIVRIICOLKM/k3s-vmware-lab/blob/ab97e0ba6b434bde4fc42bd09fab165a2c47ec60/docs/labs/jenkins-ci-20261122-1658.md)

| 빌드 | 조건 | 결과 |
|---|---|---|
| #5 | 정상 소스 | C++·Python·셸·Helm 검사 통과 후 학습·추론 이미지 생성 |
| #6 | 같은 소스 | `src-6c928df39c1a` 태그 재사용, 두 이미지의 digest 유지 |
| #7 | Python 문법 오류 | Python 단계에서 실패, 두 이미지 모두 생성되지 않음 |
| #8 | 단위 시험 실패 | 이후 검사와 이미지 빌드 건너뜀 |

## 운영 중 확인할 점

- 초기 시험에서 플러그인 의존성 문제로 단계 실행 없이 SUCCESS가 표시됐습니다. 플러그인 버전을 고정하고 각 단계의 실행 여부를 검사했습니다.
- `gpu-host`의 기본 AppArmor 설정에서 신호 전달 문제가 발생해 `gcc` 컨테이너에만 `Unconfined`를 적용했습니다.
- `worker-cpu-1` 메모리는 시험 시작 시 2,103 MiB, 종료 직후 2,150 MiB였습니다.

[배포까지 연결한 시험](end-to-end.md)
