-- At the start of the script
SELECT 'Starting migration...' as '';

-- Optimize MySQL settings for bulk import
SET FOREIGN_KEY_CHECKS = 0;
SET UNIQUE_CHECKS = 0;
SET AUTOCOMMIT = 0;
SET SQL_MODE = '';
SET SESSION tx_isolation = 'READ-UNCOMMITTED';

-- Increase buffer sizes
SET SESSION bulk_insert_buffer_size = 536870912; -- 512MB
SET SESSION myisam_sort_buffer_size = 536870912;
SET GLOBAL innodb_buffer_pool_size = 4294967296; -- 4GB if you have enough RAM

START TRANSACTION;

-- Create agreement mappings first
CREATE TEMPORARY TABLE agreement_mappings AS
SELECT a1.id as old_id, a2.id as new_id
FROM cis_life_main_development.agreements a1
JOIN cis_life_main_new.agreements a2 
ON a1.cooperative_id = a2.cooperative_id 
AND a1.plan_id = a2.plan_id;

-- Create indexes for faster joins
CREATE INDEX IF NOT EXISTS idx_lib_id ON cis_life_main_development.loan_insurance_batches(id);
CREATE INDEX IF NOT EXISTS idx_member_name_birth ON cis_life_main_new.members(first_name, last_name, birth_date);
CREATE INDEX IF NOT EXISTS idx_gr_receipt_date ON cis_life_main_new.group_remits(official_receipt, or_date);

-- Create temporary tables for faster processing
CREATE TEMPORARY TABLE temp_members AS
SELECT DISTINCT 
  COALESCE(m.first_name, '') as first_name,
  COALESCE(m.middle_name, '') as middle_name,
  COALESCE(m.last_name, '') as last_name,
  COALESCE(m.birth_date, '1900-01-01') as birth_date,
  COALESCE(m.gender, '') as gender,
  COALESCE(m.civil_status, '') as civil_status
FROM cis_life_main_development.loan_insurance_batches lib
JOIN cis_life_main_development.coop_members cm ON lib.coop_member_id = cm.id
JOIN cis_life_main_development.members m ON cm.member_id = m.id
WHERE lib.id >= 635037;

-- Insert members in one go
INSERT IGNORE INTO cis_life_main_new.members 
(first_name, middle_name, last_name, birth_date, gender, civil_status)
SELECT * FROM temp_members;

-- Create temporary table for coop_members mapping
CREATE TEMPORARY TABLE temp_coop_members AS
SELECT DISTINCT 
  m2.id as member_id,
  cm.cooperative_id,
  COALESCE(cm.coop_branch_id, 1) as coop_branch_id,
  COALESCE(cm.membership_date, '1900-01-01') as membership_date,
  COALESCE(cm.old_mem_code, '') as old_mem_code,
  CONCAT(COALESCE(m2.last_name, ''), ', ', COALESCE(m2.first_name, '')) as full_name
FROM cis_life_main_development.loan_insurance_batches lib
JOIN cis_life_main_development.coop_members cm ON lib.coop_member_id = cm.id
JOIN cis_life_main_development.members m1 ON cm.member_id = m1.id
JOIN cis_life_main_new.members m2 
  ON m2.first_name = COALESCE(m1.first_name, '')
  AND m2.last_name = COALESCE(m1.last_name, '')
  AND m2.birth_date = COALESCE(m1.birth_date, '1900-01-01')
WHERE lib.id >= 635037;

-- Insert coop_members in one go
INSERT IGNORE INTO cis_life_main_new.coop_members 
(member_id, cooperative_id, coop_branch_id, membership_date, old_mem_code, full_name)
SELECT * FROM temp_coop_members;

-- Create temporary table for group_remits
CREATE TEMPORARY TABLE temp_group_remits AS
SELECT DISTINCT
  COALESCE(gr.name, '') as name,
  am.new_id as agreement_id,
  COALESCE(gr.status, 0) as status,
  COALESCE(gr.type, 'LoanInsurance::GroupRemit') as type,
  COALESCE(gr.description, '') as description,
  COALESCE(gr.official_receipt, '') as official_receipt,
  COALESCE(gr.or_date, '1900-01-01') as or_date
FROM cis_life_main_development.loan_insurance_batches lib
JOIN cis_life_main_development.group_remits gr ON lib.group_remit_id = gr.id
JOIN agreement_mappings am ON gr.agreement_id = am.old_id
WHERE lib.id >= 635037;

-- Insert group_remits in one go
INSERT IGNORE INTO cis_life_main_new.group_remits 
(name, agreement_id, status, type, description, official_receipt, or_date)
SELECT * FROM temp_group_remits;

-- Process batches in larger chunks
SET @chunk_size = 10000;
SET @start_id = 635037;
SET @max_id = (SELECT MAX(id) FROM cis_life_main_development.loan_insurance_batches);

WHILE @start_id <= @max_id DO
    INSERT IGNORE INTO cis_life_main_new.loan_insurance_batches 
    (id, coop_member_id, group_remit_id, loan_amount, premium, terms,
    effectivity_date, expiry_date, insurance_status, old_cov_code)
    SELECT 
      lib.id,
      cm2.id,
      gr2.id,
      COALESCE(lib.loan_amount, 0),
      COALESCE(lib.premium, 0),
      COALESCE(lib.terms, 0),
      COALESCE(lib.effectivity_date, '1900-01-01'),
      COALESCE(lib.expiry_date, '1900-01-01'),
      COALESCE(lib.insurance_status, 'pending'),
      COALESCE(lib.old_cov_code, '')
    FROM cis_life_main_development.loan_insurance_batches lib
    JOIN cis_life_main_development.coop_members cm1 ON lib.coop_member_id = cm1.id
    JOIN cis_life_main_development.members m1 ON cm1.member_id = m1.id
    JOIN cis_life_main_development.group_remits gr1 ON lib.group_remit_id = gr1.id
    JOIN cis_life_main_new.members m2 
      ON m2.first_name = COALESCE(m1.first_name, '')
      AND m2.last_name = COALESCE(m1.last_name, '')
      AND m2.birth_date = COALESCE(m1.birth_date, '1900-01-01')
    JOIN cis_life_main_new.coop_members cm2
      ON cm2.member_id = m2.id
      AND cm2.cooperative_id = cm1.cooperative_id
    JOIN cis_life_main_new.group_remits gr2
      ON gr2.official_receipt = COALESCE(gr1.official_receipt, '')
      AND gr2.or_date = COALESCE(gr1.or_date, '1900-01-01')
    WHERE lib.id >= @start_id AND lib.id < @start_id + @chunk_size;
    
    COMMIT;
    START TRANSACTION;
    
    SELECT CONCAT(
      ROUND((@start_id - 635037) * 100.0 / (@max_id - 635037), 2),
      '% completed'
    ) as 'Progress';
    
    SET @start_id = @start_id + @chunk_size;
END WHILE;

-- Cleanup
DROP TEMPORARY TABLE IF EXISTS temp_members;
DROP TEMPORARY TABLE IF EXISTS temp_coop_members;
DROP TEMPORARY TABLE IF EXISTS temp_group_remits;
DROP TEMPORARY TABLE IF EXISTS agreement_mappings;

-- Reset MySQL settings
SET FOREIGN_KEY_CHECKS = 1;
SET UNIQUE_CHECKS = 1;
SET AUTOCOMMIT = 1;
SET SQL_MODE = DEFAULT;
SET SESSION tx_isolation = DEFAULT;

COMMIT;

SELECT 'Migration completed!' as ''; 