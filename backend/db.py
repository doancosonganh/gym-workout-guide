import os
from dotenv import load_dotenv
import psycopg

load_dotenv()

DB_URL = os.getenv("DB_URL")


def get_connection():
    if not DB_URL:
        raise ValueError("Chua cau hinh bien DB_URL trong file .env")
    return psycopg.connect(DB_URL)


if __name__ == "__main__":
    with get_connection() as conn:
        with conn.cursor() as cur:
            cur.execute("SELECT current_database(), current_user, inet_server_port();")
            db_name, user_name, port = cur.fetchone()
            print(f"Ket noi PostgreSQL thanh cong | DB: {db_name} | User: {user_name} | Port: {port}")