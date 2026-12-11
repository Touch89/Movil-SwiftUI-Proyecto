# SRTest — Explorador de speedruns

**Equipo:** `[PENDIENTE: nombre del equipo]`
**Integrantes:**
- Emilio Campos Daguer
- Dulmy Anahi Tamayo Briceño
- Anderson Guillermo Piña


App iOS nativa (Swift + SwiftUI) para explorar los juegos recientes de [speedrun.com](https://www.speedrun.com), ver el **ranking** de cada categoría, guardar **favoritos** y administrar el perfil. Incluye registro e inicio de sesión reales con Firebase y publicidad con Google AdMob (anuncios de prueba).

## Requisitos

- Xcode 16 o superior (desarrollada y probada con Xcode 27.2).
- iOS 17.0 o superior (simulador iPhone).
- **Conexión a Internet**: catálogo, ranking, Firebase y anuncios.

## Cómo ejecutar

1. Descomprime el ZIP y abre `ios/SRTest.xcodeproj` en Xcode.
2. Espera a que Swift Package Manager descargue las dependencias (la primera vez tarda unos minutos). Las versiones están fijadas en `ios/SRTest.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved`.
3. Elige el esquema **SRTest** y un simulador de iPhone (por ejemplo iPhone 16).
4. Pulsa **Run** (⌘R).

No hace falta configurar nada más: `ios/SRTest/GoogleService-Info.plist` ya está incluido y apunta al proyecto de Firebase del equipo (Authentication y Firestore activos).

### Acceso para la revisión

| | |
|---|---|
| **Con cuenta propia** | Pulsa **Crear cuenta** en la pantalla de inicio y regístrate con cualquier correo y una contraseña de 6 caracteres o más. No hace falta verificar el correo; entra directo a la app con perfil, favoritos y todo lo demás. |
| **Sin cuenta** | Botón **Entrar como invitado** (o usuario `admin` / contraseña `123`): ve el catálogo y el ranking, pero no puede guardar favoritos ni editar perfil. |

Las cuentas que se creen solo dan acceso a esta app y a sus propios datos (las reglas de Firestore limitan cada usuario a su documento).

## Pantallas y funcionalidades

| Pantalla | Qué hace |
|---|---|
| Splash | Logo animado; abre la sesión guardada o el Login. |
| Login | Correo y contraseña con Firebase Auth; enlaces a Registro y a Recuperar contraseña; acceso de invitado. |
| Registro | Nombre, correo, contraseña y confirmación con validaciones; crea el usuario y su perfil en Firestore (`users/{uid}`). |
| Recuperar contraseña | Envía el correo de restablecimiento real; el mensaje es neutro y no revela si la cuenta existe. |
| **Inicio** (Dashboard) | "Hola, {nombre}", contadores de juegos y favoritos, accesos rápidos y cierre de sesión. |
| **Juegos** | Los 20 juegos más recientes de speedrun.com, con portada y año. |
| **Categorías** | Modalidades de un juego; tocar una categoría abre su ranking. |
| Ranking | Top 10 de runs verificadas (jugador, tiempo, fecha) con estados de carga, error y vacío. |
| **Favoritos** | Juegos marcados con ★ (se guardan en Firestore y persisten al reiniciar); buscador y quitar favorito. |
| Perfil | Editar nombre (persistente), cambiar contraseña (reautentica con la actual) y cerrar sesión. |
| Completar perfil | Si la cuenta se creó pero faltó guardar el perfil, permite reintentar sin perder el registro. |

La sesión persiste: al reabrir la app con una cuenta iniciada se entra directo al Dashboard.

## Publicidad (Google AdMob)

SDK oficial **Google Mobile Ads** (Swift Package Manager). Se usan los identificadores de **prueba** de Google: App ID `ca-app-pub-3940256099942544~1458002511` (en `ios/SRTest-Info.plist`) y banner `ca-app-pub-3940256099942544/2934735716` (en `Ads/AdConfig.swift`). El SDK se inicia una sola vez en `SRTestApp`. El banner reutilizable es `AdBanner` / `AdSlot`.

Banner en **cuatro pantallas distintas** (etiqueta "Publicidad", dentro del contenido y sin tapar controles). Se ven como "Test mode" / "Test ad":

| # | Pantalla | Cómo llegar |
|---|---|---|
| 1 | Inicio | Es la pantalla principal tras entrar (pestaña **Inicio**), debajo de "Accesos rápidos". |
| 2 | Juegos | Pestaña **Juegos**, después de la cuarta fila de la lista. |
| 3 | Categorías | Pestaña **Juegos** → tocar cualquier juego; el banner está bajo la portada. |
| 4 | Favoritos | Pestaña **Inicio** → **Mis favoritos** (también visible como invitado). |

Si un anuncio no carga (sin Internet), el espacio se colapsa sin dejar huecos.

## Estructura

```
ios/
  SRTest.xcodeproj           Proyecto Xcode (+ Package.resolved)
  SRTest-Info.plist          App ID de AdMob y SKAdNetwork
  SRTest/
    Ads/                     Configuración de anuncios
    Models/ Networking/      Datos y API de speedrun.com
    Services/                Firebase Auth/Firestore, validaciones, errores
    Stores/                  Sesión, favoritos y catálogo (@Observable)
    Views/ (+ Components/)   Pantallas SwiftUI y componentes reutilizables
    Theme/ Assets.xcassets   Tema visual y recursos
    GoogleService-Info.plist Configuración pública de Firebase
  SRTestUITests/             Pruebas de interfaz (XCUITest)
docs/                        Planes de desarrollo
```

## Datos en Firebase

```
users/{uid}                     uid, name, email, createdAt
users/{uid}/favorites/{gameId}  gameId, title, coverURL, released, addedAt
```

Las contraseñas las gestiona únicamente Firebase Authentication. Reglas de Firestore: cada usuario solo lee y escribe su propio `users/{uid}` y sus favoritos.

```
match /users/{userId} {
  allow read, create, update, delete: if request.auth != null && request.auth.uid == userId;
  match /favorites/{gameId} {
    allow read, create, update, delete: if request.auth != null && request.auth.uid == userId;
  }
}
```

## Pruebas de interfaz

Con Internet, en Xcode: **Product → Test** (⌘U), o desde la terminal:

```
xcodebuild test -project ios/SRTest.xcodeproj -scheme SRTest \
  -destination 'platform=iOS Simulator,name=iPhone 16'
```

Recorren el modo invitado, comprueban que el banner **carga** en las cuatro pantallas y abren un ranking. La prueba de inicio de sesión se activa con `TEST_RUNNER_TEST_EMAIL` y `TEST_RUNNER_TEST_PASSWORD`; sin ellas se omite.
