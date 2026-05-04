-- =============================================================================
--  Tanuki Ramen - MySQL 8.0 Complete Schema
--  Bao gồm: tables, views, stored procedures, functions, triggers, user roles
-- =============================================================================

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;
SET SQL_MODE = 'STRICT_TRANS_TABLES,NO_ZERO_DATE';

DROP DATABASE IF EXISTS restaurant_qr;
CREATE DATABASE restaurant_qr CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE restaurant_qr;

-- =============================================================================
-- TABLES
-- =============================================================================

CREATE TABLE branches (
    id          CHAR(36)        NOT NULL,
    name        VARCHAR(120)    NOT NULL,
    name_ja     VARCHAR(120)    DEFAULT NULL,
    address     TEXT            DEFAULT NULL,
    phone       VARCHAR(20)     DEFAULT NULL,
    timezone    VARCHAR(50)     NOT NULL DEFAULT 'Asia/Tokyo',
    is_active   BOOLEAN         NOT NULL DEFAULT TRUE,
    created_at  DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at  DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id)
) ENGINE=InnoDB;

CREATE TABLE restaurant_tables (
    id          CHAR(36)    NOT NULL,
    branch_id   CHAR(36)    NOT NULL,
    label       VARCHAR(30) NOT NULL,
    seats       INT         NOT NULL DEFAULT 4,
    qr_token    CHAR(36)    NOT NULL,
    is_active   BOOLEAN     NOT NULL DEFAULT TRUE,
    sort_order  INT         NOT NULL DEFAULT 0,
    created_at  DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at  DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_tables_qr_token (qr_token),
    UNIQUE KEY uq_tables_branch_label (branch_id, label),
    INDEX idx_tables_branch_id (branch_id),
    CONSTRAINT fk_tables_branch FOREIGN KEY (branch_id) REFERENCES branches(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE customers (
    id          CHAR(36)    NOT NULL,
    branch_id   CHAR(36)    NOT NULL,
    name        VARCHAR(100) NOT NULL,
    phone       VARCHAR(20) DEFAULT NULL,
    address     TEXT        DEFAULT NULL,
    visit_count INT         NOT NULL DEFAULT 1,
    created_at  DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at  DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    INDEX idx_customers_branch (branch_id),
    INDEX idx_customers_phone (phone),
    CONSTRAINT fk_customers_branch FOREIGN KEY (branch_id) REFERENCES branches(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE ingredients (
    id            CHAR(36)     NOT NULL,
    branch_id     CHAR(36)     NOT NULL,
    name          VARCHAR(100) NOT NULL,
    name_ja       VARCHAR(100) DEFAULT NULL,
    default_unit  ENUM('GRAM','KILOGRAM','MILLILITER','LITER','PIECE','TABLESPOON','TEASPOON','SHEET','BUNDLE','PORTION') NOT NULL DEFAULT 'GRAM',
    low_stock_qty DECIMAL(12,3) NOT NULL DEFAULT 0,
    is_active     BOOLEAN      NOT NULL DEFAULT TRUE,
    created_at    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_ingredients_branch_name (branch_id, name),
    INDEX idx_ingredients_branch_id (branch_id),
    CONSTRAINT fk_ingredients_branch FOREIGN KEY (branch_id) REFERENCES branches(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE menu_categories (
    id          CHAR(36)    NOT NULL,
    name        VARCHAR(80) NOT NULL,
    name_ja     VARCHAR(80) DEFAULT NULL,
    slug        VARCHAR(80) NOT NULL,
    sort_order  INT         NOT NULL DEFAULT 0,
    image_url   TEXT        DEFAULT NULL,
    is_active   BOOLEAN     NOT NULL DEFAULT TRUE,
    created_at  DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at  DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_categories_slug (slug)
) ENGINE=InnoDB;

CREATE TABLE menu_items (
    id                CHAR(36)      NOT NULL,
    branch_id         CHAR(36)      NOT NULL,
    category_id       CHAR(36)      NOT NULL,
    current_recipe_id CHAR(36)      DEFAULT NULL,
    name              VARCHAR(150)  NOT NULL,
    name_ja           VARCHAR(150)  DEFAULT NULL,
    description       TEXT          DEFAULT NULL,
    description_ja    TEXT          DEFAULT NULL,
    price             DECIMAL(10,0) NOT NULL,
    image_url         TEXT          DEFAULT NULL,
    is_available      BOOLEAN       NOT NULL DEFAULT TRUE,
    sort_order        INT           NOT NULL DEFAULT 0,
    created_at        DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at        DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_menu_items_recipe (current_recipe_id),
    INDEX idx_menu_items_branch_cat (branch_id, category_id),
    INDEX idx_menu_items_branch_avail (branch_id, is_available),
    CONSTRAINT fk_menu_items_branch    FOREIGN KEY (branch_id)   REFERENCES branches(id)         ON DELETE CASCADE,
    CONSTRAINT fk_menu_items_category  FOREIGN KEY (category_id) REFERENCES menu_categories(id)  ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE recipes (
    id           CHAR(36) NOT NULL,
    menu_item_id CHAR(36) NOT NULL,
    version      INT      NOT NULL DEFAULT 1,
    notes        TEXT     DEFAULT NULL,
    created_at   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_recipes_item_version (menu_item_id, version),
    INDEX idx_recipes_menu_item_id (menu_item_id),
    CONSTRAINT fk_recipes_menu_item FOREIGN KEY (menu_item_id) REFERENCES menu_items(id) ON DELETE CASCADE
) ENGINE=InnoDB;

ALTER TABLE menu_items
    ADD CONSTRAINT fk_menu_items_recipe
    FOREIGN KEY (current_recipe_id) REFERENCES recipes(id) ON DELETE SET NULL;

CREATE TABLE recipe_components (
    id            CHAR(36)      NOT NULL,
    recipe_id     CHAR(36)      NOT NULL,
    ingredient_id CHAR(36)      NOT NULL,
    quantity      DECIMAL(12,3) NOT NULL,
    unit          ENUM('GRAM','KILOGRAM','MILLILITER','LITER','PIECE','TABLESPOON','TEASPOON','SHEET','BUNDLE','PORTION') NOT NULL,
    created_at    DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_components (recipe_id, ingredient_id),
    INDEX idx_components_recipe (recipe_id),
    CONSTRAINT fk_components_recipe     FOREIGN KEY (recipe_id)     REFERENCES recipes(id)     ON DELETE CASCADE,
    CONSTRAINT fk_components_ingredient FOREIGN KEY (ingredient_id) REFERENCES ingredients(id) ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE modifier_groups (
    id           CHAR(36)     NOT NULL,
    menu_item_id CHAR(36)     NOT NULL,
    name         VARCHAR(100) NOT NULL,
    name_ja      VARCHAR(100) DEFAULT NULL,
    min_select   INT          NOT NULL DEFAULT 0,
    max_select   INT          NOT NULL DEFAULT 1,
    sort_order   INT          NOT NULL DEFAULT 0,
    created_at   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    INDEX idx_modifier_groups_item (menu_item_id),
    CONSTRAINT fk_modifier_groups_item FOREIGN KEY (menu_item_id) REFERENCES menu_items(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE modifier_options (
    id             CHAR(36)      NOT NULL,
    group_id       CHAR(36)      NOT NULL,
    name           VARCHAR(100)  NOT NULL,
    name_ja        VARCHAR(100)  DEFAULT NULL,
    price_adjust   DECIMAL(10,0) NOT NULL DEFAULT 0,
    ingredient_id  CHAR(36)      DEFAULT NULL,
    quantity_delta DECIMAL(12,3) NOT NULL DEFAULT 0,
    is_default     BOOLEAN       NOT NULL DEFAULT FALSE,
    sort_order     INT           NOT NULL DEFAULT 0,
    created_at     DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at     DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    INDEX idx_modifier_options_group (group_id),
    CONSTRAINT fk_modifier_options_group      FOREIGN KEY (group_id)      REFERENCES modifier_groups(id) ON DELETE CASCADE,
    CONSTRAINT fk_modifier_options_ingredient FOREIGN KEY (ingredient_id) REFERENCES ingredients(id)    ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE orders (
    id           CHAR(36)      NOT NULL,
    branch_id    CHAR(36)      NOT NULL,
    table_id     CHAR(36)      NOT NULL,
    customer_id  CHAR(36)      DEFAULT NULL,
    order_number INT           NOT NULL,
    status       ENUM('NEW','CONFIRMED','PREPARING','READY','SERVED','PAID','CANCELLED') NOT NULL DEFAULT 'NEW',
    total_amount DECIMAL(10,0) NOT NULL DEFAULT 0,
    note         TEXT          DEFAULT NULL,
    created_at   DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at   DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_orders_branch_number (branch_id, order_number),
    INDEX idx_orders_branch_status     (branch_id, status),
    INDEX idx_orders_branch_created    (branch_id, created_at),
    INDEX idx_orders_table_status      (table_id, status),
    CONSTRAINT fk_orders_branch   FOREIGN KEY (branch_id)   REFERENCES branches(id)           ON DELETE RESTRICT,
    CONSTRAINT fk_orders_table    FOREIGN KEY (table_id)    REFERENCES restaurant_tables(id)  ON DELETE RESTRICT,
    CONSTRAINT fk_orders_customer FOREIGN KEY (customer_id) REFERENCES customers(id)          ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE order_lines (
    id           CHAR(36)      NOT NULL,
    order_id     CHAR(36)      NOT NULL,
    menu_item_id CHAR(36)      NOT NULL,
    recipe_id    CHAR(36)      DEFAULT NULL,
    quantity     INT           NOT NULL DEFAULT 1,
    unit_price   DECIMAL(10,0) NOT NULL,
    line_total   DECIMAL(10,0) NOT NULL,
    note         TEXT          DEFAULT NULL,
    created_at   DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    INDEX idx_order_lines_order (order_id),
    CONSTRAINT fk_order_lines_order     FOREIGN KEY (order_id)     REFERENCES orders(id)      ON DELETE CASCADE,
    CONSTRAINT fk_order_lines_menu_item FOREIGN KEY (menu_item_id) REFERENCES menu_items(id)  ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE order_line_options (
    id                 CHAR(36)      NOT NULL,
    order_line_id      CHAR(36)      NOT NULL,
    modifier_option_id CHAR(36)      NOT NULL,
    price_adjust       DECIMAL(10,0) NOT NULL,
    created_at         DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_line_options (order_line_id, modifier_option_id),
    INDEX idx_line_options_line (order_line_id),
    CONSTRAINT fk_line_options_line   FOREIGN KEY (order_line_id)      REFERENCES order_lines(id)     ON DELETE CASCADE,
    CONSTRAINT fk_line_options_option FOREIGN KEY (modifier_option_id) REFERENCES modifier_options(id) ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE reservations (
    id          CHAR(36)  NOT NULL,
    branch_id   CHAR(36)  NOT NULL,
    customer_id CHAR(36)  DEFAULT NULL,
    table_id    CHAR(36)  NOT NULL,
    reserved_at DATETIME  NOT NULL,
    guest_count INT       NOT NULL DEFAULT 1,
    status      ENUM('PENDING','CONFIRMED','CANCELLED','COMPLETED') NOT NULL DEFAULT 'PENDING',
    note        TEXT      DEFAULT NULL,
    created_at  DATETIME  NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at  DATETIME  NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    INDEX idx_reservations_branch   (branch_id),
    INDEX idx_reservations_customer (customer_id),
    INDEX idx_reservations_table    (table_id),
    INDEX idx_reservations_date     (reserved_at),
    CONSTRAINT fk_reservations_branch   FOREIGN KEY (branch_id)   REFERENCES branches(id)           ON DELETE RESTRICT,
    CONSTRAINT fk_reservations_customer FOREIGN KEY (customer_id) REFERENCES customers(id)          ON DELETE SET NULL,
    CONSTRAINT fk_reservations_table    FOREIGN KEY (table_id)    REFERENCES restaurant_tables(id)  ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE invoices (
    id             CHAR(36)      NOT NULL,
    order_id       CHAR(36)      NOT NULL,
    customer_id    CHAR(36)      DEFAULT NULL,
    branch_id      CHAR(36)      NOT NULL,
    table_id       CHAR(36)      NOT NULL,
    total_amount   DECIMAL(10,0) NOT NULL,
    payment_method ENUM('CASH','CARD','QR_PAY') NOT NULL DEFAULT 'CASH',
    payment_date   DATETIME      DEFAULT NULL,
    note           TEXT          DEFAULT NULL,
    created_at     DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_invoices_order (order_id),
    INDEX idx_invoices_branch   (branch_id),
    INDEX idx_invoices_customer (customer_id),
    INDEX idx_invoices_date     (payment_date),
    CONSTRAINT fk_invoices_order    FOREIGN KEY (order_id)    REFERENCES orders(id)           ON DELETE RESTRICT,
    CONSTRAINT fk_invoices_customer FOREIGN KEY (customer_id) REFERENCES customers(id)        ON DELETE SET NULL,
    CONSTRAINT fk_invoices_branch   FOREIGN KEY (branch_id)   REFERENCES branches(id)         ON DELETE RESTRICT,
    CONSTRAINT fk_invoices_table    FOREIGN KEY (table_id)    REFERENCES restaurant_tables(id) ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE inventory_events (
    id             CHAR(36)      NOT NULL,
    branch_id      CHAR(36)      NOT NULL,
    ingredient_id  CHAR(36)      NOT NULL,
    event_type     ENUM('STOCK_IN','CONSUME','WASTE','ADJUST') NOT NULL,
    quantity       DECIMAL(12,3) NOT NULL,
    unit           ENUM('GRAM','KILOGRAM','MILLILITER','LITER','PIECE','TABLESPOON','TEASPOON','SHEET','BUNDLE','PORTION') NOT NULL,
    reference_id   CHAR(36)      DEFAULT NULL,
    reference_type VARCHAR(50)   DEFAULT NULL,
    note           TEXT          DEFAULT NULL,
    created_by     CHAR(36)      DEFAULT NULL,
    created_at     DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    INDEX idx_inv_branch_ingr_date  (branch_id, ingredient_id, created_at),
    INDEX idx_inv_branch_type_date  (branch_id, event_type, created_at),
    INDEX idx_inv_reference         (reference_id),
    CONSTRAINT fk_inv_branch     FOREIGN KEY (branch_id)    REFERENCES branches(id)     ON DELETE RESTRICT,
    CONSTRAINT fk_inv_ingredient FOREIGN KEY (ingredient_id) REFERENCES ingredients(id) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- =============================================================================
-- VIEWS
-- =============================================================================

CREATE OR REPLACE VIEW v_table_availability AS
SELECT
    t.id,
    t.label,
    t.seats,
    b.name AS branch_name,
    CASE
        WHEN EXISTS (
            SELECT 1 FROM orders o
            WHERE o.table_id = t.id
              AND o.status IN ('NEW','CONFIRMED','PREPARING','READY')
        ) THEN 'OCCUPIED'
        WHEN EXISTS (
            SELECT 1 FROM reservations r
            WHERE r.table_id = t.id
              AND r.status = 'CONFIRMED'
              AND r.reserved_at BETWEEN NOW() AND DATE_ADD(NOW(), INTERVAL 2 HOUR)
        ) THEN 'RESERVED'
        ELSE 'AVAILABLE'
    END AS availability_status
FROM restaurant_tables t
JOIN branches b ON t.branch_id = b.id
WHERE t.is_active = TRUE;

CREATE OR REPLACE VIEW v_top_selling_dishes AS
SELECT
    mi.id,
    mi.name,
    mc.name         AS category,
    SUM(ol.quantity)    AS total_qty,
    SUM(ol.line_total)  AS total_revenue
FROM order_lines ol
JOIN orders o           ON ol.order_id = o.id
JOIN menu_items mi      ON ol.menu_item_id = mi.id
JOIN menu_categories mc ON mi.category_id = mc.id
WHERE o.status IN ('PAID','SERVED')
GROUP BY mi.id, mi.name, mc.name
ORDER BY total_revenue DESC;

CREATE OR REPLACE VIEW v_daily_reservations AS
SELECT
    DATE(reserved_at)   AS reservation_date,
    COUNT(*)            AS total_reservations,
    SUM(guest_count)    AS total_guests,
    SUM(CASE WHEN status = 'CONFIRMED'  THEN 1 ELSE 0 END) AS confirmed,
    SUM(CASE WHEN status = 'CANCELLED'  THEN 1 ELSE 0 END) AS cancelled,
    SUM(CASE WHEN status = 'COMPLETED'  THEN 1 ELSE 0 END) AS completed
FROM reservations
GROUP BY DATE(reserved_at)
ORDER BY reservation_date DESC;

CREATE OR REPLACE VIEW v_revenue_by_day AS
SELECT
    DATE(created_at)        AS day,
    COUNT(*)                AS total_orders,
    SUM(total_amount)       AS revenue,
    AVG(total_amount)       AS avg_order_value
FROM orders
WHERE status IN ('PAID','SERVED')
GROUP BY DATE(created_at)
ORDER BY day DESC;

CREATE OR REPLACE VIEW v_customer_summary AS
SELECT
    c.id,
    c.name,
    c.phone,
    c.visit_count,
    COUNT(o.id)         AS total_orders,
    COALESCE(SUM(o.total_amount), 0) AS total_spent,
    MAX(o.created_at)   AS last_visit
FROM customers c
LEFT JOIN orders o ON o.customer_id = c.id AND o.status IN ('PAID','SERVED')
GROUP BY c.id, c.name, c.phone, c.visit_count;

-- =============================================================================
-- STORED PROCEDURES
-- =============================================================================

DELIMITER //

CREATE PROCEDURE sp_confirm_reservation(IN p_reservation_id CHAR(36))
BEGIN
    DECLARE v_status VARCHAR(20);
    SELECT status INTO v_status FROM reservations WHERE id = p_reservation_id;
    IF v_status = 'PENDING' THEN
        UPDATE reservations
        SET status = 'CONFIRMED', updated_at = NOW()
        WHERE id = p_reservation_id;
        SELECT 'OK' AS result, 'Reservation confirmed' AS message;
    ELSE
        SELECT 'ERROR' AS result, CONCAT('Cannot confirm reservation in status: ', v_status) AS message;
    END IF;
END//

CREATE PROCEDURE sp_cancel_reservation(IN p_reservation_id CHAR(36), IN p_reason TEXT)
BEGIN
    UPDATE reservations
    SET status = 'CANCELLED',
        note = CONCAT(COALESCE(note, ''), ' | Cancelled: ', COALESCE(p_reason, '')),
        updated_at = NOW()
    WHERE id = p_reservation_id AND status IN ('PENDING','CONFIRMED');
END//

CREATE PROCEDURE sp_generate_invoice(
    IN  p_order_id       CHAR(36),
    IN  p_payment_method VARCHAR(20)
)
BEGIN
    DECLARE v_exists      INT DEFAULT 0;
    DECLARE v_status      VARCHAR(20);
    DECLARE v_branch_id   CHAR(36);
    DECLARE v_table_id    CHAR(36);
    DECLARE v_customer_id CHAR(36);
    DECLARE v_total       DECIMAL(10,0);
    DECLARE v_invoice_id  CHAR(36);

    SELECT COUNT(*) INTO v_exists FROM invoices WHERE order_id = p_order_id;
    IF v_exists > 0 THEN
        SELECT 'ERROR' AS result, 'Invoice already exists for this order' AS message;
    ELSE
        SELECT status, branch_id, table_id, customer_id, total_amount
        INTO   v_status, v_branch_id, v_table_id, v_customer_id, v_total
        FROM   orders WHERE id = p_order_id;

        SET v_invoice_id = UUID();
        INSERT INTO invoices (id, order_id, customer_id, branch_id, table_id,
                              total_amount, payment_method, payment_date, created_at)
        VALUES (v_invoice_id, p_order_id, v_customer_id, v_branch_id, v_table_id,
                v_total, p_payment_method, NOW(), NOW());

        UPDATE orders SET status = 'PAID', updated_at = NOW() WHERE id = p_order_id;

        SELECT 'OK' AS result, v_invoice_id AS invoice_id, v_total AS total_amount;
    END IF;
END//

CREATE PROCEDURE sp_get_branch_report(
    IN p_branch_id CHAR(36),
    IN p_start_date DATE,
    IN p_end_date   DATE
)
BEGIN
    SELECT
        COUNT(*)                                                            AS total_orders,
        SUM(CASE WHEN status IN ('PAID','SERVED') THEN total_amount ELSE 0 END) AS revenue,
        SUM(CASE WHEN status = 'CANCELLED' THEN 1 ELSE 0 END)             AS cancelled_orders,
        AVG(CASE WHEN status IN ('PAID','SERVED') THEN total_amount END)   AS avg_order_value
    FROM orders
    WHERE branch_id   = p_branch_id
      AND DATE(created_at) BETWEEN p_start_date AND p_end_date;
END//

DELIMITER ;

-- =============================================================================
-- USER DEFINED FUNCTIONS
-- =============================================================================

DELIMITER //

CREATE FUNCTION fn_service_charge(p_amount DECIMAL(10,0), p_rate DECIMAL(5,2))
RETURNS DECIMAL(10,0)
DETERMINISTIC
BEGIN
    RETURN ROUND(p_amount * p_rate / 100);
END//

CREATE FUNCTION fn_apply_discount(p_amount DECIMAL(10,0), p_discount_pct INT)
RETURNS DECIMAL(10,0)
DETERMINISTIC
BEGIN
    IF p_discount_pct < 0 OR p_discount_pct > 100 THEN
        RETURN p_amount;
    END IF;
    RETURN ROUND(p_amount * (100 - p_discount_pct) / 100);
END//

CREATE FUNCTION fn_get_customer_tier(p_total_spent DECIMAL(12,0))
RETURNS VARCHAR(20)
DETERMINISTIC
BEGIN
    IF p_total_spent >= 5000000 THEN RETURN 'GOLD';
    ELSEIF p_total_spent >= 1000000 THEN RETURN 'SILVER';
    ELSE RETURN 'STANDARD';
    END IF;
END//

DELIMITER ;

-- =============================================================================
-- TRIGGERS
-- =============================================================================

DELIMITER //

-- Tự động tạo invoice khi order chuyển sang PAID
CREATE TRIGGER trg_auto_invoice_on_paid
AFTER UPDATE ON orders
FOR EACH ROW
BEGIN
    IF NEW.status = 'PAID' AND OLD.status != 'PAID' THEN
        IF NOT EXISTS (SELECT 1 FROM invoices WHERE order_id = NEW.id) THEN
            INSERT INTO invoices (id, order_id, customer_id, branch_id, table_id,
                                  total_amount, payment_method, payment_date, created_at)
            VALUES (UUID(), NEW.id, NEW.customer_id, NEW.branch_id, NEW.table_id,
                    NEW.total_amount, 'CASH', NOW(), NOW());
        END IF;
    END IF;
END//

-- Tăng visit_count của customer khi order hoàn thành
CREATE TRIGGER trg_customer_visit_count
AFTER UPDATE ON orders
FOR EACH ROW
BEGIN
    IF NEW.status IN ('PAID','SERVED') AND OLD.status NOT IN ('PAID','SERVED')
       AND NEW.customer_id IS NOT NULL THEN
        UPDATE customers SET visit_count = visit_count + 1, updated_at = NOW()
        WHERE id = NEW.customer_id;
    END IF;
END//

-- Tự động hoàn thành reservation khi order của bàn đó được PAID
CREATE TRIGGER trg_complete_reservation_on_paid
AFTER UPDATE ON orders
FOR EACH ROW
BEGIN
    IF NEW.status = 'PAID' AND OLD.status != 'PAID' THEN
        UPDATE reservations
        SET status = 'COMPLETED', updated_at = NOW()
        WHERE table_id = NEW.table_id
          AND status = 'CONFIRMED'
          AND DATE(reserved_at) = DATE(NEW.created_at);
    END IF;
END//

DELIMITER ;

-- =============================================================================
-- USER ROLES & PRIVILEGES
-- =============================================================================

DROP USER IF EXISTS 'admin_user'@'localhost';
DROP USER IF EXISTS 'cashier_user'@'localhost';
DROP USER IF EXISTS 'waiter_user'@'localhost';

CREATE USER 'admin_user'@'localhost'   IDENTIFIED BY 'Admin@2026!';
CREATE USER 'cashier_user'@'localhost' IDENTIFIED BY 'Cashier@2026!';
CREATE USER 'waiter_user'@'localhost'  IDENTIFIED BY 'Waiter@2026!';

-- Admin: toàn quyền
GRANT ALL PRIVILEGES ON restaurant_qr.* TO 'admin_user'@'localhost';

-- Cashier: xem + tạo invoice, cập nhật order, xem analytics
GRANT SELECT ON restaurant_qr.*                         TO 'cashier_user'@'localhost';
GRANT INSERT, UPDATE ON restaurant_qr.invoices          TO 'cashier_user'@'localhost';
GRANT UPDATE ON restaurant_qr.orders                    TO 'cashier_user'@'localhost';
GRANT EXECUTE ON PROCEDURE restaurant_qr.sp_generate_invoice TO 'cashier_user'@'localhost';

-- Waiter: xem menu, tạo order, cập nhật trạng thái
GRANT SELECT ON restaurant_qr.menu_items                TO 'waiter_user'@'localhost';
GRANT SELECT ON restaurant_qr.menu_categories           TO 'waiter_user'@'localhost';
GRANT SELECT ON restaurant_qr.modifier_groups           TO 'waiter_user'@'localhost';
GRANT SELECT ON restaurant_qr.modifier_options          TO 'waiter_user'@'localhost';
GRANT SELECT ON restaurant_qr.restaurant_tables         TO 'waiter_user'@'localhost';
GRANT SELECT, INSERT ON restaurant_qr.orders            TO 'waiter_user'@'localhost';
GRANT SELECT, INSERT ON restaurant_qr.order_lines       TO 'waiter_user'@'localhost';
GRANT SELECT, INSERT ON restaurant_qr.order_line_options TO 'waiter_user'@'localhost';
GRANT SELECT, INSERT ON restaurant_qr.customers         TO 'waiter_user'@'localhost';

FLUSH PRIVILEGES;

-- =============================================================================
-- SAMPLE DATA
-- =============================================================================

INSERT INTO branches (id, name, name_ja, address, phone, timezone) VALUES
('b001', 'Tanuki Ramen - Shibuya',  'たぬきラーメン 渋谷店', '1-2-3 Shibuya, Tokyo', '03-1234-5678', 'Asia/Tokyo'),
('b002', 'Tanuki Ramen - Shinjuku', 'たぬきラーメン 新宿店', '4-5-6 Shinjuku, Tokyo', '03-8765-4321', 'Asia/Tokyo');

INSERT INTO restaurant_tables (id, branch_id, label, seats, qr_token, sort_order) VALUES
('t001', 'b001', 'A1',        2, 'aaaaaaaa-0001-0001-0001-000000000001', 1),
('t002', 'b001', 'A2',        2, 'aaaaaaaa-0001-0001-0001-000000000002', 2),
('t003', 'b001', 'B1',        4, 'aaaaaaaa-0001-0001-0001-000000000003', 3),
('t004', 'b001', 'B2',        4, 'aaaaaaaa-0001-0001-0001-000000000004', 4),
('t005', 'b001', 'C1',        6, 'aaaaaaaa-0001-0001-0001-000000000005', 5),
('t006', 'b001', 'Counter-1', 1, 'aaaaaaaa-0001-0001-0001-000000000006', 6);

INSERT INTO menu_categories (id, name, name_ja, slug, sort_order) VALUES
('c001', 'Ramen',       'ラーメン',       'ramen',   1),
('c002', 'Sushi',       '寿司',           'sushi',   2),
('c003', 'Donburi',     '丼',             'donburi', 3),
('c004', 'Side Dishes', 'サイドメニュー', 'sides',   4),
('c005', 'Drinks',      'ドリンク',       'drinks',  5);

INSERT INTO ingredients (id, branch_id, name, default_unit, low_stock_qty) VALUES
('i001', 'b001', 'Thin Ramen Noodles', 'GRAM',       2000),
('i002', 'b001', 'Tonkotsu Broth',     'MILLILITER', 5000),
('i003', 'b001', 'Chashu Pork',        'GRAM',       1000),
('i004', 'b001', 'Sushi Rice',         'GRAM',       5000),
('i005', 'b001', 'Tuna',               'GRAM',       500),
('i006', 'b001', 'White Rice',         'GRAM',       5000),
('i007', 'b001', 'Chicken',            'GRAM',       2000),
('i008', 'b001', 'Edamame',            'GRAM',       1000);

INSERT INTO menu_items (id, branch_id, category_id, name, price, image_url, is_available, sort_order) VALUES
('m001', 'b001', 'c001', 'Tonkotsu Ramen',  980,  '/static/food/tonkotsu.webp',         TRUE, 1),
('m002', 'b001', 'c001', 'Shoyu Ramen',     880,  '/static/food/shoyu.webp',             TRUE, 2),
('m003', 'b001', 'c001', 'Tan-Tan Ramen',   1050, '/static/food/tan-tan.webp',           TRUE, 3),
('m004', 'b001', 'c002', 'Tuna Nigiri',     350,  '/static/food/assorted-sashimi.webp',  TRUE, 1),
('m005', 'b001', 'c002', 'Salmon Nigiri',   380,  '/static/food/salmon-nigiri.jpg',      TRUE, 2),
('m006', 'b001', 'c003', 'Gyudon',          750,  '/static/food/gyudon.jpg',             TRUE, 1),
('m007', 'b001', 'c003', 'Oyakodon',        720,  '/static/food/oyakodon.jpg',           TRUE, 2),
('m008', 'b001', 'c004', 'Edamame',         300,  '/static/food/edamame.jpg',            TRUE, 1),
('m009', 'b001', 'c004', 'Gyoza (6 pcs)',   450,  '/static/food/gyoza.jpg',              TRUE, 2),
('m010', 'b001', 'c005', 'Green Tea',       200,  '/static/food/green-tea.jpg',          TRUE, 1);

INSERT INTO customers (id, branch_id, name, phone, address) VALUES
('cu001', 'b001', 'Nguyen Van A',   '0901234567', 'Ha Noi'),
('cu002', 'b001', 'Tran Thi B',    '0912345678', 'Ha Noi'),
('cu003', 'b001', 'Le Van C',      '0923456789', 'Ha Noi'),
('cu004', 'b001', 'Pham Thi D',    '0934567890', 'Ha Noi'),
('cu005', 'b001', 'Hoang Van E',   '0945678901', 'Ha Noi');

INSERT INTO reservations (id, branch_id, customer_id, table_id, reserved_at, guest_count, status) VALUES
('r001', 'b001', 'cu001', 't003', '2026-05-02 12:00:00', 3, 'CONFIRMED'),
('r002', 'b001', 'cu002', 't004', '2026-05-02 18:30:00', 4, 'PENDING'),
('r003', 'b001', 'cu003', 't005', '2026-05-03 19:00:00', 5, 'CONFIRMED'),
('r004', 'b001', 'cu004', 't001', '2026-05-04 12:30:00', 2, 'CANCELLED'),
('r005', 'b001', 'cu005', 't002', '2026-05-05 20:00:00', 2, 'PENDING');

INSERT INTO inventory_events (id, branch_id, ingredient_id, event_type, quantity, unit, note) VALUES
(UUID(), 'b001', 'i001', 'STOCK_IN',  5000,  'GRAM',       'Weekly restock'),
(UUID(), 'b001', 'i002', 'STOCK_IN',  20000, 'MILLILITER', 'Weekly restock'),
(UUID(), 'b001', 'i003', 'STOCK_IN',  3000,  'GRAM',       'Weekly restock'),
(UUID(), 'b001', 'i004', 'STOCK_IN',  10000, 'GRAM',       'Weekly restock'),
(UUID(), 'b001', 'i005', 'STOCK_IN',  2000,  'GRAM',       'Weekly restock'),
(UUID(), 'b001', 'i001', 'CONSUME',  -500,   'GRAM',       'Daily usage'),
(UUID(), 'b001', 'i002', 'CONSUME',  -3000,  'MILLILITER', 'Daily usage'),
(UUID(), 'b001', 'i003', 'WASTE',    -200,   'GRAM',       'Spoiled'),
(UUID(), 'b001', 'i004', 'CONSUME',  -1500,  'GRAM',       'Daily usage'),
(UUID(), 'b001', 'i005', 'CONSUME',  -300,   'GRAM',       'Daily usage');

-- modifier_groups + modifier_options
INSERT INTO modifier_groups (id, menu_item_id, name, min_select, max_select, sort_order) VALUES
('mg001', 'm001', 'Broth Richness',  0, 1, 1),
('mg002', 'm001', 'Noodle Firmness', 0, 1, 2),
('mg003', 'm002', 'Noodle Firmness', 0, 1, 1),
('mg004', 'm003', 'Spice Level',     0, 1, 1),
('mg005', 'm009', 'Extra Sauce',     0, 1, 1);

INSERT INTO modifier_options (id, group_id, name, price_adjust, is_default, sort_order) VALUES
('mo001', 'mg001', 'Regular',      0,   TRUE,  1),
('mo002', 'mg001', 'Rich',         50,  FALSE, 2),
('mo003', 'mg001', 'Extra Rich',   100, FALSE, 3),
('mo004', 'mg002', 'Soft',         0,   FALSE, 1),
('mo005', 'mg002', 'Medium',       0,   TRUE,  2),
('mo006', 'mg002', 'Firm',         0,   FALSE, 3),
('mo007', 'mg003', 'Soft',         0,   FALSE, 1),
('mo008', 'mg003', 'Medium',       0,   TRUE,  2),
('mo009', 'mg004', 'Mild',         0,   TRUE,  1),
('mo010', 'mg004', 'Medium',       0,   FALSE, 2),
('mo011', 'mg004', 'Hot',          0,   FALSE, 3),
('mo012', 'mg005', 'Soy Sauce',    0,   TRUE,  1),
('mo013', 'mg005', 'Spicy Sauce',  30,  FALSE, 2);

-- recipes + recipe_components
INSERT INTO recipes (id, menu_item_id, version, notes) VALUES
('rc001', 'm001', 1, 'Original Tonkotsu recipe'),
('rc002', 'm002', 1, 'Original Shoyu recipe'),
('rc003', 'm003', 1, 'Original Tan-Tan recipe'),
('rc004', 'm006', 1, 'Original Gyudon recipe'),
('rc005', 'm007', 1, 'Original Oyakodon recipe');

UPDATE menu_items SET current_recipe_id = 'rc001' WHERE id = 'm001';
UPDATE menu_items SET current_recipe_id = 'rc002' WHERE id = 'm002';
UPDATE menu_items SET current_recipe_id = 'rc003' WHERE id = 'm003';
UPDATE menu_items SET current_recipe_id = 'rc004' WHERE id = 'm006';
UPDATE menu_items SET current_recipe_id = 'rc005' WHERE id = 'm007';

INSERT INTO recipe_components (id, recipe_id, ingredient_id, quantity, unit) VALUES
(UUID(), 'rc001', 'i001', 150,  'GRAM'),
(UUID(), 'rc001', 'i002', 400,  'MILLILITER'),
(UUID(), 'rc001', 'i003', 80,   'GRAM'),
(UUID(), 'rc002', 'i001', 150,  'GRAM'),
(UUID(), 'rc002', 'i002', 350,  'MILLILITER'),
(UUID(), 'rc003', 'i001', 150,  'GRAM'),
(UUID(), 'rc003', 'i002', 350,  'MILLILITER'),
(UUID(), 'rc004', 'i006', 200,  'GRAM'),
(UUID(), 'rc005', 'i007', 150,  'GRAM'),
(UUID(), 'rc005', 'i006', 200,  'GRAM');

-- orders
INSERT INTO orders (id, branch_id, table_id, customer_id, order_number, status, total_amount, created_at, updated_at) VALUES
('o001', 'b001', 't001', 'cu001', 1,  'PAID',      1280, '2026-04-28 12:10:00', '2026-04-28 13:00:00'),
('o002', 'b001', 't002', 'cu002', 2,  'PAID',      1760, '2026-04-28 12:30:00', '2026-04-28 13:15:00'),
('o003', 'b001', 't003', 'cu003', 3,  'PAID',      2100, '2026-04-28 18:00:00', '2026-04-28 19:00:00'),
('o004', 'b001', 't004', 'cu004', 4,  'PAID',       980, '2026-04-29 12:00:00', '2026-04-29 13:00:00'),
('o005', 'b001', 't005', 'cu005', 5,  'PAID',      2250, '2026-04-29 19:00:00', '2026-04-29 20:00:00'),
('o006', 'b001', 't001', 'cu001', 6,  'PAID',       880, '2026-04-30 12:00:00', '2026-04-30 13:00:00'),
('o007', 'b001', 't002', 'cu002', 7,  'PAID',      1350, '2026-04-30 18:30:00', '2026-04-30 19:30:00'),
('o008', 'b001', 't003', NULL,    8,  'PAID',       750, '2026-05-01 12:00:00', '2026-05-01 13:00:00'),
('o009', 'b001', 't004', 'cu003', 9,  'PREPARING', 1030, '2026-05-01 12:30:00', '2026-05-01 12:35:00'),
('o010', 'b001', 't006', NULL,    10, 'NEW',        980, '2026-05-01 13:00:00', '2026-05-01 13:00:00');

-- order_lines
INSERT INTO order_lines (id, order_id, menu_item_id, quantity, unit_price, line_total, created_at) VALUES
('ol001', 'o001', 'm001', 1, 980,  980,  '2026-04-28 12:10:00'),
('ol002', 'o001', 'm010', 1, 200,  200,  '2026-04-28 12:10:00'),
('ol003', 'o001', 'm008', 1, 100,  100,  '2026-04-28 12:10:00'),
('ol004', 'o002', 'm001', 1, 1030, 1030, '2026-04-28 12:30:00'),
('ol005', 'o002', 'm002', 1, 880,  880,  '2026-04-28 12:30:00'),
('ol006', 'o003', 'm003', 2, 1050, 2100, '2026-04-28 18:00:00'),
('ol007', 'o004', 'm001', 1, 980,  980,  '2026-04-29 12:00:00'),
('ol008', 'o005', 'm001', 1, 980,  980,  '2026-04-29 19:00:00'),
('ol009', 'o005', 'm003', 1, 1050, 1050, '2026-04-29 19:00:00'),
('ol010', 'o005', 'm009', 1, 450,  450,  '2026-04-29 19:00:00'),
('ol011', 'o006', 'm002', 1, 880,  880,  '2026-04-30 12:00:00'),
('ol012', 'o007', 'm006', 1, 750,  750,  '2026-04-30 18:30:00'),
('ol013', 'o007', 'm010', 3, 200,  600,  '2026-04-30 18:30:00'),
('ol014', 'o008', 'm006', 1, 750,  750,  '2026-05-01 12:00:00'),
('ol015', 'o009', 'm001', 1, 980,  980,  '2026-05-01 12:30:00'),
('ol016', 'o009', 'm008', 1, 300,   50,  '2026-05-01 12:30:00'),
('ol017', 'o010', 'm001', 1, 980,  980,  '2026-05-01 13:00:00');

-- order_line_options
INSERT INTO order_line_options (id, order_line_id, modifier_option_id, price_adjust) VALUES
(UUID(), 'ol004', 'mo002', 50),
(UUID(), 'ol004', 'mo006', 0),
(UUID(), 'ol006', 'mo011', 0),
(UUID(), 'ol008', 'mo003', 100),
(UUID(), 'ol015', 'mo002', 50),
(UUID(), 'ol017', 'mo001', 0);

-- invoices (cho các order PAID)
INSERT INTO invoices (id, order_id, customer_id, branch_id, table_id, total_amount, payment_method, payment_date) VALUES
('inv001', 'o001', 'cu001', 'b001', 't001', 1280, 'CASH',   '2026-04-28 13:00:00'),
('inv002', 'o002', 'cu002', 'b001', 't002', 1760, 'CARD',   '2026-04-28 13:15:00'),
('inv003', 'o003', 'cu003', 'b001', 't003', 2100, 'QR_PAY', '2026-04-28 19:00:00'),
('inv004', 'o004', 'cu004', 'b001', 't004',  980, 'CASH',   '2026-04-29 13:00:00'),
('inv005', 'o005', 'cu005', 'b001', 't005', 2250, 'CARD',   '2026-04-29 20:00:00'),
('inv006', 'o006', 'cu001', 'b001', 't001',  880, 'QR_PAY', '2026-04-30 13:00:00'),
('inv007', 'o007', 'cu002', 'b001', 't002', 1350, 'CASH',   '2026-04-30 19:30:00'),
('inv008', 'o008', NULL,    'b001', 't003',  750, 'CASH',   '2026-05-01 13:00:00');

SET FOREIGN_KEY_CHECKS = 1;
