# Limitaciones conocidas y mejoras futuras – Entrega 4

**Proyecto:** Peluditos Pet Chile · **Versión:** final (Entrega 4) · **Responsable:** Christopher Comas Celis

Este documento declara lo que la solución **no hace** o hace de forma provisoria, para que quien la use o la mantenga lo sepa antes de depender de ella. Cada limitación incluye su impacto y una mejora propuesta.

## 1. Despliegue y operación

| # | Limitación | Impacto | Mejora propuesta |
|---|---|---|---|
| L1 | ✅ **Resuelta el 30-11-2026.** Antes, después de reiniciar el servidor, Tomcat, el web service, el worker y la interfaz se iniciaban a mano. Ahora una **tarea programada de Windows** ejecuta `Scripts-servidor/iniciar-todo.bat` al arrancar y los enciende solos (manual técnico, sección 5.1). | Queda una mejora menor: el arranque usa esperas fijas en vez de comprobar que cada componente esté listo, y las consolas no se ven (la salida queda en archivos `.log`). | Registrar cada componente como servicio de Windows (Tomcat trae `service.bat`; el resto con NSSM), con reinicio automático si se cae. |
| L2 | La interfaz se sirve con `vite preview` por **HTTP**, sin certificado. | El navegador muestra "No es seguro" y el tráfico (incluidos los datos de los clientes) no va cifrado. | Servir la carpeta `dist/` con un servidor web (Nginx o IIS) que actúe como *proxy* hacia `/flowable-rest` y `/api`, con un dominio y un certificado HTTPS. |
| L3 | La VM se mantiene encendida **durante el período de evaluación** (apagado automático desactivado e IP pública estática desde el 30-11-2026), pero depende del crédito de Azure for Students (unos US$ 5–7 diarios). | Una vez terminada la evaluación, la VM se detendrá para no agotar el crédito. | En producción: un servidor o PC del negocio permanente, o una suscripción de pago, con un nombre DNS. |
| L4 | La VM está en **Brazil South** porque la suscripción de estudiante no permite Chile Central ni East US. | Algo más de latencia desde Chile; no afecta el funcionamiento. | Con una suscripción comercial, usar la región Chile Central. |
| L5 | **Un solo servidor** para todos los componentes, con respaldos manuales (manual técnico, sección 7). | Si falla el servidor, la solución queda detenida hasta restaurarlo. | Respaldos programados de las dos bases y, si el negocio crece, separar las bases de datos en un servicio administrado. |

## 2. Seguridad

| # | Limitación | Impacto | Mejora propuesta |
|---|---|---|---|
| L6 | La interfaz **no pide inicio de sesión**: cualquiera que conozca la dirección puede usarla. | En un entorno real, una persona ajena podría ver o modificar leads y tareas. | Agregar inicio de sesión (por ejemplo, con los usuarios de Flowable o un proveedor de identidad). |
| L7 | La interfaz llama a Flowable con un usuario técnico (`rest-admin`). Su contraseña viene del `.env`, **no del código**, pero Vite la **incorpora al JavaScript compilado** (toda variable `VITE_` llega al navegador). | Quien abra las herramientas del navegador puede ver esa credencial. El puerto 8080 de Flowable no está abierto a Internet, pero Flowable sí es alcanzable a través del *proxy* de la interfaz (`/flowable-rest`), así que con esa credencial se podría usar su API. Es aceptable para la demostración, no para datos reales. | Mover las llamadas a Flowable a un servicio intermedio (*backend for frontend*) que guarde la credencial en el servidor, junto con el inicio de sesión de L6. |

## 3. Funcionalidad

| # | Limitación | Impacto | Mejora propuesta |
|---|---|---|---|
| L8 | Cuando un lead compra y se registra como cliente, queda con `acepta_comunicaciones = 0`: la interfaz **no pregunta el consentimiento** al cerrar la venta. | Los clientes que vienen de leads **no aparecen en las campañas** del Proceso 2 hasta que alguien cambie ese dato en la base. Es el comportamiento correcto por privacidad, pero limita las campañas. | Agregar la pregunta "¿Acepta recibir ofertas?" en la tarea de cierre y enviarla al web service. |
| L9 | Las **fechas de campaña** (Navidad, cumpleaños de mascotas, etc.) solo se agregan en SQL Server, tabla `FechasRelevantes`. | La emprendedora depende de alguien técnico para crear una campaña nueva. | Pantalla de administración de fechas en la interfaz, con su endpoint en el web service. |
| L10 | Cada oportunidad guarda **un solo resultado** (Ganada o Sin compra) con un comentario. No hay historial de varios contactos por oportunidad. | Si a un cliente se le contacta más de una vez en la misma campaña, solo queda el último resultado. | Tabla de seguimientos de oportunidades (similar a `Seguimientos` de los leads) y su vista en la interfaz. |
| L11 | El registro de interesados es **manual**: no hay integración con Instagram, WhatsApp ni la tienda web (decisión de alcance del MVP). | La emprendedora debe copiar los datos de cada consulta. | Integración con la API de WhatsApp Business o formularios web que inicien el proceso automáticamente. |
| L12 | En el servidor no existe la fecha **Navidad**: venía en el script `02_Inserciones_Prueba.sql`, que termina con `ROLLBACK`. Las campañas de demostración usan *Año Nuevo* y *Día del Perro* (script 04). | Ninguno en el funcionamiento; solo hay que tenerlo presente al hacer la demostración. | Agregar Navidad 2026 en el script 04 si se quiere usar en una demostración futura. |

| L13 | En la bandeja, el campo **"Comentario del contacto"** no se limpia al pasar de una tarea "Contactar cliente" a la siguiente. En la prueba del 29-11, la oportunidad de Diego (Sin compra) quedó con el comentario escrito para Camila. | Si la emprendedora no borra el texto, un cliente puede quedar con el comentario de otro. | Limpiar el formulario de la tarea al completarla o al seleccionar otra tarea en la bandeja. |

## 4. Qué sí quedó resuelto en la Entrega 4

Para contrastar con las limitaciones declaradas en la Entrega 3:

- Los componentes **arrancan solos** al encender o reiniciar el servidor (tarea programada), y la solución queda **disponible en una IP fija**.

- La interfaz ya no corre con el servidor de desarrollo: se **compila** (`npm run build`) y se sirve la versión de producción.
- Los **cuatro componentes** leen su configuración desde `.env` y traen `.env.example`. Se eliminó la última contraseña escrita en el código (`'test'` en la interfaz).
- La solución está **desplegada en un servidor en la nube** y se usa desde fuera de él.
- Se verificó la **persistencia después de reiniciar el servidor completo** ([`Pruebas/Entrega-4/`](../Pruebas/Entrega-4/README.md)).
