from pathlib import Path
from fastapi import APIRouter, Request, Form, HTTPException
from fastapi.responses import HTMLResponse, RedirectResponse
from fastapi.templating import Jinja2Templates

from lib.menu import get_menu_items, get_categories, get_modifier_groups
from lib.db import query_one, execute, query

router = APIRouter()
templates = Jinja2Templates(directory=Path(__file__).parent.parent / "templates")

# Demo: lấy branch đầu tiên
def _get_branch() -> dict:
    row = query_one("SELECT id, name FROM branches LIMIT 1")
    if not row:
        raise HTTPException(status_code=500, detail="Chưa có branch nào")
    return row


@router.get("/admin/menu", response_class=HTMLResponse)
def admin_menu(request: Request):
    branch = _get_branch()
    items = get_menu_items(branch["id"], only_available=False)
    categories = get_categories()
    return templates.TemplateResponse(
        "admin/menu.html",
        {
            "request": request,
            "items": items,
            "categories": categories,
            "branch": branch,
        },
    )


@router.post("/admin/menu/item/{item_id}/toggle")
def toggle_availability(item_id: str):
    execute(
        "UPDATE menu_items SET is_available = NOT is_available, updated_at = NOW() WHERE id = %s",
        (item_id,),
    )
    return RedirectResponse(url="/admin/menu", status_code=303)


@router.post("/admin/menu/item/{item_id}/price")
async def update_price(request: Request, item_id: str):
    form = await request.form()
    try:
        new_price = int(form.get("price", 0))
        if new_price <= 0:
            raise ValueError("Giá phải > 0")
    except ValueError as e:
        raise HTTPException(status_code=400, detail=str(e))
    execute(
        "UPDATE menu_items SET price = %s, updated_at = NOW() WHERE id = %s",
        (new_price, item_id),
    )
    return RedirectResponse(url="/admin/menu", status_code=303)
