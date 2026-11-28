# fleet-maintenance

[![CI](https://github.com/Tomas-Neira-Guitera/fleet-maintenance/actions/workflows/ci.yml/badge.svg?branch=develop)](https://github.com/Tomas-Neira-Guitera/fleet-maintenance/actions/workflows/ci.yml)

Backend del proyecto **Fleet Maintenance** — mantenimiento preventivo e inspecciones de flota.

## Stack

- Java 21
- Gradle (Kotlin DSL)
- Spring Boot 3.3.x (Spring MVC + Spring Data JPA) — reemplaza el `com.sun.net.httpserver.HttpServer` y el JDBC plano usados antes
- PostgreSQL (`spring-boot-starter-data-jpa` + driver JDBC; `ddl-auto: update`, sin herramienta de migraciones todavía — ver "Próximos pasos")

## Requisitos previos

- JDK 21+
- PostgreSQL corriendo localmente, con una base de datos llamada `TIP`

## Levantar el proyecto

```bash
./gradlew bootRun
```

El servidor queda disponible en `http://localhost:8080`.

## Configuración

La configuración vive en `src/main/resources/application.yml` (valores por defecto:
`localhost:5432/TIP`, usuario `postgres`, sin password). Para no editar ese archivo con
tus credenciales locales, copiá el ejemplo a `application-local.yml` (gitignored, mismo
directorio) y completá ahí lo que necesites — reemplaza al viejo patrón
`db.properties` / `db.properties.example`:

```bash
cp src/main/resources/application-local.yml.example src/main/resources/application-local.yml
```

```yaml
spring:
  datasource:
    username: postgres
    password: tu_password
```

> `application-local.yml` está en `.gitignore` — nunca se sube al repo.

## Base de datos

Todavía no hay herramienta de migraciones (ver `docs/STATE.md`). El schema se
aplica a mano con `psql`:

```bash
psql -U postgres -d TIP -f sql/schema.sql
```

## Scripts

- `./gradlew bootRun` — levanta el servidor
- `./gradlew build` — compila, corre tests, verifica el coverage mínimo y empaqueta
- `./gradlew test` — corre los tests y genera el reporte de coverage
- `./gradlew compileJava` — solo compila

## Tests y CI

Los tests no necesitan Postgres: son unitarios (services, validadores, entidades, con los
repositorios mockeados) y de capa web con `@WebMvcTest` (controllers + manejo de errores,
con el service mockeado). Cada test protege una regla concreta y su nombre dice cuál, por
ejemplo `unPreTripConElViajeYaAbiertoSeRechazaSinGuardarNada`.

| Qué | Dónde | Qué comprueba |
|---|---|---|
| Services | `src/test/.../service/` | Reglas de negocio de cada dominio: inspecciones, mantenimiento preventivo, calendario, órdenes de trabajo, flota, usuarios |
| Controllers | `src/test/.../controller/` | Que la API cumpla `docs/api/openapi.yaml`: rutas, códigos HTTP, forma del JSON y formato de error (`{error, message, details}`) |
| Modelo | `src/test/.../entity/` | Lógica de las entidades y que los enums viajen con los textos del contrato |
| Fotos | `src/test/.../storage/` | Guardado en disco (directorio temporal real) y que el id de la URL no salga del directorio |

**Coverage:** JaCoCo, con un mínimo de **85% de líneas** (`build.gradle.kts`). Si baja de
ahí, `./gradlew build` falla. El reporte queda en `build/reports/jacoco/test/html/index.html`.
Solo se excluye la clase de arranque (`FleetGuardApplication`).

**CI** (`.github/workflows/ci.yml`): en cada push y cada PR hacia `develop` y `main`, GitHub
Actions corre `./gradlew build` con JDK 21. Un test roto o un coverage por debajo del mínimo
dejan el check en rojo. En cada corrida se puede descargar el reporte de tests y de coverage
("reportes-backend") desde la pestaña Actions.

## Endpoints

Implementados para CAM-11 (inspecciones DVIR del chofer) — contrato completo en
`docs/api/openapi.yaml` y `docs/api/CAM-11-dvir-contract.md`:

- `GET /api/vehicles` — lista de vehículos con estado (disponible/en viaje).
- `POST /api/photos` — sube la foto de un defecto (multipart), devuelve `photoUrl`.
- `GET /api/photos/{id}` — sirve la foto subida (implementación local, ver más abajo).
- `POST /api/inspections/{vehicleId}` — envía una inspección pre-trip o post-trip.
- `GET /api/defects` — lista de defectos reportados, para mantenimiento (CAM-13).

Implementados para CAM-40 (mantenimiento preventivo y estado de flota del dashboard de
admin) — contrato completo en `docs/api/CAM-40-fleet-status-contract.md`:

- `GET /api/vehicles?view=fleet-status` — fila por vehículo (estado, health score,
  próximo mantenimiento) para el componente de flota.
- `GET/POST /api/maintenance-plans`, `PATCH/DELETE /api/maintenance-plans/{id}` —
  catálogo de planes de mantenimiento.
- `GET/POST /api/vehicles/{vehicleId}/maintenance-assignments`,
  `PATCH/DELETE .../{assignmentId}` — asignación de un plan a un vehículo puntual.
- `GET/POST .../maintenance-assignments/{assignmentId}/completions` — historial de
  veces que se hizo un mantenimiento.
- `PATCH /api/vehicles/{id}/odometer` — carga de kilometraje (feature 5.5).

Gastos y usuarios:

- `GET /api/expenses` — gastos de mantenimiento de toda la flota (CAM-52), ver
  `docs/api/CAM-52-expenses-contract.md`.
- `GET/POST /api/users`, `PATCH /api/users/{id}`, `GET /api/users/stats` — gestión de
  usuarios y actividad por usuario (CAM-23, CAM-91), ver `docs/api/CAM-23-users-contract.md`.

Autenticación: `POST /api/auth/login` devuelve un JWT. Hoy lo exigen `/api/users` y
`/api/expenses` (rol ADMIN) y `POST /api/inspections/{vehicleId}` (rol CHOFER: el chofer
de la inspección es el del token, CAM-85). El resto de la API todavía no lo valida (CAM-73).

> `GET /api/health` de la implementación anterior (HttpServer plano) no tiene todavía
> un equivalente en Spring Boot. Ver `docs/STATE.md` — queda pendiente evaluar Spring
> Actuator (`/actuator/health`) como reemplazo.

## Estructura

Organización package-by-layer (capas técnicas), con un par de paquetes propios
para lo que no encaja en una capa:

```
src/main/java/org/fleetguard/
├── FleetGuardApplication.java   # entry point Spring Boot
├── controller/                  # @RestController: bind/validación HTTP, delegan a service/
├── service/                     # lógica de negocio (casos de uso) -- incluye InspectionValidator
├── repository/                  # interfaces Spring Data JpaRepository
├── entity/                      # entidades @Entity + enums que las acompañan
│   └── checklist/               # catálogo server-side del checklist (espejo de checklistDefinitions.ts)
├── dto/                         # DTOs de request/response que matchean openapi.yaml, + ApiError/ValidationError
├── mapper/                      # entidad <-> DTO
├── exception/                   # excepciones de dominio + @RestControllerAdvice uniforme (404/409/422/...)
├── storage/                     # PhotoStorage (interfaz) + implementación local -- infraestructura, no repo JPA
└── auth/                        # JwtAuthInterceptor (valida el JWT y el rol por ruta) + AuthenticatedUser -- transversal, no una capa
```

Los paths reales de la API (`/api/vehicles`, `/api/photos`, `/api/inspections/{vehicleId}`)
no cambian: el prefijo `/api` ya no se repite en cada `@RequestMapping` de cada
controller, sino que se centraliza una sola vez en `server.servlet.context-path`
(ver `application.yml`).

## Decisiones e implementación (a tener en cuenta)

- **Fotos**: se guardan en el filesystem local (`./uploads/photos`, configurable por
  `fleetguard.photos.storage-dir`) y se sirven por `GET /api/photos/{id}`. No hay storage
  en la nube configurado en este repo; cambiarlo a algo tipo S3 debería ser solo swapear
  la implementación de `storage.PhotoStorage`, sin tocar el resto de la app.
- **Identidad del chofer**: sale del JWT (CAM-85). `auth.JwtAuthInterceptor` valida el
  token y el rol en las rutas registradas en `config/WebConfig`, y deja al usuario en el
  request (`AuthenticatedUser`). Inspecciones y viajes guardan su id; el nombre que se
  muestra se resuelve al momento (`service/UserNameService`).
- **Esquema de datos**: `spring.jpa.hibernate.ddl-auto: update` — suficiente para este
  MVP en movimiento rápido. Agregar Flyway/Liquibase es un buen próximo paso, pero
  queda fuera de este alcance.

## Próximos pasos (fuera de este alcance)

- Validar el JWT en el resto de la API (CAM-73).
- Gestión de defectos/órdenes de trabajo más allá del listado (`GET /api/defects` ya
  está implementado, ver `entity/Defect.java`).
- Herramienta de migraciones (Flyway/Liquibase) en vez de `ddl-auto: update`.
- Resto del CRUD de `/api/vehicles` (alta, baja, edición, ficha completa) — historia de
  gestión de flota.
- Checklist configurable por accesorios del vehículo (faja/traca/grúa/rampa) — se sacó
  de esta historia, ver `docs/api/CAM-11-dvir-contract.md`.
