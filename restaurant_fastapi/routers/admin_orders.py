from pathlib import Path
from fastapi import APIRouter, Request, Form, HTTPException
from fastapi.responses import HTMLResponse, RedirectResponse
from fastapi.templating import Jinja2Templates

from lib.orders import get_orders, update_status

router = APIRouter()
templates = Jinja2Templates(directory=Path(__file__).parent.parent / "templates")


@router.get("/admin/orders", response_class=HTMLResponse)
def admin_orders(request: Request, filter: str = "active", search: str = ""):
    orders = get_orders(filter_type=filter, search=search)
    return templates.TemplateResponse(
        "admin/orders.html",
        {
            "request": request,
            "orders": orders,
            "filter": filter,
            "search": search,
        },
    )


@router.post("/admin/orders/{order_id}/status")
async def admin_update_status(request: Request, order_id: str):
    form = await request.form()
    new_status = form.get("status", "").upper()
    try:
        update_status(order_id, new_status)
    except ValueError as e:
        raise HTTPException(status_code=400, detail=str(e))
    referer = request.headers.get("referer", "/admin/orders")
    return RedirectResponse(url=referer, status_code=303)
