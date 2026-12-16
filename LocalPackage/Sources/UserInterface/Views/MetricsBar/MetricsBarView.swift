/*
 MetricsBarView.swift
 UserInterface

 Created by Takuto Nakamura on 2026/05/24.
 Copyright 2026 Kyome22 (Takuto Nakamura)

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

import DataSource
import Model
import SwiftUI
import SystemInfoKit

struct MetricsBarView: View {
    @StateObject var store: MetricsBar

    // An exception to passing views nothing but their store. MenuBarExtra(isInserted:) keeps this
    // label alive while the Metrics Bar is hidden, and onDisappear never fires, so isInserted is
    // the only reliable signal for the store to stop observing metrics.
    var isInserted: Bool

    private var usageIndicators: [(icon: String, indicator: UsageIndicator)] {
        var usageIndicators = [(icon: String, indicator: UsageIndicator)]()
        let configuration = store.metricsBarConfiguration
        if configuration.showsCPU, let cpuInfo = store.systemInfoBundle.cpuInfo {
            usageIndicators.append((cpuInfo.icon, UsageIndicator(percentage: cpuInfo.percentage, style: configuration.cpuStyle)))
        }
        if configuration.showsMemory, let memoryInfo = store.systemInfoBundle.memoryInfo {
            usageIndicators.append((memoryInfo.icon, UsageIndicator(percentage: memoryInfo.percentage, style: configuration.memoryStyle)))
        }
        if configuration.showsStorage, let storageInfo = store.systemInfoBundle.storageInfo {
            usageIndicators.append((storageInfo.icon, UsageIndicator(storageInfo: storageInfo, style: configuration.storageStyle)))
        }
        return usageIndicators
    }

    private var size: CGSize {
        var widthArray = [CGFloat]()
        let iconWidth = IndicatorKind.categoryIcon.size.width
        for usageIndicator in usageIndicators {
            widthArray.append(iconWidth + usageIndicator.indicator.size.width)
        }
        if store.metricsBarConfiguration.showsBattery,
           let batteryInfo = store.systemInfoBundle.batteryInfo?.simulated(store.isPreview) {
            if batteryInfo.isInstalled, store.metricsBarConfiguration.batteryStyle == .percentage {
                widthArray.append(iconWidth + IndicatorKind.usageFullLabel.size.width)
            } else {
                widthArray.append(iconWidth)
            }
        }
        if store.metricsBarConfiguration.showsNetwork, store.systemInfoBundle.networkInfo != nil {
            widthArray.append(iconWidth + IndicatorKind.usageHalfLabel.size.width)
        }
        if store.metricsBarConfiguration.showsFan,
           let fanInfo = store.fanInfo?.simulated(store.isPreview), !fanInfo.fans.isEmpty,
           fanInfo.fans[0].rpm > 0 {
            widthArray.append(iconWidth + IndicatorKind.usageFullLabel.size.width)
        }
        if store.metricsBarConfiguration.showsKeyboardBattery,
           let keyboardBattery = store.keyboardBatteries.simulated(store.isPreview) {
            widthArray.append(iconWidth + IndicatorKind.customValueLabelSize(for: keyboardBatteryLabel(keyboardBattery)).width)
        }
        if store.metricsBarConfiguration.showsAITokenUsage,
           let aiTokenUsage = store.aiTokenUsage {
            widthArray.append(iconWidth + IndicatorKind.customValueLabelSize(for: aiTokenUsage.barLabel).width)
        }
        for bundle in store.customMetricsBundles where store.metricsBarConfiguration.showsCustomMetrics(of: bundle.id) {
            widthArray.append(iconWidth + IndicatorKind.customValueLabelSize(for: bundle.metricsBarLabel).width)
        }
        let width = if widthArray.isEmpty {
            IndicatorKind.sleepingCat.size.width
        } else {
            widthArray.joined(separator: IndicatorKind.spacer.size.width)
        }
        return CGSize(width: width, height: 18)
    }

    var body: some View {
        Image(size: size) { context in
            if store.metricsBarConfiguration.isEmpty {
                context.drawBlackImage(origin: .zero, size: IndicatorKind.sleepingCat.size) {
                    Image(.sleepingCat)
                }
            } else {
                var point = CGPoint(x: 0, y: 1)
                for usageIndicator in usageIndicators {
                    drawUsage(context: &context, point: &point, icon: usageIndicator.icon, indicator: usageIndicator.indicator)
                }
                if store.metricsBarConfiguration.showsBattery, let batteryInfo = store.systemInfoBundle.batteryInfo?.simulated(store.isPreview) {
                    drawSystemInfo(context: &context, point: &point, systemInfo: batteryInfo)
                }
                if store.metricsBarConfiguration.showsNetwork, let networkInfo = store.systemInfoBundle.networkInfo {
                    drawSystemInfo(context: &context, point: &point, systemInfo: networkInfo)
                }
                if store.metricsBarConfiguration.showsFan,
                   let fanInfo = store.fanInfo?.simulated(store.isPreview), !fanInfo.fans.isEmpty,
                   fanInfo.fans[0].rpm > 0 {
                    drawFan(context: &context, point: &point, fanInfo: fanInfo)
                }
                if store.metricsBarConfiguration.showsKeyboardBattery,
                   let keyboardBattery = store.keyboardBatteries.simulated(store.isPreview) {
                    drawKeyboardBattery(context: &context, point: &point, keyboardBattery: keyboardBattery)
                }
                if store.metricsBarConfiguration.showsAITokenUsage,
                   let aiTokenUsage = store.aiTokenUsage {
                    drawAITokenUsage(context: &context, point: &point, aiTokenUsage: aiTokenUsage)
                }
                for bundle in store.customMetricsBundles where store.metricsBarConfiguration.showsCustomMetrics(of: bundle.id) {
                    drawCustomMetrics(context: &context, point: &point, bundle: bundle)
                }
            }
        }
        .renderingMode(.template)
        .task {
            await store.send(.viewAppeared(String(describing: Self.self)))
        }
        .task(id: isInserted) {
            await store.send(.isInsertedChanged(isInserted))
        }
        // This will not be called within the MenuBarExtra lifecycle,
        // but I am including it here for the sake of formality.
        .onDisappear {
            Task {
                await store.send(.viewDisappeared)
            }
        }
    }

    private func drawUsage(
        context: inout GraphicsContext,
        point: inout CGPoint,
        icon: String,
        indicator: UsageIndicator
    ) {
        let iconSize = IndicatorKind.categoryIcon.size
        context.drawIcon(systemName: icon, point: point, size: iconSize)
        point.x += iconSize.width
        let indicatorSize = indicator.size
        switch indicator {
        case let .percentage(percentage):
            context.drawBlackText(origin: point, size: indicatorSize) {
                Text(verbatim: percentage.menuBarDescription)
            }
        case let .circularGauge(percentage):
            context.drawCircularGauge(origin: point, size: indicatorSize, ratio: percentage.ratio)
        case let .linearGauge(percentage):
            context.drawLinearGauge(origin: point, size: indicatorSize, ratio: percentage.ratio)
        case let .capacity(byteData):
            context.drawBlackText(origin: point, size: indicatorSize) {
                Text(verbatim: byteData.menuBarDescription(type: .storage))
                    .monospacedDigit()
            }
        }
        point.x += indicatorSize.width + IndicatorKind.spacer.size.width
    }

    private func drawSystemInfo(
        context: inout GraphicsContext,
        point: inout CGPoint,
        systemInfo: any SystemInfo
    ) {
        let iconSize = IndicatorKind.categoryIcon.size
        context.drawIcon(systemName: systemInfo.icon, point: point, size: iconSize)
        point.x += iconSize.width

        switch systemInfo {
        case let batteryInfo as BatteryInfo:
            if batteryInfo.isInstalled, store.metricsBarConfiguration.batteryStyle == .percentage {
                context.drawBlackText(origin: point, size: IndicatorKind.usageFullLabel.size) {
                    Text(verbatim: batteryInfo.percentage.menuBarDescription)
                }
                point.x += IndicatorKind.usageFullLabel.size.width
            }
            point.x += IndicatorKind.spacer.size.width

        case let networkInfo as NetworkInfo:
            let labelSize = IndicatorKind.usageHalfLabel.size
            context.drawBlackText(origin: CGPoint(x: point.x, y: 1), size: labelSize) {
                Text(verbatim: "\u{2B06}\(networkInfo.upload.menuBarDescription(type: .network))")
                    .font(.system(size: 7))
                    .monospaced()
            }
            context.drawBlackText(origin: CGPoint(x: point.x, y: 9), size: labelSize) {
                Text(verbatim: "\u{2B07}\(networkInfo.download.menuBarDescription(type: .network))")
                    .font(.system(size: 7))
                    .monospaced()
            }
            point.x += labelSize.width + IndicatorKind.spacer.size.width

        default:
            break
        }
    }

    private func drawFan(
        context: inout GraphicsContext,
        point: inout CGPoint,
        fanInfo: FanInfo
    ) {
        let iconSize = IndicatorKind.categoryIcon.size
        context.drawIcon(systemName: "fanblades", point: point, size: iconSize)
        point.x += iconSize.width
        context.drawBlackText(origin: point, size: IndicatorKind.usageFullLabel.size) {
            Text(verbatim: "\(Int(fanInfo.fans[0].rpm.rounded()))")
                .monospacedDigit()
        }
        point.x += IndicatorKind.usageFullLabel.size.width + IndicatorKind.spacer.size.width
    }

    private func keyboardBatteryLabel(_ keyboardBattery: BluetoothKeyboardInfo) -> String {
        keyboardBattery.percent.map { "\($0)%" } ?? "--"
    }

    private func drawKeyboardBattery(
        context: inout GraphicsContext,
        point: inout CGPoint,
        keyboardBattery: BluetoothKeyboardInfo
    ) {
        let iconSize = IndicatorKind.categoryIcon.size
        context.drawIcon(systemName: "keyboard", point: point, size: iconSize)
        point.x += iconSize.width
        let labelSize = IndicatorKind.customValueLabelSize(for: keyboardBatteryLabel(keyboardBattery))
        context.drawBlackText(origin: point, size: labelSize) {
            Text(verbatim: keyboardBatteryLabel(keyboardBattery))
                .monospacedDigit()
        }
        point.x += labelSize.width + IndicatorKind.spacer.size.width
    }

    private func drawAITokenUsage(
        context: inout GraphicsContext,
        point: inout CGPoint,
        aiTokenUsage: AITokenUsage
    ) {
        let iconSize = IndicatorKind.categoryIcon.size
        context.drawIcon(systemName: "chart.bar.xaxis", point: point, size: iconSize)
        point.x += iconSize.width
        let labelSize = IndicatorKind.customValueLabelSize(for: aiTokenUsage.barLabel)
        context.drawBlackText(origin: point, size: labelSize) {
            Text(verbatim: aiTokenUsage.barLabel)
                .monospacedDigit()
        }
        point.x += labelSize.width + IndicatorKind.spacer.size.width
    }

    private func drawCustomMetrics(
        context: inout GraphicsContext,
        point: inout CGPoint,
        bundle: CustomMetricsBundle
    ) {
        let iconSize = IndicatorKind.categoryIcon.size
        if let symbolNSImage = bundle.symbolNSImage {
            context.drawIcon(nsImage: symbolNSImage, point: point, size: iconSize)
        } else {
            context.drawIcon(systemName: bundle.snapshot.displaySymbol, point: point, size: iconSize)
        }
        point.x += iconSize.width
        let labelSize = IndicatorKind.customValueLabelSize(for: bundle.metricsBarLabel)
        context.drawBlackText(origin: point, size: labelSize) {
            Text(verbatim: bundle.metricsBarLabel)
                .monospacedDigit()
        }
        point.x += labelSize.width + IndicatorKind.spacer.size.width
    }
}

extension MetricsBar: ObservableObject {}
