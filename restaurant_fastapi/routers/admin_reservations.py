from pathlib import Path
from datetime import date
from fastapi import APIRouter, Request, HTTPException
from fastapi.responses import HTMLResponse, RedirectResponse
from fastapi.templating import Jinja2Templates

from lib.reservations import get_reservations, create_reservation, update_reservation_status
from lib.customers import get_all_customers
from lib.db import query_one, query

router = APIRouter()
templates = Jinja2Templates(directory=Path(__file__).parent.parent / "templates")

def _get_branch():
    row = query_one("SELECT id, name FROM branches LIMIT 1")
    if not row:
        raise HTTPException(status_code=500, detail="Chưa có branch nào")
    return row

@router.get("/admin/reservations", response_class=HTMLResponse)
def admin_reservations(request: Request, date_filter: str = ""):
    branch = _get_branch()
    reservations = get_reservations(branch["id"], date_filter)
    customers = get_all_customers(branch["id"])
    tables = query(
        "SELECT id, label FROM restaurant_tables WHERE branch_id = %s AND is_active = TRUE ORDER BY label",
        (branch["id"],),
    )
    return templates.TemplateResponse(
        "admin/reservations.html",
        {"request": request, "reservations": reservations, "customers": customers,
         "tables": tables, "branch": branch, "date_filter": date_filter},
    )

@router.post("/admin/reservations/create")
async def create_res(request: Request):
    branch = _get_branch()
    form = await request.form()
    create_reservation(
        branch_id=branch["id"],
        customer_id=form.get("customer_id", ""),
        table_id=form.get("table_id", ""),
        reserved_at=form.get("reserved_at", ""),
        guest_count=int(form.get("guest_count", 1)),
        note=form.get("note", ""),
    )
    return RedirectResponse(url="/admin/reservations", status_code=303)

@router.post("/admin/reservations/{res_id}/status")
async def update_res_status(request: Request, res_id: str):
    form = await request.form()
    update_reservation_status(res_id, form.get("status", "CONFIRMED"))
    return RedirectResponse(url="/admin/reservations", status_code=303)
