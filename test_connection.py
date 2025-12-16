import os
import sys
from dotenv import load_dotenv
import psycopg2
import gspread
from google.oauth2.service_account import Credentials

load_dotenv()

def test_postgres_connection():
    print("\n" + "="*50)
    print("Testing PostgreSQL/NeonDB Connection")
    print("="*50)

    try:
        database_url = os.getenv('DATABASE_URL')
        if not database_url:
            print("❌ ERROR: DATABASE_URL not found in .env file")
            return False

        print(f"📡 Connecting to NeonDB...")
        conn = psycopg2.connect(database_url)
        cursor = conn.cursor()

        cursor.execute("SELECT version();")
        db_version = cursor.fetchone()[0]

        print(f"✅ Connected to PostgreSQL/NeonDB Successfully!")
        print(f"📊 Database Version: {db_version[:50]}...")

        cursor.execute("SELECT current_database();")
        db_name = cursor.fetchone()[0]
        print(f"🗄️  Database Name: {db_name}")

        cursor.close()
        conn.close()
        return True

    except Exception as e:
        print(f"❌ Connection Failed: {str(e)}")
        return False

def test_google_sheets_access():
    print("\n" + "="*50)
    print("Testing Google Sheets API Access")
    print("="*50)

    try:
        credentials_file = os.getenv('GOOGLE_APPLICATION_CREDENTIALS')
        sheet_url = os.getenv('GOOGLE_SHEET_URL')

        if not credentials_file:
            print("❌ ERROR: GOOGLE_APPLICATION_CREDENTIALS not found in .env file")
            return False

        if not sheet_url:
            print("❌ ERROR: GOOGLE_SHEET_URL not found in .env file")
            return False

        print(f"🔑 Loading service account credentials...")

        scopes = [
            'https://www.googleapis.com/auth/spreadsheets',
            'https://www.googleapis.com/auth/drive'
        ]

        creds = Credentials.from_service_account_file(
            credentials_file,
            scopes=scopes
        )

        client = gspread.authorize(creds)

        print(f"📊 Opening Google Sheet...")
        sheet = client.open_by_url(sheet_url)

        print(f"✅ Google Sheets API Access Successful!")
        print(f"📋 Sheet Title: {sheet.title}")
        print(f"📄 Worksheets: {[ws.title for ws in sheet.worksheets()]}")

        worksheet = sheet.get_worksheet(0)
        print(f"📊 First Worksheet: {worksheet.title}")
        print(f"📏 Rows: {worksheet.row_count}, Columns: {worksheet.col_count}")

        sample_data = worksheet.get_all_values()[:3]
        print(f"\n📝 Sample Data (first 3 rows):")
        for i, row in enumerate(sample_data, 1):
            print(f"   Row {i}: {row}")

        return True

    except FileNotFoundError:
        print(f"❌ ERROR: Credentials file not found: {credentials_file}")
        return False
    except Exception as e:
        print(f"❌ Google Sheets Access Failed: {str(e)}")
        return False

def main():
    print("\n" + "="*50)
    print("🚀 ENVIRONMENT SETUP VERIFICATION")
    print("="*50)

    db_success = test_postgres_connection()

    sheets_success = test_google_sheets_access()

    print("\n" + "="*50)
    print("📋 TEST SUMMARY")
    print("="*50)
    print(f"PostgreSQL/NeonDB Connection: {'✅ PASS' if db_success else '❌ FAIL'}")
    print(f"Google Sheets API Access: {'✅ PASS' if sheets_success else '❌ FAIL'}")

    if db_success and sheets_success:
        print("\n🎉 All tests passed! Environment setup is complete.")
        return 0
    else:
        print("\n⚠️  Some tests failed. Please check the errors above.")
        return 1

if __name__ == "__main__":
    sys.exit(main())