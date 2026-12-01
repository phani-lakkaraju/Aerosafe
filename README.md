# AeroSafe – Canadian Aviation Safety Analysis

## Project Overview

AeroSafe is an aviation safety analytics project developed by Team 5 for BSMM 8730 at the University of Windsor. The project analyzes Canadian aviation occurrence data for 2018–2025 to identify safety trends, occurrence patterns and contributing factors through interactive data visualization.

## Key Features

- Aviation occurrence data cleaning and preprocessing using Python.
- Structured data storage and management using MySQL.
- SQL views for analytical queries and reporting.
- Interactive Power BI dashboards for aviation safety analysis.
- Analysis of historical occurrences, weather-related factors and safety trends.

## Technology Stack

| Technology | Purpose |
|---|---|
| Python | Data cleaning and transformation |
| MySQL | Database management |
| SQL | Queries, views and analysis |
| Power BI | Interactive dashboards and reporting |
| GitHub | Version control and collaboration |
| Jira | Project planning and task management |

## Data Source

Transportation Safety Board of Canada (TSB): [Aviation Statistics](https://www.tsb.gc.ca/eng/stats/aviation/index.html)

## Repository Structure

```text
Aerosafe/
├── Data/       # Project datasets
├── database/   # Database backup
├── docs/       # Project documentation
├── scripts/    # Python scripts
├── sql/        # SQL scripts and analytical queries
└── README.md   # Project overview and setup instructions
```

## Application Workflow

Source Data → Python Data Processing → MySQL Database → SQL Views → Power BI Dashboard

## Setup and Execution

1. Clone or download the [GitHub repository](https://github.com/phani-lakkaraju/Aerosafe).
2. Install MySQL Server, MySQL Workbench and Power BI Desktop.
3. Import the provided database dump (`Aerosafe_db_sql.zip`) into MySQL using MySQL Workbench.
4. Verify that the required database tables and SQL views are available.
5. Open the supplied `Aerosafe_powerbi_visualization.pbix` file in Power BI Desktop.
6. Configure the MySQL connection and database credentials for your local environment. Install the required MySQL connector if prompted.
7. Refresh the dashboard and explore the interactive visualizations.

Python is required if you wish to rerun the data preprocessing workflow. The supplied database dump allows users to access the prepared data without repeating the preprocessing pipeline.

## Project Scope

AeroSafe supports historical aviation safety analysis and data-driven insights. It is an academic decision-support project, not a real-time flight monitoring or certified aviation safety system.

## Academic Information

- **Institution:** University of Windsor
- **Course:** BSMM 8730
- **Team:** Team 5
- **Project:** AeroSafe
- **Year:** 2026
