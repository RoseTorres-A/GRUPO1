-- ============================================================
-- PRUEBA 2 (POR_CANTIDAD) · VENTANA B
-- B también quiere prestar 10 de las mismas 15 jabas.
-- Resultado esperado: espera a A y luego EV002 stock insuficiente (RF-16).
-- El inventario nunca queda negativo.
-- ============================================================
USE DB_EcoValeMercados
GO
SET NOCOUNT ON
EXEC sys.sp_set_session_context @key = N'clave_hmac', @value = N'clave-de-prueba-no-productiva'
EXEC sys.sp_set_session_context @key = N'rol',        @value = N'ENCARGADO'
DECLARE @m bigint = (SELECT id_mercado FROM dbo.prueba_concurrencia)
EXEC sys.sp_set_session_context @key = N'id_mercado', @value = @m
GO

DECLARE @enc bigint, @com bigint, @tipo bigint, @cod varchar(20), @lineas nvarchar(200),
        @t0 datetime2(3) = SYSDATETIME();
SELECT @enc = enc_b, @com = com_y, @tipo = id_tipo_cant, @cod = cod_tipo_cant FROM dbo.prueba_concurrencia;
SET @lineas = CONCAT(N'[{"id_tipo":', @tipo, N',"cantidad":10}]');

PRINT CONCAT('[B] Sesión ', @@SPID, ' · intenta prestar 10 ', @cod, ' · ', CONVERT(varchar(12), @t0, 114));
BEGIN TRY
	EXEC dbo.sp_registrar_prestamo @id_comerciante = @com, @id_usuario = @enc, @lineas = @lineas;
	PRINT '[B] ¡ATENCIÓN! Se prestó por encima del stock.';
END TRY
BEGIN CATCH
	PRINT CONCAT('[B] Esperó ', DATEDIFF(MILLISECOND, @t0, SYSDATETIME()) / 1000.0, ' s bloqueada por A');
	PRINT CONCAT('[B] Rechazo esperado -> Error ', ERROR_NUMBER(), ': ', ERROR_MESSAGE());
END CATCH
GO

-- CAPTURA 8: inventario final del tipo de prueba (15 = 5 disponibles + 10 prestadas)
EXEC sys.sp_set_session_context @key = N'rol', @value = N'ADMINISTRADOR'
SELECT p.cod_tipo_cant AS tipo, i.cant_disponible, i.cant_prestada, i.cant_revision, i.cant_baja,
       i.cant_disponible + i.cant_prestada + i.cant_revision + i.cant_baja AS total
  FROM dbo.prueba_concurrencia p
  JOIN dbo.inventario_mercado i ON i.id_mercado = p.id_mercado AND i.id_tipo = p.id_tipo_cant;
GO
