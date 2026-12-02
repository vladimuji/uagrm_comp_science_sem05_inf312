-- =====================================================================
-- logistics_mssql_updated.sql
-- Unified schema (business tables + Django tables).
--
-- Contents:
--   1-9) Tables, constraints and indexes
--   10)  updated_at triggers
--   11)  Catalog seeds (cargo_type, service_status)
--
-- Django's auth_user is the single identity table "users"
-- (AUTH_USER_MODEL = logistics.User, db_table = "users").
-- Role tables (customer, staff, driver, car_owner, users_mobiles,
-- users_addresses) point to users.id.
--
-- Audit columns (Laravel style, all UTC):
--   created_at DATETIME NOT NULL DEFAULT GETUTCDATE()
--   updated_at DATETIME NOT NULL DEFAULT GETUTCDATE()  (kept by triggers)
--   deleted_at DATETIME NULL                            (soft delete)
-- They exist on every table EXCEPT:
--   audit_log, django_admin_log, django_content_type,
--   django_migrations, django_session, games, game_moves
--
-- NOT included here (they live in their own files under
-- logistics/data/db/...): tables games / game_moves, stored procedures,
-- functions and the other triggers (audit, tictactoe).
-- Run those after this script.
--
-- After running this on a NEW server:
--   python manage.py makemigrations logistics   (if 0001 is not in the repo)
--   python manage.py migrate --fake
--
-- Needs SQL Server 2017+ (STRING_AGG in section 10).
-- =====================================================================

IF DB_ID('logistics') IS NULL
    CREATE DATABASE logistics;
GO

USE logistics;
GO

-- Required for filtered indexes (UX_users_ci) and for the triggers
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- =====================================================================
-- 1) DJANGO CORE TABLES
-- =====================================================================

CREATE TABLE dbo.django_content_type (
    id int IDENTITY(1,1) NOT NULL,
    app_label nvarchar(100) NOT NULL,
    model nvarchar(100) NOT NULL,
    CONSTRAINT PK_django_content_type PRIMARY KEY (id),
    CONSTRAINT UQ_django_content_type_app_label_model
        UNIQUE (app_label, model)
);

CREATE TABLE dbo.auth_group (
    id int IDENTITY(1,1) NOT NULL,
    name nvarchar(150) NOT NULL,
    created_at DATETIME NOT NULL
        CONSTRAINT DF_auth_group_created_at DEFAULT GETUTCDATE(),
    updated_at DATETIME NOT NULL
        CONSTRAINT DF_auth_group_updated_at DEFAULT GETUTCDATE(),
    deleted_at DATETIME NULL,
    CONSTRAINT PK_auth_group PRIMARY KEY (id),
    CONSTRAINT UQ_auth_group_name UNIQUE (name)
);

CREATE TABLE dbo.auth_permission (
    id int IDENTITY(1,1) NOT NULL,
    name nvarchar(255) NOT NULL,
    content_type_id int NOT NULL,
    codename nvarchar(100) NOT NULL,
    created_at DATETIME NOT NULL
        CONSTRAINT DF_auth_permission_created_at DEFAULT GETUTCDATE(),
    updated_at DATETIME NOT NULL
        CONSTRAINT DF_auth_permission_updated_at DEFAULT GETUTCDATE(),
    deleted_at DATETIME NULL,
    CONSTRAINT PK_auth_permission PRIMARY KEY (id),
    CONSTRAINT UQ_auth_permission_content_type_codename
        UNIQUE (content_type_id, codename),
    CONSTRAINT FK_auth_permission_content_type
        FOREIGN KEY (content_type_id)
        REFERENCES dbo.django_content_type (id)
        ON DELETE CASCADE
);

CREATE TABLE dbo.auth_group_permissions (
    id int IDENTITY(1,1) NOT NULL,
    group_id int NOT NULL,
    permission_id int NOT NULL,
    created_at DATETIME NOT NULL
        CONSTRAINT DF_auth_group_permissions_created_at DEFAULT GETUTCDATE(),
    updated_at DATETIME NOT NULL
        CONSTRAINT DF_auth_group_permissions_updated_at DEFAULT GETUTCDATE(),
    deleted_at DATETIME NULL,
    CONSTRAINT PK_auth_group_permissions PRIMARY KEY (id),
    CONSTRAINT UQ_auth_group_permissions_group_permission
        UNIQUE (group_id, permission_id),
    CONSTRAINT FK_auth_group_permissions_group
        FOREIGN KEY (group_id)
        REFERENCES dbo.auth_group (id)
        ON DELETE CASCADE,
    CONSTRAINT FK_auth_group_permissions_permission
        FOREIGN KEY (permission_id)
        REFERENCES dbo.auth_permission (id)
        ON DELETE CASCADE
);

-- =====================================================================
-- 2) USERS (single identity table: Django login + business "ci")
-- =====================================================================

CREATE TABLE dbo.users (
    id int IDENTITY(1,1) NOT NULL,
    password nvarchar(128) NOT NULL,
    last_login datetime2 NULL,
    is_superuser bit NOT NULL,
    username nvarchar(150) NOT NULL,
    first_name nvarchar(150) NOT NULL,
    last_name nvarchar(150) NOT NULL,
    email nvarchar(254) NOT NULL,
    is_staff bit NOT NULL,
    is_active bit NOT NULL,
    date_joined datetime2 NOT NULL,
    ci varchar(20) NULL,
    created_at DATETIME NOT NULL
        CONSTRAINT DF_users_created_at DEFAULT GETUTCDATE(),
    updated_at DATETIME NOT NULL
        CONSTRAINT DF_users_updated_at DEFAULT GETUTCDATE(),
    deleted_at DATETIME NULL,
    CONSTRAINT PK_users PRIMARY KEY (id),
    CONSTRAINT UQ_users_username UNIQUE (username)
);

-- ci is unique only when it is not NULL
CREATE UNIQUE INDEX UX_users_ci ON dbo.users (ci) WHERE ci IS NOT NULL;

CREATE TABLE dbo.users_groups (
    id int IDENTITY(1,1) NOT NULL,
    user_id int NOT NULL,
    group_id int NOT NULL,
    created_at DATETIME NOT NULL
        CONSTRAINT DF_users_groups_created_at DEFAULT GETUTCDATE(),
    updated_at DATETIME NOT NULL
        CONSTRAINT DF_users_groups_updated_at DEFAULT GETUTCDATE(),
    deleted_at DATETIME NULL,
    CONSTRAINT PK_users_groups PRIMARY KEY (id),
    CONSTRAINT UQ_users_groups_user_group UNIQUE (user_id, group_id),
    CONSTRAINT FK_users_groups_user
        FOREIGN KEY (user_id)
        REFERENCES dbo.users (id)
        ON DELETE CASCADE,
    CONSTRAINT FK_users_groups_group
        FOREIGN KEY (group_id)
        REFERENCES dbo.auth_group (id)
        ON DELETE CASCADE
);

CREATE TABLE dbo.users_user_permissions (
    id int IDENTITY(1,1) NOT NULL,
    user_id int NOT NULL,
    permission_id int NOT NULL,
    created_at DATETIME NOT NULL
        CONSTRAINT DF_users_user_permissions_created_at DEFAULT GETUTCDATE(),
    updated_at DATETIME NOT NULL
        CONSTRAINT DF_users_user_permissions_updated_at DEFAULT GETUTCDATE(),
    deleted_at DATETIME NULL,
    CONSTRAINT PK_users_user_permissions PRIMARY KEY (id),
    CONSTRAINT UQ_users_user_permissions_user_permission
        UNIQUE (user_id, permission_id),
    CONSTRAINT FK_users_user_permissions_user
        FOREIGN KEY (user_id)
        REFERENCES dbo.users (id)
        ON DELETE CASCADE,
    CONSTRAINT FK_users_user_permissions_permission
        FOREIGN KEY (permission_id)
        REFERENCES dbo.auth_permission (id)
        ON DELETE CASCADE
);

-- =====================================================================
-- 3) DJANGO SESSION / MIGRATIONS / ADMIN LOG  (no audit columns)
-- =====================================================================

CREATE TABLE dbo.django_session (
    session_key nvarchar(40) NOT NULL,
    session_data nvarchar(max) NOT NULL,
    expire_date datetime2 NOT NULL,
    CONSTRAINT PK_django_session PRIMARY KEY (session_key)
);

CREATE TABLE dbo.django_migrations (
    id int IDENTITY(1,1) NOT NULL,
    app nvarchar(255) NOT NULL,
    name nvarchar(255) NOT NULL,
    applied datetime2 NOT NULL,
    CONSTRAINT PK_django_migrations PRIMARY KEY (id)
);

CREATE TABLE dbo.django_admin_log (
    id int IDENTITY(1,1) NOT NULL,
    action_time datetime2 NOT NULL,
    object_id nvarchar(max) NULL,
    object_repr nvarchar(200) NOT NULL,
    action_flag smallint NOT NULL,
    change_message nvarchar(max) NOT NULL,
    content_type_id int NULL,
    user_id int NOT NULL,
    CONSTRAINT PK_django_admin_log PRIMARY KEY (id),
    CONSTRAINT FK_django_admin_log_content_type
        FOREIGN KEY (content_type_id)
        REFERENCES dbo.django_content_type (id)
        ON DELETE SET NULL,
    CONSTRAINT FK_django_admin_log_user
        FOREIGN KEY (user_id)
        REFERENCES dbo.users (id)
        ON DELETE CASCADE
);

CREATE INDEX IX_auth_permission_content_type_id
    ON dbo.auth_permission (content_type_id);
CREATE INDEX IX_auth_group_permissions_group_id
    ON dbo.auth_group_permissions (group_id);
CREATE INDEX IX_auth_group_permissions_permission_id
    ON dbo.auth_group_permissions (permission_id);
CREATE INDEX IX_users_groups_user_id
    ON dbo.users_groups (user_id);
CREATE INDEX IX_users_groups_group_id
    ON dbo.users_groups (group_id);
CREATE INDEX IX_users_user_permissions_user_id
    ON dbo.users_user_permissions (user_id);
CREATE INDEX IX_users_user_permissions_permission_id
    ON dbo.users_user_permissions (permission_id);
CREATE INDEX IX_django_session_expire_date
    ON dbo.django_session (expire_date);
CREATE INDEX IX_django_admin_log_action_time
    ON dbo.django_admin_log (action_time);
CREATE INDEX IX_django_admin_log_content_type_id
    ON dbo.django_admin_log (content_type_id);
CREATE INDEX IX_django_admin_log_user_id
    ON dbo.django_admin_log (user_id);
GO

-- =====================================================================
-- 4) ROLES (hang off users.id)
-- =====================================================================

CREATE TABLE dbo.customer (
    user_id INT PRIMARY KEY,
    loyalty_points DECIMAL(12, 2) NOT NULL DEFAULT 0,
    created_at DATETIME NOT NULL
        CONSTRAINT DF_customer_created_at DEFAULT GETUTCDATE(),
    updated_at DATETIME NOT NULL
        CONSTRAINT DF_customer_updated_at DEFAULT GETUTCDATE(),
    deleted_at DATETIME NULL,
    FOREIGN KEY (user_id) REFERENCES dbo.users(id)
        ON DELETE CASCADE
);

CREATE TABLE dbo.driver (
    user_id INT PRIMARY KEY,
    license VARCHAR(50),
    created_at DATETIME NOT NULL
        CONSTRAINT DF_driver_created_at DEFAULT GETUTCDATE(),
    updated_at DATETIME NOT NULL
        CONSTRAINT DF_driver_updated_at DEFAULT GETUTCDATE(),
    deleted_at DATETIME NULL,
    FOREIGN KEY (user_id) REFERENCES dbo.users(id)
        ON DELETE CASCADE
);

CREATE TABLE dbo.car_owner (
    user_id INT PRIMARY KEY,
    crpva VARCHAR(50) UNIQUE,
    created_at DATETIME NOT NULL
        CONSTRAINT DF_car_owner_created_at DEFAULT GETUTCDATE(),
    updated_at DATETIME NOT NULL
        CONSTRAINT DF_car_owner_updated_at DEFAULT GETUTCDATE(),
    deleted_at DATETIME NULL,
    FOREIGN KEY (user_id) REFERENCES dbo.users(id)
        ON DELETE CASCADE
);

CREATE TABLE dbo.users_mobiles (
    user_id INT NOT NULL,
    mobile VARCHAR(20) NOT NULL,
    is_primary BIT NOT NULL DEFAULT 0,
    created_at DATETIME NOT NULL
        CONSTRAINT DF_users_mobiles_created_at DEFAULT GETUTCDATE(),
    updated_at DATETIME NOT NULL
        CONSTRAINT DF_users_mobiles_updated_at DEFAULT GETUTCDATE(),
    deleted_at DATETIME NULL,
    PRIMARY KEY (user_id, mobile),
    FOREIGN KEY (user_id) REFERENCES dbo.users(id)
        ON DELETE CASCADE
);

CREATE TABLE dbo.users_addresses (
    user_id INT NOT NULL,
    address VARCHAR(200) NOT NULL,
    is_primary BIT NOT NULL DEFAULT 0,
    created_at DATETIME NOT NULL
        CONSTRAINT DF_users_addresses_created_at DEFAULT GETUTCDATE(),
    updated_at DATETIME NOT NULL
        CONSTRAINT DF_users_addresses_updated_at DEFAULT GETUTCDATE(),
    deleted_at DATETIME NULL,
    PRIMARY KEY (user_id, address),
    FOREIGN KEY (user_id) REFERENCES dbo.users(id)
        ON DELETE CASCADE
);

-- =====================================================================
-- 5) FLEET
-- =====================================================================

CREATE TABLE dbo.car (
    plate VARCHAR(20) PRIMARY KEY,
    brand VARCHAR(50),
    model VARCHAR(50),
    color VARCHAR(30),
    capacity VARCHAR(30),
    in_maintenance BIT NOT NULL DEFAULT 0,
    driver_id INT NULL,
    car_owner_id INT NOT NULL,
    created_at DATETIME NOT NULL
        CONSTRAINT DF_car_created_at DEFAULT GETUTCDATE(),
    updated_at DATETIME NOT NULL
        CONSTRAINT DF_car_updated_at DEFAULT GETUTCDATE(),
    deleted_at DATETIME NULL,
    -- NO ACTION: SET NULL / CASCADE would create multiple cascade paths
    -- (driver -> users, car_owner -> users). Needs a trigger.
    FOREIGN KEY (driver_id) REFERENCES dbo.driver(user_id)
        ON DELETE NO ACTION
        ON UPDATE NO ACTION,
    FOREIGN KEY (car_owner_id) REFERENCES dbo.car_owner(user_id)
        ON DELETE NO ACTION
        ON UPDATE NO ACTION
);

CREATE UNIQUE INDEX UX_car_driver_id
ON dbo.car(driver_id)
WHERE driver_id IS NOT NULL
AND deleted_at IS NULL;

-- =====================================================================
-- 6) CATALOGS
-- =====================================================================

CREATE TABLE dbo.coverage_type (
    id INT PRIMARY KEY IDENTITY(1,1),
    description VARCHAR(100),
    created_at DATETIME NOT NULL
        CONSTRAINT DF_coverage_type_created_at DEFAULT GETUTCDATE(),
    updated_at DATETIME NOT NULL
        CONSTRAINT DF_coverage_type_updated_at DEFAULT GETUTCDATE(),
    deleted_at DATETIME NULL
);
GO


CREATE TABLE dbo.geographic_zone (
    id INT PRIMARY KEY IDENTITY(1,1),
    zone_name VARCHAR(100),
    description VARCHAR(200),
    coverage_type_id INT NOT NULL,
    base_fare DECIMAL(12, 2) NOT NULL DEFAULT 0,
    latitude VARCHAR(50),
    longitude VARCHAR(50),
    created_at DATETIME NOT NULL
        CONSTRAINT DF_geographic_zone_created_at DEFAULT GETUTCDATE(),
    updated_at DATETIME NOT NULL
        CONSTRAINT DF_geographic_zone_updated_at DEFAULT GETUTCDATE(),
    deleted_at DATETIME NULL,
    FOREIGN KEY (coverage_type_id) REFERENCES dbo.coverage_type(id)
        ON DELETE NO ACTION
        ON UPDATE CASCADE
);

CREATE TABLE dbo.service_status (
    id INT PRIMARY KEY IDENTITY(1,1),
    description VARCHAR(100),
    created_at DATETIME NOT NULL
        CONSTRAINT DF_service_status_created_at DEFAULT GETUTCDATE(),
    updated_at DATETIME NOT NULL
        CONSTRAINT DF_service_status_updated_at DEFAULT GETUTCDATE(),
    deleted_at DATETIME NULL
);

CREATE TABLE dbo.payment_method (
    id INT PRIMARY KEY IDENTITY(1,1),
    method_name VARCHAR(50),
    created_at DATETIME NOT NULL
        CONSTRAINT DF_payment_method_created_at DEFAULT GETUTCDATE(),
    updated_at DATETIME NOT NULL
        CONSTRAINT DF_payment_method_updated_at DEFAULT GETUTCDATE(),
    deleted_at DATETIME NULL
);

CREATE TABLE dbo.cargo_type (
    id INT NOT NULL PRIMARY KEY IDENTITY(1,1),
    description CHAR(50) NOT NULL,
    created_at DATETIME NOT NULL
        CONSTRAINT DF_cargo_type_created_at DEFAULT GETUTCDATE(),
    updated_at DATETIME NOT NULL
        CONSTRAINT DF_cargo_type_updated_at DEFAULT GETUTCDATE(),
    deleted_at DATETIME NULL
);

-- =====================================================================
-- 7) SERVICES AND PAYMENTS
-- =====================================================================

CREATE TABLE dbo.cargo_service (
    id INT PRIMARY KEY IDENTITY(1,1),
    cargo_detail VARCHAR(200),
    origin VARCHAR(100),
    destination VARCHAR(100),
    date_time_scheduled DATETIME,
    agreed_price DECIMAL(12, 2) NOT NULL DEFAULT 0,
    status INT NOT NULL,
    driver_id INT NULL,
    zone_id INT NOT NULL,
    customer_id INT NOT NULL,
    cargo_type_id INT NOT NULL,
    created_at DATETIME NOT NULL
        CONSTRAINT DF_cargo_service_created_at DEFAULT GETUTCDATE(),
    updated_at DATETIME NOT NULL
        CONSTRAINT DF_cargo_service_updated_at DEFAULT GETUTCDATE(),
    deleted_at DATETIME NULL,
    FOREIGN KEY (status) REFERENCES dbo.service_status(id)
        ON DELETE NO ACTION
        ON UPDATE CASCADE,
    FOREIGN KEY (driver_id) REFERENCES dbo.driver(user_id)
        ON DELETE NO ACTION --Needs Trigger [ON DELETE SET NULL]
        ON UPDATE NO ACTION, --Needs Trigger [ON UPDATE CASCADE]
    FOREIGN KEY (zone_id) REFERENCES dbo.geographic_zone(id)
        ON DELETE NO ACTION
        ON UPDATE CASCADE,
    FOREIGN KEY (customer_id) REFERENCES dbo.customer(user_id)
        ON DELETE NO ACTION --Needs Trigger [ON DELETE CASCADE]
        ON UPDATE NO ACTION, --Needs Trigger [ON UPDATE CASCADE]
    CONSTRAINT FK_cargo_service_cargo_type
        FOREIGN KEY (cargo_type_id) REFERENCES dbo.cargo_type(id)
        ON DELETE NO ACTION
        ON UPDATE CASCADE
);

CREATE INDEX IX_cargo_service_cargo_type_id
    ON dbo.cargo_service (cargo_type_id);

CREATE TABLE dbo.payment_receipt (
    number INT PRIMARY KEY IDENTITY(1,1),
    date_time DATETIME,
    amount DECIMAL(12, 2) NOT NULL DEFAULT 0,
    payment_method INT NOT NULL,
    voucher_details VARCHAR(200) null,
    cargo_service_id INT NOT NULL,
    customer_id INT NOT NULL,
    created_at DATETIME NOT NULL
        CONSTRAINT DF_payment_receipt_created_at DEFAULT GETUTCDATE(),
    updated_at DATETIME NOT NULL
        CONSTRAINT DF_payment_receipt_updated_at DEFAULT GETUTCDATE(),
    deleted_at DATETIME NULL,
    FOREIGN KEY (payment_method) REFERENCES dbo.payment_method(id)
        ON DELETE NO ACTION
        ON UPDATE CASCADE,
    FOREIGN KEY (cargo_service_id) REFERENCES dbo.cargo_service(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    FOREIGN KEY (customer_id) REFERENCES dbo.customer(user_id)
        ON DELETE NO ACTION --Needs Trigger [ON DELETE CASCADE]
        ON UPDATE NO ACTION --Needs Trigger [ON UPDATE CASCADE]
);

-- =====================================================================
-- 8) AUDIT  (no audit columns: it IS the audit)
-- =====================================================================

-- CREATE TABLE dbo.audit_log (
--     id            INT IDENTITY(1,1) PRIMARY KEY,
--     table_name    VARCHAR(50)   NOT NULL,
--     operation     VARCHAR(10)   NOT NULL,   -- INSERT / UPDATE / DELETE
--     row_id        INT           NULL,
--     old_values    NVARCHAR(MAX) NULL,
--     new_values    NVARCHAR(MAX) NULL,
--     changed_at    DATETIME2     NOT NULL DEFAULT SYSUTCDATETIME()
-- );

CREATE TABLE dbo.audit_log (
    id              INT IDENTITY(1,1) PRIMARY KEY,
    table_name      VARCHAR(50) NOT NULL,
    operation       VARCHAR(10) NOT NULL,      -- INSERT / UPDATE / DELETE
    row_id          VARCHAR(100) NULL,
    old_values      NVARCHAR(MAX) NULL,
    new_values      NVARCHAR(MAX) NULL,

    event_type      VARCHAR(20) NOT NULL
        CONSTRAINT DF_audit_log_event_type DEFAULT ('TRIGGER'),

    action_name     VARCHAR(200) NULL,
    actor_name      VARCHAR(200) NULL,
    actor_id        INT NULL,
    ip_address      VARCHAR(45) NULL,

    result_status   VARCHAR(20) NOT NULL
        CONSTRAINT DF_audit_log_result_status DEFAULT ('OK'),

    is_critical     BIT NOT NULL
        CONSTRAINT DF_audit_log_is_critical DEFAULT (0),

    context_json    NVARCHAR(MAX) NOT NULL
        CONSTRAINT DF_audit_log_context_json DEFAULT (N'{}'),

    trigger_chain   VARCHAR(300) NULL,

    changed_at      DATETIME2 NOT NULL
        CONSTRAINT DF_audit_log_changed_at DEFAULT SYSUTCDATETIME()
);
GO

CREATE INDEX IX_audit_log_changed_at
    ON dbo.audit_log (changed_at DESC);
GO

CREATE INDEX IX_audit_log_event_actor
    ON dbo.audit_log (event_type, actor_name, changed_at DESC);
GO

-- =====================================================================
-- 9) ROUTING GRAPH (nodes / edges)
-- =====================================================================

CREATE TABLE dbo.nodes (
    id INT NOT NULL PRIMARY KEY IDENTITY(1,1),
    city_name VARCHAR(50) NOT NULL,
    state VARCHAR(100) NOT NULL,
    latitude FLOAT NOT NULL,
    longitude FLOAT NOT NULL,
    listed BIT DEFAULT 0,
    created_at DATETIME NOT NULL
        CONSTRAINT DF_nodes_created_at DEFAULT GETUTCDATE(),
    updated_at DATETIME NOT NULL
        CONSTRAINT DF_nodes_updated_at DEFAULT GETUTCDATE(),
    deleted_at DATETIME NULL
);

CREATE TABLE dbo.staff (
    user_id INT PRIMARY KEY,
    is_admin BIT not null default 0,
    node_id INT NULL,
    created_at DATETIME NOT NULL
        CONSTRAINT DF_staff_created_at DEFAULT GETUTCDATE(),
    updated_at DATETIME NOT NULL
        CONSTRAINT DF_staff_updated_at DEFAULT GETUTCDATE(),
    deleted_at DATETIME NULL,
    FOREIGN KEY (user_id) REFERENCES dbo.users(id)
        ON DELETE CASCADE,
    Foreign Key (node_id) REFERENCES dbo.nodes(id)
        ON DELETE SET NULL
        on UPDATE CASCADE
);

CREATE TABLE dbo.edges (
    origin_node INT NOT NULL,
    destination_node INT NOT NULL,
    range_km DECIMAL(12, 2) NOT NULL DEFAULT 0,
    locked_road BIT DEFAULT 0,
    gas_cost DECIMAL(12, 2) NOT NULL DEFAULT 0,
    cash_cost DECIMAL(12, 2) NOT NULL DEFAULT 0,
    time_lapse TIME NOT NULL,
    google_json NVARCHAR(MAX) NOT NULL,
    created_at DATETIME NOT NULL
        CONSTRAINT DF_edges_created_at DEFAULT GETUTCDATE(),
    updated_at DATETIME NOT NULL
        CONSTRAINT DF_edges_updated_at DEFAULT GETUTCDATE(),
    deleted_at DATETIME NULL,
    CONSTRAINT PK_edges PRIMARY KEY (origin_node, destination_node)
);
GO

