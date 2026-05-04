from pathlib import Path
from fastapi import APIRouter, Request, HTTPException
from fastapi.responses import HTMLResponse, RedirectResponse
from fastapi.templating import Jinja2Templates

from lib.invoices import get_invoices, generate_invoice
from lib.db import query_one

router = APIRouter()
templates = Jinja2Templates(directory=Path(__file__).parent.parent / "templates")

def _get_branch():
    row = query_one("SELECT id, name FROM branches LIMIT 1")
    if not row:
        raise HTTPException(status_code=500, detail="Chưa có branch nào")
    return row

@router.get("/admin/invoices", response_class=HTMLResponse)
def admin_invoices(request: Request):
    branch = _get_branch()
    invoices = get_invoices(branch["id"])
    return templates.TemplateResponse(
        "admin/invoices.html",
        {"request": request, "invoices": invoices, "branch": branch},
    )

@router.post("/admin/invoices/generate")
async def gen_invoice(request: Request):
    form = await request.form()
    order_id = form.get("order_id", "")
    payment_method = form.get("payment_method", "CASH")
    generate_invoice(order_id, payment_method)
    return RedirectResponse(url="/admin/invoices", status_code=303)
