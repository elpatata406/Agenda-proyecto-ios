# Agenda – calendario, tareas, gimnasio y ciclo para iPhone

App nativa (SwiftUI, iOS 16 o superior) con siete secciones y los ajustes en el engranaje de "Hoy":

- **Hoy**: resumen del día, progreso de tareas, acceso directo a dinero y nutrición, agenda, vencidas, próximos eventos y el entreno que toca.
- **Agenda (Calendario)**: vista mensual con puntos de colores y detalle del día.
- **Tareas**: pendientes, hoy y hechas; categorías, búsqueda, subtareas, prioridad, fecha, hora y avisos.
- **Gimnasio**: plan semanal (rutina por día, ejercicios, series, repeticiones, peso y descanso), plantillas, modo entrenamiento con temporizador de descanso e historial.
- **Ciclo**: seguimiento de la regla, fases, ovulación, ventana fértil y probabilidad estimada de embarazo, registro diario y bloqueo con Face ID.
- **Dinero**: control financiero estilo **Soldi** (gastos, ingresos, transferencias, múltiples carteras, categorías y subcategorías, presupuestos, movimientos recurrentes, recibos y gráficos) + **recuento de efectivo** por billetes y monedas.
- **Nutrición**: contador de calorías, proteínas, grasas, carbohidratos, fibra, **11 vitaminas y 6 minerales** mediante **foto del plato** (estimación geométrica/volumétrica de gramos reales con IA Visión de Gemini o modo local offline con Apple Vision, basado en datos reales **USDA FoodData Central / BEDCA** y **VRN de la EFSA**), más escáner de código de barras (Open Food Facts).

Todo se guarda en el propio iPhone. No hay cuentas ni servidores propios; solo la lectura de fotos con Gemini (opcional) y la consulta de códigos de barras en Open Food Facts usan internet.

---

## Novedades de esta versión

- **Diseño Liquid Glass**: tarjetas, botones, cabeceras y barra de pestañas flotante de vidrio líquido sobre un fondo que cambia de color con cada sección. En iPhone con iOS 26 usa el vidrio real del sistema; en versiones anteriores, un cristal translúcido equivalente. Icono nuevo de cristal (claro, oscuro y tintado).
- **Nutrición / clave de Gemini arreglada**: la app usaba `gemini-2.5-flash` y `gemini-2.5-pro`, que Google ya no ofrece a cuentas nuevas (daba error 404 aunque la clave fuera buena). Ahora usa por defecto los modelos Flash gratuitos actuales y cambia sola de modelo si uno falla.
- **Ciclo con porcentajes**: cada día muestra su porcentaje de probabilidad de embarazo y luego el texto, y hay una gráfica de barras con todos los días del ciclo.

## Clave de Gemini gratis (Nutrición)

1. Entra en https://aistudio.google.com/apikey con tu cuenta de Google y pulsa **Crear clave de API**. No pide tarjeta.
2. En la app: **Nutrición → ajustes (engranaje) → Pegar la clave del portapapeles** (o escríbela; el ojito la muestra).
3. Deja el modelo en **Automático** y pulsa **Probar conexión con Gemini**. Debe salir "Conexión verificada".
4. Pulsa **Guardar**.

Notas: fuera de la UE, el EEE, Suiza y Reino Unido, Google puede usar lo que envías en el plan gratuito para mejorar sus productos; dentro de esas zonas se aplican las condiciones del plan de pago, que no lo hacen (según los términos de Gemini API). Si prefieres no enviar nada, deja la clave vacía y la app analiza en tu iPhone. El plan gratuito tiene un límite diario por modelo; con «Automático» la app pasa a otro modelo cuando se agota. La clave se guarda en el archivo de datos del iPhone y **va incluida en las copias de seguridad**: no las compartas.

---

## Modo gimnasio

1. Entra en **Gimnasio** y elige un día en la tira de la semana (L M X J V S D).
2. Pulsa **Crear rutina**: nombre, ejercicios (elige de la lista o escribe el tuyo), series, repeticiones, peso y descanso. Puedes reordenar y borrar.
3. También puedes marcar un día como **descanso** o cargar una **plantilla** desde el menú ⋯ (cuerpo completo, torso/pierna, empuje/tirón/pierna).
4. **Empezar entrenamiento**: marca cada serie al terminarla, arranca el descanso automáticamente, ajusta el peso con + y −, y al terminar se guarda en el historial (duración, series y volumen). La pantalla no se apaga durante el entreno.

## Ciclo

1. Entra en **Ciclo** y pulsa **Añadir mi última regla** (cuantas más reglas anteriores añadas en el engranaje, mejores serán las predicciones).
2. La app calcula tu ciclo medio, la próxima regla, la ovulación y la ventana fértil. Con dos o más reglas usa tus promedios.
3. Toca un día del calendario para ver su fase y la probabilidad estimada, y pulsa **Registrar** para anotar flujo, síntomas, ánimo, relaciones **con o sin protección** y notas.
4. Si registras relaciones sin protección en días de probabilidad media o alta, aparece un aviso con qué hacer si la regla se retrasa.
5. En el engranaje del ciclo: ajustes de duración, **bloqueo con Face ID o código**, avisos discretos y borrado de datos.

**Cómo se calcula:** ovulación = próxima regla menos la fase lútea (14 días por defecto); ventana fértil = los 6 días que terminan en la ovulación. El porcentaje de cada día parte de las cifras del estudio de Wilcox y cols. (NEJM, 1995: de un 10 % cinco días antes de la ovulación a un 33 % el día de la ovulación) ajustadas a la incertidumbre de la ovulación prevista, que baja cuanto más ciclos regulares registres. Por eso el máximo ronda el 15–17 % y casi nunca llega al 30 % del estudio.

**Límites importantes:** es el método del calendario. La ovulación real varía de un mes a otro, incluso con ciclos regulares, así que **no sirve como método anticonceptivo** ni sustituye a un profesional sanitario. Solo el preservativo reduce además el riesgo de infecciones de transmisión sexual.

---

## Cómo conseguir el .ipa (sin Mac)

GitHub compila la app por ti en un Mac en la nube. Es gratis.

1. Crea una cuenta en https://github.com (si no tienes).
2. Pulsa **New repository**, ponle un nombre (por ejemplo `agenda`) y créalo. Puede ser privado.
3. Sube **todo el contenido de esta carpeta** al repositorio:
   - **Add file → Upload files** y arrastra los archivos y carpetas.
   - Asegúrate de que sube también la carpeta oculta `.github` (en Mac, `Cmd + Mayús + .` muestra los archivos ocultos).
   - Si `.github` no se sube: **Add file → Create new file**, escribe como nombre `.github/workflows/build-ipa.yml` y pega el contenido de ese archivo.
   - Si ya tenías una versión anterior, sube los archivos de nuevo y acepta sobrescribir.
4. Ve a **Actions**. La compilación arranca sola (si no, "Compilar IPA" → **Run workflow**). Tarda unos 5 minutos.
5. Cuando termine en verde, descarga `Agenda.ipa` desde **Releases** (barra lateral derecha) o desde **Artifacts → Agenda-ipa**.

Si sale en rojo, abre el paso que falló, copia el error y pásamelo para corregirlo.

### Si tienes un Mac con Xcode

```
brew install xcodegen
xcodegen generate
open Agenda.xcodeproj
```

---

## Instalarla en el iPhone con Sideloadly

1. **Windows**: instala iTunes e iCloud descargados de la web de Apple (no de la Microsoft Store). **Mac**: no hace falta nada más.
2. Instala Sideloadly desde https://sideloadly.io
3. Conecta el iPhone por cable, desbloquéalo y pulsa **Confiar**.
4. Abre Sideloadly, arrastra `Agenda.ipa` y escribe tu Apple ID.
5. Pulsa **Start** e introduce la contraseña.
6. En el iPhone: **Ajustes → General → VPN y gestión de dispositivos** → tu Apple ID → **Confiar**.
7. Activa **Ajustes → Privacidad y seguridad → Modo desarrollador** (aparece tras el primer intento de instalación; el iPhone se reinicia).
8. Abre **Agenda**.

### Cosas a tener en cuenta

- Con un Apple ID gratuito la app **caduca a los 7 días**. Reinstala el mismo `.ipa` con el mismo Bundle ID y los datos se conservan.
- Sideloadly tiene una opción de auto-actualización (ordenador encendido y en la misma wifi); revísala en su web.
- Cuentas gratuitas: unas 3 apps activas y unos 10 identificadores de app por semana.
- **Copias de seguridad**: Ajustes (engranaje de "Hoy") → Exportar copia. Incluye agenda, tareas, gimnasio y ciclo, así que guárdala en un sitio privado. Los datos también están en la app Archivos → En mi iPhone → Agenda.

---

## Personalizar

- Nombre de la app: `Config/Info.plist` → `CFBundleDisplayName`.
- Identificador: `project.yml` → `PRODUCT_BUNDLE_IDENTIFIER`.
- Colores: `Agenda/Theme.swift`. Categorías: `Agenda/Models.swift`.
- Ejercicios y plantillas: `Agenda/Gimnasio.swift`.
- Icono: `Agenda/Assets.xcassets/AppIcon.appiconset/` (`icon.png`, `icon-dark.png` e `icon-tinted.png`, 1024×1024).
- Modelos de Gemini: `ModeloGemini` en `Agenda/AnalizadorFotoComida.swift`.

## Estructura

```
project.yml              Definición del proyecto (XcodeGen)
Config/Info.plist        Información de la app (Face ID, cámara y galería)
.github/workflows/       Compilación automática del .ipa
Agenda/
  Models.swift           Eventos, tareas, categorías
  Gimnasio.swift         Rutinas, ejercicios, plantillas
  Ciclo.swift            Datos del ciclo y motor de predicción
  Dinero.swift           Carteras, movimientos, presupuestos, monedas y arqueos
  Nutricion.swift        Modelos nutricionales, micronutrientes y metas EFSA/ISSN
  NutricionDB.swift      Tabla real USDA FoodData Central / BEDCA por 100 g
  AnalizadorFotoComida.swift  Estimación por foto (Gemini Vision + Apple Vision + OpenFoodFacts)
  Almacen.swift          Guardado en disco, consultas, avisos y bloqueo
  AlmacenFotos.swift     Almacenamiento local de fotos de comidas y tickets
  HoyView / CalendarioView / TareasView / AjustesView
  GimnasioView.swift     Plan semanal, modo entrenamiento, editor
  CicloView.swift        Anillo, calendario, registro diario, ajustes
  DineroView.swift       Panel estilo Soldi, gráficos, presupuestos y conteo de efectivo
  NutricionView.swift    Contador por foto, gramos, vitaminas/minerales y tendencia
  Editores.swift         Formularios de evento y tarea
  Components.swift       Tarjetas y piezas reutilizables
  Theme.swift            Colores, fondo, formatos de fecha, moneda y números
```
