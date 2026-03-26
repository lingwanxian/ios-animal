import SwiftUI

final class AppState: ObservableObject {
    enum Route {
        case login
        case animalSelection
        case main
    }

    @Published var route: Route = .login
    @Published var isLoggedIn = false
    @Published var selectedAnimal: Animal?
    @Published var accessToken: String?

    let backendBaseURL = URL(string: "http://127.0.0.1:8080/api/v1")!

    func completeLogin(accessToken: String? = nil) {
        isLoggedIn = true
        self.accessToken = accessToken
        route = selectedAnimal == nil ? .animalSelection : .main
    }

    func selectAnimal(_ animal: Animal) {
        selectedAnimal = animal
        route = .main
    }

    func logout() {
        isLoggedIn = false
        selectedAnimal = nil
        accessToken = nil
        route = .login
    }
}
