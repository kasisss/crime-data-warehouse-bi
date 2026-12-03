ASSIGNMENT 2 – TASK 2: DATA PRODUCT (PL/SQL)
-- Student  : Kasis Panta
-- Project  : Police Crime Closure Analytics Data Mart
-- Use Case : Track and report on closed crimes across stations,
--            crime types, officers and time periods


SET SERVEROUTPUT ON SIZE UNLIMITED;


-- SECTION 1: STANDALONE FUNCTION
-- Name   : get_station_closure_rate
-

CREATE OR REPLACE FUNCTION get_station_closure_rate (
    p_station_id  IN  INTEGER,
    p_year        IN  INTEGER
)
RETURN NUMBER
IS
    v_avg_closure  NUMBER := 0;
    v_count        INTEGER := 0;
BEGIN
    -- Check data exists for this station + year combination
    SELECT COUNT(*)
      INTO v_count
      FROM fact_closed_crimes f
      JOIN dim_time           t  ON f.fk1_time_id    = t.time_id
      JOIN dim_station        s  ON f.fk4_station_id = s.station_id
     WHERE s.station_id = p_station_id
       AND t.year        = p_year;

    -- Data quality: if no matching rows, return 0 rather than error
    IF v_count = 0 THEN
        DBMS_OUTPUT.PUT_LINE(
            'WARNING: No data found for station_id='
            || p_station_id || ' in year=' || p_year
        );
        RETURN 0;
    END IF;

    -- Calculate efficiency ratio  (total closed / total records)
    SELECT ROUND( SUM(f.closed_crimes) / COUNT(f.fact_id), 2 )
      INTO v_avg_closure
      FROM fact_closed_crimes f
      JOIN dim_time           t  ON f.fk1_time_id    = t.time_id
      JOIN dim_station        s  ON f.fk4_station_id = s.station_id
     WHERE s.station_id = p_station_id
       AND t.year        = p_year;

    RETURN NVL(v_avg_closure, 0);   -- NVL guards against NULL result

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RETURN 0;
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('ERROR in get_station_closure_rate: ' || SQLERRM);
        RETURN -1;   -- Signals a runtime error to the caller
END get_station_closure_rate;
/


-- ============================================================
-- SECTION 2: STANDALONE PROCEDURE
-- Name   : generate_kpi_report
-- Purpose: Prints a formatted KPI summary to DBMS_OUTPUT for
--          a given year.  For each station it shows:
--            - total closed crimes
--            - efficiency ratio (avg per record)
--            - KPI status  MET / NOT MET  vs a threshold
--          Also logs the run in PROCESS_LOG.
-- Input  : p_year          - reporting year
--          p_target_ratio  - minimum efficiency ratio to be
--                            considered KPI MET (default = 10)
-- ============================================================

CREATE OR REPLACE PROCEDURE generate_kpi_report (
    p_year         IN INTEGER,
    p_target_ratio IN NUMBER DEFAULT 10
)
IS
    -- Cursor: one row per station for the chosen year
    CURSOR c_stations IS
        SELECT  s.station_id,
                s.station_name,
                s.region,
                COUNT(f.fact_id)           AS total_records,
                SUM(f.closed_crimes)       AS total_closed,
                ROUND( SUM(f.closed_crimes)
                       / NULLIF(COUNT(f.fact_id), 0), 2 )
                                           AS efficiency_ratio
          FROM  fact_closed_crimes f
          JOIN  dim_station s ON f.fk4_station_id = s.station_id
          JOIN  dim_time    t ON f.fk1_time_id    = t.time_id
         WHERE  t.year = p_year
         GROUP  BY s.station_id, s.station_name, s.region
         ORDER  BY total_closed DESC;

    v_kpi_status     VARCHAR2(10);
    v_grand_total    INTEGER  := 0;
    v_met_count      INTEGER  := 0;
    v_not_met_count  INTEGER  := 0;
    v_start_time     TIMESTAMP := SYSTIMESTAMP;
    v_log_id         INTEGER;

BEGIN
    -- -------------------------------------------------------
    -- Get next PROCESS_LOG id safely
    -- -------------------------------------------------------
    BEGIN
        SELECT NVL(MAX(process_id), 0) + 1
          INTO v_log_id
          FROM PROCESS_LOG;
    EXCEPTION
        WHEN OTHERS THEN
            v_log_id := 1;   -- PROCESS_LOG may not exist yet
    END;

    -- -------------------------------------------------------
    -- Print report header
    -- -------------------------------------------------------
    DBMS_OUTPUT.PUT_LINE('=========================================');
    DBMS_OUTPUT.PUT_LINE('  CRIME CLOSURE KPI REPORT  –  Year: ' || p_year);
    DBMS_OUTPUT.PUT_LINE('  KPI Target Efficiency Ratio : '
                         || p_target_ratio || ' closed per record');
    DBMS_OUTPUT.PUT_LINE('=========================================');
    DBMS_OUTPUT.PUT_LINE(
        RPAD('Station',35) || RPAD('Region',15)
        || LPAD('Closed',8)  || LPAD('Ratio',8) || '  Status'
    );
    DBMS_OUTPUT.PUT_LINE(RPAD('-', 75, '-'));

    -- -------------------------------------------------------
    -- Loop through each station and evaluate KPI
    -- -------------------------------------------------------
    FOR r IN c_stations LOOP

        -- Determine KPI status
        IF r.efficiency_ratio >= p_target_ratio THEN
            v_kpi_status    := 'MET';
            v_met_count     := v_met_count + 1;
        ELSE
            v_kpi_status    := 'NOT MET';
            v_not_met_count := v_not_met_count + 1;
        END IF;

        v_grand_total := v_grand_total + NVL(r.total_closed, 0);

        -- Print one row per station
        DBMS_OUTPUT.PUT_LINE(
            RPAD(r.station_name, 35)
            || RPAD(r.region, 15)
            || LPAD(r.total_closed,  8)
            || LPAD(r.efficiency_ratio, 8)
            || '  ' || v_kpi_status
        );
    END LOOP;

    -- -------------------------------------------------------
    -- Print summary footer
    -- -------------------------------------------------------
    DBMS_OUTPUT.PUT_LINE(RPAD('-', 75, '-'));
    DBMS_OUTPUT.PUT_LINE('  Grand Total Closed Crimes : ' || v_grand_total);
    DBMS_OUTPUT.PUT_LINE('  Stations KPI MET          : ' || v_met_count);
    DBMS_OUTPUT.PUT_LINE('  Stations KPI NOT MET      : ' || v_not_met_count);
    DBMS_OUTPUT.PUT_LINE('=========================================');

    -- -------------------------------------------------------
    -- Log successful run to PROCESS_LOG (if table exists)
    -- -------------------------------------------------------
    BEGIN
        INSERT INTO PROCESS_LOG (
            process_id, process_name, start_time, end_time,
            rows_processed, status
        ) VALUES (
            v_log_id,
            'generate_kpi_report_' || p_year,
            v_start_time,
            SYSTIMESTAMP,
            v_met_count + v_not_met_count,
            'SUCCESS'
        );
        COMMIT;
    EXCEPTION
        WHEN OTHERS THEN
            NULL;  -- Do not fail report if logging table is unavailable
    END;

EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('ERROR in generate_kpi_report: ' || SQLERRM);
        -- Log failure
        BEGIN
            INSERT INTO PROCESS_LOG (
                process_id, process_name, start_time, end_time,
                rows_processed, status
            ) VALUES (
                v_log_id, 'generate_kpi_report_' || p_year,
                v_start_time, SYSTIMESTAMP, 0, 'FAILED'
            );
            COMMIT;
        EXCEPTION WHEN OTHERS THEN NULL;
        END;
END generate_kpi_report;
/


-- ============================================================
-- SECTION 3: PACKAGE
-- Name : crime_analytics_pkg
-- Purpose: Bundles all analytics routines into one named unit.
--          Includes the function and procedure above plus two
--          additional utility functions for richer reporting.
-- ============================================================

-- ------------------------------------------------------------
-- 3A. PACKAGE SPECIFICATION  (public interface)
-- ------------------------------------------------------------
CREATE OR REPLACE PACKAGE crime_analytics_pkg AS

    -- --------------------------------------------------------
    -- FUNCTION: get_station_closure_rate
    -- Returns average closed crimes per record for a station
    -- and year.  Returns 0 if no data; -1 on error.
    -- --------------------------------------------------------
    FUNCTION get_station_closure_rate (
        p_station_id  IN INTEGER,
        p_year        IN INTEGER
    ) RETURN NUMBER;

    -- --------------------------------------------------------
    -- FUNCTION: get_top_crime_type
    -- Returns the name of the crime type with the most closed
    -- crimes in a given year. Returns 'UNKNOWN' if no data.
    -- --------------------------------------------------------
    FUNCTION get_top_crime_type (
        p_year IN INTEGER
    ) RETURN VARCHAR2;

    -- --------------------------------------------------------
    -- FUNCTION: get_officer_closed_count
    -- Returns total closed crimes handled by a specific officer
    -- across all time. Returns 0 if officer not found.
    -- --------------------------------------------------------
    FUNCTION get_officer_closed_count (
        p_officer_id IN INTEGER
    ) RETURN NUMBER;

    -- --------------------------------------------------------
    -- PROCEDURE: generate_kpi_report
 
    PROCEDURE generate_kpi_report (
        p_year         IN INTEGER,
        p_target_ratio IN NUMBER DEFAULT 10
    );

END crime_analytics_pkg;
/


-- ------------------------------------------------------------
-- 3B. PACKAGE BODY  (implementation)
-- ------------------------------------------------------------
CREATE OR REPLACE PACKAGE BODY crime_analytics_pkg AS

    -- ========================================================
    -- FUNCTION: get_station_closure_rate
    -- ========================================================
    FUNCTION get_station_closure_rate (
        p_station_id  IN INTEGER,
        p_year        IN INTEGER
    ) RETURN NUMBER
    IS
        v_avg_closure  NUMBER  := 0;
        v_count        INTEGER := 0;
    BEGIN
        -- Data quality check: validate inputs are positive
        IF p_station_id IS NULL OR p_year IS NULL
           OR p_station_id <= 0 OR p_year < 2000 THEN
            DBMS_OUTPUT.PUT_LINE(
                'ERROR: Invalid input – station_id='
                || p_station_id || ', year=' || p_year
            );
            RETURN -1;
        END IF;

        SELECT COUNT(*)
          INTO v_count
          FROM fact_closed_crimes f
          JOIN dim_time    t ON f.fk1_time_id    = t.time_id
          JOIN dim_station s ON f.fk4_station_id = s.station_id
         WHERE s.station_id = p_station_id
           AND t.year        = p_year;

        IF v_count = 0 THEN
            RETURN 0;
        END IF;

        SELECT ROUND( SUM(f.closed_crimes)
                      / NULLIF(COUNT(f.fact_id), 0), 2 )
          INTO v_avg_closure
          FROM fact_closed_crimes f
          JOIN dim_time    t ON f.fk1_time_id    = t.time_id
          JOIN dim_station s ON f.fk4_station_id = s.station_id
         WHERE s.station_id = p_station_id
           AND t.year        = p_year;

        RETURN NVL(v_avg_closure, 0);

    EXCEPTION
        WHEN NO_DATA_FOUND THEN RETURN 0;
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE(
                'ERROR get_station_closure_rate: ' || SQLERRM
            );
            RETURN -1;
    END get_station_closure_rate;


    -- ========================================================
    -- FUNCTION: get_top_crime_type
    -- Returns the crime type name with highest total closures
    -- in the given year.  Transformation: INITCAP applied to
    -- normalise any mixed-case crime_type values in source data.
    -- ========================================================
    FUNCTION get_top_crime_type (
        p_year IN INTEGER
    ) RETURN VARCHAR2
    IS
        v_top_crime  VARCHAR2(50) := 'UNKNOWN';
    BEGIN
        -- Data quality: return UNKNOWN for invalid year
        IF p_year IS NULL OR p_year < 2000 THEN
            RETURN 'UNKNOWN';
        END IF;

        -- Transformation: INITCAP standardises crime_type text
        SELECT INITCAP(ct.crime_type)
          INTO v_top_crime
          FROM fact_closed_crimes f
          JOIN dim_time       t  ON f.fk1_time_id      = t.time_id
          JOIN dim_crime_type ct ON f.fk2_crime_type_id = ct.crime_type_id
         WHERE t.year = p_year
         GROUP BY ct.crime_type
         ORDER BY SUM(f.closed_crimes) DESC
         FETCH FIRST 1 ROW ONLY;

        RETURN v_top_crime;

    EXCEPTION
        WHEN NO_DATA_FOUND THEN RETURN 'UNKNOWN';
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE(
                'ERROR get_top_crime_type: ' || SQLERRM
            );
            RETURN 'ERROR';
    END get_top_crime_type;


    -- ========================================================
    -- FUNCTION: get_officer_closed_count
    -- Returns total closed crimes for one officer (all years).
    -- ========================================================
    FUNCTION get_officer_closed_count (
        p_officer_id IN INTEGER
    ) RETURN NUMBER
    IS
        v_total  NUMBER := 0;
    BEGIN
        -- Data quality: NULL or zero officer_id is invalid
        IF p_officer_id IS NULL OR p_officer_id <= 0 THEN
            DBMS_OUTPUT.PUT_LINE(
                'WARNING: Invalid officer_id=' || p_officer_id
            );
            RETURN 0;
        END IF;

        SELECT NVL( SUM(f.closed_crimes), 0 )
          INTO v_total
          FROM fact_closed_crimes f
         WHERE f.fk3_officer_id = p_officer_id;

        RETURN v_total;

    EXCEPTION
        WHEN NO_DATA_FOUND THEN RETURN 0;
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE(
                'ERROR get_officer_closed_count: ' || SQLERRM
            );
            RETURN -1;
    END get_officer_closed_count;


    -- ========================================================
    -- PROCEDURE: generate_kpi_report
    -- ========================================================
    PROCEDURE generate_kpi_report (
        p_year         IN INTEGER,
        p_target_ratio IN NUMBER DEFAULT 10
    )
    IS
        CURSOR c_stations IS
            SELECT  s.station_id,
                    s.station_name,
                    s.region,
                    COUNT(f.fact_id)     AS total_records,
                    SUM(f.closed_crimes) AS total_closed,
                    ROUND( SUM(f.closed_crimes)
                           / NULLIF(COUNT(f.fact_id), 0), 2 )
                                         AS efficiency_ratio
              FROM  fact_closed_crimes f
              JOIN  dim_station s ON f.fk4_station_id = s.station_id
              JOIN  dim_time    t ON f.fk1_time_id    = t.time_id
             WHERE  t.year = p_year
             GROUP  BY s.station_id, s.station_name, s.region
             ORDER  BY total_closed DESC;

        v_kpi_status     VARCHAR2(10);
        v_grand_total    INTEGER   := 0;
        v_met_count      INTEGER   := 0;
        v_not_met_count  INTEGER   := 0;
        v_start_time     TIMESTAMP := SYSTIMESTAMP;
        v_log_id         INTEGER;

    BEGIN
        -- Input validation (data quality)
        IF p_year IS NULL OR p_year < 2000 THEN
            DBMS_OUTPUT.PUT_LINE('ERROR: Invalid year supplied: ' || p_year);
            RETURN;
        END IF;

        -- Derive log ID
        BEGIN
            SELECT NVL(MAX(process_id), 0) + 1
              INTO v_log_id FROM PROCESS_LOG;
        EXCEPTION WHEN OTHERS THEN v_log_id := 1;
        END;

        -- Report header
        DBMS_OUTPUT.PUT_LINE('=========================================');
        DBMS_OUTPUT.PUT_LINE('  CRIME CLOSURE KPI REPORT  –  Year: ' || p_year);
        DBMS_OUTPUT.PUT_LINE('  KPI Target Efficiency Ratio : '
                             || p_target_ratio || ' closed per record');
        DBMS_OUTPUT.PUT_LINE('=========================================');
        DBMS_OUTPUT.PUT_LINE(
            RPAD('Station', 35)  || RPAD('Region', 15)
            || LPAD('Closed', 8) || LPAD('Ratio', 8) || '  Status'
        );
        DBMS_OUTPUT.PUT_LINE(RPAD('-', 75, '-'));

        -- Station loop
        FOR r IN c_stations LOOP
            IF r.efficiency_ratio >= p_target_ratio THEN
                v_kpi_status    := 'MET';
                v_met_count     := v_met_count + 1;
            ELSE
                v_kpi_status    := 'NOT MET';
                v_not_met_count := v_not_met_count + 1;
            END IF;

            v_grand_total := v_grand_total + NVL(r.total_closed, 0);

            DBMS_OUTPUT.PUT_LINE(
                RPAD(r.station_name, 35)
                || RPAD(r.region, 15)
                || LPAD(r.total_closed,       8)
                || LPAD(r.efficiency_ratio,   8)
                || '  ' || v_kpi_status
            );
        END LOOP;

        -- Footer
        DBMS_OUTPUT.PUT_LINE(RPAD('-', 75, '-'));
        DBMS_OUTPUT.PUT_LINE('  Grand Total Closed Crimes : ' || v_grand_total);
        DBMS_OUTPUT.PUT_LINE('  Stations KPI MET          : ' || v_met_count);
        DBMS_OUTPUT.PUT_LINE('  Stations KPI NOT MET      : ' || v_not_met_count);
        DBMS_OUTPUT.PUT_LINE('  Top Crime Type (this year): '
                             || get_top_crime_type(p_year));   -- calls own function
        DBMS_OUTPUT.PUT_LINE('=========================================');

        -- Log to PROCESS_LOG
        BEGIN
            INSERT INTO PROCESS_LOG (
                process_id, process_name, start_time, end_time,
                rows_processed, status
            ) VALUES (
                v_log_id,
                'PKG_KPI_REPORT_' || p_year,
                v_start_time, SYSTIMESTAMP,
                v_met_count + v_not_met_count,
                'SUCCESS'
            );
            COMMIT;
        EXCEPTION WHEN OTHERS THEN NULL;
        END;

    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('ERROR in generate_kpi_report: ' || SQLERRM);
            BEGIN
                INSERT INTO PROCESS_LOG (
                    process_id, process_name, start_time, end_time,
                    rows_processed, status
                ) VALUES (
                    v_log_id, 'PKG_KPI_REPORT_' || p_year,
                    v_start_time, SYSTIMESTAMP, 0, 'FAILED'
                );
                COMMIT;
            EXCEPTION WHEN OTHERS THEN NULL;
            END;
    END generate_kpi_report;

END crime_analytics_pkg;
/


-- ============================================================
-- SECTION 4: TEST / EXECUTION CALLS
-- Run these blocks one at a time in Oracle APEX / SQL*Plus
-- after the package has compiled successfully.
-- ============================================================

-- ---- TEST 1: Standalone function ----
-- Returns efficiency ratio for station 1 in 2024
DECLARE
    v_result NUMBER;
BEGIN
    v_result := get_station_closure_rate(1, 2024);
    DBMS_OUTPUT.PUT_LINE(
        'Station 1 efficiency ratio (2024): ' || v_result
    );
END;
/

-- ---- TEST 2: Standalone procedure ----
-- Prints full KPI report for 2024 with default target = 10
BEGIN
    generate_kpi_report(2024);
END;
/

-- ---- TEST 3: Package function – closure rate ----
DECLARE
    v_result NUMBER;
BEGIN
    v_result := crime_analytics_pkg.get_station_closure_rate(5, 2024);
    DBMS_OUTPUT.PUT_LINE(
        'PKG – Station 5 efficiency ratio (2024): ' || v_result
    );
END;
/

-- ---- TEST 4: Package function – top crime type ----
DECLARE
    v_crime VARCHAR2(50);
BEGIN
    v_crime := crime_analytics_pkg.get_top_crime_type(2024);
    DBMS_OUTPUT.PUT_LINE('Top crime type in 2024: ' || v_crime);
END;
/

-- ---- TEST 5: Package function – officer total ----
DECLARE
    v_total NUMBER;
BEGIN
    v_total := crime_analytics_pkg.get_officer_closed_count(3);
    DBMS_OUTPUT.PUT_LINE(
        'Officer 3 (Michael Brown) total closed crimes: ' || v_total
    );
END;
/

-- ---- TEST 6: Package procedure – KPI report (custom target) ----
BEGIN
    crime_analytics_pkg.generate_kpi_report(
        p_year         => 2024,
        p_target_ratio => 12    -- stricter KPI target
    );
END;
/

-- ---- TEST 7: Data quality – invalid inputs ----
DECLARE
    v_r1 NUMBER;
    v_r2 NUMBER;
    v_r3 VARCHAR2(50);
BEGIN
    -- NULL station_id → should return -1
    v_r1 := crime_analytics_pkg.get_station_closure_rate(NULL, 2024);
    DBMS_OUTPUT.PUT_LINE('NULL station_id result: ' || v_r1);

    -- Invalid officer_id → should return 0
    v_r2 := crime_analytics_pkg.get_officer_closed_count(-99);
    DBMS_OUTPUT.PUT_LINE('Invalid officer_id result: ' || v_r2);

    -- Year before 2000 → should return UNKNOWN
    v_r3 := crime_analytics_pkg.get_top_crime_type(1990);
    DBMS_OUTPUT.PUT_LINE('Year 1990 top crime type: ' || v_r3);
END;
/

-- ---- TEST 8: Verify PROCESS_LOG was populated ----
SELECT process_id, process_name, records_processed, status, end_time
  FROM PROCESS_LOG
 ORDER BY process_id DESC
 FETCH FIRST 5 ROWS ONLY;
-- ============================================================
-- END OF TASK 2 – DATA PRODUCT SCRIPT
-- ============================================================
