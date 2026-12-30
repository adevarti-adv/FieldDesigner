//
//  PointerTracker.swift
//  FieldDesigner
//

import SwiftUI
import AppKit

/// Fase di una pressione del tasto destro del mouse.
enum RightMousePhase {
    case began, moved, ended
}

/// Vista trasparente che notifica gli eventi del tasto destro e della rotella
/// del mouse avvenuti sopra di essa.
/// Le coordinate sono nel sistema della vista, con origine in alto a sinistra
/// come in SwiftUI. Non intercetta gli eventi: il tasto sinistro continua ad
/// arrivare ai gesti SwiftUI sottostanti.
struct PointerTracker: NSViewRepresentable {
    /// Pressione, trascinamento e rilascio del tasto destro. Una pressione iniziata
    /// sopra la vista viene seguita fino al rilascio anche fuori dai suoi bordi.
    var onRightMouse: (RightMousePhase, CGPoint) -> Void
    /// Rotella o trackpad: posizione del puntatore e spostamento verticale
    /// (positivo = scorrimento "in su", cioè ingrandire).
    var onScroll: (CGPoint, CGFloat) -> Void

    func makeNSView(context: Context) -> TrackerView {
        let view = TrackerView()
        view.onRightMouse = onRightMouse
        view.onScroll = onScroll
        return view
    }

    func updateNSView(_ view: TrackerView, context: Context) {
        view.onRightMouse = onRightMouse
        view.onScroll = onScroll
    }

    final class TrackerView: NSView {
        var onRightMouse: ((RightMousePhase, CGPoint) -> Void)?
        var onScroll: ((CGPoint, CGFloat) -> Void)?
        private var monitor: Any?
        /// Vero fra la pressione del tasto destro (iniziata sopra la vista) e il rilascio.
        private var isRightMouseActive = false

        override var isFlipped: Bool { true }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            if let monitor {
                NSEvent.removeMonitor(monitor)
                self.monitor = nil
            }
            isRightMouseActive = false
            guard window != nil else { return }
            monitor = NSEvent.addLocalMonitorForEvents(
                matching: [.rightMouseDown, .rightMouseDragged, .rightMouseUp, .scrollWheel]
            ) { [weak self] event in
                MainActor.assumeIsolated {
                    self?.handle(event)
                }
                return event
            }
        }

        private func handle(_ event: NSEvent) {
            guard event.window === window else { return }
            let point = convert(event.locationInWindow, from: nil)

            switch event.type {
            case .rightMouseDown:
                guard bounds.contains(point) else { return }
                isRightMouseActive = true
                onRightMouse?(.began, point)
            case .rightMouseDragged:
                guard isRightMouseActive else { return }
                onRightMouse?(.moved, point)
            case .rightMouseUp:
                guard isRightMouseActive else { return }
                isRightMouseActive = false
                onRightMouse?(.ended, point)
            case .scrollWheel:
                guard bounds.contains(point) else { return }
                // Rotella: scatti di circa 1; trackpad: valori precisi in punti.
                let delta = event.hasPreciseScrollingDeltas ? event.scrollingDeltaY * 0.2 : event.scrollingDeltaY * 2
                if delta != 0 { onScroll?(point, delta) }
            default:
                break
            }
        }
    }
}
