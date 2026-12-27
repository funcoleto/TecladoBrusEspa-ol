# Teclado Brus (iOS + tinyasr)

Teclado personalizado para iOS en español con fila superior de números y una quinta fila dedicada al dictado por voz offline mediante [tinyasr](https://github.com/dkaraush/tinyasr).

## Características

- **5.ª fila (superior)**: Botón **OK** a la izquierda para esconder el teclado, campo de texto para previsualizar/editar el dictado y botón **Voz** (`tinyasr`) a la derecha.
- **4.ª fila**: Números `1 2 3 4 5 6 7 8 9 0`.
- **Filas 1–3 y barra inferior**:
  - Teclado QWERTY en español (`ñ`, `⇧`, `⌫`).
  - Páginas de símbolos completas (`123` y `#+=`), acceso rápido a tildes y signos (`áéí`: `á é í ó ú ü ¿ ¡ « »`), panel integrado de **Emojis** (`😊`), cambio de teclado (`🌐`), `Espacio` e `Intro`.
- **App contenedora (`Teclado Brus`)**:
  - Cajetín de texto editable (`TextEditor`) para seleccionar, copiar, editar y borrar el texto dictado, con botones rápidos de **Copiar** y **Borrar**.
  - **Importar audio**: Transcripción offline de archivos de audio (`.m4a`, `.mp3`, `.wav`, etc.) con `tinyasr`.
  - **Traducción ES → EN**: Traducción local de español a inglés mediante el framework `Translation` de Apple (iOS 18+).
- **Reconocimiento de voz offline**: Usa `TinyASR.xcframework` con el modelo `en-es-it-pt.tzf` y `silero_vad.onnx` en español (`"es"`).

## Por qué puede no aparecer en Ajustes > Teclados

Si **Teclado Brus** no aparece en **Ajustes > General > Teclado > Teclados > Añadir nuevo teclado**:

1. **Firma (Signing & Capabilities)**:
   - Abre `Teclado Brus.xcodeproj` en Xcode.
   - Selecciona el target **Teclado Brus** y en **Signing & Capabilities** elige tu *Team* (cuenta de Apple Developer).
   - Selecciona el target **TecladoBrusKeyboard** y elige el **mismo Team**.
   - Verifica que ambos targets tengan el **App Group** `group.com.desarrolloswebapp.Teclado-Brus` activo.
2. **Ejecuta la app principal**:
   - Selecciona el esquema **Teclado Brus** (no `TecladoBrusKeyboard`) y pulsa **Run (⌘R)** en tu iPhone o Simulador.
   - La app debe instalarse y abrirse al menos una vez para que iOS registre la extensión del teclado.
3. **Reinicia Ajustes si es necesario**:
   - Cierra la app **Ajustes** del iPhone/Simulador y vuelve a abrir **Ajustes > General > Teclado > Teclados > Añadir nuevo teclado**.
4. **Permite acceso completo**:
   - Una vez añadido **Teclado Brus**, tócalo en la lista de teclados y activa **Permitir acceso completo** para que el teclado pueda recibir el texto dictado desde la app mediante el App Group.

## Nota sobre el micrófono en iOS

Por restricciones de seguridad de iOS, las extensiones de teclado (`UIInputViewController`) no pueden acceder directamente al micrófono. Al pulsar **Voz** en la 5.ª fila, el teclado abre la app contenedora (`tecladobrus://dictate`) para grabar y transcribir con `tinyasr`, y guarda el resultado en el App Group compartido para insertarlo al volver al teclado.
