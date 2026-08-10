import SwiftUI
import WaterKit

struct QuickAddButtons: View {
    let cupSizeML: Int
    let onAdd: (Int) -> Void

    private var amounts: [Int] { [cupSizeML, cupSizeML * 2, 500] }

    var body: some View {
        HStack(spacing: 14) {
            ForEach(Array(Set(amounts)).sorted(), id: \.self) { amount in
                Button {
                    onAdd(amount)
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                        Text(amount.mlDisplay)
                            .font(.caption.weight(.semibold))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.cyan.opacity(0.15), in: RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(.plain)
                .foregroundStyle(.cyan)
            }
        }
    }
}
