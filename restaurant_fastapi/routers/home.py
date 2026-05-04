"""
Home page — landing với QR codes các bàn.
URL: /
"""
import io
import base64
import qrcode
from pathlib import Path
from fastapi import APIRouter, Request
from fastapi.responses import HTMLResponse
from fastapi.templating import Jinja2Templates

from lib.db import query

router = APIRouter()
templates = Jinja2Templates(directory=Path(__file__).parent.parent / "templates")


def make_qr_data_url(text: str) -> str:
    """Sinh QR code, return data URL để embed trực tiếp vào HTML."""
    qr = qrcode.QRCode(box_size=4, border=2)
    qr.add_data(text)
    qr.make(fit=True)
    img = qr.make_image(fill_color="black", back_color="white")
    buf = io.BytesIO()
    img.save(buf, format="PNG")
    b64 = base64.b64encode(buf.getvalue()).decode()
    return f"data:image/png;base64,{b64}"


@router.get("/", response_class=HTMLResponse)
def home(request: Request):
    """Trang chủ — hiển thị thông tin nhà hàng + QR codes các bàn."""
    stats = query(
        """
        SELECT
          (SELECT COUNT(*) FROM restaurant_tables WHERE is_active) AS tables,
          (SELECT COUNT(*) FROM menu_items WHERE is_available)     AS item_count,
          (SELECT COUNT(*) FROM orders WHERE DATE(created_at) = CURRENT_DATE) AS orders_today
        """
    )[0]

    tables = query(
        """
        SELECT t.label, t.qr_token, t.seats, b.name AS branch_name
        FROM restaurant_tables t
        JOIN branches b ON t.branch_id = b.id
        WHERE t.is_active = TRUE
        ORDER BY t.label
        """
    )

    # Build URL menu cho từng bàn dựa trên host hiện tại
    base_url = str(request.base_url).rstrip("/")
    for t in tables:
        t["menu_url"] = f"{base_url}/menu/{t['qr_token']}"
        t["qr_data_url"] = make_qr_data_url(t["menu_url"])

    return templates.TemplateResponse(
        "home.html",
        {"request": request, "stats": stats, "tables": tables, "base_url": base_url},
    )
