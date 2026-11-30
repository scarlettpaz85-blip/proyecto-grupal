# Manual técnico – Instalación, configuración y mantenimiento

**Proyecto:** Peluditos Pet Chile – Gestión de leads y oportunidades comerciales
**Versión del manual:** Entrega 4 – final (noviembre 2026)
**Dirigido a:** una persona con conocimientos técnicos que necesite instalar, configurar o mantener la solución.
**Responsable del documento:** Christopher Comas Celis

> Este manual describe el procedimiento **realmente usado** para desplegar la solución en el entorno de destino: una máquina virtual Windows en **Microsoft Azure**, instalada el 28-11-2026. El mismo procedimiento sirve para un PC con Windows del negocio. Los valores entre `< >` se reemplazan por los propios. **Nunca escriba contraseñas reales en archivos que se suban al repositorio.**
>
> Video de instalación: [`Videos/Entrega-4/video-instalacion-en-servidor-4.md`](../Videos/Entrega-4/video-instalacion-en-servidor-4.md).

---

## 1. Qué se instala

La solución tiene seis piezas, todas en el mismo servidor. La emprendedora solo usa la **interfaz**, desde el navegador; el resto trabaja por detrás.

| Pieza | Función | Carpeta / origen | Puerto |
|---|---|---|---|
| Interfaz propia | Pantallas para registrar consultas, iniciar campañas y completar tareas | `Proyecto-UI/` | 3000 (público) |
| Flowable OSS 7.2 | Motor que ejecuta los dos procesos BPMN | `flowable-rest.war` sobre Tomcat 10.1 | 8080 (interno) |
| PostgreSQL | Base de datos interna de Flowable (`flowable_db`) | Instalador oficial | 5432 (interno) |
| External worker | Ejecuta las tareas automáticas llamando al web service | `Proyecto-Worker/` | – |
| Web service | Operaciones del negocio (leads, clientes, fechas, oportunidades) | `Proyecto-WS/` | 8081 (interno) |
| SQL Server | Base de datos del negocio (`DB_PeluditosPetChile`) | Scripts en `Proyecto-WS/BaseDatos-Java/Scripts/` | 1433 (interno) |

Solo el puerto **3000** queda abierto hacia Internet. La interfaz llega a Flowable y al web service a través del *proxy* de Vite (`/flowable-rest` y `/api`), dentro del mismo servidor. Diagramas: [`Arquitectura/Arquitectura.md`](../Arquitectura/Arquitectura.md).

## 2. Requisitos

### 2.1 Servidor

| Elemento | Valor usado en el despliegue |
|---|---|
| Proveedor | Microsoft Azure (suscripción Azure for Students) |
| Región | Brazil South (*ver nota*) |
| Tamaño | Standard D2s v4: 2 vCPU, 8 GiB de RAM |
| Sistema operativo | Windows Server 2022 Datacenter |
| Acceso de administración | Escritorio remoto (RDP, puerto 3389) |
| Reglas de entrada (grupo de seguridad de red) | 3389 (RDP) y 3000 (interfaz) |
| Apagado automático | Desactivado desde el 30-11-2026, para que la solución quede disponible durante la evaluación (antes: todos los días a las 2:00) |
| IP pública | Estática (`191.232.199.141`): no cambia al detener o reiniciar la VM |

> **Nota sobre la región:** la suscripción de estudiante solo permite crear recursos en `westus`, `newzealandnorth`, `brazilsouth`, `southafricanorth` y `northcentralus` (política *Allowed resource deployment regions*). Chile Central y East US fueron rechazadas. Se eligió **Brazil South** por ser la más cercana. Los tamaños B2 no estaban disponibles en esa región; por eso se usó D2s v4.
>
> **Costo:** encendida todo el día, la VM consume unos US$ 5–7 diarios del crédito de estudiante (US$ 100). Cuando ya no se necesite, deténgala desde el portal (**Detener**) hasta que diga **"Detenida (desasignada)"**. Cerrar el Escritorio remoto con la X no la apaga ni detiene los componentes; **no use "Cerrar sesión"** si inició los componentes a mano.

### 2.2 Software

| Software | Versión instalada | Uso |
|---|---|---|
| Java JDK (Eclipse Temurin) | 21 | Web service, worker y Tomcat |
| Apache Tomcat (Windows x64, zip) | 10.1.62 | Servidor de Flowable |
| Flowable OSS (`flowable-7.2.0.zip` → `wars/flowable-rest.war`) | 7.2.0 | Motor de procesos |
| PostgreSQL | 19 | Base de datos de Flowable |
| Driver JDBC de PostgreSQL (`postgresql-42.7.15.jar`) | 42.7.15 | Conexión Tomcat → PostgreSQL |
| Microsoft SQL Server Express | 2022 (16.0), instancia `SQLEXPRESS` | Base de datos del negocio |
| SQL Server Management Studio (SSMS) | 22 | Ejecutar los scripts |
| Node.js + npm | 26 / 11 | Compilar y servir la interfaz |
| Git | reciente | Descargar el proyecto |

Gradle **no** se instala: el web service trae el *wrapper* (`gradlew.bat`, Gradle 8.14.3), que se descarga solo la primera vez.

> **Copiar y pegar en el Escritorio remoto:** el aviso de seguridad de la conexión RDP desmarca **Portapapeles** en cada conexión. Márquelo antes de conectar para poder pegar comandos dentro de la VM.

## 3. Instalación paso a paso

Siga el orden: primero las bases de datos, luego los servicios y al final la interfaz. Todos los comandos se escriben en **CMD**.

### 3.0 Preparación

1. Instale Java 21 y fije `JAVA_HOME` (en un CMD **como administrador**):

   ```bat
   for /d %i in ("C:\Program Files\Eclipse Adoptium\jdk-21*") do setx JAVA_HOME "%i" /M
   ```

   Cierre y abra el CMD; `echo %JAVA_HOME%` debe mostrar la carpeta del JDK.
2. Instale Git y Node.js con las opciones por defecto.
3. Descargue el proyecto en `C:\`:

   ```bat
   cd C:\
   git clone https://github.com/scarlettpaz85-blip/proyecto-grupal.git
   ```

### 3.1 Base de datos del negocio (SQL Server Express)

1. Instale SQL Server 2022 Express (instancia `SQLEXPRESS`) con **autenticación mixta** (Windows y SQL Server). Instale SSMS.
2. Fije el puerto **1433**. Abra el administrador de configuración con **Windows + R** → `SQLServerManager16.msc` (el acceso directo del menú puede abrir la versión de 32 bits, que no muestra la instancia):
   - *SQL Server Network Configuration* → *Protocols for SQLEXPRESS* → **TCP/IP: Enabled**.
   - Propiedades de TCP/IP → pestaña *IP Addresses* → sección **IPAll**: *TCP Dynamic Ports* vacío y *TCP Port* = `1433`.
   - Reinicie el servicio **SQL Server (SQLEXPRESS)**.
3. En SSMS (conexión `localhost\SQLEXPRESS`, autenticación de Windows), ejecute los scripts de `C:\proyecto-grupal\Proyecto-WS\BaseDatos-Java\Scripts\` **en este orden**:

   | Orden | Script | Qué hace |
   |---|---|---|
   | 1 | `01_Creacion_DB_PeluditosPetChile.sql` | Crea la base `DB_PeluditosPetChile` y sus 6 tablas |
   | 2 | `02_Inserciones_Prueba.sql` | **Opcional.** Prueba de inserciones que termina con `ROLLBACK`: comprueba que las tablas funcionan, pero **no deja datos** |
   | 3 | `04_Usuario_y_Datos_Demo.sql` | Crea el login `peluditos_java` (lectura y escritura) y carga las fechas *Año Nuevo* y *Día del Perro* y dos clientes de demostración que aceptan comunicaciones |
   | 4 | `03_Consultas_Verificacion.sql` | Consultas para comprobar que todo quedó bien |

   En el script 04, reemplace `<CONTRASEÑA_SEGURA>` por una contraseña fuerte **sin los signos `< >`**. Ejecute y **cierre la pestaña sin guardar**, para que la contraseña no quede en un archivo.

> Si ya ejecutó el script 04 con otra contraseña, puede cambiarla en SSMS: `ALTER LOGIN peluditos_java WITH PASSWORD = '<nueva>', CHECK_POLICY = OFF;`

### 3.2 Base de datos de Flowable (PostgreSQL)

1. Ejecute el instalador de PostgreSQL (el archivo de tipo *Application*, no el `.jar` del driver). Puerto 5432. Anote la contraseña del superusuario `postgres` en un lugar privado.
2. Cree el usuario y la base de Flowable desde CMD:

   ```bat
   "C:\Program Files\PostgreSQL\19\bin\psql.exe" -U postgres
   ```

   ```sql
   CREATE USER flowable WITH PASSWORD '<contraseña de flowable>';
   CREATE DATABASE flowable_db OWNER flowable;
   \l
   \q
   ```

   Flowable crea sus tablas (`act_...`, `flw_...`) solo, al iniciar por primera vez.

### 3.3 Motor de procesos (Tomcat + Flowable OSS)

1. Descomprima Tomcat y Flowable directamente en `C:\`. Deben quedar `C:\apache-tomcat-10.1.62\` (con `bin`, `conf`, `lib`, `webapps` adentro) y `C:\flowable-7.2.0\` (con `wars` adentro). Si al descomprimir queda una carpeta dentro de otra, mueva la interior a `C:\`.
2. Copie:
   - `C:\flowable-7.2.0\wars\flowable-rest.war` → `C:\apache-tomcat-10.1.62\webapps\`
   - `postgresql-42.7.15.jar` → `C:\apache-tomcat-10.1.62\lib\`
3. Inicie Tomcat una vez para que se descomprima el `.war`:

   ```bat
   cd C:\apache-tomcat-10.1.62\bin
   startup.bat
   ```

   Se abre la ventana "Tomcat". Espere `Server startup in [...] milliseconds` y deténgalo con `shutdown.bat`. Debe existir la carpeta `webapps\flowable-rest`.
4. Edite `C:\apache-tomcat-10.1.62\webapps\flowable-rest\WEB-INF\classes\flowable-default.properties`:

   ```properties
   # datasource
   #spring.datasource.driver-class-name=org.h2.Driver
   spring.datasource.url=jdbc:postgresql://localhost:5432/flowable_db
   spring.datasource.driver-class-name=org.postgresql.Driver
   spring.datasource.username=flowable
   spring.datasource.password=<contraseña de flowable>

   flowable.rest.app.create-demo-definitions=false

   flowable.rest.app.admin.user-id=rest-admin
   flowable.rest.app.admin.password=<contraseña nueva de rest-admin>
   ```

   - La línea de H2 queda comentada con `#`; no debe quedar ninguna otra con `jdbc:h2`.
   - **Cambie la contraseña de `rest-admin` antes del primer arranque con PostgreSQL:** el usuario administrador se crea en ese arranque con la contraseña que diga el archivo.
5. Inicie Tomcat (`startup.bat`). El primer arranque con PostgreSQL tarda alrededor de un minuto, porque crea las tablas. Compruebe que responde. Con `-u rest-admin` (sin `:contraseña`), curl pide la contraseña sin mostrarla en pantalla:

   ```bat
   curl -u rest-admin http://localhost:8080/flowable-rest/service/management/engine
   ```

   Respuesta esperada: `{"name":"default",...,"version":"7.2.0"}`.
6. **Despliegue los dos procesos:**

   ```bat
   curl -u rest-admin -F "file=@C:\proyecto-grupal\BPMN\TO-BE.bpmn" http://localhost:8080/flowable-rest/service/repository/deployments
   curl -u rest-admin -F "file=@C:\proyecto-grupal\BPMN\TO-BE-oportunidades.bpmn" http://localhost:8080/flowable-rest/service/repository/deployments
   curl -u rest-admin http://localhost:8080/flowable-rest/service/repository/process-definitions
   ```

   La última respuesta debe decir `"total":2`, con `peluditosLead` y `peluditosOportunidad`. Los archivos `AS-IS.bpmn` y `gestion-lead-minimo.bpmn20.xml` **no** se despliegan: son de entregas anteriores.

### 3.4 Web service (`Proyecto-WS`)

```bat
cd C:\proyecto-grupal\Proyecto-WS
copy .env.example .env
notepad .env
```

Complete el `.env` (sección 4): en este servidor, `PELUDITOS_DB_PORT=1433` y la contraseña de `peluditos_java`. Luego:

```bat
powershell -ExecutionPolicy Bypass -File iniciar-ws.ps1
```

El script carga el `.env` y ejecuta `gradlew.bat run`. La primera vez descarga Gradle y las librerías (unos 2 minutos). Está listo cuando aparece `Web service Peluditos activo en http://localhost:8081/api/health`. La barra `75% EXECUTING` se queda así mientras el servicio está encendido; es normal.

Compruebe desde otro CMD:

```bat
curl http://localhost:8081/api/health
curl http://localhost:8081/api/fechas-relevantes
```

La segunda debe devolver *Año Nuevo* y *Día del Perro*, leídas desde SQL Server.

### 3.5 External worker (`Proyecto-Worker`)

```bat
cd C:\proyecto-grupal\Proyecto-Worker
copy .env.example .env
notepad .env
```

Cambie solo `FLOWABLE_PASSWORD` por la contraseña de `rest-admin`. Las direcciones por defecto (`127.0.0.1:8080` y `127.0.0.1:8081`) sirven porque todo corre en el mismo servidor. Luego:

```bat
powershell -ExecutionPolicy Bypass -File start-worker.ps1
```

El script compila `PeluditosApp.java` y lo ejecuta. Muestra la dirección de Flowable, la del web service y los 4 tópicos que atiende.

### 3.6 Interfaz (`Proyecto-UI`)

```bat
cd C:\proyecto-grupal\Proyecto-UI
copy .env.example .env
notepad .env
```

En el `.env` complete `VITE_FLOWABLE_PASSWORD` (contraseña de `rest-admin`) y `VITE_UI_PUBLIC_ORIGIN=http://<IP pública>:3000`. Deje **vacías** `VITE_API_BASE_URL` y `VITE_FLOWABLE_BASE_URL`, para que el navegador use rutas relativas y el *proxy* las redirija. Luego compile y sirva la versión de producción:

```bat
npm install
npm run build
npm run preview -- --host
```

`npm run build` debe terminar con `✓ built`. `--host` permite el acceso desde fuera del servidor; Vite muestra las direcciones `Local` y `Network`.

### 3.7 Abrir el acceso desde Internet

1. **Firewall de Windows** (dentro del servidor, CMD como administrador):

   ```bat
   netsh advfirewall firewall add rule name="Peluditos UI 3000" dir=in action=allow protocol=TCP localport=3000
   ```

2. **Azure:** en la VM → *Redes* → regla de entrada que permita TCP **3000** (además de 3389 para RDP).
3. Desde cualquier computador: `http://<IP pública>:3000`.

## 4. Configuración

Ninguna dirección, puerto ni contraseña queda escrita en el código. Cada componente lee un archivo **`.env`** local (incluido en `.gitignore`, no se sube) y trae un **`.env.example`** con los nombres de las variables y valores de ejemplo sin contraseñas.

| Componente | Variable | Valor en el servidor | Descripción |
|---|---|---|---|
| Web service | `PELUDITOS_WS_PORT` | `8081` | Puerto del web service |
| Web service | `PELUDITOS_DB_HOST` | `localhost` | Servidor de SQL Server |
| Web service | `PELUDITOS_DB_PORT` | `1433` | Puerto de SQL Server (en el PC de desarrollo de Jennifer era 1435) |
| Web service | `PELUDITOS_DB_NAME` | `DB_PeluditosPetChile` | Base de datos del negocio |
| Web service | `PELUDITOS_DB_USER` | `peluditos_java` | Usuario de SQL Server |
| Web service | `PELUDITOS_DB_PASSWORD` | *(secreto)* | **Obligatoria**: sin ella el script no inicia |
| Worker | `FLOWABLE_URL` | `http://127.0.0.1:8080/flowable-rest` | Dirección de Flowable (sin `/service`) |
| Worker | `WS_URL` | `http://127.0.0.1:8081/api` | Dirección base del web service |
| Worker | `FLOWABLE_USER` / `FLOWABLE_PASSWORD` | `rest-admin` / *(secreto)* | Credenciales de Flowable (o `FLOWABLE_TOKEN`) |
| Worker | `WORKER_ID` | `peluditos-worker` | Nombre del worker ante Flowable |
| Interfaz | `VITE_API_BASE_URL` / `VITE_FLOWABLE_BASE_URL` | *(vacías)* | Vacías = rutas relativas a través del *proxy* |
| Interfaz | `VITE_FLOWABLE_USER` / `VITE_FLOWABLE_PASSWORD` | `rest-admin` / *(secreto)* | Credenciales de Flowable. La contraseña **no tiene valor por defecto** |
| Interfaz | `VITE_FLOWABLE_TARGET` | `http://localhost:8080` | Destino del *proxy* hacia Flowable |
| Interfaz | `VITE_WS_TARGET` | `http://localhost:8081` | Destino del *proxy* hacia el web service |
| Interfaz | `VITE_UI_PUBLIC_ORIGIN` | `http://<IP pública>:3000` | Dirección pública que se muestra en el pie de página |
| Flowable | `spring.datasource.*` y `flowable.rest.app.admin.password` | *(secretos)* | En `flowable-default.properties`, dentro de Tomcat (fuera del repositorio) |

**Las variables `VITE_` se incorporan al compilar** (`npm run build`). Si cambia el `.env` de la interfaz, vuelva a compilar.

**Componentes en distintos equipos:** basta con cambiar `WS_URL` (worker) y `VITE_WS_TARGET` / `VITE_FLOWABLE_TARGET` (interfaz) por la dirección del otro equipo. En el desarrollo se usó la red privada **Tailscale** con dos computadores (IP `100.x.x.x`).

## 5. Orden de encendido y apagado

SQL Server y PostgreSQL son **servicios de Windows** y arrancan solos con el servidor. Los otros cuatro componentes **también arrancan solos** mediante una tarea programada (sección 5.1). Si se quieren iniciar a mano (por ejemplo, para ver sus consolas), se hace en este orden, **cada uno en su propio CMD**, que debe quedar abierto:

| Orden | Componente | Comando | Listo cuando aparece |
|---|---|---|---|
| 1 | Flowable | `cd C:\apache-tomcat-10.1.62\bin` → `startup.bat` | `Server startup in [...]` en la ventana "Tomcat" |
| 2 | Web service | `cd C:\proyecto-grupal\Proyecto-WS` → `powershell -ExecutionPolicy Bypass -File iniciar-ws.ps1` | `Web service Peluditos activo` |
| 3 | Worker | `cd C:\proyecto-grupal\Proyecto-Worker` → `powershell -ExecutionPolicy Bypass -File start-worker.ps1` | El recuadro con los 4 tópicos |
| 4 | Interfaz | `cd C:\proyecto-grupal\Proyecto-UI` → `npm run preview -- --host` | `Local` / `Network` en el puerto 3000 |

No hace falta volver a compilar la interfaz en cada arranque.

### 5.1 Arranque automático al encender el servidor

El archivo [`Scripts-servidor/iniciar-todo.bat`](../Scripts-servidor/iniciar-todo.bat) enciende Tomcat, el web service, el worker y la interfaz, en ese orden y con esperas (90 s para Flowable y 120 s para el WS). No contiene contraseñas: cada componente lee las suyas desde su `.env`. La salida de cada componente queda en `C:\peluditos\ws.log`, `worker.log` y `ui.log`.

1. Copie el archivo a `C:\peluditos\iniciar-todo.bat`.
2. En un CMD **como administrador**, registre la tarea (pide la contraseña del usuario de Windows, sin mostrarla):

   ```bat
   schtasks /create /tn "Peluditos inicio" /tr "C:\peluditos\iniciar-todo.bat" /sc onstart /delay 0001:00 /ru peluditosadmin /rp * /rl highest
   ```

   `/sc onstart` ejecuta la tarea cada vez que arranca Windows, `/delay 0001:00` espera un minuto para que SQL Server y PostgreSQL estén listos, y `/rl highest` la ejecuta con permisos de administrador. Funciona **aunque nadie haya iniciado sesión**.
3. Pruebe con `shutdown /r /t 0`: unos 6 minutos después, la interfaz debe responder desde fuera del servidor sin intervención.

Con la tarea activa, **no inicie los componentes también a mano**, porque los puertos ya estarían ocupados. Para detenerlos: `schtasks /end /tn "Peluditos inicio"` no basta (los procesos siguen); use el Administrador de tareas (procesos `java.exe` y `node.exe`) o reinicie después de deshabilitar la tarea con `schtasks /change /tn "Peluditos inicio" /disable`.

**Apagar:** en orden inverso. Para detener un componente, haga clic en su ventana y presione **Ctrl+C** (responda `Y`); Tomcat se detiene con `shutdown.bat`. Si el título de la ventana dice **"Select…"**, la consola está en modo selección y el programa queda **pausado**: presione **Esc** para que siga.

Las tareas pendientes no se pierden: quedan guardadas en PostgreSQL y vuelven a aparecer al encender. Si el web service está apagado cuando el worker toma un trabajo, el worker informa el fallo a Flowable y el trabajo se reintenta.

## 6. Verificación rápida

| Comprobación | Cómo | Resultado esperado |
|---|---|---|
| Flowable | `curl -u rest-admin http://localhost:8080/flowable-rest/service/management/engine` | `"version":"7.2.0"` |
| Procesos desplegados | `curl -u rest-admin http://localhost:8080/flowable-rest/service/repository/process-definitions` | `"total":2` |
| Web service | `curl http://localhost:8081/api/health` | `"estado":"ok"` |
| WS ↔ SQL Server | `curl http://localhost:8081/api/fechas-relevantes` | Lista de fechas (no un error) |
| Worker | Consola del worker | Lista los 4 tópicos |
| Interfaz | `http://<IP pública>:3000` → **Bandeja** | Carga sin errores |
| De punta a punta | Registrar un lead e iniciar una campaña | Aparecen "Realizar seguimiento" y "Contactar cliente" en la Bandeja |
| Historial | `curl -u rest-admin "http://localhost:8080/flowable-rest/service/history/historic-process-instances?finished=true"` | Procesos terminados |

Resultados de estas pruebas en el servidor: [`Pruebas/Entrega-4/`](../Pruebas/Entrega-4/README.md).

## 7. Mantenimiento

**Respaldos (recomendado: semanal):**

```sql
-- SQL Server (en SSMS)
BACKUP DATABASE DB_PeluditosPetChile TO DISK = 'C:\respaldos\peluditos.bak';
```

```bat
:: PostgreSQL (Flowable)
"C:\Program Files\PostgreSQL\19\bin\pg_dump.exe" -U flowable -F c -f C:\respaldos\flowable_db.backup flowable_db
```

**Actualizar el código:** en el servidor, `cd C:\proyecto-grupal` → `git pull`. Reinicie el componente que cambió; si cambió la interfaz, ejecute de nuevo `npm run build`.

**Actualizar un proceso BPMN:** vuelva a desplegar el archivo con el comando de la sección 3.3. Flowable crea una **nueva versión**: las instancias nuevas usan la nueva y las que estaban en curso terminan con la anterior. Si el cambio agrega o quita tareas de usuario, la interfaz debe actualizarse antes.

**Agregar una fecha de campaña:** por ahora se hace en SQL Server, en la tabla `dbo.FechasRelevantes` (ver el script 04 como ejemplo). La interfaz solo permite elegir las fechas existentes.

**Cambiar contraseñas:**

| Contraseña | Dónde se cambia | Dónde se actualiza después |
|---|---|---|
| `peluditos_java` (SQL Server) | SSMS: `ALTER LOGIN peluditos_java WITH PASSWORD = '...'` | `Proyecto-WS/.env` → reiniciar WS |
| `flowable` (PostgreSQL) | `psql`: `ALTER USER flowable WITH PASSWORD '...';` | `flowable-default.properties` → reiniciar Tomcat |
| `rest-admin` (Flowable) | API de identidad de Flowable (el archivo solo se usa al crear el usuario la primera vez) | `.env` del worker y de la interfaz → reiniciar worker y recompilar la interfaz |

**Revisar errores:** cada componente escribe en su propia consola. El web service muestra `[WS] Error ...` con la causa. El worker muestra cada trabajo recibido, la respuesta del web service y los errores. Flowable escribe en `C:\apache-tomcat-10.1.62\logs\`.

## 8. Problemas frecuentes

| Síntoma | Causa probable | Solución |
|---|---|---|
| Azure rechaza crear la VM (`RequestDisallowedByAzure`) | Región no permitida por la suscripción | Usar una región permitida (sección 2.1) |
| No se puede pegar texto en la VM | "Portapapeles" desmarcado en el aviso de RDP | Marcarlo al conectar |
| SQL Server Configuration Manager no muestra la instancia | Se abrió la versión de 32 bits | Windows + R → `SQLServerManager16.msc` |
| `curl` responde `Failed to connect to localhost:8000` | Puerto mal escrito | Flowable usa **8080** |
| `curl` muestra una página HTML con `401 Unauthorized` | Contraseña de `rest-admin` incorrecta | Repetir con la contraseña definida en `flowable-default.properties` |
| Un proceso no aparece en `process-definitions` | El despliegue falló (ruta mal escrita o contraseña) | Repetir el `curl` de despliegue y leer la respuesta |
| `/api/health` responde, pero `/api/fechas-relevantes` da "error interno" | La consola del WS muestra `Login failed for user 'peluditos_java'` | Igualar la contraseña de SQL Server con la del `.env` (`ALTER LOGIN`) y confirmar el modo de autenticación mixto |
| `/api/...` "Could not connect" justo después de iniciar el WS | El WS todavía está arrancando | Esperar `Web service Peluditos activo` |
| Ctrl+C no detiene un componente | Consola en modo selección ("Select…" en el título) | Presionar Esc y luego Ctrl+C, o cerrar la ventana |
| La interfaz no abre desde fuera del servidor | Puerto 3000 cerrado | Regla de firewall de Windows y regla de entrada en Azure (sección 3.7) |
| La Bandeja muestra error de autorización | Falta `VITE_FLOWABLE_PASSWORD` en `Proyecto-UI/.env` | Completar el `.env` y ejecutar `npm run build` |
| Falta la campaña "Navidad" | El script 02 termina con `ROLLBACK` y no deja datos | Usar *Año Nuevo* o *Día del Perro* (script 04), o agregar la fecha en `FechasRelevantes` |
| PowerShell no deja ejecutar scripts | Política de ejecución | Usar `powershell -ExecutionPolicy Bypass -File <script>.ps1` desde CMD |

## 9. Seguridad

- Las contraseñas solo están en los `.env` del servidor y en `flowable-default.properties` (dentro de Tomcat). Ninguno de esos archivos se sube al repositorio.
- La contraseña por defecto de `rest-admin` (`test`) se cambió antes del primer arranque con PostgreSQL. La interfaz ya no tiene una contraseña por defecto en el código.
- El usuario `peluditos_java` solo tiene permisos de lectura y escritura sobre `DB_PeluditosPetChile`.
- Hacia Internet solo están abiertos el 3389 (administración) y el 3000 (interfaz). Flowable, el web service y las bases de datos solo se usan dentro del servidor.
- No comparta capturas que muestren contraseñas o tokens. En el video de instalación se pausó la grabación al escribirlas.

## 10. Limitaciones conocidas

Ver [`Docs/Limitaciones.md`](Limitaciones.md).
