# 사주 기반 작명 앱 — MVP 스펙 문서

> 버전: 0.1.0-draft
> 작성일: 2026-05-23
> 범위: MVP CLI 버전 (룰베이스 우선, LLM은 F4 한정)

---

## 문서 구조

```
spec/
├── README.md                        ← 이 파일 (인덱스 + 개요)
├── workflow_sequence.md             ← 작명 워크플로 및 sequence diagram
├── domain/
│   ├── 01.overview.md               ← 도메인 개요 및 핵심 개념
│   ├── 02_saju_engine.md            ← 사주 엔진 (만세력·오행·용신)
│   ├── 03_seongmyeong_engine.md     ← 성명학 엔진 (한자 필터·수리사격)
│   ├── 04_ddd_context.md            ← DDD bounded context 및 domain events
│   ├── 05_domain_model.md           ← aggregate/entity/value object 모델
│   └── 06_domain_services_and_policies.md ← domain service 및 policy
├── data/
│   ├── 04_hanja_db_schema.md        ← 한자 DB 스키마
│   └── 05_suri_table.md             ← 수리사격 81수 길흉 테이블
└── engine/
    ├── 06_llm_role.md               ← LLM 역할 정의 (F4)
    └── 07_cli_flow.md               ← CLI 실행 흐름 및 입출력 포맷
```

---

## 빠른 참조

| 궁금한 것 | 문서 |
|-----------|------|
| 사주팔자가 뭔지, 오행이 뭔지 | [01.overview.md](domain/01.overview.md) |
| 생년월일 → 사주 8자 변환 로직 | [02_saju_engine.md](domain/02_saju_engine.md) |
| 용신 판별 규칙 | [02_saju_engine.md#용신기신-판별](domain/02_saju_engine.md#용신기신-판별) |
| 한자 후보를 어떻게 뽑는지 | [03_seongmyeong_engine.md](domain/03_seongmyeong_engine.md) |
| 1번째 글자 선택 후 필터아웃 로직 | [03_seongmyeong_engine.md#실시간-필터아웃](domain/03_seongmyeong_engine.md#실시간-필터아웃) |
| 작명 워크플로와 sequence diagram | [workflow_sequence.md](workflow_sequence.md) |
| DDD bounded context | [04_ddd_context.md](domain/04_ddd_context.md) |
| DDD 도메인 모델 | [05_domain_model.md](domain/05_domain_model.md) |
| 도메인 서비스와 정책 | [06_domain_services_and_policies.md](domain/06_domain_services_and_policies.md) |
| 한자 DB 테이블 구조 | [04_hanja_db_schema.md](data/04_hanja_db_schema.md) |
| 수리사격 길흉 기준 | [05_suri_table.md](data/05_suri_table.md) |
| LLM이 하는 일과 하지 않는 일 | [06_llm_role.md](engine/06_llm_role.md) |
| CLI 실행 순서와 출력 포맷 | [07_cli_flow.md](engine/07_cli_flow.md) |

---

## 시스템 개요

### 한 줄 정의
> 아이의 생년월일시로 사주팔자를 산출하고, 부족한 오행을 보완하는 한자를 추천하여 부모가 이름을 선택할 수 있도록 돕는 CLI 도구

### 타겟 사용자
- 신생아 작명을 앞둔 예비 부모

### 핵심 제약
- MVP는 **UX 없이 CLI**로만 동작
- 사주 분석·한자 필터링·수리 채점은 **100% 룰베이스**
- LLM은 **F4(풀이 생성)** 단계에만 투입, 판단 로직 없음

---

## 기능 범위 (MVP F1~F4)

```
F1  입력          성씨 · 생년월일 · 시(時) · 양력/음력 선택
F2  사주 산출      만세력 변환 → 천간지지 8자 → 오행 점수 → 용신/기신
F3  이름 추천      한자 후보 리스트 → 1자 선택 → 실시간 필터아웃 → 2자 선택
F4  풀이 출력      LLM이 뜻·사주 보완·수리사격 해석을 자연어로 생성
```

---

## 아키텍처 레이어

```
┌─────────────────────────────────────────┐
│  F1  입력 레이어                         │
│  성씨 · 생년월일시 · 양음력              │
└────────────────┬────────────────────────┘
                 │
┌────────────────▼────────────────────────┐
│  F2  사주 엔진  (rule-based)             │
│  만세력 변환 → 오행 점수 → 용신/기신     │
└────────────────┬────────────────────────┘
                 │
┌────────────────▼────────────────────────┐
│  F3  성명학 엔진  (rule-based)           │
│  한자 DB 필터 → 발음오행 → 수리사격      │
│  → 1자 선택 → 실시간 필터아웃            │
└────────────────┬────────────────────────┘
                 │
┌────────────────▼────────────────────────┐
│  F4  LLM 레이어  (claude-sonnet)        │
│  구조화 데이터 → 자연어 풀이 생성        │
└─────────────────────────────────────────┘
```

---

## 데이터 흐름 요약

```
생년월일시
  → [만세력 테이블] → 사주 8자 (천간4 + 지지4)
  → [지장간 가중치] → 오행 점수 {木火土金水}
  → [신강/신약 판별] → 용신 오행 1~2개
  → [한자 DB 필터] → 자원오행·획수 기준 후보 리스트
  → [발음오행 체크] → 상생 조합만 유지
  → [수리사격 채점] → 4격 점수 부여
  → 사용자 선택 (1자)
  → [실시간 필터아웃] → 잔여 후보 갱신
  → 사용자 선택 (2자)
  → [LLM] → 최종 이름 풀이 출력
```

---

## 미결 사항 (TBD)

| # | 항목 | 현황 |
|---|------|------|
| T1 | 획수 기준 옥편 선택 | 단일 기준 채택 필요 (원본옥편 vs 강희자전) |
| T2 | 용신 2개일 때 우선순위 | 신중화 구간 처리 로직 미정 |
| T3 | 24절기 데이터 소스 | 한국천문연구원 API vs 정적 JSON 결정 필요 |
| T4 | 한자 DB 초기 데이터 | 법무부 인명용 한자 2,800자 파싱 방법 |
| T5 | LLM API 키 관리 | 환경변수 방식으로 임시 합의, 보안 정책 미정 |
