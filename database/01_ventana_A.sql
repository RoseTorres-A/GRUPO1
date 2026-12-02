-- ============================================================
-- VENTANA A · Encargado A (enc.mmf) presta la unidad al Comerciante X
-- Retiene la transacción abierta 20 segundos para que B choque con ella.
-- Ejecutar con F5 y, ANTES de que pasen 20 s, ejecutar la VENTANA B.
-- ============================================================
USE DB_EcoValeMercados
GO
SET NOCOUNT ON
EXEC sys.sp_set_session_context @key = N'clave_hmac', @value = N'clave-de-prueba-no-productiva'
EXEC sys.sp_set_session_context @key = N'rol',        @value = N'ENCARGADO'
DECLARE @m bigint = (SELECT id_mercado FROM dbo.prueba_concurrencia)
EXEC sys.sp_set_session_context @key = N'id_mercado', @value = @m
GO

DECLARE @enc bigint, @com bigint, @unidad bigint, @serial varchar(30), @lineas nvarchar(200);
SELECT @enc = enc_a, @com = com_x, @unidad = id_unidad, @serial = serial FROM dbo.prueba_concurrencia;
SET @lineas = CONCAT(N'[{"id_unidad":', @unidad, N'}]');

PRINT CONCAT('[A] Sesión ', @@SPID, ' · inicio: ', CONVERT(varchar(12), SYSDATETIME(), 114));
PRINT CONCAT('[A] Presta la unidad ', @serial, ' al Comerciante X');

BEGIN TRANSACTION;
	EXEC dbo.sp_registrar_prestamo @id_comerciante = @com, @id_usuario = @enc, @lineas = @lineas;
	PRINT '[A] Préstamo registrado. La transacción sigue abierta 20 s (bloqueos retenidos)...';
	WAITFOR DELAY '00:00:20';
COMMIT TRANSACTION;

PRINT CONCAT('[A] COMMIT: ', CONVERT(varchar(12), SYSDATETIME(), 114));
GO
