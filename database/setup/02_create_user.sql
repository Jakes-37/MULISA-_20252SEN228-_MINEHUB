ALTER SESSION SET CONTAINER = b_228_jakes_minehub_db;

CREATE USER jakes_admin IDENTIFIED BY jakes;
GRANT DBA TO jakes_admin;
GRANT CREATE SESSION TO jakes_admin;
