# Acceso con usuario y contraseña

Este acceso no utiliza Supabase Auth. Las contraseñas se reciben por HTTPS en una Edge Function y se guardan con hash bcrypt; la clave `service_role` solo se configura en Supabase y nunca se publica en la web. El registro no solicita correo, así que todavía no existe recuperación de contraseña. El token de acceso solo vive en memoria; al recargar la página, hay que volver a iniciar sesión.

1. Instala Supabase CLI e inicia sesión:

   ```sh
   supabase login
   supabase link --project-ref hhqheasrzozyaudbeffi
   ```

2. Ejecuta `supabase db push` para aplicar la migración.
3. Configura el origen permitido y publica la función:

   ```sh
   supabase secrets set LEXARENA_ALLOWED_ORIGINS=https://kouhhz.github.io
   supabase functions deploy lexarena-api
   ```

Los usuarios deben tener de 3 a 20 caracteres (letras sin tilde, números o `_`); las contraseñas deben tener al menos 8 caracteres. La base limita los intentos de acceso y la creación repetida de cuentas.

Para probar abriendo `lexarena_v3.html` directamente como archivo local, activa temporalmente el origen opaco `null`:

```sh
supabase secrets set LEXARENA_ALLOW_FILE_ORIGIN=true
supabase functions deploy lexarena-api
```

No dejes esta opción activa en producción. La URL publicada ya usa un origen normal y queda permitida por `LEXARENA_ALLOWED_ORIGINS`.

Después de probar localmente, desactívala y vuelve a publicar la función:

```sh
supabase secrets set LEXARENA_ALLOW_FILE_ORIGIN=false
supabase functions deploy lexarena-api
```
