PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS metadata (
  key TEXT PRIMARY KEY,
  value TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS heavenly_stems (
  stem TEXT PRIMARY KEY,
  cycle_index INTEGER NOT NULL UNIQUE CHECK (cycle_index BETWEEN 1 AND 10),
  element TEXT NOT NULL CHECK (element IN ('木', '火', '土', '金', '水')),
  yin_yang TEXT NOT NULL CHECK (yin_yang IN ('yang', 'yin')),
  hangul TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS earthly_branches (
  branch TEXT PRIMARY KEY,
  cycle_index INTEGER NOT NULL UNIQUE CHECK (cycle_index BETWEEN 1 AND 12),
  element TEXT NOT NULL CHECK (element IN ('木', '火', '土', '金', '水')),
  yin_yang TEXT NOT NULL CHECK (yin_yang IN ('yang', 'yin')),
  hangul TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS hidden_stems (
  branch TEXT NOT NULL REFERENCES earthly_branches(branch),
  stem TEXT NOT NULL REFERENCES heavenly_stems(stem),
  role TEXT NOT NULL CHECK (role IN ('early', 'middle', 'main')),
  weight INTEGER NOT NULL CHECK (weight > 0),
  PRIMARY KEY (branch, role)
);

CREATE TABLE IF NOT EXISTS element_relations (
  source_element TEXT NOT NULL CHECK (source_element IN ('木', '火', '土', '金', '水')),
  target_element TEXT NOT NULL CHECK (target_element IN ('木', '火', '土', '金', '水')),
  relation TEXT NOT NULL CHECK (relation IN ('same', 'generates', 'generated_by', 'controls', 'controlled_by')),
  score INTEGER NOT NULL,
  PRIMARY KEY (source_element, target_element)
);

CREATE TABLE IF NOT EXISTS sexagenary_cycle (
  cycle_index INTEGER PRIMARY KEY CHECK (cycle_index BETWEEN 1 AND 60),
  stem TEXT NOT NULL REFERENCES heavenly_stems(stem),
  branch TEXT NOT NULL REFERENCES earthly_branches(branch),
  label TEXT NOT NULL UNIQUE
);

CREATE TABLE IF NOT EXISTS solar_terms (
  id INTEGER PRIMARY KEY,
  year INTEGER NOT NULL CHECK (year BETWEEN 1900 AND 2100),
  term_name TEXT NOT NULL,
  term_index INTEGER NOT NULL CHECK (term_index BETWEEN 1 AND 24),
  is_month_boundary INTEGER NOT NULL CHECK (is_month_boundary IN (0, 1)),
  datetime_kst TEXT NOT NULL,
  source TEXT NOT NULL,
  UNIQUE (year, term_index)
);

CREATE TABLE IF NOT EXISTS lunar_calendar (
  solar_date TEXT PRIMARY KEY,
  lunar_year INTEGER NOT NULL,
  lunar_month INTEGER NOT NULL CHECK (lunar_month BETWEEN 1 AND 12),
  lunar_day INTEGER NOT NULL CHECK (lunar_day BETWEEN 1 AND 30),
  is_leap_month INTEGER NOT NULL CHECK (is_leap_month IN (0, 1)),
  ganji_year TEXT,
  ganji_month TEXT,
  ganji_day TEXT,
  source TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS family_names (
  id INTEGER PRIMARY KEY,
  hangul TEXT NOT NULL,
  hanja TEXT NOT NULL,
  strokes INTEGER NOT NULL CHECK (strokes > 0),
  sound_element TEXT NOT NULL CHECK (sound_element IN ('木', '火', '土', '金', '水')),
  frequency_rank INTEGER,
  source TEXT NOT NULL,
  UNIQUE (hangul, hanja)
);

CREATE TABLE IF NOT EXISTS hanja_characters (
  id INTEGER PRIMARY KEY,
  character TEXT NOT NULL UNIQUE,
  primary_hangul TEXT NOT NULL,
  meaning TEXT NOT NULL,
  strokes INTEGER NOT NULL CHECK (strokes > 0),
  stroke_source TEXT NOT NULL,
  stroke_override INTEGER CHECK (stroke_override IS NULL OR stroke_override > 0),
  resource_element TEXT NOT NULL CHECK (resource_element IN ('木', '火', '土', '金', '水')),
  resource_confidence INTEGER NOT NULL CHECK (resource_confidence BETWEEN 0 AND 100),
  basis_type TEXT NOT NULL CHECK (basis_type IN ('radical', 'meaning', 'manual', 'mixed')),
  basis_text TEXT NOT NULL,
  review_status TEXT NOT NULL CHECK (review_status IN ('pending', 'reviewed', 'rejected')),
  radical TEXT,
  radical_element TEXT CHECK (radical_element IS NULL OR radical_element IN ('木', '火', '土', '金', '水')),
  is_name_usable INTEGER NOT NULL CHECK (is_name_usable IN (0, 1)),
  is_common INTEGER NOT NULL DEFAULT 0 CHECK (is_common IN (0, 1)),
  meaning_tags TEXT NOT NULL DEFAULT '[]',
  frequency_score INTEGER CHECK (frequency_score IS NULL OR frequency_score BETWEEN 0 AND 100),
  source TEXT NOT NULL,
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS hanja_readings (
  id INTEGER PRIMARY KEY,
  hanja_id INTEGER NOT NULL REFERENCES hanja_characters(id) ON DELETE CASCADE,
  hangul TEXT NOT NULL,
  is_primary INTEGER NOT NULL CHECK (is_primary IN (0, 1)),
  sound_element TEXT NOT NULL CHECK (sound_element IN ('木', '火', '土', '金', '水')),
  vowel_element TEXT CHECK (vowel_element IS NULL OR vowel_element IN ('木', '火', '土', '金', '水')),
  source TEXT NOT NULL,
  UNIQUE (hanja_id, hangul)
);

CREATE UNIQUE INDEX IF NOT EXISTS ux_hanja_readings_primary
ON hanja_readings(hanja_id)
WHERE is_primary = 1;

CREATE TABLE IF NOT EXISTS suri_81 (
  number INTEGER PRIMARY KEY CHECK (number BETWEEN 1 AND 81),
  grade TEXT NOT NULL CHECK (grade IN ('大吉', '吉', '半吉', '半凶', '凶', '大凶')),
  keywords_json TEXT NOT NULL,
  score INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS candidate_filter_rules (
  key TEXT PRIMARY KEY,
  value_json TEXT NOT NULL,
  description TEXT NOT NULL,
  source TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_solar_terms_boundary
ON solar_terms(year, is_month_boundary, datetime_kst);

CREATE INDEX IF NOT EXISTS idx_lunar_calendar_lunar
ON lunar_calendar(lunar_year, lunar_month, lunar_day, is_leap_month);

CREATE INDEX IF NOT EXISTS idx_hanja_character
ON hanja_characters(character);

CREATE INDEX IF NOT EXISTS idx_hanja_primary_hangul
ON hanja_characters(primary_hangul);

CREATE INDEX IF NOT EXISTS idx_hanja_resource_element
ON hanja_characters(resource_element);

CREATE INDEX IF NOT EXISTS idx_hanja_strokes
ON hanja_characters(strokes);

CREATE INDEX IF NOT EXISTS idx_hanja_name_usable
ON hanja_characters(is_name_usable);

CREATE INDEX IF NOT EXISTS idx_hanja_filter
ON hanja_characters(is_name_usable, resource_element, strokes, is_common);

CREATE INDEX IF NOT EXISTS idx_hanja_readings_lookup
ON hanja_readings(hangul, sound_element, vowel_element);

CREATE INDEX IF NOT EXISTS idx_family_names_lookup
ON family_names(hangul, hanja);
