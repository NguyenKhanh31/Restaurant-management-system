from pathlib import Path
from fastapi import APIRouter, Request, Form, HTTPException
from fastapi.responses import HTMLResponse, RedirectResponse
from fastapi.templating import Jinja2Templates

from lib.inventory import get_stock_summary, get_recent_events, add_event
from lib.db import query_one, query

router = APIRouter()
templates = Jinja2Templates(directory=Path(__file__).parent.parent / "templates")


def _get_branch() -> dict:
    row = query_one("SELECT id, name FROM branches LIMIT 1")
    if not row:
        raise HTTPException(status_code=500, detail="Chưa có branch nào")
    return row


@router.get("/admin/inventory", response_class=HTMLResponse)
def admin_inventory(request: Request):
    branch = _get_branch()
    stock = get_stock_summary(branch["id"])
    events = get_recent_events(branch["id"], limit=30)
    ingredients = query(
        "SELECT id, name, default_unit FROM ingredients WHERE branch_id = %s AND is_active = TRUE ORDER BY name",
        (branch["id"],),
    )
    return templates.TemplateResponse(
        "admin/inventory.html",
        {
            "request": request,
            "stock": stock,
            "events": events,
            "ingredients": ingredients,
            "branch": branch,
        },
    )


@router.post("/admin/inventory/event")
async def add_inventory_event(request: Request):
    branch = _get_branch()
    form = await request.form()
    ingredient_id = form.get("ingredient_id", "")
    event_type = form.get("event_type", "STOCK_IN").upper()
    try:
        quantity = float(form.get("quantity", 0))
        if quantity <= 0:
            raise ValueError("Số lượng phải > 0")
    except ValueError as e:
        raise HTTPException(status_code=400, detail=str(e))
    unit = form.get("unit", "PIECE")
    note = form.get("note", "")

    # For CONSUME/WASTE make quantity negative
    if event_type in ("CONSUME", "WASTE"):
        quantity = -abs(quantity)

    add_event(branch["id"], ingredient_id, event_type, quantity, unit, note)
    return RedirectResponse(url="/admin/inventory", status_code=303)
