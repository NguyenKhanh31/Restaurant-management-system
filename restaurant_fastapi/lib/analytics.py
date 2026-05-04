"""Query analytics — chạy trên MySQL 8.0."""
from datetime import date
from .db import query, query_one


def get_kpis(branch_id: str, start: date, end: date) -> dict:
    row = query_one(
        """
        SELECT
          SUM(CASE WHEN status IN ('PAID','SERVED') THEN 1 ELSE 0 END)             AS orders,
          COALESCE(SUM(CASE WHEN status IN ('PAID','SERVED') THEN total_amount ELSE 0 END), 0) AS revenue,
          COALESCE(AVG(CASE WHEN status IN ('PAID','SERVED') THEN total_amount END), 0)        AS avg_order,
          SUM(CASE WHEN status = 'CANCELLED' THEN 1 ELSE 0 END)                    AS cancelled
        FROM orders
        WHERE branch_id = %s
          AND DATE(created_at) BETWEEN %s AND %s
        """,
        (branch_id, start, end),
    )
    return {
        "orders":    int(row["orders"] or 0),
        "revenue":   int(row["revenue"] or 0),
        "avg_order": int(row["avg_order"] or 0),
        "cancelled": int(row["cancelled"] or 0),
    }


def revenue_by_day(branch_id: str, start: date, end: date) -> list[dict]:
    return query(
        """
        SELECT
          DATE(created_at)  AS day,
          COUNT(*)          AS orders,
          SUM(total_amount) AS revenue
        FROM orders
        WHERE branch_id = %s
          AND status IN ('PAID','SERVED')
          AND DATE(created_at) BETWEEN %s AND %s
        GROUP BY DATE(created_at)
        ORDER BY day
        """,
        (branch_id, start, end),
    )


def revenue_by_hour(branch_id: str, start: date, end: date) -> list[dict]:
    return query(
        """
        SELECT
          HOUR(created_at)  AS hour,
          COUNT(*)          AS orders,
          SUM(total_amount) AS revenue
        FROM orders
        WHERE branch_id = %s
          AND status IN ('PAID','SERVED')
          AND DATE(created_at) BETWEEN %s AND %s
        GROUP BY HOUR(created_at)
        ORDER BY hour
        """,
        (branch_id, start, end),
    )


def revenue_by_dow(branch_id: str, start: date, end: date) -> list[dict]:
    """
    Doanh thu theo thứ trong tuần.
    Chuyển DAYOFWEEK MySQL (1=CN,2=T2,...,7=T7) sang ISO (1=T2,...,7=CN).
    """
    return query(
        """
        SELECT
          IF(DAYOFWEEK(created_at) = 1, 7, DAYOFWEEK(created_at) - 1) AS dow,
          COUNT(*)          AS orders,
          SUM(total_amount) AS revenue
        FROM orders
        WHERE branch_id = %s
          AND status IN ('PAID','SERVED')
          AND DATE(created_at) BETWEEN %s AND %s
        GROUP BY dow
        ORDER BY dow
        """,
        (branch_id, start, end),
    )


def top_items(branch_id: str, start: date, end: date, limit: int = 20) -> list[dict]:
    return query(
        """
        SELECT
          mi.id,
          mi.name,
          mc.name        AS category_name,
          SUM(ol.quantity)    AS qty,
          SUM(ol.line_total)  AS revenue
        FROM order_lines ol
        JOIN orders o           ON ol.order_id = o.id
        JOIN menu_items mi      ON ol.menu_item_id = mi.id
        JOIN menu_categories mc ON mi.category_id = mc.id
        WHERE o.branch_id = %s
          AND o.status IN ('PAID','SERVED')
          AND DATE(o.created_at) BETWEEN %s AND %s
        GROUP BY mi.id, mi.name, mc.name
        ORDER BY revenue DESC
        LIMIT %s
        """,
        (branch_id, start, end, limit),
    )


def revenue_by_category(branch_id: str, start: date, end: date) -> list[dict]:
    return query(
        """
        SELECT
          mc.name        AS category,
          SUM(ol.quantity)    AS qty,
          SUM(ol.line_total)  AS revenue
        FROM order_lines ol
        JOIN orders o            ON ol.order_id = o.id
        JOIN menu_items mi       ON ol.menu_item_id = mi.id
        JOIN menu_categories mc  ON mi.category_id = mc.id
        WHERE o.branch_id = %s
          AND o.status IN ('PAID','SERVED')
          AND DATE(o.created_at) BETWEEN %s AND %s
        GROUP BY mc.name
        ORDER BY revenue DESC
        """,
        (branch_id, start, end),
    )


def revenue_by_table(branch_id: str, start: date, end: date) -> list[dict]:
    return query(
        """
        SELECT
          t.label,
          COUNT(*)            AS orders,
          SUM(o.total_amount) AS revenue,
          AVG(o.total_amount) AS avg_check
        FROM orders o
        JOIN restaurant_tables t ON o.table_id = t.id
        WHERE o.branch_id = %s
          AND o.status IN ('PAID','SERVED')
          AND DATE(o.created_at) BETWEEN %s AND %s
        GROUP BY t.label
        ORDER BY revenue DESC
        """,
        (branch_id, start, end),
    )
