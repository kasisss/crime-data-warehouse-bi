--------------------------------------------------------------
-- EXTENDED DATA INSERT SCRIPT FOR ANALYTICS
-- This script populates tables with comprehensive data
-- for meaningful visualizations and analysis
-- SAFE TO RUN: Only inserts data, doesn't modify table structure
--------------------------------------------------------------

SET SERVEROUTPUT ON;

--------------------------------------------------------------
-- SAFETY CHECK: Verify tables exist before proceeding
--------------------------------------------------------------
DECLARE
    v_count INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_count FROM user_tables WHERE table_name = 'DIM_TIME';
    IF v_count = 0 THEN
        RAISE_APPLICATION_ERROR(-20001, 'ERROR: dim_time table does not exist. Run sql.sql or insert.sql first!');
    END IF;
    DBMS_OUTPUT.PUT_LINE('Safety check passed - tables exist');
END;
/

--------------------------------------------------------------
-- CLEAR EXISTING DATA (SAFE - only deletes data, not tables)
--------------------------------------------------------------
BEGIN
    DELETE FROM fact_closed_crimes;
    DELETE FROM dim_time;
    DELETE FROM dim_station;
    DELETE FROM dim_crime_type;
    DELETE FROM dim_officer;
    
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Existing data cleared');
END;
/

--------------------------------------------------------------
-- INSERT DIMENSION DATA
--------------------------------------------------------------

-- DIM_TIME: Full year 2024-2025 data (365 days)
DECLARE
    v_time_id INTEGER := 1;
    v_date DATE := TO_DATE('2024-01-01', 'YYYY-MM-DD');
    v_day INTEGER;
    v_month INTEGER;
    v_year INTEGER;
    v_quarter INTEGER;
    v_day_of_week VARCHAR2(15);
BEGIN
    FOR i IN 1..365 LOOP
        v_day := EXTRACT(DAY FROM v_date);
        v_month := EXTRACT(MONTH FROM v_date);
        v_year := EXTRACT(YEAR FROM v_date);
        v_quarter := CEIL(v_month / 3);
        v_day_of_week := TO_CHAR(v_date, 'Day');
        
        INSERT INTO dim_time VALUES (
            v_time_id,
            v_day,
            v_month,
            v_year,
            v_quarter,
            TRIM(v_day_of_week)
        );
        
        v_time_id := v_time_id + 1;
        v_date := v_date + 1;
    END LOOP;
    
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Inserted ' || (v_time_id - 1) || ' time records');
END;
/

-- DIM_STATION: 15 Police Stations across different regions
BEGIN
    INSERT INTO dim_station VALUES (1, 'Central Police Station', 'North Region');
    INSERT INTO dim_station VALUES (2, 'West End Station', 'West Region');
    INSERT INTO dim_station VALUES (3, 'East Side Station', 'East Region');
    INSERT INTO dim_station VALUES (4, 'South Bay Station', 'South Region');
    INSERT INTO dim_station VALUES (5, 'Downtown Precinct', 'Central Region');
    INSERT INTO dim_station VALUES (6, 'Harbor Station', 'Coastal Region');
    INSERT INTO dim_station VALUES (7, 'Airport Security Station', 'North Region');
    INSERT INTO dim_station VALUES (8, 'Industrial Zone Station', 'West Region');
    INSERT INTO dim_station VALUES (9, 'University District Station', 'East Region');
    INSERT INTO dim_station VALUES (10, 'Suburban Station Alpha', 'South Region');
    INSERT INTO dim_station VALUES (11, 'Metro Station', 'Central Region');
    INSERT INTO dim_station VALUES (12, 'Riverside Station', 'Coastal Region');
    INSERT INTO dim_station VALUES (13, 'Mountain View Station', 'North Region');
    INSERT INTO dim_station VALUES (14, 'City Center Station', 'Central Region');
    INSERT INTO dim_station VALUES (15, 'Border Station', 'South Region');
    
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Inserted 15 station records');
END;
/

-- DIM_CRIME_TYPE: 12 Different Crime Types
BEGIN
    INSERT INTO dim_crime_type VALUES (1, 'Robbery');
    INSERT INTO dim_crime_type VALUES (2, 'Assault');
    INSERT INTO dim_crime_type VALUES (3, 'Burglary');
    INSERT INTO dim_crime_type VALUES (4, 'Vandalism');
    INSERT INTO dim_crime_type VALUES (5, 'Theft');
    INSERT INTO dim_crime_type VALUES (6, 'Fraud');
    INSERT INTO dim_crime_type VALUES (7, 'Drug Offense');
    INSERT INTO dim_crime_type VALUES (8, 'Vehicle Theft');
    INSERT INTO dim_crime_type VALUES (9, 'Domestic Violence');
    INSERT INTO dim_crime_type VALUES (10, 'Cybercrime');
    INSERT INTO dim_crime_type VALUES (11, 'Arson');
    INSERT INTO dim_crime_type VALUES (12, 'Homicide');
    
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Inserted 12 crime type records');
END;
/

-- DIM_OFFICER: 25 Officers with various ranks
BEGIN
    INSERT INTO dim_officer VALUES (1, 'John Doe', 'Sergeant');
    INSERT INTO dim_officer VALUES (2, 'Jane Smith', 'Lieutenant');
    INSERT INTO dim_officer VALUES (3, 'Michael Brown', 'Detective');
    INSERT INTO dim_officer VALUES (4, 'Sarah Johnson', 'Captain');
    INSERT INTO dim_officer VALUES (5, 'Robert Davis', 'Sergeant');
    INSERT INTO dim_officer VALUES (6, 'Emily Wilson', 'Detective');
    INSERT INTO dim_officer VALUES (7, 'David Martinez', 'Lieutenant');
    INSERT INTO dim_officer VALUES (8, 'Lisa Anderson', 'Sergeant');
    INSERT INTO dim_officer VALUES (9, 'James Taylor', 'Detective');
    INSERT INTO dim_officer VALUES (10, 'Maria Garcia', 'Captain');
    INSERT INTO dim_officer VALUES (11, 'William Moore', 'Lieutenant');
    INSERT INTO dim_officer VALUES (12, 'Jennifer Thomas', 'Sergeant');
    INSERT INTO dim_officer VALUES (13, 'Christopher Lee', 'Detective');
    INSERT INTO dim_officer VALUES (14, 'Patricia White', 'Captain');
    INSERT INTO dim_officer VALUES (15, 'Daniel Harris', 'Lieutenant');
    INSERT INTO dim_officer VALUES (16, 'Linda Clark', 'Sergeant');
    INSERT INTO dim_officer VALUES (17, 'Matthew Lewis', 'Detective');
    INSERT INTO dim_officer VALUES (18, 'Barbara Robinson', 'Captain');
    INSERT INTO dim_officer VALUES (19, 'Joseph Walker', 'Lieutenant');
    INSERT INTO dim_officer VALUES (20, 'Susan Hall', 'Sergeant');
    INSERT INTO dim_officer VALUES (21, 'Thomas Allen', 'Detective');
    INSERT INTO dim_officer VALUES (22, 'Karen Young', 'Captain');
    INSERT INTO dim_officer VALUES (23, 'Charles King', 'Lieutenant');
    INSERT INTO dim_officer VALUES (24, 'Nancy Wright', 'Sergeant');
    INSERT INTO dim_officer VALUES (25, 'Steven Lopez', 'Detective');
    
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Inserted 25 officer records');
END;
/

BEGIN
    DBMS_OUTPUT.PUT_LINE('========================================');
    DBMS_OUTPUT.PUT_LINE('Dimension tables populated successfully');
    DBMS_OUTPUT.PUT_LINE('========================================');
END;
/

--------------------------------------------------------------
-- INSERT FACT DATA (500+ Records)
-- Realistic distribution across time, stations, crime types, and officers
--------------------------------------------------------------

DECLARE
    v_fact_id INTEGER := 1;
    v_time_id INTEGER;
    v_station_id INTEGER;
    v_crime_type_id INTEGER;
    v_officer_id INTEGER;
    v_closed_crimes INTEGER;
    v_random_seed INTEGER;
BEGIN
    DBMS_OUTPUT.PUT_LINE('Generating 500 fact records...');
    
    -- Generate 500 fact records with varied patterns
    FOR i IN 1..500 LOOP
        -- Random time from available time dimension (1-365)
        v_time_id := TRUNC(DBMS_RANDOM.VALUE(1, 366));
        
        -- Random station (1-15)
        v_station_id := TRUNC(DBMS_RANDOM.VALUE(1, 16));
        
        -- Random crime type (1-12)
        v_crime_type_id := TRUNC(DBMS_RANDOM.VALUE(1, 13));
        
        -- Random officer (1-25)
        v_officer_id := TRUNC(DBMS_RANDOM.VALUE(1, 26));
        
        -- Random closed crimes (1-50, weighted towards lower numbers)
        v_random_seed := TRUNC(DBMS_RANDOM.VALUE(1, 101));
        IF v_random_seed <= 40 THEN
            v_closed_crimes := TRUNC(DBMS_RANDOM.VALUE(1, 6));  -- 40% are 1-5 cases
        ELSIF v_random_seed <= 70 THEN
            v_closed_crimes := TRUNC(DBMS_RANDOM.VALUE(6, 16)); -- 30% are 6-15 cases
        ELSIF v_random_seed <= 90 THEN
            v_closed_crimes := TRUNC(DBMS_RANDOM.VALUE(16, 31)); -- 20% are 16-30 cases
        ELSE
            v_closed_crimes := TRUNC(DBMS_RANDOM.VALUE(31, 51)); -- 10% are 31-50 cases
        END IF;
        
        INSERT INTO fact_closed_crimes VALUES (
            v_fact_id,
            v_time_id,
            v_station_id,
            v_crime_type_id,
            v_officer_id,
            v_closed_crimes,
            v_time_id,      -- fk1_time_id
            v_crime_type_id, -- fk2_crime_type_id
            v_officer_id,    -- fk3_officer_id
            v_station_id     -- fk4_station_id
        );
        
        v_fact_id := v_fact_id + 1;
        
        -- Commit every 100 records
        IF MOD(i, 100) = 0 THEN
            COMMIT;
            DBMS_OUTPUT.PUT_LINE('  Inserted ' || i || ' records...');
        END IF;
    END LOOP;
    
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Inserted ' || (v_fact_id - 1) || ' fact records');
END;
/

--------------------------------------------------------------
-- VERIFICATION QUERIES
--------------------------------------------------------------

DECLARE
    v_count INTEGER;
BEGIN
    DBMS_OUTPUT.PUT_LINE(' ');
    DBMS_OUTPUT.PUT_LINE('========================================');
    DBMS_OUTPUT.PUT_LINE('DATA POPULATION SUMMARY');
    DBMS_OUTPUT.PUT_LINE('========================================');
    
    SELECT COUNT(*) INTO v_count FROM dim_time;
    DBMS_OUTPUT.PUT_LINE('Time Dimension: ' || v_count || ' records');
    
    SELECT COUNT(*) INTO v_count FROM dim_station;
    DBMS_OUTPUT.PUT_LINE('Station Dimension: ' || v_count || ' records');
    
    SELECT COUNT(*) INTO v_count FROM dim_crime_type;
    DBMS_OUTPUT.PUT_LINE('Crime Type Dimension: ' || v_count || ' records');
    
    SELECT COUNT(*) INTO v_count FROM dim_officer;
    DBMS_OUTPUT.PUT_LINE('Officer Dimension: ' || v_count || ' records');
    
    SELECT COUNT(*) INTO v_count FROM fact_closed_crimes;
    DBMS_OUTPUT.PUT_LINE('Fact Table: ' || v_count || ' records');
    
    DBMS_OUTPUT.PUT_LINE('========================================');
    DBMS_OUTPUT.PUT_LINE('DATA LOAD COMPLETE!');
    DBMS_OUTPUT.PUT_LINE('========================================');
END;
/

--------------------------------------------------------------
-- SAMPLE ANALYTICAL QUERIES FOR TESTING CHARTS
--------------------------------------------------------------

-- Query 1: Total closed crimes by region
BEGIN
    DBMS_OUTPUT.PUT_LINE(' ');
    DBMS_OUTPUT.PUT_LINE('Sample Query 1: Crimes by Region');
    DBMS_OUTPUT.PUT_LINE('----------------------------------');
END;
/

SELECT 
    s.region,
    SUM(f.closed_crimes) as total_crimes
FROM fact_closed_crimes f
JOIN dim_station s ON f.fk4_station_id = s.station_id
GROUP BY s.region
ORDER BY total_crimes DESC;

-- Query 2: Total closed crimes by crime type
BEGIN
    DBMS_OUTPUT.PUT_LINE(' ');
    DBMS_OUTPUT.PUT_LINE('Sample Query 2: Crimes by Type');
    DBMS_OUTPUT.PUT_LINE('----------------------------------');
END;
/

SELECT 
    ct.crime_type,
    SUM(f.closed_crimes) as total_crimes
FROM fact_closed_crimes f
JOIN dim_crime_type ct ON f.fk2_crime_type_id = ct.crime_type_id
GROUP BY ct.crime_type
ORDER BY total_crimes DESC;

-- Query 3: Monthly trends
BEGIN
    DBMS_OUTPUT.PUT_LINE(' ');
    DBMS_OUTPUT.PUT_LINE('Sample Query 3: Monthly Trends');
    DBMS_OUTPUT.PUT_LINE('----------------------------------');
END;
/

SELECT 
    t.month,
    t.year,
    SUM(f.closed_crimes) as total_crimes
FROM fact_closed_crimes f
JOIN dim_time t ON f.fk1_time_id = t.time_id
GROUP BY t.year, t.month
ORDER BY t.year, t.month;

--------------------------------------------------------------
-- END OF SCRIPT
--------------------------------------------------------------