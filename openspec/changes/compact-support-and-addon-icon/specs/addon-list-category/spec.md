## Purpose

Make AuraGlance and LootGlance easy to find together in Forever's native AddOns list while keeping each addon independently installable.

## ADDED Requirements

### Requirement: Shared Glance category

AuraGlance SHALL declare `Glance` as its category in the packaged TOC. AuraGlance and LootGlance builds that declare this category SHALL appear as separate entries under the same `Glance` heading in Forever's AddOns list.

#### Scenario: Both addons are installed

- **WHEN** the user opens Forever's AddOns list with AuraGlance 1.2.0 and a LootGlance build that declares the `Glance` category
- **THEN** one `Glance` heading contains separate entries for AuraGlance and LootGlance

#### Scenario: AuraGlance is installed on its own

- **WHEN** the user installs AuraGlance 1.2.0 without LootGlance and opens Forever's AddOns list
- **THEN** AuraGlance appears under the `Glance` heading and can be enabled on its own
