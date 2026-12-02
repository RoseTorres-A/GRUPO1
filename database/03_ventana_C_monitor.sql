-- ============================================================
-- VENTANA C · Monitor de bloqueos
-- Ejecutar MIENTRAS la VENTANA B muestra "Executing query..."
-- (es decir, entre el inicio de B y el COMMIT de A).
-- ============================================================
USE DB_EcoValeMercados
GO

-- CAPTURA 3: la sesión de B espera a la sesión de A
SELECT r.session_id           AS sesion_en_espera,
       r.blocking_session_id  AS bloqueada_por,
       r.wait_type            AS tipo_espera,
       r.wait_time / 1000.0   AS segundos_esperando,
       r.wait_resource        AS recurso,
       SUBSTRING(t.text, 1, 80) AS sentencia
  FROM sys.dm_exec_requests r
 CROSS APPLY sys.dm_exec_sql_text(r.sql_handle) t
 WHERE r.blocking_session_id <> 0;

-- CAPTURA 4: bloqueos retenidos (GRANT) y solicitados (WAIT) por ambas sesiones
SELECT l.request_session_id AS sesion,
       l.resource_type      AS tipo_recurso,
       CASE WHEN l.resource_type = 'OBJECT' THEN OBJECT_NAME(l.resource_associated_entity_id)
            ELSE OBJECT_NAME(p.object_id) END AS objeto,
       l.request_mode       AS modo,
       l.request_status     AS estado
  FROM sys.dm_tran_locks l
  LEFT JOIN sys.partitions p ON p.hobt_id = l.resource_associated_entity_id
 WHERE l.resource_database_id = DB_ID()
   AND l.resource_type IN ('OBJECT', 'PAGE', 'KEY', 'RID')
   AND l.request_session_id IN (SELECT session_id          FROM sys.dm_exec_requests WHERE blocking_session_id <> 0
                                UNION
                                SELECT blocking_session_id FROM sys.dm_exec_requests WHERE blocking_session_id <> 0)
 ORDER BY l.request_status DESC, l.request_session_id, objeto;
GO
