import SwiftUI

public struct RootTabView: View {
    @ObservedObject private var timeManager = TimeManager.shared

    public init() {}

    public var body: some View {
        Group {
            if !timeManager.settings.hasCompletedOnboarding {
                OnboardingView()
            } else {
                ZStack(alignment: .top) {
                    TabView {
                        DashboardView()
                            .tabItem {
                                Label("Tổng quan", systemImage: "house.fill")
                            }

                        ManagedAppsView()
                            .tabItem {
                                Label("Ứng dụng", systemImage: "square.grid.2x2.fill")
                            }

                        ReportsAndStarsView()
                            .tabItem {
                                Label("Thống kê & ⭐", systemImage: "chart.bar.xaxis")
                            }

                        SettingsView()
                            .tabItem {
                                Label("Cài đặt", systemImage: "gearshape.fill")
                            }
                    }
                    .tint(AppTheme.parentAccent)

                    // Banner nhắc nhẹ nhàng trong ứng dụng (5 phút / 1 phút)
                    if let toast = timeManager.gentleToastMessage {
                        gentleBanner(
                            icon: "moon.stars.fill",
                            tint: AppTheme.gentleAmber,
                            text: toast
                        ) {
                            withAnimation { timeManager.gentleToastMessage = nil }
                        }
                        .transition(.move(edge: .top).combined(with: .opacity))
                        .zIndex(10)
                    } else if let celebration = timeManager.recentStarCelebration {
                        gentleBanner(
                            icon: "star.fill",
                            tint: AppTheme.starGold,
                            text: celebration
                        ) {
                            withAnimation { timeManager.recentStarCelebration = nil }
                        }
                        .transition(.move(edge: .top).combined(with: .opacity))
                        .zIndex(10)
                        .onAppear {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 4.0) {
                                withAnimation {
                                    if timeManager.recentStarCelebration == celebration {
                                        timeManager.recentStarCelebration = nil
                                    }
                                }
                            }
                        }
                    }
                }
                .animation(.spring(response: 0.35), value: timeManager.gentleToastMessage)
                .animation(.spring(response: 0.35), value: timeManager.recentStarCelebration)
                .fullScreenCover(isPresented: $timeManager.isShieldPresented) {
                    if let shieldApp = timeManager.activeShieldApp ?? timeManager.managedApps.first {
                        GentleShieldView(app: shieldApp, reason: timeManager.shieldReason)
                    }
                }
            }
        }
    }

    private func gentleBanner(icon: String, tint: Color, text: String, onDismiss: @escaping () -> Void) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(tint)
            Text(text)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 4)
            Button(action: onDismiss) {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(.ultraThinMaterial)
                .shadow(color: Color.black.opacity(0.08), radius: 12, x: 0, y: 6)
        )
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }
}
