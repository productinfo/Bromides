
import Photos
import SwiftUI

struct CollectionsStack: View {
    @Binding var navigator: Navigator
    @Binding var selectedCollections: [PHAssetCollection]

    var saveAction: () -> Void

    init(
        _ navigator: Binding<Navigator>,
        selection selectedCollections: Binding<[PHAssetCollection]>,
        saveAction: @escaping () -> Void
    ) {
        self._navigator = navigator
        self._selectedCollections = selectedCollections
        self.saveAction = saveAction
        #if !os(macOS)
        UITextField.appearance().clearButtonMode = .whileEditing
        #endif
    }

    var body: some View {
        NavigationStack(path: $navigator.viewPath) {
            CollectionScreen(
                navigator: $navigator,
                search: navigator.search,
                selection: $selectedCollections,
                saveAction: saveAction
            )
            .navigationDestination(for: Collection.self) { collection in
                CollectionScreen(
                    collection,
                    navigator: $navigator,
                    search: CollectionSearch(),
                    selection: $selectedCollections,
                    saveAction: saveAction
                )
            }
        }
    }
}
