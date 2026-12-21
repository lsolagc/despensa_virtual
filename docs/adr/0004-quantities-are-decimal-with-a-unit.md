# Quantities are decimal with a Unit from day one

v1 only counts whole packages, but the user wants to record partial Consumption later ("used 200 g", "half a pack"). Quantities are stored as decimals with a Unit from the start, so that change needs no data migration. A reader of v1 code will see decimals and Units that the UI never exposes yet: that is deliberate.
