import AppKit
import CoreText

/// Menu bar battery. The standard glyph is the original template image with a continuous fill.
/// The inline style is a filled capsule drawn as a template: the capsule is a translucent tint, the fill a solid tint,
/// and the number/mark are carved through both so they take the menu bar's own background color.
enum BatteryGlyph {

	private static let size = NSSize( width: 25, height: 12 )
	/// The capsule's tint alpha: a gray against a dark or light menu bar, never a fixed color
	private static let capsuleAlpha: CGFloat = 0.45
	private static let inlineSize = NSSize( width: 25, height: 13 )
	/// The design's rounded number, enlarged to fill the menu bar capsule
	private static let numberFont: NSFont = {
		let base = NSFont.systemFont( ofSize: 10, weight: .heavy )
		guard let rounded = base.fontDescriptor.withDesign( .rounded ) else { return base }
		return NSFont( descriptor: rounded, size: 10 ) ?? base
	}()
	/// The rounded font is wide; stretch it vertically so the digits fill the capsule's height
	private static let textStretch: CGFloat = 1.12

	/// `percent` 0...100. `charging` adds a bolt, `paused` a pause mark.
	/// `inlinePercent` draws the capsule with the number inside (no % sign), the mark and number centered together.
	static func image( percent: Int, charging: Bool, paused: Bool = false, inlinePercent: Bool = false ) -> NSImage {
		inlinePercent ? capsule( percent: percent, charging: charging, paused: paused ) : standard( percent: percent, charging: charging, paused: paused )
	}

	// MARK: Standard glyph

	/// A template image: macOS tints it for light, dark and the highlighted menu bar.
	private static func standard( percent: Int, charging: Bool, paused: Bool ) -> NSImage {

		let image = NSImage( size: size, flipped: false ) { _ in

			// Body and terminal nub
			let body = NSRect( x: 0.5, y: 0.5, width: 21.5, height: 11 )
			let outline = NSBezierPath( roundedRect: body, xRadius: 3, yRadius: 3 )
			outline.lineWidth = 1
			NSColor.black.withAlphaComponent( 0.55 ).setStroke()
			outline.stroke()
			NSColor.black.withAlphaComponent( 0.55 ).setFill()
			NSBezierPath( roundedRect: NSRect( x: 23, y: 4, width: 1.8, height: 4 ), xRadius: 0.9, yRadius: 0.9 ).fill()

			// Fill: inset 1.5pt, width follows the percentage (at least a sliver above 0)
			let inner = body.insetBy( dx: 1.5, dy: 1.5 )
			let fraction = CGFloat( min( max( percent, 0 ), 100 ) ) / 100
			let width = percent > 0 ? max( inner.width * fraction, 2 ) : 0
			if width > 0 {
				NSColor.black.setFill()
				NSBezierPath( roundedRect: NSRect( x: inner.minX, y: inner.minY, width: width, height: inner.height ), xRadius: 1.6, yRadius: 1.6 ).fill()
			}

			if charging || paused, let bolt = NSImage( systemSymbolName: paused ? "pause.fill" : "bolt.fill", accessibilityDescription: nil ) {
				let boltRect = NSRect( x: body.midX - 4.5, y: body.midY - 5, width: 9, height: 10 )
				let filled = NSRect( x: inner.minX, y: inner.minY, width: width, height: inner.height )
				let empty = NSRect( x: inner.minX + width, y: inner.minY, width: inner.width - width, height: inner.height )

				// Over the fill the bolt is carved out; over the empty part it is drawn solid. Either way it reads at any level.
				NSGraphicsContext.saveGraphicsState()
				NSBezierPath( rect: filled ).addClip()
				bolt.draw( in: boltRect, from: .zero, operation: .destinationOut, fraction: 1 )
				NSGraphicsContext.restoreGraphicsState()

				NSGraphicsContext.saveGraphicsState()
				NSBezierPath( rect: empty ).addClip()
				bolt.draw( in: boltRect, from: .zero, operation: .sourceOver, fraction: 1 )
				NSGraphicsContext.restoreGraphicsState()
			}
			return true
		}
		image.isTemplate = true
		return image
	}

	// MARK: Inline capsule

	private static func capsule( percent: Int, charging: Bool, paused: Bool ) -> NSImage {

		let image = NSImage( size: inlineSize, flipped: false ) { _ in

			// A filled capsule
			let body = NSRect( x: 0.5, y: 0.5, width: 22.2, height: 12 )
			let capsule = NSBezierPath( roundedRect: body, xRadius: 3.3, yRadius: 3.3 )
			NSColor.black.withAlphaComponent( capsuleAlpha ).setFill()
			capsule.fill()

			// Charge fill, clipped to the capsule; its right edge stays straight
			let fraction = CGFloat( min( max( percent, 0 ), 100 ) ) / 100
			if fraction > 0 {
				NSGraphicsContext.saveGraphicsState()
				capsule.addClip()
				NSColor.black.setFill()
				NSRect( x: body.minX, y: body.minY, width: body.width * fraction, height: body.height ).fill()
				NSGraphicsContext.restoreGraphicsState()
			}

			// Terminal nub, same translucent tint
			let nub = NSBezierPath( roundedRect: NSRect( x: body.maxX + 0.8, y: 4.4, width: 1.3, height: 4.2 ), xRadius: 0.65, yRadius: 0.65 )
			NSColor.black.withAlphaComponent( capsuleAlpha ).setFill()
			nub.fill()

			// Number and mark are one group, centered by the glyph ink rather than the line box
			let string = NSAttributedString( string: "\( min( max( percent, 0 ), 100 ) )", attributes: [ .font: numberFont, .foregroundColor: NSColor.black, .kern: -0.25 ] )
			let line = CTLineCreateWithAttributedString( string )
			let ink = CTLineGetBoundsWithOptions( line, .useGlyphPathBounds )
			let markWidth: CGFloat = 5.2
			let gap: CGFloat = 0.8

			// Carve them through the fill and the capsule, so they show the menu bar background as one color
			NSGraphicsContext.saveGraphicsState()
			capsule.addClip()
			NSGraphicsContext.current?.compositingOperation = .destinationOut
			if charging || paused {
				let groupWidth = markWidth + gap + ink.width
				let start = body.midX - groupWidth / 2
				drawMark( charging: charging, in: NSRect( x: start, y: body.midY - 4.4, width: markWidth, height: 8.8 ) )
				drawText( line, ink: ink, centerX: start + markWidth + gap + ink.width / 2, centerY: body.midY )
			} else {
				drawText( line, ink: ink, centerX: body.midX, centerY: body.midY )
			}
			NSGraphicsContext.restoreGraphicsState()
			return true
		}
		image.isTemplate = true
		return image
	}

	/// Draws the line by its glyph ink, so the digits sit centered both ways.
	private static func drawText( _ line: CTLine, ink: CGRect, centerX: CGFloat, centerY: CGFloat ) {
		guard let context = NSGraphicsContext.current?.cgContext else { return }
		context.saveGState()
		context.translateBy( x: centerX, y: centerY )
		context.scaleBy( x: 1, y: textStretch )
		context.textMatrix = .identity
		context.textPosition = CGPoint( x: -ink.midX, y: -ink.midY )
		CTLineDraw( line, context )
		context.restoreGState()
	}

	/// A rounder bolt than the SF Symbol while charging; a small vertical plug while charging is held off.
	private static func drawMark( charging: Bool, in rect: NSRect ) {

		NSColor.black.setFill()
		guard let context = NSGraphicsContext.current?.cgContext else { return }
		context.saveGState()
		context.translateBy( x: rect.minX, y: rect.maxY )
		if charging {
			context.scaleBy( x: rect.width / boltBox.width, y: -rect.height / boltBox.height )
			context.translateBy( x: -boltBox.minX, y: -boltBox.minY )
			bolt().fill()
		} else {
			context.scaleBy( x: rect.width / plugBox.width, y: -rect.height / plugBox.height )
			context.translateBy( x: -plugBox.minX, y: -plugBox.minY )
			plug().forEach { $0.fill() }
		}
		context.restoreGState()
	}

	/// The bolt path's box in its own coordinates
	private static let boltBox = NSRect( x: 1.1, y: 0.6, width: 8.7, height: 12.99 )
	/// The plug's box: two prongs, body and tail
	private static let plugBox = NSRect( x: 18, y: 16, width: 26, height: 40 )

	private static func plug() -> [ NSBezierPath ] {
		let body = NSBezierPath()
		body.move( to: NSPoint( x: 18, y: 29 ) )
		body.curve( to: NSPoint( x: 21, y: 26 ), controlPoint1: NSPoint( x: 18, y: 27.34 ), controlPoint2: NSPoint( x: 19.34, y: 26 ) )
		body.line( to: NSPoint( x: 41, y: 26 ) )
		body.curve( to: NSPoint( x: 44, y: 29 ), controlPoint1: NSPoint( x: 42.66, y: 26 ), controlPoint2: NSPoint( x: 44, y: 27.34 ) )
		body.line( to: NSPoint( x: 44, y: 36 ) )
		body.curve( to: NSPoint( x: 34, y: 46 ), controlPoint1: NSPoint( x: 44, y: 41.52 ), controlPoint2: NSPoint( x: 39.52, y: 46 ) )
		body.line( to: NSPoint( x: 28, y: 46 ) )
		body.curve( to: NSPoint( x: 18, y: 36 ), controlPoint1: NSPoint( x: 22.48, y: 46 ), controlPoint2: NSPoint( x: 18, y: 41.52 ) )
		body.close()

		return [
			NSBezierPath( roundedRect: NSRect( x: 22, y: 16, width: 5.5, height: 12 ), xRadius: 2.75, yRadius: 2.75 ),
			NSBezierPath( roundedRect: NSRect( x: 34.5, y: 16, width: 5.5, height: 12 ), xRadius: 2.75, yRadius: 2.75 ),
			body,
			NSBezierPath( roundedRect: NSRect( x: 28.5, y: 44, width: 5, height: 12 ), xRadius: 2.5, yRadius: 2.5 ),
		]
	}

	private static func bolt() -> NSBezierPath {
		let path = NSBezierPath()
		path.move( to: NSPoint( x: 5.8, y: 0.6 ) )
		path.line( to: NSPoint( x: 1.1, y: 7.3 ) )
		path.curve( to: NSPoint( x: 1.54, y: 8.15 ), controlPoint1: NSPoint( x: 0.85, y: 7.66 ), controlPoint2: NSPoint( x: 1.1, y: 8.15 ) )
		path.line( to: NSPoint( x: 4.8, y: 8.15 ) )
		path.line( to: NSPoint( x: 4.05, y: 13.25 ) )
		path.curve( to: NSPoint( x: 4.86, y: 13.59 ), controlPoint1: NSPoint( x: 3.98, y: 13.72 ), controlPoint2: NSPoint( x: 4.58, y: 13.98 ) )
		path.line( to: NSPoint( x: 9.55, y: 6.85 ) )
		path.curve( to: NSPoint( x: 9.11, y: 6.0 ), controlPoint1: NSPoint( x: 9.8, y: 6.49 ), controlPoint2: NSPoint( x: 9.55, y: 6.0 ) )
		path.line( to: NSPoint( x: 5.85, y: 6.0 ) )
		path.line( to: NSPoint( x: 6.6, y: 0.9 ) )
		path.curve( to: NSPoint( x: 5.8, y: 0.6 ), controlPoint1: NSPoint( x: 6.67, y: 0.43 ), controlPoint2: NSPoint( x: 6.07, y: 0.17 ) )
		path.close()
		return path
	}

}
