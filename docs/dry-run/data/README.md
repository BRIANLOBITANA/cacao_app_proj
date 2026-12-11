# Fictional seed data

[seed-records.json](seed-records.json) contains 91 ready-to-load Firestore documents for project `cacao-app-9e4c8`. It includes 11 catalog items, opening movements for nonzero balances, five fictional suppliers, a fictional cashier and consolidator, three alerts, and 60 activity entries. Fifty-two activity entries belong to the first officer so their history can cross the 50-row page boundary. All owner references use existing test staff UIDs.

| Existing UID | Role |
| --- | --- |
| `65S2bdzHdZbwDkGTkC7EOOblSNx2` | procurement officer |
| `eh6LXAmTjNSb2rBTHj3tHZzAmot2` | procurement officer |
| `rYvhlR5VA4bcYiTdgNXHe0Or8Gi1` | admin |

These are account identifiers only. No passwords or tokens are stored here. Recheck the live role map before loading. If a UID or role differs, regenerate owner references and review the result before seeding.

The source data uses grams for bean quantities and pieces for tablea and packaging. Each nonzero opening balance has one equal opening stock movement. Supplier names and operational descriptions are invented. The feature files create additional workflow records during testing.

Load only after the approved scoped wipe using [reset instructions](../00-reset.md). The reset script converts timestamps and field values to Firestore REST types. It cannot create Auth accounts or profiles.
