# NicaDict

**Diccionario bilingüe Inglés ↔ Español y estudio con flashcards: 100 % offline, sin anuncios y sin rastreo.**

![Flutter](https://img.shields.io/badge/Flutter-3.41%2B-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.14-0175C2?logo=dart&logoColor=white)
![Android](https://img.shields.io/badge/Android-minSdk%2026-3DDC84?logo=android&logoColor=white)
![Offline](https://img.shields.io/badge/100%25_offline-green)

Aplicación Android desarrollada en **Flutter** para consulta rápida de vocabulario **Inglés ↔ Español**, práctica de frases útiles y repaso espaciado (SM-2) sin conexión a internet. Pensada para uso diario, entrevistas, call center y estudio personal.

## Características

| Sección | Qué hace |
| --- | --- |
| **Buscar** | Búsqueda instantánea con índice FTS4 insensible a acentos (`rapido` encuentra «rápido»), dirección *Auto / EN→ES / ES→EN*, pegado rápido desde portapapeles y ficha léxica académica con categoría gramatical, IPA, definiciones numeradas, sinónimos, ejemplos y audio normal/lento. |
| **Frases** | Frases frecuentes organizadas por categoría (*Call center*, *Entrevistas*, *Trabajo*, *Viajes*, *Vida diaria*) con audio EN/ES, copia y guardado en favoritos. |
| **Estudio** | Flashcards interactivas con volteo 3D y algoritmo de repetición espaciada **SM-2** (*Otra vez*, *Bien*, *Fácil*) sobre tus favoritos o cualquier categoría de frases. |
| **Favoritos** | Dos pestañas organizadas (*Favoritos* e *Historial*) con reproducción de audio, copia rápida, eliminación y reapertura directa de búsquedas recientes. |
| **Ajustes** | Gestión del paquete de diccionario (*Básico* incluido o *Completo* descargable bajo demanda con verificación SHA-256), tema (*Sistema*, *Claro Brisa*, *Oscuro Noche Nica*), acento EN (`US`/`UK`), acento ES (`es-NI`/`es-MX`/`es-ES`), velocidad TTS y acceso a voces del sistema. |

## Privacidad

- **100 % offline**: búsqueda, frases, estudio, favoritos, historial y pronunciación TTS funcionan sin conexión (incluso en modo avión).
- El permiso `INTERNET` se utiliza **únicamente** cuando el usuario solicita manualmente consultar o descargar el paquete completo desde **Ajustes**.
- Sin anuncios, sin cuentas, sin analítica ni telemetría; los datos del usuario permanecen en el dispositivo.

## Contenido

- **Paquete básico incluido (`assets/dictionary_core.db`)**: 60 000 entradas listas para usar sin descargas adicionales.
- **Paquete completo opcional**: 202 980 entradas (~37.5 MB de descarga comprimida, ~91 MB instalado) con verificación SHA-256 e intercambio atómico seguro.

## Requisitos

- [Flutter](https://docs.flutter.dev/get-started/install) (Dart SDK `^3.14.4`)
- Android SDK (`minSdk 26`, `targetSdk 35`)
- JDK 21 (para compilar Gradle)

## Compilar

```bash
flutter pub get
flutter test
flutter run            # en un dispositivo o emulador
flutter build apk --release
```

El APK de publicación queda en:

```text
build/app/outputs/flutter-apk/app-release.apk
```

## Base de datos

El paquete básico incluido vive en:

```text
assets/dictionary_core.db
```

En la primera ejecución se copia al almacenamiento interno de la aplicación y se consulta en modo solo lectura con FTS4. Los favoritos, el historial de búsqueda y el progreso SM-2 se almacenan aparte en `user_data.db` (`sqflite`), por lo que actualizar o revertir el diccionario no afecta tus datos.

## Estructura del proyecto

```text
lib/
├── main.dart                      Punto de entrada y tema reactivo
├── theme/app_theme.dart           Paletas Noche Nica / Brisa y tema M3 editorial
├── data/
│   ├── models.dart                Modelos, normalizador FTS, SM-2 y formatos
│   ├── dictionary_database_provider.dart
│   ├── dictionary_repository.dart Búsqueda FTS4 y prefijos
│   ├── phrases_repository.dart    Frases por categoría
│   ├── user_data_repository.dart  Favoritos, historial y progreso SM-2 (sqflite)
│   ├── user_preferences_repository.dart
│   ├── tts_manager.dart           Cola TTS y resolución de acentos EN/ES
│   └── download/                  Cliente de manifest, red y descarga SHA-256
├── viewmodels/                    ViewModels y grafo AppServices
└── ui/                            RootApp y pantallas Buscar, Frases, Estudio, Favoritos, Ajustes
assets/
└── dictionary_core.db             Base de datos SQLite + FTS4 del paquete básico
test/                              Pruebas unitarias y de widgets
```

## Fuentes de datos

- **Diccionario (Inglés → Español):** [Kaikki.org — English Dictionary (Wiktextract)](https://kaikki.org/dictionary/English/)
- **Frecuencia de palabras (selección del paquete básico):** [hermitdave/FrequencyWords](https://github.com/hermitdave/FrequencyWords) (`en_50k.txt`)

## Notas técnicas

- Canal nativo `nica_dict/tts` en [MainActivity.kt](android/app/src/main/kotlin/com/nicasoph/nicadict/MainActivity.kt) para abrir los ajustes e instalación de voces TTS del sistema.
- Persistencia local con `sqflite` y `shared_preferences`, conservando compatibilidad funcional con la versión nativa Kotlin.

## Licencia

[MIT](LICENSE) © 2026 Alain Ramírez Cabrejas — Desarrollado por **NicaSoph**.
