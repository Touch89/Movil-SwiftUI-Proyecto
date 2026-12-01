import Foundation

struct UserProfile: Equatable {
    let uid: String
    var name: String
    let email: String
    let createdAt: Date?
}
