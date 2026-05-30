# 04 - DDD Bounded Context

> 관련 파일: [README.md](../README.md) | [workflow_sequence.md](../workflow_sequence.md) | 다음: [05_domain_model.md](05_domain_model.md)

---

## 목적

작명 앱의 도메인을 DDD 관점에서 경계별로 나누고, 각 context가 소유해야 하는 모델과 이벤트를 정의한다.

---

## Bounded Context

| Context | 책임 | 대표 모델 |
|---------|------|-----------|
| `DeterministicDataContext` | 변경될 수 없는 작명 기준 데이터 확정 | `DeterministicData`, `FamilyProfile`, `BirthInfo` |
| `SajuContext` | 사주팔자, 오행 점수, 결핍/과다 오행 산출 | `FourPillars`, `ElementBalance`, `SajuAnalysis` |
| `HanjaLexiconContext` | 인명용 한자, 획수, 뜻, 발음/자원오행 관리 | `HanjaCharacter`, `HanjaReading`, `HanjaWarning` |
| `NamingContext` | 작명 제약, 후보 생성, 후보 평가 | `NamingSession`, `NameCandidate`, `NameEvaluation` |
| `SuriContext` | 원/형/이/정격 계산과 81수 판정 | `SuriProfile`, `SuriNumber`, `SuriGrade` |
| `ExplanationContext` | 구조화된 평가를 자연어 풀이로 변환 | `NameInterpretation`, `ExplanationPrompt` |

---

## Context 책임 분리

| Context | 소유하는 판단 | 소유하지 않는 판단 |
|---------|---------------|--------------------|
| `DeterministicDataContext` | 입력값 고정, 출처 정책 고정 | 사주 해석, 후보 평가 |
| `SajuContext` | 사주팔자 산출, 오행 개수/점수 계산 | 이름 후보 생성 |
| `HanjaLexiconContext` | 한자 속성 조회, 출처별 차이 기록 | 사주 보완 적합성 |
| `NamingContext` | 자리별 오행 계획, 후보 조합, 최종 평가 | 81수 길흉 원천 데이터 |
| `SuriContext` | 수리사격 계산과 등급 판정 | 한자의 뜻 평가 |
| `ExplanationContext` | 구조화된 결과의 자연어 표현 | 최종 후보 판단 |

---

## Context Map

```mermaid
flowchart LR
    A[DeterministicDataContext] --> B[SajuContext]
    B --> C[NamingContext]
    D[HanjaLexiconContext] --> C
    E[SuriContext] --> C
    C --> F[ExplanationContext]
```

---

## Domain Events

| 이벤트 | 발생 시점 | 후속 처리 |
|--------|-----------|-----------|
| `DeterministicDataDefined` | 변경 불가 입력 데이터 확정 | 사주 분석 시작 |
| `SajuAnalyzed` | 사주 결과 산출 | 오행 조건 판정 |
| `ElementConditionDecided` | 과다/결핍/약한 오행 판정 | 자리별 오행 계획 생성 |
| `NamePositionPlanned` | 발음/자원오행 자리 목표 결정 | 한자 후보 조회 |
| `NamingStrategyCreated` | 보완 오행/발음 흐름 결정 | 한자 후보 조회 |
| `HanjaCandidatesFiltered` | 후보 한자 필터 완료 | 이름 조합 생성 |
| `SuriPrefiltered` | 성씨 고정 수리사격 선필터 완료 | 뜻/이름감 검토 |
| `MeaningReviewed` | 한자 뜻 적합성 검토 완료 | 부가 정보 검사 |
| `AssociationChecked` | 사회적 연상/유명인 검사 완료 | 후보 정렬 |
| `NameCandidateEvaluated` | 이름 하나의 평가 완료 | 후보 정렬 |
| `CandidateShortlisted` | 상위 후보 선정 | 설명 생성 또는 파일 저장 |
| `CandidateRejected` | 후보 제외 | 제외 사유 기록 |

---

## 구현 메모

| 결정 | 내용 |
|------|------|
| 판단 로직 | `NamingContext`와 `SuriContext`의 룰베이스가 소유한다 |
| LLM 역할 | `ExplanationContext`에서 자연어 표현만 담당한다 |
| 출처 차이 | `HanjaLexiconContext`가 source conflict warning으로 관리한다 |
| 데이터 변경 | `DeterministicData`가 바뀌면 새 `NamingSession`을 생성한다 |

