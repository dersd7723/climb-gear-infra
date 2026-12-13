# AI 활용 로그 (`ai-log.md`)

본 문서는 **산악부 동아리 클라이밍화 대여 관리 3-Tier 클라우드 인프라**의 아키텍처 설계, Terraform 코드 구현, DevSecOps 보안 점검, 정량 부하 측정 및 시나리오 대응 과정에서 생성형 AI를 활용한 내역과 **AI 제안을 그대로 수용하지 않고 직접 검증·수정한 사례**를 기록한다.

---

## 1. 단계별 AI 활용 프롬프트 및 산출물 검증 요약

| 단계 | 활용 목적 | 핵심 프롬프트 요지 | 산출물 및 직접 검증 결과 |
| :--- | :--- | :--- | :--- |
| **1단계 (기획·설계)** | 서비스 워크로드 산정 및 3-Tier 아키텍처 설계 | 단국대 산악부(활동 부원 약 200명, 회당 20~30명 참석) 규모와 동아리 예산을 반영한 3-Tier 구조 및 품질 속성 우선순위(가용성 1순위, 성능·확장 2순위) 도출 | Proxy-App-Data 3계층 구조, Back-of-the-Envelope 피크 부하(`0.15~2.0 RPS`) 산정 및 계층별 SPOF 완화 전략 수립 |
| **2단계 (IaC·DevSecOps)** | Terraform 선언적 코드 작성 및 정적 보안 검증 | Solid Cloud 호환 `main.tf`·`cloud-init` 구성, 민감정보 변수 분리(`terraform.tfvars.example`) 및 `fmt`·`validate`·`Trivy` 정적 분석 실행 | `terraform validate` 통과(`Success!`) 및 `Trivy v0.77.0` 설정 스캔 `Misconfigurations: 0` 확인 |
| **3단계 (성능·복구 실측)** | 비동기 부하 테스트 및 RPO/RTO 백업·복구 검증 | Proxy 경유 동시성 20(총 300건) 부하 생성 스크립트와 Redis RDB 스냅샷 백업(`SAVE`)·유실(`FLUSHALL`)·복구 시간 측정 코드 작성 | 캐시 전후 `p95` 지연 `76.4%` 단축(`691.59ms → 163.23ms`), `162.81 RPS`, `RTO 0.143초`, `RPO 0건` 실측 |
| **4단계 (시나리오 대응)** | S1 장애 페일오버 및 S6 비용 절감 적정 사이징 | `app-1` 프로세스 중단 시 무중단 전환 측정 절차 및 비피크 기간 예산 축소를 위한 `app_count` 탄력 조정 시나리오 설계 | `S1` 성공률 `100%`(에러 `0건`) 무중단 우회 및 `S6`(`app_count=2 → 1`) 월 운영비 `25.0%`(`32,400원`) 절감 검증 |

---

## 2. 대표 프롬프트 설계 및 검증 예시

* **프롬프트 예시 1 (인프라 코드 및 시크릿 분리)**:
  > *"Solid Cloud 환경에서 Nginx Proxy 1대, Flask App 2대(`app_count` 변수화), Redis Data 1대로 구성된 3-Tier 인프라를 Terraform으로 작성해 줘. API 키와 Redis 비밀번호는 코드에 하드코딩하지 않고 `variables.tf`의 `sensitive = true` 변수와 `terraform.tfvars.example`로 분리해야 해."*
  * **검증 결과**: 생성된 코드에 `terraform fmt -check -recursive` 및 `terraform validate`를 실행해 문법 무결성을 확인하고, `.gitignore`에 `terraform.tfvars`와 `*.tfstate`를 등록해 Git 추적 배제를 검증함.

* **프롬프트 예시 2 (정량 부하 및 분산 비율 검증기)**:
  > *"Python `ThreadPoolExecutor`를 사용해 Proxy IP로 총 300건, 동시성 20 부하를 보내고 `RPS`, `p50/p95/p99` 지연 시간과 응답 헤더의 `X-App-Node`, `X-Cache` 분포를 집계하는 스크립트를 작성해 줘."*
  * **검증 결과**: 스크립트 실행 후 HTTP 응답 헤더를 직접 대조해 초기 Nginx 캐시 간섭 문제를 발견하고, 수정 후 `app-1:app-2 = 150:150` 및 `REDIS_HIT: 300`을 정량 확인함.

---

## 3. AI 출력 오류·부적합 판단 및 직접 수정 사례 (핵심 검증 기록)

1. **Trivy 커스텀 Rego 역테스트 실패 및 GitHub Actions CI 파이프라인 전환**
   * **AI 초기 제안**: `trivy config --config-check ./policy` 명령에 인라인 임시 `.tf` 파일을 생성해 정책 위반을 역테스트할 것을 제안함.
   * **검증 수단 및 문제 발견**: 명령 실행 출력 로그를 대조한 결과, 최신 `Trivy v0.77.0`의 커스텀 Rego 입력 스키마 경로 차이 및 셸 이스케이프 오류로 파싱이 건너뛰어져 의도한 정책 위반이 탐지되지 않고 `Misconfigurations: 0`이 출력되는 거짓 음성(False Negative) 문제를 발견함.
   * **수정 조치**: 검증 불가능한 임시 역테스트를 폐기하고, 실무 표준인 **GitHub Actions CI 워크플로우(`.github/workflows/terraform.yml`)**에 `terraform fmt -check`, `terraform validate`, `trivy-action` 정적 분석을 통합하여 코드 변경 시 자동 검증되도록 재구성함.

2. **Nginx `proxy_cache` 간섭으로 인한 `CACHE_MISS` 헤더 고정 현상 해결**
   * **AI 초기 제안**: Proxy 계층의 Nginx 설정에 `proxy_cache` 지시어를 함께 구성할 것을 제안함.
   * **검증 수단 및 문제 발견**: 부하 테스트 실행 후 HTTP 응답 헤더를 확인한 결과 `X-Cache`가 `{'CACHE_MISS': 300}`으로 고정되고 백엔드 분산 비율이 `78.7% : 21.3%`로 왜곡됨. `/etc/nginx/conf.d/climbgear.conf`를 직접 분석해 `proxy_cache SHOES_CACHE`가 첫 `CACHE_MISS` 응답을 10초간 정적 캐싱하여 App 단 Redis 캐싱과 로드밸런싱을 가리고 있음을 규명함.
   * **수정 조치**: Nginx 설정에서 `proxy_cache` 관련 지시어를 제거하고 순수 리버스 프록시 및 패시브 헬스체크(`max_fails=2, fail_timeout=5s`)만 유지하도록 수정함. 재측정 결과 `app-1:app-2` `150:150` 균등 분산 및 `REDIS_HIT: 300`을 정상 달성함.

3. **Redis 비밀번호 파싱 정규식 오류(`WRONGPASS`) 및 내부 SSH 실행 구조 수정**
   * **AI 초기 제안**: `cloud-init` 스크립트에서 `grep requirepass /etc/redis/redis.conf` 방식으로 비밀번호를 추출하고, Proxy VM 내부에서 SSH로 App 노드를 제어하는 스크립트를 제안함.
   * **검증 수단 및 문제 발견**: 서비스 초기화 로그에서 `AUTH failed: WRONGPASS` 오류가 반복되어 `/etc/redis/redis.conf` 원문을 확인한 결과, 파일 상단 주석(`# requirepass foobared`)의 예시 문자열이 먼저 추출되고 있었음. 또한 보안 격리 원칙상 Proxy VM 내부에 App VM용 개인키를 두지 않아 내부 SSH 명령이 거부됨을 확인함.
   * **수정 조치**: 정규식을 `^\s*requirepass\s+(\S+)`로 수정해 주석을 제외한 실제 설정 값만 정확히 파싱하도록 개선하고, S1 장애 주입 및 복구 제어는 로컬 제어 환경에서 직접 실행하도록 테스트 스크립트를 재구성함.

4. **시나리오 S2(대규모 트래픽 폭증) 대신 현실적인 S6(비용 급감) 채택**
   * **AI 초기 제안**: 두 번째 시나리오로 동시 접속 100명·1,000건 규모의 대규모 트래픽 폭증(`S2 성장`)을 제안함.
   * **검증 수단 및 수정 판단**: 1.4절에서 산정한 서비스 규모 가정(전체 활동 부원 약 200명, 정기 활동 회당 20~30명 참석, 최악 버스트 `2.0 RPS`)과 동아리 지원금 예산 한도를 대조한 결과, 과도한 트래픽 폭증 시나리오는 서비스 기획 의도와 맞지 않는다고 판단함. 이에 따라 방학·비피크 기간 예산 축소 상황을 반영한 **`S6 비용 급감` (`app_count=2 → 1` 탄력 사이징, 월 `25.0%` 비용 절감)**으로 시나리오를 변경해 보고서 전체의 설계 논리 일관성을 확보함.

---

## 4. AI 활용 보안 및 안전 준수 원칙
* **민감정보 비노출**: 프롬프트 작성 및 코드 생성 전 과정에서 실제 Solid Cloud `api_key`, `secret_key`, 서버 비밀번호, 사설 IP 등 실제 인증·환경 정보를 AI에 입력하지 않고 플레이스홀더 변수로 대체함.
* **격리된 환경 내 검증**: 모든 부하 테스트, 장애 주입(`systemctl stop`, `FLUSHALL`), 보안 스캔은 본인 소유의 격리된 프로젝트 가상 머신 환경에서만 수행함.