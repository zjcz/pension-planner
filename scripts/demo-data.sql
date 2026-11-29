-- ---------------------------------------------------------------------------
-- Pension Planner - demo data
--
-- Creates two demo users, both with the password: pension!
--
--   alice / pension!
--   bob   / pension!
--
-- Run against the SQLite database used by the backend. From the project root:
--
--   python3 -c "import sqlite3,pathlib; c=sqlite3.connect('data/pension.db'); c.executescript(pathlib.Path('scripts/demo-data.sql').read_text()); c.close()"
--
-- or, if the sqlite3 CLI is installed:
--
--   sqlite3 data/pension.db < scripts/demo-data.sql
--
-- Make sure no other tool (e.g. DB Browser for SQLite) has an open write
-- transaction on the database, otherwise the insert will fail with
-- "database is locked".
--
-- The script is safe to re-run: any existing demo users and all of their
-- related rows are removed before the new data is inserted.
--
-- Date columns (LocalDate) are stored by the application as epoch
-- milliseconds. 12:00 is used instead of midnight so that daylight-saving
-- changes can never move a value onto the previous/next day. The 'utc'
-- modifier converts the local wall-clock time to UTC, matching how the
-- application writes and reads dates.
-- ---------------------------------------------------------------------------

PRAGMA foreign_keys = ON;

BEGIN;

-- ---------------------------------------------------------------------------
-- Remove previous demo data (idempotent re-run)
-- ---------------------------------------------------------------------------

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

-- ---------------------------------------------------------------------------
-- Users (password for both: pension!)
-- ---------------------------------------------------------------------------

INSERT INTO users (username, passwordHash, createdAt) VALUES
    ('alice',
     '$2a$10$zi3Q41O4cATNrUsmTFzr9efwH5TKUYS6btkrwJxaj6WQS5/9NyVp6',
     CAST(strftime('%s', '2026-01-15 09:00:00', 'utc') AS INTEGER) * 1000),
    ('bob',
     '$2a$10$vcyyP6sCq9.yAyPtiFJzeuU58JSrBH1S0/yIox124uRA2SUwkSUyi',
     CAST(strftime('%s', '2026-02-20 14:30:00', 'utc') AS INTEGER) * 1000);

-- ---------------------------------------------------------------------------
-- User settings
-- ---------------------------------------------------------------------------

INSERT INTO user_settings (userId, targetIncome, retirementDate, auditEnabled)
SELECT userId, 38000,
       CAST(strftime('%s', '2040-06-01 12:00:00', 'utc') AS INTEGER) * 1000,
       1
  FROM users
 WHERE username = 'alice';

INSERT INTO user_settings (userId, targetIncome, retirementDate, auditEnabled)
SELECT userId, 26000,
       CAST(strftime('%s', '2045-09-01 12:00:00', 'utc') AS INTEGER) * 1000,
       1
  FROM users
 WHERE username = 'bob';

-- ---------------------------------------------------------------------------
-- Tags
-- ---------------------------------------------------------------------------

INSERT INTO tag (userId, name)
SELECT userId, 'Workplace' FROM users WHERE username = 'alice';
INSERT INTO tag (userId, name)
SELECT userId, 'SIPP' FROM users WHERE username = 'alice';
INSERT INTO tag (userId, name)
SELECT userId, 'Final Salary' FROM users WHERE username = 'alice';
INSERT INTO tag (userId, name)
SELECT userId, 'Rental' FROM users WHERE username = 'alice';
INSERT INTO tag (userId, name)
SELECT userId, 'Consulting' FROM users WHERE username = 'alice';

INSERT INTO tag (userId, name)
SELECT userId, 'Workplace' FROM users WHERE username = 'bob';
INSERT INTO tag (userId, name)
SELECT userId, 'SIPP' FROM users WHERE username = 'bob';
INSERT INTO tag (userId, name)
SELECT userId, 'Public Sector' FROM users WHERE username = 'bob';
INSERT INTO tag (userId, name)
SELECT userId, 'Dividends' FROM users WHERE username = 'bob';
INSERT INTO tag (userId, name)
SELECT userId, 'Consulting' FROM users WHERE username = 'bob';

-- ===========================================================================
-- ALICE
-- ===========================================================================

-- ---------------------------------------------------------------------------
-- Pensions
-- ---------------------------------------------------------------------------

-- Aviva workplace pension
INSERT INTO pension
    (userId, name, maturityDate, notes, status, statusDate, color,
     providerName, policyNumber, workplaceName)
SELECT userId,
       'Aviva Workplace Pension',
       CAST(strftime('%s', '2040-06-01 12:00:00', 'utc') AS INTEGER) * 1000,
       'Workplace pension with Northwind Analytics. Salary sacrifice 5% employee plus 3% employer contribution.',
       'ACTIVE',
       CAST(strftime('%s', '2024-04-01 12:00:00', 'utc') AS INTEGER) * 1000,
       '#2E86DE',
       'Aviva',
       'AV-8842-119',
       'Northwind Analytics Ltd'
  FROM users
 WHERE username = 'alice';

-- Scottish Widows SIPP
INSERT INTO pension
    (userId, name, maturityDate, notes, status, statusDate, color,
     providerName, policyNumber, workplaceName)
SELECT userId,
       'Scottish Widows SIPP',
       CAST(strftime('%s', '2040-06-01 12:00:00', 'utc') AS INTEGER) * 1000,
       'Self-invested personal pension invested in a global equity tracker. Platform fee approximately 0.35%.',
       'ACTIVE',
       CAST(strftime('%s', '2022-06-15 12:00:00', 'utc') AS INTEGER) * 1000,
       '#10AC84',
       'Scottish Widows',
       'SW-SIPP-4471',
       NULL
  FROM users
 WHERE username = 'alice';

-- BT final salary scheme (closed to future accrual)
INSERT INTO pension
    (userId, name, maturityDate, notes, status, statusDate, color,
     providerName, policyNumber, workplaceName)
SELECT userId,
       'BT Final Salary Scheme',
       CAST(strftime('%s', '2038-09-01 12:00:00', 'utc') AS INTEGER) * 1000,
       'Deferred final salary pension from BT. Closed to future accrual in 2023.',
       'CLOSED',
       CAST(strftime('%s', '2023-03-31 12:00:00', 'utc') AS INTEGER) * 1000,
       '#9E9E9E',
       'BT Pension Scheme',
       'BT-FS-2231987',
       'BT Group'
  FROM users
 WHERE username = 'alice';

-- ---------------------------------------------------------------------------
-- Pension statements
-- ---------------------------------------------------------------------------

-- Aviva statements
INSERT INTO pension_statement
    (pensionId, statementDate, planValue, projectedAnnualAmount,
     yearlyCharges, transferValue, amountPaidIn, statementNotes)
SELECT p.pensionId,
       CAST(strftime('%s', '2021-03-31 12:00:00', 'utc') AS INTEGER) * 1000,
       42000, 5200, 310, 48000, 6000, 'Annual statement 2021'
  FROM pension p JOIN users u ON u.userId = p.userId
 WHERE u.username = 'alice' AND p.name = 'Aviva Workplace Pension';

INSERT INTO pension_statement
    (pensionId, statementDate, planValue, projectedAnnualAmount,
     yearlyCharges, transferValue, amountPaidIn, statementNotes)
SELECT p.pensionId,
       CAST(strftime('%s', '2022-03-31 12:00:00', 'utc') AS INTEGER) * 1000,
       51000, 5900, 300, 56000, 6600, 'Annual statement 2022'
  FROM pension p JOIN users u ON u.userId = p.userId
 WHERE u.username = 'alice' AND p.name = 'Aviva Workplace Pension';

INSERT INTO pension_statement
    (pensionId, statementDate, planValue, projectedAnnualAmount,
     yearlyCharges, transferValue, amountPaidIn, statementNotes)
SELECT p.pensionId,
       CAST(strftime('%s', '2023-03-31 12:00:00', 'utc') AS INTEGER) * 1000,
       61500, 6800, 290, 64000, 7200, 'Annual statement 2023'
  FROM pension p JOIN users u ON u.userId = p.userId
 WHERE u.username = 'alice' AND p.name = 'Aviva Workplace Pension';

INSERT INTO pension_statement
    (pensionId, statementDate, planValue, projectedAnnualAmount,
     yearlyCharges, transferValue, amountPaidIn, statementNotes)
SELECT p.pensionId,
       CAST(strftime('%s', '2024-03-31 12:00:00', 'utc') AS INTEGER) * 1000,
       69900, 7800, 285, 73000, 7800, 'Annual statement 2024'
  FROM pension p JOIN users u ON u.userId = p.userId
 WHERE u.username = 'alice' AND p.name = 'Aviva Workplace Pension';

INSERT INTO pension_statement
    (pensionId, statementDate, planValue, projectedAnnualAmount,
     yearlyCharges, transferValue, amountPaidIn, statementNotes)
SELECT p.pensionId,
       CAST(strftime('%s', '2025-03-31 12:00:00', 'utc') AS INTEGER) * 1000,
       78500, 8900, 280, 82000, 8400, 'Annual statement 2025'
  FROM pension p JOIN users u ON u.userId = p.userId
 WHERE u.username = 'alice' AND p.name = 'Aviva Workplace Pension';

-- Scottish Widows SIPP statements
INSERT INTO pension_statement
    (pensionId, statementDate, planValue, projectedAnnualAmount,
     yearlyCharges, transferValue, amountPaidIn, statementNotes)
SELECT p.pensionId,
       CAST(strftime('%s', '2022-06-30 12:00:00', 'utc') AS INTEGER) * 1000,
       88000, 4800, 308, 88000, 12000, 'SIPP opened with a transferred pot'
  FROM pension p JOIN users u ON u.userId = p.userId
 WHERE u.username = 'alice' AND p.name = 'Scottish Widows SIPP';

INSERT INTO pension_statement
    (pensionId, statementDate, planValue, projectedAnnualAmount,
     yearlyCharges, transferValue, amountPaidIn, statementNotes)
SELECT p.pensionId,
       CAST(strftime('%s', '2023-06-30 12:00:00', 'utc') AS INTEGER) * 1000,
       101500, 5600, 355, 101500, 9000, 'Annual statement 2023'
  FROM pension p JOIN users u ON u.userId = p.userId
 WHERE u.username = 'alice' AND p.name = 'Scottish Widows SIPP';

INSERT INTO pension_statement
    (pensionId, statementDate, planValue, projectedAnnualAmount,
     yearlyCharges, transferValue, amountPaidIn, statementNotes)
SELECT p.pensionId,
       CAST(strftime('%s', '2024-06-30 12:00:00', 'utc') AS INTEGER) * 1000,
       114200, 6400, 360, 114200, 9600, 'Annual statement 2024'
  FROM pension p JOIN users u ON u.userId = p.userId
 WHERE u.username = 'alice' AND p.name = 'Scottish Widows SIPP';

INSERT INTO pension_statement
    (pensionId, statementDate, planValue, projectedAnnualAmount,
     yearlyCharges, transferValue, amountPaidIn, statementNotes)
SELECT p.pensionId,
       CAST(strftime('%s', '2025-06-30 12:00:00', 'utc') AS INTEGER) * 1000,
       126400, 7200, 372, 126400, 10000, 'Annual statement 2025'
  FROM pension p JOIN users u ON u.userId = p.userId
 WHERE u.username = 'alice' AND p.name = 'Scottish Widows SIPP';

-- BT final salary statements
INSERT INTO pension_statement
    (pensionId, statementDate, planValue, projectedAnnualAmount,
     yearlyCharges, transferValue, amountPaidIn, statementNotes)
SELECT p.pensionId,
       CAST(strftime('%s', '2022-04-05 12:00:00', 'utc') AS INTEGER) * 1000,
       198000, 9200, 0, 198000, NULL, 'Deferred benefit statement'
  FROM pension p JOIN users u ON u.userId = p.userId
 WHERE u.username = 'alice' AND p.name = 'BT Final Salary Scheme';

INSERT INTO pension_statement
    (pensionId, statementDate, planValue, projectedAnnualAmount,
     yearlyCharges, transferValue, amountPaidIn, statementNotes)
SELECT p.pensionId,
       CAST(strftime('%s', '2023-04-05 12:00:00', 'utc') AS INTEGER) * 1000,
       210000, 9500, 0, 210000, NULL, 'Final statement before the scheme closed'
  FROM pension p JOIN users u ON u.userId = p.userId
 WHERE u.username = 'alice' AND p.name = 'BT Final Salary Scheme';

-- ---------------------------------------------------------------------------
-- State pension
-- ---------------------------------------------------------------------------

INSERT INTO state_pension (userId, name, yearlyAmount, takesEffectYear, notes)
SELECT userId,
       'State Pension',
       11502,
       2040,
       'Forecast based on 35 qualifying years. Assumes the triple lock continues from 2026.'
  FROM users
 WHERE username = 'alice';

-- ---------------------------------------------------------------------------
-- Other income
-- ---------------------------------------------------------------------------

INSERT INTO other_income (userId, name, annualAmount, notes)
SELECT userId,
       'Rental income',
       9600,
       'One-bedroom flat in Leeds, net of letting agent fees and maintenance.'
  FROM users
 WHERE username = 'alice';

INSERT INTO other_income (userId, name, annualAmount, notes)
SELECT userId,
       'Freelance consulting',
       6000,
       'Approximately one day per month at £500 per day.'
  FROM users
 WHERE username = 'alice';

-- ---------------------------------------------------------------------------
-- Tag links
-- ---------------------------------------------------------------------------

INSERT INTO pension_tag (pensionId, tagId)
SELECT p.pensionId, t.id
  FROM pension p
  JOIN users u ON u.userId = p.userId
  JOIN tag t ON t.userId = u.userId AND t.name = 'Workplace'
 WHERE u.username = 'alice' AND p.name = 'Aviva Workplace Pension';

INSERT INTO pension_tag (pensionId, tagId)
SELECT p.pensionId, t.id
  FROM pension p
  JOIN users u ON u.userId = p.userId
  JOIN tag t ON t.userId = u.userId AND t.name = 'SIPP'
 WHERE u.username = 'alice' AND p.name = 'Scottish Widows SIPP';

INSERT INTO pension_tag (pensionId, tagId)
SELECT p.pensionId, t.id
  FROM pension p
  JOIN users u ON u.userId = p.userId
  JOIN tag t ON t.userId = u.userId AND t.name = 'Final Salary'
 WHERE u.username = 'alice' AND p.name = 'BT Final Salary Scheme';

INSERT INTO other_income_tag (otherIncomeId, tagId)
SELECT oi.id, t.id
  FROM other_income oi
  JOIN users u ON u.userId = oi.userId
  JOIN tag t ON t.userId = u.userId AND t.name = 'Rental'
 WHERE u.username = 'alice' AND oi.name = 'Rental income';

INSERT INTO other_income_tag (otherIncomeId, tagId)
SELECT oi.id, t.id
  FROM other_income oi
  JOIN users u ON u.userId = oi.userId
  JOIN tag t ON t.userId = u.userId AND t.name = 'Consulting'
 WHERE u.username = 'alice' AND oi.name = 'Freelance consulting';

-- ===========================================================================
-- BOB
-- ===========================================================================

-- ---------------------------------------------------------------------------
-- Pensions
-- ---------------------------------------------------------------------------

-- Nest workplace pension
INSERT INTO pension
    (userId, name, maturityDate, notes, status, statusDate, color,
     providerName, policyNumber, workplaceName)
SELECT userId,
       'Nest Workplace Pension',
       CAST(strftime('%s', '2045-09-01 12:00:00', 'utc') AS INTEGER) * 1000,
       'Auto-enrolment pension with Brightwave Ltd. 5% employee and 3% employer contribution.',
       'ACTIVE',
       CAST(strftime('%s', '2019-09-01 12:00:00', 'utc') AS INTEGER) * 1000,
       '#8E44AD',
       'Nest',
       'NEST-009-228331',
       'Brightwave Ltd'
  FROM users
 WHERE username = 'bob';

-- Vanguard SIPP
INSERT INTO pension
    (userId, name, maturityDate, notes, status, statusDate, color,
     providerName, policyNumber, workplaceName)
SELECT userId,
       'Vanguard SIPP',
       CAST(strftime('%s', '2045-09-01 12:00:00', 'utc') AS INTEGER) * 1000,
       'Low-cost global index funds with a £250 monthly contribution.',
       'ACTIVE',
       CAST(strftime('%s', '2021-01-20 12:00:00', 'utc') AS INTEGER) * 1000,
       '#E67E22',
       'Vanguard',
       'VG-SIPP-991204',
       NULL
  FROM users
 WHERE username = 'bob';

-- NHS pension
INSERT INTO pension
    (userId, name, maturityDate, notes, status, statusDate, color,
     providerName, policyNumber, workplaceName)
SELECT userId,
       'NHS Pension (2015 Scheme)',
       CAST(strftime('%s', '2045-09-01 12:00:00', 'utc') AS INTEGER) * 1000,
       'Career average revalued earnings scheme. Member of the 2015 scheme since 2015.',
       'ACTIVE',
       CAST(strftime('%s', '2015-04-01 12:00:00', 'utc') AS INTEGER) * 1000,
       '#16A085',
       'NHS Business Services Authority',
       'NHS-2015-773421',
       'St Thomas'' Hospital'
  FROM users
 WHERE username = 'bob';

-- ---------------------------------------------------------------------------
-- Pension statements
-- ---------------------------------------------------------------------------

-- Nest statements
INSERT INTO pension_statement
    (pensionId, statementDate, planValue, projectedAnnualAmount,
     yearlyCharges, transferValue, amountPaidIn, statementNotes)
SELECT p.pensionId,
       CAST(strftime('%s', '2021-09-30 12:00:00', 'utc') AS INTEGER) * 1000,
       18500, 2100, 55, 18500, 3000, 'Annual statement 2021'
  FROM pension p JOIN users u ON u.userId = p.userId
 WHERE u.username = 'bob' AND p.name = 'Nest Workplace Pension';

INSERT INTO pension_statement
    (pensionId, statementDate, planValue, projectedAnnualAmount,
     yearlyCharges, transferValue, amountPaidIn, statementNotes)
SELECT p.pensionId,
       CAST(strftime('%s', '2022-09-30 12:00:00', 'utc') AS INTEGER) * 1000,
       23700, 2700, 59, 23700, 3600, 'Annual statement 2022'
  FROM pension p JOIN users u ON u.userId = p.userId
 WHERE u.username = 'bob' AND p.name = 'Nest Workplace Pension';

INSERT INTO pension_statement
    (pensionId, statementDate, planValue, projectedAnnualAmount,
     yearlyCharges, transferValue, amountPaidIn, statementNotes)
SELECT p.pensionId,
       CAST(strftime('%s', '2023-09-30 12:00:00', 'utc') AS INTEGER) * 1000,
       30100, 3400, 63, 30100, 4200, 'Annual statement 2023'
  FROM pension p JOIN users u ON u.userId = p.userId
 WHERE u.username = 'bob' AND p.name = 'Nest Workplace Pension';

INSERT INTO pension_statement
    (pensionId, statementDate, planValue, projectedAnnualAmount,
     yearlyCharges, transferValue, amountPaidIn, statementNotes)
SELECT p.pensionId,
       CAST(strftime('%s', '2024-09-30 12:00:00', 'utc') AS INTEGER) * 1000,
       37800, 4200, 68, 37800, 4800, 'Annual statement 2024'
  FROM pension p JOIN users u ON u.userId = p.userId
 WHERE u.username = 'bob' AND p.name = 'Nest Workplace Pension';

INSERT INTO pension_statement
    (pensionId, statementDate, planValue, projectedAnnualAmount,
     yearlyCharges, transferValue, amountPaidIn, statementNotes)
SELECT p.pensionId,
       CAST(strftime('%s', '2025-09-30 12:00:00', 'utc') AS INTEGER) * 1000,
       46500, 5100, 72, 46500, 5400, 'Annual statement 2025'
  FROM pension p JOIN users u ON u.userId = p.userId
 WHERE u.username = 'bob' AND p.name = 'Nest Workplace Pension';

-- Vanguard statements
INSERT INTO pension_statement
    (pensionId, statementDate, planValue, projectedAnnualAmount,
     yearlyCharges, transferValue, amountPaidIn, statementNotes)
SELECT p.pensionId,
       CAST(strftime('%s', '2022-01-31 12:00:00', 'utc') AS INTEGER) * 1000,
       12000, 700, 18, 12000, 3000, 'First annual statement'
  FROM pension p JOIN users u ON u.userId = p.userId
 WHERE u.username = 'bob' AND p.name = 'Vanguard SIPP';

INSERT INTO pension_statement
    (pensionId, statementDate, planValue, projectedAnnualAmount,
     yearlyCharges, transferValue, amountPaidIn, statementNotes)
SELECT p.pensionId,
       CAST(strftime('%s', '2023-01-31 12:00:00', 'utc') AS INTEGER) * 1000,
       19800, 1100, 25, 19800, 6000, 'Annual statement 2023'
  FROM pension p JOIN users u ON u.userId = p.userId
 WHERE u.username = 'bob' AND p.name = 'Vanguard SIPP';

INSERT INTO pension_statement
    (pensionId, statementDate, planValue, projectedAnnualAmount,
     yearlyCharges, transferValue, amountPaidIn, statementNotes)
SELECT p.pensionId,
       CAST(strftime('%s', '2024-01-31 12:00:00', 'utc') AS INTEGER) * 1000,
       28900, 1600, 34, 28900, 9000, 'Annual statement 2024'
  FROM pension p JOIN users u ON u.userId = p.userId
 WHERE u.username = 'bob' AND p.name = 'Vanguard SIPP';

INSERT INTO pension_statement
    (pensionId, statementDate, planValue, projectedAnnualAmount,
     yearlyCharges, transferValue, amountPaidIn, statementNotes)
SELECT p.pensionId,
       CAST(strftime('%s', '2025-01-31 12:00:00', 'utc') AS INTEGER) * 1000,
       39200, 2200, 45, 39200, 12000, 'Annual statement 2025'
  FROM pension p JOIN users u ON u.userId = p.userId
 WHERE u.username = 'bob' AND p.name = 'Vanguard SIPP';

-- NHS statements
INSERT INTO pension_statement
    (pensionId, statementDate, planValue, projectedAnnualAmount,
     yearlyCharges, transferValue, amountPaidIn, statementNotes)
SELECT p.pensionId,
       CAST(strftime('%s', '2022-03-31 12:00:00', 'utc') AS INTEGER) * 1000,
       118000, 7800, 0, 118000, NULL, 'Annual benefit statement'
  FROM pension p JOIN users u ON u.userId = p.userId
 WHERE u.username = 'bob' AND p.name = 'NHS Pension (2015 Scheme)';

INSERT INTO pension_statement
    (pensionId, statementDate, planValue, projectedAnnualAmount,
     yearlyCharges, transferValue, amountPaidIn, statementNotes)
SELECT p.pensionId,
       CAST(strftime('%s', '2023-03-31 12:00:00', 'utc') AS INTEGER) * 1000,
       132500, 8400, 0, 132500, NULL, 'Annual benefit statement'
  FROM pension p JOIN users u ON u.userId = p.userId
 WHERE u.username = 'bob' AND p.name = 'NHS Pension (2015 Scheme)';

INSERT INTO pension_statement
    (pensionId, statementDate, planValue, projectedAnnualAmount,
     yearlyCharges, transferValue, amountPaidIn, statementNotes)
SELECT p.pensionId,
       CAST(strftime('%s', '2024-03-31 12:00:00', 'utc') AS INTEGER) * 1000,
       148000, 9000, 0, 148000, NULL, 'Annual benefit statement'
  FROM pension p JOIN users u ON u.userId = p.userId
 WHERE u.username = 'bob' AND p.name = 'NHS Pension (2015 Scheme)';

INSERT INTO pension_statement
    (pensionId, statementDate, planValue, projectedAnnualAmount,
     yearlyCharges, transferValue, amountPaidIn, statementNotes)
SELECT p.pensionId,
       CAST(strftime('%s', '2025-03-31 12:00:00', 'utc') AS INTEGER) * 1000,
       164500, 9500, 0, 164500, NULL, 'Annual benefit statement'
  FROM pension p JOIN users u ON u.userId = p.userId
 WHERE u.username = 'bob' AND p.name = 'NHS Pension (2015 Scheme)';

-- ---------------------------------------------------------------------------
-- State pension
-- ---------------------------------------------------------------------------

INSERT INTO state_pension (userId, name, yearlyAmount, takesEffectYear, notes)
SELECT userId,
       'State Pension',
       10900,
       2045,
       'Forecast based on 30 qualifying years. Five years of voluntary NI could add about £1,600 per year.'
  FROM users
 WHERE username = 'bob';

-- ---------------------------------------------------------------------------
-- Other income
-- ---------------------------------------------------------------------------

INSERT INTO other_income (userId, name, annualAmount, notes)
SELECT userId,
       'Dividend income',
       2400,
       'Dividends from an ISA and a general investment account.'
  FROM users
 WHERE username = 'bob';

INSERT INTO other_income (userId, name, annualAmount, notes)
SELECT userId,
       'Consulting',
       6000,
       'Weekend IT consultancy, approximately £500 per month.'
  FROM users
 WHERE username = 'bob';

-- ---------------------------------------------------------------------------
-- Tag links
-- ---------------------------------------------------------------------------

INSERT INTO pension_tag (pensionId, tagId)
SELECT p.pensionId, t.id
  FROM pension p
  JOIN users u ON u.userId = p.userId
  JOIN tag t ON t.userId = u.userId AND t.name = 'Workplace'
 WHERE u.username = 'bob' AND p.name = 'Nest Workplace Pension';

INSERT INTO pension_tag (pensionId, tagId)
SELECT p.pensionId, t.id
  FROM pension p
  JOIN users u ON u.userId = p.userId
  JOIN tag t ON t.userId = u.userId AND t.name = 'SIPP'
 WHERE u.username = 'bob' AND p.name = 'Vanguard SIPP';

INSERT INTO pension_tag (pensionId, tagId)
SELECT p.pensionId, t.id
  FROM pension p
  JOIN users u ON u.userId = p.userId
  JOIN tag t ON t.userId = u.userId AND t.name = 'Public Sector'
 WHERE u.username = 'bob' AND p.name = 'NHS Pension (2015 Scheme)';

INSERT INTO other_income_tag (otherIncomeId, tagId)
SELECT oi.id, t.id
  FROM other_income oi
  JOIN users u ON u.userId = oi.userId
  JOIN tag t ON t.userId = u.userId AND t.name = 'Dividends'
 WHERE u.username = 'bob' AND oi.name = 'Dividend income';

INSERT INTO other_income_tag (otherIncomeId, tagId)
SELECT oi.id, t.id
  FROM other_income oi
  JOIN users u ON u.userId = oi.userId
  JOIN tag t ON t.userId = u.userId AND t.name = 'Consulting'
 WHERE u.username = 'bob' AND oi.name = 'Consulting';

-- ===========================================================================
-- Audit history
--
-- Snapshot the seeded rows as CREATE events so the audit views are useful
-- immediately. The application generates these automatically for normal
-- edits; they are included here because the rows are inserted directly.
-- ===========================================================================

INSERT INTO pension_audit
    (action, auditTimestamp, pensionId, userId, name, maturityDate, notes,
     status, statusDate, color, providerName, policyNumber, workplaceName,
     tags)
SELECT 'CREATE',
       CAST(strftime('%s', '2026-10-01 09:00:00', 'utc') AS INTEGER) * 1000,
       p.pensionId, p.userId, p.name, p.maturityDate, p.notes, p.status,
       p.statusDate, p.color, p.providerName, p.policyNumber,
       p.workplaceName,
       (SELECT group_concat(t.name, ', ')
          FROM pension_tag pt
          JOIN tag t ON t.id = pt.tagId
         WHERE pt.pensionId = p.pensionId)
  FROM pension p
  JOIN users u ON u.userId = p.userId
 WHERE u.username IN ('alice', 'bob');

INSERT INTO pension_statement_audit
    (action, auditTimestamp, statementId, pensionId, userId, statementDate,
     planValue, projectedAnnualAmount, yearlyCharges, transferValue,
     amountPaidIn, statementNotes)
SELECT 'CREATE',
       CAST(strftime('%s', '2026-10-01 09:05:00', 'utc') AS INTEGER) * 1000,
       s.statementId, s.pensionId, NULL, s.statementDate, s.planValue,
       s.projectedAnnualAmount, s.yearlyCharges, s.transferValue,
       s.amountPaidIn, s.statementNotes
  FROM pension_statement s
  JOIN pension p ON p.pensionId = s.pensionId
  JOIN users u ON u.userId = p.userId
 WHERE u.username IN ('alice', 'bob');

INSERT INTO state_pension_audit
    (action, auditTimestamp, id, userId, name, yearlyAmount, notes,
     takesEffectYear)
SELECT 'CREATE',
       CAST(strftime('%s', '2026-10-01 09:10:00', 'utc') AS INTEGER) * 1000,
       sp.id, sp.userId, sp.name, sp.yearlyAmount, sp.notes,
       sp.takesEffectYear
  FROM state_pension sp
  JOIN users u ON u.userId = sp.userId
 WHERE u.username IN ('alice', 'bob');

INSERT INTO other_income_audit
    (action, auditTimestamp, id, userId, name, annualAmount, notes, tags)
SELECT 'CREATE',
       CAST(strftime('%s', '2026-10-01 09:15:00', 'utc') AS INTEGER) * 1000,
       oi.id, oi.userId, oi.name, oi.annualAmount, oi.notes,
       (SELECT group_concat(t.name, ', ')
          FROM other_income_tag oit
          JOIN tag t ON t.id = oit.tagId
         WHERE oit.otherIncomeId = oi.id)
  FROM other_income oi
  JOIN users u ON u.userId = oi.userId
 WHERE u.username IN ('alice', 'bob');

COMMIT;

-- ---------------------------------------------------------------------------
-- Quick verification
-- ---------------------------------------------------------------------------
SELECT u.username,
       (SELECT count(*) FROM pension p WHERE p.userId = u.userId) AS pensions,
       (SELECT count(*) FROM pension_statement s
          JOIN pension p ON p.pensionId = s.pensionId
         WHERE p.userId = u.userId) AS statements,
       (SELECT count(*) FROM state_pension sp WHERE sp.userId = u.userId) AS state_pensions,
       (SELECT count(*) FROM other_income oi WHERE oi.userId = u.userId) AS other_incomes
  FROM users u
 WHERE u.username IN ('alice', 'bob')
 ORDER BY u.username;
