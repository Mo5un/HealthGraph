import SwiftUI
import Combine

class AppViewModel: ObservableObject {
    @Published var isAuthenticated = false
    @Published var hasCompletedOnboarding: Bool
    @Published var members: [FamilyMember] = []
    @Published var selectedMemberId: UUID?

    private let persistence = PersistenceController.shared

    init() {
        hasCompletedOnboarding = UserDefaults.standard.bool(forKey: "hasCompletedOnboarding")
        members = persistence.load([FamilyMember].self, from: "members.json") ?? []
        selectedMemberId = members.first?.id
    }

    var selectedMember: FamilyMember? {
        members.first { $0.id == selectedMemberId }
    }

    func completeOnboarding() {
        hasCompletedOnboarding = true
        UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding")
    }

    func authenticate() {
        AuthService.shared.authenticate { [weak self] success, _ in
            if success { self?.isAuthenticated = true }
        }
    }

    func logout() {
        isAuthenticated = false
    }

    func saveMember(_ member: FamilyMember) {
        if let index = members.firstIndex(where: { $0.id == member.id }) {
            members[index] = member
        } else {
            members.append(member)
            if selectedMemberId == nil { selectedMemberId = member.id }
        }
        persistence.save(members, to: "members.json")
    }

    func deleteMember(_ member: FamilyMember) {
        members.removeAll { $0.id == member.id }
        if selectedMemberId == member.id { selectedMemberId = members.first?.id }
        persistence.save(members, to: "members.json")
    }

    func selectMember(_ member: FamilyMember) {
        selectedMemberId = member.id
    }
}
