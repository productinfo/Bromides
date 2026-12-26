
import ImageIO
import Photos
#if os(macOS)
import AppKit
#else
import UIKit
#endif

class PhotosLibrary {

    @MainActor
    static func requestAuthorization() async -> PHAuthorizationStatus {
        // IMPORTANT: MUST be async/await API for Swift 6!
        let status = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        return status
    }

    static func albumsAndFolders(in path: Collection? = nil) -> [Collection] {
        var items: [Collection] = []
        if let path {
            switch path {
            case .folder(let collection):
                if let collection = collection as? PHCollectionList {
                    items = albumsAndFolders(from: PHCollection.fetchCollections(in: collection, options: nil))
                }
            default: break
            }
        } else {
            items = albumsAndFolders(from: PHAssetCollection.fetchTopLevelUserCollections(with: nil))
        }
        items.sort(by: { $0.title.localizedStandardCompare($1.title) == .orderedAscending })
        return items
    }

    private static func albumsAndFolders(from fetchResult: PHFetchResult<PHCollection>) -> [Collection] {
        var items: [Collection] = []
        fetchResult.enumerateObjects { (collection, _, _) in
            if collection.canContainAssets {
                items.append(.album(collection: collection))
            } else if collection.canContainCollections {
                items.append(.folder(collection: collection))
            }
        }
        return items
    }

    static func albumsAndFolders(matching searchTerm: String, in path: Collection? = nil) -> [Collection] {
        let trimmedSearchTerm = searchTerm.trimmingCharacters(in: .whitespacesAndNewlines)
        let searchTokens = trimmedSearchTerm
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
        guard !searchTokens.isEmpty else { return [] }
        var candidates: [Collection] = []
        if let path, case .folder(let collection) = path, let folder = collection as? PHCollectionList {
            candidates = albumsAndFoldersRecursively(in: folder)
        } else {
            let albums: PHFetchResult = PHAssetCollection.fetchAssetCollections(
                with: .album, subtype: .any, options: nil
            )
            albums.enumerateObjects { (collection, _, _) in
                candidates.append(.album(collection: collection))
            }
            let folders: PHFetchResult = PHCollectionList.fetchCollectionLists(
                with: .folder, subtype: .any, options: nil
            )
            folders.enumerateObjects { (collection, _, _) in
                candidates.append(.folder(collection: collection))
            }
        }
        var fullMatches: [Collection] = []
        var tokenMatches: [Collection] = []
        for candidate in candidates {
            let title = candidate.title
            if title.localizedCaseInsensitiveContains(trimmedSearchTerm) {
                fullMatches.append(candidate)
            } else if searchTokens.contains(where: { title.localizedCaseInsensitiveContains($0) }) {
                tokenMatches.append(candidate)
            }
        }
        fullMatches.sort(by: { $0.title.localizedStandardCompare($1.title) == .orderedAscending })
        tokenMatches.sort(by: { $0.title.localizedStandardCompare($1.title) == .orderedAscending })
        return fullMatches + tokenMatches
    }

    static func albumsAndFoldersRecursively(in folder: PHCollectionList) -> [Collection] {
        var items = albumsAndFolders(from: PHCollection.fetchCollections(in: folder, options: nil))
        for item in items {
            if case .folder(let collection) = item, let childFolder = collection as? PHCollectionList {
                items.append(contentsOf: albumsAndFoldersRecursively(in: childFolder))
            }
        }
        return items
    }

    static func createAlbum(in path: Collection? = nil, named name: String) async -> Bool {
        do {
            try await PHPhotoLibrary.shared().performChanges {
                let newAlbumRequest: PHAssetCollectionChangeRequest = PHAssetCollectionChangeRequest
                    .creationRequestForAssetCollection(withTitle: name)
                add(newAlbumRequest.placeholderForCreatedAssetCollection, to: path)
            }
            return true
        } catch {
            debugPrint(error.localizedDescription)
            return false
        }
    }

    static func createFolder(in path: Collection? = nil, named name: String) async -> Bool {
        do {
            try await PHPhotoLibrary.shared().performChanges {
                let newFolderRequest: PHCollectionListChangeRequest = PHCollectionListChangeRequest
                    .creationRequestForCollectionList(withTitle: name)
                add(newFolderRequest.placeholderForCreatedCollectionList, to: path)
            }
            return true
        } catch {
            debugPrint(error.localizedDescription)
            return false
        }
    }

    private static func add(_ placeholder: PHObjectPlaceholder?, to path: Collection?) {
        guard let placeholder, case .folder(let collection) = path,
              let folder = collection as? PHCollectionList else { return }
        PHCollectionListChangeRequest(for: folder)?.addChildCollections([placeholder] as NSArray)
    }

    static func thumbnail(in album: PHAssetCollection) -> PHAsset? {
        return PHAsset.fetchAssets(in: album, options: nil).firstObject
    }

    static func image(from asset: PHAsset, completion: @escaping (XPImage?) -> Void) {
        let options = PHImageRequestOptions()
        options.version = .current
        options.resizeMode = .fast
        options.deliveryMode = .opportunistic
        options.isNetworkAccessAllowed = true
        options.isSynchronous = false
        PHImageManager.default().requestImage(
            for: asset,
            targetSize: CGSize(width: 100.0, height: 100.0),
            contentMode: .aspectFill,
            options: options
        ) { image, _ in
            completion(image)
        }
    }

    static func saveImage(data: Data, to albums: [PHAssetCollection]) async -> Bool {
        guard let image = XPImage(data: data) else { return false }
        do {
            try await createAsset(in: albums) {
                let options = PHAssetResourceCreationOptions()
                if let source = CGImageSourceCreateWithData(data as CFData, nil) {
                    options.uniformTypeIdentifier = CGImageSourceGetType(source) as String?
                }
                let request = PHAssetCreationRequest.forAsset()
                request.addResource(with: .photo, data: data, options: options)
                return request
            }
            return true
        } catch {
            debugPrint(error.localizedDescription)
        }
        // Photos rejects some formats that can still be decoded, so re-encode those.
        do {
            try await createAsset(in: albums) {
                PHAssetChangeRequest.creationRequestForAsset(from: image)
            }
            return true
        } catch {
            debugPrint(error.localizedDescription)
            return false
        }
    }

    private static func createAsset(
        in albums: [PHAssetCollection],
        request makeRequest: @escaping @Sendable () -> PHAssetChangeRequest
    ) async throws {
        try await PHPhotoLibrary.shared().performChanges {
            // Save a single copy of the image, then assign it to every album.
            let placeholder: PHObjectPlaceholder? = makeRequest().placeholderForCreatedAsset
            let enumeration: NSArray = [placeholder!]
            for album in albums {
                let albumRequest = PHAssetCollectionChangeRequest(for: album)
                albumRequest!.addAssets(enumeration)
            }
        }
    }
}
