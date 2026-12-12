-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Script: 04_archive_log.sql


-- Check current mode 
ARCHIVE LOG LIST;
SELECT name, log_mode FROM v$database;
