"""
Cart lưu trong cookie của browser.

Mỗi bàn (token) có 1 cart riêng -> cookie name = cart_<token>.
Cart format JSON:
[
  {
    "menu_item_id": "...",
    "quantity": 2,
    "modifier_option_ids": ["..."],
    "note": ""
  },
  ...
]
"""
import json
import base64
from typing import Optional
from fastapi import Request, Response


def _cookie_name(token: str) -> str:
    return f"cart_{token[:8]}"  # rút gọn cho cookie name không quá dài


def get_cart(request: Request, token: str) -> list[dict]:
    """Đọc cart từ cookie. Trả về list rỗng nếu không có."""
    raw = request.cookies.get(_cookie_name(token))
    if not raw:
        return []
    try:
        decoded = base64.urlsafe_b64decode(raw.encode()).decode()
        return json.loads(decoded)
    except Exception:
        return []


def save_cart(response: Response, token: str, cart: list[dict]) -> None:
    """Ghi cart vào cookie. Mỗi cart < 4KB nên không lo size."""
    encoded = base64.urlsafe_b64encode(json.dumps(cart).encode()).decode()
    response.set_cookie(
        key=_cookie_name(token),
        value=encoded,
        max_age=24 * 60 * 60,  # 1 ngày
        httponly=True,
        samesite="lax",
    )


def clear_cart(response: Response, token: str) -> None:
    """Xoá cookie cart."""
    response.delete_cookie(key=_cookie_name(token))


# ── Track session orders (lưu order_numbers khách đã đặt) ────────────────────
def _orders_cookie_name(token: str) -> str:
    return f"orders_{token[:8]}"


def get_session_orders(request: Request, token: str) -> list[int]:
    """Lấy danh sách order_number khách đã đặt trong session này."""
    raw = request.cookies.get(_orders_cookie_name(token))
    if not raw:
        return []
    try:
        return json.loads(base64.urlsafe_b64decode(raw.encode()).decode())
    except Exception:
        return []


def add_session_order(response: Response, token: str,
                      existing: list[int], order_number: int) -> None:
    """Thêm order_number mới vào danh sách session."""
    new_list = existing + [order_number]
    encoded = base64.urlsafe_b64encode(json.dumps(new_list).encode()).decode()
    response.set_cookie(
        key=_orders_cookie_name(token),
        value=encoded,
        max_age=24 * 60 * 60,
        httponly=True,
        samesite="lax",
    )
