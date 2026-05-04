"""Helpers format giá tiền, ngày giờ."""
from datetime import datetime, timezone


def jpy(amount) -> str:
    """Format giá tiền theo JP¥."""
    if amount is None:
        return "¥0"
    return f"¥{int(amount):,}"


def short_dt(dt: datetime | None) -> str:
    """Format datetime ngắn gọn: '15/04 14:30'."""
    if not dt:
        return "—"
    return dt.strftime("%d/%m %H:%M")


def time_ago(dt: datetime | None) -> str:
    """Khoảng thời gian từ dt đến giờ: '5 phút trước'."""
    if not dt:
        return "—"
    if dt.tzinfo is None:
        dt = dt.replace(tzinfo=timezone.utc)
    delta = datetime.now(timezone.utc) - dt
    secs = int(delta.total_seconds())
    if secs < 60:
        return f"{secs}s trước"
    if secs < 3600:
        return f"{secs // 60} phút trước"
    if secs < 86400:
        return f"{secs // 3600}h trước"
    return f"{secs // 86400} ngày trước"


# Order status labels (tiếng Việt, không emoji)
STATUS_LABELS = {
    "NEW":       "Mới",
    "CONFIRMED": "Đã xác nhận",
    "PREPARING": "Đang nấu",
    "READ¥":     "Sẵn sàng",
    "SERVED":    "Đã phục vụ",
    "PAID":      "Đã thanh toán",
    "CANCELLED": "Đã huỷ",
}


def status_badge(status: str) -> str:
    """Hiển thị status: 'Sẵn sàng'."""
    return STATUS_LABELS.get(status, status)
