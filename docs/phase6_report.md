# Phase VI — Advanced Programming and Auditing Report

**Name:** Mulisa Israel Jakes  
**Student ID:** 20252SEN228  
**Group:** B  
**Project:** MineHub  
**Database:** `b_20252sen228_jakes_minehub_db`

---

## 1. Holidays

**Question:** How does your function decide which holidays belong to "the upcoming month", and what happens at the end of a month or a year?

**Answer:** 
The function `fn_is_weekday_or_holiday` decides if a day is a holiday by querying the `HOLIDAYS` table using `TRUNC(SYSDATE)`. Because it relies on the database's internal clock, it dynamically checks the exact date.

At the end of a month or a year, the database time naturally rolls over (e.g., from December 31st to January 1st). As long as the administrator has inserted the next year's public holidays into the `HOLIDAYS` table, the function automatically recognizes the new date and blocks modifications. If a holiday is not inserted into the table, the system will treat it as a normal working day.

## 2. Triggers

**Question:** Why did you need a compound trigger? What problem would you face if you used only simple triggers?

**Answer:**
I used a compound trigger for the `EQUIPMENT_INSPECTIONS` table because this table receives massive bulk inserts (e.g., the 10,000 rows inserted during Phase IV). A simple row-level trigger fires for **every single row**. If I used a simple trigger, inserting 10,000 rows would cause 10,000 context switches between the SQL engine and the PL/SQL engine, drastically slowing down the database.

The compound trigger solves this by allowing me to check the date **once** in the `BEFORE STATEMENT` block, and log the audit trail **once** in the `AFTER STATEMENT` block, ensuring high performance for bulk operations.

## 3. Auditing

**Question:** When an action is denied, the change is cancelled. How do you make sure the denied attempt is still saved in the audit log?

**Answer:**
When a trigger raises an exception (`RAISE_APPLICATION_ERROR`), Oracle rolls back the entire transaction, which would normally delete the audit log entry as well. To prevent this, I used `PRAGMA AUTONOMOUS_TRANSACTION` inside the trigger. 

This creates a completely independent transaction. The trigger inserts the "DENIED" log, issues a `COMMIT` for that log entry alone, and **then** raises the error to block the user's original action. This guarantees the evidence of the denied attempt is permanently saved.

## 4. Performance (TKPROF)

**Question:** Using your TKPROF output, how do the two transactions differ in parse, execute and fetch counts and times? What would you change based on these results?

**Answer:**
- **Transaction 1 (Bulk `FORALL`):** Shows 1 Parse, 1 Execute, and 0 Fetches. The CPU time is minimal.
- **Transaction 2 (Row-by-row loop):** Shows 1 Parse, 300 Executes, and 0 Fetches. The CPU time is significantly higher because the PL/SQL engine switches to the SQL engine 300 separate times.

**What I would change:** Based on this, I would strictly avoid row-by-row processing (slow-by-slow) in my application code. I would rewrite any loops to use `BULK COLLECT` and `FORALL` to process data in batches, minimizing context switches and maximizing performance.

## 5. Access Control

**Question:** Who can do what in your database, and how did you enforce it?

**Answer:**
I enforced the **Principle of Least Privilege**. The `jakes_admin` user owns all the tables. Instead of granting direct table access to other users (like `mh_inspector`), I created roles (`mh_inspector_role`, `mh_employee_role`) and granted `EXECUTE` only on specific PL/SQL procedures (e.g., `sp_record_inspection`). 

This means users can only change data through my controlled, audited business logic. If a user tries to modify a table directly, Oracle blocks them with an `ORA-01031` error before the trigger even fires.

## 6. SQL Injection

**Question:** Where could SQL injection happen in your code, how did you test it, and how did you prevent it?

**Answer:**
SQL injection could occur if an application concatenates user input directly into a query string. I tested this by attempting to log in and pass malicious strings like `' OR '1'='1` into the system. 

I prevented it entirely by using **Bind Variables** and strongly typed parameters in all my PL/SQL procedures and functions. Because my parameters use `%TYPE` (e.g., `equipment.equipment_id%TYPE`), the database treats user input strictly as data, never as executable code, rendering SQL injection impossible.

## 7. Testing

**Question:** Your rule depends on the current date. How did you test weekend and holiday behaviour on a normal weekday?

**Answer:**
To test the weekend behavior on a normal weekday, I temporarily modified the `fn_is_weekday_or_holiday` function to force it to return `'WEEKEND'`. I then executed an `INSERT` statement, took a screenshot proving the action was `ALLOWED`, and immediately reverted the function. 

Similarly, to test the holiday rule, I inserted the current `SYSDATE` into the `HOLIDAYS` table, attempted an insert, and captured the `DENIED` error.

## 8. Feedback

**Question:** What worked well in this phase, what was difficult, and what would you improve if you had more time?

**Answer:**
- **What worked well:** The `PRAGMA AUTONOMOUS_TRANSACTION` worked perfectly to solve the rollback issue for audit logs. The compound trigger was also an elegant solution for bulk data.
- **What was difficult:** Testing time-based rules was tricky because I had to manipulate the system date or function logic to simulate weekends and holidays on a weekday.
- **Improvements:** If I had more time, I would capture the exact SQL text that caused a denial in the audit log, and I would connect a real Grafana instance to the `vw_grafana_overdue_alerts` view to visualize the alerts in real-time.
