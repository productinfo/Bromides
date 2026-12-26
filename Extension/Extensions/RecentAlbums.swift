
import Foundation

extension [String] {
    init(recentAlbumsData data: Data) {
        self = (try? JSONDecoder().decode([String].self, from: data)) ?? []
    }
}
