DROP TABLE PROCESS_LOG ;
DROP TABLE ERROR_LOG ;


CREATE TABLE PROCESS_LOG(
    process_id INTEGER PRIMARY KEY,
    process_name VARCHAR(100),
    start_time TIMESTAMP,
    end_time TIMESTAMP,
    rows_processed INTEGER,
    status VARCHAR(20)
);

CREATE TABLE ERROR_LOG(
    error_id INTEGER PRIMARY KEY,
    process_name VARCHAR(100),
    error_time TIMESTAMP,
    error_message VARCHAR(500),
    source_record VARCHAR(500)
);

