# LexArena

LexArena combina el catálogo de Supabase con preguntas, términos y casos incluidos en `lexarena_content.js`. Los archivos `lexarena_content.js` y `lexarena_mascot.js` deben publicarse junto a `lexarena_v3.html` e `index.html`.

## Jugar

Entra con tu cuenta habitual. En Aprender puedes practicar gratis con tarjetas o iniciar una prueba cronometrada. En Jugar encontrarás juicios, duelos y rondas con preguntas nuevas. Las rondas con IA permiten elegir materia y tema. Cada solicitud puede consumir saldo de OpenRouter.

Los sellos sirven para accesorios y energía. La primera ronda de cada modalidad del día da dos sellos y cada tres rondas se puede ganar uno adicional, hasta doce diarios por práctica. El regalo diario y los ascensos también entregan sellos. La energía recupera una unidad cada quince minutos y ofrece una recarga diaria gratuita. Los ascensos de liga se producen al alcanzar la meta y conservan los puntos sobrantes.

## Generación con OpenRouter

La función `supabase/functions/generate-questions/index.ts` solicita cinco preguntas en español con respuestas, explicaciones y referencias sugeridas. Revisa las referencias con la normativa vigente. El modelo predeterminado es `openai/gpt-4.1-mini`. Puedes cambiarlo mediante `OPENROUTER_MODEL`.

Para activar la función en el proyecto de Supabase, configura `OPENROUTER_API_KEY` como secreto del proyecto y despliega la función. Con Supabase CLI, después de iniciar sesión y vincular el proyecto, puedes usar

```sh
supabase functions deploy generate-questions --project-ref hhqheasrzozyaudbeffi
```

Configura el secreto desde el panel de Supabase o mediante un archivo de entorno local excluido de Git. El valor debe ser la clave de OpenRouter. No lo incluyas en HTML ni en archivos JavaScript publicados. La generación requiere conexión y una sesión de LexArena. Si no está disponible, el banco de estudio sigue funcionando.

Las referencias generales del material se basan en el Código Civil boliviano, la Constitución Política del Estado, el Código de Procedimiento Penal y la Ley 2341 de Procedimiento Administrativo. Revisa cambios normativos antes de usar el material en un examen.

## Música

La barra de música se puede abrir y minimizar sin detener la reproducción. Para usar archivos propios con permiso de reproducción en la web, agrégalos al proyecto y escribe sus rutas en `lexarena_music.js`. La primera pista será la primera en sonar. Publica también ese archivo y los audios junto a la página.

```js
window.LEXARENA_MUSIC_TRACKS = [
  { title: "Mice on Venus", src: "./assets/music/mice-on-venus.mp3" },
];
```

Sin archivos locales se muestra el reproductor oficial de Bandcamp. Los navegadores pueden bloquear el sonido automático hasta que la persona interactúe con la página. Con archivos locales, LexArena vuelve a intentarlo al interactuar.
