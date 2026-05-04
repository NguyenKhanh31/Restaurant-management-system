from pathlib import Path
from fastapi import APIRouter, Request, Form, HTTPException
from fastapi.responses import HTMLResponse, RedirectResponse
from fastapi.templating import Jinja2Templates

from lib.orders import get_orders, update_status

router = APIRouter()
templates = Jinja2Templates(directory=Path(__file__).parent.parent / "templates")

BRANCH_ID = None  # None = không lọc branch (demo 1 branch)


@router.get("/kitchen", response_class=HTMLResponse)
def kitchen_page(request: Request):
    orders = get_orders(filter_type="active", branch_id=BRANCH_ID)
    return templates.TemplateResponse(
        "kitchen/kitchen.html",
        {"request": request, "orders": orders},
    )


@router.post("/kitchen/order/{order_id}/status")
async def kitchen_update_status(request: Request, order_id: str):
    form = await request.form()
    new_status = form.get("status", "").upper()
    try:
        update_status(order_id, new_status)
    except ValueError as e:
        raise HTTPException(status_code=400, detail=str(e))
    return RedirectResponse(url="/kitchen", status_code=303)
