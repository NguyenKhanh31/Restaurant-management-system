from pathlib import Path
from datetime import date, timedelta
from fastapi import APIRouter, Request, HTTPException
from fastapi.responses import HTMLResponse
from fastapi.templating import Jinja2Templates

from lib.analytics import (
    get_kpis, revenue_by_day, revenue_by_hour, revenue_by_dow,
    top_items, revenue_by_category, revenue_by_table,
)
from lib.db import query_one

router = APIRouter()
templates = Jinja2Templates(directory=Path(__file__).parent.parent / "templates")


def _get_branch() -> dict:
    row = query_one("SELECT id, name FROM branches LIMIT 1")
    if not row:
        raise HTTPException(status_code=500, detail="Chưa có branch nào")
    return row


@router.get("/admin/analytics", response_class=HTMLResponse)
def admin_analytics(
    request: Request,
    start: str = "",
    end: str = "",
):
    branch = _get_branch()

    today = date.today()
    try:
        start_date = date.fromisoformat(start) if start else today - timedelta(days=29)
        end_date = date.fromisoformat(end) if end else today
    except ValueError:
        start_date = today - timedelta(days=29)
        end_date = today

    kpis = get_kpis(branch["id"], start_date, end_date)
    daily = revenue_by_day(branch["id"], start_date, end_date)
    hourly = revenue_by_hour(branch["id"], start_date, end_date)
    dow_data = revenue_by_dow(branch["id"], start_date, end_date)
    top = top_items(branch["id"], start_date, end_date, limit=10)
    by_cat = revenue_by_category(branch["id"], start_date, end_date)
    by_table = revenue_by_table(branch["id"], start_date, end_date)

    # Build full 0-23 hour series for chart
    hourly_map = {row["hour"]: int(row["revenue"] or 0) for row in hourly}
    hourly_series = [hourly_map.get(h, 0) for h in range(24)]

    # Build full day series
    daily_labels = [str(row["day"]) for row in daily]
    daily_revenue = [int(row["revenue"] or 0) for row in daily]

    dow_names = ["", "Th2", "Th3", "Th4", "Th5", "Th6", "Th7", "CN"]
    dow_map = {row["dow"]: int(row["revenue"] or 0) for row in dow_data}
    dow_labels = [dow_names[i] for i in range(1, 8)]
    dow_series = [dow_map.get(i, 0) for i in range(1, 8)]

    return templates.TemplateResponse(
        "admin/analytics.html",
        {
            "request": request,
            "branch": branch,
            "kpis": kpis,
            "start": str(start_date),
            "end": str(end_date),
            "daily_labels": daily_labels,
            "daily_revenue": daily_revenue,
            "hourly_series": hourly_series,
            "dow_labels": dow_labels,
            "dow_series": dow_series,
            "top_items": top,
            "by_cat": by_cat,
            "by_table": by_table,
        },
    )
