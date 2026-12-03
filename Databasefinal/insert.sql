--------------------------------------------------------------
-- DROP TABLES
--------------------------------------------------------------
DROP TABLE fact_closed_crimes;
DROP TABLE dim_time;
DROP TABLE dim_station;
DROP TABLE dim_crime_type;
DROP TABLE dim_officer;

--------------------------------------------------------------
-- CREATE TABLES
--------------------------------------------------------------

CREATE TABLE dim_time(
    time_id INTEGER NOT NULL,
    day INTEGER,
    month INTEGER,
    year INTEGER,
    quarter INTEGER,
    day_of_week VARCHAR(15),
    CONSTRAINT pk_dim_time PRIMARY KEY (time_id)
);

CREATE TABLE dim_station(
    station_id INTEGER NOT NULL,
    station_name VARCHAR(100),
    region VARCHAR(100),
    CONSTRAINT pk_dim_station PRIMARY KEY (station_id)
);

CREATE TABLE dim_crime_type(
    crime_type_id INTEGER NOT NULL,
    crime_type VARCHAR(50),
    CONSTRAINT pk_dim_crime_type PRIMARY KEY (crime_type_id)
);

CREATE TABLE dim_officer(
    officer_id INTEGER NOT NULL,
    officer_name VARCHAR(100),
    rank VARCHAR(50),
    CONSTRAINT pk_dim_officer PRIMARY KEY (officer_id)
);

CREATE TABLE fact_closed_crimes(
    fact_id INTEGER NOT NULL,
    time_id INTEGER NOT NULL,
    station_id INTEGER NOT NULL,
    crime_type_id INTEGER NOT NULL,
    officer_id INTEGER NOT NULL,
    closed_crimes INTEGER,
    fk1_time_id INTEGER NOT NULL,
    fk2_crime_type_id INTEGER NOT NULL,
    fk3_officer_id INTEGER NOT NULL,
    fk4_station_id INTEGER NOT NULL,
    CONSTRAINT pk_fact_closed_crimes PRIMARY KEY (fact_id)
);

--------------------------------------------------------------
-- ADD FOREIGN KEYS
--------------------------------------------------------------

ALTER TABLE fact_closed_crimes 
ADD CONSTRAINT fk1_fact_closed_crimes_to_dim_time 
FOREIGN KEY(fk1_time_id) REFERENCES dim_time(time_id);

ALTER TABLE fact_closed_crimes 
ADD CONSTRAINT fk2_fact_closed_crimes_to_dim_crime_type 
FOREIGN KEY(fk2_crime_type_id) REFERENCES dim_crime_type(crime_type_id);

ALTER TABLE fact_closed_crimes 
ADD CONSTRAINT fk3_fact_closed_crimes_to_dim_officer 
FOREIGN KEY(fk3_officer_id) REFERENCES dim_officer(officer_id);

ALTER TABLE fact_closed_crimes 
ADD CONSTRAINT fk4_fact_closed_crimes_to_dim_station 
FOREIGN KEY(fk4_station_id) REFERENCES dim_station(station_id);

--------------------------------------------------------------
-- INSERT DATA (ORACLE-SAFE: SINGLE ROW INSERTS)
--------------------------------------------------------------

-- dim_time
INSERT INTO dim_time VALUES (1, 1, 1, 2025, 1, 'Monday');
INSERT INTO dim_time VALUES (2, 2, 1, 2025, 1, 'Tuesday');
INSERT INTO dim_time VALUES (3, 3, 1, 2025, 1, 'Wednesday');
INSERT INTO dim_time VALUES (4, 4, 1, 2025, 1, 'Thursday');
INSERT INTO dim_time VALUES (5, 5, 1, 2025, 1, 'Friday');

-- dim_station
INSERT INTO dim_station VALUES (1, 'Central Station', 'North Region');
INSERT INTO dim_station VALUES (2, 'West End Station', 'West Region');
INSERT INTO dim_station VALUES (3, 'East Side Station', 'East Region');

-- dim_crime_type
INSERT INTO dim_crime_type VALUES (1, 'Robbery');
INSERT INTO dim_crime_type VALUES (2, 'Assault');
INSERT INTO dim_crime_type VALUES (3, 'Burglary');
INSERT INTO dim_crime_type VALUES (4, 'Vandalism');

-- dim_officer
INSERT INTO dim_officer VALUES (1, 'Officer John Doe', 'Sergeant');
INSERT INTO dim_officer VALUES (2, 'Officer Jane Smith', 'Lieutenant');
INSERT INTO dim_officer VALUES (3, 'Officer Michael Brown', 'Detective');

-- fact_closed_crimes
INSERT INTO fact_closed_crimes 
VALUES (1, 1, 1, 1, 1, 5, 1, 1, 1, 1);

INSERT INTO fact_closed_crimes 
VALUES (2, 2, 2, 2, 2, 3, 2, 2, 2, 2);

INSERT INTO fact_closed_crimes 
VALUES (3, 3, 3, 3, 3, 7, 3, 3, 3, 3);

INSERT INTO fact_closed_crimes 
VALUES (4, 4, 1, 4, 1, 2, 4, 4, 1, 1);

--------------------------------------------------------------
-- END OF SCRIPT
--------------------------------------------------------------
