# Prometheus와 Grafana 검증

2026-11-22 · 70개 항목 통과 · [운영 방법](../../../infra/k8s/monitoring/README.md) · [측정 로그와 시행착오](https://github.com/IIVRIICOLKM/k3s-vmware-lab/blob/ab97e0ba6b434bde4fc42bd09fab165a2c47ec60/docs/labs/monitoring-20261122-1654.md)

| 화면 | 확인한 내용 |
|---|---|
| [노드](../../assets/dashboards/monitoring-20261122-dashboard-nodes.png) | 4개 노드 모두 node-exporter와 cAdvisor 수집 성공. 모니터링 파드 8개 정상 |
| [학습](../../assets/dashboards/monitoring-20261122-dashboard-training.png) | MySQL 읽기 전용 계정으로 조회 성공, 쓰기와 권한 테이블 접근 차단 |
| [추론](../../assets/dashboards/monitoring-20261122-dashboard-infer.png) | GPU 부하에서 성공 346,000건, CPU 과부하에서 429 응답 29,562건. 클라이언트 집계와 일치 |

대시보드 3개의 쿼리 61개 모두 오류 없이 실행됐습니다. GPU 부하 중 사용률은 평균 46.93%, 전력은 평균 252.52 W였습니다.

## 발견 사항 (원문 9.3절)

- VM 파드의 [DNS 지연](dns.md)을 해소했습니다. 디스크 지표 누락은 node-exporter의 SELinux 설정을 조정해 해결했습니다.
- Grafana와 dcgm-exporter 메모리 한도를 각각 512 MiB와 768 MiB로 늘렸습니다.
- 큐 길이는 5초마다 수집해 짧은 포화를 놓칠 수 있습니다. HTTP 429 건수와 함께 확인합니다. 지연 백분위는 [히스토그램 배포](../cicd/end-to-end.md) 후 확인했습니다.

## 관측 한계 (원문 9.4절)

학습 중 패널과 GPU 지표는 [후속 학습 시험](../../assets/dashboards/fault-train-kill-20261123-0413-dashboard.png)에서 확인했습니다. 15초 미만으로 실행된 파드의 CPU 사용량은 누락될 수 있습니다. 7일 보존 기간이 지난 뒤의 데이터 삭제는 검증하지 않았습니다.
