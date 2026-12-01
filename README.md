# SRTest

App iOS (SwiftUI, iOS 17) para explorar juegos de speedrun.com, con registro, sesión persistente y favoritos guardados en Firebase.

## Pantallas

1. **Registro**: nombre, correo, contraseña y confirmación, con validaciones. Crea el usuario en Firebase Authentication y su perfil en Firestore.
2. **Dashboard**: saludo con el nombre real, contadores (juegos y favoritos) y accesos rápidos. Incluye cierre de sesión.
3. **Recuperar contraseña**: envía el correo de restablecimiento real y muestra un mensaje neutral que no revela si la cuenta existe.
4. **Favoritos** (pantalla libre): marca juegos con ★ desde sus categorías, búscalos y quítalos. Persisten en Firestore.

Flujo: Splash → Login / Registro → Dashboard. Si ya hay sesión, se abre el Dashboard directamente.
El botón **Entrar como invitado** (o `admin` / `123`) permite ver el catálogo sin Firebase; no puede guardar favoritos.

## Datos en Firebase

```
users/{uid}                     uid, name, email, createdAt
users/{uid}/favorites/{gameId}  gameId, title, coverURL, released, addedAt
```

Las contraseñas solo las gestiona Firebase Authentication; no se guardan en Firestore, UserDefaults ni logs.

## Configuración

Requisitos: Xcode 16 o superior.

1. En [console.firebase.google.com](https://console.firebase.google.com) crea un proyecto y registra una app iOS con el Bundle ID `com.emiliocampos.SpeedrunCatalog`.
2. Descarga `GoogleService-Info.plist` y colócalo en `ios/SRTest/` (target SRTest marcado).
3. Authentication → Sign-in method → habilita **Correo electrónico/contraseña**.
4. Firestore Database → crea la base de datos y pega estas reglas:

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

5. Abre `ios/SRTest.xcodeproj`, espera a que Swift Package Manager descargue Firebase y ejecuta en un simulador.

## Estructura

- `Models/`, `Networking/`: datos y API de speedrun.com.
- `Services/`: `AuthService` (Firebase), validaciones y traducción de errores.
- `Stores/`: `SessionStore` (sesión), `FavoritesStore` (favoritos), `CatalogStore` (catálogo).
- `Views/`: pantallas y componentes.
