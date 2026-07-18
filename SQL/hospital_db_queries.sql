-- HOSPITAL COST AND UTILIZATION ANALYSIS

-- DROP SCHEMA IF EXIST hospital_db; --

create schema hospital_db;
use hospital_db;

--  Table structure for table 'patients' 
CREATE TABLE patients (
    patient_id VARCHAR(50) PRIMARY KEY,
    birth_date VARCHAR(20),
    death_date VARCHAR(20),
    first_name VARCHAR(50),
    last_name VARCHAR(50),
    gender CHAR(1),
    race VARCHAR(50),
    ethnicity VARCHAR(50),
    city VARCHAR(100),
    state VARCHAR(100),
    zip VARCHAR(20)
);

--  Table structure for table 'organizations'
CREATE TABLE organizations (
    hospital_id VARCHAR(50) PRIMARY KEY,
    hospital_name VARCHAR(255),
    city VARCHAR(100),
    state VARCHAR(50)
);

--  Table structure for table 'payers'
CREATE TABLE payers (
    payer_id VARCHAR(50) PRIMARY KEY,
    payer_name VARCHAR(255),
    city VARCHAR(100),
    state VARCHAR(50)
);

--  Table structure for table 'encounters'
CREATE TABLE encounters (
    encounter_id VARCHAR(50) PRIMARY KEY,
    patient_id VARCHAR(50),
    organization_id VARCHAR(50),
    payer_id VARCHAR(50),
    encounter_class VARCHAR(50),
    description VARCHAR(255),
    base_cost DECIMAL(10,2),
    total_claim_cost DECIMAL(12,2),
    payer_coverage DECIMAL(12,2),
    patient_cost DECIMAL(12,2),
    
    FOREIGN KEY (patient_id) REFERENCES patients(patient_id),
    FOREIGN KEY (organization_id) REFERENCES organizations(hospital_id),
    FOREIGN KEY (payer_id) REFERENCES payers(payer_id)
);

--  Table structure for table procedures
CREATE TABLE procedures (
procedure_id INT AUTO_INCREMENT PRIMARY KEY,
patient_id VARCHAR(50),
encounter_id VARCHAR(50),
code VARCHAR(50),
description VARCHAR(255),
base_cost DECIMAL(12,2),

FOREIGN KEY (patient_id) REFERENCES patients(patient_id),
FOREIGN KEY (encounter_id) REFERENCES encounters(encounter_id)
);

select * from encounters;
select count(*) from organizations;
select * from patients;
select * from payers;
select count(*) from procedures;

SET FOREIGN_KEY_CHECKS = 0;
SET FOREIGN_KEY_CHECKS = 1;

SHOW VARIABLES LIKE 'secure_file_priv';

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/encounters_cleaned.csv'
INTO TABLE encounters
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(
encounter_id,
@start_time,
@start_date,
@stop_time,
@stop_date,
@duration_minutes,
patient_id,
organization_id,
payer_id,
encounter_class,
@code,
description,
@base_encounter_cost,
@total_claim_cost,
@payer_coverage,
@patient_out_of_pocket_cost,
@insurance_coverage_percentage,
@extra_cost,
@reason_code,
@reason_description
)
SET
base_cost = REPLACE(REPLACE(@base_encounter_cost,'$',''),',',''),
total_claim_cost = REPLACE(REPLACE(@total_claim_cost,'$',''),',',''),
payer_coverage = REPLACE(REPLACE(@payer_coverage,'$',''),',',''),
patient_cost = REPLACE(REPLACE(@patient_out_of_pocket_cost,'$',''),',','');

select * from encounters;

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/proceedures_cleaned.csv'
INTO TABLE procedures
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(
@start_time,
@start_date,
@stop_time,
@stop_date,
@duration_minutes,
patient_id,
encounter_id,
code,
description,
procedures,
@base_cost,
@reason_code,
@reason_description
)
SET
base_cost = REPLACE(REPLACE(@base_cost, '$', ''), ',', '');

select * from procedures;

SELECT procedure_id, patient_id, encounter_id
FROM procedures
LIMIT 10;

-- Check number of records in each table
-- This ensures all files imported correctly

SELECT 
    (SELECT COUNT(*) FROM patients) AS total_patients,
    (SELECT COUNT(*) FROM encounters) AS total_encounters,
    (SELECT COUNT(*) FROM procedures) AS total_procedures;
    
SELECT patient_id, encounter_id, code, COUNT(*) AS cnt
FROM procedures
GROUP BY patient_id, encounter_id, code
HAVING cnt > 1
LIMIT 20;

SELECT COUNT(DISTINCT patient_id, encounter_id, code)
FROM procedures;

TRUNCATE TABLE procedures;
truncate table encounters;

-- Check for procedures that do NOT match any encounter
-- This tests data integrity between tables

SELECT COUNT(*) AS missing_procedure_links
FROM procedures p
LEFT JOIN encounters e 
ON p.encounter_id = e.encounter_id
WHERE e.encounter_id IS NULL;


-- Total revenue generated --
SELECT SUM(total_claim_cost) AS total_revenue
FROM encounters;

-- Average cost per patient visit --
SELECT AVG(total_claim_cost) AS avg_cost_per_visit
FROM encounters;

-- Total number of procedures --
SELECT COUNT(*) AS total_procedures from procedures;

-- Revenue breakdown by encounter type --
SELECT encounter_class,
COUNT(*) AS total_cases,
SUM(total_claim_cost) AS revenue,
AVG(total_claim_cost) AS avg_cost
FROM encounters
GROUP BY encounter_class
ORDER BY revenue DESC;

-- Top 10 most expensive encounters --
SELECT encounter_id, total_claim_cost
FROM encounters
ORDER BY total_claim_cost DESC
LIMIT 10;

-- Most common procedures performed --
SELECT description,
COUNT(*) AS frequency
FROM procedures
GROUP BY description
ORDER BY frequency DESC
LIMIT 10;

-- Most expensive procedures --
SELECT description,
MAX(base_cost) AS highest_cost
FROM procedures
GROUP BY description
ORDER BY highest_cost DESC
LIMIT 10;

-- Procedures contributing most to total spending --
SELECT description,
SUM(base_cost) AS total_cost
FROM procedures
GROUP BY description
ORDER BY total_cost DESC
LIMIT 10;

-- Patients with highest number of visits --
SELECT patient_id,
COUNT(*) AS visit_count
FROM encounters
GROUP BY patient_id
ORDER BY visit_count DESC
LIMIT 10;

-- Patients with highest total spending --
SELECT patient_id,
SUM(total_claim_cost) AS total_spent
FROM encounters
GROUP BY patient_id
ORDER BY total_spent DESC
LIMIT 10;

-- Average procedure cost by encounter type --
SELECT e.encounter_class,
AVG(p.base_cost) AS avg_procedure_cost
FROM procedures p
JOIN encounters e 
ON p.encounter_id = e.encounter_id
GROUP BY e.encounter_class;

-- Number of procedures per encounter --
SELECT encounter_id,
COUNT(*) AS procedure_count
FROM procedures
GROUP BY encounter_id
ORDER BY procedure_count DESC
LIMIT 10;