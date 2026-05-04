"""Lấy menu, danh mục, item — dùng cho cả khách hàng lẫn admin."""
from .db import query, query_one, in_list


def get_table_by_token(token: str) -> dict | None:
    return query_one(
        """
        SELECT t.id, t.label, t.branch_id, t.qr_token, t.is_active,
               b.name AS branch_name
        FROM restaurant_tables t
        JOIN branches b ON t.branch_id = b.id
        WHERE t.qr_token = %s AND t.is_active = TRUE
        """,
        (token,),
    )


def get_categories() -> list[dict]:
    return query(
        """
        SELECT id, name, name_ja, slug, sort_order, image_url
        FROM menu_categories
        WHERE is_active = TRUE
        ORDER BY sort_order ASC, name ASC
        """
    )


def get_menu_items(branch_id: str, only_available: bool = True) -> list[dict]:
    sql = """
        SELECT mi.id, mi.name, mi.name_ja, mi.description, mi.price,
               mi.image_url, mi.is_available, mi.sort_order,
               mi.category_id,
               mc.name AS category_name, mc.slug AS category_slug,
               mc.sort_order AS cat_sort
        FROM menu_items mi
        JOIN menu_categories mc ON mi.category_id = mc.id
        WHERE mi.branch_id = %s
    """
    if only_available:
        sql += " AND mi.is_available = TRUE"
    sql += " ORDER BY mc.sort_order, mi.sort_order, mi.name"
    return query(sql, (branch_id,))


def get_modifier_groups(menu_item_id: str) -> list[dict]:
    groups = query(
        """
        SELECT id, name, name_ja, min_select, max_select, sort_order
        FROM modifier_groups
        WHERE menu_item_id = %s
        ORDER BY sort_order
        """,
        (menu_item_id,),
    )
    if not groups:
        return []
    group_ids = [g["id"] for g in groups]
    ph, ph_params = in_list(group_ids)
    options = query(
        f"""
        SELECT id, group_id, name, name_ja, price_adjust, is_default, sort_order
        FROM modifier_options
        WHERE group_id IN ({ph})
        ORDER BY sort_order
        """,
        ph_params,
    )
    by_group: dict[str, list[dict]] = {}
    for opt in options:
        by_group.setdefault(str(opt["group_id"]), []).append(opt)
    for g in groups:
        g["options"] = by_group.get(str(g["id"]), [])
    return groups
