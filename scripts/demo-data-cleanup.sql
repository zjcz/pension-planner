-- ---------------------------------------------------------------------------
-- Pension Planner - remove demo data
--
-- Removes the two demo users created by demo-data.sql and every row that
-- belongs to them. From the project root:
--
--   python3 -c "import sqlite3,pathlib; c=sqlite3.connect('data/pension.db'); c.executescript(pathlib.Path('scripts/demo-data-cleanup.sql').read_text()); c.close()"
--
-- or, if the sqlite3 CLI is installed:
--
--   sqlite3 data/pension.db < scripts/demo-data-cleanup.sql
-- ---------------------------------------------------------------------------

PRAGMA foreign_keys = ON;

BEGIN;

DELETE FROM pension_statement_audit
 WHERE pensionId IN (
     SELECT pensionId FROM pension
      WHERE userId IN (SELECT userId FROM users WHERE username IN ('alice', 'bob'))
 );

DELETE FROM pension_tag
 WHERE pensionId IN (
     SELECT pensionId FROM pension
      WHERE userId IN (SELECT userId FROM users WHERE username IN ('alice', 'bob'))
 );

DELETE FROM other_income_tag
 WHERE otherIncomeId IN (
     SELECT id FROM other_income
      WHERE userId IN (SELECT userId FROM users WHERE username IN ('alice', 'bob'))
 );

DELETE FROM pension_statement
 WHERE pensionId IN (
     SELECT pensionId FROM pension
      WHERE userId IN (SELECT userId FROM users WHERE username IN ('alice', 'bob'))
 );

DELETE FROM pension
 WHERE userId IN (SELECT userId FROM users WHERE username IN ('alice', 'bob'));

DELETE FROM state_pension
 WHERE userId IN (SELECT userId FROM users WHERE username IN ('alice', 'bob'));

DELETE FROM other_income
 WHERE userId IN (SELECT userId FROM users WHERE username IN ('alice', 'bob'));

DELETE FROM tag
 WHERE userId IN (SELECT userId FROM users WHERE username IN ('alice', 'bob'));

DELETE FROM pension_audit
 WHERE userId IN (SELECT userId FROM users WHERE username IN ('alice', 'bob'));

DELETE FROM state_pension_audit
 WHERE userId IN (SELECT userId FROM users WHERE username IN ('alice', 'bob'));

DELETE FROM other_income_audit
 WHERE userId IN (SELECT userId FROM users WHERE username IN ('alice', 'bob'));

DELETE FROM user_settings
 WHERE userId IN (SELECT userId FROM users WHERE username IN ('alice', 'bob'));

DELETE FROM users
 WHERE username IN ('alice', 'bob');

COMMIT;
