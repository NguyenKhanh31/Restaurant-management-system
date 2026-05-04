#!/bin/bash
# ============================================================================
#  Start Restaurant QR Ordering System (FastAPI + PostgreSQL)
#
#  Usage:
#    ./start.sh              -> run locally at http://localhost:8000
#    ./start.sh --public     -> run locally + ngrok HTTPS public URL
#    ./start.sh --stop       -> stop all processes
# ============================================================================

set -e
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_DIR="$SCRIPT_DIR/restaurant_fastapi"
VENV="$APP_DIR/venv"
PYTHON="/usr/bin/python3.12"
PORT=8000

# ─── Stop all processes ─────────────────────────────────────────────────────
stop_all() {
    echo ">> Stopping uvicorn + ngrok..."
    pkill -f "uvicorn main:app" 2>/dev/null || true
    pkill -f "ngrok http"       2>/dev/null || true
    sleep 1
    echo ">> Stopped."
}

if [[ "${1:-}" == "--stop" ]]; then
    stop_all
    exit 0
fi

# ─── Check PostgreSQL container ─────────────────────────────────────────────
echo ">> Checking PostgreSQL container..."
if ! docker ps --format "{{.Names}}" | grep -q "^restaurant-pg$"; then
    if docker ps -a --format "{{.Names}}" | grep -q "^restaurant-pg$"; then
        echo ">> PostgreSQL stopped, restarting..."
        docker start restaurant-pg
        sleep 4
    else
        echo "!! Container 'restaurant-pg' not found."
        echo "!! Create it with:"
        echo "   docker run -d --name restaurant-pg \\"
        echo "     -e POSTGRES_USER=restaurant \\"
        echo "     -e POSTGRES_PASSWORD=restaurant123 \\"
        echo "     -e POSTGRES_DB=restaurant_qr \\"
        echo "     -p 5432:5432 postgres:16-alpine"
        echo ""
        echo "!! Then load the schema:"
        echo "   psql postgresql://restaurant:restaurant123@localhost:5432/restaurant_qr < mysql_schema.sql"
        exit 1
    fi
fi

# Wait for PostgreSQL to accept connections
echo ">> Waiting for PostgreSQL..."
for i in {1..20}; do
    if docker exec restaurant-pg pg_isready -U restaurant -d restaurant_qr -q 2>/dev/null; then
        break
    fi
    sleep 1
done
echo ">> PostgreSQL OK"

# ─── Venv + dependencies ────────────────────────────────────────────────────
if [[ ! -d "$VENV" ]]; then
    echo ">> Creating Python 3.12 venv..."
    "$PYTHON" -m venv "$VENV"
fi

echo ">> Installing dependencies..."
"$VENV/bin/pip" install -q --upgrade pip
"$VENV/bin/pip" install -q -r "$APP_DIR/requirements.txt"

# ─── Stop old instance before starting ──────────────────────────────────────
stop_all

# ─── Start FastAPI ──────────────────────────────────────────────────────────
echo ">> Starting FastAPI on port $PORT..."
cd "$APP_DIR"
nohup "$VENV/bin/uvicorn" main:app \
    --host 0.0.0.0 \
    --port $PORT \
    > /tmp/fastapi.log 2>&1 &

UVICORN_PID=$!
echo ">> uvicorn PID: $UVICORN_PID"

echo ">> Waiting for FastAPI..."
for i in {1..15}; do
    if curl -s -o /dev/null -w "%{http_code}" "http://localhost:$PORT" | grep -q "200\|303"; then
        echo ">> FastAPI OK at http://localhost:$PORT"
        break
    fi
    sleep 1
done

# ─── Start ngrok if --public ────────────────────────────────────────────────
if [[ "${1:-}" == "--public" ]]; then
    if ! command -v ngrok &> /dev/null; then
        echo "!! ngrok not found. Install: snap install ngrok  or  https://ngrok.com/download"
        exit 1
    fi

    echo ">> Starting ngrok..."
    nohup ngrok http $PORT > /tmp/ngrok.log 2>&1 &
    echo ">> Waiting for ngrok tunnel..."
    for i in {1..10}; do
        sleep 2
        PUBLIC_URL=$(curl -s http://localhost:4040/api/tunnels 2>/dev/null | python3 -c "
import json, sys
try:
    d = json.load(sys.stdin)
    https = [t['public_url'] for t in d.get('tunnels', []) if t['proto'] == 'https']
    print(https[0] if https else '')
except Exception:
    print('')
" 2>/dev/null)
        [[ -n "$PUBLIC_URL" ]] && break
    done

    if [[ -n "$PUBLIC_URL" ]]; then
        echo ""
        echo "════════════════════════════════════════════════════════════════"
        echo "  STARTED SUCCESSFULLY"
        echo "════════════════════════════════════════════════════════════════"
        echo "  Local:  http://localhost:$PORT"
        echo "  Public: $PUBLIC_URL"
        echo "════════════════════════════════════════════════════════════════"
        echo ""
    else
        echo "!! Could not get ngrok URL. Check: tail /tmp/ngrok.log"
    fi
else
    echo ""
    echo "════════════════════════════════════════════════════════════════"
    echo "  STARTED SUCCESSFULLY"
    echo "════════════════════════════════════════════════════════════════"
    echo "  Local:  http://localhost:$PORT"
    echo "════════════════════════════════════════════════════════════════"
    echo ""
    echo "  For public URL, run: ./start.sh --public"
    echo ""
fi

echo "Logs:"
echo "  FastAPI: tail -f /tmp/fastapi.log"
echo "  ngrok:   tail -f /tmp/ngrok.log"
echo ""
echo "Stop all: ./start.sh --stop"
