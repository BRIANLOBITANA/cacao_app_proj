# Supplier contacts and quality

## Purpose
Keep supplier contact details and grade suppliers from recorded inspections.

## Flow
1. Staff adds or edits a regular or non-regular supplier contact.
2. Staff records an inspection with total and defective weights.
3. The app computes the inspection grade and updates the supplier's cached grade from the latest five inspections.

## Inputs and outputs
Inputs are supplier name, optional contact details, type, inspected weight, defective weight, and inspection date. Outputs are a supplier record, inspection, cached grade, and activity entry.

## Rules and edge cases
Total weight must be positive. Defective weight must be between zero and total weight. Configured grade thresholds take precedence over defaults. A new supplier may be ungraded. Non-regular status does not establish seller approval.

## Related code
`lib/features/suppliers/presentation/supplier_contacts.dart`, `lib/features/suppliers/presentation/new_inspection_screen.dart`, `lib/data/quality_repository.dart`, `lib/core/grading.dart`.
