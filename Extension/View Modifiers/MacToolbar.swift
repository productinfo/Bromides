
import SwiftUI

struct MacToolbar: ViewModifier {
    @Binding var navigator: Navigator
    @Bindable var search: CollectionSearch

    @AppStorage(wrappedValue: Data(), "RecentAlbums", store: defaults) var recentAlbumsData: Data

    var recentAlbums: [String] {
        [String](recentAlbumsData: recentAlbumsData).reversed()
    }

    @FocusState.Binding var isSearchFieldFocused: Bool

    var showsRecentAlbums: Bool

    func body(content: Content) -> some View {
        content
            #if os(macOS)
            .safeAreaInset(edge: .top, spacing: 0.0) {
                HStack(alignment: .center) {
                    if !navigator.viewPath.isEmpty {
                        Button {
                            _ = navigator.viewPath.popLast()
                        } label: {
                            Image(systemName: "chevron.backward")
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(width: 14.0, height: 14.0)
                                .padding(10.0)
                                .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .glassEffect(.regular.interactive(), in: .circle)
                        Text(navigator.viewPath.last?.title ?? "")
                            .bold()
                            .lineLimit(1)
                    } else {
                        Text("ViewTitle.SelectAnAlbum")
                            .bold()
                    }
                    Spacer()
                    TextField("Shared.AlbumOrFolderName", text: $search.debouncingSearchTerm)
                        .textFieldStyle(.plain)
                        .safeAreaInset(edge: .leading) {
                            Image(systemName: "magnifyingglass")
                                .padding(.leading, 6.0)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.horizontal, 6.0)
                        .padding(.vertical, 8.0)
                        .frame(width: 200.0)
                        .focused($isSearchFieldFocused)
                        .onTapGesture {
                            isSearchFieldFocused = true
                        }
                        .textInputSuggestions {
                            if showsRecentAlbums &&
                                search.debouncingSearchTerm.trimmingCharacters(in: .whitespaces) == "" {
                                ForEach(recentAlbums, id: \.self) { albumName in
                                    Text(albumName)
                                        .font(.body)
                                        .textInputCompletion(albumName)
                                }
                            }
                        }
                        .glassEffect(.regular.interactive(), in: .capsule)
                    Button(role: .cancel, action: close) {
                        Image(systemName: "xmark")
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 14.0, height: 14.0)
                            .padding(10.0)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .glassEffect(.regular.interactive(), in: .circle)
                    .accessibilityLabel(Text("Shared.Cancel"))
                }
                .frame(maxWidth: .infinity, minHeight: 32.0, maxHeight: 32.0)
                .padding(8.0)
                .background(Material.ultraThin)
                .overlay(alignment: .bottom) {
                    Rectangle()
                        .frame(height: 1.0)
                        .foregroundColor(.primary.opacity(0.2))
                        .ignoresSafeArea(edges: [.leading, .trailing])
                }
            }
            #endif
    }
}

extension View {
    func toolbarForMac(
        navigator: Binding<Navigator>,
        search: CollectionSearch,
        isSearchFieldFocused: FocusState<Bool>.Binding,
        showsRecentAlbums: Bool
    ) -> some View {
        self.modifier(MacToolbar(
            navigator: navigator,
            search: search,
            isSearchFieldFocused: isSearchFieldFocused,
            showsRecentAlbums: showsRecentAlbums
        ))
    }
}
