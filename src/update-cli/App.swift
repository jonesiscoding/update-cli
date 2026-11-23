//
//  App.swift
//  update-cli
//
//  Main entry point for the update-cli command-line tool.
//
//  - Author:    AMJones <am@jonesiscoding.com>
//  - Copyright: Copyright © 2026-10 AMJones, All rights reserved.
//  - License:   Apache 2.0 + NOTICE (https://github.com/jonesiscoding/udpate-cli/blob/main/LICENSE)
//

import Foundation
import ArgumentParser


@main
public struct UpdateCli: AsyncParsableCommand {
    public static var configuration = CommandConfiguration(
        commandName: "update-cli",
        abstract: "macOS Software Update Data Provider",
        subcommands: [SettingsCommand.self, SofaCommand.self, MdmClientAvailableOsUpdatesCommand.self, SoftwareUpdateCommand.self, VersionsCommand.self, EnforcementCommand.self, PlanCommand.self, JamfManagedSoftwareUpdatePlan.self],
        defaultSubcommand: SettingsCommand.self
    )

    public init() {}
}
