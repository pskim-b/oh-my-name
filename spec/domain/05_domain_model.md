# 05 - Domain Model

> 관련 파일: [README.md](../README.md) | 이전: [04_ddd_context.md](04_ddd_context.md) | 다음: [06_domain_services_and_policies.md](06_domain_services_and_policies.md)

---

## 목적

작명 워크플로에서 필요한 핵심 aggregate, entity, value object를 정의한다.

---

## Aggregate 설계

### `DeterministicData`

작명 과정의 기준이 되는 변경 불가 value object다. 이 값이 바뀌면 이전 분석과 후보 평가는 모두 폐기하고 새 세션을 만들어야 한다.

| 필드 | 타입 | 설명 |
|------|------|------|
| `familyName` | `FamilyName` | 성씨 한글/한자/획수/오행 |
| `childGender` | `Gender` | 아이 성별 |
| `birthInfo` | `BirthInfo` | 출생년월일시, 시간대, 양/음력 |
| `familyProfile` | `FamilyProfile` | 부모 이름, 한자, 생년월일 등 참고 정보 |
| `sourcePolicy` | `SourcePolicy` | 한자/획수/오행 기준 출처 |

### `ElementCondition`

사주 분석 결과를 작명 제약으로 변환한 값이다.

| 필드 | 타입 | 설명 |
|------|------|------|
| `counts` | `ElementCounts` | 년월일시 기준 오행 개수 |
| `scores` | `ElementScores` | 지장간/월령 가중치를 반영한 점수 |
| `overloadedElements` | `List<FiveElement>` | 개수 4 이상으로 회피해야 하는 오행 |
| `missingElements` | `List<FiveElement>` | 개수 0으로 반드시 넣어야 하는 오행 |
| `weakElements` | `List<FiveElement>` | 낮은 점수라 보완하면 좋은 오행 |
| `avoidElements` | `List<FiveElement>` | 최종 회피 오행 |
| `requiredElements` | `List<FiveElement>` | 최종 필수 포함 오행 |

### `NamePositionPlan`

상생과 사주 보완을 고려해 이름 각 자리에 와야 하는 오행을 정의한다.

| 필드 | 타입 | 설명 |
|------|------|------|
| `familySoundElement` | `FiveElement` | 성씨 발음오행 |
| `firstGivenSoundTarget` | `FiveElement` | 이름 첫 글자의 목표 발음오행 |
| `secondGivenSoundTarget` | `FiveElement` | 이름 둘째 글자의 목표 발음오행 |
| `firstGivenResourceTargets` | `List<FiveElement>` | 이름 첫 글자의 목표 자원오행 |
| `secondGivenResourceTargets` | `List<FiveElement>` | 이름 둘째 글자의 목표 자원오행 |
| `flow` | `ElementFlow` | 예: 木 -> 水 -> 金 |
| `reason` | `PlanReason` | 해당 배치의 이유 |

### `NamingSession`

사용자의 작명 요청 하나를 대표하는 aggregate root다.

| 필드 | 타입 | 설명 |
|------|------|------|
| `id` | `NamingSessionId` | 작명 세션 식별자 |
| `deterministicData` | `DeterministicData` | 변경 불가 입력 데이터 |
| `sajuAnalysis` | `SajuAnalysis` | 사주 분석 결과 |
| `elementCondition` | `ElementCondition` | 과다/결핍/약한 오행 |
| `strategy` | `NamingStrategy` | 보완 오행, 발음 흐름, 회피 오행 |
| `positionPlan` | `NamePositionPlan` | 자리별 발음/자원오행 목표 |
| `constraints` | `NamingConstraints` | 고정 음절/한자/획수 범위 |
| `shortlist` | `List<NameCandidate>` | 후보 목록 |

### `NameCandidate`

이름 조합 하나를 표현하는 aggregate 또는 read model이다. 저장과 비교가 필요하므로 독립 식별자를 둔다.

| 필드 | 타입 | 설명 |
|------|------|------|
| `hangul` | `FullNameHangul` | 예: 김범서 |
| `hanja` | `FullNameHanja` | 예: 金汎諝 |
| `firstGiven` | `HanjaCharacter` | 이름 첫 글자 |
| `secondGiven` | `HanjaCharacter` | 이름 둘째 글자 |
| `soundFlow` | `ElementFlow` | 예: 木 -> 水 -> 金 |
| `resourceFlow` | `ElementPair` | 예: 水 + 金 |
| `suriProfile` | `SuriProfile` | 원/형/이/정격 |
| `meaning` | `NameMeaning` | 뜻풀이 구조화 데이터 |
| `warnings` | `List<NameWarning>` | 불용 이견, 난도, 사회적 연상 |
| `score` | `CandidateScore` | 종합 점수 |

### `HanjaCharacter`

한자 DB의 핵심 entity다. 같은 한자라도 음이 여러 개일 수 있으므로 reading은 별도 value object로 둔다.

| 필드 | 타입 | 설명 |
|------|------|------|
| `character` | `Hanja` | 예: 汎 |
| `readings` | `List<HanjaReading>` | 범, 봉 등 복수 음 가능 |
| `meaning` | `MeaningText` | 대표 훈음 |
| `strokes` | `StrokeCount` | 원획수 |
| `resourceElement` | `FiveElement` | 자원오행 |
| `warnings` | `List<HanjaWarning>` | 불용, 속자, 난도 등 |
| `source` | `HanjaSource` | 한네임, irum 등 출처 |

---

## Class Diagram

```mermaid
classDiagram
    class DeterministicData {
        +FamilyName familyName
        +Gender childGender
        +BirthInfo birthInfo
        +FamilyProfile familyProfile
        +SourcePolicy sourcePolicy
    }

    class NamingSession {
        +NamingSessionId id
        +DeterministicData deterministicData
        +SajuAnalysis sajuAnalysis
        +ElementCondition elementCondition
        +NamingStrategy strategy
        +NamePositionPlan positionPlan
        +NamingConstraints constraints
        +List~NameCandidate~ shortlist
        +fixFirstSyllable()
        +shortlistCandidate()
    }

    class SajuAnalysis {
        +FourPillars fourPillars
        +ElementBalance elementBalance
        +List~FiveElement~ deficientElements
        +List~FiveElement~ avoidElements
    }

    class ElementCondition {
        +ElementCounts counts
        +ElementScores scores
        +List~FiveElement~ overloadedElements
        +List~FiveElement~ missingElements
        +List~FiveElement~ weakElements
        +List~FiveElement~ avoidElements
        +List~FiveElement~ requiredElements
    }

    class NamingStrategy {
        +List~FiveElement~ requiredResourceElements
        +ElementFlow preferredSoundFlow
        +List~FiveElement~ avoidResourceElements
        +StrokeRange strokeRange
    }

    class NamePositionPlan {
        +FiveElement familySoundElement
        +FiveElement firstGivenSoundTarget
        +FiveElement secondGivenSoundTarget
        +List~FiveElement~ firstGivenResourceTargets
        +List~FiveElement~ secondGivenResourceTargets
        +ElementFlow flow
    }

    class HanjaCharacter {
        +Hanja character
        +List~HanjaReading~ readings
        +MeaningText meaning
        +StrokeCount strokes
        +FiveElement resourceElement
        +List~HanjaWarning~ warnings
    }

    class HanjaReading {
        +HangulSyllable hangul
        +FiveElement soundElement
        +bool isPrimary
    }

    class NameCandidate {
        +FullNameHangul hangul
        +FullNameHanja hanja
        +ElementFlow soundFlow
        +ElementPair resourceElements
        +SuriProfile suriProfile
        +CandidateScore score
        +List~NameWarning~ warnings
    }

    class SuriProfile {
        +SuriNumber won
        +SuriNumber hyeong
        +SuriNumber i
        +SuriNumber jeong
        +bool hasBadNumber()
    }

    NamingSession --> DeterministicData
    NamingSession --> SajuAnalysis
    NamingSession --> ElementCondition
    NamingSession --> NamingStrategy
    NamingSession --> NamePositionPlan
    NamingSession --> NameCandidate
    NameCandidate --> HanjaCharacter
    HanjaCharacter --> HanjaReading
    NameCandidate --> SuriProfile
```

