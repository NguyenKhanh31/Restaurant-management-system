"""Quản lý đặt bàn."""
import uuid
from .db import query, query_one, execute


def get_reservations(branch_id: str, date_filter: str = "") -> list[dict]:
    sql = """
        SELECT r.id, r.reserved_at, r.guest_count, r.status, r.note,
               c.name  AS customer_name,
               c.phone AS customer_phone,
               t.label AS table_label
        FROM reservations r
        LEFT JOIN customers c ON r.customer_id = c.id
        JOIN restaurant_tables t ON r.table_id = t.id
        WHERE r.branch_id = %s
    """
    params: list = [branch_id]
    if date_filter:
        sql += " AND DATE(r.reserved_at) = %s"
        params.append(date_filter)
    sql += " ORDER BY r.reserved_at ASC"
    return query(sql, tuple(params))


def create_reservation(branch_id: str, customer_id: str, table_id: str,
                        reserved_at: str, guest_count: int, note: str = "") -> str:
    res_id = str(uuid.uuid4())
    execute(
        """
        INSERT INTO reservations
          (id, branch_id, customer_id, table_id, reserved_at, guest_count, status, note, created_at, updated_at)
        VALUES (%s, %s, %s, %s, %s, %s, 'PENDING', %s, NOW(), NOW())
        """,
        (res_id, branch_id, customer_id, table_id, reserved_at, guest_count, note or None),
    )
    return res_id


def update_reservation_status(res_id: str, status: str) -> None:
    execute(
        "UPDATE reservations SET status = %s, updated_at = NOW() WHERE id = %s",
        (status, res_id),
    )
