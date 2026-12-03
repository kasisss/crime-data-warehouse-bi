--------------------------------------------------------------
-- Drop Staging Sequences
-- All existing sequences related to staging tables are dropped
--------------------------------------------------------------
DROP SEQUENCE STG_TIME_SEQ;
DROP SEQUENCE STG_STATION_SEQ;
DROP SEQUENCE STG_CRIME_TYPE_SEQ;
DROP SEQUENCE STG_OFFICER_SEQ;
DROP SEQUENCE STG_CLOSED_CRIMES_SEQ;


DROP TABLE STG_TIME;
DROP TABLE STG_STATION;
DROP TABLE STG_CRIME_TYPE;
DROP TABLE STG_OFFICER;
DROP TABLE STG_CLOSED_CRIMES;



--------------------------------------------------------------
-- Recreating Sequences:


CREATE SEQUENCE STG_TIME_SEQ
    START WITH 1
    INCREMENT BY 1
    NOCACHE
    NOCYCLE;

CREATE SEQUENCE STG_STATION_SEQ
    START WITH 1
    INCREMENT BY 1
    NOCACHE
    NOCYCLE;

CREATE SEQUENCE STG_CRIME_TYPE_SEQ
    START WITH 1
    INCREMENT BY 1
    NOCACHE
    NOCYCLE;

CREATE SEQUENCE STG_OFFICER_SEQ
    START WITH 1
    INCREMENT BY 1
    NOCACHE
    NOCYCLE;

CREATE SEQUENCE STG_CLOSED_CRIMES_SEQ
    START WITH 1
    INCREMENT BY 1
    NOCACHE
    NOCYCLE;

--------------------------------------------------------------
-- End of Sequence Creation
--------------------------------------------------------------


--------------------------------------------------------------
-- Creating New Staging Tables
-- The staging tables are recreated with updated structures to handle new data.
-- Primary keys are defined for data integrity.
--------------------------------------------------------------

-- Create STG_TIME table
CREATE TABLE STG_TIME(
    TIME_ID INTEGER NOT NULL,
    DAY INTEGER,
    MONTH INTEGER,
    YEAR INTEGER,
    QUARTER INTEGER,
    DAY_OF_WEEK VARCHAR(15),
    CONSTRAINT PK_STG_TIME PRIMARY KEY (TIME_ID)
);

-- Create STG_STATION table
CREATE TABLE STG_STATION(
    STATION_ID INTEGER NOT NULL,
    STATION_NAME VARCHAR(100),
    REGION VARCHAR(100),
    CONSTRAINT PK_STG_STATION PRIMARY KEY (STATION_ID)
);

-- Create STG_CRIME_TYPE table
CREATE TABLE STG_CRIME_TYPE(
    CRIME_TYPE_ID INTEGER NOT NULL,
    CRIME_TYPE VARCHAR(50),
    STATUS VARCHAR(20),
    LOCATION VARCHAR(100),
    CONSTRAINT PK_STG_CRIME_TYPE PRIMARY KEY (CRIME_TYPE_ID)
);

-- Create STG_OFFICER table
CREATE TABLE STG_OFFICER(
    OFFICER_ID INTEGER NOT NULL,
    OFFICER_NAME VARCHAR(100),
    RANK VARCHAR(50),
    DEPARTMENT VARCHAR(100),
    CONSTRAINT PK_STG_OFFICER PRIMARY KEY (OFFICER_ID)
);

-- Create STG_CLOSED_CRIMES table
CREATE TABLE STG_CLOSED_CRIMES(
    FACT_ID INTEGER NOT NULL,
    TIME_ID INTEGER NOT NULL,
    STATION_ID INTEGER NOT NULL,
    CRIME_TYPE_ID INTEGER NOT NULL,
    OFFICER_ID INTEGER NOT NULL,
    CLOSED_CRIMES INTEGER,
    FK1_TIME_ID INTEGER NOT NULL,
    FK2_CRIME_TYPE_ID INTEGER NOT NULL,
    FK3_OFFICER_ID INTEGER NOT NULL,
    FK4_STATION_ID INTEGER NOT NULL,
    CONSTRAINT PK_STG_CLOSED_CRIMES PRIMARY KEY (FACT_ID)
);

--------------------------------------------------------------
-- End of Staging Table Creation
--------------------------------------------------------------



--------------------------------------------------------------
-- Creating and Enabling Triggers
-- Triggers automatically populate primary key fields during insert operations
--------------------------------------------------------------

-- Trigger for STG_TIME
CREATE OR REPLACE TRIGGER STG_TIME_TRIGGER
BEFORE INSERT ON STG_TIME
FOR EACH ROW
BEGIN
    :NEW.TIME_ID := STG_TIME_SEQ.NEXTVAL;
END;
/

-- Trigger for STG_STATION
CREATE OR REPLACE TRIGGER STG_STATION_TRIGGER
BEFORE INSERT ON STG_STATION
FOR EACH ROW
BEGIN
    :NEW.STATION_ID := STG_STATION_SEQ.NEXTVAL;
END;
/

-- Trigger for STG_CRIME_TYPE
CREATE OR REPLACE TRIGGER STG_CRIME_TYPE_TRIGGER
BEFORE INSERT ON STG_CRIME_TYPE
FOR EACH ROW
BEGIN
    :NEW.CRIME_TYPE_ID := STG_CRIME_TYPE_SEQ.NEXTVAL;
END;
/

-- Trigger for STG_OFFICER
CREATE OR REPLACE TRIGGER STG_OFFICER_TRIGGER
BEFORE INSERT ON STG_OFFICER
FOR EACH ROW
BEGIN
    :NEW.OFFICER_ID := STG_OFFICER_SEQ.NEXTVAL;
END;
/

-- Trigger for STG_CLOSED_CRIMES
CREATE OR REPLACE TRIGGER STG_CLOSED_CRIMES_TRIGGER
BEFORE INSERT ON STG_CLOSED_CRIMES
FOR EACH ROW
BEGIN
    :NEW.FACT_ID := STG_CLOSED_CRIMES_SEQ.NEXTVAL;
END;
/

--------------------------------------------------------------
-- Altering an Existing Trigger
-- If you need to modify a trigger, use CREATE OR REPLACE TRIGGER
-- Example: To add some logic to STG_CRIME_TYPE_TRIGGER
--------------------------------------------------------------
-- CREATE OR REPLACE TRIGGER STG_CRIME_TYPE_TRIGGER
-- BEFORE INSERT ON STG_CRIME_TYPE
-- FOR EACH ROW
-- BEGIN
--     :NEW.CRIME_TYPE_ID := STG_CRIME_TYPE_SEQ.NEXTVAL;
--     -- Additional logic can be added here
-- END;
-- /

--------------------------------------------------------------
-- End of Trigger Creation
--------------------------------------------------------------



--------------------------------------------------------------
-- 1️⃣ Create source tables with sample data
--------------------------------------------------------------

-- SOURCE_DIM_TIME
BEGIN
    EXECUTE IMMEDIATE 'CREATE TABLE SOURCE_DIM_TIME (
        day NUMBER,
        month NUMBER,
        year NUMBER,
        quarter NUMBER,
        day_of_week VARCHAR2(10)
    )';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE = -955 THEN NULL; ELSE RAISE; END IF;  -- ignore table already exists
END;
/
-- Insert sample data
INSERT INTO SOURCE_DIM_TIME VALUES(1, 1, 2025, 1, ''Monday'');
INSERT INTO SOURCE_DIM_TIME VALUES(2, 1, 2025, 1, ''Tuesday'');

-- SOURCE_DIM_STATION
BEGIN
    EXECUTE IMMEDIATE 'CREATE TABLE SOURCE_DIM_STATION (
        station_name VARCHAR2(100),
        region VARCHAR2(50)
    )';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE = -955 THEN NULL; ELSE RAISE; END IF;
END;
/
INSERT INTO SOURCE_DIM_STATION VALUES('Central Police Station', 'East');
INSERT INTO SOURCE_DIM_STATION VALUES('West Side Station', 'West');

-- SOURCE_DIM_CRIME_TYPE
BEGIN
    EXECUTE IMMEDIATE 'CREATE TABLE SOURCE_DIM_CRIME_TYPE (
        crime_type VARCHAR2(50)
    )';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE = -955 THEN NULL; ELSE RAISE; END IF;
END;
/
INSERT INTO SOURCE_DIM_CRIME_TYPE VALUES('Theft');
INSERT INTO SOURCE_DIM_CRIME_TYPE VALUES('Fraud');

-- SOURCE_DIM_OFFICER
BEGIN
    EXECUTE IMMEDIATE 'CREATE TABLE SOURCE_DIM_OFFICER (
        officer_name VARCHAR2(100),
        rank VARCHAR2(50)
    )';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE = -955 THEN NULL; ELSE RAISE; END IF;
END;
/
INSERT INTO SOURCE_DIM_OFFICER VALUES('John Doe', 'Inspector');
INSERT INTO SOURCE_DIM_OFFICER VALUES('Jane Smith', 'Sergeant');

-- SOURCE_FACT_CLOSED_CRIMES
BEGIN
    EXECUTE IMMEDIATE 'CREATE TABLE SOURCE_FACT_CLOSED_CRIMES (
        time_id NUMBER,
        station_id NUMBER,
        crime_type_id NUMBER,
        officer_id NUMBER,
        closed_crimes NUMBER
    )';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE = -955 THEN NULL; ELSE RAISE; END IF;
END;
/
INSERT INTO SOURCE_FACT_CLOSED_CRIMES VALUES(1, 1, 1, 1, 5);
INSERT INTO SOURCE_FACT_CLOSED_CRIMES VALUES(2, 2, 2, 2, 3);

COMMIT;

--------------------------------------------------------------
-- 2️⃣ Create staging tables
--------------------------------------------------------------

BEGIN
    EXECUTE IMMEDIATE 'CREATE TABLE STG_DIM_TIME (
        time_id NUMBER PRIMARY KEY,
        day NUMBER,
        month NUMBER,
        year NUMBER,
        quarter NUMBER,
        day_of_week VARCHAR2(10)
    )';
EXCEPTION WHEN OTHERS THEN IF SQLCODE=-955 THEN NULL; ELSE RAISE; END IF;
/
BEGIN
    EXECUTE IMMEDIATE 'CREATE TABLE STG_DIM_STATION (
        station_id NUMBER PRIMARY KEY,
        station_name VARCHAR2(100),
        region VARCHAR2(50)
    )';
EXCEPTION WHEN OTHERS THEN IF SQLCODE=-955 THEN NULL; ELSE RAISE; END IF;
/
BEGIN
    EXECUTE IMMEDIATE 'CREATE TABLE STG_DIM_CRIME_TYPE (
        crime_type_id NUMBER PRIMARY KEY,
        crime_type VARCHAR2(50)
    )';
EXCEPTION WHEN OTHERS THEN IF SQLCODE=-955 THEN NULL; ELSE RAISE; END IF;
/
BEGIN
    EXECUTE IMMEDIATE 'CREATE TABLE STG_DIM_OFFICER (
        officer_id NUMBER PRIMARY KEY,
        officer_name VARCHAR2(100),
        rank VARCHAR2(50)
    )';
EXCEPTION WHEN OTHERS THEN IF SQLCODE=-955 THEN NULL; ELSE RAISE; END IF;
/
BEGIN
    EXECUTE IMMEDIATE 'CREATE TABLE STG_FACT_CLOSED_CRIMES (
        fact_id NUMBER PRIMARY KEY,
        time_id NUMBER,
        station_id NUMBER,
        crime_type_id NUMBER,
        officer_id NUMBER,
        closed_crimes NUMBER,
        fk1_time_id NUMBER,
        fk2_crime_type_id NUMBER,
        fk3_officer_id NUMBER,
        fk4_station_id NUMBER
    )';
EXCEPTION WHEN OTHERS THEN IF SQLCODE=-955 THEN NULL; ELSE RAISE; END IF;
/

--------------------------------------------------------------
-- 3️⃣ Create sequences
--------------------------------------------------------------

BEGIN
    EXECUTE IMMEDIATE 'CREATE SEQUENCE STG_TIME_SEQ START WITH 1 INCREMENT BY 1';
EXCEPTION WHEN OTHERS THEN IF SQLCODE=-955 THEN NULL; ELSE RAISE; END IF;
/
BEGIN
    EXECUTE IMMEDIATE 'CREATE SEQUENCE STG_STATION_SEQ START WITH 1 INCREMENT BY 1';
EXCEPTION WHEN OTHERS THEN IF SQLCODE=-955 THEN NULL; ELSE RAISE; END IF;
/
BEGIN
    EXECUTE IMMEDIATE 'CREATE SEQUENCE STG_CRIME_TYPE_SEQ START WITH 1 INCREMENT BY 1';
EXCEPTION WHEN OTHERS THEN IF SQLCODE=-955 THEN NULL; ELSE RAISE; END IF;
/
BEGIN
    EXECUTE IMMEDIATE 'CREATE SEQUENCE STG_OFFICER_SEQ START WITH 1 INCREMENT BY 1';
EXCEPTION WHEN OTHERS THEN IF SQLCODE=-955 THEN NULL; ELSE RAISE; END IF;
/
BEGIN
    EXECUTE IMMEDIATE 'CREATE SEQUENCE STG_FACT_SEQ START WITH 1 INCREMENT BY 1';
EXCEPTION WHEN OTHERS THEN IF SQLCODE=-955 THEN NULL; ELSE RAISE; END IF;
/

--------------------------------------------------------------
-- 4️⃣ Create procedures
--------------------------------------------------------------

-- Procedure to populate STG_DIM_TIME
CREATE OR REPLACE PROCEDURE INTO_PROCESS_STG_DIM_TIME AS
    v_rows_processed NUMBER := 0;
    v_error_message  VARCHAR2(4000);
BEGIN
    INSERT INTO STG_DIM_TIME(time_id, day, month, year, quarter, day_of_week)
    SELECT STG_TIME_SEQ.NEXTVAL, day, month, year, quarter, day_of_week
    FROM SOURCE_DIM_TIME;
    v_rows_processed := SQL%ROWCOUNT;
    DBMS_OUTPUT.PUT_LINE('Rows processed in STG_DIM_TIME: ' || v_rows_processed);
EXCEPTION WHEN OTHERS THEN
    v_error_message := SQLERRM;
    DBMS_OUTPUT.PUT_LINE('Error in STG_DIM_TIME procedure: ' || v_error_message);
END;
/

-- Procedure to populate STG_DIM_STATION
CREATE OR REPLACE PROCEDURE INTO_PROCESS_STG_DIM_STATION AS
    v_rows_processed NUMBER := 0;
    v_error_message  VARCHAR2(4000);
BEGIN
    INSERT INTO STG_DIM_STATION(station_id, station_name, region)
    SELECT STG_STATION_SEQ.NEXTVAL, station_name, region
    FROM SOURCE_DIM_STATION;
    v_rows_processed := SQL%ROWCOUNT;
    DBMS_OUTPUT.PUT_LINE('Rows processed in STG_DIM_STATION: ' || v_rows_processed);
EXCEPTION WHEN OTHERS THEN
    v_error_message := SQLERRM;
    DBMS_OUTPUT.PUT_LINE('Error in STG_DIM_STATION procedure: ' || v_error_message);
END;
/

-- Procedure to populate STG_DIM_CRIME_TYPE
CREATE OR REPLACE PROCEDURE INTO_PROCESS_STG_DIM_CRIME_TYPE AS
    v_rows_processed NUMBER := 0;
    v_error_message  VARCHAR2(4000);
BEGIN
    INSERT INTO STG_DIM_CRIME_TYPE(crime_type_id, crime_type)
    SELECT STG_CRIME_TYPE_SEQ.NEXTVAL, crime_type
    FROM SOURCE_DIM_CRIME_TYPE;
    v_rows_processed := SQL%ROWCOUNT;
    DBMS_OUTPUT.PUT_LINE('Rows processed in STG_DIM_CRIME_TYPE: ' || v_rows_processed);
EXCEPTION WHEN OTHERS THEN
    v_error_message := SQLERRM;
    DBMS_OUTPUT.PUT_LINE('Error in STG_DIM_CRIME_TYPE procedure: ' || v_error_message);
END;
/

-- Procedure to populate STG_DIM_OFFICER
CREATE OR REPLACE PROCEDURE INTO_PROCESS_STG_DIM_OFFICER AS
    v_rows_processed NUMBER := 0;
    v_error_message  VARCHAR2(4000);
BEGIN
    INSERT INTO STG_DIM_OFFICER(officer_id, officer_name, rank)
    SELECT STG_OFFICER_SEQ.NEXTVAL, officer_name, rank
    FROM SOURCE_DIM_OFFICER;
    v_rows_processed := SQL%ROWCOUNT;
    DBMS_OUTPUT.PUT_LINE('Rows processed in STG_DIM_OFFICER: ' || v_rows_processed);
EXCEPTION WHEN OTHERS THEN
    v_error_message := SQLERRM;
    DBMS_OUTPUT.PUT_LINE('Error in STG_DIM_OFFICER procedure: ' || v_error_message);
END;
/

-- Procedure to populate STG_FACT_CLOSED_CRIMES
CREATE OR REPLACE PROCEDURE INTO_PROCESS_STG_FACT_CLOSED_CRIMES AS
    v_rows_processed NUMBER := 0;
    v_error_message  VARCHAR2(4000);
BEGIN
    INSERT INTO STG_FACT_CLOSED_CRIMES(
        fact_id, time_id, station_id, crime_type_id, officer_id, closed_crimes,
        fk1_time_id, fk2_crime_type_id, fk3_officer_id, fk4_station_id
    )
    SELECT STG_FACT_SEQ.NEXTVAL, time_id, station_id, crime_type_id, officer_id, closed_crimes,
           time_id, crime_type_id, officer_id, station_id
    FROM SOURCE_FACT_CLOSED_CRIMES;
    v_rows_processed := SQL%ROWCOUNT;
    DBMS_OUTPUT.PUT_LINE('Rows processed in STG_FACT_CLOSED_CRIMES: ' || v_rows_processed);
EXCEPTION WHEN OTHERS THEN
    v_error_message := SQLERRM;
    DBMS_OUTPUT.PUT_LINE('Error in STG_FACT_CLOSED_CRIMES procedure: ' || v_error_message);
END;
/

--------------------------------------------------------------
-- 5️⃣ Execute all procedures
--------------------------------------------------------------

BEGIN
    INTO_PROCESS_STG_DIM_TIME;
    DBMS_OUTPUT.PUT_LINE('Execution completed: STG_DIM_TIME');

    INTO_PROCESS_STG_DIM_STATION;
    DBMS_OUTPUT.PUT_LINE('Execution completed: STG_DIM_STATION');

    INTO_PROCESS_STG_DIM_CRIME_TYPE;
    DBMS_OUTPUT.PUT_LINE('Execution completed: STG_DIM_CRIME_TYPE');

    INTO_PROCESS_STG_DIM_OFFICER;
    DBMS_OUTPUT.PUT_LINE('Execution completed: STG_DIM_OFFICER');

    INTO_PROCESS_STG_FACT_CLOSED_CRIMES;
    DBMS_OUTPUT.PUT_LINE('Execution completed: STG_FACT_CLOSED_CRIMES');
END;
/


--3.3.GOOD AND BAD Data 
DROP TABLE BAD_CRIME_TYPE;
DROP TABLE GOOD_CRIME_TYPE;
DROP TABLE GOOD_POLICE_OFFICER;
DROP TABLE BAD_POLICE_OFFICER;
DROP TABLE PROCESS_BAD_POLICE_OFFICER;
