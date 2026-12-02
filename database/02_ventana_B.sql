-- ============================================================
-- VENTANA B · Encargado B (enc2.mmf) intenta prestar LA MISMA unidad
-- al Comerciante Y mientras la transacción de A sigue abierta.
-- Resultado esperado: espera hasta el COMMIT de A y luego EV003 (RN-06).
-- ============================================================
USE DB_EcoValeMercados
GO
SET NOCOUNT ON
EXEC sys.sp_set_session_context @key = N'clave_hmac', @value = N'clave-de-prueba-no-productiva'
EXEC sys.sp_set_session_context @key = N'rol',        @value = N'ENCARGADO'
DECLARE @m bigint = (SELECT id_mercado FROM dbo.prueba_concurrencia)
EXEC sys.sp_set_session_context @key = N'id_mercado', @value = @m
GO

DECLARE @enc bigint, @com bigint, @unidad bigint, @serial varchar(30), @lineas nvarchar(200),
        @t0 datetime2(3) = SYSDATETIME();
SELECT @enc = enc_b, @com = com_y, @unidad = id_unidad, @serial = serial FROM dbo.prueba_concurrencia;
SET @lineas = CONCAT(N'[{"id_unidad":', @unidad, N'}]');

PRINT CONCAT('[B] Sesión ', @@SPID, ' · inicio: ', CONVERT(varchar(12), @t0, 114));
PRINT CONCAT('[B] Intenta prestar la misma unidad ', @serial, ' al Comerciante Y');

BEGIN TRY
	EXEC dbo.sp_registrar_prestamo @id_comerciante = @com, @id_usuario = @enc, @lineas = @lineas;
	PRINT '[B] ¡ATENCIÓN! El préstamo se registró: la prueba NO superó el control.';
END TRY
BEGIN CATCH
	PRINT CONCAT('[B] Esperó ', DATEDIFF(MILLISECOND, @t0, SYSDATETIME()) / 1000.0,
	             ' s bloqueada por la sesión de A');
	PRINT CONCAT('[B] Rechazo esperado -> Error ', ERROR_NUMBER(), ': ', ERROR_MESSAGE());
	PRINT CONCAT('[B] Transacciones abiertas tras el ROLLBACK: ', @@TRANCOUNT);
END CATCH
GO
