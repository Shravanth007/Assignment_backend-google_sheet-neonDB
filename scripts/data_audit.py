import os
import sys
from dotenv import load_dotenv
import gspread
from google.oauth2.service_account import Credentials
import pandas as pd
from collections import Counter
import json
from datetime import datetime

load_dotenv()

class DataAuditor:

    def __init__(self):
        self.credentials_file = os.getenv('GOOGLE_APPLICATION_CREDENTIALS')
        self.sheet_url = os.getenv('GOOGLE_SHEET_URL')
        self.client = None
        self.sheet = None
        self.worksheet = None
        self.df = None
        self.audit_report = {}

    def connect(self):
        print("🔑 Connecting to Google Sheets...")

        scopes = [
            'https://www.googleapis.com/auth/spreadsheets',
            'https://www.googleapis.com/auth/drive'
        ]

        creds = Credentials.from_service_account_file(
            self.credentials_file,
            scopes=scopes
        )

        self.client = gspread.authorize(creds)
        self.sheet = self.client.open_by_url(self.sheet_url)
        self.worksheet = self.sheet.get_worksheet(0)

        print(f"✅ Connected to sheet: {self.sheet.title}")
        print(f"📊 Worksheet: {self.worksheet.title}")

    def extract_data(self):
        print("\n📥 Extracting data from Google Sheets...")

        data = self.worksheet.get_all_values()

        if len(data) > 0:
            headers = data[0]
            rows = data[1:]
            self.df = pd.DataFrame(rows, columns=headers)

            print(f"✅ Extracted {len(self.df)} rows and {len(self.df.columns)} columns")
            print(f"📋 Columns: {list(self.df.columns)}")
        else:
            print("❌ No data found in sheet")

    def analyze_basic_stats(self):
        print("\n" + "="*60)
        print("📊 BASIC STATISTICS")
        print("="*60)

        stats = {
            'total_rows': len(self.df),
            'total_columns': len(self.df.columns),
            'column_names': list(self.df.columns),
            'memory_usage': f"{self.df.memory_usage(deep=True).sum() / 1024:.2f} KB"
        }

        self.audit_report['basic_stats'] = stats

        print(f"Total Rows: {stats['total_rows']}")
        print(f"Total Columns: {stats['total_columns']}")
        print(f"Memory Usage: {stats['memory_usage']}")

    def analyze_missing_values(self):
        print("\n" + "="*60)
        print("🔍 MISSING VALUES ANALYSIS")
        print("="*60)

        missing_analysis = {}

        for col in self.df.columns:
            empty_count = (self.df[col] == '').sum()
            null_count = self.df[col].isna().sum()
            total_missing = empty_count + null_count
            percentage = (total_missing / len(self.df)) * 100

            missing_analysis[col] = {
                'empty_strings': int(empty_count),
                'null_values': int(null_count),
                'total_missing': int(total_missing),
                'percentage': round(percentage, 2)
            }

            if total_missing > 0:
                print(f"❌ {col}: {total_missing} missing ({percentage:.2f}%)")

        self.audit_report['missing_values'] = missing_analysis

    def analyze_duplicates(self):
        print("\n" + "="*60)
        print("🔄 DUPLICATE RECORDS ANALYSIS")
        print("="*60)

        full_duplicates = self.df.duplicated().sum()
        print(f"Full Duplicate Rows: {full_duplicates}")

        if full_duplicates > 0:
            print("\n📋 Sample duplicate rows:")
            duplicate_rows = self.df[self.df.duplicated(keep=False)].head(10)
            print(duplicate_rows.to_string())

        duplicate_analysis = {
            'full_row_duplicates': int(full_duplicates)
        }

        for col in self.df.columns:
            col_duplicates = self.df[col].duplicated().sum()
            if col_duplicates > 0:
                duplicate_analysis[col] = {
                    'duplicate_count': int(col_duplicates),
                    'unique_values': int(self.df[col].nunique())
                }
                print(f"🔄 {col}: {col_duplicates} duplicates, {self.df[col].nunique()} unique values")

        self.audit_report['duplicates'] = duplicate_analysis

    def analyze_inconsistencies(self):
        print("\n" + "="*60)
        print("⚠️  DATA INCONSISTENCIES")
        print("="*60)

        inconsistencies = {}

        for col in self.df.columns:
            value_counts = self.df[col].value_counts()
            unique_values = self.df[col].nunique()

            inconsistencies[col] = {
                'unique_values': int(unique_values),
                'top_5_values': {str(k): int(v) for k, v in value_counts.head(5).items()},
                'data_types': {str(k): int(v) for k, v in self.df[col].apply(type).value_counts().items()}
            }

            print(f"\n📊 {col} - {unique_values} unique values")
            print(f"   Top values: {list(value_counts.head(5).index)}")

            if unique_values > 1:
                stripped_values = self.df[col].str.strip()
                if stripped_values.nunique() < unique_values:
                    print(f"   ⚠️  Found values with extra spaces")
                    inconsistencies[col]['space_issues'] = True

                if self.df[col].dtype == object:
                    lower_values = self.df[col].str.lower()
                    if lower_values.nunique() < unique_values:
                        print(f"   ⚠️  Found case inconsistencies")
                        inconsistencies[col]['case_issues'] = True

        self.audit_report['inconsistencies'] = inconsistencies

    def identify_entities(self):
        print("\n" + "="*60)
        print("🗄️  ENTITY IDENTIFICATION")
        print("="*60)

        entities = {
            'Student': [],
            'Department': [],
            'Course': [],
            'Enrollment': []
        }

        for col in self.df.columns:
            col_lower = col.lower()

            if any(keyword in col_lower for keyword in ['student', 'name', 'email']):
                entities['Student'].append(col)
            elif any(keyword in col_lower for keyword in ['dept', 'department']):
                entities['Department'].append(col)
            elif any(keyword in col_lower for keyword in ['course', 'subject']):
                entities['Course'].append(col)
            elif any(keyword in col_lower for keyword in ['grade', 'mark', 'score', 'year', 'semester']):
                entities['Enrollment'].append(col)

        print("\n📋 Identified Entities:")
        for entity, columns in entities.items():
            if columns:
                print(f"\n{entity}:")
                for col in columns:
                    print(f"  - {col}")

        self.audit_report['entities'] = entities

    def create_column_mapping(self):
        print("\n" + "="*60)
        print("🗺️  COLUMN MAPPING FOR DATABASE SCHEMA")
        print("="*60)

        column_mapping = {}

        for col in self.df.columns:
            col_lower = col.lower().replace(' ', '_')

            sample_values = self.df[col].dropna().head(100)

            if sample_values.empty:
                suggested_type = 'VARCHAR(255)'
            elif sample_values.str.match(r'^\d+$').all():
                suggested_type = 'INTEGER'
            elif sample_values.str.match(r'^\d+\.\d+$').all():
                suggested_type = 'DECIMAL(10,2)'
            elif sample_values.str.contains('@').any():
                suggested_type = 'VARCHAR(255) UNIQUE'
            else:
                max_length = sample_values.str.len().max()
                suggested_type = f'VARCHAR({min(max_length * 2, 255)})'

            column_mapping[col] = {
                'target_column': col_lower,
                'suggested_type': suggested_type,
                'nullable': self.audit_report['missing_values'][col]['total_missing'] > 0
            }

            print(f"{col} -> {col_lower} ({suggested_type})")

        self.audit_report['column_mapping'] = column_mapping

    def save_report(self):
        print("\n💾 Saving audit report...")

        timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
        report_file = f"docs/data_audit_report_{timestamp}.json"

        with open(report_file, 'w') as f:
            json.dump(self.audit_report, f, indent=2, default=str)

        print(f"✅ Report saved to: {report_file}")

        sample_file = f"docs/data_sample_{timestamp}.csv"
        self.df.head(100).to_csv(sample_file, index=False)
        print(f"✅ Data sample saved to: {sample_file}")

    def generate_summary(self):
        print("\n" + "="*60)
        print("📝 AUDIT SUMMARY")
        print("="*60)

        print(f"""
✅ Total Records: {self.audit_report['basic_stats']['total_rows']}
✅ Total Columns: {self.audit_report['basic_stats']['total_columns']}

❌ Data Quality Issues Found:
   - Full Duplicate Rows: {self.audit_report['duplicates']['full_row_duplicates']}
   - Columns with Missing Values: {sum(1 for v in self.audit_report['missing_values'].values() if v['total_missing'] > 0)}
   - Potential Inconsistencies: Multiple formatting variations detected

🗄️  Identified Entities:
   - Student (name, email attributes)
   - Department (dept attributes)
   - Course (course attributes)
   - Enrollment (grade, year attributes)

🔧 Recommended Actions:
   1. Deduplicate records based on key columns (email, student_name)
   2. Standardize department names (CS vs Computer Science)
   3. Normalize year values (1 vs First)
   4. Handle missing values (fill or remove)
   5. Create separate tables for Students, Departments, Courses, Enrollments
   6. Implement foreign key relationships
    print("\n" + "="*60)
    print("🔍 DATA AUDIT & ASSESSMENT")
    print("="*60)

    auditor = DataAuditor()

    try:
        auditor.connect()
        auditor.extract_data()

        auditor.analyze_basic_stats()
        auditor.analyze_missing_values()
        auditor.analyze_duplicates()
        auditor.analyze_inconsistencies()
        auditor.identify_entities()
        auditor.create_column_mapping()

        auditor.save_report()

        auditor.generate_summary()

        print("\n🎉 Data audit completed successfully!")
        return 0

    except Exception as e:
        print(f"\n❌ Error during audit: {str(e)}")
        import traceback
        traceback.print_exc()
        return 1

if __name__ == "__main__":
    sys.exit(main())