-- The leaderboards. Safe to run again: nothing is entered twice.
CREATE TABLE IF NOT EXISTS records (id INTEGER PRIMARY KEY, rid TEXT NOT NULL UNIQUE, board TEXT NOT NULL, player INTEGER, name TEXT NOT NULL, val REAL NOT NULL, car TEXT NOT NULL DEFAULT '', made INTEGER NOT NULL);
CREATE INDEX IF NOT EXISTS records_board ON records (board, val);
-- Reactions written down by hand before the game kept them.
WITH h(rid, name, val) AS (VALUES ('hand-01','Mo-ADMIN',0.002),('hand-02','Mo-ADMIN',0.010),('hand-03','Mo-ADMIN',0.012),('hand-04','Mo-ADMIN',0.015),('hand-05','Mo-ADMIN',0.021),
  ('hand-06','Mo-ADMIN',0.026),('hand-07','Mo-ADMIN',0.027),('hand-08','Mohiey',0.027),('hand-09','Mohiey',0.032),('hand-10','Mo-ADMIN',0.034))
INSERT OR IGNORE INTO records (rid, board, player, name, val, car, made) SELECT h.rid, 'react', p.id, h.name, h.val, CASE h.name WHEN 'Mohiey' THEN 'trackhawk' ELSE 'x5m' END, 1798750000 FROM h LEFT JOIN players p ON p.key = lower(h.name);
