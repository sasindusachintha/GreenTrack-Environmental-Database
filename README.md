# GreenTrack – Environmental Monitoring Database (SQL Server)

## Overview
GreenTrack is a relational database system designed for **environmental monitoring**. It collects and manages data from IoT sensors to track air quality, water pollution, temperature, waste management, and other environmental events. The system allows users to generate reports, receive alerts, and manage responses effectively.

## Features
- Manage sensors, locations, and sensor types
- Track environmental events and severity
- Record and analyze sensor data (air, water, temperature, waste)
- Generate reports for administrators, citizens, and environmental groups
- Threshold alerts for critical environmental conditions
- Stored procedures and triggers for automated updates

## Technologies
- Microsoft SQL Server
- SQL Server Management Studio (SSMS)
- SQL scripts for database creation, data insertion, and queries

## How to Run
1. Open **SQL Server Management Studio (SSMS)**.
2. Create a new database.
3. Execute the SQL scripts in the **database/** folder in order:
   1. `01_create_database.sql`
   2. `02_tables_constraints.sql`
   3. `03_insert_sample_data.sql`
   4. `04_procedures_triggers.sql`
   5. `05_queries.sql`
4. The system is now ready for querying and testing.

## Notes
- SQL logins and passwords are **omitted** for security reasons.
- Sample data has been provided for demonstration purposes.
- Stored procedures and triggers automate event logging and sensor status updates.

## Authors
- **Sasindu Sachintha** – Developer & Database Designer

## License
This project is licensed under the MIT License. See [LICENSE](LICENSE) file for details.
