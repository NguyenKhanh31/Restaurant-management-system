"""Quản lý hóa đơn."""
from .db import query, execute


def get_invoices(branch_id: str, limit: int = 50) -> list[dict]:
    return query(
        """
        SELECT inv.id, inv.total_amount, inv.payment_method, inv.payment_date, inv.created_at,
               o.order_number,
               t.label  AS table_label,
               c.name   AS customer_name,
               c.phone  AS customer_phone
        FROM invoices inv
        JOIN orders o               ON inv.order_id = o.id
        JOIN restaurant_tables t    ON inv.table_id = t.id
        LEFT JOIN customers c       ON inv.customer_id = c.id
        WHERE inv.branch_id = %s
        ORDER BY inv.created_at DESC
        LIMIT %s
        """,
        (branch_id, limit),
    )


def generate_invoice(order_id: str, payment_method: str = "CASH") -> dict:
    """Gọi stored procedure sp_generate_invoice."""
    from .db import get_conn
    with get_conn() as conn:
        cur = conn.cursor(dictionary=True)
        cur.callproc("sp_generate_invoice", (order_id, payment_method))
        result = None
        for res in cur.stored_results():
            result = res.fetchone()
        cur.close()
        conn.commit()
    return result or {}
