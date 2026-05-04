"""Inventory: tính stock hiện tại từ event log, ghi event mới."""
import uuid
from .db import query, execute


def get_stock_summary(branch_id: str) -> list[dict]:
    """
    Tính stock hiện tại = SUM(quantity) của tất cả events theo ingredient.
    Append-only event-sourced — quantity dương = nhập, âm = tiêu thụ/hỏng.
    """
    return query(
        """
        SELECT
          i.id, i.name, i.name_ja, i.default_unit, i.low_stock_qty,
          COALESCE(SUM(ie.quantity), 0) AS current_stock,
          COUNT(ie.id) AS event_count
        FROM ingredients i
        LEFT JOIN inventory_events ie
          ON ie.ingredient_id = i.id AND ie.branch_id = %s
        WHERE i.branch_id = %s AND i.is_active = TRUE
        GROUP BY i.id, i.name, i.name_ja, i.default_unit, i.low_stock_qty
        ORDER BY i.name
        """,
        (branch_id, branch_id),
    )


def get_recent_events(branch_id: str, limit: int = 50) -> list[dict]:
    """Lịch sử event gần đây."""
    return query(
        """
        SELECT
          ie.id, ie.event_type, ie.quantity, ie.unit, ie.note, ie.created_at,
          i.name AS ingredient_name
        FROM inventory_events ie
        JOIN ingredients i ON ie.ingredient_id = i.id
        WHERE ie.branch_id = %s
        ORDER BY ie.created_at DESC
        LIMIT %s
        """,
        (branch_id, limit),
    )


def add_event(branch_id: str, ingredient_id: str, event_type: str,
              quantity: float, unit: str, note: str = "") -> str:
    """
    Ghi event mới. quantity âm cho CONSUME/WASTE.
    Trả về event_id.
    """
    if event_type not in ("STOCK_IN", "CONSUME", "WASTE", "ADJUST"):
        raise ValueError(f"event_type không hợp lệ: {event_type}")

    event_id = str(uuid.uuid4())
    execute(
        """
        INSERT INTO inventory_events
          (id, branch_id, ingredient_id, event_type, quantity, unit, note, created_at)
        VALUES (%s, %s, %s, %s, %s, %s, %s, NOW())
        """,
        (event_id, branch_id, ingredient_id, event_type, quantity, unit, note or None),
    )
    return event_id
