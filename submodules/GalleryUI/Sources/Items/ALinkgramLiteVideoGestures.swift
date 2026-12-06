// [ALinkgram Lite] Video gallery additions (whole file is ALinkgram Lite code):
//  - drag horizontally on a playing or paused video to scrub: the full screen width moves at most
//    min(duration, 120 s); playback pauses while dragging, a "target / total" bubble shows the position,
//    and the video seeks once on release (a cancelled drag does not seek);
//  - previous / next item buttons at the screen edges, shown together with the playback controls.
// Telegram's own hold-to-speed-up keeps working while the finger stays still; moving sideways ends it and scrubs.
import Foundation
import UIKit
import Display
import ComponentFlow
import GlassBackgroundComponent
import UniversalMediaPlayer
import ALinkgramLiteCore

final class ALinkgramLiteVideoGestures: NSObject, UIGestureRecognizerDelegate {
    struct Environment {
        var status: () -> MediaPlayerStatus?
        var isSeekable: () -> Bool
        var isZoomed: () -> Bool
        /// Ends Telegram's hold-to-speed-up (it starts after a 0.3 s hold anywhere on the video).
        var endSpeedUp: () -> Void
        var seek: (Double) -> Void
        var play: () -> Void
        var pause: () -> Void
        var setInteracting: (Bool) -> Void
        var canGoToPreviousItem: () -> Bool
        var canGoToNextItem: () -> Bool
        var goToPreviousItem: () -> Void
        var goToNextItem: () -> Void
        var relayout: () -> Void
        var previousLabel: String
        var nextLabel: String
    }

    private struct Scrub {
        var startTimestamp: Double
        var duration: Double
        var range: Double
        var wasPlaying: Bool
        var target: Double
    }

    /// Touches that start this close to the left or right edge page between items instead of scrubbing.
    private static let edgeWidth: CGFloat = 24.0
    private static let maximumRange: Double = 120.0

    private weak var hostView: UIView?
    private var environment: Environment?
    private var panRecognizer: UIPanGestureRecognizer?
    private weak var pagerScrollView: UIScrollView?
    private var scrub: Scrub?

    private let indicatorView = UIView()
    private let indicatorIcon = UIImageView()
    private let indicatorLabel = UILabel()

    private let previousButton = NavigationButton(symbol: "backward.end.fill")
    private let nextButton = NavigationButton(symbol: "forward.end.fill")

    var isScrubbing: Bool {
        return self.scrub != nil
    }

    func attach(to view: UIView, environment: Environment) {
        self.environment = environment
        guard self.hostView !== view else {
            return
        }
        self.hostView = view

        let pan = UIPanGestureRecognizer(target: self, action: #selector(self.panGesture(_:)))
        pan.delegate = self
        pan.maximumNumberOfTouches = 1
        view.addGestureRecognizer(pan)
        self.panRecognizer = pan

        self.indicatorView.backgroundColor = UIColor(white: 0.0, alpha: 0.6)
        self.indicatorView.layer.cornerRadius = 14.0
        self.indicatorView.isUserInteractionEnabled = false
        self.indicatorView.alpha = 0.0
        self.indicatorIcon.tintColor = .white
        self.indicatorIcon.contentMode = .center
        self.indicatorLabel.textColor = .white
        self.indicatorLabel.textAlignment = .center
        self.indicatorLabel.font = UIFont.monospacedDigitSystemFont(ofSize: 20.0, weight: .semibold)
        self.indicatorView.addSubview(self.indicatorIcon)
        self.indicatorView.addSubview(self.indicatorLabel)
        view.addSubview(self.indicatorView)

        self.previousButton.accessibilityLabel = environment.previousLabel
        self.nextButton.accessibilityLabel = environment.nextLabel
        self.previousButton.action = { [weak self] in
            self?.environment?.goToPreviousItem()
        }
        self.nextButton.action = { [weak self] in
            self?.environment?.goToNextItem()
        }
        view.addSubview(self.previousButton)
        view.addSubview(self.nextButton)
    }

    /// Lays out the edge buttons around the playback controls (vertical centre `centerY`).
    func layout(size: CGSize, safeInsets: UIEdgeInsets, centerY: CGFloat, controlsVisible: Bool, transition: ContainedViewLayoutTransition) {
        guard let hostView = self.hostView, let environment = self.environment else {
            return
        }
        self.connectPagerIfNeeded()

        hostView.bringSubviewToFront(self.previousButton)
        hostView.bringSubviewToFront(self.nextButton)
        hostView.bringSubviewToFront(self.indicatorView)

        let buttonSize: CGFloat = 44.0
        let inset: CGFloat = 10.0
        let previousFrame = CGRect(x: safeInsets.left + inset, y: floor(centerY - buttonSize / 2.0), width: buttonSize, height: buttonSize)
        let nextFrame = CGRect(x: size.width - safeInsets.right - inset - buttonSize, y: floor(centerY - buttonSize / 2.0), width: buttonSize, height: buttonSize)
        let showButtons = controlsVisible && self.scrub == nil
        self.previousButton.update(frame: previousFrame, isVisible: showButtons && environment.canGoToPreviousItem(), transition: transition)
        self.nextButton.update(frame: nextFrame, isVisible: showButtons && environment.canGoToNextItem(), transition: transition)

        self.layoutIndicator(in: size)
    }

    private func connectPagerIfNeeded() {
        guard self.pagerScrollView == nil, let pan = self.panRecognizer else {
            return
        }
        var current = self.hostView?.superview
        while let view = current {
            if let scrollView = view as? UIScrollView, scrollView.isPagingEnabled {
                // Paging waits until the scrub gesture has declined, so a drag on a playing video scrubs.
                scrollView.panGestureRecognizer.require(toFail: pan)
                self.pagerScrollView = scrollView
                return
            }
            current = view.superview
        }
    }

    // MARK: Gesture

    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard let pan = gestureRecognizer as? UIPanGestureRecognizer, let view = self.hostView, let environment = self.environment else {
            return false
        }
        if !ALinkgramLiteFeatures.videoScrubEnabled {
            return false
        }
        let velocity = pan.velocity(in: view)
        let translation = pan.translation(in: view)
        let dx = abs(translation.x) > 0.0 ? abs(translation.x) : abs(velocity.x)
        let dy = abs(translation.y) > 0.0 ? abs(translation.y) : abs(velocity.y)
        if dx < dy {
            return false
        }
        let start = pan.location(in: view).x - translation.x
        if start < Self.edgeWidth || start > view.bounds.width - Self.edgeWidth {
            return false
        }
        // A horizontal drag always scrubs, also after a hold started Telegram's speed-up (it ends then):
        // otherwise a drag that began with a short pause paged or changed the speed instead.
        if !environment.isSeekable() || environment.isZoomed() {
            return false
        }
        guard let status = environment.status(), status.duration > 0.5 else {
            return false
        }
        return true
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
        return false
    }

    /// The gallery's paging scroll view waits for the scrub gesture to decline, decided per touch (the scroll view may
    /// not be an ancestor yet when the item is first laid out).
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldBeRequiredToFailBy otherGestureRecognizer: UIGestureRecognizer) -> Bool {
        if let scrollView = otherGestureRecognizer.view as? UIScrollView, scrollView.isPagingEnabled, otherGestureRecognizer === scrollView.panGestureRecognizer {
            return true
        }
        return false
    }

    @objc private func panGesture(_ pan: UIPanGestureRecognizer) {
        guard let view = self.hostView, let environment = self.environment else {
            return
        }
        switch pan.state {
        case .began:
            environment.endSpeedUp()
            guard let status = environment.status() else {
                return
            }
            var wasPlaying = false
            if case .playing = status.status {
                wasPlaying = true
            }
            let range = min(status.duration, Self.maximumRange)
            self.scrub = Scrub(startTimestamp: status.timestamp, duration: status.duration, range: range, wasPlaying: wasPlaying, target: status.timestamp)
            if wasPlaying {
                environment.pause()
            }
            environment.setInteracting(true)
            self.updateScrub(translation: pan.translation(in: view).x, width: view.bounds.width)
            UIView.animate(withDuration: 0.15, animations: {
                self.indicatorView.alpha = 1.0
                self.previousButton.alpha = 0.0
                self.nextButton.alpha = 0.0
            })
        case .changed:
            self.updateScrub(translation: pan.translation(in: view).x, width: view.bounds.width)
        case .ended, .cancelled, .failed:
            guard let scrub = self.scrub else {
                return
            }
            self.scrub = nil
            if pan.state == .ended {
                environment.seek(scrub.target)
            }
            if scrub.wasPlaying {
                environment.play()
            }
            environment.setInteracting(false)
            UIView.animate(withDuration: 0.2, animations: {
                self.indicatorView.alpha = 0.0
            })
            environment.relayout()
        default:
            break
        }
    }

    private func updateScrub(translation: CGFloat, width: CGFloat) {
        guard var scrub = self.scrub, width > 0.0 else {
            return
        }
        let delta = Double(translation / width) * scrub.range
        scrub.target = max(0.0, min(scrub.duration, scrub.startTimestamp + delta))
        self.scrub = scrub

        let symbol = scrub.target >= scrub.startTimestamp ? "goforward" : "gobackward"
        self.indicatorIcon.image = UIImage(systemName: symbol, withConfiguration: UIImage.SymbolConfiguration(pointSize: 36.0, weight: .semibold))
        self.indicatorLabel.text = "\(Self.format(scrub.target)) / \(Self.format(scrub.duration))"
        if let size = self.hostView?.bounds.size {
            self.layoutIndicator(in: size)
        }
    }

    private func layoutIndicator(in size: CGSize) {
        let labelSize = self.indicatorLabel.sizeThatFits(CGSize(width: size.width, height: 40.0))
        let width = max(150.0, ceil(labelSize.width) + 36.0)
        let height: CGFloat = 104.0
        self.indicatorView.frame = CGRect(x: floor((size.width - width) / 2.0), y: floor((size.height - height) / 2.0), width: width, height: height)
        self.indicatorIcon.frame = CGRect(x: 0.0, y: 12.0, width: width, height: 44.0)
        self.indicatorLabel.frame = CGRect(x: 0.0, y: 62.0, width: width, height: 28.0)
    }

    static func format(_ seconds: Double) -> String {
        let total = max(0, Int(seconds.rounded(.down)))
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let secs = total % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, secs)
        } else {
            return String(format: "%d:%02d", minutes, secs)
        }
    }

    // MARK: Buttons

    private final class NavigationButton: UIView {
        var action: (() -> Void)?

        private let container = GlassBackgroundContainerView()
        private let background = GlassBackgroundView()
        private let icon = UIImageView()

        init(symbol: String) {
            super.init(frame: CGRect())
            self.isAccessibilityElement = true
            self.accessibilityTraits = .button
            self.icon.image = UIImage(systemName: symbol, withConfiguration: UIImage.SymbolConfiguration(pointSize: 17.0, weight: .semibold))
            self.icon.tintColor = .white
            self.icon.contentMode = .center
            self.icon.isUserInteractionEnabled = false
            self.addSubview(self.container)
            self.container.contentView.addSubview(self.background)
            self.background.contentView.addSubview(self.icon)
            self.background.contentView.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(self.tapped)))
            self.alpha = 0.0
            self.isUserInteractionEnabled = false
        }

        required init?(coder: NSCoder) {
            fatalError("init(coder:) has not been implemented")
        }

        @objc private func tapped() {
            self.action?()
        }

        override func accessibilityActivate() -> Bool {
            self.action?()
            return true
        }

        func update(frame: CGRect, isVisible: Bool, transition: ContainedViewLayoutTransition) {
            let componentTransition = ComponentTransition(transition)
            transition.updateFrame(view: self, frame: frame)
            let bounds = CGRect(origin: CGPoint(), size: frame.size)
            componentTransition.setFrame(view: self.container, frame: bounds)
            self.container.update(size: frame.size, isDark: true, transition: componentTransition)
            componentTransition.setFrame(view: self.background, frame: bounds)
            self.background.update(size: frame.size, cornerRadius: frame.height * 0.5, isDark: true, tintColor: .init(kind: .custom(style: .clear, color: UIColor(white: 0.0, alpha: 0.2))), isInteractive: true, isVisible: isVisible, transition: componentTransition)
            self.icon.frame = bounds
            transition.updateAlpha(layer: self.layer, alpha: isVisible ? 1.0 : 0.0)
            self.isUserInteractionEnabled = isVisible
            self.accessibilityElementsHidden = !isVisible
        }
    }
}
