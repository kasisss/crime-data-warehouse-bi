-- =====================================================
-- Create Log Tables First
-- =====================================================
BEGIN 
    EXECUTE IMMEDIATE 'DROP TABLE PROCESS_LOG CASCADE CONSTRAINTS'; 
EXCEPTION WHEN OTHERS THEN NULL; 
END;
/

BEGIN 
    EXECUTE IMMEDIATE 'DROP TABLE ERROR_LOG CASCADE CONSTRAINTS'; 
EXCEPTION WHEN OTHERS THEN NULL; 
END;
/

CREATE TABLE PROCESS_LOG (
    PROCESS_ID INTEGER PRIMARY KEY,
    PROCESS_NAME VARCHAR2(100),
    START_TIME TIMESTAMP,
    END_TIME TIMESTAMP,
    RECORDS_PROCESSED INTEGER,
    STATUS VARCHAR2(50)
);

CREATE TABLE ERROR_LOG (
    ERROR_ID INTEGER PRIMARY KEY,
    PROCESS_NAME VARCHAR2(100),
    ERROR_TIME TIMESTAMP,
    ERROR_MESSAGE VARCHAR2(4000),
    ADDITIONAL_INFO VARCHAR2(4000)
);

-- =====================================================
-- Drop existing tables
-- =====================================================
BEGIN 
    EXECUTE IMMEDIATE 'DROP TABLE BAD_CRIME_TYPE CASCADE CONSTRAINTS'; 
EXCEPTION WHEN OTHERS THEN NULL; 
END;
/

BEGIN 
    EXECUTE IMMEDIATE 'DROP TABLE GOOD_CRIME_TYPE CASCADE CONSTRAINTS'; 
EXCEPTION WHEN OTHERS THEN NULL; 
END;
/

BEGIN 
    EXECUTE IMMEDIATE 'DROP TABLE PROCESS_BAD_CRIME_TYPE CASCADE CONSTRAINTS'; 
EXCEPTION WHEN OTHERS THEN NULL; 
END;
/

BEGIN 
    EXECUTE IMMEDIATE 'DROP TABLE GOOD_OFFICER CASCADE CONSTRAINTS'; 
EXCEPTION WHEN OTHERS THEN NULL; 
END;
/

BEGIN 
    EXECUTE IMMEDIATE 'DROP TABLE BAD_OFFICER CASCADE CONSTRAINTS'; 
EXCEPTION WHEN OTHERS THEN NULL; 
END;
/

BEGIN 
    EXECUTE IMMEDIATE 'DROP TABLE PROCESS_BAD_OFFICER CASCADE CONSTRAINTS'; 
EXCEPTION WHEN OTHERS THEN NULL; 
END;
/

BEGIN 
    EXECUTE IMMEDIATE 'DROP TABLE GOOD_STATION CASCADE CONSTRAINTS'; 
EXCEPTION WHEN OTHERS THEN NULL; 
END;
/

BEGIN 
    EXECUTE IMMEDIATE 'DROP TABLE BAD_STATION CASCADE CONSTRAINTS'; 
EXCEPTION WHEN OTHERS THEN NULL; 
END;
/

BEGIN 
    EXECUTE IMMEDIATE 'DROP TABLE PROCESS_BAD_STATION CASCADE CONSTRAINTS'; 
EXCEPTION WHEN OTHERS THEN NULL; 
END;
/

-- =====================================================
-- Create Crime Type Tables
-- =====================================================
CREATE TABLE GOOD_CRIME_TYPE ( 
    CRIME_TYPE_ID INTEGER PRIMARY KEY, 
    CRIME_TYPE VARCHAR2(50) 
);

CREATE TABLE BAD_CRIME_TYPE ( 
    CRIME_TYPE_ID INTEGER PRIMARY KEY, 
    CRIME_TYPE VARCHAR2(50), 
    ERROR_REASON VARCHAR2(200) 
);

CREATE TABLE PROCESS_BAD_CRIME_TYPE ( 
    CRIME_TYPE_ID INTEGER PRIMARY KEY, 
    CRIME_TYPE VARCHAR2(50), 
    ORIGINAL_CRIME_TYPE VARCHAR2(50) 
);

-- =====================================================
-- Create Officer Tables
-- =====================================================
CREATE TABLE GOOD_OFFICER ( 
    OFFICER_ID INTEGER PRIMARY KEY, 
    OFFICER_NAME VARCHAR2(100), 
    RANK VARCHAR2(50) 
);

CREATE TABLE BAD_OFFICER ( 
    OFFICER_ID INTEGER PRIMARY KEY, 
    OFFICER_NAME VARCHAR2(100), 
    RANK VARCHAR2(50), 
    ERROR_REASON VARCHAR2(200) 
);

CREATE TABLE PROCESS_BAD_OFFICER ( 
    OFFICER_ID INTEGER PRIMARY KEY, 
    OFFICER_NAME VARCHAR2(100), 
    RANK VARCHAR2(50), 
    ORIGINAL_OFFICER_NAME VARCHAR2(100), 
    ORIGINAL_RANK VARCHAR2(50) 
);

-- =====================================================
-- Create Station Tables
-- =====================================================
CREATE TABLE GOOD_STATION ( 
    STATION_ID INTEGER PRIMARY KEY, 
    STATION_NAME VARCHAR2(100), 
    REGION VARCHAR2(100) 
);

CREATE TABLE BAD_STATION ( 
    STATION_ID INTEGER PRIMARY KEY, 
    STATION_NAME VARCHAR2(100), 
    REGION VARCHAR2(100), 
    ERROR_REASON VARCHAR2(200) 
);

CREATE TABLE PROCESS_BAD_STATION ( 
    STATION_ID INTEGER PRIMARY KEY, 
    STATION_NAME VARCHAR2(100), 
    REGION VARCHAR2(100), 
    ORIGINAL_STATION_NAME VARCHAR2(100), 
    ORIGINAL_REGION VARCHAR2(100) 
);

-- =====================================================
-- ETL.sql - Complete Extract, Transform, Load Script
-- Assignment 1 - Part 1, Task 3.2
-- Police Crime Data Warehouse ETL Process
-- =====================================================

SET SERVEROUTPUT ON;

-- =====================================================
-- STEP 1: Populate Time Dimension
-- =====================================================

CREATE OR REPLACE PROCEDURE LOAD_DIM_TIME AS
    v_rows_loaded INTEGER := 0;
    v_process_id INTEGER;
    v_start_time TIMESTAMP := SYSTIMESTAMP;
BEGIN
    DBMS_OUTPUT.PUT_LINE('========================================');
    DBMS_OUTPUT.PUT_LINE('Loading Time Dimension');
    DBMS_OUTPUT.PUT_LINE('========================================');
    
    -- Clear existing data
    DELETE FROM dim_time;
    
    -- Insert time dimension data from staging
    -- Transformation: Calculate day_of_week from date components
    INSERT INTO dim_time (time_id, day, month, year, quarter, day_of_week)
    SELECT 
        time_id,
        day,
        month,
        year,
        quarter,
        CASE 
            WHEN day_of_week IS NULL THEN 
                TO_CHAR(TO_DATE(year || '-' || LPAD(month, 2, '0') || '-' || LPAD(day, 2, '0'), 'YYYY-MM-DD'), 'Day')
            ELSE day_of_week
        END AS day_of_week
    FROM STG_TIME
    WHERE day IS NOT NULL 
      AND month IS NOT NULL 
      AND year IS NOT NULL;
    
    v_rows_loaded := SQL%ROWCOUNT;
    
    -- Log the process
    SELECT NVL(MAX(process_id), 0) + 1 INTO v_process_id FROM PROCESS_LOG;
    INSERT INTO PROCESS_LOG VALUES (
        v_process_id, 
        'LOAD_DIM_TIME', 
        v_start_time, 
        SYSTIMESTAMP, 
        v_rows_loaded, 
        'SUCCESS'
    );
    
    COMMIT;
    
    DBMS_OUTPUT.PUT_LINE('Time Dimension Loaded: ' || v_rows_loaded || ' rows');
    DBMS_OUTPUT.PUT_LINE('');
    
EXCEPTION WHEN OTHERS THEN
    ROLLBACK;
    DECLARE
        v_error_id INTEGER;
    BEGIN
        SELECT NVL(MAX(error_id), 0) + 1 INTO v_error_id FROM ERROR_LOG;
        INSERT INTO ERROR_LOG VALUES (
            v_error_id, 
            'LOAD_DIM_TIME', 
            SYSTIMESTAMP, 
            SQLERRM, 
            'Failed during time dimension load'
        );
        COMMIT;
    END;
    DBMS_OUTPUT.PUT_LINE('ERROR in LOAD_DIM_TIME: ' || SQLERRM);
    RAISE;
END LOAD_DIM_TIME;
/

-- =====================================================
-- STEP 2: Populate Station Dimension
-- =====================================================

CREATE OR REPLACE PROCEDURE LOAD_DIM_STATION AS
    v_rows_loaded INTEGER := 0;
    v_process_id INTEGER;
    v_start_time TIMESTAMP := SYSTIMESTAMP;
BEGIN
    DBMS_OUTPUT.PUT_LINE('========================================');
    DBMS_OUTPUT.PUT_LINE('Loading Station Dimension');
    DBMS_OUTPUT.PUT_LINE('========================================');
    
    -- Clear existing data
    DELETE FROM dim_station;
    
    -- Insert cleaned station data from GOOD_STATION
    -- Data Quality: Only clean data from GOOD_STATION table
    -- Transformation: Station names are already in proper case from data quality process
    INSERT INTO dim_station (station_id, station_name, region)
    SELECT 
        station_id,
        UPPER(SUBSTR(station_name, 1, 1)) || LOWER(SUBSTR(station_name, 2)) AS station_name,
        UPPER(region) AS region
    FROM GOOD_STATION
    WHERE station_name IS NOT NULL 
      AND region IS NOT NULL;
    
    v_rows_loaded := SQL%ROWCOUNT;
    
    -- Log the process
    SELECT NVL(MAX(process_id), 0) + 1 INTO v_process_id FROM PROCESS_LOG;
    INSERT INTO PROCESS_LOG VALUES (
        v_process_id, 
        'LOAD_DIM_STATION', 
        v_start_time, 
        SYSTIMESTAMP, 
        v_rows_loaded, 
        'SUCCESS'
    );
    
    COMMIT;
    
    DBMS_OUTPUT.PUT_LINE('Station Dimension Loaded: ' || v_rows_loaded || ' rows');
    DBMS_OUTPUT.PUT_LINE('');
    
EXCEPTION WHEN OTHERS THEN
    ROLLBACK;
    DECLARE
        v_error_id INTEGER;
    BEGIN
        SELECT NVL(MAX(error_id), 0) + 1 INTO v_error_id FROM ERROR_LOG;
        INSERT INTO ERROR_LOG VALUES (
            v_error_id, 
            'LOAD_DIM_STATION', 
            SYSTIMESTAMP, 
            SQLERRM, 
            'Failed during station dimension load'
        );
        COMMIT;
    END;
    DBMS_OUTPUT.PUT_LINE('ERROR in LOAD_DIM_STATION: ' || SQLERRM);
    RAISE;
END LOAD_DIM_STATION;
/

-- =====================================================
-- STEP 3: Populate Crime Type Dimension
-- =====================================================

CREATE OR REPLACE PROCEDURE LOAD_DIM_CRIME_TYPE AS
    v_rows_loaded INTEGER := 0;
    v_process_id INTEGER;
    v_start_time TIMESTAMP := SYSTIMESTAMP;
BEGIN
    DBMS_OUTPUT.PUT_LINE('========================================');
    DBMS_OUTPUT.PUT_LINE('Loading Crime Type Dimension');
    DBMS_OUTPUT.PUT_LINE('========================================');
    
    -- Clear existing data
    DELETE FROM dim_crime_type;
    
    -- Insert cleaned crime type data from GOOD_CRIME_TYPE
    -- Data Quality: Validated crime types without numbers, proper case
    -- Transformation: Remove any trailing/leading spaces
    INSERT INTO dim_crime_type (crime_type_id, crime_type)
    SELECT 
        crime_type_id,
        TRIM(crime_type) AS crime_type
    FROM GOOD_CRIME_TYPE
    WHERE crime_type IS NOT NULL 
      AND LENGTH(TRIM(crime_type)) > 0;
    
    v_rows_loaded := SQL%ROWCOUNT;
    
    -- Log the process
    SELECT NVL(MAX(process_id), 0) + 1 INTO v_process_id FROM PROCESS_LOG;
    INSERT INTO PROCESS_LOG VALUES (
        v_process_id, 
        'LOAD_DIM_CRIME_TYPE', 
        v_start_time, 
        SYSTIMESTAMP, 
        v_rows_loaded, 
        'SUCCESS'
    );
    
    COMMIT;
    
    DBMS_OUTPUT.PUT_LINE('Crime Type Dimension Loaded: ' || v_rows_loaded || ' rows');
    DBMS_OUTPUT.PUT_LINE('');
    
EXCEPTION WHEN OTHERS THEN
    ROLLBACK;
    DECLARE
        v_error_id INTEGER;
    BEGIN
        SELECT NVL(MAX(error_id), 0) + 1 INTO v_error_id FROM ERROR_LOG;
        INSERT INTO ERROR_LOG VALUES (
            v_error_id, 
            'LOAD_DIM_CRIME_TYPE', 
            SYSTIMESTAMP, 
            SQLERRM, 
            'Failed during crime type dimension load'
        );
        COMMIT;
    END;
    DBMS_OUTPUT.PUT_LINE('ERROR in LOAD_DIM_CRIME_TYPE: ' || SQLERRM);
    RAISE;
END LOAD_DIM_CRIME_TYPE;
/

-- =====================================================
-- STEP 4: Populate Officer Dimension
-- =====================================================

CREATE OR REPLACE PROCEDURE LOAD_DIM_OFFICER AS
    v_rows_loaded INTEGER := 0;
    v_process_id INTEGER;
    v_start_time TIMESTAMP := SYSTIMESTAMP;
BEGIN
    DBMS_OUTPUT.PUT_LINE('========================================');
    DBMS_OUTPUT.PUT_LINE('Loading Officer Dimension');
    DBMS_OUTPUT.PUT_LINE('========================================');
    
    -- Clear existing data
    DELETE FROM dim_officer;
    
    -- Insert cleaned officer data from GOOD_OFFICER
    -- Data Quality: Validated officer names and ranks
    -- Transformation: Ensure proper case formatting
    INSERT INTO dim_officer (officer_id, officer_name, rank)
    SELECT 
        officer_id,
        INITCAP(officer_name) AS officer_name,
        UPPER(rank) AS rank
    FROM GOOD_OFFICER
    WHERE officer_name IS NOT NULL 
      AND rank IS NOT NULL;
    
    v_rows_loaded := SQL%ROWCOUNT;
    
    -- Log the process
    SELECT NVL(MAX(process_id), 0) + 1 INTO v_process_id FROM PROCESS_LOG;
    INSERT INTO PROCESS_LOG VALUES (
        v_process_id, 
        'LOAD_DIM_OFFICER', 
        v_start_time, 
        SYSTIMESTAMP, 
        v_rows_loaded, 
        'SUCCESS'
    );
    
    COMMIT;
    
    DBMS_OUTPUT.PUT_LINE('Officer Dimension Loaded: ' || v_rows_loaded || ' rows');
    DBMS_OUTPUT.PUT_LINE('');
    
EXCEPTION WHEN OTHERS THEN
    ROLLBACK;
    DECLARE
        v_error_id INTEGER;
    BEGIN
        SELECT NVL(MAX(error_id), 0) + 1 INTO v_error_id FROM ERROR_LOG;
        INSERT INTO ERROR_LOG VALUES (
            v_error_id, 
            'LOAD_DIM_OFFICER', 
            SYSTIMESTAMP, 
            SQLERRM, 
            'Failed during officer dimension load'
        );
        COMMIT;
    END;
    DBMS_OUTPUT.PUT_LINE('ERROR in LOAD_DIM_OFFICER: ' || SQLERRM);
    RAISE;
END LOAD_DIM_OFFICER;
/

-- =====================================================
-- STEP 5: Populate Fact Table with Measures
-- =====================================================

CREATE OR REPLACE PROCEDURE LOAD_FACT_CLOSED_CRIMES AS
    v_rows_loaded INTEGER := 0;
    v_process_id INTEGER;
    v_start_time TIMESTAMP := SYSTIMESTAMP;
    v_total_crimes INTEGER := 0;
BEGIN
    DBMS_OUTPUT.PUT_LINE('========================================');
    DBMS_OUTPUT.PUT_LINE('Loading Fact Table: Closed Crimes');
    DBMS_OUTPUT.PUT_LINE('========================================');
    
    -- Clear existing data
    DELETE FROM fact_closed_crimes;
    
    -- Insert fact data with measures and calculations
    -- Measure: closed_crimes (from source)
    -- Data Quality: Only insert if all dimension keys exist
    INSERT INTO fact_closed_crimes (
        fact_id, 
        time_id, 
        station_id, 
        crime_type_id, 
        officer_id, 
        closed_crimes,
        fk1_time_id,
        fk2_crime_type_id,
        fk3_officer_id,
        fk4_station_id
    )
    SELECT 
        ROWNUM AS fact_id,
        t.time_id,
        s.station_id,
        ct.crime_type_id,
        o.officer_id,
        NVL(src.closed_crimes, 0) AS closed_crimes,  -- Handle NULL values
        t.time_id AS fk1_time_id,
        ct.crime_type_id AS fk2_crime_type_id,
        o.officer_id AS fk3_officer_id,
        s.station_id AS fk4_station_id
    FROM SOURCE_FACT_CLOSED_CRIMES src
    INNER JOIN dim_time t ON src.time_id = t.time_id
    INNER JOIN dim_station s ON src.station_id = s.station_id
    INNER JOIN dim_crime_type ct ON src.crime_type_id = ct.crime_type_id
    INNER JOIN dim_officer o ON src.officer_id = o.officer_id
    WHERE src.closed_crimes IS NOT NULL
      AND src.closed_crimes >= 0  -- Data Quality: No negative crime counts
    FETCH FIRST 10 ROWS ONLY;  -- Load 5-10 rows as per requirement
    
    v_rows_loaded := SQL%ROWCOUNT;
    
    -- Calculate total crimes for reporting
    SELECT SUM(closed_crimes) INTO v_total_crimes FROM fact_closed_crimes;
    
    -- Log the process
    SELECT NVL(MAX(process_id), 0) + 1 INTO v_process_id FROM PROCESS_LOG;
    INSERT INTO PROCESS_LOG VALUES (
        v_process_id, 
        'LOAD_FACT_CLOSED_CRIMES', 
        v_start_time, 
        SYSTIMESTAMP, 
        v_rows_loaded, 
        'SUCCESS'
    );
    
    COMMIT;
    
    DBMS_OUTPUT.PUT_LINE('Fact Table Loaded: ' || v_rows_loaded || ' rows');
    DBMS_OUTPUT.PUT_LINE('Total Closed Crimes: ' || v_total_crimes);
    DBMS_OUTPUT.PUT_LINE('');
    
EXCEPTION WHEN OTHERS THEN
    ROLLBACK;
    DECLARE
        v_error_id INTEGER;
    BEGIN
        SELECT NVL(MAX(error_id), 0) + 1 INTO v_error_id FROM ERROR_LOG;
        INSERT INTO ERROR_LOG VALUES (
            v_error_id, 
            'LOAD_FACT_CLOSED_CRIMES', 
            SYSTIMESTAMP, 
            SQLERRM, 
            'Failed during fact table load'
        );
        COMMIT;
    END;
    DBMS_OUTPUT.PUT_LINE('ERROR in LOAD_FACT_CLOSED_CRIMES: ' || SQLERRM);
    RAISE;
END LOAD_FACT_CLOSED_CRIMES;
/

-- =====================================================
-- STEP 6: Master ETL Procedure
-- =====================================================

CREATE OR REPLACE PROCEDURE RUN_COMPLETE_ETL AS
    v_master_start TIMESTAMP := SYSTIMESTAMP;
    v_master_end TIMESTAMP;
    v_process_id INTEGER;
BEGIN
    DBMS_OUTPUT.PUT_LINE('');
    DBMS_OUTPUT.PUT_LINE('********************************************************');
    DBMS_OUTPUT.PUT_LINE('*     POLICE CRIME DATA WAREHOUSE ETL PROCESS         *');
    DBMS_OUTPUT.PUT_LINE('*     Complete Extract, Transform, Load                *');
    DBMS_OUTPUT.PUT_LINE('********************************************************');
    DBMS_OUTPUT.PUT_LINE('');
    DBMS_OUTPUT.PUT_LINE('ETL Started at: ' || TO_CHAR(v_master_start, 'YYYY-MM-DD HH24:MI:SS'));
    DBMS_OUTPUT.PUT_LINE('');
    
    -- Step 1: Load Time Dimension
    LOAD_DIM_TIME;
    
    -- Step 2: Load Station Dimension
    LOAD_DIM_STATION;
    
    -- Step 3: Load Crime Type Dimension
    LOAD_DIM_CRIME_TYPE;
    
    -- Step 4: Load Officer Dimension
    LOAD_DIM_OFFICER;
    
    -- Step 5: Load Fact Table
    LOAD_FACT_CLOSED_CRIMES;
    
    v_master_end := SYSTIMESTAMP;
    
    -- Log master process
    SELECT NVL(MAX(process_id), 0) + 1 INTO v_process_id FROM PROCESS_LOG;
    INSERT INTO PROCESS_LOG VALUES (
        v_process_id, 
        'RUN_COMPLETE_ETL', 
        v_master_start, 
        v_master_end, 
        0, 
        'SUCCESS'
    );
    COMMIT;
    
    DBMS_OUTPUT.PUT_LINE('********************************************************');
    DBMS_OUTPUT.PUT_LINE('*     ETL PROCESS COMPLETED SUCCESSFULLY              *');
    DBMS_OUTPUT.PUT_LINE('********************************************************');
    DBMS_OUTPUT.PUT_LINE('ETL Ended at: ' || TO_CHAR(v_master_end, 'YYYY-MM-DD HH24:MI:SS'));
    DBMS_OUTPUT.PUT_LINE('Duration: ' || ROUND(EXTRACT(SECOND FROM (v_master_end - v_master_start)), 2) || ' seconds');
    DBMS_OUTPUT.PUT_LINE('');
    
EXCEPTION WHEN OTHERS THEN
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('');
    DBMS_OUTPUT.PUT_LINE('********************************************************');
    DBMS_OUTPUT.PUT_LINE('*     ETL PROCESS FAILED                              *');
    DBMS_OUTPUT.PUT_LINE('********************************************************');
    DBMS_OUTPUT.PUT_LINE('Error: ' || SQLERRM);
    DBMS_OUTPUT.PUT_LINE('');
    RAISE;
END RUN_COMPLETE_ETL;
/

-- =====================================================
-- STEP 7: Verification Queries
-- =====================================================

CREATE OR REPLACE PROCEDURE VERIFY_ETL_RESULTS AS
BEGIN
    DBMS_OUTPUT.PUT_LINE('');
    DBMS_OUTPUT.PUT_LINE('========================================');
    DBMS_OUTPUT.PUT_LINE('ETL VERIFICATION REPORT');
    DBMS_OUTPUT.PUT_LINE('========================================');
    DBMS_OUTPUT.PUT_LINE('');
    
    -- Check dimension row counts
    FOR rec IN (
        SELECT 'dim_time' AS table_name, COUNT(*) AS row_count FROM dim_time
        UNION ALL
        SELECT 'dim_station', COUNT(*) FROM dim_station
        UNION ALL
        SELECT 'dim_crime_type', COUNT(*) FROM dim_crime_type
        UNION ALL
        SELECT 'dim_officer', COUNT(*) FROM dim_officer
        UNION ALL
        SELECT 'fact_closed_crimes', COUNT(*) FROM fact_closed_crimes
    ) LOOP
        DBMS_OUTPUT.PUT_LINE(RPAD(rec.table_name, 25) || ': ' || rec.row_count || ' rows');
    END LOOP;
    
    DBMS_OUTPUT.PUT_LINE('');
    DBMS_OUTPUT.PUT_LINE('--- Sample Fact Table Data (First 5 rows) ---');
    FOR rec IN (
        SELECT 
            f.fact_id,
            t.year || '-' || LPAD(t.month, 2, '0') || '-' || LPAD(t.day, 2, '0') AS crime_date,
            s.station_name,
            ct.crime_type,
            o.officer_name,
            f.closed_crimes
        FROM fact_closed_crimes f
        JOIN dim_time t ON f.fk1_time_id = t.time_id
        JOIN dim_station s ON f.fk4_station_id = s.station_id
        JOIN dim_crime_type ct ON f.fk2_crime_type_id = ct.crime_type_id
        JOIN dim_officer o ON f.fk3_officer_id = o.officer_id
        WHERE ROWNUM <= 5
    ) LOOP
        DBMS_OUTPUT.PUT_LINE('Date: ' || rec.crime_date || 
                           ' | Station: ' || rec.station_name || 
                           ' | Type: ' || rec.crime_type || 
                           ' | Officer: ' || rec.officer_name || 
                           ' | Closed: ' || rec.closed_crimes);
    END LOOP;
    
    DBMS_OUTPUT.PUT_LINE('');
    DBMS_OUTPUT.PUT_LINE('========================================');
    
END VERIFY_ETL_RESULTS;
/

-- =====================================================
-- STEP 8: Execute Complete ETL Process
-- =====================================================

BEGIN
    -- Run the complete ETL
    RUN_COMPLETE_ETL;
    
    -- Verify results
    VERIFY_ETL_RESULTS;
END;
/

-- =====================================================
-- END OF ETL SCRIPT
-- =====================================================