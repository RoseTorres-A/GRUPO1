-- ============================================================
-- VERIFICACIÓN FINAL (ejecutar en la VENTANA 0 o en la C, al terminar A y B)
-- ============================================================
USE DB_EcoValeMercados
GO
SET NOCOUNT ON
EXEC sys.sp_set_session_context @key = N'rol', @value = N'ADMINISTRADOR'
GO

-- CAPTURA 6: la unidad figura en un solo vale con saldo (no hay doble registro)
SELECT u.serial, u.estado AS estado_unidad, v.folio, v.estado AS estado_vale,
       c.nombres AS comerciante, us.nombre_usuario AS emitido_por
  FROM dbo.prueba_concurrencia p
  JOIN dbo.envase_unidad u ON u.id_unidad = p.id_unidad
  JOIN dbo.detalle_vale d  ON d.id_unidad = u.id_unidad
  JOIN dbo.vale v          ON v.id_vale = d.id_vale
  JOIN dbo.comerciante c   ON c.id_comerciante = v.id_comerciante
  JOIN dbo.usuario us      ON us.id_usuario = v.id_usuario_emisor;

SELECT COUNT(*) AS vales_con_la_unidad      -- debe ser 1
  FROM dbo.detalle_vale d
  JOIN dbo.prueba_concurrencia p ON d.id_unidad = p.id_unidad;
GO

-- CAPTURA 7: tercera barrera. Se intenta insertar directamente (sin el
-- procedimiento) una segunda línea con saldo para la misma unidad.
-- El índice único ux_detalle_unidad_pendiente de la vista indexada
-- v_unidad_con_saldo debe rechazarla (error 2601).
DECLARE @vale bigint, @tipo bigint, @unidad bigint;
SELECT @unidad = p.id_unidad, @tipo = u.id_tipo
  FROM dbo.prueba_concurrencia p JOIN dbo.envase_unidad u ON u.id_unidad = p.id_unidad;
SELECT TOP (1) @vale = d.id_vale FROM dbo.detalle_vale d WHERE d.id_unidad = @unidad;

BEGIN TRY
	BEGIN TRANSACTION;
	INSERT INTO dbo.detalle_vale (id_vale, id_tipo, id_unidad, cantidad)
	VALUES (@vale, @tipo, @unidad, 1);
	PRINT '¡ATENCIÓN! Se insertó la línea duplicada: revisar la vista indexada.';
	ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
	IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
	PRINT CONCAT('Rechazo esperado -> Error ', ERROR_NUMBER(), ': ', ERROR_MESSAGE());
END CATCH
GO
