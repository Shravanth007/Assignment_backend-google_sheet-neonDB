import pandas as pd
import numpy as np
import logging
import json
import re
from datetime import datetime

logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s',
    handlers=[
        logging.FileHandler('etl/logs/transform.log'),
        logging.StreamHandler()
    ]
)
logger = logging.getLogger(__name__)

class DataTransformer:

    def __init__(self, df):
        self.df = df.copy()
        self.original_count = len(self.df)
        self.transformation_log = []

    def log_transformation(self, step, message, records_affected=0):
        log_entry = {
            'step': step,
            'message': message,
            'records_affected': records_affected,
            'timestamp': datetime.now().isoformat()
        }
        self.transformation_log.append(log_entry)
        logger.info(f"🔧 {message} (Records: {records_affected})")

    def remove_duplicates(self):
        logger.info("\n📋 Removing duplicates...")

        initial_count = len(self.df)

        self.df = self.df.drop_duplicates()

        duplicates_removed = initial_count - len(self.df)
        self.log_transformation(
            'remove_duplicates',
            f'Removed {duplicates_removed} duplicate rows',
            duplicates_removed
        )

        return self.df

    def handle_missing_values(self):
        logger.info("\n🔍 Handling missing values...")

        self.df = self.df.replace('', np.nan)

        for col in self.df.columns:
            missing_count = self.df[col].isna().sum()
            if missing_count > 0:
                logger.info(f"   ❌ {col}: {missing_count} missing values")

        critical_fields = ['email', 'student_name']
        initial_count = len(self.df)

        for field in critical_fields:
            if field in self.df.columns:
                self.df = self.df[self.df[field].notna()]

        removed = initial_count - len(self.df)
        self.log_transformation(
            'handle_missing',
            f'Removed {removed} rows with missing critical fields',
            removed
        )

        return self.df

    def standardize_department(self):
        logger.info("\n🏢 Standardizing department names...")

        if 'dept' not in self.df.columns:
            return self.df

        dept_mapping = {
            'cs': 'CS',
            'computer science': 'CS',
            'compsci': 'CS',
            'it': 'IT',
            'information technology': 'IT',
            'information tech': 'IT',
            'ece': 'ECE',
            'electronics': 'ECE',
            'me': 'ME',
            'mechanical': 'ME',
            'ce': 'CE',
            'civil': 'CE'
        }

        original_values = self.df['dept'].copy()
        self.df['dept'] = self.df['dept'].str.strip().str.lower()
        self.df['dept'] = self.df['dept'].map(dept_mapping).fillna(self.df['dept'].str.upper())

        changed_count = (original_values != self.df['dept']).sum()
        self.log_transformation(
            'standardize_dept',
            f'Standardized {changed_count} department names',
            changed_count
        )

        return self.df

    def standardize_year(self):
        logger.info("\n📅 Standardizing year values...")

        if 'year' not in self.df.columns:
            return self.df

        year_mapping = {
            'first': '1',
            '1st': '1',
            'one': '1',
            'second': '2',
            '2nd': '2',
            'two': '2',
            'third': '3',
            '3rd': '3',
            'three': '3',
            'fourth': '4',
            '4th': '4',
            'four': '4'
        }

        original_values = self.df['year'].copy()
        self.df['year'] = self.df['year'].str.strip().str.lower()
        self.df['year'] = self.df['year'].map(year_mapping).fillna(self.df['year'])

        changed_count = (original_values != self.df['year']).sum()
        self.log_transformation(
            'standardize_year',
            f'Standardized {changed_count} year values',
            changed_count
        )

        return self.df

    def standardize_grade(self):
        logger.info("\n📝 Standardizing grade values...")

        if 'grade' not in self.df.columns:
            return self.df

        valid_grades = ['A+', 'A', 'A-', 'B+', 'B', 'B-', 'C+', 'C', 'C-', 'D', 'F']

        original_values = self.df['grade'].copy()
        self.df['grade'] = self.df['grade'].str.strip().str.upper()

        invalid_mask = ~self.df['grade'].isin(valid_grades)
        invalid_count = invalid_mask.sum()

        if invalid_count > 0:
            logger.warning(f"   ⚠️  Found {invalid_count} invalid grades")

        changed_count = (original_values != self.df['grade']).sum()
        self.log_transformation(
            'standardize_grade',
            f'Standardized {changed_count} grade values',
            changed_count
        )

        return self.df

    def validate_email(self):
        logger.info("\n📧 Validating email addresses...")

        if 'email' not in self.df.columns:
            return self.df

        email_pattern = r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$'

        initial_count = len(self.df)

        self.df['email'] = self.df['email'].str.strip().str.lower()

        valid_emails = self.df['email'].str.match(email_pattern)
        invalid_count = (~valid_emails).sum()

        if invalid_count > 0:
            logger.warning(f"   ⚠️  Found {invalid_count} invalid emails")
            self.df = self.df[valid_emails]

        removed = initial_count - len(self.df)
        self.log_transformation(
            'validate_email',
            f'Removed {removed} rows with invalid emails',
            removed
        )

        return self.df

    def normalize_names(self):
        logger.info("\n👤 Normalizing student names...")

        if 'student_name' not in self.df.columns:
            return self.df

        original_values = self.df['student_name'].copy()
        self.df['student_name'] = self.df['student_name'].str.strip().str.title()

        changed_count = (original_values != self.df['student_name']).sum()
        self.log_transformation(
            'normalize_names',
            f'Normalized {changed_count} student names',
            changed_count
        )

        return self.df

    def transform_all(self):
        logger.info("\n" + "="*60)
        logger.info("🔄 TRANSFORMING DATA")
        logger.info("="*60)
        logger.info(f"Initial record count: {self.original_count}")

        self.remove_duplicates()
        self.handle_missing_values()
        self.validate_email()
        self.normalize_names()
        self.standardize_department()
        self.standardize_year()
        self.standardize_grade()

        final_count = len(self.df)
        logger.info(f"\n✅ Transformation complete")
        logger.info(f"📊 Final record count: {final_count}")
        logger.info(f"📉 Records removed: {self.original_count - final_count}")
        logger.info(f"📈 Data quality improved!")

        return self.df

    def get_transformation_report(self):
        return {
            'original_count': self.original_count,
            'final_count': len(self.df),
            'records_removed': self.original_count - len(self.df),
            'transformations': self.transformation_log
        }

    def save_transformed_data(self, output_file='etl/data/transformed_data.csv'):
        try:
            self.df.to_csv(output_file, index=False)
            logger.info(f"✅ Transformed data saved to: {output_file}")
            return output_file
        except Exception as e:
            logger.error(f"❌ Failed to save transformed data: {str(e)}")
            return None

    def save_report(self, report_file='etl/logs/transformation_report.json'):
        try:
            report = self.get_transformation_report()
            with open(report_file, 'w') as f:
                json.dump(report, f, indent=2)
            logger.info(f"✅ Transformation report saved to: {report_file}")
            return report_file
        except Exception as e:
            logger.error(f"❌ Failed to save report: {str(e)}")
            return None

def main():
    import sys
    import glob

    logger.info("\n" + "="*60)
    logger.info("🔄 ETL PIPELINE - TRANSFORM")
    logger.info("="*60)

    try:
        csv_files = glob.glob('etl/data/extracted_data_*.csv')
        if not csv_files:
            logger.error("❌ No extracted data files found")
            return 1

        latest_file = max(csv_files)
        logger.info(f"📥 Loading data from: {latest_file}")

        df = pd.read_csv(latest_file)
        logger.info(f"📊 Loaded {len(df)} records")

        transformer = DataTransformer(df)
        transformed_df = transformer.transform_all()

        transformer.save_transformed_data()

        transformer.save_report()

        logger.info("\n🎉 Transformation completed successfully!")
        return 0

    except Exception as e:
        logger.error(f"\n❌ Error: {str(e)}")
        import traceback
        traceback.print_exc()
        return 1

if __name__ == "__main__":
    import sys
    sys.exit(main())