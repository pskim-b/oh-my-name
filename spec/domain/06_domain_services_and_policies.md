# 06 - Domain Services and Policies

> 관련 파일: [README.md](../README.md) | 이전: [05_domain_model.md](05_domain_model.md) | [workflow_sequence.md](../workflow_sequence.md)

---

## 목적

작명 도메인의 판단 로직을 담당하는 domain service와 policy를 정의한다. 판단 로직은 룰베이스가 소유하며, LLM은 결과 설명만 담당한다.

---

## Domain Services

| 서비스 | Context | 책임 |
|--------|---------|------|
| `DeterministicDataFactory` | DeterministicData | 변경 불가 입력 데이터 생성 및 해시 산출 |
| `SajuCalculator` | Saju | 출생정보를 사주팔자로 변환 |
| `ElementBalanceAnalyzer` | Saju | 오행 점수, 과다/부족/결핍 산출 |
| `ElementConstraintPolicy` | Naming | 개수 4 이상 회피, 개수 0 필수 포함 규칙 적용 |
| `PositionElementPlanner` | Naming | 상생을 고려해 이름 각 자리의 발음/자원오행 결정 |
| `NamingStrategyFactory` | Naming | 사주 분석 결과에서 작명 전략 생성 |
| `HanjaCandidateFinder` | HanjaLexicon | 음절, 획수, 오행 조건으로 한자 조회 |
| `PronunciationElementPolicy` | Naming | 초성 기반 발음오행 및 흐름 평가 |
| `ResourceElementPolicy` | Naming | 자원오행 보완 여부 평가 |
| `SuriCalculator` | Suri | 성씨 고정 기준 원격/형격/이격/정격 계산 |
| `SuriPrefilter` | Suri | 수리사격이 나쁜 조합 자동 제외 |
| `NamePairGenerator` | Naming | 1자 후보와 2자 후보 조합 생성 |
| `NameEvaluator` | Naming | 발음, 자원, 수리, 뜻, 난도 종합 평가 |
| `AssociationChecker` | Naming | 유명인, 일반명사, 사회적 연상 경고 생성 |
| `NameInterpretationGenerator` | Explanation | LLM 또는 템플릿 기반 뜻풀이 생성 |

---

## 주요 Policy

### `ElementCompensationPolicy`

| 규칙 | 설명 |
|------|------|
| 과다 오행 회피 | 오행 개수가 4 이상이면 해당 오행은 반드시 피하거나 강하게 감점 |
| 결핍 오행 우선 | 오행 개수가 0이면 이름에 반드시 포함 |
| 金 결핍 보완 | 자원오행 金을 최우선, 부족하면 발음오행 金 허용 |
| 水 보조 | 火가 강한 사주에서는 水를 함께 보완 |
| 火 회피 | 자원오행 火는 가능한 한 감점 또는 제외 |

### `PositionElementPolicy`

| 규칙 | 설명 |
|------|------|
| 성씨는 고정 | 성의 한자, 획수, 발음오행, 자원오행은 바꾸지 않는다 |
| 발음오행 자리 계획 | 성씨 발음오행에서 결핍 오행으로 가는 상생 흐름을 만든다 |
| 자원오행 자리 계획 | 필수 오행은 가능하면 자원오행으로 포함한다 |
| 보조 오행 배치 | 약한 오행은 필수 오행과 상생하는 위치에 둔다 |
| 회피 오행 제외 | 과다 오행은 자리 목표에서 제외한다 |

### `SuriPrefilterPolicy`

| 조건 | 처리 |
|------|------|
| 성씨 획수 | 고정값으로 모든 후보 수리를 계산 |
| 凶 또는 大凶 포함 | 기본 자동 제외 |
| 半凶 포함 | 후보 부족 시 보류, 충분하면 제외 |
| 모두 吉 이상 | 다음 필터로 통과 |
| 모두 大吉 | 수리 가산 |

### `SoundFlowPolicy`

| 조건 | 판정 |
|------|------|
| `木 -> 水 -> 金` | 김씨 + 水 초성 + 金 초성의 우선 흐름 |
| 같은 오행 반복 | 허용하되 가산 낮음 |
| 상극 2회 이상 | 기본 제외 |

### `HanjaUsabilityPolicy`

| 조건 | 처리 |
|------|------|
| 뜻이 명백히 부정적 | 제외 |
| 뜻이 이름으로 애매함 | 우선순위 낮춤 |
| 속자/와자/불용 이견 | 경고 또는 보류 |
| 읽기/쓰기 특급 | 희귀도 경고 |
| 일반명사 연상 | 감점 또는 제외 |
| 유명인/정치인 강한 연상 | 사용자 선호에 따라 제외 |

### `ExtraInformationPolicy`

| 정보 | 처리 |
|------|------|
| 사회적 연상 | 후보 설명에 warning으로 표시 |
| 유명인/정치인 동명이인 | 자동 제외하지 않고 사용자 선택에 맡김 |
| 한자 난도 | 실생활 설명 부담으로 표시 |
| 출처별 획수/오행 차이 | source conflict warning 표시 |

---

## Repository 및 Adapter

| 인터페이스 | 구현 후보 | 설명 |
|------------|-----------|------|
| `HanjaRepository` | SQLite, JSON seed | 내부 검증된 한자 DB |
| `ExternalHanjaSourceAdapter` | HannameCrawler, IrumCrawler | 초기 데이터 수집/검증용 |
| `SuriTableRepository` | Markdown seed, JSON | 81수 길흉 테이블 |
| `CandidateRepository` | Markdown, SQLite | 탐색 후보와 최종 후보 저장 |
| `SessionRepository` | Local JSON, SQLite | 작명 세션 저장 |

---

## 구현 메모

| 결정 | 내용 |
|------|------|
| 결정 데이터 | 성씨, 가족 정보, 성별, 출생정보는 세션 생성 후 변경하지 않는다. 변경 시 새 세션을 만든다 |
| 오행 회피/필수 | `count >= 4`는 회피, `count == 0`은 필수 포함 규칙으로 우선 적용한다 |
| 자리 계획 | 후보 한자를 찾기 전에 이름 1자/2자의 발음오행과 자원오행 목표를 먼저 정한다 |
| 수리 선필터 | 성씨가 고정이므로 후보 조합 생성 직후 수리사격으로 자동 제외한다 |
| 판단 로직 | 룰베이스가 소유한다. LLM은 판단하지 않는다 |
| 한자 출처 | MVP에서는 한네임 기준값을 우선 저장하고, 출처별 차이는 warning으로 남긴다 |
| 후보 생성 | 전체 조합을 만든 뒤 필터링하는 방식보다, 발음/획수/자원오행 조건으로 후보군을 줄인 뒤 pair를 만든다 |
| 이름감 평가 | 일반명사, 유명인, 부정 연상은 규칙 기반 warning으로 시작한다 |
| 후보 저장 | 사람이 읽기 쉬운 Markdown과 프로그램용 JSON/SQLite를 병행할 수 있다 |

