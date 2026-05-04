-- Tanuki Ramen - Schema (MySQL-compatible, dùng để vẽ ERD trong MySQL Workbench)
-- MySQL Workbench: File > Open SQL Script > chọn file này
-- Sau đó: Database > Reverse Engineer > chọn file SQL này để vẽ ERD

SET foreign_key_checks = 0;

CREATE TABLE `branches` (
    `id`         CHAR(36)     NOT NULL,
    `name`       VARCHAR(120) NOT NULL,
    `name_ja`    VARCHAR(120),
    `address`    TEXT,
    `phone`      VARCHAR(20),
    `timezone`   VARCHAR(50)  NOT NULL DEFAULT 'Asia/Tokyo',
    `is_active`  BOOLEAN      NOT NULL DEFAULT TRUE,
    `created_at` DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` DATETIME     NOT NULL,
    PRIMARY KEY (`id`)
);

CREATE TABLE `restaurant_tables` (
    `id`         CHAR(36)    NOT NULL,
    `branch_id`  CHAR(36)    NOT NULL,
    `label`      VARCHAR(30) NOT NULL,
    `seats`      INT         NOT NULL DEFAULT 4,
    `qr_token`   CHAR(36)    NOT NULL UNIQUE,
    `is_active`  BOOLEAN     NOT NULL DEFAULT TRUE,
    `sort_order` INT         NOT NULL DEFAULT 0,
    `created_at` DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` DATETIME    NOT NULL,
    PRIMARY KEY (`id`),
    UNIQUE KEY `uq_tables_branch_label` (`branch_id`, `label`),
    INDEX `idx_tables_branch_id` (`branch_id`),
    CONSTRAINT `fk_tables_branch` FOREIGN KEY (`branch_id`) REFERENCES `branches`(`id`) ON DELETE CASCADE
);

CREATE TABLE `ingredients` (
    `id`            CHAR(36)       NOT NULL,
    `branch_id`     CHAR(36)       NOT NULL,
    `name`          VARCHAR(100)   NOT NULL,
    `name_ja`       VARCHAR(100),
    `default_unit`  ENUM('GRAM','KILOGRAM','MILLILITER','LITER','PIECE','TABLESPOON','TEASPOON','SHEET','BUNDLE','PORTION') NOT NULL DEFAULT 'GRAM',
    `low_stock_qty` DECIMAL(12,3)  NOT NULL DEFAULT 0,
    `is_active`     BOOLEAN        NOT NULL DEFAULT TRUE,
    `created_at`    DATETIME       NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at`    DATETIME       NOT NULL,
    PRIMARY KEY (`id`),
    UNIQUE KEY `uq_ingredients_branch_name` (`branch_id`, `name`),
    INDEX `idx_ingredients_branch_id` (`branch_id`),
    CONSTRAINT `fk_ingredients_branch` FOREIGN KEY (`branch_id`) REFERENCES `branches`(`id`) ON DELETE CASCADE
);

CREATE TABLE `menu_categories` (
    `id`         CHAR(36)    NOT NULL,
    `name`       VARCHAR(80) NOT NULL,
    `name_ja`    VARCHAR(80),
    `slug`       VARCHAR(80) NOT NULL UNIQUE,
    `sort_order` INT         NOT NULL DEFAULT 0,
    `image_url`  TEXT,
    `is_active`  BOOLEAN     NOT NULL DEFAULT TRUE,
    `created_at` DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` DATETIME    NOT NULL,
    PRIMARY KEY (`id`)
);

CREATE TABLE `menu_items` (
    `id`                CHAR(36)      NOT NULL,
    `branch_id`         CHAR(36)      NOT NULL,
    `category_id`       CHAR(36)      NOT NULL,
    `current_recipe_id` CHAR(36)      UNIQUE,
    `name`              VARCHAR(150)  NOT NULL,
    `name_ja`           VARCHAR(150),
    `description`       TEXT,
    `description_ja`    TEXT,
    `price`             DECIMAL(10,0) NOT NULL,
    `image_url`         TEXT,
    `is_available`      BOOLEAN       NOT NULL DEFAULT TRUE,
    `sort_order`        INT           NOT NULL DEFAULT 0,
    `created_at`        DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at`        DATETIME      NOT NULL,
    PRIMARY KEY (`id`),
    INDEX `idx_menu_items_branch_category` (`branch_id`, `category_id`),
    INDEX `idx_menu_items_branch_available` (`branch_id`, `is_available`),
    CONSTRAINT `fk_menu_items_branch`    FOREIGN KEY (`branch_id`)   REFERENCES `branches`(`id`)         ON DELETE CASCADE,
    CONSTRAINT `fk_menu_items_category`  FOREIGN KEY (`category_id`) REFERENCES `menu_categories`(`id`) ON DELETE RESTRICT
);

CREATE TABLE `recipes` (
    `id`           CHAR(36) NOT NULL,
    `menu_item_id` CHAR(36) NOT NULL,
    `version`      INT      NOT NULL DEFAULT 1,
    `notes`        TEXT,
    `created_at`   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    UNIQUE KEY `uq_recipes_item_version` (`menu_item_id`, `version`),
    INDEX `idx_recipes_menu_item_id` (`menu_item_id`),
    CONSTRAINT `fk_recipes_menu_item` FOREIGN KEY (`menu_item_id`) REFERENCES `menu_items`(`id`) ON DELETE CASCADE
);

ALTER TABLE `menu_items`
    ADD CONSTRAINT `fk_menu_items_current_recipe`
    FOREIGN KEY (`current_recipe_id`) REFERENCES `recipes`(`id`) ON DELETE SET NULL;

CREATE TABLE `recipe_components` (
    `id`            CHAR(36)      NOT NULL,
    `recipe_id`     CHAR(36)      NOT NULL,
    `ingredient_id` CHAR(36)      NOT NULL,
    `quantity`      DECIMAL(12,3) NOT NULL,
    `unit`          ENUM('GRAM','KILOGRAM','MILLILITER','LITER','PIECE','TABLESPOON','TEASPOON','SHEET','BUNDLE','PORTION') NOT NULL,
    `created_at`    DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    UNIQUE KEY `uq_components_recipe_ingredient` (`recipe_id`, `ingredient_id`),
    INDEX `idx_components_recipe_id` (`recipe_id`),
    CONSTRAINT `fk_components_recipe`     FOREIGN KEY (`recipe_id`)     REFERENCES `recipes`(`id`)     ON DELETE CASCADE,
    CONSTRAINT `fk_components_ingredient` FOREIGN KEY (`ingredient_id`) REFERENCES `ingredients`(`id`) ON DELETE RESTRICT
);

CREATE TABLE `modifier_groups` (
    `id`           CHAR(36)     NOT NULL,
    `menu_item_id` CHAR(36)     NOT NULL,
    `name`         VARCHAR(100) NOT NULL,
    `name_ja`      VARCHAR(100),
    `min_select`   INT          NOT NULL DEFAULT 0,
    `max_select`   INT          NOT NULL DEFAULT 1,
    `sort_order`   INT          NOT NULL DEFAULT 0,
    `created_at`   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at`   DATETIME     NOT NULL,
    PRIMARY KEY (`id`),
    INDEX `idx_modifier_groups_menu_item` (`menu_item_id`),
    CONSTRAINT `fk_modifier_groups_menu_item` FOREIGN KEY (`menu_item_id`) REFERENCES `menu_items`(`id`) ON DELETE CASCADE
);

CREATE TABLE `modifier_options` (
    `id`             CHAR(36)      NOT NULL,
    `group_id`       CHAR(36)      NOT NULL,
    `name`           VARCHAR(100)  NOT NULL,
    `name_ja`        VARCHAR(100),
    `price_adjust`   DECIMAL(10,0) NOT NULL DEFAULT 0,
    `ingredient_id`  CHAR(36),
    `quantity_delta` DECIMAL(12,3) NOT NULL DEFAULT 0,
    `is_default`     BOOLEAN       NOT NULL DEFAULT FALSE,
    `sort_order`     INT           NOT NULL DEFAULT 0,
    `created_at`     DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at`     DATETIME      NOT NULL,
    PRIMARY KEY (`id`),
    INDEX `idx_modifier_options_group` (`group_id`),
    CONSTRAINT `fk_modifier_options_group`      FOREIGN KEY (`group_id`)      REFERENCES `modifier_groups`(`id`) ON DELETE CASCADE,
    CONSTRAINT `fk_modifier_options_ingredient` FOREIGN KEY (`ingredient_id`) REFERENCES `ingredients`(`id`)    ON DELETE SET NULL
);

CREATE TABLE `orders` (
    `id`           CHAR(36)      NOT NULL,
    `branch_id`    CHAR(36)      NOT NULL,
    `table_id`     CHAR(36)      NOT NULL,
    `order_number` INT           NOT NULL,
    `status`       ENUM('NEW','CONFIRMED','PREPARING','READY','SERVED','PAID','CANCELLED') NOT NULL DEFAULT 'NEW',
    `total_amount` DECIMAL(10,0) NOT NULL DEFAULT 0,
    `note`         TEXT,
    `created_at`   DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at`   DATETIME      NOT NULL,
    PRIMARY KEY (`id`),
    UNIQUE KEY `uq_orders_branch_number` (`branch_id`, `order_number`),
    INDEX `idx_orders_branch_status`     (`branch_id`, `status`),
    INDEX `idx_orders_branch_created_at` (`branch_id`, `created_at`),
    INDEX `idx_orders_table_status`      (`table_id`, `status`),
    CONSTRAINT `fk_orders_branch` FOREIGN KEY (`branch_id`) REFERENCES `branches`(`id`)           ON DELETE RESTRICT,
    CONSTRAINT `fk_orders_table`  FOREIGN KEY (`table_id`)  REFERENCES `restaurant_tables`(`id`)  ON DELETE RESTRICT
);

CREATE TABLE `order_lines` (
    `id`          CHAR(36)      NOT NULL,
    `order_id`    CHAR(36)      NOT NULL,
    `menu_item_id` CHAR(36)     NOT NULL,
    `recipe_id`   CHAR(36),
    `quantity`    INT           NOT NULL DEFAULT 1,
    `unit_price`  DECIMAL(10,0) NOT NULL,
    `line_total`  DECIMAL(10,0) NOT NULL,
    `note`        TEXT,
    `created_at`  DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    INDEX `idx_order_lines_order_id` (`order_id`),
    CONSTRAINT `fk_order_lines_order`     FOREIGN KEY (`order_id`)     REFERENCES `orders`(`id`)      ON DELETE CASCADE,
    CONSTRAINT `fk_order_lines_menu_item` FOREIGN KEY (`menu_item_id`) REFERENCES `menu_items`(`id`) ON DELETE RESTRICT
);

CREATE TABLE `order_line_options` (
    `id`                 CHAR(36)      NOT NULL,
    `order_line_id`      CHAR(36)      NOT NULL,
    `modifier_option_id` CHAR(36)      NOT NULL,
    `price_adjust`       DECIMAL(10,0) NOT NULL,
    `created_at`         DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    UNIQUE KEY `uq_line_options` (`order_line_id`, `modifier_option_id`),
    INDEX `idx_line_options_order_line` (`order_line_id`),
    CONSTRAINT `fk_line_options_order_line`      FOREIGN KEY (`order_line_id`)      REFERENCES `order_lines`(`id`)      ON DELETE CASCADE,
    CONSTRAINT `fk_line_options_modifier_option` FOREIGN KEY (`modifier_option_id`) REFERENCES `modifier_options`(`id`) ON DELETE RESTRICT
);

CREATE TABLE `inventory_events` (
    `id`             CHAR(36)      NOT NULL,
    `branch_id`      CHAR(36)      NOT NULL,
    `ingredient_id`  CHAR(36)      NOT NULL,
    `event_type`     ENUM('STOCK_IN','CONSUME','WASTE','ADJUST') NOT NULL,
    `quantity`       DECIMAL(12,3) NOT NULL,
    `unit`           ENUM('GRAM','KILOGRAM','MILLILITER','LITER','PIECE','TABLESPOON','TEASPOON','SHEET','BUNDLE','PORTION') NOT NULL,
    `reference_id`   CHAR(36),
    `reference_type` VARCHAR(50),
    `note`           TEXT,
    `created_by`     CHAR(36),
    `created_at`     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    INDEX `idx_inv_events_branch_ingredient_date` (`branch_id`, `ingredient_id`, `created_at`),
    INDEX `idx_inv_events_branch_type_date`       (`branch_id`, `event_type`, `created_at`),
    INDEX `idx_inv_events_reference_id`           (`reference_id`),
    CONSTRAINT `fk_inv_events_branch`     FOREIGN KEY (`branch_id`)     REFERENCES `branches`(`id`)     ON DELETE RESTRICT,
    CONSTRAINT `fk_inv_events_ingredient` FOREIGN KEY (`ingredient_id`) REFERENCES `ingredients`(`id`) ON DELETE RESTRICT,
    CONSTRAINT `fk_inv_events_order`      FOREIGN KEY (`reference_id`)  REFERENCES `orders`(`id`)      ON DELETE SET NULL
);

SET foreign_key_checks = 1;
