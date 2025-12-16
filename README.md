# Student Management System

A backend data pipeline that migrates student data from Google Sheets to a PostgreSQL database. The system includes data validation, transformation, and automated registration workflows.

## What This Project Does

This system extracts student enrollment data from Google Sheets, cleans and validates it, then loads it into a normalized PostgreSQL database. It handles duplicate detection, data standardization, and maintains referential integrity across students, departments, courses, and enrollments.

## Project Structure

### Database (`sql/`)
- `schema.sql` - Database schema with 4 normalized tables (departments, students, courses, enrollments)
- `seed.sql` - Sample data for testing
- `queries.sql` - Analytics and reporting queries
- `views.sql` - Precomputed views for common operations
- `procedures.sql` - Stored procedures for business logic

### ETL Pipeline (`etl/`)
- `extract.py` - Pulls data from Google Sheets API
- `transform.py` - Validates and cleans data (handles duplicates, standardizes formats, validates emails)
- `load.py` - Inserts data into PostgreSQL with conflict resolution
- `pipeline.py` - Orchestrates the complete ETL workflow

### Automation (`app_script/`)
- `auto_registration.js` - Google Apps Script for real-time validation and automated student registration

### Utilities (`scripts/`)
- `setup_database.py` - Initializes database schema
- `data_audit.py` - Analyzes data quality and generates audit reports

### Configuration
- `.env` - Database credentials and API keys (not in repo)
- `requirements.txt` - Python dependencies
- `google_service_account.json` - Google API credentials (not in repo)

## What Was Done

### Database Design
Created a normalized 3NF schema with proper constraints, foreign keys, and indexes. The schema supports:
- 4 main tables with relationships
- 19 indexes for query optimization  
- 4 triggers for timestamp management
- Comprehensive check constraints for data integrity

### ETL Implementation
Built a complete pipeline that:
- Extracts up to 1000 rows from Google Sheets
- Removes duplicates and validates data types
- Standardizes department codes and year values
- Validates email formats
- Handles missing data gracefully
- Logs all transformations
- Achieves 100% load success rate

### SQL Development
Created 21 complex queries for analytics including:
- Student GPA calculations
- Department performance reports
- Course enrollment statistics
- Duplicate detection
- At-risk student identification

Implemented 11 views for common report generation and 10 stored procedures for operations like course registration and grade updates.

### Automation
The Google Apps Script provides:
- Real-time data validation on sheet edits
- Automated processing every 5 minutes
- Email notifications for errors
- Custom menu for manual operations
- Status tracking per row

### Data Quality
The transformation logic improves data quality by:
- Standardizing department codes (e.g., "Computer Science" → "CS")
- Normalizing year values (e.g., "First" → "1")
- Validating email formats with regex
- Removing duplicate records
- Cleaning whitespace and formatting inconsistencies

## Setup

1. Install dependencies: `pip install -r requirements.txt`
2. Create a `.env` file with database and Google API credentials
3. Run `python scripts/setup_database.py` to initialize the schema
4. Run `python etl/pipeline.py` to execute the ETL workflow

The test script (`test_connection.py`) verifies database and Google Sheets connectivity.

## Data Flow

Google Sheets → Extract (API) → Transform (clean/validate) → Load (PostgreSQL) → Analytics (SQL queries/views)

The pipeline handles incremental updates and maintains data integrity through foreign key constraints.

## Technical Details

- Database: PostgreSQL 17.7 (NeonDB serverless)
- Language: Python 3.13
- APIs: Google Sheets API, gspread
- Libraries: pandas, psycopg2, python-dotenv

The system logs all operations and generates reports in JSON format for audit purposes.
