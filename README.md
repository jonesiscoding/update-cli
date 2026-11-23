# Update CLI

`update-cli` is a command-line tool designed to provide detailed and structured information about macOS software updates, for use in update and other administrative workflows.

The CLI tool provides JSON formatted data on macOS software updates, including available versions, enforcement policies, and organizational update plans, utilizing data from MacAdmins SOFA feed and  various macOS update mechanisms and settings.

## Features

The following data can be displayed by `update-cli`: 

- Updates currently available from the `softwareupdate` binary.
- Updates currently listed by the `mdmclient AvailableOsUpdates` command.
- Updates currently being enforced via DDM declarations.
- Software Update Settings enforced via DDM declarations or legacy configuration profiles.
- Available macOS releases from the MacAdmins SOFA feed.
- A list of macOS versions including:
    - Current Version Installed
    - Latest Versions of macOS:
        - Available
        - For the Mac Model / Device
        - For the current MDM enforced software update settings
        - For the organizational update policies
    - Version of any installed "Install macOS" app
    - Next Major, Minor, or Patch Version (vs current version, filtered by eligibility)
- Organizational software update plans details

All data is displayed as JSON, and can be filtered with queries similar to those used by `jq`, allowing quick access to only the specific information needed for your workflow.

## Usage

Run `update-cli` with one of the following subcommands:

### `settings`

Displays the current macOS [SoftwareUpdateSettings](https://developer.apple.com/documentation/devicemanagement/softwareupdatesettings) object as JSON.

Depending on how the device is configured the information may be sourced from DDM declarations, legacy configuration profiles, or local system settings:

- DDM Declaration (com.apple.configuration.softwareupdate.settings)
- Managed Settings (com.apple.softwareupdate, com.apple.applicationaccess)
- System Settings (com.apple.softwareupdate)

```bash
update-cli settings
```

Options:
- `--legacy`: Force evaluation parsing using the legacy profile models.
- `<query>`: Query to apply to the JSON result.

### `feed`
Show data from the MacAdmins SOFA feed. Requests are cached locally via standard HTTP caching protocols to reduce network usage and improve performance. 

```bash
update-cli feed
```

Options:
- `-l, --local`: Use the local host Mac's hardware identifier.
- `-m, --model <model>`: Filter by the given model name.
- `-d, --device <device>`: Filter by the given device name.
- `-e, --eq <eq>`: Filter by the given version or version range.
- `--gte <gte>`: Include only versions greater than or equal to the given version.
- `--gt <gt>`: Include only versions greater than the given version.
- `--lte <lte>`: Include only versions less than or equal to the given version.
- `--lt <lt>`: Include only versions less than the given version.
- `--age <age>`: Include only versions with a release date before X days ago.
- `--latest`: Display only the latest version, after filtering.
- `--next <next>`: Display only the next version to the version given, after filtering.
- `-p, --platform <platform>`: The OS platform feed to fetch (macos, ios).
- `<query>`: Query to apply to the JSON from the SOFA feed.

### `mdmclient`
Show pending macOS updates listed by the 'mdmclient AvailableOsUpdates' command.

```bash
update-cli mdmclient
```

Options:
- `-t, --type <type>`: Update Type (all | config | critical | firmware | major | restart)
- `--count`: Display only the update count.
- `<query>`: Query to apply to the JSON result.

### `softwareupdate`
Show pending macOS updates available from the 'softwareupdate' command.

```bash
update-cli softwareupdate
```

Options:
- `-t, --type <type>`: Update Type (restart | halt | recommended | all | config | bridge | none)
- `--count`: Display only the update count.
- `<query>`: Query to apply to the JSON result.

### `versions`
Using JSON data from the MacAdmins SOFA feed, shows eligible and available releases for macOS, including the latest version released and the latest versions available for the hardware and currently enforced update settings.

| Field | Description |
|-------|-------------|
| current | The currently installed macOS version. |
| latest | The latest macOS version released. |
| model | The latest macOS version available for the model. |
| device | The latest macOS version available for the device board |
| mdm | The latest macOS version available based on enforced update settings. |
| org | The latest macOS version available per organizational settings. |
| installer | The macOS version offered by an installed "Install macOS" app. |
| next.major | Next available version that is an upgrade to the current major version. |
| next.minor | Next available version that is an upgrade to the current minor version. |
| next.patch | Next available version that is an upgrade to the current patch version. |

```bash
update-cli versions
```

Options:
- `-t, --type <type>`: Filter by the given eligibility types (model, device, mdm, org, current, installer, all).
- `--legacy`: Force evaluation parsing using the legacy profile models.
- `--version <version>`: Version constraint (e.g., `--version "^15.0"`, `--version "~15.8"`)
- `<query>`: Query to apply to the JSON from the SOFA feed.

### `enforcement`
Displays the `SoftwareUpdateEnforcementSpecific` object that is enforced by DDM declarations.

```bash
update-cli enforcement
```

Options:
- `--legacy`: Force evaluation parsing using the legacy profile models.

### `plan`
Displays an organizational software update plan for macOS, based on a managed configuration profile targeted with the payload identifier `<org.bundlename>.softwareupdate`.

```bash
update-cli plan
```

Options:
- `-t, --type <type>`: Enforcement Plan Type (deferral, enforce, notify).
- `--legacy`: Force evaluation parsing using the legacy profile models.
- `-T, --target <target>`: Filter by the given version or version range.
- `<query>`: Query to apply to the JSON result.

### `jamf/pro/managed-software-update/plans`
Displays the payload for a POST to the JAMF Pro API "/v1/managed-software-update/plans" endpoint.

```bash
update-cli jamf/pro/managed-software-update/plans
```

Options:
- `--date <date>`:  Enforcement date for DOWNLOAD_INSTALL_SCHEDULE payloads
- `--asap`: Force immediate enforcement for the payload.
- `--deferral`: Number of days deferral is allowed for a DOWNLOAD_INSTALL_ALLOW_DEFERRAL payload
- `--any`: Use a version type of LATEST_ANY
- `--major`: Use a version type of LATEST_MAJOR
- `--minor`: Use a version type of LATEST_MINOR
- `--version <version>`: Specific version to enforce.
- `--device <id>`: The device ID to target for the payload.
- `--action <action>`: (DOWNLOAD_INSTALL_SCHEDULE, DOWNLOAD_INSTALL_RESTART, DOWNLOAD_INSTALL_ALLOW_DEFERRAL, DOWNLOAD_INSTALL, DOWNLOAD_ONLY).
- `<query>`: Query to apply to the JSON result.

## License

This project is licensed under the Apache 2.0 license, with an additional author NOTICE file - see the [LICENSE](https://github.com/jonesiscoding/update-cli/blob/main/LICENSE) and [NOTICE](https://github.com/jonesiscoding/update-cli/blob/main/NOTICE) files for details.

## Acknowledgments

I would like to thank the maintainers of the [MacAdmins SOFA](https://sofa.macadmins.io) for the invaluable resource the feed provides to macOS administrators.

Additionally, many thanks go out my fellow admins in the MacAdmins community, who have shared the knowledge, tools, and questions that have inspired this project.
