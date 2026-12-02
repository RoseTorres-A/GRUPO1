-- ============================================================
-- PRUEBA 2 (POR_CANTIDAD) · VENTANA A
-- Hay 15 jabas disponibles. A presta 10 al Comerciante X y retiene 20 s.
-- Ejecutar con F5 y, antes de 20 s, ejecutar 06_ventana_B_cantidad.sql.
-- ============================================================
USE DB_EcoValeMercados
GO
SET NOCOUNT ON
EXEC sys.sp_set_session_context @key = N'clave_hmac', @value = N'clave-de-prueba-no-productiva'
EXEC sys.sp_set_session_context @key = N'rol',        @value = N'ENCARGADO'
DECLARE @m bigint = (SELECT id_mercado FROM dbo.prueba_concurrencia)
EXEC sys.sp_set_session_context @key = N'id_mercado', @value = @m
GO

DECLARE @enc bigint, @com bigint, @tipo bigint, @cod varchar(20), @lineas nvarchar(200);
SELECT @enc = enc_a, @com = com_x, @tipo = id_tipo_cant, @cod = cod_tipo_cant FROM dbo.prueba_concurrencia;
SET @lineas = CONCAT(N'[{"id_tipo":', @tipo, N',"cantidad":10}]');

PRINT CONCAT('[A] Sesión ', @@SPID, ' · presta 10 ', @cod, ' (disponibles: 15) · ', CONVERT(varchar(12), SYSDATETIME(), 114));
BEGIN TRANSACTION;
	EXEC dbo.sp_registrar_prestamo @id_comerciante = @com, @id_usuario = @enc, @lineas = @lineas;
	PRINT '[A] Préstamo registrado. Transacción abierta 20 s...';
	WAITFOR DELAY '00:00:20';
COMMIT TRANSACTION;
PRINT CONCAT('[A] COMMIT: ', CONVERT(varchar(12), SYSDATETIME(), 114));
GO
