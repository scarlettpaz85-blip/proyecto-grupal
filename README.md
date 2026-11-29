# Integración de Plataformas (INP) – Servicio Disciplinar

## Proyecto: Peluditos Pet Chile

Proyecto grupal para el emprendimiento **Peluditos Pet Chile**, dedicado a la repostería para mascotas y a la venta de baños ecológicos y repuestos.

**Docente:** Santiago Neira · **Bimestre:** 4 – 2026

## Equipo

| Integrante | Usuario GitHub | Rol Entrega 1 | Rol Entregas 2, 3 y 4 |
|---|---|---|---|
| Christopher Comas Celis | `christopher-comas` | Modelo AS-IS y web service Java | Coordinación, BPMN, arquitectura, pruebas, manuales y despliegue en Azure (E4) |
| Jennifer Igor España | `JenniferGor` | Modelo TO-BE y Flowable | Base de datos de negocio y web services |
| Scarlett Paz Araya | `scarlettpaz85-blip` | Coordinación y análisis | Flowable OSS y external worker |
| Eunices Belén Trujillo | `Eunices-TMEB` | Video para la emprendedora | Interfaz propia |

> En la Entrega 3 el equipo decidió mantener los roles de la Entrega 2 por el plazo de una semana y la cercanía de la Entrega 4 (ver [acta del 17-11](Actas/Acta-2026-11-17.md)). El detalle de las tareas queda registrado en las [actas](Actas).

## Problema y solución

**Problema (AS-IS):** Peluditos Pet Chile recibe consultas por redes sociales, teléfono y tienda web, pero no las registra ni les hace seguimiento formal. No sabe cuántos interesados terminan comprando y pierde oportunidades de recompra en fechas relevantes (cumpleaños de mascotas, Navidad, Día del Perro).

**Solución (TO-BE):** un sistema basado en **dos procesos BPMN** ejecutados en Flowable OSS, con una interfaz propia para la emprendedora:
1. **Gestión de leads** (`peluditosLead`): registrar a cada interesado, hacer seguimiento, registrar si compró y, si no, el motivo. El lead que compra queda registrado como cliente.
2. **Oportunidades comerciales** (`peluditosOportunidad`): iniciar una campaña en una fecha relevante (por ejemplo, Navidad), generar una oportunidad por cada cliente que acepta comunicaciones, contactarlo y registrar el resultado (ganada o sin compra).

El MVP considera registro manual de interesados, sin integración automática con redes sociales. Detalle en [`Analisis/ANALISIS-CASO.md`](Analisis/ANALISIS-CASO.md).

## Documentos clave

- [`ACUERDOS-INTEGRACION.md`](ACUERDOS-INTEGRACION.md): configuración, variables de los procesos, tópicos y contratos REST que todos los componentes deben respetar.
- [`BPMN/`](BPMN): modelos AS-IS y TO-BE de los dos procesos, con imágenes.
- [`Arquitectura/`](Arquitectura): diagramas de componentes y de entornos (desarrollo y destino).
- [`Docs/Manual-Usuario.md`](Docs/Manual-Usuario.md): manual para la emprendedora.
- [`Docs/Manual-Tecnico.md`](Docs/Manual-Tecnico.md): instalación, configuración y mantenimiento.
- [`Docs/Limitaciones.md`](Docs/Limitaciones.md): limitaciones conocidas y mejoras futuras.
- [`Pruebas/Entrega-4/`](Pruebas/Entrega-4): despliegue en Azure, recorridos desde un equipo externo y persistencia después de reiniciar.
- [`Pruebas/Entrega-3/`](Pruebas/Entrega-3): pruebas de servicios, errores y recorridos de punta a punta.

## Arquitectura

[Ver diagrama de arquitectura](Arquitectura/Arquitectura.md)

**Despliegue (Entrega 4):** los seis componentes están instalados en una máquina virtual Windows de **Microsoft Azure** y la interfaz se usa desde cualquier equipo en `http://191.232.199.141:3000`. La VM se mantiene detenida fuera de las pruebas y demostraciones para cuidar el crédito de estudiante.

| Componente | Carpeta | Tecnología | Estado Entrega 4 |
|---|---|---|---|
| Interfaz propia | `Proyecto-UI/` | TypeScript + React + Vite | Compilada para producción y servida en el puerto 3000; configuración en `.env` |
| Motor de procesos | – | Flowable OSS 7.2 (Tomcat 10.1 + flowable-rest) | Los dos procesos desplegados en el servidor |
| BD del motor | – | PostgreSQL | `flowable_db` en el servidor |
| External worker | `Proyecto-Worker/` | Java 21 | Atiende los 4 tópicos; configuración en `.env` |
| Web service | `Proyecto-WS/` | Java 21 + Jakarta REST (Jersey) | Endpoints de leads, clientes, seguimientos, fechas y oportunidades; configuración en `.env` |
| BD de negocio | `Proyecto-WS/BaseDatos-Java/` | SQL Server (2017 en desarrollo, 2022 Express en el servidor) | `DB_PeluditosPetChile` en el servidor |

> Pruebas del despliegue: [`Pruebas/Entrega-4/`](Pruebas/Entrega-4). Entregas anteriores: [`Pruebas/Entrega-3/`](Pruebas/Entrega-3) y [`Pruebas/Entrega-2/E2E/`](Pruebas/Entrega-2/E2E).

## Estructura del repositorio

```text
├── ACUERDOS-INTEGRACION.md  # Reglas de integración entre componentes
├── Actas/                   # Actas de reuniones (Markdown)
├── Analisis/                # Análisis del caso, requerimientos y supuestos
├── Arquitectura/            # Diagramas de componentes y entornos
├── BPMN/                    # Modelos AS-IS y TO-BE (dos procesos)
├── Docs/                    # Manual de usuario y manual técnico
├── Prompts/                 # Registro del uso de IA
├── Pruebas/                 # Pruebas y evidencias de ejecución
├── Proyecto-UI/             # Interfaz propia
├── Proyecto-WS/             # Web service Java REST
├── Proyecto-Worker/         # External worker de Flowable
└── Videos/                  # Enlaces a los videos de cada entrega
```

## Cómo instalar y ejecutar

La guía completa (servidor, requisitos, configuración, orden de arranque y problemas frecuentes) está en el [manual técnico](Docs/Manual-Tecnico.md). Resumen:
1. **Bases de datos:** SQL Server con los scripts de `Proyecto-WS/BaseDatos-Java/Scripts/` (orden 01 → 04 → 03) y PostgreSQL con la base `flowable_db`.
2. **Flowable OSS:** Tomcat 10.1 con `flowable-rest` y PostgreSQL configurado en `flowable-default.properties` (con una contraseña propia para `rest-admin`). Desplegar `BPMN/TO-BE.bpmn` y `BPMN/TO-BE-oportunidades.bpmn`.
3. **Web service, worker e interfaz:** en cada carpeta, copiar `.env.example` como `.env` y completarlo. Luego:
   - `Proyecto-WS` → `powershell -ExecutionPolicy Bypass -File iniciar-ws.ps1`
   - `Proyecto-Worker` → `powershell -ExecutionPolicy Bypass -File start-worker.ps1`
   - `Proyecto-UI` → `npm install` → `npm run build` → `npm run preview -- --host` (puerto 3000)

Ninguna contraseña está en el código: todas van en los `.env`, que no se suben al repositorio.

## Entregas

| Entrega | Fecha | Estado | Videos |
|---|---|---|---|
| Entrega 1 – Diagnóstico, propuesta y prototipo | 26-10-2026 | Enviada | [Videos/Entrega-1](Videos/Entrega-1) |
| Entrega 2 – Flowable OSS, interfaz propia y persistencia | 09-11-2026 | Enviada | [Videos/Entrega-2](Videos/Entrega-2) |
| Entrega 3 – Dos procesos integrados, configuración externa y documentación | 23-11-2026 | Enviada | [Videos/Entrega-3](Videos/Entrega-3) |
| Entrega 4 – Final: despliegue, configuración externa y persistencia | 30-11-2026 | Desplegada en Azure (tag `entrega-final`) | [Videos/Entrega-4](Videos/Entrega-4) |

## Uso de IA

Los prompts utilizados se registran en [`Prompts/`](Prompts). Cada integrante debe poder explicar el trabajo y el código que presenta.
