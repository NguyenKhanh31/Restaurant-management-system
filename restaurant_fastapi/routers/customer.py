"""
Customer flow — khách scan QR đặt món.
GET  /menu/{token}                      — survey form (nếu chưa có thông tin)
POST /menu/{token}/register             — lưu thông tin khách
GET  /menu/{token}/items                — danh sách menu
GET  /menu/{token}/item/{item_id}       — chi tiết món
POST /menu/{token}/cart/add             — thêm vào cart
GET  /menu/{token}/cart                 — xem cart
POST /menu/{token}/cart/remove          — xoá dòng cart
POST /menu/{token}/checkout             — tạo order
GET  /menu/{token}/order/{order_number} — theo dõi đơn
"""
from pathlib import Path
from fastapi import APIRouter, Request, HTTPException
from fastapi.responses import HTMLResponse, RedirectResponse
from fastapi.templating import Jinja2Templates

from lib.menu import get_table_by_token, get_menu_items, get_modifier_groups
from lib.orders import create_order, get_order_by_number
from lib.customers import get_or_create_customer
from lib import cart as cart_lib

router = APIRouter()
templates = Jinja2Templates(directory=Path(__file__).parent.parent / "templates")


def _get_table_or_404(token: str) -> dict:
    table = get_table_by_token(token)
    if not table:
        raise HTTPException(status_code=404, detail="QR token không hợp lệ")
    return table


def _get_customer_id(request: Request, token: str) -> str | None:
    return request.cookies.get(f"cust_{token}")


# ─── 1. Landing: survey hoặc redirect menu ──────────────────────────────────
@router.get("/menu/{token}", response_class=HTMLResponse)
def menu_landing(request: Request, token: str):
    table = _get_table_or_404(token)
    if _get_customer_id(request, token):
        return RedirectResponse(url=f"/menu/{token}/items", status_code=302)
    return templates.TemplateResponse(
        "customer/survey.html",
        {"request": request, "table": table},
    )


# ─── 2. Submit survey form ───────────────────────────────────────────────────
@router.post("/menu/{token}/register")
async def register_customer(request: Request, token: str):
    table = _get_table_or_404(token)
    form = await request.form()
    name = (form.get("name") or "").strip()
    phone = (form.get("phone") or "").strip()
    address = (form.get("address") or "").strip()

    if not name:
        return templates.TemplateResponse(
            "customer/survey.html",
            {"request": request, "table": table, "error": "Vui lòng nhập họ tên"},
            status_code=400,
        )

    customer = get_or_create_customer(table["branch_id"], name, phone, address)
    response = RedirectResponse(url=f"/menu/{token}/items", status_code=303)
    response.set_cookie(f"cust_{token}", customer["id"], max_age=86400, httponly=True)
    return response


# ─── 3. Danh sách menu ──────────────────────────────────────────────────────
@router.get("/menu/{token}/items", response_class=HTMLResponse)
def menu_page(request: Request, token: str):
    table = _get_table_or_404(token)
    if not _get_customer_id(request, token):
        return RedirectResponse(url=f"/menu/{token}", status_code=302)
    items = get_menu_items(table["branch_id"])
    categories: dict[str, list[dict]] = {}
    for item in items:
        categories.setdefault(item["category_name"], []).append(item)
    cart = cart_lib.get_cart(request, token)
    session_orders = cart_lib.get_session_orders(request, token)
    return templates.TemplateResponse(
        "customer/menu.html",
        {"request": request, "table": table, "categories": categories,
         "cart_count": len(cart), "orders_count": len(session_orders),
         "last_order": session_orders[-1] if session_orders else None},
    )


# ─── 4. Chi tiết món ────────────────────────────────────────────────────────
@router.get("/menu/{token}/item/{item_id}", response_class=HTMLResponse)
def item_detail(request: Request, token: str, item_id: str):
    table = _get_table_or_404(token)
    items = get_menu_items(table["branch_id"], only_available=False)
    item = next((i for i in items if str(i["id"]) == item_id), None)
    if not item:
        raise HTTPException(status_code=404, detail="Món không tồn tại")
    groups = get_modifier_groups(item_id)
    return templates.TemplateResponse(
        "customer/item_detail.html",
        {"request": request, "table": table, "item": item, "groups": groups},
    )


# ─── 5. Thêm vào cart ───────────────────────────────────────────────────────
@router.post("/menu/{token}/cart/add")
async def cart_add(request: Request, token: str):
    table = _get_table_or_404(token)
    form = await request.form()
    menu_item_id = form.get("menu_item_id")
    quantity = int(form.get("quantity", 1))
    note = form.get("note", "")
    modifier_option_ids = list(dict.fromkeys(
        v for k, v in form.multi_items() if k.startswith("mod_") and v
    ))
    items = get_menu_items(table["branch_id"], only_available=False)
    item = next((i for i in items if str(i["id"]) == menu_item_id), None)
    if not item:
        raise HTTPException(status_code=400, detail="Món không tồn tại")
    groups = get_modifier_groups(menu_item_id)
    mod_total, mod_names = 0, []
    for g in groups:
        for opt in g["options"]:
            if str(opt["id"]) in modifier_option_ids:
                mod_total += int(opt["price_adjust"])
                mod_names.append(opt["name"])
    unit_price = int(item["price"]) + mod_total
    cart = cart_lib.get_cart(request, token)
    cart.append({
        "menu_item_id": menu_item_id,
        "menu_item_name": item["name"],
        "quantity": quantity,
        "unit_price": unit_price,
        "line_total": unit_price * quantity,
        "modifier_option_ids": modifier_option_ids,
        "modifier_names": mod_names,
        "note": note,
    })
    response = RedirectResponse(url=f"/menu/{token}/cart", status_code=303)
    cart_lib.save_cart(response, token, cart)
    return response


# ─── 6. Xem cart ────────────────────────────────────────────────────────────
@router.get("/menu/{token}/cart", response_class=HTMLResponse)
def cart_view(request: Request, token: str):
    table = _get_table_or_404(token)
    cart = cart_lib.get_cart(request, token)
    session_orders = cart_lib.get_session_orders(request, token)
    total = sum(line["line_total"] for line in cart)
    return templates.TemplateResponse(
        "customer/cart.html",
        {"request": request, "table": table, "cart": cart, "total": total,
         "cart_count": len(cart), "orders_count": len(session_orders),
         "last_order": session_orders[-1] if session_orders else None},
    )


# ─── 7. Xoá dòng cart ───────────────────────────────────────────────────────
@router.post("/menu/{token}/cart/remove")
async def cart_remove(request: Request, token: str):
    _get_table_or_404(token)
    form = await request.form()
    idx = int(form.get("index", -1))
    cart = cart_lib.get_cart(request, token)
    if 0 <= idx < len(cart):
        cart.pop(idx)
    response = RedirectResponse(url=f"/menu/{token}/cart", status_code=303)
    cart_lib.save_cart(response, token, cart)
    return response


# ─── 8. Checkout ────────────────────────────────────────────────────────────
@router.post("/menu/{token}/checkout")
async def checkout(request: Request, token: str):
    table = _get_table_or_404(token)
    customer_id = _get_customer_id(request, token)
    form = await request.form()
    note = form.get("note", "")
    cart = cart_lib.get_cart(request, token)
    if not cart:
        return RedirectResponse(url=f"/menu/{token}/cart", status_code=303)
    cart_input = [{"menu_item_id": l["menu_item_id"], "quantity": l["quantity"],
                   "modifier_option_ids": l["modifier_option_ids"], "note": l.get("note", "")}
                  for l in cart]
    try:
        result = create_order(branch_id=table["branch_id"], table_id=table["id"],
                              cart_items=cart_input, note=note, customer_id=customer_id)
    except ValueError as e:
        return templates.TemplateResponse(
            "customer/cart.html",
            {"request": request, "table": table, "cart": cart,
             "total": sum(l["line_total"] for l in cart),
             "cart_count": len(cart),
             "orders_count": len(cart_lib.get_session_orders(request, token)),
             "error": str(e)},
            status_code=400,
        )
    existing = cart_lib.get_session_orders(request, token)
    response = RedirectResponse(url=f"/menu/{token}/order/{result['order_number']}", status_code=303)
    cart_lib.add_session_order(response, token, existing, result["order_number"])
    cart_lib.clear_cart(response, token)
    return response


# ─── 9. Theo dõi đơn ────────────────────────────────────────────────────────
@router.get("/menu/{token}/order/{order_number}", response_class=HTMLResponse)
def order_track(request: Request, token: str, order_number: int):
    table = _get_table_or_404(token)
    order = get_order_by_number(order_number, branch_id=table["branch_id"])
    if not order:
        raise HTTPException(status_code=404, detail="Đơn không tồn tại")
    return templates.TemplateResponse(
        "customer/order_track.html",
        {"request": request, "table": table, "order": order,
         "cart_count": len(cart_lib.get_cart(request, token)),
         "orders_count": len(cart_lib.get_session_orders(request, token)),
         "last_order": order_number},
    )
