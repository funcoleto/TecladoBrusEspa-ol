# Teclado Brus (iOS + tinyasr)

App iOS de transcripción de voz offline con [tinyasr](https://github.com/dkaraush/tinyasr): dictado en vivo, transcripción de archivos de audio, recepción de audios compartidos desde otras apps, traducción de texto con el framework `Translation` de Apple y un teclado propio en español.

## ⬇️ Descargar la IPA

**[📥 Descargar Teclado Brus.ipa](./Teclado%20Brus.ipa)** (~35 MB, incluye la app, el teclado y la Share Extension)

> La IPA está firmada con el equipo de desarrollo del proyecto (*development*), así que solo se instala en dispositivos registrados en ese equipo. Para otro dispositivo o desde otra cuenta: abre el proyecto en Xcode, elige tu *Team* en los tres targets y genera tu propia IPA (o re-fírmala con tu herramienta de sideload habitual).

## Características

### App principal (`Teclado Brus`)

- **Dictado en vivo** con el botón **Dictar (tinyasr)**. Selector de idioma de reconocimiento **ES / EN / IT / PT** (los que trae el modelo `en-es-it-pt.tzf`; tinyasr exige un idioma por sesión y no lo adivina). La elección se recuerda entre sesiones.
- **Cajetín de texto editable**: el texto dictado/transcrito se puede seleccionar, editar, copiar (**Copiar**) y borrar (**Borrar**).
- **Importar audio**: transcripción offline de archivos (`.m4a`, `.mp3`, `.wav`, etc.) desde el botón **Audio**, en segundo plano y con barra de progreso.
- **Recibir audios de otras apps** (Share Extension): comparte un audio desde Archivos, mensajería, notas de voz… a **Teclado Brus** y la app lo transcribe; también aparece en *Abrir en…* por los tipos de documento de audio declarados.
- **Traducir texto** entre **ES, EN, IT, PT, FR y DE** con selectores de **Origen** y **Destino**, botón ⇄ para intercambiarlos y botón **Traducir**. Mientras traduce, el botón pasa a **Cancelar** para abortar al momento; además hay un watchdog de 30 s que desbloquea la UI si la sesión no responde. Requiere iOS 18+ y puede descargar el paquete de idioma la primera vez.
- **Compartir** el texto resultante con cualquier app (y pegarlo con el teclado que prefieras; el teclado nativo de iOS no se modifica — iOS no permite a terceros añadir barras ni filas a un teclado ajeno).

### Teclado propio (`TecladoBrusKeyboard`)

Teclado QWERTY en español opcional, con:

- **5.ª fila (superior)**: botón **OK** para esconder el teclado, campo de texto para previsualizar/editar el dictado y botón **Voz** a la derecha.
- **4.ª fila de números** y páginas de símbolos (`123`, `#+=`), acceso rápido a tildes y signos (`áéí`), panel de **Emojis**, cambio de teclado (🌐), `Espacio` e `Intro`.

## Targets del proyecto

| Target | Tipo | Qué hace |
|---|---|---|
| `Teclado Brus` | App | Dictado, importación y transcripción de audios, traducción, cajetín editable |
| `TecladoBrusKeyboard` | App Extension (teclado) | El teclado propio; su botón **Voz** abre la app (`tecladobrus://dictate`) y recoge el texto del App Group |
| `TecladoBrusShare` | App Extension (share) | Recibe audios compartidos, los deja en el `Inbox/` del App Group y abre la app para transcribirlos |

Los tres targets comparten el App Group `group.com.desarrolloswebapp.Teclado-Brus`.

## Compilar desde Xcode

1. Abre `Teclado Brus.xcodeproj` en Xcode.
2. En **Signing & Capabilities**, elige tu *Team* en los tres targets (`Teclado Brus`, `TecladoBrusKeyboard`, `TecladoBrusShare`) y verifica que los tres tengan activo el App Group `group.com.desarrolloswebapp.Teclado-Brus`.
3. Selecciona el esquema **Teclado Brus** y pulsa **Run (⌘R)** en tu iPhone (la traducción y el dictado real funcionan en dispositivo; en el Simulador el framework `Translation` puede no estar disponible).
4. Para generar una IPA: *Product > Archive* y exporta con *Development* (o el método que necesites).

## Activar el teclado propio en iOS

1. Instala y abre la app **Teclado Brus** al menos una vez.
2. Ve a **Ajustes > General > Teclado > Teclados > Añadir nuevo teclado > Teclado Brus**.
3. Vuelve a la lista de teclados, toca **Teclado Brus** y activa **Permitir acceso completo** (necesario para que el teclado reciba el texto dictado desde la app vía App Group).
4. Cambia a él con la tecla 🌐 en cualquier campo de texto.

Si no aparece en la lista: cierra Ajustes por completo y vuelve a abrirlo; confirma que el *Team* y el App Group están bien en los tres targets.

## Notas

- **Micrófono**: por seguridad, las extensiones de teclado no pueden acceder directamente al micrófono. Al pulsar **Voz** en el teclado, este abre la app contenedora para grabar/transcribir y guarda el resultado en el App Group; al volver al teclado, el texto aparece en su campo superior para insertarlo.
- **Share Extension**: los límites de memoria/tiempo de las extensiones hacen arriesgado transcribir dentro de la extensión (el modelo pesa ~39 MB), así que esta solo copia el audio al App Group y abre la app, que lo transcribe en segundo plano. Si iOS no abre la app automáticamente, ábrela a mano: recogerá el audio pendiente del `Inbox/`.
- **Idiomas**: el reconocimiento de voz depende del selector ES/EN/IT/PT; la traducción de texto (framework de Apple) admite además FR y DE.
