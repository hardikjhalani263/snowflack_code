create database jsondb;

create schema stage_external;

CREATE OR REPLACE STAGE jhalani_bucket_stage
URL= 's3://jhalani-bucket'
CREDENTIALS = (AWS_KEY_ID='A'
    AWS_SECRET_KEY='5G');

describe stage jhalani_bucket_stage;

list @jhalani_bucket_stage;

-- schema for table 

create or replace schema table_schema_hr;
create or replace schema file_formate_schema_hr;

create or replace file format jsondb.file_formate_schema_hr.JSONFORMAT
type = json;

create or replace table jsondb.table_schema_hr.JSON_RAW ( raw_file variant);

select * from jsondb.table_schema_hr.json_raw;

COPY INTO jsondb.table_schema_hr.json_raw
FROM @jsondb.stage_external.jhalani_bucket_stage
FILES = ('HR_data.json')
FILE_FORMAT = (FORMAT_NAME = 'jsondb.file_formate_schema_hr.JSONFORMAT');

select * from jsondb.table_schema_hr.json_raw;

select raw_file , raw_file:city , raw_file:first_name::string,$1:city,raw_file:spoken_languages[0] from
jsondb.table_schema_hr.json_raw;

select t.raw_data:first_name::string as name,
t.values;

SELECT 
    raw_file:city::string AS city,
    raw_file:first_name::string AS first_name,
    value::string AS language
FROM 
    jsondb.table_schema_hr.json_raw ,
    LATERAL FLATTEN(input => raw_file:spoken_languages);


//handling nested data  
