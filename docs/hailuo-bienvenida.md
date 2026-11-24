# Video de bienvenida de la app · prompts para Hailuo

- **Duración:** 60–70 s en total, 9 tomas de 6–10 s. En Hailuo usa **1080p, 16:9** (o 9:16 si lo quieres vertical para el celular). Hailuo funciona mejor con prompts en inglés.
- **Mismo personaje en todas las tomas:** pega siempre la misma descripción. Mejor aún, usa la opción de imagen de referencia (Subject Reference) con una foto que generes primero.
- **Texto en pantalla, voz y música:** se agregan al editar, por ejemplo en CapCut. Hailuo no escribe texto bien.
- **Pantallas de la app (tomas 5 y 6):** usa grabaciones reales de pantalla del celular, no IA.

**Personaje (pégalo en cada toma):**
> a Latino man in his late 30s, short dark hair, trimmed beard, warm brown skin, wearing a plain olive-green sweater, natural look

| # | Seg | Prompt (inglés) | Voz en off (español) |
|---|-----|-----------------|----------------------|
| 1 | 0–7 | Cinematic wide shot at dawn, [character] standing alone on a mountain ridge above a sea of clouds, looking at the horizon, golden light, soft wind on his sweater, quiet and reflective mood. [Slow push in] | «¿Alguna vez sentiste que puedes dar mucho más de lo que estás viviendo?» |
| 2 | 7–14 | Close-up, night, [character] sitting at a cluttered desk with scattered sticky notes, an open notebook and a phone lighting up with notifications, he rubs his forehead, tired, cool blue light. [Static shot] | «Metas por un lado, notas por otro… y lo que aprendes se pierde.» |
| 3 | 14–20 | Medium shot, early morning, [character] in a calm kitchen picks up his phone, his expression changes from tired to curious, soft warm window light, shallow depth of field. [Slow pan right] | «The Eagle Life une todo en un solo lugar.» |
| 4 | 20–27 | Over-the-shoulder shot of [character] writing three short goals in a notebook next to a cup of coffee, sunrise light on the table, calm focused mood. [Push in] | «Eliges dónde quieres crecer: tu potencial, tu propósito o tu identidad.» |
| 5 | 27–34 | *Grabación de pantalla real:* cuestionario → tu ruta → plan de 90 días. | «Armas un plan de 90 días con un guía con IA que te hace las preguntas correctas.» |
| 6 | 34–41 | *Grabación de pantalla real:* Mi cerebro → metas de 7 días → marcar una meta como cumplida. | «Y avanzas con metas de 7 días: una sola cosa concreta por semana.» |
| 7 | 41–48 | Medium shot, [character] reading a book on a wooden terrace in the morning, he underlines a sentence with a pencil and smiles slightly, gentle breeze, birds in the background. [Slow orbit] | «Lo que lees y piensas queda conectado… incluso sin internet.» |
| 8 | 48–56 | Wide shot, [character] walking up a hill trail at sunrise with a small backpack, steady pace, determined, the sun breaking through the clouds behind him. [Tracking shot] | «No necesitas cambiar todo hoy. Solo dar el siguiente paso.» |
| 9 | 56–64 | Majestic slow-motion shot of a golden eagle soaring above mountain peaks and clouds at sunrise, wings fully open, cinematic, epic but calm. [Tracking shot, then pull out] | «90 días. Una semana a la vez. Elige por dónde empezar.» |

**Cierre (al editar):**
- Logo de The Eagle Life con el texto «Elige por dónde empezar ↓».
- Debajo del video, la app ya muestra los 2 botones: **Empezar mi camino** y **Ya tengo cuenta / Ver la app primero**.

**Música:** piano y cuerdas suaves que crecen hacia la toma 9 (biblioteca de CapCut o una pista libre de derechos).

**Al terminar:**
- Exporta en MP4 (H.264), 1080p y menos de 25 MB.
- Súbelo a `app/fondos/bienvenida.mp4`.
- En `app/config.js` pon `welcomeVideo: "fondos/bienvenida.mp4"`.
