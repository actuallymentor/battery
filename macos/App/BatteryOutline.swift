import AppKit

extension BatteryGlyph {

	/// Draw on a 112 × 56 grid at quarter scale, matching the system battery's visible footprint.
	static func outlined( percent: Int, charging: Bool, pluggedIn: Bool ) -> NSImage {
		let image = NSImage( size: NSSize( width: 28, height: 14 ), flipped: true ) { _ in
			guard let context = NSGraphicsContext.current?.cgContext else { return false }
			context.saveGState()
			defer { context.restoreGState() }
			context.scaleBy( x: 0.25, y: 0.25 )

			let body = CGPath( roundedRect: CGRect( x: 6, y: 6, width: 90, height: 44 ), cornerWidth: 10, cornerHeight: 10, transform: nil )
			let inner = CGRect( x: 11, y: 12, width: 80, height: 32 )
			let fillFraction = CGFloat( min( max( percent, 0 ), 100 ) ) / 100

			// Isolate the body so the cutout clears only its outline and fill.
			context.beginTransparencyLayer( auxiliaryInfo: nil )
			context.setStrokeColor( NSColor.black.withAlphaComponent( 0.55 ).cgColor )
			context.setLineWidth( 3.2 )
			context.addPath( body )
			context.strokePath()

			context.saveGState()
			context.addPath( CGPath( roundedRect: inner, cornerWidth: 5.5, cornerHeight: 5.5, transform: nil ) )
			context.clip()
			context.setFillColor( NSColor.black.cgColor )
			context.fill( CGRect( x: inner.minX, y: inner.minY, width: inner.width * fillFraction, height: inner.height ) )
			context.restoreGState()

			if charging || pluggedIn {
				let mark = charging ? outlineBolt : outlinePlug
				context.setLineJoin( .round )
				context.setLineCap( .round )
				context.setBlendMode( .destinationOut )
				context.setFillColor( NSColor.black.cgColor )
				context.setStrokeColor( NSColor.black.cgColor )
				context.setLineWidth( charging ? 9 : 8.5 )
				context.addPath( mark )
				context.drawPath( using: .fillStroke )

				context.setBlendMode( .normal )
				context.addPath( mark )
				if charging {
					context.setLineWidth( 1.6 )
					context.drawPath( using: .fillStroke )
				} else {
					context.fillPath()
				}
			}
			context.endTransparencyLayer()

			let terminal = CGRect( x: 100.5, y: 20, width: 5.5, height: 16 )
			context.setFillColor( NSColor.black.withAlphaComponent( 0.55 ).cgColor )
			context.addPath( CGPath( roundedRect: terminal, cornerWidth: 2.75, cornerHeight: 2.75, transform: nil ) )
			context.fillPath()
			return true
		}
		image.isTemplate = true
		return image
	}

	private static let outlineBolt: CGPath = {
		let path = CGMutablePath()
		path.addLines( between: [
			CGPoint( x: 52, y: 10 ), CGPoint( x: 38, y: 29.5 ), CGPoint( x: 47.5, y: 29.5 ),
			CGPoint( x: 43.5, y: 46 ), CGPoint( x: 59, y: 26 ), CGPoint( x: 49.5, y: 26 ),
		] )
		path.closeSubpath()
		return centeredMark( path, width: 28, height: 48 )
	}()

	private static let outlinePlug: CGPath = {
		let path = CGMutablePath()
		path.move( to: CGPoint( x: 38, y: 20.5 ) )
		path.addCurve( to: CGPoint( x: 40.5, y: 18 ), control1: CGPoint( x: 38, y: 19.12 ), control2: CGPoint( x: 39.12, y: 18 ) )
		path.addLine( to: CGPoint( x: 57.5, y: 18 ) )
		path.addCurve( to: CGPoint( x: 60, y: 20.5 ), control1: CGPoint( x: 58.88, y: 18 ), control2: CGPoint( x: 60, y: 19.12 ) )
		path.addLine( to: CGPoint( x: 60, y: 27.5 ) )
		path.addCurve( to: CGPoint( x: 51.5, y: 36 ), control1: CGPoint( x: 60, y: 32.19 ), control2: CGPoint( x: 56.19, y: 36 ) )
		path.addLine( to: CGPoint( x: 46.5, y: 36 ) )
		path.addCurve( to: CGPoint( x: 38, y: 27.5 ), control1: CGPoint( x: 41.81, y: 36 ), control2: CGPoint( x: 38, y: 32.19 ) )
		path.closeSubpath()

		path.addRoundedRect( in: CGRect( x: 42, y: 9, width: 4.4, height: 10 ), cornerWidth: 2.2, cornerHeight: 2.2 )
		path.addRoundedRect( in: CGRect( x: 51.6, y: 9, width: 4.4, height: 10 ), cornerWidth: 2.2, cornerHeight: 2.2 )
		path.addRoundedRect( in: CGRect( x: 47, y: 34.5, width: 4, height: 11 ), cornerWidth: 2, cornerHeight: 2 )
		return centeredMark( path, width: 32, height: 50 )
	}()

	private static func centeredMark( _ path: CGPath, width: CGFloat, height: CGFloat ) -> CGPath {
		let bounds = path.boundingBoxOfPath
		let scaleX = width / bounds.width, scaleY = height / bounds.height
		var transform = CGAffineTransform(
			a: scaleX, b: 0, c: 0, d: scaleY,
			tx: 51 - bounds.midX * scaleX, ty: 27.5 - bounds.midY * scaleY
		)
		return path.copy( using: &transform ) ?? path
	}
}
