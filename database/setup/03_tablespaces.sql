-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 03_tablespaces.sql
-- Run as: SYS in the PDB b_20252sen228_jakes_minehub_db

ALTER SESSION SET CONTAINER = b_20252sen228_jakes_minehub_db;

CREATE TABLESPACE minehub_data
  DATAFILE 'minehub_data01.dbf' SIZE 100M
  AUTOEXTEND ON NEXT 10M MAXSIZE 1G;

CREATE TABLESPACE minehub_idx
  DATAFILE 'minehub_idx01.dbf' SIZE 50M
  AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

CREATE TEMPORARY TABLESPACE minehub_temp
  TEMPFILE 'minehub_temp01.dbf' SIZE 50M
  AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

ALTER USER jakes_admin
  DEFAULT TABLESPACE minehub_data
  TEMPORARY TABLESPACE minehub_temp
  QUOTA UNLIMITED ON minehub_data
  QUOTA UNLIMITED ON minehub_idx;

SELECT tablespace_name, status, contents FROM dba_tablespaces WHERE tablespace_name LIKE 'MINEHUB%';
