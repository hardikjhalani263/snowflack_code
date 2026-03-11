drop database testdb;
create database testdb;
use database testdb;
-- schema
create schema s3_stages_schema;
use schema s3_stages_schema;
-- external stage => name 
CREATE OR REPLACE STAGE jhalani_bucket
URL= 's3://jhalani-bucket'
CREDENTIALS = (AWS_KEY_ID='AKIA6L5U'
    AWS_SECRET_KEY='5Gd8yimc');

    describe stage jhalani_bucket;

    -- list command is used to access the files of extrnal location into the temp area external stage => jhalani_bucket

list @jhalani_bucket;
drop table employee;
create table employee (eid int , ename varchar(20), age int);

select * from employee;

-- copy command => load data from the external location to snowflake table
copy into employee
from @jhalani_bucket
files=('simplefile.csv')
file_format = (field_delimiter='-' ,skip_header=1);

COPY INTO employee
FROM @TESTDB.S3_STAGES_SCHEMA.JHALANI_BUCKET
FILES = ('simplefile-simplefile2.csv')
FILE_FORMAT = (
    TYPE = CSV
    FIELD_DELIMITER = '-'
    SKIP_HEADER = 1);



copy into employee
from( select substr(s.$1,2), s.$2, s.$4 from @jhalani_bucket s)
file_format=( field_delimiter='-', skip_header=1)
files=('samplefile2.csv');


select * from employee;


