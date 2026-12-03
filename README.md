#### Law Enforcement Data Warehouse & Business Intelligence System

An end-to-end data warehouse design, PL/SQL data product, and multi-platform Business Intelligence (BI) solution developed for **Advanced Database Systems**. This project transforms raw law enforcement records into actionable intelligence through a star-schema data warehouse, automated PL/SQL KPI reporting, and interactive dashboards across **Oracle APEX**, **Tableau**, and **Microsoft Excel**. 

#### Key Architecture & Features

#### 1. Star-Schema Data Warehouse & OLAP Analytics

* **Fact & Dimension Modeling:** Built around fact_closed_crimes connected to dim_time, dim_station, dim_officer, and dim_crime_type (covering 12,846 closed cases across 120 stations and 6 geographic regions).
* **Multidimensional OLAP Operations:** Implemented **Roll-Up, Drill-Down, Slice, Dice, and Pivot** queries using SQL window functions (RANK, DENSE_RANK) and GROUP BY ROLLUP to evaluate temporal trends, regional crime distribution, and officer clearance efficiency.

#### 2. PL/SQL Data Product (crime_analytics_pkg)

* **Modular Package Design:** Encapsulated reusable business logic into a compiled Oracle PL/SQL package containing three analytical functions and an automated reporting procedure: 

  * get_station_closure_rate – Calculates station-level case closure efficiency ratios by year.
  * get_top_crime_type – Identifies the highest-volume offense category while normalizing text casing (INITCAP).
  * get_officer_closed_count – Retrieves individual investigator resolution totals.
  * generate_kpi_report – Evaluates all stations against configurable efficiency thresholds (MET / NOT MET) and writes audit logs to PROCESS_LOG.
* **Data Quality & Validation:** Verified across **8 comprehensive test cases** handling NULL inputs, negative IDs, out-of-range years, and zero-row guards.

#### 3. Multi-Platform BI Dashboards & Reporting

* **Oracle APEX:** Built a 6-chart interactive **Crime Analytics Dashboard** featuring time-series line charts, station ranking bar graphs, offense distribution pie charts, and rank-partitioned officer performance reports.
* **Tableau Public:** Created visual analytics including a 365-day calendar matrix, regional station treemaps, and fact-level scatter plots.
* **Microsoft Excel:** Developed dynamic Pivot Tables and charts analyzing regional station density, workforce rank breakdowns, and individual officer resolution metrics.

#### Tech Stack

* **Database & Programming:** Oracle Database, SQL, PL/SQL (Functions, Procedures, Cursors, Packages)
* **Business Intelligence & Visualization:** Oracle APEX 24.2, Tableau Public, Microsoft Excel (Pivot Tables & Charts)

#### Repository Contents

* sql/ – DDL/DML scripts, OLAP analytical queries, and crime_analytics_pkg PL/SQL source code & test suite.
* dashboards/ – Tableau workbook (.twb/.twbx), Excel pivot analysis workbook (.xlsx), and Oracle APEX export files.
* report/ – Full technical documentation, schema diagrams, and test execution outputs.
