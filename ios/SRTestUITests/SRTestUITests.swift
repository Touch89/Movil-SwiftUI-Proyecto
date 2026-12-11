import XCTest

/// Recorre la app real en el simulador: invitado → cuatro pantallas con anuncio → ranking.
/// Requiere internet (anuncios de prueba y API de speedrun.com).
final class SRTestUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launch()
    }

    // MARK: - Invitado: las cuatro pantallas con anuncio

    func testGuestFlowShowsBannerOnFourScreens() throws {
        enterAsGuest()
        XCTAssertTrue(app.staticTexts["Hola, Invitado"].waitForExistence(timeout: 10))

        // 1. Inicio
        assertAdLoaded("dashboard")
        shot("01-inicio-con-anuncio")

        // 2. Favoritos (se llega desde Inicio)
        app.buttons["quick-favorites"].tap()
        XCTAssertTrue(app.staticTexts["Crea una cuenta"].waitForExistence(timeout: 5))
        assertAdLoaded("favorites")
        shot("02-favoritos-con-anuncio")
        goBack()

        // 3. Juegos
        app.buttons["tab-games"].tap()
        assertAdLoaded("games")
        shot("03-juegos-con-anuncio")

        // 4. Categorías
        let game = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Ver categorías de'")).firstMatch
        XCTAssertTrue(game.waitForExistence(timeout: 20), "No cargó la lista de juegos")
        game.tap()
        assertAdLoaded("categories")
        shot("04-categorias-con-anuncio")
    }

    // MARK: - Perfil (invitado)

    func testGamesListLoadsMoreOnDemand() throws {
        enterAsGuest()
        app.buttons["tab-games"].tap()
        let rows = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Ver categorías de'"))
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: 20), "No cargó la lista de juegos")

        let more = app.buttons["load-more-games"]
        var swipes = 0
        while !more.isHittable && swipes < 40 {
            app.swipeUp(velocity: .fast)
            swipes += 1
        }
        XCTAssertTrue(more.isHittable, "No apareció el botón de cargar más")
        let before = rows.count
        XCTAssertGreaterThanOrEqual(before, 15)
        // Un deslizamiento extra para que el botón quede lejos de la barra inferior.
        app.swipeUp()
        if more.waitForExistence(timeout: 2), more.isHittable { more.tap() }

        let grew = NSPredicate { _, _ in rows.count > before }
        let expectation = XCTNSPredicateExpectation(predicate: grew, object: nil)
        var result = XCTWaiter().wait(for: [expectation], timeout: 10)
        if result != .completed, app.buttons["load-more-games"].exists {
            // Reintento si la primera petición falló (el botón pasa a "Reintentar").
            app.buttons["load-more-games"].tap()
            result = XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: grew, object: nil)], timeout: 10)
        }
        XCTAssertEqual(result, .completed, "La segunda página no se añadió (antes: \(before))")
    }

    func testGuestProfileOffersAccountCreation() throws {
        enterAsGuest()
        app.buttons["tab-profile"].tap()
        XCTAssertTrue(app.staticTexts["Estás como invitado"].waitForExistence(timeout: 5))
        shot("08-perfil-invitado")
        app.buttons["Salir del modo invitado"].tap()
        XCTAssertTrue(app.buttons["Entrar como invitado"].waitForExistence(timeout: 10))
    }

    // MARK: - Ranking

    func testCategoryOpensLeaderboard() throws {
        enterAsGuest()
        app.buttons["tab-games"].tap()

        let rows = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Ver categorías de'"))
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: 20), "No cargó la lista de juegos")

        // Busca el primer juego (de los más recientes) con una categoría con ranking.
        for index in 0..<min(rows.count, 6) {
            rows.element(boundBy: index).tap()
            let category = app.buttons["category-row"].firstMatch
            if category.waitForExistence(timeout: 10) {
                category.tap()
                let hasRuns = app.descendants(matching: .any)
                    .matching(NSPredicate(format: "label BEGINSWITH 'Puesto 1'")).firstMatch
                let empty = app.staticTexts["Sin runs verificadas"]
                let deadline = Date().addingTimeInterval(20)
                while !(hasRuns.exists || empty.exists) && Date() < deadline {
                    RunLoop.current.run(until: Date().addingTimeInterval(0.3))
                }
                XCTAssertTrue(hasRuns.exists || empty.exists, "El ranking no mostró datos ni estado vacío")
                shot("05-ranking")
                return
            }
            goBack()
        }
        XCTFail("Ninguno de los primeros juegos tenía categorías con ranking")
    }

    /// Busca entre los juegos recientes una categoría con runs y comprueba que la lista se muestra.
    /// Se omite si ninguna tiene datos en ese momento (depende de speedrun.com).
    func testLeaderboardListsRunsWhenAvailable() throws {
        enterAsGuest()
        app.buttons["tab-games"].tap()

        let games = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Ver categorías de'"))
        XCTAssertTrue(games.firstMatch.waitForExistence(timeout: 20), "No cargó la lista de juegos")
        let firstRun = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH 'Puesto 1'")).firstMatch

        // Los juegos más antiguos de la lista son los que suelen tener runs: se recorre desde el final.
        let total = games.count
        for gameIndex in stride(from: total - 1, through: max(total - 8, 0), by: -1) {
            returnToGamesList()
            let game = games.element(boundBy: gameIndex)
            var swipes = 0
            while !game.isHittable && swipes < 8 {
                app.swipeUp()
                swipes += 1
            }
            guard game.isHittable else { continue }
            game.tap()
            let categories = app.buttons.matching(identifier: "category-row")
            guard categories.firstMatch.waitForExistence(timeout: 10) else { continue }

            for categoryIndex in 0..<min(categories.count, 3) {
                let category = categories.element(boundBy: categoryIndex)
                guard category.exists else { break }
                category.tap()
                let empty = app.staticTexts["Sin runs verificadas"]
                let deadline = Date().addingTimeInterval(15)
                while !(firstRun.exists || empty.exists) && Date() < deadline {
                    RunLoop.current.run(until: Date().addingTimeInterval(0.3))
                }
                if firstRun.exists {
                    shot("05b-ranking-con-runs")
                    return
                }
                goBack()
            }
        }
        throw XCTSkip("Ninguna de las categorías revisadas tenía runs verificadas")
    }

    // MARK: - Cuenta de prueba (opcional)

    /// Se activa con `TEST_RUNNER_TEST_EMAIL` y `TEST_RUNNER_TEST_PASSWORD` en el entorno.
    func testLoginWithTestAccountShowsProfile() throws {
        let env = ProcessInfo.processInfo.environment
        guard let email = env["TEST_EMAIL"], let password = env["TEST_PASSWORD"] else {
            throw XCTSkip("Define TEST_RUNNER_TEST_EMAIL y TEST_RUNNER_TEST_PASSWORD para ejecutar esta prueba")
        }

        let emailField = app.textFields["Correo electrónico"]
        XCTAssertTrue(emailField.waitForExistence(timeout: 15))
        emailField.tap()
        emailField.typeText(email)
        let passwordField = app.secureTextFields["Contraseña"]
        passwordField.tap()
        passwordField.typeText(password)
        app.buttons["Entrar"].tap()

        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Hola, '")).firstMatch
            .waitForExistence(timeout: 20), "No abrió el Dashboard")
        assertAdLoaded("dashboard")
        shot("06-dashboard-usuario")

        app.buttons["tab-profile"].tap()
        XCTAssertTrue(app.staticTexts[email].waitForExistence(timeout: 5))
        shot("07-perfil")
        app.buttons["Cerrar sesión"].tap()
        XCTAssertTrue(app.buttons["Entrar como invitado"].waitForExistence(timeout: 10))
    }

    // MARK: - Utilidades

    private func enterAsGuest() {
        let guest = app.buttons["Entrar como invitado"]
        XCTAssertTrue(guest.waitForExistence(timeout: 20), "No apareció el login")
        guest.tap()
    }

    private func assertAdLoaded(_ placement: String, file: StaticString = #filePath, line: UInt = #line) {
        let ad = app.descendants(matching: .any)["ad-\(placement)"]
        XCTAssertTrue(ad.waitForExistence(timeout: 10), "No existe el espacio de anuncio '\(placement)'", file: file, line: line)
        let loaded = expectation(for: NSPredicate(format: "value == 'loaded'"), evaluatedWith: ad)
        let result = XCTWaiter().wait(for: [loaded], timeout: 45)
        XCTAssertEqual(result, .completed, "El anuncio '\(placement)' no cargó (valor: \(String(describing: ad.value)))", file: file, line: line)
    }

    private func goBack() {
        let back = app.navigationBars.buttons.element(boundBy: 0)
        if back.exists { back.tap() }
    }

    /// Retrocede hasta ver otra vez la lista de juegos (raíz de la pestaña).
    private func returnToGamesList() {
        let games = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Ver categorías de'"))
        for _ in 0..<4 where !games.firstMatch.exists {
            goBack()
            _ = games.firstMatch.waitForExistence(timeout: 2)
        }
    }

    private func shot(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
