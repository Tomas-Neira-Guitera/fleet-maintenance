-- Datos para grabar el video de demo (guion en fleet-maintenance-ia, docs/video/GUION.md).
--
-- Se corre DESPUÉS de seed-demo.sql, con el backend apagado:
--   psql -U postgres -d TIP -v ON_ERROR_STOP=1 -f docs/db/seed-demo.sql
--   psql -U postgres -d TIP -v ON_ERROR_STOP=1 -f docs/db/seed-video.sql
-- Para repetir una toma desde cero se corren los dos otra vez, en ese orden.
--
-- Deja la app en el punto de partida de la historia del video:
--   * Carlos Gómez (chofer) sin viaje abierto, para que pueda hacer el pre-viaje del Volvo AF638RB;
--   * Javier Romero (técnico) sin órdenes abiertas, para que en "Mis órdenes" aparezca solo la del video;
--   * campanitas limpias: sin avisos para choferes y técnicos, y los del admin marcados como leídos;
--   * los vencimientos de mantenimiento ya avisados, para que el aviso del defecto sea el primero.
-- No agrega nada nuevo: el resto (vehículos, historial, gastos, calendario de la semana) es el de seed-demo.sql.

begin;

do $$
begin
  if not exists (select 1 from vehicles where plate = 'AF638RB')
     or not exists (select 1 from users where username = 'nicolas.benitez') then
    raise exception 'Faltan los datos de demo: corré seed-demo.sql antes que este archivo.';
  end if;
end $$;

-- 1. Carlos sin viaje abierto: el viaje en curso del Scania AE215KT pasa a Diego Sosa, que no tiene ninguno.
--    Primero las inspecciones de ese viaje, mientras todavía figura abierto por Carlos.
update inspections i
   set driver_id = d.id, driver_name = d.username
  from users d, trips t
 where d.username = 'diego.sosa'
   and i.trip_id = t.id and t.status = 'OPEN' and t.opened_by_name = 'carlos.gomez'
   and i.driver_name = 'carlos.gomez';

update trips t
   set opened_by_id = d.id, opened_by_name = d.username
  from users d
 where d.username = 'diego.sosa'
   and t.status = 'OPEN' and t.opened_by_name = 'carlos.gomez';

-- 2. Javier sin órdenes abiertas: las suyas (Actros y Constellation) pasan a Nicolás Benítez.
update work_orders
   set technician_id = (select id from users where username = 'nicolas.benitez')
 where technician_id = (select id from users where username = 'javier.romero')
   and status in ('ASIGNADA', 'EN_PROCESO', 'EN_ESPERA');

-- 3. Campanitas: sin avisos para choferes y técnicos (también los que quedaron de pruebas anteriores, porque
--    seed-demo.sql recrea los usuarios con los mismos ids), y los del admin leídos, así el aviso del video es
--    el único sin leer.
delete from notifications
 where recipient_id <> (select id from users where username = 'admin');

-- Del admin quedan solo los avisos que siembra seed-demo.sql: los de pruebas anteriores no se borran solos (por
-- ejemplo, uno de "cerró el viaje con 100.000 km") y se verían en la campanita.
delete from notifications
 where recipient_id = (select id from users where username = 'admin')
   and type not in ('FUEL_CONSUMPTION_ANOMALY', 'TIRE_PROBLEM_REPORTED');

update notifications set read_at = now() where read_at is null;

-- 4. Avisos de vencimiento ya dados: sin esto, el km del pre-viaje del Volvo dispara un "Mantenimiento por vencer"
--    (su engrase vence en unos días) que le gana el primer lugar al aviso del defecto en la campanita del admin.
--    Se marca como ya avisado el ciclo actual de cada plan, igual que lo haría el backend (MaintenanceAlertService).
insert into maintenance_alert_log (id, assignment_id, stage, cycle_key, sent_at)
select gen_random_uuid(), a.id, s.stage,
       'd:' || coalesce(a.next_due_date::text, '-') || '|k:' || coalesce(a.next_due_km::text, '-'), now()
  from vehicle_maintenance_assignments a
 cross join (values ('DUE_SOON'), ('OVERDUE')) as s(stage)
 where a.active
on conflict do nothing;

-- 5. Controles: si algo de esto falla, el video no arranca donde dice el guion.
do $$
begin
  if exists (select 1 from trips where status = 'OPEN' and opened_by_name = 'carlos.gomez') then
    raise exception 'Carlos sigue con un viaje abierto.';
  end if;
  if exists (select 1 from trips t join vehicles v on v.id = t.vehicle_id
              where v.plate = 'AF638RB' and t.status = 'OPEN') then
    raise exception 'El Volvo AF638RB está en viaje.';
  end if;
  if exists (select 1 from vehicles where plate = 'AF638RB' and unavailable_since is not null) then
    raise exception 'El Volvo AF638RB figura no disponible.';
  end if;
  if exists (select 1 from work_orders w join users u on u.id = w.technician_id
              where u.username = 'javier.romero' and w.status in ('ASIGNADA', 'EN_PROCESO', 'EN_ESPERA')) then
    raise exception 'Javier sigue con órdenes abiertas.';
  end if;
end $$;

commit;

select 'listo para grabar' as estado,
       (select count(*) from trips where status = 'OPEN') as viajes_abiertos,
       (select count(*) from work_orders where status in ('ASIGNADA', 'EN_PROCESO', 'EN_ESPERA')) as ordenes_abiertas,
       (select count(*) from notifications where read_at is null) as avisos_sin_leer;
