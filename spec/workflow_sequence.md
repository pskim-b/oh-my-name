# 작명 Workflow Sequence

> 관련 파일: [README.md](README.md) | [DDD Context](domain/04_ddd_context.md) | [Domain Model](domain/05_domain_model.md) | [Domain Services & Policies](domain/06_domain_services_and_policies.md)

---

## 목적

작명 엔진의 실행 순서를 명확히 정의한다. 이 문서는 DDD 모델 설명이 아니라, 사용자가 입력한 결정 데이터에서 최종 이름 후보가 나오기까지의 의사결정 순서와 sequence diagram만 다룬다.

---

## 핵심 Workflow

1. 변경될 수 없는 결정 데이터(`DeterministicData`)를 확정한다.
2. 결정 데이터로부터 사주와 기본 컨디션을 분석한다.
3. 사주 오행의 과다/부족/결핍을 판정한다.
4. 특정 오행이 4개 이상이면 해당 오행을 회피 대상으로 확정한다.
5. 특정 오행이 0개이면 해당 오행을 필수 포함 대상으로 확정한다.
6. 상생을 고려하여 이름 각 자리에 필요한 발음오행과 자원오행을 결정한다.
7. 성씨가 고정된 상태에서 수리사격이 나쁜 조합을 자동 제외한다.
8. 한자의 뜻이 이름에 적합한지 판단하고, 부적합한 글자는 우선순위를 낮추거나 제외한다.
9. 사회적 연상, 유명인, 난도, 출처 이견 같은 부가 정보를 제공한다.

---

## 의사결정 Workflow

| 순서 | 단계 | 입력 | 출력 | 변경 가능 여부 |
|------|------|------|------|----------------|
| 1 | 결정 데이터 확정 | 성씨, 가족 이름, 성별, 출생년월일시, 양/음력, 출생지 | `DeterministicData` | 확정 후 변경 불가 |
| 2 | 기본 컨디션/사주 분석 | `DeterministicData` | `FourPillars`, `ElementCounts`, `ElementScores` | 파생값 |
| 3 | 오행 밸런스 판정 | `ElementCounts`, `ElementScores` | `ElementCondition` | 파생값 |
| 4 | 과다 오행 회피 | `count >= 4` | `avoidElements` | 정책값 |
| 5 | 결핍 오행 필수 포함 | `count == 0` | `requiredElements` | 정책값 |
| 6 | 자리별 오행 계획 | 성씨 오행, `avoidElements`, `requiredElements`, 상생 규칙 | `NamePositionPlan` | 정책값 |
| 7 | 수리사격 선필터 | 성씨 획수, 후보 한자 획수 | `SuriProfile`, 제외 후보 | 룰 기반 |
| 8 | 뜻/이름감 검토 | 한자 뜻, 주의표시, 난도 | `MeaningReview` | 룰 + 수동 검토 |
| 9 | 부가 정보 제공 | 후보 이름, 사회적 연상, 유명인, 출처 이견 | `CandidateWarnings` | 설명 정보 |

---

## 오행 제약 규칙

| 조건 | 정책 | 예시 |
|------|------|------|
| 오행 개수 `>= 4` | 반드시 피하거나 강하게 감점 | 火가 4개 이상이면 火 자원오행 제외 |
| 오행 개수 `== 0` | 반드시 포함 | 金이 0개이면 이름에 金 포함 |
| 오행 개수 `1` | 보완 우선 | 水가 약하면 水 발음/자원 우선 |
| 회피 오행과 필수 오행 충돌 | 필수 포함을 우선하되 경고 | 특수 사주에서만 발생 가능 |

---

## 자리별 오행 계획 예시

김씨의 발음오행은 `木`이다. 사주에서 `金`이 결핍이고 `水`가 약하면, 상생 흐름상 다음 계획을 우선한다.

| 자리 | 발음오행 | 자원오행 | 목적 |
|------|----------|----------|------|
| 성 | 木 | 金 | 성씨 고정값 |
| 이름 1자 | 水 | 水 또는 金 | 木에서 金으로 가기 위한 완충 및 水 보완 |
| 이름 2자 | 金 | 金 우선 | 결핍 金 보완 |

결과적으로 우선 발음 흐름은 `木 -> 水 -> 金`이다.

---

## Sequence Diagram

### 1. MVP 런타임 Workflow

```mermaid
sequenceDiagram
    actor User as 사용자
    participant CLI as CLI/App
    participant Data as DeterministicData
    participant SajuEngine as SajuEngine
    participant Balance as ElementBalancePolicy
    participant Planner as PositionElementPlanner
    participant HanjaRepo as HanjaRepository
    participant NameEngine as SeongmyeongEngine
    participant SuriTable as SuriTable
    participant Meaning as MeaningPolicy
    participant Association as AssociationChecker
    participant Ranker as CandidateRanker
    participant LLM as ExplanationGenerator

    User->>CLI: 성씨, 가족 이름, 성별, 출생정보 입력
    CLI->>Data: 결정 데이터 확정
    Data-->>CLI: immutable DeterministicData

    CLI->>SajuEngine: 사주 분석 요청
    SajuEngine-->>CLI: FourPillars, ElementCounts, ElementScores

    CLI->>Balance: 오행 밸런스 판정
    Balance-->>CLI: avoidElements(count>=4), requiredElements(count==0), weakElements

    CLI->>Planner: 자리별 오행 계획 요청
    Planner-->>CLI: NamePositionPlan<br/>발음오행/자원오행 목표

    CLI->>HanjaRepo: 자리별 조건으로 한자 후보 조회
    HanjaRepo-->>CLI: firstPositionCandidates, secondPositionCandidates

    CLI->>NameEngine: 후보 조합 생성
    NameEngine->>SuriTable: 성씨 고정 기준 수리사격 계산
    SuriTable-->>NameEngine: SuriProfile
    NameEngine-->>CLI: 수리사격 불량 조합 제외

    CLI->>Meaning: 한자 뜻/이름감 검토
    Meaning-->>CLI: meaningGrade, meaningWarnings

    CLI->>Association: 사회적 연상/유명인/일반명사 검사
    Association-->>CLI: associationWarnings

    CLI->>Ranker: 최종 점수화 및 정렬
    Ranker-->>CLI: ranked NameCandidate 목록

    CLI->>LLM: 구조화된 후보와 평가 근거 전달
    LLM-->>CLI: 자연어 뜻풀이/주의점
    CLI-->>User: 후보명, 발음오행, 자원오행, 수리사격, 부가 정보 출력
```

### 2. 자동 제외/우선순위 결정 Workflow

수리사격과 뜻 검토는 서로 다른 성격을 가진다. 수리사격은 자동 제외 조건이고, 뜻은 기본적으로 우선순위 조정 조건이다.

```mermaid
sequenceDiagram
    participant Engine as SeongmyeongEngine
    participant Element as ElementConstraint
    participant Suri as SuriFilter
    participant Meaning as MeaningPolicy
    participant Extra as ExtraInfoPolicy

    Engine->>Element: 후보 이름의 발음/자원오행 검사
    alt 회피 오행 포함
        Element-->>Engine: 제외 또는 강한 감점
    else 필수 오행 누락
        Element-->>Engine: 제외
    else 자리별 오행 충족
        Element-->>Engine: 통과
    end

    Engine->>Suri: 성씨 고정 기준 수리사격 검사
    alt 凶/大凶 기준 초과
        Suri-->>Engine: 자동 제외
    else 모두 허용 등급
        Suri-->>Engine: 통과
    end

    Engine->>Meaning: 한자 뜻과 이름감 검사
    alt 이름자로 부적합
        Meaning-->>Engine: 우선순위 낮춤 또는 제외
    else 긍정 의미
        Meaning-->>Engine: 가산
    end

    Engine->>Extra: 사회적 연상/유명인/난도 검사
    Extra-->>Engine: warning으로 제공
```

### 3. 1자 고정 후 실시간 필터아웃

```mermaid
sequenceDiagram
    actor User as 사용자
    participant App as CLI/App
    participant Session as NamingSession
    participant HanjaRepo as HanjaRepository
    participant PairGen as NamePairGenerator
    participant Evaluator as NameEvaluator

    User->>App: 가운데 글자 "범" 또는 汎 선택
    App->>Session: FixedSyllableConstraint 저장
    Session-->>App: 현재 제약 상태

    App->>HanjaRepo: 뒤 글자 후보 조회<br/>초성 金, 자원 金 우선
    HanjaRepo-->>App: 成, 諝, 璇, 知, 瑨 등
    App->>PairGen: 김 + 汎 + 후보 조합 생성
    PairGen->>Evaluator: 각 조합 평가
    Evaluator-->>PairGen: 발음/자원/수리/뜻/경고 점수
    PairGen-->>App: 정렬된 후보 목록
    App-->>User: 김범서, 김범지, 김범선 등 제안
```

### 4. 수동 검증 Workflow

MVP 구현 전, 대화와 Markdown 문서를 통해 수행한 탐색 흐름이다.

```mermaid
sequenceDiagram
    actor Parent as 부모/사용자
    participant Codex as Codex
    participant Spec as Spec 문서
    participant Saju as 사주 분석 규칙
    participant HanjaSource as 한자 출처<br/>한네임/irum
    participant Filter as 후보 필터
    participant Suri as 수리사격 계산
    participant Files as 후보 파일

    Parent->>Codex: 출생정보, 성씨, 부모 정보 제공
    Codex->>Spec: 기존 성명학/한자 규칙 확인
    Codex->>Saju: 년월일시 오행 분석
    Saju-->>Codex: 火 강함, 金 결핍, 水 약함
    Codex-->>Parent: 우선 흐름 제안<br/>木 -> 水 -> 金

    loop 음절/한자 후보 탐색
        Parent->>Codex: 무/문/범/정 등 음절 고정 또는 후보 요청
        Codex->>HanjaSource: 음/한자/획수/오행 검색
        HanjaSource-->>Codex: 원획수, 발음오행, 자원오행, 주의표시
        Codex->>Filter: 7/8/15/16획, 水/金, 뜻, 난도 필터
        Filter-->>Codex: 좋은 후보와 보류 후보 분리
    end

    loop 이름 조합 평가
        Codex->>Suri: 성 8획 + 이름 2자 획수 계산
        Suri-->>Codex: 원격/형격/이격/정격 판정
        Codex->>Filter: 발음오행, 자원오행, 수리, 뜻, 이름감 종합
        Filter-->>Codex: 최종 후보 순위
    end

    Codex->>Files: 한자 후보 및 이름 후보 Markdown 저장
    Codex-->>Parent: 추천 후보와 뜻풀이 제공
```

