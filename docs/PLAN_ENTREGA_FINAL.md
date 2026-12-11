# Plan: entrega final (completar app + Google AdMob)

Parte del estado actual de la rama `feature/firebase-auth`: Splash, Login, Registro, Recuperar contraseña, Dashboard, Juegos, Categorías y Favoritos, con Firebase Auth + Firestore.
Guía de la entrega: *Proyecto final: aplicación iOS completa* (SwiftUI + AdMob, ZIP revisado por el profesor en Xcode).

## Decisiones tomadas

| Tema | Decisión |
|---|---|
| Funcionalidades nuevas | **Ranking** (al tocar una categoría) + **Perfil** (nueva pestaña) |
| Pantallas con banner | **Inicio, Juegos, Categorías, Favoritos** (cuatro distintas, todas alcanzables; el invitado también llega a las cuatro) |
| `GoogleService-Info.plist` | Se incluye en el ZIP (son identificadores públicos; la seguridad está en las reglas de Firestore) + cuenta de prueba en el README |
| Verificación | Target **XCUITest** que recorre el flujo, comprueba los banners y toma capturas |
| Git | Rama `feature/entrega-final` desde `feature/firebase-auth`, un commit por fase; al final se fusiona todo en `main` |

## Cumplimiento de la guía

| Requisito | Cómo se cumple |
|---|---|
| Completar funcionalidades, sin flujos inconclusos | Las filas de Categorías hoy no hacen nada → pasan a abrir el Ranking. El Perfil deja de ser una pestaña inexistente. |
| Swift + SwiftUI, sin Flutter | Ya es así. UIKit solo en el puente del banner. |
| SDK oficial Google Mobile Ads | Paquete SPM oficial, producto `GoogleMobileAds`. |
| Anuncios en ≥ 4 pantallas | Un componente `AdBanner` reutilizable en Inicio, Juegos, Categorías y Favoritos. |
| Anuncios sin tapar contenido ni provocar toques accidentales | Banner dentro del contenido, con etiqueta "Publicidad" y separación de botones y campos. Altura reservada para que no salte el layout. |
| Estados de carga, error y vacío | Ranking y Perfil los incluyen; el banner no deja huecos si falla. |
| Entrega en ZIP que compile en otra carpeta | Fase 6: se descomprime en una carpeta limpia, se compila y se ejecuta. |

## Fase 0: datos que necesito de ti

1. **Nombre del equipo, nombre de la app e integrantes** (para el README y el nombre `NombreEquipo_NombreApp.zip`).
2. **Cuenta de prueba** para el profesor: una cuenta nueva en tu Firebase solo para esto, con una contraseña que no uses en ningún otro sitio. Se registra desde la app y va en el README.
3. Mantener el proyecto Firebase activo hasta la revisión (plan Spark, sin costo; Authentication y Firestore ya están configurados).
4. Mantener `Package.resolved` versionado. Ya lo está en `ios/SRTest.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/`.

## Fase 1: SDK de AdMob y configuración

- Agregar al `project.pbxproj` el paquete `https://github.com/googleads/swift-package-manager-google-mobile-ads` (Up to Next Major desde la última versión estable, hoy 13.13.0) y su producto **GoogleMobileAds**. Arrastra `GoogleUserMessagingPlatform` como dependencia.
- Resolver junto con Firebase 13.2.0 y confirmar que no hay conflicto de versiones. Es el riesgo principal de la fase.
- **App ID**: `GADApplicationIdentifier = ca-app-pub-3940256099942544~1458002511` (el de prueba de la guía). El target usa `GENERATE_INFOPLIST_FILE`, que no admite claves personalizadas, así que se crea un `Info.plist` complementario **fuera** de `ios/SRTest/` (si estuviera dentro, el grupo sincronizado lo copiaría como recurso) y se apunta con `INFOPLIST_FILE`. Incluye también `SKAdNetworkItems` recomendados por Google.
- `SRTestApp.init`: `MobileAds.shared.start(completionHandler: nil)` **una sola vez**, después de `FirebaseApp.configure()`.
- Los nombres exactos de la API (`BannerView`, `AdSizeBanner`, `Request`, banner adaptable) se validan contra la versión instalada, como pide la guía.

## Fase 2: componente de anuncios reutilizable

Archivos nuevos:

- `Ads/AdConfig.swift`: App ID y unidad de banner de prueba (`ca-app-pub-3940256099942544/2934735716`) en un solo lugar.
- `Views/Components/AdBanner.swift`: `UIViewRepresentable` con `BannerView`; `rootViewController` tomado de la escena activa; delegate que reporta cargado o fallido.
  - Es un banner adaptable al ancho disponible, con altura reservada.
  - No se carga en los previews de Xcode.
  - Expone `accessibilityIdentifier` y `accessibilityValue` ("loaded" o "failed") para las pruebas UI.
- `Views/Components/AdSlot.swift`: contenedor con la etiqueta "Publicidad", márgenes y el estilo de tarjeta de la app. Si el anuncio falla, se colapsa sin dejar un hueco.

## Fase 3: banner en cuatro pantallas

| Pantalla | Ubicación del banner |
|---|---|
| Inicio (Dashboard) | Entre "Accesos rápidos" y el correo/cerrar sesión |
| Juegos | Dentro de la lista, tras la cuarta fila |
| Categorías | Entre la cabecera del juego y la lista |
| Favoritos | Al final del contenido (también con lista vacía o modo invitado) |

Ninguno va pegado a la barra inferior ni a un botón. No hay anuncios en Splash, Login, Registro ni Recuperar, que tienen formularios.

## Fase 4: Ranking (funcionalidad nueva)

- **API**: `GET /leaderboards/{juego}/category/{categoría}?top=10&embed=players` de speedrun.com. Los identificadores de ejemplo que probé desde aquí dieron 404, así que hay que **validar con juegos y categorías reales** de la lista.
- `GameCategory` gana el campo `type`; solo las categorías `per-game` abren Ranking (las `per-level` necesitan otro nivel y quedan sin acción).
- Modelos: `LeaderboardEntry` (puesto, jugador, tiempo, fecha, enlace). El tiempo se formatea como `h:mm:ss.mmm` desde `times.primary_t`.
- `SpeedrunAPI.leaderboard(...)` y caché en `CatalogStore`, con el timeout de 5 s y `RequestState` ya existentes.
- `LeaderboardScreen`: podio y lista, carga con esqueleto, error con reintento y estado vacío ("Sin runs verificadas"); enlace "Ver en speedrun.com".
- `CategoryRow` pasa a ser un `NavigationLink`. El destino se registra en las tres pilas que muestran categorías (Inicio, Juegos y la que viene desde Favoritos).

## Fase 5: Perfil (funcionalidad nueva)

- `MainTab` gana `.profile` y `AppTabBar` pasa a tres pestañas: Inicio, Juegos y Perfil.
- `ProfileScreen`:
  - Avatar con inicial, nombre, correo y fecha de alta.
  - **Editar nombre**: valida y guarda en `users/{uid}` con `updateData`; `SessionStore` actualiza el perfil en pantalla. Persiste tras reiniciar.
  - **Cambiar contraseña**: `Auth.updatePassword`. Si Firebase pide sesión reciente, se pide la contraseña actual y se reautentica.
  - **Cerrar sesión**.
  - Modo invitado: tarjeta "Crea una cuenta para guardar tu perfil" y salida del modo invitado.
- Opcional: endurecer las reglas de Firestore (el nombre es texto de 2 a 60 caracteres; `uid`, `email` y `createdAt` no se pueden modificar). Las publicas tú en la consola y yo las verifico con el script REST de antes.

## Fase 6: pruebas UI

- Nuevo target `SRTestUITests` (XCUITest, con grupo sincronizado) en el `project.pbxproj` y en el esquema.
- Pruebas:
  1. Invitado: entra, ve "Hola, Invitado" y recorre Inicio → Juegos → Categorías → Favoritos. En cada una espera el banner con valor "loaded" y toma una captura. Requiere internet.
  2. Ranking: abre un juego, toca una categoría y comprueba que carga o muestra un estado vacío legible.
  3. Login con la cuenta de prueba: Perfil, editar nombre y comprobar que persiste. Las credenciales llegan por variables de entorno del esquema para no crear usuarios nuevos en cada ejecución.
- Las capturas se exportan del `.xcresult` para el README y las evidencias.
- Si el target UI resultara frágil de editar a mano en el pbxproj, se crea desde Xcode (File → New → Target) y yo escribo las pruebas.

## Fase 7: pulido y entrega

- Revisión de diseño: áreas seguras, tamaños de iPhone pequeño y grande, textos largos, contraste, etiquetas de accesibilidad, consistencia de botones.
- Revisar que ningún botón o formulario prometa algo que no hace.
- `README.md` completo: nombre, integrantes, propósito; Xcode usado (probado con 27.2) e iOS mínimo (17); pasos para abrir y ejecutar; dependencias (Firebase 13.2.0, Google Mobile Ads, versiones fijadas en `Package.resolved`); cuenta de prueba; lista de pantallas y funcionalidades; **las cuatro pantallas con anuncios y la ruta para llegar a cada una**.
- Quitar del repo lo que no debe ir: `DerivedData`, `xcuserdata`, `.DS_Store`, rutas absolutas (se busca `/Users/` en fuentes y proyecto).
- **Prueba de entrega**: generar `NombreEquipo_NombreApp.zip`, descomprimirlo en una carpeta limpia, resolver paquetes, compilar con un DerivedData nuevo y ejecutar en el simulador.
- Lista final: código completo, compilación, Swift/SwiftUI, app funcional, cuatro pantallas con anuncios, diseño consistente, README.

## Orden y estimación de riesgo

1 → 2 → 3 (bloque AdMob, es lo que la guía exige) → 4 → 5 (funcionalidades) → 6 → 7.
Si el tiempo aprieta, se recorta Perfil (cambio de contraseña) antes que Ranking o los anuncios.

## Riesgos

- **Conflicto entre paquetes** (Firebase y Google Mobile Ads comparten dependencias de Google): se detecta en la Fase 1.
- **Los anuncios de prueba necesitan red**; con mala conexión pueden tardar o fallar. Por eso el banner reserva su altura y no rompe el layout.
- **speedrun.com**: algunas categorías tienen subcategorías o variables y devuelven rankings vacíos; hay que manejar ese caso. Tiene límite de peticiones por minuto.
- **No puedo tocar el simulador a mano**: la verificación real depende de las pruebas UI (Fase 6). Si no logran correr, te paso una lista de pasos manuales.
- **Pendiente de la entrega anterior**: tú todavía no confirmaste el recorrido manual del registro, el Dashboard y los favoritos. Conviene hacerlo antes de apilar más cambios.
