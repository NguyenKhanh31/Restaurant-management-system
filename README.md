# Restaurant Management System — QR Ordering

A full-stack restaurant management demo built with **FastAPI + Jinja2 + Tailwind CSS + PostgreSQL**.

Customers scan a QR code at their table, fill in a brief survey, browse the menu, and place orders. Kitchen staff see real-time tickets. Admin can manage orders, menu, inventory, and view sales analytics.

---

## Tech Stack

| Layer | Tech |
|---|---|
| Backend | Python 3.12 · FastAPI · Jinja2 |
| Frontend | Tailwind CSS (CDN) · Chart.js |
| Database | PostgreSQL 16 (Docker) |
| Session | Browser cookies (cart + session orders) |
| Public URL | ngrok |

---

## Project Structure

```
database/
├── start.sh                        # Start / stop script
├── mysql_schema.sql                # Database schema + seed data
├── restaurant_fastapi/
│   ├── main.py                     # FastAPI entry point
│   ├── requirements.txt
│   ├── .env                        # DB connection string
│   ├── routers/
│   │   ├── home.py                 # Home page + QR code generator
│   │   ├── customer.py             # Customer: survey → menu → cart → order
│   │   ├── kitchen.py              # Kitchen display: view & update orders
│   │   ├── admin_orders.py         # Admin: order management
│   │   ├── admin_menu.py           # Admin: menu items (price, availability)
│   │   ├── admin_inventory.py      # Admin: event-sourced inventory
│   │   ├── admin_analytics.py      # Admin: revenue charts & reports
│   │   ├── admin_customers.py      # Admin: customer list & history
│   │   ├── admin_reservations.py   # Admin: table reservations
│   │   └── admin_invoices.py       # Admin: invoice management
│   ├── lib/
│   │   ├── db.py                   # PostgreSQL connection pool (psycopg2)
│   │   ├── cart.py                 # Cookie-based cart & session helpers
│   │   ├── menu.py                 # Menu & modifier queries
│   │   ├── orders.py               # Order creation & status transitions
│   │   ├── inventory.py            # Inventory event log (append-only)
│   │   ├── analytics.py            # Revenue & sales analytics queries
│   │   ├── customers.py            # Customer CRUD
│   │   ├── reservations.py         # Reservation management
│   │   └── invoices.py             # Invoice generation
│   ├── templates/                  # Jinja2 HTML templates
│   │   ├── base_admin.html         # Admin layout (top nav)
│   │   ├── base_customer.html      # Customer layout (mobile-first)
│   │   ├── customer/               # Customer-facing pages
│   │   ├── kitchen/                # Kitchen display
│   │   └── admin/                  # Admin pages
│   └── static/food/                # Food item images
└── README.md
```

---

## Quick Start

### 1. Start PostgreSQL (one-time)

```bash
docker run -d --name restaurant-pg \
  -e POSTGRES_USER=restaurant \
  -e POSTGRES_PASSWORD=restaurant123 \
  -e POSTGRES_DB=restaurant_qr \
  -p 5432:5432 \
  postgres:16-alpine
```

### 2. Load schema + seed data (one-time)

```bash
psql postgresql://restaurant:restaurant123@localhost:5432/restaurant_qr < mysql_schema.sql
```

### 3. Run the app

```bash
./start.sh              # Local: http://localhost:8000
./start.sh --public     # Local + ngrok HTTPS public URL
./start.sh --stop       # Stop all processes
```

The script automatically:
- Creates a Python 3.12 virtual environment on first run
- Installs dependencies from `requirements.txt`
- Checks & restarts the PostgreSQL container if stopped
- Starts FastAPI on port 8000

---

## Routes

| URL | Who | Description |
|---|---|---|
| `/` | Everyone | Home — QR codes for all tables |
| `/menu/{token}` | Customer | Survey form (name / phone) |
| `/menu/{token}/items` | Customer | Browse menu by category |
| `/menu/{token}/item/{id}` | Customer | Item detail + modifier selection |
| `/menu/{token}/cart` | Customer | View & edit cart |
| `/menu/{token}/order/{no}` | Customer | Order tracking (auto-refresh) |
| `/kitchen` | Kitchen | Live ticket board (auto-refresh 20s) |
| `/admin/orders` | Admin | All orders — filter, search, update status |
| `/admin/menu` | Admin | Toggle availability, update prices |
| `/admin/inventory` | Admin | Stock levels, record events |
| `/admin/analytics` | Admin | Revenue charts, top items, by table |
| `/admin/customers` | Admin | Customer list & order history |
| `/admin/reservations` | Admin | Table reservations |
| `/admin/invoices` | Admin | Invoice management |

---

## Database Design

- **16 tables**: branches, restaurant_tables, menu_categories, menu_items, modifier_groups, modifier_options, ingredients, recipes, recipe_components, customers, orders, order_lines, order_line_options, inventory_events, reservations, invoices
- **Prices** stored in JPY (integer, no decimals)
- **Inventory** is event-sourced — append-only log; current stock = `SUM(quantity)`
- **Prices snapshotted** at order time (OrderLine.unit_price), so menu price changes don't affect past orders
- **Cart** stored in browser cookies (base64 JSON), one cookie per table token

---

## Logs

```bash
tail -f /tmp/fastapi.log   # FastAPI server log
tail -f /tmp/ngrok.log     # ngrok tunnel log
```
