-- ============================================================
-- PRUEBA DE CONCURRENCIA · Observación 6 (páginas 141 a 150)
-- VENTANA 0: PREPARACIÓN DE DATOS
-- Ejecutar primero, con F5. Crea la tabla dbo.prueba_concurrencia con los
-- parámetros que usan las ventanas A, B y C (puede cerrarse después).
-- ============================================================
USE DB_EcoValeMercados
GO
SET NOCOUNT ON
EXEC sys.sp_set_session_context @key = N'rol', @value = N'ADMINISTRADOR'
GO

DECLARE @m bigint, @tipo_unidad bigint, @tipo_cant bigint, @n int,
        @enc_a bigint, @enc_b bigint, @com_x bigint, @com_y bigint,
        @unidad bigint, @serial varchar(30), @cod_tipo varchar(20);

SELECT @m = id_mercado FROM dbo.mercado WHERE codigo = 'MMF';

-- (1) Segundo encargado del mismo mercado
IF NOT EXISTS (SELECT 1 FROM dbo.usuario WHERE nombre_usuario = 'enc2.mmf')
	INSERT INTO dbo.usuario (id_mercado, nombre_usuario, hash_contrasena, rol)
	VALUES (@m, 'enc2.mmf', '$2b$12$abcdefghijklmnopqrstuuJ0lHq2b7m2y1x9yq3h2yZbqzC1QeKa', 'ENCARGADO');

SELECT @enc_a = id_usuario FROM dbo.usuario WHERE nombre_usuario = 'enc.mmf';
SELECT @enc_b = id_usuario FROM dbo.usuario WHERE nombre_usuario = 'enc2.mmf';

-- (2) Dos comerciantes habilitados, uno para cada encargado
IF NOT EXISTS (SELECT 1 FROM dbo.puesto WHERE id_mercado = @m AND codigo = 'P-021')
	INSERT INTO dbo.puesto (id_mercado, codigo, giro) VALUES (@m, 'P-021', 'Paltas');
IF NOT EXISTS (SELECT 1 FROM dbo.puesto WHERE id_mercado = @m AND codigo = 'P-022')
	INSERT INTO dbo.puesto (id_mercado, codigo, giro) VALUES (@m, 'P-022', 'Plátanos');

IF NOT EXISTS (SELECT 1 FROM dbo.comerciante WHERE doc_identidad = '70000021')
	INSERT INTO dbo.comerciante (id_puesto, doc_identidad, nombres, telefono, consentimiento_datos)
	SELECT id_puesto, '70000021', 'Comerciante X - Juan Pérez Rojas', '+51964100021', 1
	  FROM dbo.puesto WHERE id_mercado = @m AND codigo = 'P-021';
IF NOT EXISTS (SELECT 1 FROM dbo.comerciante WHERE doc_identidad = '70000022')
	INSERT INTO dbo.comerciante (id_puesto, doc_identidad, nombres, telefono, consentimiento_datos)
	SELECT id_puesto, '70000022', 'Comerciante Y - Lucía Quispe Ríos', '+51964100022', 1
	  FROM dbo.puesto WHERE id_mercado = @m AND codigo = 'P-022';

SELECT @com_x = id_comerciante FROM dbo.comerciante WHERE doc_identidad = '70000021';
SELECT @com_y = id_comerciante FROM dbo.comerciante WHERE doc_identidad = '70000022';

-- (3) Prueba 1 (POR_UNIDAD): una unidad nueva y DISPONIBLE en cada ejecución
SELECT @tipo_unidad = id_tipo FROM dbo.tipo_envase WHERE codigo = 'CNT-HD-60';
SELECT @n = COUNT(*) + 1 FROM dbo.envase_unidad WHERE serial LIKE 'CNT-MMF-CC-%';
SET @serial = CONCAT('CNT-MMF-CC-', RIGHT(CONCAT('000', @n), 3));
INSERT INTO dbo.envase_unidad (id_tipo, id_mercado, serial) VALUES (@tipo_unidad, @m, @serial);
SET @unidad = SCOPE_IDENTITY();

-- (4) Prueba 2 (POR_CANTIDAD): un tipo nuevo con 15 jabas disponibles
SELECT @n = COUNT(*) + 1 FROM dbo.tipo_envase WHERE codigo LIKE 'JAB-CC-%';
SET @cod_tipo = CONCAT('JAB-CC-', RIGHT(CONCAT('000', @n), 3));
INSERT INTO dbo.tipo_envase (codigo, descripcion, material, capacidad, color, modo_identificacion, vida_util_ciclos)
VALUES (@cod_tipo, 'Jaba de prueba de concurrencia', 'Polipropileno', '20 kg', 'Verde', 'POR_CANTIDAD', 60);
SET @tipo_cant = SCOPE_IDENTITY();
INSERT INTO dbo.inventario_mercado (id_mercado, id_tipo, cant_disponible) VALUES (@m, @tipo_cant, 15);

-- (5) Parámetros compartidos con las ventanas A, B y C
DROP TABLE IF EXISTS dbo.prueba_concurrencia;
CREATE TABLE dbo.prueba_concurrencia
(
	id_mercado bigint, enc_a bigint, enc_b bigint, com_x bigint, com_y bigint,
	id_unidad bigint, serial varchar(30), id_tipo_cant bigint, cod_tipo_cant varchar(20)
);
INSERT INTO dbo.prueba_concurrencia
VALUES (@m, @enc_a, @enc_b, @com_x, @com_y, @unidad, @serial, @tipo_cant, @cod_tipo);
GO

-- CAPTURA 1: estado inicial
SELECT p.serial AS unidad_en_prueba, u.estado AS estado_unidad,
       p.cod_tipo_cant AS tipo_cantidad, i.cant_disponible, i.cant_prestada
  FROM dbo.prueba_concurrencia p
  JOIN dbo.envase_unidad u      ON u.id_unidad = p.id_unidad
  JOIN dbo.inventario_mercado i ON i.id_mercado = p.id_mercado AND i.id_tipo = p.id_tipo_cant;

SELECT c.id_comerciante, c.nombres, c.estado, u.nombre_usuario AS atendido_por
  FROM dbo.prueba_concurrencia p
  JOIN dbo.comerciante c ON c.id_comerciante IN (p.com_x, p.com_y)
  JOIN dbo.usuario u     ON u.id_usuario = CASE WHEN c.id_comerciante = p.com_x THEN p.enc_a ELSE p.enc_b END;
GO
