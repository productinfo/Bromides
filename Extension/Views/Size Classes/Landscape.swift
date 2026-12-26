
import SwiftUI

extension ShareView {
    @ViewBuilder func landscapeView(previewImage: XPImage) -> some View {
        HStack(alignment: .top, spacing: 0.0) {
            VStack(alignment: .leading, spacing: 0.0) {
                Spacer()
                ImagePreview(previewImage)
                    .frame(maxWidth: .infinity, minHeight: 160.0, maxHeight: .infinity)
                    .matchedGeometryEffect(id: "@$_bromidesPrivateIdentifier_preview", in: namespace)
                if isPhotoSaveSuccessful {
                    SaveSuccessfulView(selectedCollections)
                        .frame(maxWidth: .infinity)
                        .padding()
                    Spacer()
                } else {
                    Spacer()
                }
            }
            if !isPhotoSaveSuccessful {
                Divider()
                    .ignoresSafeArea(.all, edges: .vertical)
                ZStack(alignment: .center) {
                    browserContent()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }
}
