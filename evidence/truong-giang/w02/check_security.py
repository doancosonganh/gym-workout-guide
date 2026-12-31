import base64
import sqlite3
import sys
from pathlib import Path
from urllib.parse import quote, unquote

ROOT_DIR = Path(__file__).resolve().parents[3]
if str(ROOT_DIR) not in sys.path:
    sys.path.insert(0, str(ROOT_DIR))

from backend.utils.security import (
    decrypt_note,
    encrypt_note,
    hash_password,
    verify_password,
)


def demo_encoding():
    print("=== 1. ENCODING (BASE64 & URL ENCODING - GIAI NGUOC DUOC) ===")
    raw_text = "user=truong_giang&note=Dau vai phai 100%"

    b64_encoded = base64.b64encode(raw_text.encode("utf-8")).decode("utf-8")
    b64_decoded = base64.b64decode(b64_encoded.encode("utf-8")).decode("utf-8")
    print(f"Goc           : {raw_text}")
    print(f"Base64 encode : {b64_encoded}")
    print(f"Base64 decode : {b64_decoded}")

    url_encoded = quote(raw_text, safe="")
    url_decoded = unquote(url_encoded)
    print(f"URL encode    : {url_encoded}")
    print(f"URL decode    : {url_decoded}")
    print("-> Ket luan: Encoding chi de truyen tai du lieu, KHONG phai bao mat.\n")


def demo_bcrypt():
    print("=== 2. HASHING MAT KHAU (BCRYPT + SALT NGAU NHIEN) ===")
    password = "GymPassword@2026"
    hash_1 = hash_password(password)
    hash_2 = hash_password(password)

    print(f"Mat khau goc  : {password}")
    print(f"Hash lan 1    : {hash_1}")
    print(f"Hash lan 2    : {hash_2}")
    print(f"2 hash khac nhau?        : {hash_1 != hash_2}")
    print(f"Verify dung voi Hash 1   : {verify_password(password, hash_1)}")
    print(f"Verify dung voi Hash 2   : {verify_password(password, hash_2)}")
    print(f"Verify sai mat khau      : {verify_password('SaiMatKhau', hash_1)}\n")


def demo_fernet():
    print("=== 3. MA HOA GHI CHU SUC KHOE (FERNET) ===")
    health_note = "Chan thuong khop goi trai, han che squat ta nang"
    encrypted = encrypt_note(health_note)
    decrypted = decrypt_note(encrypted)

    print(f"Ghi chu goc   : {health_note}")
    print(f"Da ma hoa     : {encrypted}")
    print(f"Giai ma lai   : {decrypted}\n")


def demo_sql_injection():
    print("=== 4. SQL INJECTION: NOI CHUOI VS THAM SO HOA (%s) ===")
    payload = "' OR '1'='1"

    unsafe_sql = f"SELECT id, email FROM users WHERE email = '{payload}'"
    safe_sql_pg = "SELECT id, email FROM users WHERE email = %s"

    print(f"Input doc hai                : {payload}")
    print(f"[NGUY HIEM] Noi chuoi        : {unsafe_sql}")
    print(f"[AN TOAN]   PostgreSQL %s    : {safe_sql_pg} | params = ({payload!r},)")

    conn = sqlite3.connect(":memory:")
    cur = conn.cursor()
    cur.execute("CREATE TABLE users (id INTEGER, email TEXT)")
    cur.executemany(
        "INSERT INTO users VALUES (?, ?)",
        [(1, "admin@gym.local"), (2, "giang@gym.local")],
    )

    leaked_rows = cur.execute(unsafe_sql).fetchall()
    safe_rows = cur.execute(
        "SELECT id, email FROM users WHERE email = ?", (payload,)
    ).fetchall()
    conn.close()

    print(f"Ket qua noi chuoi (BI LO)    : {leaked_rows}")
    print(f"Ket qua tham so hoa (AN TOAN): {safe_rows}\n")


if __name__ == "__main__":
    demo_encoding()
    demo_bcrypt()
    demo_fernet()
    demo_sql_injection()