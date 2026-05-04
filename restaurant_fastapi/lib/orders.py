"""Tạo order, lấy order, cập nhật status."""
import uuid
from .db import query, query_one, execute, transaction, in_list

VALID_TRANSITIONS = {
    "NEW":       ["CONFIRMED", "CANCELLED", "PAID"],
    "CONFIRMED": ["PREPARING", "CANCELLED", "PAID"],
    "PREPARING": ["READY",     "CANCELLED", "PAID"],
    "READY":     ["SERVED",    "PAID"],
    "SERVED":    ["PAID",      "CANCELLED"],
}


def create_order(branch_id: str, table_id: str, cart_items: list[dict],
                 note: str = "", customer_id: str | None = None) -> dict:
    if not cart_items:
        raise ValueError("Cart is empty")

    with transaction() as cur:
        # 1. Lấy giá menu items
        menu_item_ids = list({item["menu_item_id"] for item in cart_items})
        ph, ph_params = in_list(menu_item_ids)
        cur.execute(
            f"SELECT id, name, price, is_available FROM menu_items "
            f"WHERE id IN ({ph}) AND branch_id = %s",
            (*ph_params, branch_id),
        )
        items_by_id = {str(row["id"]): row for row in cur.fetchall()}

        for cart_item in cart_items:
            mi = items_by_id.get(str(cart_item["menu_item_id"]))
            if not mi:
                raise ValueError(f"Menu item {cart_item['menu_item_id']} không tồn tại")
            if not mi["is_available"]:
                raise ValueError(f"Món '{mi['name']}' tạm hết")

        # 2. Lấy giá modifier options
        all_mod_ids = []
        for ci in cart_items:
            all_mod_ids.extend(ci.get("modifier_option_ids", []))
        mods_by_id: dict[str, dict] = {}
        if all_mod_ids:
            ph2, ph2_params = in_list(list(set(all_mod_ids)))
            cur.execute(
                f"SELECT id, price_adjust FROM modifier_options WHERE id IN ({ph2})",
                ph2_params,
            )
            mods_by_id = {str(r["id"]): r for r in cur.fetchall()}

        # 3. Sinh order_number
        cur.execute(
            "SELECT COALESCE(MAX(order_number), 0) + 1 AS next FROM orders WHERE branch_id = %s",
            (branch_id,),
        )
        order_number = cur.fetchone()["next"]

        # 4. Tính total
        order_id = str(uuid.uuid4())
        total = 0
        lines = []
        for ci in cart_items:
            mi = items_by_id[str(ci["menu_item_id"])]
            qty = int(ci.get("quantity", 1))
            unit_price = int(mi["price"])
            mod_total = sum(
                int(mods_by_id[mid]["price_adjust"])
                for mid in ci.get("modifier_option_ids", [])
            )
            line_total = (unit_price + mod_total) * qty
            total += line_total
            lines.append({
                "id": str(uuid.uuid4()),
                "menu_item_id": str(mi["id"]),
                "quantity": qty,
                "unit_price": unit_price,
                "line_total": line_total,
                "note": ci.get("note", ""),
                "modifier_option_ids": ci.get("modifier_option_ids", []),
            })

        # 5. Insert order
        cur.execute(
            """
            INSERT INTO orders
              (id, branch_id, table_id, customer_id, order_number, status, total_amount, note, created_at, updated_at)
            VALUES (%s, %s, %s, %s, %s, 'NEW', %s, %s, NOW(), NOW())
            """,
            (order_id, branch_id, table_id, customer_id, order_number, total, note or None),
        )

        # 6. Insert order_lines + options
        for line in lines:
            cur.execute(
                """
                INSERT INTO order_lines
                  (id, order_id, menu_item_id, quantity, unit_price, line_total, note, created_at)
                VALUES (%s, %s, %s, %s, %s, %s, %s, NOW())
                """,
                (line["id"], order_id, line["menu_item_id"], line["quantity"],
                 line["unit_price"], line["line_total"], line["note"] or None),
            )
            for mod_id in line["modifier_option_ids"]:
                cur.execute(
                    """
                    INSERT INTO order_line_options
                      (id, order_line_id, modifier_option_id, price_adjust, created_at)
                    VALUES (%s, %s, %s, %s, NOW())
                    """,
                    (str(uuid.uuid4()), line["id"], mod_id,
                     int(mods_by_id[mod_id]["price_adjust"])),
                )

        return {"order_id": order_id, "order_number": order_number, "total": total}


def get_orders(filter_type: str = "active", branch_id: str | None = None,
               search: str = "") -> list[dict]:
    if filter_type == "active":
        status_filter = "AND o.status IN ('NEW','CONFIRMED','PREPARING','READY','SERVED')"
    elif filter_type == "paid":
        status_filter = "AND o.status IN ('PAID','CANCELLED')"
    else:
        status_filter = ""

    branch_filter = ""
    params: list = []
    if branch_id:
        branch_filter = "AND o.branch_id = %s"
        params.append(branch_id)

    sql = f"""
        SELECT o.id, o.order_number, o.status, o.total_amount, o.note,
               o.created_at, o.updated_at,
               t.label AS table_label,
               b.name  AS branch_name
        FROM orders o
        JOIN restaurant_tables t ON o.table_id = t.id
        JOIN branches b ON o.branch_id = b.id
        WHERE 1=1 {status_filter} {branch_filter}
        ORDER BY o.created_at DESC
        LIMIT 200
    """
    orders = query(sql, tuple(params))
    if not orders:
        return []

    order_ids = [o["id"] for o in orders]
    ph, ph_params = in_list(order_ids)
    lines = query(
        f"""
        SELECT ol.id, ol.order_id, ol.quantity, ol.unit_price, ol.line_total, ol.note,
               mi.name AS menu_item_name
        FROM order_lines ol
        JOIN menu_items mi ON ol.menu_item_id = mi.id
        WHERE ol.order_id IN ({ph})
        ORDER BY ol.created_at
        """,
        ph_params,
    )
    lines_by_order: dict[str, list[dict]] = {}
    for line in lines:
        lines_by_order.setdefault(str(line["order_id"]), []).append(line)
    for o in orders:
        o["lines"] = lines_by_order.get(str(o["id"]), [])

    if search:
        s = search.lower()
        orders = [
            o for o in orders
            if s in str(o["order_number"]) or
               any(s in line["menu_item_name"].lower() for line in o["lines"])
        ]
    return orders


def get_order_by_number(order_number: int, branch_id: str | None = None) -> dict | None:
    sql = "SELECT * FROM orders WHERE order_number = %s"
    params: list = [order_number]
    if branch_id:
        sql += " AND branch_id = %s"
        params.append(branch_id)
    order = query_one(sql, tuple(params))
    if not order:
        return None

    lines = query(
        """
        SELECT ol.id, ol.quantity, ol.unit_price, ol.line_total, ol.note,
               mi.name AS menu_item_name
        FROM order_lines ol
        JOIN menu_items mi ON ol.menu_item_id = mi.id
        WHERE ol.order_id = %s
        ORDER BY ol.created_at
        """,
        (order["id"],),
    )
    if lines:
        line_ids = [l["id"] for l in lines]
        ph, ph_params = in_list(line_ids)
        opts = query(
            f"""
            SELECT olo.order_line_id, mo.name AS option_name
            FROM order_line_options olo
            JOIN modifier_options mo ON olo.modifier_option_id = mo.id
            WHERE olo.order_line_id IN ({ph})
            """,
            ph_params,
        )
        opts_by_line: dict[str, list] = {}
        for o in opts:
            opts_by_line.setdefault(str(o["order_line_id"]), []).append(o)
        for line in lines:
            line["options"] = opts_by_line.get(str(line["id"]), [])
    order["lines"] = lines
    return order


def update_status(order_id: str, new_status: str) -> dict:
    order = query_one(
        "SELECT id, status, order_number FROM orders WHERE id = %s", (order_id,)
    )
    if not order:
        raise ValueError("Order không tồn tại")
    allowed = VALID_TRANSITIONS.get(order["status"], [])
    if new_status not in allowed:
        raise ValueError(f"Không thể chuyển từ {order['status']} → {new_status}")
    execute(
        "UPDATE orders SET status = %s, updated_at = NOW() WHERE id = %s",
        (new_status, order_id),
    )
    return {"order_number": order["order_number"], "status": new_status}
