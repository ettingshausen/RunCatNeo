/*
 MetricsBarConfiguration.swift
 DataSource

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

import Foundation

public struct MetricsBarConfiguration: Codable, Sendable, Equatable {
    public var showsCPU: Bool
    public var cpuStyle: MetricsBarUsageStyle = .percentage
    public var showsMemory: Bool
    public var memoryStyle: MetricsBarUsageStyle = .percentage
    public var showsStorage: Bool
    public var storageStyle: MetricsBarStorageStyle = .percentage
    public var showsBattery: Bool
    public var batteryStyle: MetricsBarBatteryStyle = .percentage
    public var showsNetwork: Bool
    public var showsFan: Bool = false
    public var showsKeyboardBattery: Bool = false
    public var showsAITokenUsage: Bool = false
    public var visibleCustomMetricsSourceIDs: Set<UUID>

    public var isEmpty: Bool {
        !showsCPU && !showsMemory && !showsStorage && !showsBattery && !showsNetwork
            && !showsFan && !showsKeyboardBattery && !showsAITokenUsage
            && visibleCustomMetricsSourceIDs.isEmpty
    }

    public func showsCustomMetrics(of id: UUID) -> Bool {
        visibleCustomMetricsSourceIDs.contains(id)
    }

    public static let `default` = Self(
        showsCPU: true,
        showsMemory: false,
        showsStorage: false,
        showsBattery: false,
        showsNetwork: false,
        visibleCustomMetricsSourceIDs: []
    )

    public init(
        showsCPU: Bool,
        cpuStyle: MetricsBarUsageStyle = .percentage,
        showsMemory: Bool,
        memoryStyle: MetricsBarUsageStyle = .percentage,
        showsStorage: Bool,
        storageStyle: MetricsBarStorageStyle = .percentage,
        showsBattery: Bool,
        batteryStyle: MetricsBarBatteryStyle = .percentage,
        showsNetwork: Bool,
        showsFan: Bool = false,
        showsKeyboardBattery: Bool = false,
        showsAITokenUsage: Bool = false,
        visibleCustomMetricsSourceIDs: Set<UUID>
    ) {
        self.showsCPU = showsCPU
        self.cpuStyle = cpuStyle
        self.showsMemory = showsMemory
        self.memoryStyle = memoryStyle
        self.showsStorage = showsStorage
        self.storageStyle = storageStyle
        self.showsBattery = showsBattery
        self.batteryStyle = batteryStyle
        self.showsNetwork = showsNetwork
        self.showsFan = showsFan
        self.showsKeyboardBattery = showsKeyboardBattery
        self.showsAITokenUsage = showsAITokenUsage
        self.visibleCustomMetricsSourceIDs = visibleCustomMetricsSourceIDs
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        showsCPU = try container.decode(Bool.self, forKey: .showsCPU)
        cpuStyle = container.decode(MetricsBarUsageStyle.self, forKey: .cpuStyle, default: .percentage)
        showsMemory = try container.decode(Bool.self, forKey: .showsMemory)
        memoryStyle = container.decode(MetricsBarUsageStyle.self, forKey: .memoryStyle, default: .percentage)
        showsStorage = try container.decode(Bool.self, forKey: .showsStorage)
        storageStyle = container.decode(MetricsBarStorageStyle.self, forKey: .storageStyle, default: .percentage)
        showsBattery = try container.decode(Bool.self, forKey: .showsBattery)
        batteryStyle = container.decode(MetricsBarBatteryStyle.self, forKey: .batteryStyle, default: .percentage)
        showsNetwork = try container.decode(Bool.self, forKey: .showsNetwork)
        showsFan = container.decode(Bool.self, forKey: .showsFan, default: false)
        showsKeyboardBattery = container.decode(Bool.self, forKey: .showsKeyboardBattery, default: false)
        showsAITokenUsage = container.decode(Bool.self, forKey: .showsAITokenUsage, default: false)
        visibleCustomMetricsSourceIDs = try container.decode(Set<UUID>.self, forKey: .visibleCustomMetricsSourceIDs)
    }
}
