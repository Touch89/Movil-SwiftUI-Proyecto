# Plan: SRTest → app funcional con Firebase

Objetivo: cumplir la práctica "De Splash a una app funcional" (4 pantallas + autenticación + base de datos) sobre la app SRTest existente (catálogo de speedrun.com, SwiftUI, iOS 17, tema oscuro).

## Decisiones tomadas

| Tema | Decisión |
|---|---|
| Backend | Firebase Authentication (Email/Password) + Cloud Firestore |
| Bundle ID | `com.emiliocampos.SpeedrunCatalog` (sustituye a `com.example.SRTest`) |
| Pantalla libre | **Favoritos**: marcar juegos y verlos; persisten en `users/{uid}/favorites` |
| Dashboard | Pantalla nueva "Inicio" + barra inferior funcional (Inicio / Juegos) |
| Login demo `admin/123` | Se conserva como **modo invitado limitado**: ve el catálogo, no toca Firebase, Favoritos pide crear cuenta |

## Flujo de navegación

```
Splash ──(espera timer + estado de Auth)──┬─ sesión activa ──────────────► MainTab (Inicio)
                                          ├─ perfil sin documento ───────► Completar perfil (estado parcial)
                                          └─ sin sesión ─► Login ─┬─ Crear cuenta ─► Registro ─► MainTab
                                                                  ├─ ¿Olvidaste tu contraseña? ─► Recuperar
                                                                  └─ Invitado / admin·123 ─► MainTab (modo invitado)

MainTab: [Inicio] Dashboard ─push─► Favoritos ─push─► Categorías del juego
         [Juegos] lista ─push─► Categorías (botón ★ favorito)
Cerrar sesión (Dashboard) ─► Login
```

## Fase 0: configuración manual (la haces tú en la consola)

1. console.firebase.google.com → Crear proyecto (Analytics opcional).
2. Agregar app iOS con Bundle ID **`com.emiliocampos.SpeedrunCatalog`** → descargar `GoogleService-Info.plist`.
3. Authentication → Sign-in method → habilitar **Correo electrónico/contraseña**.
4. Firestore Database → Crear base de datos (modo producción, región cercana, p. ej. `nam5`) → pestaña Reglas:

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId} {
      allow read, create, update, delete: if request.auth != null && request.auth.uid == userId;
      match /favorites/{gameId} {
        allow read, create, update, delete: if request.auth != null && request.auth.uid == userId;
      }
    }
  }
}
```

5. Arrastrar `GoogleService-Info.plist` a `ios/SRTest/` en Xcode (target SRTest marcado).
6. (Opcional) Authentication → Templates → personalizar el correo de restablecimiento en español.

## Fase 1: proyecto y dependencias (Sonnet)

- Cambiar `PRODUCT_BUNDLE_IDENTIFIER` (Debug y Release) en `project.pbxproj`.
- Agregar paquete SPM `https://github.com/firebase/firebase-ios-sdk` (versión estable actual, "Up to Next Major") con productos **FirebaseAuth** y **FirebaseFirestore**. Si editar el pbxproj a mano resulta frágil, dejar instrucciones para hacerlo desde Xcode (File → Add Package Dependencies).
- `SRTestApp`: `FirebaseApp.configure()` en `init()`; inyectar `SessionStore` y `FavoritesStore` en el environment.
- `.gitignore`: decidir si se ignora `GoogleService-Info.plist` (recomendado en repo público; documentarlo en el README).
- Nota: el proyecto usa *file system synchronized groups* (objectVersion 77), así que los archivos `.swift` nuevos se incluyen solos en el target.

## Fase 2: capa de datos (Sonnet)

Archivos nuevos:

- `Models/UserProfile.swift`: `uid`, `name`, `email`, `createdAt: Date?`.
- `Models/FavoriteGame.swift`: `gameID`, `title`, `coverURL`, `released`, `addedAt`.
- `Services/AuthService.swift`: **reemplaza** el actual. Funciones `async throws`: `register(name:email:password:)`, `signIn`, `sendPasswordReset`, `signOut`, más `createProfile` (usado también para reintentar). Mantiene `isGuestCredentials(username:password:)` para `admin/123`.
- `Services/AuthErrorMapper.swift`: `AuthErrorCode` → mensajes en español:
  - `emailAlreadyInUse` → "Ya existe una cuenta con ese correo."
  - `invalidEmail` → "El correo no tiene un formato válido."
  - `weakPassword` → "La contraseña debe tener al menos 6 caracteres."
  - `wrongPassword` / `invalidCredential` / `userNotFound` → "Correo o contraseña incorrectos." (sin revelar si la cuenta existe)
  - `networkError` → "Sin conexión…" · `tooManyRequests` → "Demasiados intentos…" · por defecto, un mensaje genérico.
- `Services/FormValidator.swift`: nombre ≥ 2 caracteres sin contar espacios; correo con regex; contraseña ≥ 6; confirmación igual. Devuelve un error por campo.
- `Stores/SessionStore.swift` (`@MainActor @Observable`):
  - `enum State { checking, signedOut, guest, needsProfile(uid, email), signedIn(UserProfile) }`
  - `Auth.auth().addStateDidChangeListener` → al detectar un usuario, lee `users/{uid}`; si el documento no existe → `needsProfile` (maneja el **estado parcial**).
  - `enterGuest()`, `signOut()` (invitado → `signedOut` sin llamar a Firebase).
  - Nunca registrar contraseñas ni tokens en logs.
- `Stores/FavoritesStore.swift`: listener de snapshot en `users/{uid}/favorites` ordenado por `addedAt desc`; `toggle(game:)`, `isFavorite(id)`, `remove`. Se activa y desactiva según la sesión y se vacía al cerrar sesión.

Esquema de Firestore:

```
users/{uid}                     uid, name, email, createdAt (serverTimestamp)
users/{uid}/favorites/{gameId}  gameId, title, coverURL, released, addedAt (serverTimestamp)
```

## Fase 3: pantallas (Sonnet), reutilizando Theme, AppBackground, PrimaryButton, StateCard y loginFieldStyle

1. **RootView**: el splash termina cuando pasa el timer **y** `SessionStore.state != .checking`; después hace `switch` sobre el estado de la sesión.
2. **LoginScreen** (modificar): campos de correo y contraseña, estado de carga en el botón (`ProgressView`, deshabilitado mientras carga), error legible, enlaces "¿Olvidaste tu contraseña?" y "Crear cuenta", botón secundario "Entrar como invitado". `admin/123` → modo invitado. Va dentro de un `NavigationStack` propio para hacer push a Registro y Recuperar.
3. **RegisterScreen** (nueva): "Crea tu cuenta". Nombre, correo, contraseña y confirmar; errores por campo bajo cada input; botón "Crear cuenta" con carga; error de Firebase mapeado; se puede reintentar.
4. **ForgotPasswordScreen** (nueva): correo con validación de formato → `sendPasswordReset`. Siempre muestra el mensaje neutral: *"Si el correo corresponde a una cuenta, revisa tu bandeja."* (incluso si Firebase responde `userNotFound`). Solo los errores de red o formato se muestran como error.
5. **CompleteProfileScreen** (nueva, estado parcial): pide el nombre y reintenta `createProfile`; también permite cerrar sesión.
6. **MainTabView** (nueva) + `AppTabBar` con binding de selección: Inicio / Juegos. Cada pestaña tiene su propio `NavigationStack`. `GamesScreen` deja de pintar la barra; la añade MainTabView.
7. **DashboardScreen** (nueva): "Hola, {name}" (o "Invitado") con subtítulo; tarjetas: *Juegos en catálogo* (`CatalogStore`) y *Favoritos* (conteo real de Firestore); accesos rápidos: **Mis favoritos** (push), **Explorar juegos** (cambia de pestaña); correo del usuario; botón **Cerrar sesión**.
8. **FavoritesScreen** (nueva, pantalla libre): lista con portada, estado vacío, carga y error; quitar con swipe o botón; tocar un juego → `CategoriesScreen`; buscador para filtrar por título. Para el invitado muestra un `StateCard` con "Crea una cuenta para guardar favoritos".
9. **CategoriesScreen** (modificar): botón ★ en la cabecera que llama a `favorites.toggle(game)`. Para el invitado está deshabilitado o muestra un aviso.
10. **SplashScreen**: sin cambios.

## Fase 4: verificación

- Compilar con `xcodebuild -scheme SRTest -destination 'platform=iOS Simulator,name=iPhone 16'` (o el simulador disponible) después de cada fase.
- Checklist manual (pruebas de la rúbrica):
  - [ ] Correo duplicado → mensaje claro
  - [ ] Correo inválido → error de formato (cliente y servidor)
  - [ ] Contraseña < 6 → error
  - [ ] Contraseñas distintas → error
  - [ ] Registro exitoso → Dashboard con nombre real; usuario visible en Authentication y `users/{uid}` con el **mismo UID**
  - [ ] Matar y reabrir la app → abre Dashboard directo (sesión persistente)
  - [ ] Marcar favoritos, reiniciar → siguen ahí (y aparecen en Firestore)
  - [ ] Recuperar contraseña → llega el correo, se cambia la clave y se entra con la nueva
  - [ ] Cerrar sesión → Login; al reabrir sigue en Login
  - [ ] Invitado → ve el catálogo, Favoritos bloqueado, "Salir" vuelve a Login
- Sin contraseñas en Firestore, UserDefaults ni logs.

## Fase 5: entregables

- `README.md` en la raíz: descripción, requisitos (Xcode, iOS 17), configuración de Firebase (pasos de la Fase 0 y reglas), cómo ejecutar, credenciales del modo invitado y estructura de carpetas.
- Capturas: Registro, Dashboard, Recuperar, Favoritos, Firebase Auth y documento en Firestore (ocultar datos sensibles). Las tomas tú.
- Commit por fase en una rama `feature/firebase-auth`.

## Riesgos

- Sin `GoogleService-Info.plist` la app **compila pero falla al arrancar** en `FirebaseApp.configure()`. La Fase 0 debe estar lista antes de probar.
- La primera resolución del paquete SPM de Firebase tarda varios minutos.
- El correo de recuperación puede llegar a spam; revísalo en la demo.
