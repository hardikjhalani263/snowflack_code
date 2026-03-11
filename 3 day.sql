create database testh;

-- schema
create schema s3_stages_schema;

-- external stage => name
CREATE OR REPLACE STAGE jhalani_bucket_stage
URL= 's3://jhalani-bucket'
CREDENTIALS = (AWS_KEY_ID='AKIAF'
    AWS_SECRET_KEY='5Gd8yimc');

describe stage jhalani_bucket_stage;

-- list command is used to access the files of external location
-- into the temp area external stage => tushar_bucket_stage
list @jhalani_bucket_stage;

create table student (eid int , ename varchar(20), age int);

select * from student;
-- copy command => load data from the external location to snowflake table
COPY INTO student
FROM @jhalani_bucket_stage
FILES = ('simplefile.csv')
FILE_FORMAT = (FIELD_DELIMITER='-', SKIP_HEADER=1);

COPY INTO student
FROM @jhalani_bucket_stage
FILES = ('simplefile.csv','simplefile2.csv')
FILE_FORMAT = (FIELD_DELIMITER='-', SKIP_HEADER=1);

copy into employee
from( select substr(s.$1,2), s.$2, s.$4 from @jhalani_bucket_stage s)
file_format=( field_delimiter='-', skip_header=1)
files=('simplefile2.csv');



