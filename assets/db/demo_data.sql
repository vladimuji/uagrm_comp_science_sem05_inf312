-- Datos de muestra para las vistas administrativas de Don Freddy Logistics.
-- Ejecutar despues de db_ddl.sql, db_dml.sql y dash_triggers.sql.
-- No insertar ni modificar datos de autenticacion/Django, nodos, aristas
-- ni catalogos cargados por db_dml.sql.

SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @identity_insert_enabled BIT = 0;

BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @seed_users TABLE (
        username NVARCHAR(150) NOT NULL PRIMARY KEY,
        first_name NVARCHAR(150) NOT NULL,
        last_name NVARCHAR(150) NOT NULL,
        email NVARCHAR(254) NOT NULL,
        ci VARCHAR(20) NOT NULL,
        is_staff BIT NOT NULL,
        is_customer BIT NOT NULL,
        is_driver BIT NOT NULL,
        is_car_owner BIT NOT NULL,
        license VARCHAR(50) NULL,
        crpva VARCHAR(50) NULL
    );

    INSERT INTO @seed_users
        (username, first_name, last_name, email, ci, is_staff,
         is_customer, is_driver, is_car_owner, license, crpva)
    VALUES
        (N'demo_roberto_suarez', N'Roberto', N'Suárez Aguilera',
         N'roberto.suarez@email.com', '4789214 SC', 0, 1, 0, 0, NULL, NULL),
        (N'demo_distribuidora_oriental', N'Distribuidora Oriental S.R.L.', N'',
         N'ventas@oriental.bo', '1029384 SC', 0, 1, 0, 0, NULL, NULL),
        (N'demo_ferreteria_central', N'Ferretería Central', N'',
         N'contacto@ferreteriacentral.com', '3891024 SC', 0, 1, 0, 0, NULL, NULL),
        (N'demo_maria_rene_pena', N'María René', N'Peña Justiniano',
         N'mrene.pena@hotmail.com', '5612349 SC', 0, 1, 0, 0, NULL, NULL),
        (N'demo_constructora_este', N'Constructora del Este S.A.', N'',
         N'logistica@constructoraeste.bo', '8912304 SC', 0, 1, 0, 0, NULL, NULL),
        (N'demo_comercial_los_pozos', N'Comercial Los Pozos', N'',
         N'pedidos@lospozos.bo', '6129845 SC', 0, 1, 0, 0, NULL, NULL),

        (N'demo_carlos_mamani', N'Carlos', N'Mamani Condori',
         N'carlos.mamani@transfreddy.bo', '4781290 SC', 0, 0, 1, 0,
         'Cat. C Profesional - 4781290', NULL),
        (N'demo_jorge_mendoza', N'Jorge', N'Mendoza Hurtado',
         N'jorge.mendoza@transfreddy.bo', '3891045 SC', 0, 0, 1, 0,
         'Cat. C Profesional - 3891045', NULL),
        (N'demo_hugo_banegas', N'Hugo', N'Banegas Justiniano',
         N'hugo.banegas@transfreddy.bo', '5123490 SC', 0, 0, 1, 0,
         'Cat. C Profesional - 5123490', NULL),
        (N'demo_alvaro_rojas', N'Álvaro', N'Rojas Villagómez',
         N'alvaro.rojas@transfreddy.bo', '6781204 SC', 0, 0, 1, 0,
         'Cat. B Particular/Carga - 6781204', NULL),
        (N'demo_nelson_vaca', N'Nelson', N'Vaca Diez',
         N'nelson.vaca@transfreddy.bo', '7129034 SC', 0, 0, 1, 0,
         'Cat. C Profesional - 7129034', NULL),

        (N'demo_freddy_rojas', N'Freddy', N'Rojas Vargas',
         N'freddy.rojas@transfreddy.bo', '3214567 SC', 1, 0, 0, 1,
         NULL, 'CRPVA-7821-SCZ'),
        (N'demo_roberto_paz', N'Roberto', N'Paz Soldán',
         N'roberto.paz@transfreddy.bo', '5412987 SC', 1, 0, 0, 0, NULL, NULL),
        (N'demo_gonzalo_albarracin', N'Gonzalo', N'Albarracín',
         N'gonzalo.cbba@transfreddy.bo', '6129840 CB', 1, 0, 0, 0, NULL, NULL),
        (N'demo_sonia_quispe', N'Sonia', N'Quispe Ticona',
         N'sonia.lpz@transfreddy.bo', '4981203 LP', 1, 0, 0, 0, NULL, NULL),
        (N'demo_javier_montero', N'Javier', N'Montero Roca',
         N'javier.montero@transfreddy.bo', '7120934 SC', 1, 0, 0, 0, NULL, NULL),

        (N'demo_efrain_choquehuanca', N'Efraín', N'Choquehuanca',
         N'efrain.choque@email.com', '4512980 SC', 0, 0, 0, 1,
         NULL, 'CRPVA-4091-SCZ'),
        (N'demo_julio_baldivieso', N'Julio César', N'Baldivieso',
         N'julio.baldi@email.com', '5891230 SC', 0, 0, 0, 1,
         NULL, 'CRPVA-9102-SCZ'),
        (N'demo_transportes_montero', N'Transportes Montero S.R.L.', N'',
         N'admin@transportesmontero.bo', '6123490 SC', 0, 0, 0, 1,
         NULL, 'CRPVA-6500-SCZ');

    IF EXISTS (
        SELECT 1
        FROM @seed_users AS s
        INNER JOIN dbo.users AS u ON u.username = s.username
        WHERE u.first_name <> s.first_name
           OR u.last_name <> s.last_name
           OR u.email <> s.email
           OR ISNULL(u.ci, '') <> s.ci
           OR u.is_staff <> s.is_staff
    )
    BEGIN
        ;THROW 51000, N'Un username de demo ya existe con datos diferentes; no se modifico ningun registro.', 1;
    END;

    IF EXISTS (
        SELECT 1
        FROM @seed_users AS s
        INNER JOIN dbo.users AS u ON u.ci = s.ci
        WHERE u.username <> s.username
    )
    BEGIN
        ;THROW 51001, N'Un CI de demo ya pertenece a otro username; revisa los datos existentes antes de continuar.', 1;
    END;

    INSERT INTO dbo.users
        (password, last_login, is_superuser, username, first_name, last_name,
         email, is_staff, is_active, date_joined, ci)
    SELECT
        N'!', NULL, 0, s.username, s.first_name, s.last_name,
        s.email, s.is_staff, 1, CONVERT(DATETIME2, '2026-11-01T00:00:00'), s.ci
    FROM @seed_users AS s
    WHERE NOT EXISTS (
        SELECT 1 FROM dbo.users AS u WHERE u.username = s.username
    );

    INSERT INTO dbo.customer (user_id, loyalty_points)
    SELECT u.id, 0
    FROM @seed_users AS s
    INNER JOIN dbo.users AS u ON u.username = s.username
    WHERE s.is_customer = 1
      AND NOT EXISTS (
          SELECT 1 FROM dbo.customer AS c WHERE c.user_id = u.id
      );

    INSERT INTO dbo.driver (user_id, license)
    SELECT u.id, s.license
    FROM @seed_users AS s
    INNER JOIN dbo.users AS u ON u.username = s.username
    WHERE s.is_driver = 1
      AND NOT EXISTS (
          SELECT 1 FROM dbo.driver AS d WHERE d.user_id = u.id
      );

    INSERT INTO dbo.car_owner (user_id, crpva)
    SELECT u.id, s.crpva
    FROM @seed_users AS s
    INNER JOIN dbo.users AS u ON u.username = s.username
    WHERE s.is_car_owner = 1
      AND NOT EXISTS (
          SELECT 1 FROM dbo.car_owner AS o WHERE o.user_id = u.id
      );

    DECLARE @seed_staff TABLE (
        username NVARCHAR(150) NOT NULL PRIMARY KEY,
        is_admin BIT NOT NULL,
        city_name VARCHAR(50) NOT NULL
    );

    INSERT INTO @seed_staff (username, is_admin, city_name)
    VALUES
        (N'demo_freddy_rojas', 1, 'Santa Cruz de la Sierra'),
        (N'demo_roberto_paz', 1, 'Santa Cruz de la Sierra'),
        (N'demo_gonzalo_albarracin', 0, 'Cochabamba'),
        (N'demo_sonia_quispe', 0, 'La Paz'),
        (N'demo_javier_montero', 0, 'Montero');

    IF EXISTS (
        SELECT 1
        FROM @seed_staff AS s
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.nodes AS n WHERE n.city_name = s.city_name
        )
    )
    BEGIN
        ;THROW 51002, N'Falta una ciudad requerida en dbo.nodes; demo_data.sql no agrega ni modifica nodos.', 1;
    END;

    INSERT INTO dbo.staff (user_id, is_admin, node_id)
    SELECT u.id, s.is_admin, n.id
    FROM @seed_staff AS s
    INNER JOIN dbo.users AS u ON u.username = s.username
    INNER JOIN dbo.nodes AS n ON n.city_name = s.city_name
    WHERE NOT EXISTS (
        SELECT 1 FROM dbo.staff AS st WHERE st.user_id = u.id
    );

    DECLARE @seed_contacts TABLE (
        username NVARCHAR(150) NOT NULL,
        contact_value VARCHAR(200) NOT NULL,
        is_address BIT NOT NULL,
        is_primary BIT NOT NULL,
        PRIMARY KEY (username, contact_value, is_address)
    );

    INSERT INTO @seed_contacts (username, contact_value, is_address, is_primary)
    VALUES
        (N'demo_roberto_suarez', '77012345', 0, 1),
        (N'demo_roberto_suarez', '3-3456789', 0, 0),
        (N'demo_roberto_suarez', 'Av. San Martín #450, Barrio Equipetrol', 1, 1),
        (N'demo_distribuidora_oriental', '76098765', 0, 1),
        (N'demo_distribuidora_oriental', 'Parque Industrial, Mz. 14, Galpón B', 1, 1),
        (N'demo_ferreteria_central', '71034567', 0, 1),
        (N'demo_ferreteria_central', '68912344', 0, 0),
        (N'demo_ferreteria_central', 'Av. Grigotá, 2do Anillo #180', 1, 1),
        (N'demo_maria_rene_pena', '70089123', 0, 1),
        (N'demo_maria_rene_pena', 'Av. Monseñor Rivero, Edif. El Prado 4B', 1, 1),
        (N'demo_constructora_este', '77345678', 0, 1),
        (N'demo_constructora_este', '3-3221144', 0, 0),
        (N'demo_constructora_este', 'Km 8 Doble Vía a La Guardia', 1, 1),
        (N'demo_comercial_los_pozos', '69011223', 0, 1),
        (N'demo_comercial_los_pozos', 'Calle Charcas esq. 6 de Agosto #310', 1, 1),

        (N'demo_carlos_mamani', '71098451', 0, 1),
        (N'demo_jorge_mendoza', '76512390', 0, 1),
        (N'demo_jorge_mendoza', '3-3445566', 0, 0),
        (N'demo_hugo_banegas', '78034512', 0, 1),
        (N'demo_alvaro_rojas', '69123450', 0, 1),
        (N'demo_nelson_vaca', '75011928', 0, 1),

        (N'demo_freddy_rojas', '77098123', 0, 1),
        (N'demo_freddy_rojas', '3-3224455', 0, 0),
        (N'demo_roberto_paz', '76044551', 0, 1),
        (N'demo_gonzalo_albarracin', '72019283', 0, 1),
        (N'demo_sonia_quispe', '71543210', 0, 1),
        (N'demo_javier_montero', '78012903', 0, 1),
        (N'demo_efrain_choquehuanca', '76012399', 0, 1),
        (N'demo_julio_baldivieso', '71345678', 0, 1),
        (N'demo_transportes_montero', '78901234', 0, 1);

    INSERT INTO dbo.users_mobiles (user_id, mobile, is_primary)
    SELECT u.id, c.contact_value, c.is_primary
    FROM @seed_contacts AS c
    INNER JOIN dbo.users AS u ON u.username = c.username
    WHERE c.is_address = 0
      AND NOT EXISTS (
          SELECT 1
          FROM dbo.users_mobiles AS m
          WHERE m.user_id = u.id AND m.mobile = c.contact_value
      );

    INSERT INTO dbo.users_addresses (user_id, address, is_primary)
    SELECT u.id, c.contact_value, c.is_primary
    FROM @seed_contacts AS c
    INNER JOIN dbo.users AS u ON u.username = c.username
    WHERE c.is_address = 1
      AND NOT EXISTS (
          SELECT 1
          FROM dbo.users_addresses AS a
          WHERE a.user_id = u.id AND a.address = c.contact_value
      );

    DECLARE @seed_cars TABLE (
        plate VARCHAR(20) NOT NULL PRIMARY KEY,
        brand VARCHAR(50) NOT NULL,
        model VARCHAR(50) NOT NULL,
        color VARCHAR(30) NOT NULL,
        capacity VARCHAR(30) NOT NULL,
        in_maintenance BIT NOT NULL,
        driver_username NVARCHAR(150) NULL,
        owner_username NVARCHAR(150) NOT NULL
    );

    INSERT INTO @seed_cars
        (plate, brand, model, color, capacity, in_maintenance,
         driver_username, owner_username)
    VALUES
        ('2345-TXZ', 'Volvo', 'F12 (2018) - Chasis rígido', 'Blanco',
         '8 Toneladas', 0, N'demo_carlos_mamani', N'demo_freddy_rojas'),
        ('1890-BBD', 'Mercedes-Benz', '1620 (2019) - Tolva metálica', 'Azul Eléctrico',
         '10 Toneladas', 0, N'demo_jorge_mendoza', N'demo_freddy_rojas'),
        ('3112-PLK', 'Isuzu', 'Forward FTR (2021) - Furgón cerrado', 'Blanco',
         '6 Toneladas', 0, N'demo_hugo_banegas', N'demo_efrain_choquehuanca'),
        ('4055-MNO', 'Nissan', 'Cóndor CM87 (2017) - Plataforma con barandas', 'Rojo',
         '4.5 Toneladas', 0, N'demo_alvaro_rojas', N'demo_efrain_choquehuanca'),
        ('5012-KLP', 'Volvo', 'FH 440 Globetrotter (2022)', 'Rojo Carmesí',
         '15 Toneladas', 1, NULL, N'demo_freddy_rojas'),
        ('2981-RTY', 'Hino', 'Dutro 300 (2020)', 'Blanco',
         '3.5 Toneladas', 0, NULL, N'demo_julio_baldivieso'),
        ('3311-MNB', 'Volvo', 'VM', 'Blanco',
         '10 Toneladas', 0, NULL, N'demo_transportes_montero'),
        ('4422-VBN', 'Mercedes-Benz', 'Axor', 'Blanco',
         '12 Toneladas', 0, NULL, N'demo_transportes_montero'),
        ('5533-ZXC', 'Scania', 'P310', 'Blanco',
         '15 Toneladas', 0, NULL, N'demo_transportes_montero');

    INSERT INTO dbo.car
        (plate, brand, model, color, capacity, in_maintenance, driver_id, car_owner_id)
    SELECT
        s.plate, s.brand, s.model, s.color, s.capacity, s.in_maintenance,
        d.user_id, o.user_id
    FROM @seed_cars AS s
    INNER JOIN dbo.users AS owner_user ON owner_user.username = s.owner_username
    INNER JOIN dbo.car_owner AS o ON o.user_id = owner_user.id
    LEFT JOIN dbo.users AS driver_user ON driver_user.username = s.driver_username
    LEFT JOIN dbo.driver AS d ON d.user_id = driver_user.id
    WHERE NOT EXISTS (
        SELECT 1 FROM dbo.car AS c WHERE c.plate = s.plate
    );

    DECLARE @seed_zones TABLE (
        zone_name VARCHAR(100) NOT NULL PRIMARY KEY,
        description VARCHAR(200) NOT NULL,
        coverage_type VARCHAR(100) NOT NULL,
        base_fare DECIMAL(12, 2) NOT NULL,
        latitude VARCHAR(50) NOT NULL,
        longitude VARCHAR(50) NOT NULL
    );

    INSERT INTO @seed_zones
        (zone_name, description, coverage_type, base_fare, latitude, longitude)
    VALUES
        ('Zona Norte / Equipetrol',
         'Comprende del 1er al 4to Anillo (Av. San Martín, Busch, Monseñor Rivero)',
         'Anillo', 250.00, '-17.7681', '-63.1902'),
        ('Parque Industrial',
         'Galpones industriales, Mz. 1 a 40, Pampa de la Isla, Av. Virgen de Cotoca',
         'Anillo', 350.00, '-17.7650', '-63.1410'),
        ('Plan 3000 / Ciudadela',
         'Rotonda del Plan 3000, El Quior, Av. Paurito hasta 8vo Anillo',
         'Anillo', 280.00, '-17.8285', '-63.1365'),
        ('Montero Metropolitano',
         'Conexión Carretera al Norte, Guabirá, Plaza Principal y área comercial',
         'Municipio Satélite', 550.00, '-17.3333', '-63.2500'),
        ('Warnes Industrial',
         'Zona Satélite Norte, Fábrica PIL, Cervecería y Planta de Cemento',
         'Municipio Satélite', 480.00, '-17.5142', '-63.1667');

    IF EXISTS (
        SELECT 1
        FROM @seed_zones AS s
        WHERE NOT EXISTS (
            SELECT 1
            FROM dbo.coverage_type AS ct
            WHERE ct.description = s.coverage_type
              AND ct.deleted_at IS NULL
        )
    )
    BEGIN
        ;THROW 51003, N'Falta un tipo de cobertura cargado por db_dml.sql; demo_data.sql no agrega catalogos.', 1;
    END;

    INSERT INTO dbo.geographic_zone
        (zone_name, description, coverage_type_id, base_fare, latitude, longitude)
    SELECT
        s.zone_name, s.description, ct.id, s.base_fare, s.latitude, s.longitude
    FROM @seed_zones AS s
    INNER JOIN dbo.coverage_type AS ct
        ON ct.description = s.coverage_type
       AND ct.deleted_at IS NULL
    WHERE NOT EXISTS (
        SELECT 1 FROM dbo.geographic_zone AS z WHERE z.zone_name = s.zone_name
    );

    DECLARE @seed_services TABLE (
        id INT NOT NULL PRIMARY KEY,
        cargo_detail VARCHAR(200) NOT NULL,
        origin VARCHAR(100) NOT NULL,
        destination VARCHAR(100) NOT NULL,
        scheduled_at DATETIME NOT NULL,
        agreed_price DECIMAL(12, 2) NOT NULL,
        status_id INT NOT NULL,
        driver_username NVARCHAR(150) NULL,
        zone_name VARCHAR(100) NOT NULL,
        customer_username NVARCHAR(150) NOT NULL,
        cargo_type VARCHAR(50) NOT NULL
    );

    INSERT INTO @seed_services
        (id, cargo_detail, origin, destination, scheduled_at, agreed_price,
         status_id, driver_username, zone_name, customer_username, cargo_type)
    VALUES
        (1019, 'Carga pesada a Warnes',
         'Santa Cruz de la Sierra', 'Warnes, Zona Satélite',
         '2026-11-18T16:30:00', 950.00, 4, N'demo_alvaro_rojas',
         'Warnes Industrial', N'demo_constructora_este', 'Flete urbano'),
        (1020, 'Tubos PVC, barras de fierro y perfiles metálicos',
         'Villa 1ro de Mayo', '2do Anillo y Av. Busch',
         '2026-11-19T15:00:00', 280.00, 4, N'demo_carlos_mamani',
         'Plan 3000 / Ciudadela', N'demo_ferreteria_central', 'Flete urbano'),
        (1021, 'Bolsas de estuco y herramientas pesadas',
         'Km 9 Doble Vía La Guardia', 'Warnes, Zona Satélite',
         '2026-11-21T14:30:00', 650.00, 1, NULL,
         'Warnes Industrial', N'demo_constructora_este', 'Flete urbano'),
        (1022, 'Traslado interurbano de muebles rústicos y cajas',
         'Santa Cruz (2do Anillo)', 'Montero (Plaza Principal)',
         '2026-11-21T07:00:00', 800.00, 2, N'demo_hugo_banegas',
         'Montero Metropolitano', N'demo_maria_rene_pena', 'Interdepartamental'),
        (1023, '40 Cajas de insumos industriales (2.5 Toneladas)',
         'Parque Industrial Mz. 14', 'Plan 3000, Av. Paurito',
         '2026-11-20T10:00:00', 520.00, 3, N'demo_jorge_mendoza',
         'Parque Industrial', N'demo_distribuidora_oriental', 'Flete urbano'),
        (1024, 'Mudanza de dpto. 3 hab. (muebles y electrodomésticos)',
         '4to Anillo y San Martín', 'Equipetrol Norte #120',
         '2026-11-20T08:30:00', 350.00, 4, N'demo_carlos_mamani',
         'Zona Norte / Equipetrol', N'demo_roberto_suarez', 'Mudanza');

    IF EXISTS (
        SELECT 1
        FROM @seed_services AS s
        LEFT JOIN dbo.cargo_service AS cs ON cs.id = s.id
        LEFT JOIN dbo.users AS cu ON cu.username = s.customer_username
        WHERE cs.id IS NOT NULL
          AND (
              cs.cargo_detail <> s.cargo_detail
              OR cs.date_time_scheduled <> s.scheduled_at
              OR cs.customer_id <> cu.id
          )
    )
    BEGIN
        ;THROW 51004, N'Un ID de servicio de muestra ya esta ocupado por otro registro; no se modifico ningun servicio.', 1;
    END;

    IF EXISTS (
        SELECT 1
        FROM @seed_services AS s
        LEFT JOIN dbo.service_status AS st ON st.id = s.status_id
        LEFT JOIN dbo.cargo_type AS ct ON ct.description = s.cargo_type
        WHERE st.id IS NULL OR ct.id IS NULL
    )
    BEGIN
        ;THROW 51005, N'Falta un estado o tipo de carga requerido por los datos de muestra.', 1;
    END;

    SET IDENTITY_INSERT dbo.cargo_service ON;
    SET @identity_insert_enabled = 1;

    INSERT INTO dbo.cargo_service
        (id, cargo_detail, origin, destination, date_time_scheduled, agreed_price,
         status, driver_id, zone_id, customer_id, cargo_type_id)
    SELECT
        s.id, s.cargo_detail, s.origin, s.destination, s.scheduled_at, s.agreed_price,
        s.status_id, d.user_id, z.id, customer_user.id, cargo_type.id
    FROM @seed_services AS s
    INNER JOIN dbo.users AS customer_user ON customer_user.username = s.customer_username
    INNER JOIN dbo.customer AS customer ON customer.user_id = customer_user.id
    INNER JOIN dbo.geographic_zone AS z ON z.zone_name = s.zone_name
    INNER JOIN dbo.cargo_type AS cargo_type ON cargo_type.description = s.cargo_type
    LEFT JOIN dbo.users AS driver_user ON driver_user.username = s.driver_username
    LEFT JOIN dbo.driver AS d ON d.user_id = driver_user.id
    WHERE NOT EXISTS (
        SELECT 1 FROM dbo.cargo_service AS cs WHERE cs.id = s.id
    );

    SET IDENTITY_INSERT dbo.cargo_service OFF;
    SET @identity_insert_enabled = 0;

    DECLARE @seed_payments TABLE (
        service_id INT NOT NULL,
        paid_at DATETIME NOT NULL,
        amount DECIMAL(12, 2) NOT NULL,
        method_name VARCHAR(50) NOT NULL,
        voucher_details VARCHAR(200) NULL,
        customer_username NVARCHAR(150) NOT NULL,
        PRIMARY KEY (service_id, paid_at, amount, method_name)
    );

    INSERT INTO @seed_payments
        (service_id, paid_at, amount, method_name, voucher_details, customer_username)
    VALUES
        (1024, '2026-11-20T09:15:00', 350.00, 'Efectivo', NULL,
         N'demo_roberto_suarez'),
        (1023, '2026-11-20T11:40:00', 520.00, 'QR', 'QR Simple',
         N'demo_distribuidora_oriental'),
        (1022, '2026-11-19T16:10:00', 400.00, 'QR', 'QR Banco',
         N'demo_maria_rene_pena'),
        (1020, '2026-11-19T15:30:00', 280.00, 'Efectivo', NULL,
         N'demo_ferreteria_central'),
        (1019, '2026-11-18T17:20:00', 950.00, 'Transferencia', 'Transferencia bancaria',
         N'demo_constructora_este');

    IF EXISTS (
        SELECT 1
        FROM @seed_payments AS s
        LEFT JOIN dbo.payment_method AS pm ON pm.method_name = s.method_name
        WHERE pm.id IS NULL
    )
    BEGIN
        ;THROW 51006, N'Falta un metodo de pago cargado por db_dml.sql; demo_data.sql no agrega metodos.', 1;
    END;

    INSERT INTO dbo.payment_receipt
        (date_time, amount, payment_method, voucher_details, cargo_service_id, customer_id)
    SELECT
        s.paid_at, s.amount, pm.id, s.voucher_details, cs.id, customer_user.id
    FROM @seed_payments AS s
    INNER JOIN dbo.payment_method AS pm ON pm.method_name = s.method_name
    INNER JOIN dbo.users AS customer_user ON customer_user.username = s.customer_username
    INNER JOIN dbo.cargo_service AS cs
        ON cs.id = s.service_id
       AND cs.customer_id = customer_user.id
    WHERE NOT EXISTS (
        SELECT 1
        FROM dbo.payment_receipt AS pr
        WHERE pr.cargo_service_id = cs.id
          AND pr.date_time = s.paid_at
          AND pr.amount = s.amount
          AND pr.payment_method = pm.id
    );

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @identity_insert_enabled = 1
        SET IDENTITY_INSERT dbo.cargo_service OFF;

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;
END CATCH;