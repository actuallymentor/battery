import Foundation

/// Says "Battery low" through the current output device. Speaks at 40% volume even when muted or louder, then puts the
/// volume and mute state back.
enum SpokenAlert {

	/// One script, so the volume is restored even if speaking fails or the app quits halfway. Unmutes first: while muted,
	/// macOS reports volume 0 and ignores a new one. Outputs without a software volume (some HDMI and USB devices) report
	/// `missing value`: there is nothing to restore then.
	private static let script = """
	set wasMuted to output muted of (get volume settings)
	set volume without output muted
	set oldVolume to output volume of (get volume settings)
	set volume output volume 40
	try
		say "Battery low"
	end try
	if oldVolume is not missing value then set volume output volume oldVolume
	if wasMuted is true then set volume with output muted
	"""

	/// Returns right away: `osascript` speaks in its own process, off the main thread
	static func speak() {
		let osascript = Process()
		osascript.executableURL = URL( fileURLWithPath: "/usr/bin/osascript" )
		osascript.arguments = [ "-e", script ]
		try? osascript.run()
	}

}
