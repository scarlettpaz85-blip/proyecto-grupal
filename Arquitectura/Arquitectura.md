
# Diagrama de arquitectura — Peluditos Pet Chile

> Versión: **Entrega 4 (final)**. Se conservan los dos procesos de negocio y la configuración externa; el entorno de destino quedó **desplegado en Microsoft Azure** el 28-11-2026 (sección 2 y sección 4.4).
> Fuente editable: los bloques Mermaid de este archivo. Imágenes: [`modelo-arquitectura.png`](modelo-arquitectura.png) (componentes) y [`modelo-despliegue.png`](modelo-despliegue.png) (entornos).

## 1. Componentes y comunicaciones

```mermaid
flowchart TB
    U["Emprendedora<br/>(navegador)"]

    UI["Interfaz propia<br/>Proyecto-UI · React + TypeScript + Vite<br/>Config: VITE_FLOWABLE_TARGET, VITE_WS_TARGET"]

    subgraph MOTOR["Motor de procesos"]
    F["Flowable OSS 7.2<br/>Tomcat 10 + flowable-rest<br/>Proceso 1: peluditosLead<br/>Proceso 2: peluditosOportunidad"]
    DBF[("PostgreSQL<br/>BD del motor: flowable")]
    end

    W["External worker<br/>Proyecto-Worker · Java 21<br/>Config: FLOWABLE_URL, WS_URL,<br/>FLOWABLE_USER / FLOWABLE_PASSWORD"]

    subgraph NEGOCIO["Servicios de negocio"]
    S["Web service REST<br/>Proyecto-WS · Java 21 + Jersey<br/>Config: PELUDITOS_WS_PORT, PELUDITOS_DB_*"]
    DBN[("SQL Server 2017<br/>BD de negocio: DB_PeluditosPetChile<br/>Leads · Clientes · Mascotas ·<br/>FechasRelevantes · OportunidadesComerciales")]
    end

    U --> UI
    UI -->|"REST /flowable-rest: iniciar procesos,<br/>bandeja, completar tareas"| F
    UI -->|"REST /api: consultar leads,<br/>fechas y oportunidades"| S
    W <-->|"external-job-api: adquirir y completar trabajos<br/>P1: peluditos-lead-topic, peluditos-cierre-topic<br/>P2: peluditos-oportunidades-topic,<br/>peluditos-resultado-oportunidad-topic"| F
    W -->|"REST /api: leads, cierre,<br/>generar oportunidades, resultado"| S
    F -->|"JDBC"| DBF
    S -->|"JDBC"| DBN

    classDef actor fill:#e8eef5,stroke:#2f5d8a,color:#12263a;
    classDef comp fill:#d4edda,stroke:#2e7d32,color:#1b3d1f;
    class U actor;
    class UI,F,W,S,DBF,DBN comp;
```

**Cómo leerlo:** la emprendedora solo usa la **interfaz**. Las tareas de personas (registrar, hacer seguimiento, contactar clientes, gestionar pedidos) se completan en la interfaz. Las tareas automáticas las hace el **worker**, que llama al **web service**. Cada componente lee sus direcciones, puertos y credenciales desde **variables de entorno**, no desde el código.

### Qué cambió respecto de la Entrega 2

| Cambio | Componentes afectados | Estado al 17-11 |
|---|---|---|
| Proceso 2 – Oportunidades comerciales (`peluditosOportunidad`) | BPMN, Flowable, worker (2 tópicos nuevos), WS (4 endpoints nuevos), interfaz | BPMN listo; resto en desarrollo |
| Proceso 1 v3: tarea "Registrar motivo de no compra" | BPMN, interfaz | BPMN listo; interfaz en desarrollo |
| Lead convertido → registrado como cliente (une los dos procesos) | WS | En desarrollo |
| Configuración externa (variables de entorno + `.env.example`) | Interfaz, WS (worker ya lo tenía) | En desarrollo |

> Esta tabla se actualiza después de la prueba de punta a punta del sábado 21-11.

## 2. Entornos: desarrollo y destino

```mermaid
flowchart TB
    subgraph DEST["Entorno de destino – desplegado en Azure (Entrega 4)"]
    direction TB
    E["Emprendedora<br/>(navegador, desde cualquier equipo)"]
    subgraph SRV["VM Windows Server 2022 · Azure Brazil South · D2s v4<br/>IP pública 191.232.199.141 · reglas de entrada: 3000 (interfaz), 3389 (RDP)"]
    direction TB
    p0["Interfaz compilada (npm run build)<br/>servida con vite preview · :3000<br/>proxy: /flowable-rest → :8080 · /api → :8081"]
    p2["Tomcat 10.1 + Flowable OSS 7.2 · :8080"]
    p6[("PostgreSQL · :5432<br/>flowable_db")]
    p3["External worker"]
    p4["Web service · :8081"]
    p5[("SQL Server 2022 Express · :1433<br/>DB_PeluditosPetChile")]
    p0 --> p2
    p0 --> p4
    p2 --> p6
    p3 --> p2
    p3 --> p4
    p4 --> p5
    end
    E -->|"http://191.232.199.141:3000"| p0
    end

    subgraph DEV["Entorno de desarrollo (Entregas 2 y 3)"]
    direction TB
    subgraph PC1["PC 1 – Scarlett"]
    direction TB
    d1["Interfaz · :3000<br/>(servidor de desarrollo Vite)"]
    d2["Flowable OSS · :8080<br/>+ PostgreSQL"]
    d3["External worker"]
    end
    subgraph PC2["PC 2 – Jennifer"]
    direction TB
    d4["Web service · :8081"]
    d5[("SQL Server · :1433")]
    end
    d3 -->|"Red privada Tailscale<br/>WS_URL = IP Tailscale del PC 2"| d4
    end

    classDef dev fill:#fff3cd,stroke:#b8860b,color:#4d3800;
    classDef dst fill:#d4edda,stroke:#2e7d32,color:#1b3d1f;
    classDef actor fill:#e8eef5,stroke:#2f5d8a,color:#12263a;
    class d1,d2,d3,d4,d5 dev;
    class p0,p2,p3,p4,p5,p6 dst;
    class E actor;
```

| Parámetro | Desarrollo (Entregas 2 y 3) | Destino (Azure, Entrega 4) |
|---|---|---|
| `FLOWABLE_URL` (worker) | `http://localhost:8080/flowable-rest` | `http://127.0.0.1:8080/flowable-rest` |
| `WS_URL` (worker) | `http://<IP Tailscale PC 2>:8081/api` | `http://127.0.0.1:8081/api` |
| `VITE_FLOWABLE_TARGET` / `VITE_WS_TARGET` (interfaz) | `http://localhost:8080` / `http://<IP Tailscale PC 2>:8081` | `http://localhost:8080` / `http://localhost:8081` |
| `VITE_UI_PUBLIC_ORIGIN` (interfaz) | `http://localhost:3000` | `http://191.232.199.141:3000` |
| `PELUDITOS_DB_HOST` / `PELUDITOS_DB_PORT` (WS) | `localhost` / `1433` (1435 en el PC de Jennifer) | `localhost` / `1433` |
| Credenciales (`FLOWABLE_PASSWORD`, `VITE_FLOWABLE_PASSWORD`, `PELUDITOS_DB_PASSWORD`) | `.env` locales de cada integrante | `.env` del servidor; nunca en el repositorio |

**Lo que cambia de un entorno a otro son solo valores de configuración, no el código.** En el despliegue se comprobó: el WS pasó del puerto 1435 al 1433 y la interfaz pasó a mostrar la IP pública cambiando solo los `.env`.

**Decisión de la Entrega 4 sobre el *proxy*:** en la Entrega 3 se propuso un proxy web (Nginx) delante de todo. En el despliegue se optó por compilar la interfaz y servirla con `vite preview`, que reutiliza el mismo *proxy* configurado en `vite.config.ts`. Así no se agregó otra pieza de software y solo el puerto 3000 queda abierto. El paso a Nginx o IIS con HTTPS queda como mejora ([`Docs/Limitaciones.md`](../Docs/Limitaciones.md), L2).

## 3. Componentes

| Componente | Responsabilidad | Tecnología | Responsable |
|---|---|---|---|
| Interfaz propia | Registrar leads, iniciar campañas, bandeja de tareas de ambos procesos, consultar estados | TypeScript + React + Vite | Eunices Belén Trujillo |
| Flowable OSS | Ejecutar `peluditosLead` y `peluditosOportunidad` y gestionar sus tareas | Flowable 7.2 + Tomcat 10 | Scarlett Paz Araya |
| BD del motor | Persistencia del motor de procesos | PostgreSQL (base `flowable`) | Scarlett Paz Araya |
| External worker | Atender los 4 tópicos: llamar al web service y completar el trabajo | Java 21 | Scarlett Paz Araya |
| Web service | Operaciones de negocio: leads, cierre, clientes, fechas relevantes y oportunidades | Java 21 + Jakarta REST (Jersey) + mssql-jdbc | Jennifer Igor España |
| BD de negocio | Leads, seguimientos, clientes, mascotas, fechas relevantes y oportunidades | Microsoft SQL Server 2017 en desarrollo; SQL Server 2022 Express en el servidor (`DB_PeluditosPetChile`) | Jennifer Igor España |

**Quién es dueño de cada dato** (para evitar inconsistencias):
- **Flowable** guarda el estado de cada proceso y de sus tareas (qué falta por hacer).
- **SQL Server** guarda los datos del negocio (leads, clientes, oportunidades y sus resultados). Es la fuente oficial para consultar historiales.
- El vínculo entre ambos es el `process_instance_id`, que el worker envía al WS y que queda guardado en `Leads` y `OportunidadesComerciales`.

Detalle de variables, tópicos y contratos REST en [`ACUERDOS-INTEGRACION.md`](../ACUERDOS-INTEGRACION.md).

## Historial

| Entrega | Arquitectura |
|---|---|
| Entrega 1 | Flowable Cloud (Iplacex) + external worker + web service en memoria. La integración de punta a punta quedó pendiente por la falla del Sandbox y la caída de la plataforma (incidente de seguridad informado por el profesor). |
| Entrega 2 | Migración a Flowable OSS local con PostgreSQL (motor), interfaz propia y base de datos de negocio en SQL Server 2017. Prueba de punta a punta exitosa el 07-11-2026, con los dos caminos del proceso. Componentes repartidos en dos PCs unidos por Tailscale. |
| Entrega 3 | Segundo proceso (oportunidades comerciales), tarea de motivo de no compra, configuración externa por variables de entorno y diagrama de despliegue (desarrollo vs. destino). |
| Entrega 4 | Despliegue de los seis componentes en una VM de Azure, interfaz compilada para producción, `.env` en los cuatro componentes (sin contraseñas en el código) y persistencia verificada después de reiniciar el servidor. |

---

## Actualización de arquitectura – Entrega 4

Esta sección complementa la arquitectura documentada en las entregas anteriores. Se conserva la estructura original y se incorporan las verificaciones y decisiones correspondientes a la integración de plataformas.

### 4.1. Puertos del entorno de desarrollo

Se registran los siguientes valores confirmados para el entorno de desarrollo de Jennifer:

| Componente | Puerto | Observación |
|---|---:|---|
| Web Service Java | `8081` | Puerto utilizado por el servicio REST |
| SQL Server | `1435` | Puerto utilizado actualmente por SQL Server en el entorno local |

**Aclaración sobre el diagrama original:** el puerto `1433` que aparece en el dibujo de desarrollo corresponde a la configuración anterior/documentada. Para las pruebas actuales de Jennifer se confirma el puerto `1435`. Se conserva el dato original para mantener el historial de arquitectura.

Estos puertos son valores del entorno de desarrollo y no deben asumirse como los definitivos del despliegue remoto.

### 4.2. Integración y responsabilidades de los componentes

En la Entrega 4 se mantiene la arquitectura distribuida en componentes con responsabilidades diferenciadas:

- La interfaz propia permite iniciar procesos y realizar las tareas de usuario.
- Flowable OSS administra las instancias de los procesos BPMN y sus tareas.
- El External Worker atiende los tópicos configurados, ejecuta las operaciones solicitadas y comunica el resultado a Flowable.
- El Web Service Java ofrece las operaciones REST relacionadas con los datos del negocio.
- PostgreSQL mantiene la persistencia interna del motor Flowable.
- SQL Server mantiene la información de negocio de Peluditos Pet Chile.

### 4.3. Persistencia y recuperación

La solución utiliza dos bases de datos relacionales con finalidades distintas:

- PostgreSQL para la información interna de Flowable.
- SQL Server para la información comercial almacenada por el Web Service.

**Verificado el 28-11-2026:** se reinició la máquina virtual completa y, después de levantar los componentes, se comprobó que siguen el lead convertido, los clientes y las oportunidades en SQL Server, y el historial de los dos procesos en PostgreSQL. Evidencias: [`Pruebas/Entrega-4/`](../Pruebas/Entrega-4/README.md), sección 4.

### 4.4. Preparación del despliegue remoto

La solución quedó desplegada en Azure el 28-11-2026. Datos reales del despliegue:

| Elemento | Dato del despliegue |
|---|---|
| Servidor | VM Windows Server 2022 · Azure Brazil South · Standard D2s v4 (2 vCPU, 8 GiB) · IP pública estática `191.232.199.141` |
| Acceso público | Solo `http://191.232.199.141:3000` (interfaz). Reglas de entrada: 3000 y 3389 (RDP para administración) |
| Flowable OSS | Tomcat 10.1.62 + `flowable-rest` 7.2.0 en `http://localhost:8080/flowable-rest` (solo interno) |
| PostgreSQL | PostgreSQL 19 en `localhost:5432`, base `flowable_db`, usuario `flowable` |
| Web Service Java | `http://localhost:8081/api` (solo interno); configuración en `Proyecto-WS/.env` |
| SQL Server | SQL Server 2022 Express, instancia `SQLEXPRESS`, puerto fijo `1433`, base `DB_PeluditosPetChile`, usuario `peluditos_java` |
| External Worker | `FLOWABLE_URL=http://127.0.0.1:8080/flowable-rest` · `WS_URL=http://127.0.0.1:8081/api` |
| Interfaz propia | `npm run build` + `npm run preview -- --host` en el puerto 3000; *proxy* de Vite hacia `/flowable-rest` y `/api` |
| Seguridad | Contraseñas solo en los `.env` del servidor y en `flowable-default.properties`; contraseña de `rest-admin` cambiada; firewall de Windows y grupo de seguridad de Azure con solo 3000 y 3389 abiertos |
| Operación | IP pública estática y VM encendida durante la evaluación. Los cuatro componentes arrancan solos al encender el servidor mediante una tarea programada (`Scripts-servidor/iniciar-todo.bat`) |

Procedimiento completo: [`Docs/Manual-Tecnico.md`](../Docs/Manual-Tecnico.md). Las contraseñas, tokens y archivos `.env` reales se mantienen fuera del repositorio.

### 4.5. Verificaciones de integración para EV4

Las pruebas de integración deben respaldar los siguientes puntos:

- Comunicación entre Flowable y el External Worker.
- Comunicación entre el External Worker y el Web Service Java.
- Comunicación entre el Web Service y SQL Server.
- Ejecución de los procesos BPMN desde la interfaz propia.
- Persistencia de los registros de negocio.
- Recuperación de la información después de reiniciar los componentes.
- Disponibilidad de los servicios mediante sus mecanismos de comprobación.

Todos estos puntos quedaron verificados en el servidor de Azure, con evidencias en [`Pruebas/Entrega-4/`](../Pruebas/Entrega-4/README.md). Lo que no se cubrió está declarado en [`Docs/Limitaciones.md`](../Docs/Limitaciones.md).

### 4.6. Documentos relacionados

Esta documentación se complementa con:

- `Arquitectura/README.md`: índice y decisiones de arquitectura.
- `ACUERDOS-INTEGRACION.md`: acuerdos técnicos, variables, tópicos y contratos REST.
- `Docs/Manual-Tecnico.md`: instrucciones de instalación y configuración.
- `BPMN/`: modelos de procesos editables e imágenes.
- `Pruebas/`: resultados y evidencias de integración.
- `Videos/Entrega-4/`: videos solicitados para la entrega.

La documentación y los diagramas deben mantenerse actualizados de acuerdo con la configuración y el funcionamiento real de la solución.
