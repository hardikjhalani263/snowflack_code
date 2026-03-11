create or replace  database snow_project;
use snow_project;
create or replace schema snow_project.file_format;
create or replace schema snow_project.pipe_schema;
create or replace schema snow_project.pipe_table_schema;
create  or replace schema snow_project.pro_stages;
create or replace table snow_project.pipe_table_schema.pipe_table (row_column variant);
create or replace file format snow_project.file_format.json_format 
type=json;

CREATE OR REPLACE STAGE snow_project.pro_stages.my_prostage
-- URL = 's3://purvansh77' -- bucket url
  

describe stage snow_project.pro_stages.my_prostage;
list @snow_project.pro_stages.my_prostage;



CREATE OR REPLACE TABLE snow_project.pipe_table_schema.pipe_table (
    row_column VARIANT,
    file_name STRING,
    load_time TIMESTAMP
);


CREATE OR REPLACE PIPE snow_project.pipe_schema.pro_pipe
AUTO_INGEST = TRUE
AS
COPY INTO snow_project.pipe_table_schema.pipe_table
(row_column, file_name, load_time)
FROM (
    SELECT
        $1,
        METADATA$FILENAME,
        METADATA$FILE_LAST_MODIFIED
    FROM @snow_project.pro_stages.my_prostage
)
FILE_FORMAT = snow_project.file_format.json_format;


select * from snow_project.pipe_table_schema.pipe_table;
SELECT COUNT(*)
FROM snow_project.pipe_table_schema.pipe_table;



desc pipe snow_project.pipe_schema.pro_pipe;



select * from snow_project.pipe_table_schema.pipe_table;


describe table snow_project.pipe_table_schema.pipe_table;
select
  row_column:order_id::int      as order_id,
  row_column:order_date::date   as order_date,
  row_column:amount::number     as amount
from snow_project.pipe_table_schema.pipe_table;


CREATE OR REPLACE TABLE silver_table AS
SELECT
    -- Cast the timestamp string
    
    TO_TIMESTAMP(ROW_COLUMN:LOAD_TIMESTAMP::string) AS event_ts,

    -- Derived calendar columns
    YEAR(TO_TIMESTAMP(ROW_COLUMN:LOAD_TIMESTAMP::string))     AS year,
    MONTH(TO_TIMESTAMP(ROW_COLUMN:LOAD_TIMESTAMP::string))    AS month,
    QUARTER(TO_TIMESTAMP(ROW_COLUMN:LOAD_TIMESTAMP::string))  AS quarter,
    DAYNAME(TO_TIMESTAMP(ROW_COLUMN:LOAD_TIMESTAMP::string))  AS week_day_name
FROM snow_project.pipe_table_schema.pipe_table;


select * from silver_table;



-- task reat

CREATE OR REPLACE TABLE silver_table (
    event_ts TIMESTAMP,
    year INT,
    month INT,
    quarter INT,
    week_day_name STRING
);

INSERT INTO silver_table
SELECT
    TO_TIMESTAMP(ROW_COLUMN:LOAD_TIMESTAMP::string) AS event_ts,
    YEAR(TO_TIMESTAMP(ROW_COLUMN:LOAD_TIMESTAMP::string))     AS year,
    MONTH(TO_TIMESTAMP(ROW_COLUMN:LOAD_TIMESTAMP::string))    AS month,
    QUARTER(TO_TIMESTAMP(ROW_COLUMN:LOAD_TIMESTAMP::string))  AS quarter,
    DAYNAME(TO_TIMESTAMP(ROW_COLUMN:LOAD_TIMESTAMP::string))  AS week_day_name
FROM snow_project.pipe_table_schema.pipe_table;


--- task CREATE OR REPLACE TASK silver_task
CREATE OR REPLACE TASK silver_task
WAREHOUSE = compute_wh
SCHEDULE = '1 minute'  -- runs every minute
AS
INSERT INTO silver_table
SELECT
    TO_TIMESTAMP(ROW_COLUMN:LOAD_TIMESTAMP::string) AS event_ts,
    YEAR(TO_TIMESTAMP(ROW_COLUMN:LOAD_TIMESTAMP::string))     AS year,
    MONTH(TO_TIMESTAMP(ROW_COLUMN:LOAD_TIMESTAMP::string))    AS month,
    QUARTER(TO_TIMESTAMP(ROW_COLUMN:LOAD_TIMESTAMP::string))  AS quarter,
    DAYNAME(TO_TIMESTAMP(ROW_COLUMN:LOAD_TIMESTAMP::string))  AS week_day_name
FROM snow_project.pipe_table_schema.pipe_table;

ALTER TASK silver_task RESUME;

ALTER TASK silver_task SUSPEND;

select * from silver_table


















---------------------------------------------------------------------------------------------------------
-- 1. Setup Database & Schemas
create or replace  database snow_project;
use snow_project;
create or replace schema file_format;
create or replace schema pipe_schema;
create or replace schema pipe_table_schema;
create or replace schema pro_stages;

-- 2. File Format & Stage
create or replace file format snow_project.file_format.json_format type=json;

CREATE OR REPLACE STAGE snow_project.pro_stages.my_prostage
    URL= 's3://jhalani-bucket'
CREDENTIALS = (AWS_KEY_ID='A'
    AWS_SECRET_KEY='5');

    list @snow_project.pro_stages.my_prostage;
   

-- 3. Bronze Table (Raw Data)
CREATE OR REPLACE TABLE snow_project.pipe_table_schema.pipe_table (
    row_column VARIANT,
    file_name STRING,
    load_time TIMESTAMP
);

-- 4. Pipe (Ingestion)
CREATE OR REPLACE PIPE snow_project.pipe_schema.pro_pipe
AUTO_INGEST = TRUE
AS
COPY INTO snow_project.pipe_table_schema.pipe_table
(row_column, file_name, load_time)
FROM (
    SELECT 
        $1, 
        METADATA$FILENAME, 
        METADATA$FILE_LAST_MODIFIED 
    FROM @snow_project.pro_stages.my_prostage
)
FILE_FORMAT = snow_project.file_format.json_format;

select * from snow_project.pipe_table_schema.pipe_table;
-- =======================================================
-- 5. THE FIX: Create a STREAM (Change Data Capture)
-- =======================================================
-- This object tracks *only* new rows added to the pipe_table
CREATE OR REPLACE STREAM snow_project.pipe_table_schema.pipe_stream
ON TABLE snow_project.pipe_table_schema.pipe_table;

-- 6. Silver Table (Target)
CREATE OR REPLACE TABLE snow_project.pipe_table_schema.silver_table (
    event_ts TIMESTAMP,
    year INT,
    month INT,
    quarter INT,
    week_day_name STRING,
    original_file_name STRING
);

select * from snow_project.pipe_table_schema.silver_table;

-- 7. Task (Consumes the Stream)
CREATE OR REPLACE TASK snow_project.pipe_table_schema.silver_task
    WAREHOUSE = compute_wh
    SCHEDULE = '1 minute'
    -- Optimization: Only run if the stream has new data
    WHEN SYSTEM$STREAM_HAS_DATA('snow_project.pipe_table_schema.pipe_stream')
AS
INSERT INTO snow_project.pipe_table_schema.silver_table
SELECT
    -- Safe casting to prevent errors if date is missing/bad
    TRY_TO_TIMESTAMP(row_column:LOAD_TIMESTAMP::string) AS event_ts,
    YEAR(TRY_TO_TIMESTAMP(row_column:LOAD_TIMESTAMP::string)) AS year,
    MONTH(TRY_TO_TIMESTAMP(row_column:LOAD_TIMESTAMP::string)) AS month,
    QUARTER(TRY_TO_TIMESTAMP(row_column:LOAD_TIMESTAMP::string)) AS quarter,
    DAYNAME(TRY_TO_TIMESTAMP(row_column:LOAD_TIMESTAMP::string)) AS week_day_name,
    file_name
FROM snow_project.pipe_table_schema.pipe_stream -- <--- READ FROM STREAM, NOT TABLE
WHERE METADATA$ACTION = 'INSERT'; -- Ensure we only process inserts

-- 8. Enable Task
ALTER TASK snow_project.pipe_table_schema.silver_task RESUME;
select * from snow_project.pipe_table_schema.silver_table;






select SYSTEM$PIPE_STATUS('snow_project.pipe_schema.pro_pipe');