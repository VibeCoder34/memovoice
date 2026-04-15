-- 0001_initial.sql
-- Initial schema (safe to run once on a fresh project).

-- voice_notes table
CREATE TABLE IF NOT EXISTS voice_notes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  transcript TEXT NOT NULL DEFAULT '',
  summary VARCHAR(255) NOT NULL DEFAULT '',
  category VARCHAR(50) NOT NULL DEFAULT 'PERSONAL',
  tags TEXT[] DEFAULT '{}',
  full_text TEXT,
  folder_path VARCHAR(500) DEFAULT 'Uncategorized',
  audio_url VARCHAR(500),
  is_favorite BOOLEAN DEFAULT FALSE,
  audio_duration_seconds INTEGER DEFAULT 0,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_voice_notes_user_id ON voice_notes(user_id);
CREATE INDEX IF NOT EXISTS idx_voice_notes_category ON voice_notes(category);
CREATE INDEX IF NOT EXISTS idx_voice_notes_created_at ON voice_notes(created_at DESC);

-- smart_actions table (base columns)
CREATE TABLE IF NOT EXISTS smart_actions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  note_id UUID NOT NULL REFERENCES voice_notes(id) ON DELETE CASCADE,
  action_type VARCHAR(50) NOT NULL,
  action_date DATE,
  action_time TIME,
  action_title VARCHAR(255),
  action_level VARCHAR(20),
  recipient VARCHAR(255),
  platform VARCHAR(50),
  days_before INTEGER,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_smart_actions_note_id ON smart_actions(note_id);

-- folders table
CREATE TABLE IF NOT EXISTS folders (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  name VARCHAR(255) NOT NULL,
  parent_path VARCHAR(500) DEFAULT '',
  created_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(user_id, name, parent_path)
);

CREATE INDEX IF NOT EXISTS idx_folders_user_id ON folders(user_id);

-- RLS
ALTER TABLE voice_notes ENABLE ROW LEVEL SECURITY;
ALTER TABLE smart_actions ENABLE ROW LEVEL SECURITY;
ALTER TABLE folders ENABLE ROW LEVEL SECURITY;

-- Policies (drop-if-exists to avoid "already exists" on re-run)
DROP POLICY IF EXISTS "Users can manage their own notes" ON voice_notes;
DROP POLICY IF EXISTS "Users can manage their own actions" ON smart_actions;
DROP POLICY IF EXISTS "Users can manage their own folders" ON folders;

CREATE POLICY "Users can manage their own notes" ON voice_notes
  FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Users can manage their own actions" ON smart_actions
  FOR ALL USING (
    note_id IN (SELECT id FROM voice_notes WHERE user_id = auth.uid())
  );

CREATE POLICY "Users can manage their own folders" ON folders
  FOR ALL USING (auth.uid() = user_id);
