import os
import sys
from dotenv import load_dotenv
import psycopg2
from psycopg2 import sql
import pandas as pd
import logging
import json
from datetime import datetime

logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s',
    handlers=[
        logging.FileHandler('etl/logs/load.log'),
        logging.StreamHandler()
    ]
)
logger = logging.getLogger(__name__)

load_dotenv()

class DataLoader:

    def __init__(self):
        self.database_url = os.getenv('DATABASE_URL')
        self.conn = None
        self.cursor = None
        self.load_stats = {
            'students_inserted': 0,
            'courses_inserted': 0,
            'enrollments_inserted': 0,
            'errors': []
        }

    def connect(self):
        try:
            logger.info("🔌 Connecting to NeonDB...")
            self.conn = psycopg2.connect(self.database_url)
            self.cursor = self.conn.cursor()
            logger.info("✅ Connected to database")
            return True
        except Exception as e:
            logger.error(f"❌ Connection failed: {str(e)}")
            return False

    def get_or_create_department(self, dept_code):
        try:
            dept_map = {
                'CS': ('Computer Science', 'CS'),
                'IT': ('Information Technology', 'IT'),
                'ECE': ('Electronics Engineering', 'ECE'),
                'ME': ('Mechanical Engineering', 'ME'),
                'CE': ('Civil Engineering', 'CE')
            }

            dept_name, code = dept_map.get(dept_code, (dept_code, dept_code))

            self.cursor.execute(
                "SELECT department_id FROM departments WHERE department_code = %s",
                (code,)
            )
            result = self.cursor.fetchone()

            if result:
                return result[0]

            self.cursor.execute(
        try:
            self.cursor.execute(
                "SELECT course_id FROM courses WHERE course_name = %s",
                (course_name,)
            )
            result = self.cursor.fetchone()

            if result:
                return result[0]

            course_code = course_name[:4].upper() + '101'

            self.cursor.execute(
        try:
            student_name = row.get('student_name')
            email = row.get('email')
            dept_code = row.get('dept')
            year = row.get('year')

            dept_id = self.get_or_create_department(dept_code) if dept_code else None

            try:
                current_year = int(year) if year else None
            except:
                current_year = None

            self.cursor.execute(
                "SELECT student_id FROM students WHERE email = %s",
                (email,)
            )
            result = self.cursor.fetchone()

            if result:
                student_id = result[0]
                logger.debug(f"   Student already exists: {email}")
            else:
                self.cursor.execute(
        try:
            course_name = row.get('course')
            grade = row.get('grade')
            dept_code = row.get('dept')

            dept_id = self.get_or_create_department(dept_code) if dept_code else None
            if not dept_id:
                return False

            course_id = self.get_or_create_course(course_name, dept_id) if course_name else None
            if not course_id:
                return False

            grade_points_map = {
                'A+': 4.0, 'A': 4.0, 'A-': 3.7,
                'B+': 3.3, 'B': 3.0, 'B-': 2.7,
                'C+': 2.3, 'C': 2.0, 'C-': 1.7,
                'D': 1.0, 'F': 0.0
            }
            grade_points = grade_points_map.get(grade, None)

            self.cursor.execute(
                "SELECT enrollment_id FROM enrollments WHERE student_id = %s AND course_id = %s",
                (student_id, course_id)
            )
            result = self.cursor.fetchone()

            if result:
                logger.debug(f"   Enrollment already exists for student {student_id}, course {course_id}")
                return True

            self.cursor.execute(
        logger.info("\n📊 Loading data into database...")
        logger.info(f"Total records to process: {len(df)}")

        for idx, row in df.iterrows():
            try:
                student_id = self.insert_student(row)

                if student_id:
                    self.insert_enrollment(student_id, row)

            except Exception as e:
                logger.error(f"❌ Error processing row {idx}: {str(e)}")
                self.load_stats['errors'].append({
                    'type': 'row_processing',
                    'row_index': idx,
                    'data': row.to_dict(),
                    'error': str(e)
                })

        logger.info("\n✅ Data loading complete")
        logger.info(f"📊 Students inserted: {self.load_stats['students_inserted']}")
        logger.info(f"📊 Courses created: {self.load_stats['courses_inserted']}")
        logger.info(f"📊 Enrollments inserted: {self.load_stats['enrollments_inserted']}")
        logger.info(f"❌ Errors: {len(self.load_stats['errors'])}")

    def save_load_report(self, report_file='etl/logs/load_report.json'):
        try:
            report = {
                'timestamp': datetime.now().isoformat(),
                'statistics': self.load_stats
            }

            with open(report_file, 'w') as f:
                json.dump(report, f, indent=2)

            logger.info(f"✅ Load report saved to: {report_file}")
            return report_file

        except Exception as e:
            logger.error(f"❌ Failed to save load report: {str(e)}")
            return None

    def close(self):
        if self.cursor:
            self.cursor.close()
        if self.conn:
            self.conn.close()
        logger.info("🔌 Database connection closed")

def main():
    logger.info("\n" + "="*60)
    logger.info("📥 ETL PIPELINE - LOAD")
    logger.info("="*60)

    try:
        transformed_file = 'etl/data/transformed_data.csv'

        if not os.path.exists(transformed_file):
            logger.error(f"❌ Transformed data file not found: {transformed_file}")
            return 1

        logger.info(f"📥 Loading transformed data from: {transformed_file}")
        df = pd.read_csv(transformed_file)
        logger.info(f"📊 Loaded {len(df)} records")

        loader = DataLoader()

        if not loader.connect():
            return 1

        loader.load_data(df)

        loader.save_load_report()

        loader.close()

        logger.info("\n🎉 Load completed successfully!")
        return 0

    except Exception as e:
        logger.error(f"\n❌ Error: {str(e)}")
        import traceback
        traceback.print_exc()
        return 1

if __name__ == "__main__":
    sys.exit(main())