# 산악부 동아리 클라이밍화 대여 관리 3-Tier 클라우드 인프라 (IaC)

- **GitHub 공개 저장소**: https://github.com/dersd7723/climb-gear-infra

Solid Cloud 환경 위에 Terraform으로 구축한 **산악부 동아리 클라이밍화 대여 관리 시스템**의 3-Tier 고가용성 인프라 프로젝트입니다.

## 아키텍처 구성 (3-Tier)
- **Proxy Tier (`proxy-1`)**: Nginx 리버스 프록시 및 로드 밸런서 (Round-Robin, `fail_timeout=5s` 헬스체크)
- **Application Tier (`app-1`, `app-2`)**: Python Flask 기반 클라이밍화 대여 조회/반납 API 서버 2중화
- **Data & Cache Tier (`data-1`)**: Redis 인메모리 캐시(`cache:shoes`) 및 영속 데이터(`db:shoes`) 저장소, RDB 스냅샷 백업

## 디렉터리 구조
```text
climb-gear-infra/
├── .github/workflows/terraform.yml  # GitHub Actions DevSecOps CI (fmt, validate, Trivy)
├── docs/
│   ├── REPORT.md                    # 설계·구현·정량 검증·시나리오 대응 최종 보고서 (Markdown)
│   └── REPORT.pdf                   # 최종 보고서 제출본 (PDF)
├── evidence/                        # 아키텍처 도식 및 검증·시나리오 증빙 캡처 (9종)
├── terraform/                       # Terraform IaC 코드, 정책(policy) 및 변수 예시
├── ai-log.md                        # AI 활용 프롬프트, 검증, 시행착오 및 수정 내역
├── README.md                        # 프로젝트 개요 및 재현 실행 가이드
└── LICENSE                          # MIT License