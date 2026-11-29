# Video de instalación en servidor – Entrega 4

- **Enlace:** https://drive.google.com/file/d/1aZxkNcLLAooMlkOnJWEePJdfvq4ehlwV/view?usp=sharing
- **Duración:** 1:20:48
- **Fecha de grabación:** 2026-11-28 y 2026-11-29
- **Presenta:** Christopher Comas Celis
- **Servidor:** VM Windows Server 2022 en Microsoft Azure (Brazil South), IP pública `191.232.199.141`
- **Procedimiento escrito:** [`Docs/Manual-Tecnico.md`](../../Docs/Manual-Tecnico.md) · **Evidencias:** [`Pruebas/Entrega-4/`](../../Pruebas/Entrega-4/README.md)

> El video muestra la instalación real de los programas y luego recorre, explica y enciende cada componente sobre el servidor ya instalado. Las contraseñas nunca se muestran: los archivos se presentan con `findstr`, que oculta esas líneas.

## Contenido (en orden)

| Parte | Contenido |
|---|---|
| 1 | La máquina virtual en Azure: región, tamaño, IP pública, reglas de entrada (3389 y 3000) y apagado automático |
| 2 | Descarga e instalación de los requisitos: Java 21, Git, Node.js, SQL Server Express, SSMS, PostgreSQL, Tomcat, Flowable y driver JDBC |
| 3 | Programas instalados y sus versiones; carpetas del proyecto |
| 4 | SQL Server: puerto fijo 1433, base `DB_PeluditosPetChile`, scripts 01 → 04 → 03 y usuario `peluditos_java` |
| 5 | PostgreSQL: base `flowable_db` y las tablas que crea Flowable |
| 6 | Tomcat y Flowable: `.war` y driver, configuración con PostgreSQL, encendido, versión 7.2.0 y despliegue de los dos BPMN |
| 7 | Web service, worker e interfaz: `.env.example` → `.env`, encendido y verificación (`health`, `fechas-relevantes`, 4 tópicos, `npm run build`) |
| 8 | Firewall del puerto 3000 y prueba desde un equipo externo: lead sin compra con motivo y campaña Día del Perro |
| 9 | Persistencia: datos antes del reinicio, reinicio de la VM, encendido de los componentes y datos después; cierre con limitaciones |
