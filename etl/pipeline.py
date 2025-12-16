import sys
import logging
from datetime import datetime
import os

sys.path.append(os.path.dirname(os.path.abspath(__file__)))

from extract import GoogleSheetsExtractor
from transform import DataTransformer
from load import DataLoader

logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s',
    handlers=[
        logging.FileHandler('etl/logs/pipeline.log'),
        logging.StreamHandler()
    ]
)
logger = logging.getLogger(__name__)

class ETLPipeline:

    def __init__(self):
        self.start_time = datetime.now()
        self.extractor = GoogleSheetsExtractor()
        self.transformer = None
        self.loader = DataLoader()
        self.extracted_df = None
        self.transformed_df = None

    def run(self):
        logger.info("\n" + "="*70)
        logger.info("🚀 STARTING COMPLETE ETL PIPELINE")
        logger.info("="*70)
        logger.info(f"⏰ Start Time: {self.start_time.strftime('%Y-%m-%d %H:%M:%S')}")

        try:
            logger.info("\n" + "="*70)
            logger.info("STEP 1: EXTRACT")
            logger.info("="*70)

            if not self.extractor.connect():
                logger.error("❌ Extraction failed: Could not connect")
                return False

            self.extracted_df = self.extractor.extract_data()
            if self.extracted_df is None:
                logger.error("❌ Extraction failed: No data extracted")
                return False

            self.extractor.save_to_csv(self.extracted_df)
            self.extractor.save_to_json(self.extracted_df)
            self.extractor.extract_metadata()

            logger.info(f"✅ Step 1 Complete: Extracted {len(self.extracted_df)} records")

            logger.info("\n" + "="*70)
            logger.info("STEP 2: TRANSFORM")
            logger.info("="*70)

            self.transformer = DataTransformer(self.extracted_df)
            self.transformed_df = self.transformer.transform_all()

            if self.transformed_df is None or len(self.transformed_df) == 0:
                logger.error("❌ Transformation failed: No data after transformation")
                return False

            self.transformer.save_transformed_data()
            self.transformer.save_report()

            logger.info(f"✅ Step 2 Complete: Transformed {len(self.transformed_df)} records")

            logger.info("\n" + "="*70)
            logger.info("STEP 3: LOAD")
            logger.info("="*70)

            if not self.loader.connect():
                logger.error("❌ Load failed: Could not connect to database")
                return False

            self.loader.load_data(self.transformed_df)
            self.loader.save_load_report()
            self.loader.close()

            logger.info(f"✅ Step 3 Complete: Loaded data into database")

            self.print_summary()

            return True

        except Exception as e:
            logger.error(f"❌ Pipeline failed: {str(e)}")
            import traceback
            traceback.print_exc()
            return False

    def print_summary(self):
        end_time = datetime.now()
        duration = (end_time - self.start_time).total_seconds()

        logger.info("\n" + "="*70)
        logger.info("📊 ETL PIPELINE SUMMARY")
        logger.info("="*70)

        logger.info(f"\n⏰ Execution Time:")
        logger.info(f"   Start: {self.start_time.strftime('%Y-%m-%d %H:%M:%S')}")
        logger.info(f"   End:   {end_time.strftime('%Y-%m-%d %H:%M:%S')}")
        logger.info(f"   Duration: {duration:.2f} seconds")

        logger.info(f"\n📊 Data Flow:")
        logger.info(f"   Extracted: {len(self.extracted_df)} records")
        logger.info(f"   Transformed: {len(self.transformed_df)} records")
        logger.info(f"   Removed: {len(self.extracted_df) - len(self.transformed_df)} records")

        if self.transformer:
            report = self.transformer.get_transformation_report()
            logger.info(f"\n🔧 Transformations Applied: {len(report['transformations'])}")
            for transform in report['transformations']:
                logger.info(f"   - {transform['message']}")

        if self.loader.load_stats:
            stats = self.loader.load_stats
            logger.info(f"\n📥 Load Statistics:")
            logger.info(f"   Students Inserted: {stats['students_inserted']}")
            logger.info(f"   Courses Created: {stats['courses_inserted']}")
            logger.info(f"   Enrollments Inserted: {stats['enrollments_inserted']}")
            logger.info(f"   Errors: {len(stats['errors'])}")

        logger.info("\n✅ ETL Pipeline completed successfully!")
        logger.info("="*70)

def main():
    pipeline = ETLPipeline()
    success = pipeline.run()

    return 0 if success else 1

if __name__ == "__main__":
    sys.exit(main())