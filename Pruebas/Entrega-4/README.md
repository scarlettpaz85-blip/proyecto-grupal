# Pruebas – Entrega 4 (despliegue en servidor)

**Responsable del documento:** Christopher Comas Celis (coordinación, despliegue y pruebas)
**Fecha de ejecución:** 28-11-2026
**Entorno:** máquina virtual Windows Server 2022 en Microsoft Azure (Brazil South, Standard D2s v4), IP pública `191.232.199.141`. Los seis componentes corren en el mismo servidor; desde Internet solo se accede a la interfaz (puerto 3000).
**Procedimiento de instalación:** [`Docs/Manual-Tecnico.md`](../../Docs/Manual-Tecnico.md).

**Objetivo:** demostrar que la solución funciona **instalada en el entorno de destino**: que cada componente queda operativo, que los dos procesos se ejecutan de punta a punta **desde un equipo externo**, que la configuración no depende del código y que la información **persiste después de reiniciar el servidor**.

Estado: ✅ realizada con evidencia. Las capturas están en [`evidencias/`](evidencias). Ninguna muestra contraseñas.

## 1. Instalación de componentes en el servidor

| # | Prueba | Resultado esperado | Resultado obtenido | Evidencia | Estado |
|---|---|---|---|---|---|
| D1 | Driver de PostgreSQL y `flowable-rest.war` en Tomcat | El `.jar` en `lib` y el `.war` en `webapps` | Ambos archivos en su lugar; Tomcat descomprime `flowable-rest` en el primer arranque | [01](evidencias/01_Tomcat_lib_driver_PostgreSQL.png) · [02](evidencias/02_Tomcat_webapps_flowable-rest_war.png) | ✅ |
| D2 | Flowable arranca usando PostgreSQL (no H2) | Tomcat inicia sin errores y crea las tablas en `flowable_db` | `Server startup in [60707] milliseconds`; primer arranque más lento por la creación de tablas | [03](evidencias/03_Tomcat_inicio_con_PostgreSQL.png) | ✅ |
| D3 | Flowable responde con la nueva contraseña de `rest-admin` | `GET /management/engine` responde la versión | `{"name":"default","version":"7.2.0"}` | [04](evidencias/04_Flowable_7.2_responde_y_despliegue_TO-BE.png) | ✅ |
| D4 | Despliegue de los dos BPMN desde el repositorio | `process-definitions` con `peluditosLead` y `peluditosOportunidad` | Los dos desplegados; la consulta final respondió `"total":2` (se muestra en el video de instalación) | [04](evidencias/04_Flowable_7.2_responde_y_despliegue_TO-BE.png) · [05](evidencias/05_Despliegue_TO-BE-oportunidades.png) | ✅ |
| D5 | Web service conectado a SQL Server Express (puerto 1433) | `/api/health` responde y `/api/fechas-relevantes` devuelve datos de SQL Server | `"estado":"ok"` y las fechas *Año Nuevo* y *Día del Perro* | [06](evidencias/06_WS_fechas_relevantes_y_worker_4_topicos.png) | ✅ |
| D6 | Worker conectado a Flowable y al WS | Muestra las direcciones configuradas y los 4 tópicos | Conectado a `127.0.0.1:8080` y `127.0.0.1:8081/api`; atiende los 4 tópicos | [06](evidencias/06_WS_fechas_relevantes_y_worker_4_topicos.png) | ✅ |
| D7 | Interfaz compilada para producción y servida en el puerto 3000 | `npm run build` sin errores y `vite preview` escuchando en la red | `✓ built in 1.70s`; `Network: http://172.16.0.4:3000/` | [07](evidencias/07_UI_build_y_preview.png) | ✅ |
| D8 | Acceso desde un equipo externo | La interfaz abre en `http://191.232.199.141:3000` desde otro computador | Abre desde el PC del coordinador (fuera de Azure) | [08](evidencias/08_UI_accesible_desde_PC_IP_publica.png) | ✅ |

**Problemas encontrados durante la instalación y su solución** (detalle en el manual técnico, sección 8):

| Problema | Causa | Solución |
|---|---|---|
| Azure rechazó crear la VM en Chile Central y East US | Política de regiones permitidas de Azure for Students | Se creó en Brazil South |
| `/api/fechas-relevantes` respondía "error interno" | `Login failed for user 'peluditos_java'`: la contraseña del login no coincidía con la del `.env` | `ALTER LOGIN` con la misma contraseña del `.env`; sin reiniciar el WS |
| El segundo BPMN no aparecía en `process-definitions` | Su despliegue no se había ejecutado correctamente | Se repitió el `curl` de despliegue y se verificó `"total":2` |
| No se podía pegar texto en la VM | "Portapapeles" desmarcado en el aviso de RDP | Marcarlo en cada conexión |

## 2. Configuración externa (sin valores en el código)

| # | Prueba | Resultado esperado | Resultado obtenido | Evidencia | Estado |
|---|---|---|---|---|---|
| C1 | WS configurado solo con su `.env` | Funciona con el puerto 1433 del servidor sin cambiar el código (en desarrollo usaba 1435) | Conectado a SQL Server Express en 1433 | [06](evidencias/06_WS_fechas_relevantes_y_worker_4_topicos.png) | ✅ |
| C2 | Worker configurado solo con su `.env` | Usa las direcciones y la credencial del `.env` | Toma trabajos de Flowable y llama al WS | [06](evidencias/06_WS_fechas_relevantes_y_worker_4_topicos.png) · [09](evidencias/09_Bandeja_tareas_de_los_dos_procesos.png) | ✅ |
| C3 | Interfaz con la dirección pública definida en su `.env` (`VITE_UI_PUBLIC_ORIGIN`) | El pie de página muestra la IP del servidor sin tocar el código | Muestra `191.232.199.141:3000` | [17](evidencias/17_UI_env_origen_publico.png) | ✅ |
| C4 | Interfaz **sin contraseña en el código**: se quitó el valor por defecto `'test'` de `config.ts`; la credencial solo está en `.env` | La bandeja carga autenticando con la credencial del `.env` | Bandeja cargada sin errores. Cambio subido al repositorio junto con `Proyecto-UI/.env.example` | [18](evidencias/18_UI_sin_clave_en_codigo_bandeja_ok.png) | ✅ |
| C5 | Flowable con contraseña de administrador distinta de la de fábrica (`test`) | La contraseña se define en `flowable-default.properties` antes del primer arranque | Todas las llamadas (curl, worker, interfaz) usan la contraseña nueva | [04](evidencias/04_Flowable_7.2_responde_y_despliegue_TO-BE.png) | ✅ |

Los cuatro componentes de código tienen su `.env.example` en el repositorio y sus `.env` reales están en `.gitignore`.

## 3. Recorridos de punta a punta desde un equipo externo

Ejecutados desde el navegador del coordinador contra `http://191.232.199.141:3000`, con los seis componentes en el servidor.

| # | Recorrido | Pasos | Resultado esperado | Resultado obtenido | Evidencia | Estado |
|---|---|---|---|---|---|---|
| R1 | Proceso 1 – El lead compra | Anotar interesado → **Realizar seguimiento** "Sí" → tareas siguientes hasta vaciar la bandeja | Lead "Convertido" con `process_instance_id`; cliente creado; proceso terminado en `finConvertido` | Lead `chris c` (id 2) "Convertido"; cliente id 4 con `lead_origen_id = 2`; proceso terminado en `finConvertido` | [09](evidencias/09_Bandeja_tareas_de_los_dos_procesos.png) · [11](evidencias/11_ANTES_Lista_lead_convertido.png) · [12](evidencias/12_ANTES_SQLServer_leads_clientes_oportunidades.png) · [13](evidencias/13_ANTES_Flowable_historial_2_procesos.png) | ✅ |
| R2 | Proceso 2 – Campaña "Año Nuevo" | Campañas → Año Nuevo → aparece **Contactar cliente** | Una oportunidad por cliente que acepta comunicaciones (Camila y Diego) | 2 oportunidades generadas; la bandeja muestra "Contactar cliente" de Camila Rojas (Luna) con los datos traídos de SQL Server | [09](evidencias/09_Bandeja_tareas_de_los_dos_procesos.png) | ✅ |
| R3 | Proceso 2 – Cliente interesado | Contactar a Camila → "Sí" → **Gestionar pedido de campaña** | Oportunidad "Ganada" con el comentario | Oportunidad 2 "Ganada": "quiere una torta para año nuevo!" | [10](evidencias/10_Gestionar_pedido_de_campana.png) · [12](evidencias/12_ANTES_SQLServer_leads_clientes_oportunidades.png) | ✅ |
| R4 | Proceso 2 – Cliente sin interés | Contactar a Diego → "No" | Oportunidad "Sin compra"; la campaña termina | Oportunidad 3 "Sin compra": "no quiso"; proceso terminado en `finCampana` | [12](evidencias/12_ANTES_SQLServer_leads_clientes_oportunidades.png) · [13](evidencias/13_ANTES_Flowable_historial_2_procesos.png) | ✅ |

**Observación sobre el subproceso secuencial:** los clientes de la campaña se atienden **uno por uno**. El contacto de Diego aparece recién cuando termina el turno de Camila, incluida su tarea "Gestionar pedido de campaña", porque esa tarea está **dentro** del subproceso multi-instancia. Es el comportamiento modelado en el BPMN.

## 4. Persistencia después de reiniciar el servidor

Se reinició **la máquina virtual completa** (Windows → Reiniciar). SQL Server y PostgreSQL arrancaron solos como servicios; Tomcat, el web service, el worker y la interfaz se levantaron a mano en el orden del manual técnico (sección 5). Se compararon los mismos datos antes y después.

| # | Dato verificado | Antes del reinicio | Después del reinicio | Evidencia | Estado |
|---|---|---|---|---|---|
| P1 | Lista de la interfaz (datos del WS) | `chris c` · Instagram · Convertido | Igual. Abierta en **ventana de incógnito** para descartar la caché del navegador | [11](evidencias/11_ANTES_Lista_lead_convertido.png) → [15](evidencias/15_DESPUES_Lista_incognito.png) | ✅ |
| P2 | SQL Server: `Leads`, `Clientes`, `OportunidadesComerciales` | 1 lead convertido; 3 clientes (Camila, Diego, chris c); 2 oportunidades (Ganada y Sin compra) | Mismos registros y mismos valores | [12](evidencias/12_ANTES_SQLServer_leads_clientes_oportunidades.png) → [16](evidencias/16_DESPUES_SQLServer_y_Flowable_historial.png) | ✅ |
| P3 | Flowable: historial en PostgreSQL | `"total":2` procesos terminados (`peluditosLead` y `peluditosOportunidad`) | `"total":2`, mismos identificadores | [13](evidencias/13_ANTES_Flowable_historial_2_procesos.png) → [16](evidencias/16_DESPUES_SQLServer_y_Flowable_historial.png) | ✅ |
| P4 | Componentes operativos después del reinicio | – | Los 4 componentes levantados; la interfaz vuelve a responder desde el equipo externo | [14](evidencias/14_Reinicio_VM_4_componentes_levantados.png) · [15](evidencias/15_DESPUES_Lista_incognito.png) | ✅ |

> En la evidencia 16, el `401 Unauthorized` de la parte superior de la consola corresponde a un primer intento con la contraseña mal escrita; el intento siguiente responde correctamente.

**Conclusión:** la información de negocio persiste en SQL Server y el estado de los procesos persiste en PostgreSQL, incluso después de reiniciar el servidor completo. Los procesos ya terminados siguen consultables en el historial de Flowable y sus datos de negocio quedan vinculados por el `process_instance_id`.

## 5. Arranque automático después de reiniciar (30-11-2026)

Se registró la tarea programada "Peluditos inicio" ([`Scripts-servidor/iniciar-todo.bat`](../../Scripts-servidor/iniciar-todo.bat)) y se reinició el servidor con `shutdown /r /t 0`, **sin volver a conectarse** a él.

| # | Prueba | Resultado esperado | Resultado obtenido | Evidencia | Estado |
|---|---|---|---|---|---|
| A1 | Interfaz disponible después del reinicio, sin intervención | `http://191.232.199.141:3000` responde desde un equipo externo | Responde unos 6 minutos después del reinicio | [19](evidencias/19_Arranque_automatico_UI.png) | ✅ |
| A2 | Web service y SQL Server arrancados | La Lista muestra "WS activo" y los leads guardados | "WS activo"; `chris c` (Convertido) y `valentina` (No convertido) | [20](evidencias/20_Arranque_automatico_Lista_WS.png) | ✅ |
| A3 | Flowable arrancado | La Bandeja carga sin errores | Bandeja cargada ("No hay tareas pendientes") | [21](evidencias/21_Arranque_automatico_Bandeja_Flowable.png) | ✅ |
| A4 | Worker arrancado | Al anotar un lead, el worker lo registra en el WS y aparece "Realizar seguimiento" | Lead de prueba registrado (id 4) y tarea "Realizar seguimiento" en la bandeja | [22](evidencias/22_Arranque_automatico_worker_lead.png) | ✅ |

## 6. Pruebas de entregas anteriores

Las pruebas de servicios web y de error (WS apagado, SQL Server apagado, formulario incompleto, Flowable apagado, campaña sin clientes) se realizaron en la Entrega 3 y no cambiaron con el despliegue: [`Pruebas/Entrega-3/`](../Entrega-3/README.md). Jennifer Igor España registró pruebas adicionales del web service para la Entrega 4 en [`Proyecto-WS/Evidencia-EV-4/`](../../Proyecto-WS/Evidencia-EV-4/).

## 7. Limitaciones

Lo que no se cubrió o queda provisorio (HTTP sin certificado, falta de inicio de sesión, entre otros) está en [`Docs/Limitaciones.md`](../../Docs/Limitaciones.md).
