from pathlib import Path
from fastapi import APIRouter, Request, HTTPException
from fastapi.responses import HTMLResponse, RedirectResponse
from fastapi.templating import Jinja2Templates

from lib.customers import get_all_customers
from lib.db import query_one

router = APIRouter()
templates = Jinja2Templates(directory=Path(__file__).parent.parent / "templates")

def _get_branch():
    row = query_one("SELECT id, name FROM branches LIMIT 1")
    if not row:
        raise HTTPException(status_code=500, detail="Chưa có branch nào")
    return row

@router.get("/admin/customers", response_class=HTMLResponse)
def admin_customers(request: Request):
    branch = _get_branch()
    customers = get_all_customers(branch["id"])
    return templates.TemplateResponse(
        "admin/customers.html",
        {"request": request, "customers": customers, "branch": branch},
    )
