
import Foundation
import Observation

@Observable
class Navigator {
    var viewPath: [Collection] = []
    let search = CollectionSearch()
}
