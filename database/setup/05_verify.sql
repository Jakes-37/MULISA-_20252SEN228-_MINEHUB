-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 05_verify.sql
-- Run as: SYS (the v$ views need it); the dba_ views also work as jakes_admin

SET LINESIZE 150
SET PAGESIZE 50
COLUMN name FORMAT A35
COLUMN username FORMAT A15
COLUMN default_tablespace FORMAT A20
COLUMN temporary_tablespace FORMAT A20
COLUMN tablespace_name FORMAT A15
COLUMN log_mode FORMAT A15

-- 1. PDB exists and is open
SELECT name, open_mode FROM v$pdbs;

-- 2. Admin user default and temporary tablespaces
SELECT username, default_tablespace, temporary_tablespace
FROM dba_users
WHERE username = 'JAKES_ADMIN';

-- 3. Each tablespace: size, autoextend, max size
SELECT tablespace_name, bytes/1024/1024 AS size_mb, autoextensible, maxbytes/1024/1024 AS max_mb
FROM dba_data_files
WHERE tablespace_name LIKE 'MINEHUB%'
UNION ALL
SELECT tablespace_name, bytes/1024/1024, autoextensible, maxbytes/1024/1024
FROM dba_temp_files
WHERE tablespace_name LIKE 'MINEHUB%';

-- 4. Archive log mode
SELECT log_mode FROM v$database;
