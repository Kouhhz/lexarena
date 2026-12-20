# Acceso con usuario y contraseña

El registro usa funciones RPC de Postgres directamente; no requiere Supabase Auth ni Edge Functions. Las tablas permanecen privadas con RLS y las funciones validan las credenciales, guardan las contraseñas con bcrypt y devuelven sesiones opacas. El cliente solo usa la clave pública `anon`; nunca expongas `service_role`.

Como ya aplicaste la migración inicial, aplica también `20261218030000_lexarena_public_account_rpc.sql` desde **Supabase Dashboard → SQL Editor** para permitir que el rol `anon` invoque únicamente estas funciones. Ejecuta `20261218035000_lexarena_public_catalog_read.sql` para que la página pueda leer los catálogos (solo lectura pública). Si tus tablas siguen vacías, ejecuta una vez `20261218040000_lexarena_catalog_starter_content.sql` para cargar el contenido inicial. Luego publica `lexarena_v3.html` en GitHub Pages. La generación opcional de preguntas usa una Edge Function. Consulta el README de la raíz para desplegarla y configurar OpenRouter.

Los usuarios deben tener de 3 a 20 caracteres (letras sin tilde, números o `_`); las contraseñas deben tener al menos 8 caracteres. Sin correo no hay recuperación de contraseña. El token vive solo en memoria; al recargar, hay que volver a iniciar sesión.

La llamada directa desde el navegador no puede verificar la IP del jugador. El límite por cliente usa un identificador aleatorio de la sesión de la página y, por tanto, se puede evadir; las tablas y contraseñas no quedan expuestas, pero la protección contra creación automatizada de cuentas es menor que con una Edge Function.
