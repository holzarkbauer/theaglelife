// Conexión con Supabase. Esta llave es pública (publishable); lo que protege
// los datos de cada usuario son las reglas creadas con los archivos .sql.
window.APP_CONFIG = {
  supabaseUrl: "https://cvuiupvqtmcgdssxdpbx.supabase.co",
  supabaseAnonKey: "sb_publishable_tD4_KzP1sTotUqAopREPeg_ITC43LRX",

  // Pagos con Culqi: pega aquí tu LLAVE PÚBLICA (pk_test_… para probar, pk_live_… en producción).
  // Vacía = los botones de pago dicen "Pagos disponibles pronto".
  culqiPublicKey: "",
  currency: "USD",     // moneda que aparece primero: "USD" o "PEN". El usuario puede cambiar a soles al pagar.

  // Mercado Pago: ponlo en true cuando publiques las funciones «mercadopago» y «mp-webhook»
  // y guardes MP_ACCESS_TOKEN en Supabase → Edge Functions → Secrets.
  mercadoPago: false,

  // Enlace a la comunidad (grupo de WhatsApp, Telegram, Skool…). Lo ven los planes Bootcamper o superiores.
  communityUrl: "",

  // Entrar con redes: agrega "google" y/o "facebook" cuando el proveedor esté activado en
  // Supabase → Authentication → Sign In / Providers. Ej.: oauth: ["google", "facebook"]
  oauth: [],

  // Video de bienvenida (antes del cuestionario). Pega aquí la dirección de un .mp4 (ej. "fondos/bienvenida.mp4").
  // Vacío = se muestra un video de montaña con frases que explican la app.
  welcomeVideo: "",

  // Video de ventas (VSL de unos 3 minutos) para la portada («Ver el video») y theaglelife.com/landing.
  // Vacío = video de paisaje con frases que explican la app.
  vslVideo: "",
  // Novedad (ventana emergente al entrar). Sube el video a app/fondos/ y escribe la ruta, ej. "/app/fondos/club-lectura.mp4".
  // Cambia newsId cada vez que publiques una novedad nueva para que vuelva a mostrarse a todos.
  newsVideo: "",
  // Lo normal es subir el video y editar estos textos desde el Backoffice → Contenido → Portada y novedades.
  newsId: "hoy-es-tiempo-1",
  newsTitle: "Hoy es tiempo de cambiar",
  newsText: "Corres todo el día, cumples con todo… y aun así sientes que no estás sembrando nada que perdure para tu familia. El segundo mejor momento para plantar ese árbol es hoy.",
  newsCta: "Empiezo hoy",
  newsLink: ""
};
