import os
import sys
from dotenv import load_dotenv
import gspread
from google.oauth2.service_account import Credentials
import pandas as pd
import json
from datetime import datetime
import logging

logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s',
    handlers=[
        logging.FileHandler('etl/logs/extract.log'),
        logging.StreamHandler()
    ]
)
logger = logging.getLogger(__name__)

load_dotenv()

class GoogleSheetsExtractor:

    def __init__(self):
        self.credentials_file = os.getenv('GOOGLE_APPLICATION_CREDENTIALS')
        self.sheet_url = os.getenv('GOOGLE_SHEET_URL')
        self.client = None
        self.sheet = None

    def connect(self):
        logger.info("🔑 Connecting to Google Sheets...")

        try:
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

            logger.info(f"✅ Connected to sheet: {self.sheet.title}")
            return True

        except Exception as e:
            logger.error(f"❌ Connection failed: {str(e)}")
            return False

    def extract_data(self):
        logger.info("📥 Extracting data...")

        try:
            worksheet = self.sheet.get_worksheet(0)
            data = worksheet.get_all_values()

            if len(data) > 0:
                headers = data[0]
                rows = data[1:]
                df = pd.DataFrame(rows, columns=headers)

                logger.info(f"✅ Extracted {len(df)} rows and {len(df.columns)} columns")
                logger.info(f"📋 Columns: {list(df.columns)}")

                return df
            else:
                logger.warning("⚠️  No data found in sheet")
                return None

        except Exception as e:
            logger.error(f"❌ Extraction failed: {str(e)}")
            return None

    def save_to_csv(self, df, output_dir='etl/data'):
        try:
            os.makedirs(output_dir, exist_ok=True)

            timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
            filepath = f"{output_dir}/extracted_data_{timestamp}.csv"

            df.to_csv(filepath, index=False)
            logger.info(f"✅ Data saved to CSV: {filepath}")

            return filepath

        except Exception as e:
            logger.error(f"❌ Failed to save CSV: {str(e)}")
            return None

    def save_to_json(self, df, output_dir='etl/data'):
        try:
            os.makedirs(output_dir, exist_ok=True)

            timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
            filepath = f"{output_dir}/extracted_data_{timestamp}.json"

            data = df.to_dict('records')

            with open(filepath, 'w') as f:
                json.dump(data, f, indent=2)

            logger.info(f"✅ Data saved to JSON: {filepath}")

            return filepath

        except Exception as e:
            logger.error(f"❌ Failed to save JSON: {str(e)}")
            return None

    def extract_metadata(self):
        try:
            worksheet = self.sheet.get_worksheet(0)

            metadata = {
                'sheet_title': self.sheet.title,
                'worksheet_title': worksheet.title,
                'row_count': worksheet.row_count,
                'col_count': worksheet.col_count,
                'last_update': datetime.now().isoformat(),
                'url': self.sheet_url
            }

            logger.info("✅ Metadata extracted")
            return metadata

        except Exception as e:
            logger.error(f"❌ Failed to extract metadata: {str(e)}")
            return None

def main():
    logger.info("\n" + "="*60)
    logger.info("📥 ETL PIPELINE - EXTRACT")
    logger.info("="*60)

    extractor = GoogleSheetsExtractor()

    if not extractor.connect():
        logger.error("Failed to connect to Google Sheets")
        return 1

    df = extractor.extract_data()
    if df is None:
        logger.error("Failed to extract data")
        return 1

    csv_file = extractor.save_to_csv(df)
    if csv_file is None:
        logger.error("Failed to save CSV")
        return 1

    json_file = extractor.save_to_json(df)
    if json_file is None:
        logger.error("Failed to save JSON")
        return 1

    metadata = extractor.extract_metadata()
    if metadata:
        metadata_file = 'etl/data/metadata.json'
        with open(metadata_file, 'w') as f:
            json.dump(metadata, f, indent=2)
        logger.info(f"✅ Metadata saved to: {metadata_file}")

    logger.info("\n🎉 Extraction completed successfully!")
    logger.info(f"📊 Extracted {len(df)} records")
    logger.info(f"💾 Files saved:")
    logger.info(f"   - CSV: {csv_file}")
    logger.info(f"   - JSON: {json_file}")

    return 0

if __name__ == "__main__":
    sys.exit(main())