import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "camera.filters")
                .font(.system(size: 56))
                .foregroundStyle(.secondary)

            Text("Crop & Filter")
                .font(.title.bold())

            Text("This app installs a Photo Editing Extension.\n\nOpen the Photos app, select a photo, tap Edit, then choose Crop & Filter from the extensions row to crop and apply a filter.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 40)
        }
        .padding()
    }
}

#Preview {
    ContentView()
}
