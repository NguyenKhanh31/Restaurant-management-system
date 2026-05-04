"""
FastAPI app — entry point.

Mount static files + tất cả routers.
Chạy bằng: uvicorn main:app --reload
"""
from pathlib import Path
from fastapi import FastAPI, Request
from fastapi.staticfiles import StaticFiles
from fastapi.responses import HTMLResponse
from fastapi.templating import Jinja2Templates

from routers import (
    home, customer, kitchen,
    admin_orders, admin_menu, admin_inventory, admin_analytics,
    admin_customers, admin_reservations, admin_invoices,
)

BASE_DIR = Path(__file__).parent

app = FastAPI(title="Tanuki Ramen - QR Ordering")

# Static files (ảnh món ăn, CSS, JS nếu có)
app.mount("/static", StaticFiles(directory=BASE_DIR / "static"), name="static")

# Templates global
templates = Jinja2Templates(directory=BASE_DIR / "templates")

# Đăng ký routers
app.include_router(home.router)
app.include_router(customer.router)
app.include_router(kitchen.router)
app.include_router(admin_orders.router)
app.include_router(admin_menu.router)
app.include_router(admin_inventory.router)
app.include_router(admin_analytics.router)
app.include_router(admin_customers.router)
app.include_router(admin_reservations.router)
app.include_router(admin_invoices.router)


# Custom 404
@app.exception_handler(404)
async def not_found(request: Request, exc):
    return HTMLResponse(
        content=f"""
        <!DOCTYPE html><html><head>
        <title>404</title>
        <script src="https://cdn.tailwindcss.com"></script>
        </head><body class="min-h-screen flex items-center justify-center bg-zinc-50">
        <div class="text-center">
            <h1 class="text-6xl font-bold text-zinc-300">404</h1>
            <p class="text-zinc-600 mt-2">Trang không tồn tại</p>
            <a href="/" class="inline-block mt-4 px-4 py-2 rounded bg-zinc-900 text-white">Về trang chủ</a>
        </div></body></html>
        """,
        status_code=404,
    )
