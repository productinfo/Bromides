import SwiftUI

struct HowToSteps: View {
    var body: some View {
        VStack(alignment: .center, spacing: 10.0) {
            Text("Onboarding.1.\(Image(systemName: "square.and.arrow.up"))")
                .multilineTextAlignment(.center)
            Image(systemName: "arrow.down")
                .font(.title2)
            Image(.onboardingIcon)
                .resizable()
                .frame(width: 64.0, height: 64.0)
                #if os(macOS)
                .clipShape(.rect(cornerRadius: 14.0))
                #endif
                .shadow(radius: 2.0, y: 2.0)
            Text("Onboarding.2")
                .multilineTextAlignment(.center)
            Image(systemName: "arrow.down")
                .font(.title2)
            Text("Onboarding.3")
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }
}
