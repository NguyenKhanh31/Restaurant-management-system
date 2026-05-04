"""Quản lý khách hàng."""
import uuid
from .db import query, query_one, execute


def get_or_create_customer(branch_id: str, name: str, phone: str,
                            address: str = "") -> dict:
    """Tìm khách theo SĐT; nếu chưa có thì tạo mới."""
    existing = query_one(
        "SELECT * FROM customers WHERE branch_id = %s AND phone = %s",
        (branch_id, phone),
    )
    if existing:
        execute(
            "UPDATE customers SET visit_count = visit_count + 1, updated_at = NOW() WHERE id = %s",
            (existing["id"],),
        )
        existing["visit_count"] += 1
        return existing

    customer_id = str(uuid.uuid4())
    execute(
        """
        INSERT INTO customers (id, branch_id, name, phone, address, visit_count, created_at, updated_at)
        VALUES (%s, %s, %s, %s, %s, 1, NOW(), NOW())
        """,
        (customer_id, branch_id, name, phone or None, address or None),
    )
    return {"id": customer_id, "name": name, "phone": phone, "visit_count": 1}


def get_all_customers(branch_id: str) -> list[dict]:
    return query(
        """
        SELECT c.id, c.name, c.phone, c.address, c.visit_count, c.created_at,
               COUNT(o.id)                                       AS total_orders,
               COALESCE(SUM(o.total_amount), 0)                  AS total_spent
        FROM customers c
        LEFT JOIN orders o ON o.customer_id = c.id AND o.status IN ('PAID','SERVED')
        WHERE c.branch_id = %s
        GROUP BY c.id, c.name, c.phone, c.address, c.visit_count, c.created_at
        ORDER BY c.created_at DESC
        """,
        (branch_id,),
    )
