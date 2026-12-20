## Purpose

Identify AuraGlance in the native AddOns list with the selected artwork and include its client texture in the installable package.

## ADDED Requirements

### Requirement: AuraGlance icon in the native AddOns list

AuraGlance SHALL declare the approved custom texture, a gold eye with a purple iris and red glint, as its native AddOns list icon in the TOC.

#### Scenario: The user opens the AddOns list

- **WHEN** the user installs the packaged addon and opens Forever's AddOns list after restarting the client
- **THEN** the eye icon appears next to AuraGlance and stays readable at the list's native icon size

### Requirement: Versioned icon asset in the package

The AuraGlance 1.2.0 package SHALL include the game-compatible icon texture at the path declared by `IconTexture`, alongside its existing runtime files.

#### Scenario: Build and verify the release candidate

- **WHEN** the packager builds the addon from the 1.2.0 TOC
- **THEN** `AuraGlance-v1.2.0.zip` contains the icon at the declared installed path
- **AND** the existing TOC Lua load order and reproducibility checks continue to pass
