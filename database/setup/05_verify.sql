-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub

-- 1. PDB exists and is open
SELECT name, open_mode FROM v$pdbs;

-- 2. Admin user default and temporary tablespaces
SELECT username, default_tablespace, temporary_tablespace
FROM dba_users
WHERE username = 'JAKES_ADMIN';

-- 3. Each tablespace: size, autoextend, max size
SELECT tablespace_name, file_name,
       bytes/1024/1024 AS size_mb,
       autoextensible,
       maxbytes/1024/1024 AS max_mb
FROM dba_data_files
WHERE tablespace_name LIKE 'MINEHUB%'
UNION ALL
SELECT tablespace_name, file_name,
       bytes/1024/1024,
       autoextensible,
       maxbytes/1024/1024
FROM dba_temp_files
WHERE tablespace_name LIKE 'MINEHUB%';

-- 4. Archive log mode
SELECT log_mode FROM v$database;
