# MineHub Innovation: Live Python Web Dashboard

## What it does
Because the native Grafana Oracle plugin requires a paid Grafana Enterprise license, I built a custom, lightweight web dashboard using **Python Streamlit** to visualize the live data from my Oracle PDB. 

## How it works
The app connects directly to the Oracle Pluggable Database (`b_20252sen228_jakes_minehub_db`) using the `oracledb` library. It queries the `vw_grafana_overdue_alerts` view and displays real-time metrics and a data table of overdue mining equipment.

## How to Run
1. Navigate to the root folder and activate the virtual environment:
   `source ~/minehub_env/bin/activate`
2. Run the app:
   `streamlit run app.py`
3. Open your browser to `http://localhost:8501`.

## Security
The app connects using the `jakes_admin` user (or a read-only user) and strictly runs `SELECT` queries against the view. It cannot bypass the PL/SQL triggers or business rules enforced in the database.

