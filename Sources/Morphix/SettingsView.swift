import SwiftUI
import AppCore
import DesignSystem
import ConversionDomain
import PersistenceStores

struct SettingsView: View {
    @EnvironmentObject private var state: AppState

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.xl) {
                SectionHeader("Settings", subtitle: "Preferences apply to new conversions")

                PanelCard {
                    VStack(alignment: .leading, spacing: Spacing.m) {
                        settingRow(
                            icon: "folder",
                            title: "Default save location"
                        ) {
                            HStack {
                                Text(state.settings.defaultDestinationDirectory.path)
                                    .font(Typography.mono)
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                                Spacer()
                                Button("Choose…") {
                                    OpenFiles.pickDirectory { url in
                                        Task {
                                            await state.updateSettings { $0.defaultDestinationDirectory = url }
                                        }
                                    }
                                }
                                .buttonStyle(.bordered)
                            }
                        }

                        Divider()

                        settingRow(icon: "doc.badge.arrow.up", title: "When output already exists") {
                            Picker("", selection: pickBinding(\.onConflict)) {
                                ForEach(MorphixSettings.OnConflict.allCases, id: \.self) { value in
                                    Text(value.displayName).tag(value)
                                }
                            }
                            .pickerStyle(.segmented)
                            .labelsHidden()
                        }

                        Divider()

                        settingRow(icon: "doc", title: "Default PDF page size") {
                            Picker("", selection: pickBinding(\.defaultPageSize)) {
                                ForEach(PageSize.allCases, id: \.self) { value in
                                    Text(value.displayName).tag(value)
                                }
                            }
                            .pickerStyle(.menu)
                            .labelsHidden()
                            .frame(maxWidth: 180)
                        }

                        Divider()

                        settingRow(icon: "gauge", title: "Max concurrent jobs") {
                            Stepper(
                                "\(state.settings.maxConcurrentJobs)",
                                value: Binding(
                                    get: { state.settings.maxConcurrentJobs },
                                    set: { new in
                                        Task { await state.updateSettings { $0.maxConcurrentJobs = max(1, min(8, new)) } }
                                    }
                                ),
                                in: 1...8
                            )
                        }

                        Divider()

                        Toggle(isOn: pickBinding(\.stripMetadataByDefault)) {
                            Label("Strip image metadata by default", systemImage: "tag.slash")
                        }

                        Toggle(isOn: pickBinding(\.notifyOnComplete)) {
                            Label("Notify when conversions complete", systemImage: "bell")
                        }
                    }
                }

                PanelCard {
                    VStack(alignment: .leading, spacing: Spacing.s) {
                        Label("About", systemImage: "info.circle").font(Typography.bodyStrong)
                        Text("Morphix is a local-first file conversion studio. All work runs on your Mac. Network access is only used when you paste a URL.")
                            .font(Typography.body)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(Spacing.xxl)
            .frame(maxWidth: 720, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .top)
        }
    }

    private func settingRow<Content: View>(
        icon: String,
        title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        HStack(alignment: .center, spacing: Spacing.m) {
            Image(systemName: icon)
                .foregroundStyle(.secondary)
                .frame(width: 22)
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text(title).font(Typography.bodyStrong)
                content()
            }
        }
    }

    private func pickBinding<T>(_ keyPath: WritableKeyPath<MorphixSettings, T> & Sendable) -> Binding<T> where T: Equatable & Sendable {
        Binding(
            get: { state.settings[keyPath: keyPath] },
            set: { new in
                Task {
                    await state.updateSettings { settings in
                        settings[keyPath: keyPath] = new
                    }
                }
            }
        )
    }
}
