# 실험 결과

[최종 보고서](../final-report.md) · [장애 8종 비교](faults.md) · [전체 실행 로그](https://github.com/IIVRIICOLKM/k3s-vmware-lab/tree/ab97e0ba6b434bde4fc42bd09fab165a2c47ec60/docs/labs)

## 정상 실행과 재현성

2026-12-12에 [시나리오 시험](../../scripts/verify/scenario-test.sh) 15개 항목을 모두 통과했습니다. [실행 명령과 원본 출력](https://github.com/IIVRIICOLKM/k3s-vmware-lab/blob/ab97e0ba6b434bde4fc42bd09fab165a2c47ec60/docs/labs/scenario-20261212-2316.md)

| 시험 | 결과 |
|---|---|
| 전체 흐름 | `job.sh` 명령 6개로 학습 등록부터 결과 확인, 추론 응답, 종료까지 19.1초. 학습은 9.3초 |
| 요청 분배 | `whoami` 파드 3개에 총 300건을 동시 10건씩 전송. 112·99·89건으로 나뉘고 실패 0건 |
| 재현성 | 작업 번호만 바꿔 3에폭씩 2회 실행. 번호를 제외한 Job 설정, 이미지 digest, 파일 7개 구조와 DB 기록 항목 일치. 두 번 모두 최종 loss 0.0009 |

## 주제별 기록

| 주제 | 확인한 내용 |
|---|---|
| [K3s 기본 동작](k3s-lab-20261030-1646.md) | 노드 합류, GPU 배치, 복제본, 재시작, 노드 정지 |
| [작업 DB](job-db-20261107-1258.md) | 중복 방지, 중단 후 재개, DB 복구, 입력 검증 |
| [추론 성능](infer-bench-20261107-1257.md) | 배치 크기, 큐 포화, CPU·GPU 비교 |
| [DNS 지연](dns-localdomain-20261122-1625.md) | VM 파드의 서비스 이름 조회 시간 개선 |
| [Jenkins](jenkins-ci-20261122-1658.md) · [Argo CD](argocd-20261122-1612.md) | 이미지 빌드, 실패 차단, 동기화, 롤백 |
| [자동 배포](cicd-e2e-20261122-2141.md) | 11월과 12월 커밋부터 배포까지의 시간 비교 |
| [모니터링](monitoring-20261122-1654.md) | 수집 대상, 부하 중 지표, 대시보드 화면 |
| [장애와 복구](faults.md) | 파드·노드·DB·GPU·레지스트리 장애, 과부하, 잘못된 배포 |

[검증 스크립트](../../scripts/verify/)를 다시 실행하면 이 폴더에 시각별 보고서가 생성됩니다. 기존 시험의 명령과 전체 출력은 각 문서의 원본 링크에서 확인할 수 있습니다.
