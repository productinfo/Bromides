
import Photos
import SwiftUI

struct CollectionScreen: View {
    var collection: Collection?
    @Binding var navigator: Navigator
    @State var search: CollectionSearch
    @Binding var selectedCollections: [PHAssetCollection]

    @AppStorage(wrappedValue: false, "AutoOpenKeyboard", store: defaults) var autoOpenKeyboard: Bool
    @FocusState var isSearchFieldFocused: Bool
    @State var isKeyboardOpened: Bool = false

    #if !os(macOS)
    @Environment(\.horizontalSizeClass) var horizontalSizeClass
    @AppStorage(wrappedValue: Data(), "RecentAlbums", store: defaults) var recentAlbumsData: Data
    var recentAlbums: [String] {
        [String](recentAlbumsData: recentAlbumsData).reversed()
    }
    var searchFieldPlacement: SearchFieldPlacement {
        // Pushed screens hide the search field until pulled down in compact widths
        collection != nil && horizontalSizeClass == .compact ? .navigationBarDrawer(displayMode: .always) : .automatic
    }
    #endif

    var saveAction: () -> Void

    init(
        _ collection: Collection? = nil,
        navigator: Binding<Navigator>,
        search: CollectionSearch,
        selection selectedCollections: Binding<[PHAssetCollection]>,
        saveAction: @escaping () -> Void
    ) {
        self.collection = collection
        self._navigator = navigator
        self._search = State(initialValue: search)
        self._selectedCollections = selectedCollections
        self.saveAction = saveAction
    }

    var body: some View {
        CollectionView(collection, selection: $selectedCollections, saveAction: saveAction)
            .environment(search)
            #if os(macOS)
            // Show custom toolbar and search bar on macOS
            // (NavigationStack title/back button/toolbars aren't available in share sheet)
            .toolbarForMac(
                navigator: $navigator,
                search: search,
                isSearchFieldFocused: $isSearchFieldFocused,
                showsRecentAlbums: collection == nil
            )
            #else
            // Use native search features on iOS
            .searchable(
                text: $search.debouncingSearchTerm,
                placement: searchFieldPlacement,
                prompt: "Shared.AlbumOrFolderName"
            )
            .safeAreaInset(edge: .bottom, spacing: 0.0) {
                if collection == nil && !recentAlbums.isEmpty && isSearchFieldFocused {
                    ScrollView(.horizontal) {
                        HStack(spacing: 6.0) {
                            ForEach(recentAlbums, id: \.self) { albumName in
                                Button {
                                    search.searchTerm = albumName
                                    search.debouncingSearchTerm = albumName
                                    isSearchFieldFocused = false
                                } label: {
                                    Text(albumName)
                                        .font(.subheadline)
                                        .padding(.horizontal, 10.0)
                                        .padding(.vertical, 6.0)
                                        .lineLimit(1)
                                }
                                .clipShape(.capsule)
                                .buttonStyle(.glass)
                            }
                        }
                        .padding(.horizontal)
                        .padding(.bottom, 10.0)
                        .padding(.top, 1.0)
                    }
                    .scrollIndicators(.hidden)
                }
            }
            .searchFocused($isSearchFieldFocused)
            .scrollDismissesKeyboard(.never)
            #endif
            .onChange(of: search.debouncingSearchTerm) { _, _ in
                search.debounceSearch()
            }
            .onAppear {
                if collection == nil && autoOpenKeyboard && !isKeyboardOpened {
                    isKeyboardOpened = true
                    isSearchFieldFocused = true
                }
            }
    }
}
