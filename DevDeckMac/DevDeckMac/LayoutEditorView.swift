//
//  LayoutEditorView.swift
//  DevDeckMac
//

import DevDeckKit
import SwiftUI

/// Edits what the phone shows besides actions: the widgets above the
/// buttons (added, removed, reordered and configured here) and kiosk mode.
struct LayoutEditorView: View {
    @Binding var layout: DeckLayout
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                widgetsSection
                kioskSection
            }
            .formStyle(.grouped)
            .navigationTitle("Widgets and Kiosk")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .frame(width: 480, height: 600)
    }

    // MARK: Widgets

    private var widgetsSection: some View {
        Section {
            if layout.widgets.isEmpty {
                Text("No widgets yet. Add a clock, the weather, your Home lights, a countdown or a note.")
                    .foregroundStyle(.secondary)
            }
            ForEach($layout.widgets) { $widget in
                DisclosureGroup {
                    WidgetOptions(widget: $widget)
                } label: {
                    HStack {
                        Label(widget.kind.displayName, systemImage: widget.kind.systemImage)
                        Spacer()
                        rowMenu(for: widget)
                    }
                }
            }
            Menu {
                ForEach(DeckWidget.Kind.addable, id: \.self) { kind in
                    Button(kind.displayName, systemImage: kind.systemImage) {
                        withAnimation { layout.widgets.append(.new(kind)) }
                    }
                }
            } label: {
                Label("Add Widget", systemImage: "plus")
            }
            .menuStyle(.borderlessButton)
            .fixedSize()

            if layout.widgets != DeckLayout.starter.widgets {
                Button("Use the Starter Widgets", systemImage: "sparkles") {
                    withAnimation { layout.widgets = DeckLayout.starter.widgets }
                }
                .buttonStyle(.borderless)
            }

            if !layout.widgets.isEmpty {
                Picker("Opens on", selection: $layout.widgetsFirst) {
                    Text("Buttons").tag(false)
                    Text("Widgets").tag(true)
                }
            }
        } header: {
            Text("Widgets")
        } footer: {
            Text("Widgets get their own page: swipe left or right on the phone to switch between the buttons and the widgets. Full-width widgets come first, then regular ones side by side.")
        }
    }

    private func rowMenu(for widget: DeckWidget) -> some View {
        let index = layout.widgets.firstIndex { $0.id == widget.id } ?? 0
        return Menu {
            Button("Move Up", systemImage: "arrow.up") { move(widget, by: -1) }
                .disabled(index == 0)
            Button("Move Down", systemImage: "arrow.down") { move(widget, by: 1) }
                .disabled(index == layout.widgets.count - 1)
            Divider()
            Button("Remove", systemImage: "trash", role: .destructive) {
                withAnimation { layout.widgets.removeAll { $0.id == widget.id } }
            }
        } label: {
            Image(systemName: "ellipsis.circle")
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
        .accessibilityLabel("\(widget.kind.displayName) options")
    }

    private func move(_ widget: DeckWidget, by offset: Int) {
        guard let index = layout.widgets.firstIndex(where: { $0.id == widget.id }) else { return }
        let target = index + offset
        guard layout.widgets.indices.contains(target) else { return }
        withAnimation { layout.widgets.swapAt(index, target) }
    }

    // MARK: Kiosk

    private var kioskSection: some View {
        Section {
            Toggle("Use the phone as a kiosk", isOn: $layout.kiosk.isEnabled)
            Toggle("Keep the screen awake", isOn: $layout.kiosk.keepsScreenAwake)
                .disabled(!layout.kiosk.isEnabled)
            Toggle("Hide the status bar", isOn: $layout.kiosk.hidesStatusBar)
                .disabled(!layout.kiosk.isEnabled)
        } header: {
            Text("Kiosk Mode")
        } footer: {
            Text("Hides the navigation bar so the phone works as a dedicated panel on a desk or wall. To leave it on the phone, press and hold the top-right corner for 2 seconds. To lock the phone to DevDeck completely, also turn on Guided Access in the phone's Accessibility settings.")
        }
    }
}

/// The settings that apply to one widget's kind.
private struct WidgetOptions: View {
    @Binding var widget: DeckWidget

    var body: some View {
        Picker("Size", selection: $widget.size) {
            Text("Regular").tag(DeckWidget.Size.regular)
            Text("Full Width").tag(DeckWidget.Size.large)
        }

        switch widget.kind {
        case .clock:
            Toggle("24-hour time", isOn: $widget.uses24HourTime)
            Toggle("Show seconds", isOn: $widget.showsSeconds)
        case .countdown:
            TextField("Label", text: $widget.text)
            DatePicker("Counts down to", selection: targetDate)
        case .note:
            TextField("Text", text: $widget.text, axis: .vertical)
                .lineLimit(1...4)
        case .stopwatch:
            Text("Started, paused and reset on the phone. Nothing is sent to this Mac.")
                .font(.callout)
                .foregroundStyle(.secondary)
        case .battery:
            Text("Shows the phone's own battery level.")
                .font(.callout)
                .foregroundStyle(.secondary)
        case .weather:
            Text("Shows the weather where the phone is, from Apple Weather. The phone explains and asks for its approximate location first.")
                .font(.callout)
                .foregroundStyle(.secondary)
        case .home:
            Text("Switches the lights in the phone's Home app. With no lights, or without Home access, it shows the active project's branch, changes and last result instead.")
                .font(.callout)
                .foregroundStyle(.secondary)
        case .date, .unsupported:
            EmptyView()
        }
    }

    private var targetDate: Binding<Date> {
        Binding(
            get: { widget.targetDate ?? .now },
            set: { widget.targetDate = $0 }
        )
    }
}

#Preview {
    @Previewable @State var layout = DeckLayout(widgets: [.new(.clock), .new(.countdown)])
    LayoutEditorView(layout: $layout)
}
