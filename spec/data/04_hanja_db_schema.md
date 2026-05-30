# 04 — 한자 DB 스키마

> 관련 파일: [README.md](../README.md) | 이전: [03_seongmyeong_engine.md](../domain/03_seongmyeong_engine.md) | 다음: [05_suri_table.md](05_suri_table.md)

---

## 목적

성명학 엔진이 한자 후보를 안정적으로 필터링할 수 있도록 인명용 한자, 획수, 자원오행, 뜻, 발음 정보를 구조화한다.

MVP에서는 SQLite 또는 JSON 파일로 시작할 수 있으나, 필드 정의는 DB 테이블 기준으로 고정한다.

---

## 데이터 소스

| 데이터 | 후보 소스 | 상태 |
|--------|-----------|------|
| 인명용 한자 | 법무부 인명용 한자 목록 | TBD |
| 획수 | 선택한 옥편 기준 | TBD |
| 뜻/훈음 | 표준 국어/한자 사전 | TBD |
| 자원오행 | 내부 룰 + 수동 검수 | TBD |
| 사용 빈도 | 서비스 내부 통계 또는 초기 수동값 | MVP 선택 |

> 획수 기준은 반드시 하나만 선택한다. 동일 한자에 여러 획수 체계를 섞지 않는다.

---

## 테이블: `hanja_characters`

| 컬럼 | 타입 | 필수 | 설명 |
|------|------|------|------|
| `id` | integer | Y | 내부 PK |
| `character` | text | Y | 한자 1글자 |
| `hangul` | text | Y | 대표 음 |
| `meaning` | text | Y | 대표 뜻 |
| `strokes` | integer | Y | 작명 기준 획수 |
| `resource_element` | enum | Y | `木火土金水` 중 하나 |
| `radical` | text | N | 부수 |
| `radical_element` | enum | N | 부수 기반 오행 |
| `sound_element` | enum | Y | 대표 음 초성 기반 발음오행 |
| `yin_yang` | enum | Y | 획수 홀짝 기준 `yang` 또는 `yin` |
| `is_name_usable` | boolean | Y | 인명용 여부 |
| `is_common` | boolean | N | 일반적으로 읽기 쉬운 한자인지 |
| `meaning_tags` | json | N | `["bright", "water", "negative"]` 등 |
| `frequency_score` | integer | N | 0~100 |
| `created_at` | datetime | Y | 생성 시각 |
| `updated_at` | datetime | Y | 수정 시각 |

### 제약

| 제약 | 설명 |
|------|------|
| unique | `character`, `hangul` 조합 |
| check | `strokes > 0` |
| check | `resource_element in ('木','火','土','金','水')` |
| check | `sound_element in ('木','火','土','金','水')` |

---

## 테이블: `hanja_readings`

한자 하나에 여러 음이 있을 수 있으므로 별도 테이블로 관리한다.

| 컬럼 | 타입 | 필수 | 설명 |
|------|------|------|------|
| `id` | integer | Y | 내부 PK |
| `hanja_id` | integer | Y | `hanja_characters.id` |
| `hangul` | text | Y | 음 |
| `is_primary` | boolean | Y | 대표 음 여부 |
| `sound_element` | enum | Y | 해당 음의 발음오행 |

### 사용 규칙

| 상황 | 처리 |
|------|------|
| 대표 음 추천 | `is_primary = true` |
| 사용자가 특정 한글음을 고정 | 해당 `hangul` reading만 사용 |
| 다중 대표 음 충돌 | 데이터 검수 에러 |

---

## 테이블: `family_names`

성씨 획수와 한자 정보를 관리한다.

| 컬럼 | 타입 | 필수 | 설명 |
|------|------|------|------|
| `id` | integer | Y | 내부 PK |
| `hangul` | text | Y | 성씨 한글 |
| `hanja` | text | Y | 성씨 한자 |
| `strokes` | integer | Y | 작명 기준 획수 |
| `sound_element` | enum | Y | 성씨 초성 발음오행 |
| `frequency_rank` | integer | N | 성씨 빈도 순위 |

### 예시

```json
{
  "hangul": "김",
  "hanja": "金",
  "strokes": 8,
  "sound_element": "木"
}
```

---

## JSON 시드 포맷

초기 MVP는 다음 JSON을 시드 데이터로 사용할 수 있다.

```json
[
  {
    "character": "潤",
    "readings": [
      { "hangul": "윤", "is_primary": true }
    ],
    "meaning": "윤택할 윤",
    "strokes": 16,
    "resource_element": "水",
    "radical": "水",
    "is_name_usable": true,
    "is_common": true,
    "meaning_tags": ["water", "abundant", "positive"],
    "frequency_score": 78
  }
]
```

---

## 파생 필드 계산

### 발음오행

`hangul`의 첫 초성을 기준으로 계산한다. 중성은 `vowel_element` 같은 파생 필드로 보조 저장할 수 있다.

| 초성 | 오행 |
|------|------|
| ㄱ ㄲ ㅋ | 木 |
| ㄴ ㄷ ㄸ ㄹ ㅌ | 火 |
| ㅇ ㅎ | 土 |
| ㅅ ㅆ ㅈ ㅉ ㅊ | 金 |
| ㅁ ㅂ ㅃ ㅍ | 水 |

| 중성 | 보조 오행 |
|------|-----------|
| ㅏ ㅐ ㅑ ㅒ | 木 |
| ㅓ ㅔ ㅕ ㅖ | 火 |
| ㅗ ㅘ ㅙ ㅚ ㅛ | 土 |
| ㅡ ㅢ ㅣ | 金 |
| ㅜ ㅝ ㅞ ㅟ ㅠ | 水 |

### 음양

| 조건 | 값 |
|------|-----|
| `strokes % 2 == 1` | `yang` |
| `strokes % 2 == 0` | `yin` |

---

## 인덱스

| 이름 | 컬럼 | 목적 |
|------|------|------|
| `idx_hanja_character` | `character` | 한자 직접 조회 |
| `idx_hanja_hangul` | `hangul` | 음 기반 후보 검색 |
| `idx_hanja_resource_element` | `resource_element` | 용신 필터 |
| `idx_hanja_strokes` | `strokes` | 수리사격 계산 |
| `idx_hanja_name_usable` | `is_name_usable` | 인명용 필터 |

---

## 검수 규칙

| 규칙 | 실패 처리 |
|------|-----------|
| 인명용 한자는 최소 하나의 음을 가진다 | 시드 에러 |
| `strokes`는 1 이상이다 | 시드 에러 |
| 자원오행이 비어 있으면 안 된다 | 시드 에러 |
| 부정 태그 한자는 기본 후보에서 제외된다 | 런타임 필터 |
| 대표 음은 한자당 하나만 둔다 | 시드 에러 |

---

## MVP 결정 사항

| 항목 | 결정 |
|------|------|
| 저장소 | SQLite 우선, JSON 시드 허용 |
| 한자 범위 | 인명용 한자 |
| 획수 체계 | 단일 기준 채택 전까지 TBD |
| 자원오행 | 수동 검수값 우선 |
| 다중 음 | 별도 readings 테이블 |
