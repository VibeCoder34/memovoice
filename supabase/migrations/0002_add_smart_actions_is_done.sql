-- 0002_add_smart_actions_is_done.sql
-- Migration: track todo completion state in smart_actions.
-- Assumes 0001_initial.sql has already been applied.

ALTER TABLE smart_actions
  ADD COLUMN IF NOT EXISTS is_done BOOLEAN DEFAULT FALSE;
