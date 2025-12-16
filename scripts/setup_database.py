import os
import sys
from dotenv import load_dotenv
import psycopg2
from psycopg2 import sql

load_dotenv()

def execute_sql_file(cursor, filepath):
    print(f"\n📄 Executing {filepath}...")

    try:
        with open(filepath, 'r', encoding='utf-8') as f:
            sql_commands = f.read()

        cursor.execute(sql_commands)
        print(f"✅ Successfully executed {filepath}")
        return True

    except Exception as e:
        print(f"❌ Error executing {filepath}: {str(e)}")
        return False

def main():
    print("\n" + "="*60)
    print("🗄️  DATABASE SETUP")
    print("="*60)

    try:
        print("\n🔌 Connecting to NeonDB...")
        database_url = os.getenv('DATABASE_URL')
        conn = psycopg2.connect(database_url)
        conn.autocommit = True
        cursor = conn.cursor()

        print("✅ Connected successfully!")

        schema_file = 'sql/schema.sql'
        if os.path.exists(schema_file):
            if execute_sql_file(cursor, schema_file):
                print("✅ Schema created successfully")
            else:
                print("❌ Schema creation failed")
                return 1
        else:
            print(f"❌ Schema file not found: {schema_file}")
            return 1

        print("\n⏭️  Skipping seed data - Will use Google Sheets data only")

        print("\n📊 Verifying database tables...")
        cursor.execute("""
            SELECT table_name 
            FROM information_schema.tables 
            WHERE table_schema = 'public' 
            ORDER BY table_name;