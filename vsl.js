/* Reproductor del video de ventas (VSL).
   Si en /app/config.js hay vslVideo (o welcomeVideo), se reproduce ese video.
   Mientras no exista, muestra un video de paisaje con frases que explican la app. */
window.EagleVSL=function(box,v,cap,opts){var C=window.APP_CONFIG||{},src=C.vslVideo||C.welcomeVideo||"",timer=null,i=0;
  var CAPS=(opts&&opts.caps)||["¿Sientes que puedes dar mucho más de lo que hoy estás viviendo?","No es falta de ganas: es que todo vive separado. Tus metas, tus notas, lo que aprendes.","The Eagle Life lo une en un solo lugar.","Eliges dónde crecer: tu potencial, tu propósito o tu identidad.","Armas un plan de 90 días con ayuda de un guía con IA.","Y avanzas con metas de 7 días: una sola cosa concreta por semana.","Lo que lees y piensas queda conectado en tu segundo cerebro.","90 días. Una semana a la vez. Empieza gratis hoy."];
  function captions(){cap.textContent=CAPS[0];cap.classList.add("on");i=0;clearInterval(timer);timer=setInterval(function(){cap.classList.remove("on");setTimeout(function(){i++;if(i>=CAPS.length){clearInterval(timer);cap.classList.remove("on");box.classList.remove("playing");v.pause();return}cap.textContent=CAPS[i];cap.classList.add("on")},500)},4200)}
  function play(){if(box.classList.contains("playing")){if(src){v.paused?v.play():v.pause()}return}
    box.classList.add("playing");
    if(src){v.src=src;v.controls=true;v.play().catch(function(){})}
    else{v.src="/app/fondos/c05.mp4";v.muted=true;v.loop=true;v.play().catch(function(){});captions()}}
  box.addEventListener("click",play);box.addEventListener("keydown",function(e){if(e.key==="Enter"||e.key===" "){e.preventDefault();play()}});
  return{play:play}};
