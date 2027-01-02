//
//  PointerTracker.swift
//  FieldDesigner
//

import SwiftUI
#if os(macOS)
import AppKit
#else
import UIKit
#endif

/// Fase di una pressione del tasto destro del mouse.
enum RightMousePhase {
    case began, moved, ended
}

/// Vista trasparente che notifica gli eventi del tasto destro e della rotella
/// del mouse avvenuti sopra di essa.
/// Le coordinate sono nel sistema della vista, con origine in alto a sinistra
/// come in SwiftUI. Non intercetta gli eventi: il tasto sinistro continua ad
/// arrivare ai gesti SwiftUI sottostanti.
#if os(macOS)
struct PointerTracker: NSViewRepresentable {
    /// Pressione, trascinamento e rilascio del tasto destro. Una pressione iniziata
    /// sopra la vista viene seguita fino al rilascio anche fuori dai suoi bordi.
    var onRightMouse: (RightMousePhase, CGPoint) -> Void
    /// Rotella o trackpad: posizione del puntatore e spostamento verticale
    /// (positivo = scorrimento "in su", cioè ingrandire).
    var onScroll: (CGPoint, CGFloat) -> Void
    /// Non usato sul Mac (serve ai gesti a più dita dell'iPad); presente per avere la stessa interfaccia.
    var onMultiTouch: (Bool) -> Void = { _ in }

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
#else

/// Versione per iPad: i gesti a più dita prendono il posto del tasto destro e della rotella.
/// - due dita che si spostano: spostamento della vista (come tasto destro + trascinamento);
/// - pizzico: zoom attorno al punto fra le dita;
/// - rotella o trackpad con il puntatore: zoom (come sul Mac).
/// I gesti sono agganciati alla finestra, così il tocco a un dito continua ad arrivare ai gesti SwiftUI.
struct PointerTracker: UIViewRepresentable {
    var onRightMouse: (RightMousePhase, CGPoint) -> Void
    var onScroll: (CGPoint, CGFloat) -> Void
    /// Vero mentre sono attivi gesti a più dita: i trascinamenti a un dito in corso vanno annullati.
    var onMultiTouch: (Bool) -> Void = { _ in }

    func makeUIView(context: Context) -> TrackerView {
        let view = TrackerView()
        view.apply(self)
        return view
    }

    func updateUIView(_ view: TrackerView, context: Context) {
        view.apply(self)
    }

    final class TrackerView: UIView, UIGestureRecognizerDelegate {
        private var onRightMouse: ((RightMousePhase, CGPoint) -> Void)?
        private var onScroll: ((CGPoint, CGFloat) -> Void)?
        private var onMultiTouch: ((Bool) -> Void)?
        private weak var attachedWindow: UIWindow?
        private var recognizers: [UIGestureRecognizer] = []
        private var lastScale: CGFloat = 1
        private var lastScrollY: CGFloat = 0
        private var panIsInside = false

        func apply(_ tracker: PointerTracker) {
            onRightMouse = tracker.onRightMouse
            onScroll = tracker.onScroll
            onMultiTouch = tracker.onMultiTouch
        }

        override init(frame: CGRect) {
            super.init(frame: frame)
            isUserInteractionEnabled = false
        }

        required init?(coder: NSCoder) { fatalError("init(coder:) non utilizzato") }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            detach()
            guard let window else { return }
            attachedWindow = window

            let pan = UIPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
            pan.minimumNumberOfTouches = 2
            pan.maximumNumberOfTouches = 2
            pan.allowedScrollTypesMask = []

            let pinch = UIPinchGestureRecognizer(target: self, action: #selector(handlePinch(_:)))

            // Rotella e trackpad con il puntatore: nessun tocco, solo scorrimento.
            let scroll = UIPanGestureRecognizer(target: self, action: #selector(handleScroll(_:)))
            scroll.allowedTouchTypes = []
            scroll.allowedScrollTypesMask = .all

            recognizers = [pan, pinch, scroll]
            for recognizer in recognizers {
                recognizer.delegate = self
                recognizer.cancelsTouchesInView = false
                recognizer.delaysTouchesBegan = false
                recognizer.delaysTouchesEnded = false
                window.addGestureRecognizer(recognizer)
            }
        }

        private func detach() {
            for recognizer in recognizers { attachedWindow?.removeGestureRecognizer(recognizer) }
            recognizers = []
            attachedWindow = nil
        }

        deinit {
            let window = attachedWindow
            let list = recognizers
            MainActor.assumeIsolated {
                for recognizer in list { window?.removeGestureRecognizer(recognizer) }
            }
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                               shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { true }

        /// Il gesto vale solo se inizia sopra la vista.
        override func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            bounds.contains(gestureRecognizer.location(in: self))
        }

        @objc private func handlePan(_ recognizer: UIPanGestureRecognizer) {
            let point = recognizer.location(in: self)
            switch recognizer.state {
            case .began:
                onMultiTouch?(true)
                onRightMouse?(.began, point)
            case .changed:
                onRightMouse?(.moved, point)
            case .ended, .cancelled, .failed:
                onRightMouse?(.ended, point)
                onMultiTouch?(false)
            default:
                break
            }
        }

        @objc private func handlePinch(_ recognizer: UIPinchGestureRecognizer) {
            let point = recognizer.location(in: self)
            switch recognizer.state {
            case .began:
                lastScale = 1
                onMultiTouch?(true)
            case .changed:
                // La vista ingrandisce di exp(delta · 0.05): si converte il rapporto di scala in delta.
                let ratio = recognizer.scale / max(lastScale, 1e-6)
                lastScale = recognizer.scale
                let delta = CGFloat(log(Double(max(ratio, 1e-6)))) / 0.05
                if delta != 0 { onScroll?(point, delta) }
            case .ended, .cancelled, .failed:
                onMultiTouch?(false)
            default:
                break
            }
        }

        @objc private func handleScroll(_ recognizer: UIPanGestureRecognizer) {
            let point = recognizer.location(in: self)
            switch recognizer.state {
            case .began:
                lastScrollY = 0
            case .changed:
                let y = recognizer.translation(in: self).y
                // Scorrere "in su" (y negativo) ingrandisce, come sul Mac.
                let delta = (lastScrollY - y) * 0.2
                lastScrollY = y
                if delta != 0 { onScroll?(point, delta) }
            default:
                break
            }
        }
    }
}

#endif
