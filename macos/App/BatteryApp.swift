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
			if drawsGlyph, let status {
				let glyph = Image( nsImage: batteryImage( status ) )
				if showsInlinePercent {
					glyph.accessibilityLabel( Text( "Battery \( status.percent ) percent" ) )
				} else {
					glyph
				}
			} else {
				Image( systemName: symbol )
			}
			if showPercent, let status, !showsInlinePercent { Text( "\( status.percent )%" ).monospacedDigit() }
		}
		.help( status?.statusLine ?? "Battery" )
	}

	private func batteryImage( _ status: BatteryStatus ) -> NSImage {
		if style == .batteryInline {
			return BatteryGlyph.capsule( percent: status.percent, charging: status.isChargingNow, showsPlug: showPercent ? status.chargingPaused : status.acAttached, showPercent: showPercent )
		}
		return BatteryGlyph.standard( percent: status.percent, charging: status.isChargingNow, paused: status.chargingPaused )
	}

	/// The glyph is drawn while the helper answers; the inline style then carries the number, so no separate text
	private var drawsGlyph: Bool { ( style == .battery || style == .batteryInline ) && helper == .ready }

	private var showsInlinePercent: Bool { style == .batteryInline && showPercent && helper == .ready && status != nil }

	private var symbol: String {
		guard helper == .ready, let s = status else { return "exclamationmark.triangle" }
		switch style {
		case .bolt: return s.chargingEnabled == false ? "pause.circle" : "bolt.fill"
		case .shield: return s.maintain != nil ? "shield.lefthalf.filled" : "shield"
		case .battery, .batteryInline: return "battery.100percent"   // drawn by BatteryGlyph while the helper answers; this is the fallback
		}
	}

}

/// App-wide override of the device theme (nil = follow the system)
@MainActor func applyAppearance() {
	NSApp.appearance = ( UserDefaults.standard.string( forKey: Pref.appearance ).flatMap( Appearance.init ) ?? .system ).nsAppearance
}
