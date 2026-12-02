import SwiftUI
import BatteryCore

@main
struct BatteryApp: App {

	@State private var model = AppModel()
	private let updater = Updater()
	@AppStorage( Pref.showPercent ) private var showPercent = true
	@AppStorage( Pref.iconStyle ) private var iconStyle = IconStyle.battery
	@AppStorage( Pref.appearance ) private var appearance = Appearance.system

	var body: some Scene {

		MenuBarExtra {
			MenuContent( model: model )
		} label: {
			MenuBarLabel( status: model.status, helper: model.helper, showPercent: showPercent, style: iconStyle )
				.onChange( of: appearance, initial: true ) { applyAppearance() }
				.modifier( SetupPrompt( model: model ) )
		}
		.menuBarExtraStyle( .window )

		Settings { SettingsView( model: model, updater: updater ) }

		Window( "Set Up Battery", id: SetupWindow.id ) { SetupWindow( model: model ) }
			.windowResizability( .contentSize )

	}

}

/// Menu bar item: glyph (+ percent). Warning glyph when the helper is not usable.
struct MenuBarLabel: View {

	let status: BatteryStatus?
	let helper: AppModel.Helper
	let showPercent: Bool
	let style: IconStyle

	var body: some View {
		HStack( spacing: 3 ) {
			if style == .outline, helper == .ready, let status {
				Image( nsImage: BatteryGlyph.outlined( percent: status.percent, charging: status.isChargingNow, pluggedIn: status.acAttached ) )
			} else if style == .battery, helper == .ready, let status {
				Image( nsImage: BatteryGlyph.image( percent: status.percent, charging: status.isChargingNow, paused: status.chargingPaused ) )
			} else {
				Image( systemName: symbol )
			}
			if showPercent, let status { Text( "\( status.percent )%" ).monospacedDigit() }
		}
		.help( status?.statusLine ?? "Battery" )
	}

	private var symbol: String {
		guard helper == .ready, let s = status else { return "exclamationmark.triangle" }
		switch style {
		case .bolt: return s.chargingEnabled == false ? "pause.circle" : "bolt.fill"
		case .shield: return s.maintain != nil ? "shield.lefthalf.filled" : "shield"
		case .battery, .outline: return "battery.100percent"   // drawn by BatteryGlyph while the helper answers; this is the fallback
		}
	}

}

/// App-wide override of the device theme (nil = follow the system)
@MainActor func applyAppearance() {
	NSApp.appearance = ( UserDefaults.standard.string( forKey: Pref.appearance ).flatMap( Appearance.init ) ?? .system ).nsAppearance
}
