"""
Kết nối MySQL 8.0 via mysql-connector-python.
Connection pool 1-10, mọi query trả về list[dict].
"""
import os
from contextlib import contextmanager
import mysql.connector
from mysql.connector import pooling
from dotenv import load_dotenv

load_dotenv()

_pool = pooling.MySQLConnectionPool(
    pool_name="restaurant_pool",
    pool_size=10,
    pool_reset_session=True,
    host=os.getenv("DB_HOST", "localhost"),
    port=int(os.getenv("DB_PORT", "3306")),
    user=os.getenv("DB_USER", "restaurant"),
    password=os.getenv("DB_PASSWORD", "restaurant123"),
    database=os.getenv("DB_NAME", "restaurant_qr"),
    charset="utf8mb4",
    autocommit=False,
)


@contextmanager
def get_conn():
    conn = _pool.get_connection()
    try:
        yield conn
    finally:
        conn.close()


def query(sql: str, params=None) -> list[dict]:
    with get_conn() as conn:
        cur = conn.cursor(dictionary=True)
        cur.execute(sql, params or ())
        rows = cur.fetchall()
        cur.close()
        return rows


def query_one(sql: str, params=None) -> dict | None:
    rows = query(sql, params)
    return rows[0] if rows else None


def execute(sql: str, params=None) -> int:
    with get_conn() as conn:
        cur = conn.cursor()
        cur.execute(sql, params or ())
        count = cur.rowcount
        cur.close()
        conn.commit()
        return count


@contextmanager
def transaction():
    """
    Context manager cho transaction. Yield cursor dictionary.
    Tự rollback khi có lỗi.
    """
    conn = _pool.get_connection()
    cur = conn.cursor(dictionary=True)
    try:
        conn.start_transaction()
        yield cur
        conn.commit()
    except Exception:
        conn.rollback()
        raise
    finally:
        cur.close()
        conn.close()


def in_list(items: list) -> tuple[str, tuple]:
    """
    Helper cho IN clause. Trả về (placeholders, params_tuple).
    Ví dụ: in_list(['a','b']) → ('%s,%s', ('a','b'))
    """
    if not items:
        return "NULL", ()
    return ",".join(["%s"] * len(items)), tuple(items)
