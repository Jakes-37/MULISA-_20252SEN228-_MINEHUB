-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
ALTER SESSION SET CONTAINER = b_20252sen228_jakes_minehub_db;


GRANT DBA TO jakes_admin;
GRANT CREATE SESSION TO jakes_admin;


SELECT USER AS username, SYS_CONTEXT('USERENV','CON_NAME') AS container FROM dual;
