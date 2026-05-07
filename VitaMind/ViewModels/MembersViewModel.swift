import SwiftUI

class MembersViewModel: ObservableObject {
    @Published var members: [FamilyMember] = []
    private let persistence = PersistenceController.shared

    init() {
        loadMembers()
    }

    func loadMembers() {
        members = persistence.load([FamilyMember].self, from: "members.json") ?? []
    }

    func saveMember(_ member: FamilyMember) {
        if let index = members.firstIndex(where: { $0.id == member.id }) {
            members[index] = member
        } else {
            members.append(member)
        }
        persistence.save(members, to: "members.json")
    }

    func deleteMember(_ member: FamilyMember) {
        members.removeAll { $0.id == member.id }
        persistence.save(members, to: "members.json")
    }
}
