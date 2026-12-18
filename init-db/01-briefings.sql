CREATE TABLE IF NOT EXISTS hkex_briefings (
  id SERIAL PRIMARY KEY,
  report_date DATE NOT NULL,
  report_datetime TEXT NOT NULL,
  trigger_source TEXT NOT NULL,
  session_id TEXT,
  announcement_count INTEGER NOT NULL DEFAULT 0,
  user_query TEXT,
  briefing_markdown TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_hkex_briefings_report_date
  ON hkex_briefings (report_date DESC, created_at DESC);
