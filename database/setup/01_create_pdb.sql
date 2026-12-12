-- Name: Mulisa Israel Jakes
-- Student ID: 20252SEN228
-- Group: B
-- Project: MineHub
-- Create the PDB
CREATE PLUGGABLE DATABASE b_20252sen228_jakes_minehub_db
  ADMIN USER jakes_admin IDENTIFIED BY jakes
  FILE_NAME_CONVERT = ('pdbseed', 'b_20252sen228_jakes_minehub_db');

-- Open it
ALTER PLUGGABLE DATABASE b_20252sen228_jakes_minehub_db OPEN;

-- Save state so it opens after restart
ALTER PLUGGABLE DATABASE b_20252sen228_jakes_minehub_db SAVE STATE;

-- Check
SHOW PDBS;
