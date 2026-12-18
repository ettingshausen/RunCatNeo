/*
 TouchBarRunnerPickerView.swift
 UserInterface

 Created by ettingshausen on 2026/12/18.
 Copyright 2026 ettingshausen

 Licensed under the Apache License, Version 2.0 (the "License");
 you may not use this file except in compliance with the License.
 You may obtain a copy of the License at

 http://www.apache.org/licenses/LICENSE-2.0

 Unless required by applicable law or agreed to in writing, software
 distributed under the License is distributed on an "AS IS" BASIS,
 WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 See the License for the specific language governing permissions and
 limitations under the License.
 */

import AppKit

/// The runner picker's scrolling strip. The Touch Bar never delivers scroll
/// events to the app; the finger stream arrives as `.directTouch` events on
/// the hit-tested view, with the real position on `NSTouch.location(in:)`.
/// The strip therefore scrolls its own content in `touchesMoved(with:)` and
/// treats a movement-free touch as a tap on the runner under the finger, so
/// the whole runner list lives in one swipeable row instead of pages.
final class TouchBarRunnerPickerView: NSView {
    static let cellWidth: CGFloat = 48
    private static let cellSpacing: CGFloat = 8
    private static let dragThreshold: CGFloat = 6

    private let contentStack = NSStackView()
    private var runnerIDs: [String] = []
    private var contentWidth: CGFloat = 0
    private var offset: CGFloat
    private var leadingConstraint: NSLayoutConstraint!
    private var touchStartX: CGFloat?
    private var lastTouchX: CGFloat = 0
    private var dragStartOffset: CGFloat = 0
    private var didDrag = false

    var onOffsetChange: ((CGFloat) -> Void)?
    var onSelection: ((String) -> Void)?

    private var cellStride: CGFloat { Self.cellWidth + Self.cellSpacing }

    init(items: [(id: String, view: NSView)], offset: CGFloat) {
        self.offset = offset
        super.init(frame: NSRect(x: 0, y: 0, width: 0, height: 30))
        translatesAutoresizingMaskIntoConstraints = false
        wantsLayer = true
        layer?.masksToBounds = true
        allowedTouchTypes = [.direct]
        setContentHuggingPriority(NSLayoutConstraint.Priority(1), for: .horizontal)
        setContentCompressionResistancePriority(NSLayoutConstraint.Priority(1), for: .horizontal)

        contentStack.orientation = .horizontal
        contentStack.alignment = .centerY
        contentStack.spacing = Self.cellSpacing
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(contentStack)
        leadingConstraint = contentStack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: -self.offset)
        NSLayoutConstraint.activate([
            leadingConstraint,
            contentStack.centerYAnchor.constraint(equalTo: centerYAnchor),
            heightAnchor.constraint(equalToConstant: 30),
        ])
        runnerIDs = items.map(\.id)
        for item in items {
            contentStack.addArrangedSubview(item.view)
        }
        contentWidth = items.isEmpty
            ? 0
            : CGFloat(items.count) * Self.cellWidth + CGFloat(items.count - 1) * Self.cellSpacing
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    static func clampedOffset(
        _ candidate: CGFloat,
        contentWidth: CGFloat,
        viewportWidth: CGFloat
    ) -> CGFloat {
        min(max(candidate, 0), max(contentWidth - viewportWidth, 0))
    }

    func runnerID(atX x: CGFloat) -> String? {
        let contentX = x + offset
        for (index, runnerID) in runnerIDs.enumerated() {
            let originX = CGFloat(index) * cellStride
            if contentX >= originX, contentX <= originX + Self.cellWidth {
                return runnerID
            }
        }
        return nil
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        guard let superview else { return nil }
        return bounds.contains(convert(point, from: superview)) ? self : nil
    }

    override func layout() {
        super.layout()
        setOffset(Self.clampedOffset(offset, contentWidth: contentWidth, viewportWidth: bounds.width))
    }

    override func touchesBegan(with event: NSEvent) {
        guard let touch = event.touches(matching: .touching, in: self).first else { return }
        let x = touch.location(in: self).x
        touchStartX = x
        lastTouchX = x
        dragStartOffset = offset
        didDrag = false
    }

    override func touchesMoved(with event: NSEvent) {
        guard let startX = touchStartX,
              let touch = event.touches(matching: .touching, in: self).first else {
            return
        }
        let x = touch.location(in: self).x
        lastTouchX = x
        let delta = x - startX
        if !didDrag, abs(delta) >= Self.dragThreshold {
            didDrag = true
        }
        guard didDrag else { return }
        setOffset(Self.clampedOffset(
            dragStartOffset - delta,
            contentWidth: contentWidth,
            viewportWidth: bounds.width
        ))
    }

    override func touchesEnded(with event: NSEvent) {
        guard let startX = touchStartX else { return }
        let touch = event.touches(matching: .ended, in: self).first
            ?? event.touches(matching: .touching, in: self).first
        let x = touch?.location(in: self).x ?? lastTouchX
        touchStartX = nil
        guard !didDrag, abs(x - startX) < Self.dragThreshold else { return }
        if let runnerID = runnerID(atX: x) {
            onSelection?(runnerID)
        }
    }

    override func touchesCancelled(with event: NSEvent) {
        touchStartX = nil
        didDrag = false
    }

    private func setOffset(_ newOffset: CGFloat) {
        guard abs(newOffset - offset) >= 0.5 else { return }
        offset = newOffset
        leadingConstraint.constant = -offset
        onOffsetChange?(offset)
    }
}
