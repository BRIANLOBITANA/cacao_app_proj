# Test data

All names, accounts, codes, and contacts below are fictional. Weights use kilograms unless a case says grams. Money uses Philippine pesos. Each feature ID has five valid, five invalid, and five edge cases. Cases marked pending describe the expected business decision and are not executable acceptance tests until clarified.

## F01 Requisition triggers and filing

Preconditions for this set. Signed in, catalog item BEAN-75 exists. Actor is procurement officer.

| Case | Set | Input or action | Expected result |
| --- | --- | --- | --- |
| F01-V01 | Valid | low-stock trigger, pouch item | Draft saved with selected trigger and line |
| F01-V02 | Valid | Open the current weekly reminder and request 12 kg beans | An officer saves one linked weekly draft. Staff can open it from the reminder. |
| F01-V03 | Valid | Open a lean-season shortfall alert and request 30 kg beans | An officer saves one linked stockpile draft. The detail shows the alert and shortfall. |
| F01-V04 | Valid | Open Urgent request and request 5 packs of stickers | The form preselects the urgent trigger and saves that value with the line. |
| F01-V05 | Valid | urgent trigger, two item lines | Draft saved with selected trigger and line |
| F01-I01 | Invalid | no trigger | Select a trigger; no operational write |
| F01-I02 | Invalid | zero item lines | Add at least one line; no operational write |
| F01-I03 | Invalid | negative requested quantity | Quantity must be positive; no operational write |
| F01-I04 | Invalid | blank item code | Select an item; no operational write |
| F01-I05 | Invalid | duplicate line item | Duplicate item line; no operational write |
| F01-E01 | Edge | stock exactly at reorder | Prefill the item once because stock equals reorder point |
| F01-E02 | Edge | notes empty | Save draft with empty notes |
| F01-E03 | Edge | notes 250 characters | Save draft when the configured notes limit accepts 250 characters |
| F01-E04 | Edge | item name with apostrophe | Save the apostrophe unchanged |
| F01-E05 | Edge | retry same draft ID | Existing draft remains a single record after retry |

### Automatic purchasing reminders

| Input or action | Expected result |
| --- | --- |
| Admin saves a lean forecast with 10 kg demand and 8 kg supply | After refresh, one active alert shows a 2 kg shortfall. Acknowledge and then resolve to record the actor and time for each action. |
| Season is normal, demand is met, or an officer tries to change the demand | Neither forecast scenario yields a stockpile alert. The officer cannot change planning demand. |
| Sign in on or after Monday 9 a.m. Manila time | The app shows one reminder for the current week. The reminders and stockpile alerts create no requisition until an officer explicitly saves a draft. |
| Two officers open the same reminder and try to save drafts | Firestore accepts the first linked draft. The reminder retains the first requisition ID and the other save fails atomically. |
| Refresh again or retry after reconnecting | The same forecast month and purchase week retain their existing alert and reminder IDs. |

## F02 Form output and manager decision

Use a submitted requisition with a signed paper decision available. Sign in as a manager or admin for review and as a procurement officer to revise a returned draft.

| Case | Set | Input or action | Expected result |
| --- | --- | --- | --- |
| F02-V01 | Valid | print draft PDF | Print preview opens |
| F02-V02 | Valid | save draft PDF | PDF is exported |
| F02-V03 | Valid | manager approves another user's submission with one JPEG | Request is approved and the signed page is saved |
| F02-V04 | Valid | return for revision with a reason | Request returns to draft, and the reason appears in review history |
| F02-V05 | Valid | cancel a submission with a reason | Request is cancelled, and the reason appears in review history |
| F02-I01 | Invalid | approve without scan | Attach at least one signed page; no operational write |
| F02-I02 | Invalid | blank manager name | Enter manager name; no operational write |
| F02-I03 | Invalid | scan above 400 KB | Scan exceeds size limit; no operational write |
| F02-I04 | Invalid | approve a draft | Only submitted requests can be reviewed; no operational write |
| F02-I05 | Invalid | approve your own submission or attempt approval as an officer | Approval is rejected |
| F02-E01 | Edge | 83 lines in PDF | Create a readable multipage PDF with all 83 lines |
| F02-E02 | Edge | one 400 KB scan | Accept a page at the configured 400 KB limit |
| F02-E03 | Edge | two ordered scan pages | Store pages in page order |
| F02-E04 | Edge | revise and resubmit a returned request | The original return remains in review history and the new submission can be reviewed |
| F02-E05 | Edge | same decision sent twice | Reject the repeated decision; existing review remains |

## F03 Assignment, cash advance, acknowledgment, and reconciliation

Use an approved request with a consolidator and supplier. Sign in as a procurement officer, then use a manager or admin account for the override case.

| Case | Set | Input or action | Expected result |
| --- | --- | --- | --- |
| F03-V01 | Valid | Regular farmer with acknowledgment A-01 and signed acknowledgment image | Save the acknowledgment number on cash release and reopen the signed image from the assignment. Cash, receipt and returned change reconcile to zero. |
| F03-V02 | Valid | non-regular seller without acknowledgment | Cash, receipt and returned change reconcile to zero |
| F03-V03 | Valid | ₱1,000 issued, ₱850 in saved receipts, ₱150 returned | Cash difference is ₱0 |
| F03-V04 | Valid | two receipt lines and exact change | Cash, receipt and returned change reconcile to zero |
| F03-V05 | Valid | second assignment reconciled | Cash, receipt and returned change reconcile to zero |
| F03-I01 | Invalid | cash before assignment | Assign consolidator first; no operational write |
| F03-I02 | Invalid | regular supplier without acknowledgment | Enter acknowledgment number; no operational write |
| F03-I03 | Invalid | receipt before cash | Issue cash first; no operational write |
| F03-I04 | Invalid | negative returned amount | Returned amount must be nonnegative; no operational write |
| F03-I05 | Invalid | ₱1,000 issued, ₱850 in saved receipts, officer enters ₱100 returned | Officer cannot reconcile the ₱50 difference. A manager or admin can reconcile with a reason, and the app stores the difference and their user ID. |
| F03-E01 | Edge | zero change exactly | Reconcile with ₱0 returned when purchase equals advance |
| F03-E02 | Edge | one-cent unit price | Record ₱0.01 unit price |
| F03-E03 | Edge | same receipt number across two lines | Keep two receipt lines under the same receipt number |
| F03-E04 | Edge | mark purchasing done with cash issued and zero saved receipt lines | Purchasing stays open. Save a receipt line and retry. |
| F03-E05 | Edge | Four general receipt lines in one save | Save up to three lines per operation. Use a second save for the remaining line. |

For a regular supplier, copy the advance message, contact the named recipient, and record the method and contact name. The record and activity entry retain the contact name, method, recorder, and server timestamp. Reject blank names, repeated entries, and writes without the paired activity record. Cash release and receipt images can be reopened from their assignment or receipt.

## F04 Wet purchase

Preconditions for this set. Regular farmer Maya Test Farm and a wet assignment exist. A staff member records the pickup and the consolidator attribution.

| Case | Set | Input or action | Expected result |
| --- | --- | --- | --- |
| F04-V01 | Valid | 30 kg good pods, 2 kg defective, 8 kg beans | Record 32 kg of pods and 8 kg of extracted beans. The defect rate is 6.25%. |
| F04-V02 | Valid | 24 kg good, 0 kg defective, 6 kg beans | Record 24 kg of pods and 6 kg of extracted beans. The defect rate is 0%. |
| F04-V03 | Valid | Hidden 1 kg moved from initially good pods in F04-V01 | Record 29 kg good and 3 kg defective after opening. The total remains 32 kg and the defect rate is 9.37%. |
| F04-V04 | Valid | Two farmer deliveries on distinct assignments | Record both inspections and pool the defective and total weights across the latest five inspections for the supplier. |
| F04-V05 | Valid | Valid 0 percent defects | Record the inspection and apply the configured grade cutoff to the zero defect rate. |
| F04-I01 | Invalid | Negative defective weight | Reject the inspection. |
| F04-I02 | Invalid | Hidden defects exceed initially good pod weight | Reject the inspection. |
| F04-I03 | Invalid | Zero extracted beans | Reject the inspection. Extracted bean weight must be positive and fit within the remaining good pods. |
| F04-I04 | Invalid | Blank or anonymous supplier | Require a named supplier on the assignment to attribute the grade to a farmer. |
| F04-I05 | Invalid | Payment before QA, or quantity differs from the extracted weight | Reject the receipt. The first wet receipt uses the extracted weight from the linked pickup inspection. |
| F04-E01 | Edge | Zero hidden defects | Retain zero hidden-defect weight. |
| F04-E02 | Edge | All pods defective | Reject the inspection because no positive bean weight fits within the remaining good pods. |
| F04-E03 | Edge | 0.001 kg beans | Record exactly 1 g if adjusted good pod weight is at least 1 g. |
| F04-E04 | Edge | Duplicate pickup on the same assignment | Reject a second inspection and keep the original record. |
| F04-E05 | Edge | Weight precision | Store integer grams. Accept up to three decimal places in kilograms. |

For F04-V03, enter ₱120/kg and save the receipt for the inspected 8 kg. It totals ₱960 and rejects a second payment. Capture Maya's signed confirmation against the same inspection, attach the receipt image, and reopen both. Copy the pickup summary and log how and to whom the weights were shared.

## Dried-bean quote checks

Use an approved requisition for 20 kg of dried cacao and an active consolidator. Approve Santiago Cacao Farm and Mendoza Cacao Farm. Leave Garcia Cacao Farm unapproved.

| Action | Expected result |
| --- | --- |
| Start a dry assignment and request a quote from Santiago Cacao Farm | The assignment and request are saved, and cash issuance is unavailable |
| Decline Santiago with a reason, then request from Mendoza | Both quotes remain visible with their respective statuses |
| Agree 18 kg at ₱100/kg using reference Q-27 | The assignment records Mendoza and the agreed quote terms |
| Try to agree with a blank reference or an unapproved seller | The quote stays requested and the assignment has no agreement |
| Issue cash, then open the receipt form before QA | Payment stays unavailable until accepted weight is recorded |
| Complete QA with 17 kg accepted and save a receipt | The receipt links to Q-27 and the pickup inspection, uses ₱100/kg, and totals ₱1,700 |
| Attempt to save a receipt above 18 kg or at a different price | The receipt is rejected |

## F05 Dried purchase

Preconditions for this set. Approved seller Shop A and a dried assignment exist. A staff member records the pickup and consolidator attribution.

| Case | Set | Input or action | Expected result |
| --- | --- | --- | --- |
| F05-V01 | Valid | 20 kg quoted and accepted at pickup | Record 20 kg accepted and zero rejected with an accepted outcome. The seller’s inspection history and pooled defect rate update. |
| F05-V02 | Valid | 20 kg offered, 1 kg rejected | Record 19 kg accepted and 1 kg rejected with a partially accepted outcome. Mold, insect, and foreign matter weights may sum to at most 1 kg. Moisture is recorded separately. |
| F05-V03 | Valid | Replacement passes re-inspection | Record the replacement as accepted and link it to the original pickup. Both inspections remain visible in purchase and seller history. |
| F05-V04 | Valid | Approved seller B chosen after seller A's quote is declined | The assignment uses seller B's agreed quote. Accepted weight alone is paid and B's quality history updates. |
| F05-V05 | Valid | Receipt for 19 kg accepted | Pay for 19 kg at the agreed price per kg. The receipt links to the verified inspection chain and its total is used for cash reconciliation. |
| F05-I01 | Invalid | Unapproved seller | Reject the dry assignment or quote. |
| F05-I02 | Invalid | Payment before QA | Reject the receipt until a pickup inspection is available. |
| F05-I03 | Invalid | Negative quoted price | Reject the quote. |
| F05-I04 | Invalid | Receipt includes rejected beans | Reject quantities that differ from the verified payable accepted weight. |
| F05-I05 | Invalid | Replacement without re-inspection | Reject payment while a replacement request is open. |
| F05-E01 | Edge | Zero rejected weight | Record the entire inspected lot as accepted. A replacement request requires rejected weight. |
| F05-E02 | Edge | All beans rejected | Close without a receipt or payment. Return the advance at cash reconciliation. |
| F05-E03 | Edge | 0.001 kg rejected | Record exactly 1 g as rejected and subtract it from accepted weight. |
| F05-E04 | Edge | Quote changed before agreement | Require the agreed quote on the same purchase assignment. |
| F05-E05 | Edge | Repeat inspection of a requested replacement | Keep an append-only history. Each re-inspection references the original pickup and the preceding request. |

## F06 Wet receiving

Preconditions for this set. Wet purchase P-W01 and box B-02 exist. Actor is logbook keeper.

| Case | Set | Input or action | Expected result |
| --- | --- | --- | --- |
| F06-V01 | Valid | Save wet batch with variance −0.250 kg and a shortage report |
| F06-V02 | Valid | Save wet batch with variance 0 kg and no discrepancy report |
| F06-V03 | Valid | Save wet batch with variance +0.250 kg and an excess report |
| F06-V04 | Valid | batch in box B-03 | Batch saved with signed delivery variance |
| F06-V05 | Valid | second wet supplier batch | Batch saved with signed delivery variance |
| F06-I01 | Invalid | zero arrival weight | Received weight must be positive; no operational write |
| F06-I02 | Invalid | blank box | Enter fermentation box; no operational write |
| F06-I03 | Invalid | blank supplier | Enter supplier; no operational write |
| F06-I04 | Invalid | unknown purchase line | Purchase line not found; no operational write |
| F06-I05 | Invalid | Same delivery ID reused with a different box, duration, or weight | Reject the conflicting delivery and retain the original batch and event. |
| F06-E01 | Edge | 0.001 kg shortage | Show 0.001 kg shortage |
| F06-E02 | Edge | 0.001 kg excess | Show “Weights match” and no discrepancy |
| F06-E03 | Edge | same purchase and receipt weight | Record full 120-character box reference |
| F06-E04 | Edge | late-night arrival | Reject 121-character reference with validation error |
| F06-E05 | Edge | Disconnect with a paid wet receipt cached, queue a delivery, reconnect, then replay the same delivery | One signed variance event and one linked fermentation batch persist. |

## F07 Dried receiving

Preconditions for this set. A purchased receipt for a catalog dried-bean item exists. A staff member records rack R-03 at receiving.

| Case | Set | Input or action | Expected result |
| --- | --- | --- | --- |
| F07-V01 | Valid | Save dried arrival with −0.500 kg shortage at rack R-03 |
| F07-V02 | Valid | Save dried arrival with 0 kg variance at rack R-03 |
| F07-V03 | Valid | Save dried arrival with +0.300 kg excess at rack R-03 |
| F07-V04 | Valid | store on rack R-04 | Arrival and rack saved with signed variance |
| F07-V05 | Valid | second dried batch | Arrival and rack saved with signed variance |
| F07-I01 | Invalid | zero received weight | Received weight must be positive; no operational write |
| F07-I02 | Invalid | blank rack | Enter storage rack; no operational write |
| F07-I03 | Invalid | unknown seller | Seller not found; no operational write |
| F07-I04 | Invalid | Same delivery ID reused with a different rack or quantity | Reject the conflicting delivery and retain the original lot, inventory movement, and event. |
| F07-I05 | Invalid | wet receipt sent to dry rack | Select a dried-bean receipt; no operational write |
| F07-E01 | Edge | 0.001 kg variance | Show 0.001 kg variance |
| F07-E02 | Edge | exact weight | Record no discrepancy for exact match |
| F07-E03 | Edge | rack label 120 characters | Accept 120-character rack label |
| F07-E04 | Edge | rack label 121 characters | Reject 121-character rack label |
| F07-E05 | Edge | Disconnect with a dried receipt and item cached, then reconnect and replay the same delivery | One arrival, one storage lot, and one stock movement persist. |

## F08 Fermentation completion

Preconditions for this set. Wet batch B-W01 is fermenting. Actor is logbook keeper.

| Case | Set | Input or action | Expected result |
| --- | --- | --- | --- |
| F08-V01 | Valid | due batch B-01 completes | Due notice shown and completed weight moved to fermented stock |
| F08-V02 | Valid | 13 kg posted to fermented item | Due notice shown and completed weight moved to fermented stock |
| F08-V03 | Valid | batch moved to second fermented rack | Due notice shown and completed weight moved to fermented stock |
| F08-V04 | Valid | notice delivered on Android | Due notice shown and completed weight moved to fermented stock |
| F08-V05 | Valid | two independent batches completed | Due notice shown and completed weight moved to fermented stock |
| F08-I01 | Invalid | complete unknown batch | Batch not found; no operational write |
| F08-I02 | Invalid | zero final weight | Final weight must be positive; no operational write |
| F08-I03 | Invalid | wrong destination item | Select fermented-bean destination; no operational write |
| F08-I04 | Invalid | complete twice | Batch already complete; no operational write |
| F08-I05 | Invalid | negative final weight | Final weight must be positive; no operational write |
| F08-E01 | Edge | completion at due time | Show notice when due |
| F08-E02 | Edge | completion just after due time | Show notice after due time |
| F08-E03 | Edge | notification permission denied | Display in-app due state when Android permission is declined |
| F08-E04 | Edge | same batch retried | Reject duplicate completion and stock posting |
| F08-E05 | Edge | legacy batch without code | Read old batch without a code using fallback display |

## Final Infinix verification

The automated suite covers offline requisition numbering and sync, manager review, dry seller quotes, dry QA and payment, wet QA and payment, signed-evidence and notice records, wet and dry receiving, and fermentation completion. The test project is `demo-cacao-req`. Keep the Infinix unlocked and its screen awake during the run. The Flutter runner installs and removes the debug test APK.

In a PowerShell terminal, start fresh local emulators with the current rules.

```powershell
Set-Location -LiteralPath 'C:\src\cacao_app_proj'
$env:JAVA_HOME = 'C:\Program Files\Android\Android Studio\jbr'
$env:Path = (Join-Path $env:JAVA_HOME 'bin') + ';' + $env:Path
$testConfigDir = Join-Path $env:TEMP ('cacao-infinix-' + [guid]::NewGuid().ToString('N'))
New-Item -Path $testConfigDir -ItemType Directory | Out-Null
Copy-Item -LiteralPath 'firestore.rules','firestore.indexes.json' -Destination $testConfigDir
$config = Get-Content -Raw -LiteralPath 'firebase.json' | ConvertFrom-Json
$config.emulators.auth.port = 29399
$config.emulators.firestore.port = 28082
$config.emulators | Add-Member -NotePropertyName hub -NotePropertyValue @{port=29402}
$config.emulators | Add-Member -NotePropertyName logging -NotePropertyValue @{port=29502}
$configPath = Join-Path $testConfigDir 'firebase.json'
$config | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $configPath
$firebase = Join-Path $env:LOCALAPPDATA 'npm-cache\_npx\7750544ccf494d8b\node_modules\firebase-tools\lib\bin\firebase.js'
node $firebase --non-interactive --config $configPath emulators:start --only auth,firestore --project demo-cacao-req
```

In another PowerShell terminal, use the complete Flutter checkout and the connected Infinix.

```powershell
Set-Location -LiteralPath 'C:\src\cacao_app_proj'
$env:JAVA_HOME = 'C:\Program Files\Android\Android Studio\jbr'
$env:ANDROID_HOME = 'C:\Android\Sdk'
$env:ANDROID_SDK_ROOT = $env:ANDROID_HOME
$env:GRADLE_USER_HOME = Join-Path $env:TEMP 'cacao-pickup-gradle'
$adb = Join-Path $env:ANDROID_HOME 'platform-tools\adb.exe'
$device = '124322552Q101357'
& $adb -s $device reverse tcp:28082 tcp:28082
& $adb -s $device reverse tcp:29399 tcp:29399
& 'C:\src\flutter\bin\flutter.bat' test --no-pub --reporter expanded -d $device `
  --dart-define=EMULATOR_HOST=127.0.0.1 --dart-define=AUTH_EMULATOR_PORT=29399 `
  --dart-define=FIRESTORE_EMULATOR_PORT=28082 integration_test
& $adb -s $device reverse --remove tcp:28082
& $adb -s $device reverse --remove tcp:29399
```

### Manual checks pending

- Capture and reopen real signed cash-release and supplier confirmation images and a receipt photo on the Infinix.
- Observe physical supplier contact using the copied message and verify the recorded recipient and method.
- Confirm a fermentation due notification with Android notification permission enabled, then verify the in-app due state when permission is declined.
- Open a current weekly reminder and a lean-season alert on the device, save a linked draft, and see the review queue as a manager.
- Repeat dried receiving with cached data across a network interruption and verify that the original storage lot and movement count remain unchanged.

## F09 Inventory catalog

Preconditions for this set. Signed in and catalog is available. Actor is admin.

| Case | Set | Input or action | Expected result |
| --- | --- | --- | --- |
| F09-V01 | Valid | dried beans on rack | Item definition appears with its exact type and size |
| F09-V02 | Valid | wet beans in fermentation box | Item definition appears with its exact type and size |
| F09-V03 | Valid | fermented beans separate | Item definition appears with its exact type and size |
| F09-V04 | Valid | 75 g regular tablea and materials | Item definition appears with its exact type and size |
| F09-V05 | Valid | 120 g fermented tablea and materials | Item definition appears with its exact type and size |
| F09-I01 | Invalid | empty code | Enter item code; no operational write |
| F09-I02 | Invalid | duplicate code | Item code already in use; no operational write |
| F09-I03 | Invalid | negative reorder point | Reorder point cannot be negative; no operational write |
| F09-I04 | Invalid | sticker without product variant | Select sticker product; no operational write |
| F09-I05 | Invalid | invalid size 100 g | Select a 75 g or 120 g size; no operational write |
| F09-E01 | Edge | size 75 g | Create 75 g product |
| F09-E02 | Edge | size 120 g | Create 120 g product |
| F09-E03 | Edge | zero initial balance | Create item at zero opening stock |
| F09-E04 | Edge | code with hyphen | Preserve hyphenated code |
| F09-E05 | Edge | legacy unsized item read | Read existing unsized item |

## F10 Production and packaging

Preconditions for this set. 75 g product and matching supplies have stock. Actor is procurement officer.

| Case | Set | Input or action | Expected result |
| --- | --- | --- | --- |
| F10-V01 | Valid | Add 10 finished 75 g pieces and deduct 10 matching pouches, 10 matching stickers, and recorded bean weight |
| F10-V02 | Valid | 120 g regular 5 pieces | Output rises and beans, pouches and stickers fall in one write |
| F10-V03 | Valid | 75 g fermented 12 pieces | Output rises and beans, pouches and stickers fall in one write |
| F10-V04 | Valid | 120 g fermented 4 pieces | Output rises and beans, pouches and stickers fall in one write |
| F10-V05 | Valid | single piece with matching supplies | Output rises and beans, pouches and stickers fall in one write |
| F10-I01 | Invalid | wrong pouch size | Choose matching pouch size; no operational write |
| F10-I02 | Invalid | wrong sticker product | Choose matching sticker product; no operational write |
| F10-I03 | Invalid | 9 pouches for 10 pieces | Use one pouch per piece; no operational write |
| F10-I04 | Invalid | 11 stickers for 10 pieces | Use one sticker per piece; no operational write |
| F10-I05 | Invalid | beans exceed balance | Insufficient bean stock; no operational write |
| F10-E01 | Edge | one piece minimum | Accept one piece with one pouch and one sticker |
| F10-E02 | Edge | materials exactly available | Deduct final available packaging to zero |
| F10-E03 | Edge | balance exactly reorder | Create a low-stock alert at the reorder point |
| F10-E04 | Edge | legacy unsized production | Legacy unsized run retains its prior behavior |
| F10-E05 | Edge | retry duplicate run | A duplicate run identifier must not post stock twice |

## F11 Low-stock alert and requisition

Preconditions for this set. Bean item has reorder point 20 kg. Actor is procurement officer.

| Case | Set | Input or action | Expected result |
| --- | --- | --- | --- |
| F11-V01 | Valid | beans fall below reorder | Low-stock alert appears and request can be filed |
| F11-V02 | Valid | pouches fall below reorder | Low-stock alert appears and request can be filed |
| F11-V03 | Valid | stickers fall below reorder | Low-stock alert appears and request can be filed |
| F11-V04 | Valid | production crosses threshold | Low-stock alert appears and request can be filed |
| F11-V05 | Valid | new low-stock requisition | Low-stock alert appears and request can be filed |
| F11-I01 | Invalid | negative reorder point | Reorder point cannot be negative; no operational write |
| F11-I02 | Invalid | dispatch more than available | Insufficient stock; no operational write |
| F11-I03 | Invalid | unknown alert target | Alert target not found; no operational write |
| F11-I04 | Invalid | non-officer files request | Procurement officer required; no operational write |
| F11-I05 | Invalid | duplicate requisition number | Requisition number already exists; no operational write |
| F11-E01 | Edge | balance equals reorder | Alert when balance equals reorder point |
| F11-E02 | Edge | balance one unit below | Alert when balance is one unit below |
| F11-E03 | Edge | balance zero | Alert when balance is zero |
| F11-E04 | Edge | threshold zero | With threshold zero, alert at zero |
| F11-E05 | Edge | two rapid stock updates | Each stock movement has an attributable alert or no duplicate when retried |

## F12 FIFO

Preconditions for this set. Dated lots L1 8 kg and L2 10 kg exist. Actor is procurement officer.

| Case | Set | Input or action | Expected result |
| --- | --- | --- | --- |
| F12-V01 | Valid | Pending clarification. Consume all 8 kg of L1, then 4 kg of L2; L1 remains 0 kg and L2 remains 6 kg |
| F12-V02 | Valid | withdraw 8 kg L1 exactly | Pending clarification. Oldest lot is depleted before newer lot |
| F12-V03 | Valid | withdraw 2 kg L1 only | Pending clarification. Oldest lot is depleted before newer lot |
| F12-V04 | Valid | three-lot withdrawal | Pending clarification. Oldest lot is depleted before newer lot |
| F12-V05 | Valid | receipt adds new youngest lot | Pending clarification. Oldest lot is depleted before newer lot |
| F12-I01 | Invalid | withdraw 19 kg from 18 kg | Pending clarification. Insufficient lot stock; no operational write |
| F12-I02 | Invalid | unknown lot | Pending clarification. Lot not found; no operational write |
| F12-I03 | Invalid | negative lot balance | Pending clarification. Lot balance cannot be negative; no operational write |
| F12-I04 | Invalid | withdraw zero | Pending clarification. Quantity must be positive; no operational write |
| F12-I05 | Invalid | duplicate allocation | Pending clarification. Allocation already recorded; no operational write |
| F12-E01 | Edge | same-day lots tie | Pending clarification. Allocate the oldest deterministic tie first |
| F12-E02 | Edge | opening legacy stock | Pending clarification. Keep existing opening balance available until assigned a lot date |
| F12-E03 | Edge | oldest lot empty | Pending clarification. Skip an empty oldest lot |
| F12-E04 | Edge | 0.001 kg remainder | Pending clarification. Allocate the final 0.001 kg to the next lot |
| F12-E05 | Edge | concurrent 12 kg withdrawals | Pending clarification. Reject the second concurrent withdrawal if stock is insufficient |

## F13 Monthly count

Preconditions for this set. Month 2026-12 open with 13 catalog items. Actor is procurement officer.

| Case | Set | Input or action | Expected result |
| --- | --- | --- | --- |
| F13-V01 | Valid | 13 matching item counts | Difference, investigation and adjustment recorded |
| F13-V02 | Valid | Record −2 pcs adjustment and the investigation note; new balance is 98 pcs |
| F13-V03 | Valid | Record +1 pc adjustment and the investigation note; new balance is 101 pcs |
| F13-V04 | Valid | one item recounted | Difference, investigation and adjustment recorded |
| F13-V05 | Valid | month closes after all 13 | Difference, investigation and adjustment recorded |
| F13-I01 | Invalid | negative count | Count cannot be negative; no operational write |
| F13-I02 | Invalid | difference with empty note | Explain count difference; no operational write |
| F13-I03 | Invalid | note over 500 characters | Note exceeds 500 characters; no operational write |
| F13-I04 | Invalid | close with uncounted item | Count all items before closing; no operational write |
| F13-I05 | Invalid | stale balance at adjustment | Stock changed; reload count; no operational write |
| F13-E01 | Edge | count zero | Record zero counted balance and adjustment |
| F13-E02 | Edge | exact match | Record exact match without investigation note |
| F13-E03 | Edge | difference one piece | Require note for a one-piece difference |
| F13-E04 | Edge | note exactly 500 characters | Accept a 500-character investigation note |
| F13-E05 | Edge | second count same item | Show the latest count for the item without two checklist ticks |

## U01 Staff login, roles, and profile

Preconditions for this set. Firebase Auth account and users profile exist. Actor is staff.

| Case | Set | Input or action | Expected result |
| --- | --- | --- | --- |
| U01-V01 | Valid | officer Ada Example signs in; baseline values | Staff reaches home and profile update persists |
| U01-V02 | Valid | officer Ada Example signs in; alternate fictional supplier B | Staff reaches home and profile update persists |
| U01-V03 | Valid | officer Ada Example signs in; alternate item code T-02 | Staff reaches home and profile update persists |
| U01-V04 | Valid | officer Ada Example signs in; second eligible staff actor | Staff reaches home and profile update persists |
| U01-V05 | Valid | officer Ada Example signs in; second calendar day | Staff reaches home and profile update persists |
| U01-I01 | Invalid | officer Ada Example signs in; blank required identifier | Enter account; no operational write |
| U01-I02 | Invalid | officer Ada Example signs in; negative quantity | Invalid credentials; no operational write |
| U01-I03 | Invalid | officer Ada Example signs in; unknown referenced record | Profile not found; no operational write |
| U01-I04 | Invalid | officer Ada Example signs in; wrong role or missing profile | Staff access required; no operational write |
| U01-I05 | Invalid | officer Ada Example signs in; duplicate submission or completion | Account already exists; no operational write |
| U01-E01 | Edge | officer Ada Example signs in; zero or exact boundary | Missing profile blocks entry |
| U01-E02 | Edge | officer Ada Example signs in; maximum permitted length | Use configured display-name boundary; save only if within limit |
| U01-E03 | Edge | officer Ada Example signs in; special characters in free text | Retain punctuation in allowed display name |
| U01-E04 | Edge | officer Ada Example signs in; retry after interrupted connection | A sign-in retry restores one session |
| U01-E05 | Edge | officer Ada Example signs in; simultaneous change by another user | Concurrent profile edit follows server validation |

## U02 Alerts inbox and preferences

Preconditions for this set. One unread low-stock alert exists. Actor is staff.

| Case | Set | Input or action | Expected result |
| --- | --- | --- | --- |
| U02-V01 | Valid | mark alert A-01 read; baseline values | Inbox state or preference changes persist |
| U02-V02 | Valid | mark alert A-01 read; alternate fictional supplier B | Inbox state or preference changes persist |
| U02-V03 | Valid | mark alert A-01 read; alternate item code T-02 | Inbox state or preference changes persist |
| U02-V04 | Valid | mark alert A-01 read; second eligible staff actor | Inbox state or preference changes persist |
| U02-V05 | Valid | mark alert A-01 read; second calendar day | Inbox state or preference changes persist |
| U02-I01 | Invalid | mark alert A-01 read; blank required identifier | Alert ID required; no operational write |
| U02-I02 | Invalid | mark alert A-01 read; negative quantity | Alert not found; no operational write |
| U02-I03 | Invalid | mark alert A-01 read; unknown referenced record | Other user’s alert; no operational write |
| U02-I04 | Invalid | mark alert A-01 read; wrong role or missing profile | Staff access required; no operational write |
| U02-I05 | Invalid | mark alert A-01 read; duplicate submission or completion | Alert already read; no operational write |
| U02-E01 | Edge | mark alert A-01 read; zero or exact boundary | Already-read alert remains read |
| U02-E02 | Edge | mark alert A-01 read; maximum permitted length | Configured preference at boundary persists |
| U02-E03 | Edge | mark alert A-01 read; special characters in free text | Keep punctuation in alert title |
| U02-E04 | Edge | mark alert A-01 read; retry after interrupted connection | Read retry leaves read state true |
| U02-E05 | Edge | mark alert A-01 read; simultaneous change by another user | Another user cannot mark this alert read |

## U03 Activity history

Preconditions for this set. Operational event has been recorded. Actor is staff.

| Case | Set | Input or action | Expected result |
| --- | --- | --- | --- |
| U03-V01 | Valid | open stock count event at 10:00; baseline values | Activity list shows the actor, action and time |
| U03-V02 | Valid | open stock count event at 10:00; alternate fictional supplier B | Activity list shows the actor, action and time |
| U03-V03 | Valid | open stock count event at 10:00; alternate item code T-02 | Activity list shows the actor, action and time |
| U03-V04 | Valid | open stock count event at 10:00; second eligible staff actor | Activity list shows the actor, action and time |
| U03-V05 | Valid | open stock count event at 10:00; second calendar day | Activity list shows the actor, action and time |
| U03-I01 | Invalid | open stock count event at 10:00; blank required identifier | Activity ID required; no operational write |
| U03-I02 | Invalid | open stock count event at 10:00; negative quantity | Event not found; no operational write |
| U03-I03 | Invalid | open stock count event at 10:00; unknown referenced record | Append-only record; no operational write |
| U03-I04 | Invalid | open stock count event at 10:00; wrong role or missing profile | Staff access required; no operational write |
| U03-I05 | Invalid | open stock count event at 10:00; duplicate submission or completion | Duplicate event ID; no operational write |
| U03-E01 | Edge | open stock count event at 10:00; zero or exact boundary | Zero matching results shows empty state |
| U03-E02 | Edge | open stock count event at 10:00; maximum permitted length | Display full permitted description without clipping |
| U03-E03 | Edge | open stock count event at 10:00; special characters in free text | Preserve punctuation in description |
| U03-E04 | Edge | open stock count event at 10:00; retry after interrupted connection | Reload displays one recorded event |
| U03-E05 | Edge | open stock count event at 10:00; simultaneous change by another user | New events retain chronological order |

## U04 Supplier contacts and quality grading

Preconditions for this set. Supplier S-01 exists. Actor is procurement officer.

| Case | Set | Input or action | Expected result |
| --- | --- | --- | --- |
| U04-V01 | Valid | inspect 10 kg, defective 0.4 kg; baseline values | Inspection and pooled supplier grade update |
| U04-V02 | Valid | inspect 10 kg, defective 0.4 kg; alternate fictional supplier B | Inspection and pooled supplier grade update |
| U04-V03 | Valid | inspect 10 kg, defective 0.4 kg; alternate item code T-02 | Inspection and pooled supplier grade update |
| U04-V04 | Valid | inspect 10 kg, defective 0.4 kg; second eligible staff actor | Inspection and pooled supplier grade update |
| U04-V05 | Valid | inspect 10 kg, defective 0.4 kg; second calendar day | Inspection and pooled supplier grade update |
| U04-I01 | Invalid | inspect 10 kg, defective 0.4 kg; blank required identifier | Select supplier; no operational write |
| U04-I02 | Invalid | inspect 10 kg, defective 0.4 kg; negative quantity | Total weight must be positive; no operational write |
| U04-I03 | Invalid | inspect 10 kg, defective 0.4 kg; unknown referenced record | Defective weight cannot be negative; no operational write |
| U04-I04 | Invalid | inspect 10 kg, defective 0.4 kg; wrong role or missing profile | Defects exceed total; no operational write |
| U04-I05 | Invalid | inspect 10 kg, defective 0.4 kg; duplicate submission or completion | Inspection already recorded; no operational write |
| U04-E01 | Edge | inspect 10 kg, defective 0.4 kg; zero or exact boundary | Zero defects yields grade A under default thresholds |
| U04-E02 | Edge | inspect 10 kg, defective 0.4 kg; maximum permitted length | At configured name maximum, accept only within limit |
| U04-E03 | Edge | inspect 10 kg, defective 0.4 kg; special characters in free text | Preserve apostrophe in supplier name |
| U04-E04 | Edge | inspect 10 kg, defective 0.4 kg; retry after interrupted connection | Repeated save has its own inspection ID |
| U04-E05 | Edge | inspect 10 kg, defective 0.4 kg; simultaneous change by another user | Newer inspection changes pooled grade once |

## U05 Harvest history and forecast

Preconditions for this set. Monthly harvest history exists. Actor is admin.

| Case | Set | Input or action | Expected result |
| --- | --- | --- | --- |
| U05-V01 | Valid | 2026-12 supply 900 kg, demand 800 kg; baseline values | Forecast or harvest record saved for month |
| U05-V02 | Valid | 2026-12 supply 900 kg, demand 800 kg; alternate fictional supplier B | Forecast or harvest record saved for month |
| U05-V03 | Valid | 2026-12 supply 900 kg, demand 800 kg; alternate item code T-02 | Forecast or harvest record saved for month |
| U05-V04 | Valid | 2026-12 supply 900 kg, demand 800 kg; second eligible staff actor | Forecast or harvest record saved for month |
| U05-V05 | Valid | 2026-12 supply 900 kg, demand 800 kg; second calendar day | Forecast or harvest record saved for month |
| U05-I01 | Invalid | 2026-12 supply 900 kg, demand 800 kg; blank required identifier | Month required; no operational write |
| U05-I02 | Invalid | 2026-12 supply 900 kg, demand 800 kg; negative quantity | Weight cannot be negative; no operational write |
| U05-I03 | Invalid | 2026-12 supply 900 kg, demand 800 kg; unknown referenced record | Month format invalid; no operational write |
| U05-I04 | Invalid | 2026-12 supply 900 kg, demand 800 kg; wrong role or missing profile | Admin role required for override; no operational write |
| U05-I05 | Invalid | 2026-12 supply 900 kg, demand 800 kg; duplicate submission or completion | Forecast month already saved; no operational write |
| U05-E01 | Edge | 2026-12 supply 900 kg, demand 800 kg; zero or exact boundary | Recorded zero is distinct from missing history |
| U05-E02 | Edge | 2026-12 supply 900 kg, demand 800 kg; maximum permitted length | Configured month limit preserves valid month |
| U05-E03 | Edge | 2026-12 supply 900 kg, demand 800 kg; special characters in free text | Preserve punctuation in override note |
| U05-E04 | Edge | 2026-12 supply 900 kg, demand 800 kg; retry after interrupted connection | Retry does not create another forecast month |
| U05-E05 | Edge | 2026-12 supply 900 kg, demand 800 kg; simultaneous change by another user | Manual override remains associated with last accepted write |

## U06 Inventory scan and reports

Preconditions for this set. Item BEAN-75 exists. Actor is staff.

| Case | Set | Input or action | Expected result |
| --- | --- | --- | --- |
| U06-V01 | Valid | scan BEAN-75; baseline values | Item detail or report opens |
| U06-V02 | Valid | scan BEAN-75; alternate fictional supplier B | Item detail or report opens |
| U06-V03 | Valid | scan BEAN-75; alternate item code T-02 | Item detail or report opens |
| U06-V04 | Valid | scan BEAN-75; second eligible staff actor | Item detail or report opens |
| U06-V05 | Valid | scan BEAN-75; second calendar day | Item detail or report opens |
| U06-I01 | Invalid | scan BEAN-75; blank required identifier | Code required; no operational write |
| U06-I02 | Invalid | scan BEAN-75; negative quantity | Item code not found; no operational write |
| U06-I03 | Invalid | scan BEAN-75; unknown referenced record | Item code not found; no operational write |
| U06-I04 | Invalid | scan BEAN-75; wrong role or missing profile | Staff access required; no operational write |
| U06-I05 | Invalid | scan BEAN-75; duplicate submission or completion | Item code collision; no operational write |
| U06-E01 | Edge | scan BEAN-75; zero or exact boundary | Empty search shows input validation |
| U06-E02 | Edge | scan BEAN-75; maximum permitted length | Full supported code opens exact item |
| U06-E03 | Edge | scan BEAN-75; special characters in free text | Hyphenated code resolves exactly |
| U06-E04 | Edge | scan BEAN-75; retry after interrupted connection | Retry missing code shows same not-found state |
| U06-E05 | Edge | scan BEAN-75; simultaneous change by another user | Concurrent item deletion shows missing record |

## U07 Manual stock movement and reversal

Preconditions for this set. Item BEAN-75 has 20 kg. Actor is procurement officer.

| Case | Set | Input or action | Expected result |
| --- | --- | --- | --- |
| U07-V01 | Valid | receive 5 kg, reason delivery; baseline values | Movement and balance update atomically |
| U07-V02 | Valid | receive 5 kg, reason delivery; alternate fictional supplier B | Movement and balance update atomically |
| U07-V03 | Valid | receive 5 kg, reason delivery; alternate item code T-02 | Movement and balance update atomically |
| U07-V04 | Valid | receive 5 kg, reason delivery; second eligible staff actor | Movement and balance update atomically |
| U07-V05 | Valid | receive 5 kg, reason delivery; second calendar day | Movement and balance update atomically |
| U07-I01 | Invalid | receive 5 kg, reason delivery; blank required identifier | Select item; no operational write |
| U07-I02 | Invalid | receive 5 kg, reason delivery; negative quantity | Quantity must be positive; no operational write |
| U07-I03 | Invalid | receive 5 kg, reason delivery; unknown referenced record | Item not found; no operational write |
| U07-I04 | Invalid | receive 5 kg, reason delivery; wrong role or missing profile | Staff access required; no operational write |
| U07-I05 | Invalid | receive 5 kg, reason delivery; duplicate submission or completion | Movement already reversed; no operational write |
| U07-E01 | Edge | receive 5 kg, reason delivery; zero or exact boundary | Zero withdrawal is rejected |
| U07-E02 | Edge | receive 5 kg, reason delivery; maximum permitted length | Maximum permitted reason is accepted only within configured limit |
| U07-E03 | Edge | receive 5 kg, reason delivery; special characters in free text | Preserve apostrophe in reason |
| U07-E04 | Edge | receive 5 kg, reason delivery; retry after interrupted connection | Retry must not create a second identical movement |
| U07-E05 | Edge | receive 5 kg, reason delivery; simultaneous change by another user | Concurrent stock reduction rejects insufficient withdrawal |

## U08 Drying run

Preconditions for this set. Fermented item has 15 kg. Actor is procurement officer.

| Case | Set | Input or action | Expected result |
| --- | --- | --- | --- |
| U08-V01 | Valid | start 10 kg, complete 8 kg dried; baseline values | Drying run posts input, output and loss |
| U08-V02 | Valid | start 10 kg, complete 8 kg dried; alternate fictional supplier B | Drying run posts input, output and loss |
| U08-V03 | Valid | start 10 kg, complete 8 kg dried; alternate item code T-02 | Drying run posts input, output and loss |
| U08-V04 | Valid | start 10 kg, complete 8 kg dried; second eligible staff actor | Drying run posts input, output and loss |
| U08-V05 | Valid | start 10 kg, complete 8 kg dried; second calendar day | Drying run posts input, output and loss |
| U08-I01 | Invalid | start 10 kg, complete 8 kg dried; blank required identifier | Select fermented item; no operational write |
| U08-I02 | Invalid | start 10 kg, complete 8 kg dried; negative quantity | Input must be positive; no operational write |
| U08-I03 | Invalid | start 10 kg, complete 8 kg dried; unknown referenced record | Output cannot exceed input; no operational write |
| U08-I04 | Invalid | start 10 kg, complete 8 kg dried; wrong role or missing profile | Select dried item; no operational write |
| U08-I05 | Invalid | start 10 kg, complete 8 kg dried; duplicate submission or completion | Drying run already complete; no operational write |
| U08-E01 | Edge | start 10 kg, complete 8 kg dried; zero or exact boundary | Zero output is rejected |
| U08-E02 | Edge | start 10 kg, complete 8 kg dried; maximum permitted length | Input equal to available stock is accepted |
| U08-E03 | Edge | start 10 kg, complete 8 kg dried; special characters in free text | Preserve punctuation in run label if available |
| U08-E04 | Edge | start 10 kg, complete 8 kg dried; retry after interrupted connection | Completion retry is rejected |
| U08-E05 | Edge | start 10 kg, complete 8 kg dried; simultaneous change by another user | Concurrent completion leaves one output movement |

## U09 Example records

Preconditions. Auth and Firestore emulators running. The migration fixture has seeded records and staff-created records that reference them.

| Case | Action | Expected result |
| --- | --- | --- |
| U09-V01 | Generate a manifest twice without writes | IDs, counts, values and digest agree |
| U09-V02 | Apply the reviewed digest | Example purchase, receipt, receiving and movement link; stock balances are 25 pouches and 39,000 g operational beans |
| U09-V03 | Open preserved staff records | Assignments, requisition items and fermentation history use replacement IDs |
| U09-I01 | Apply a stale digest | No documents change |
| U09-I02 | Apply without a digest | Tool remains read-only |
| U09-I03 | Run against an unexpected live project | Tool refuses the project |

## U10 Process-entry and telemetry prototypes

Preconditions for this set. Standalone prototype screen opened directly. Actor is developer.

| Case | Set | Input or action | Expected result |
| --- | --- | --- | --- |
| U10-V01 | Valid | open monitoring sample; baseline values | Local form feedback or sample telemetry appears |
| U10-V02 | Valid | open monitoring sample; alternate fictional supplier B | Local form feedback or sample telemetry appears |
| U10-V03 | Valid | open monitoring sample; alternate item code T-02 | Local form feedback or sample telemetry appears |
| U10-V04 | Valid | open monitoring sample; second eligible staff actor | Local form feedback or sample telemetry appears |
| U10-V05 | Valid | open monitoring sample; second calendar day | Local form feedback or sample telemetry appears |
| U10-I01 | Invalid | open monitoring sample; blank required identifier | Form input required; no operational write |
| U10-I02 | Invalid | open monitoring sample; negative quantity | Invalid local field; no operational write |
| U10-I03 | Invalid | open monitoring sample; unknown referenced record | Unknown sample batch; no operational write |
| U10-I04 | Invalid | open monitoring sample; wrong role or missing profile | Prototype has no persisted sensor sync; no operational write |
| U10-I05 | Invalid | open monitoring sample; duplicate submission or completion | Duplicate sample action has no operational effect; no operational write |
| U10-E01 | Edge | open monitoring sample; zero or exact boundary | Empty sample list shows empty state |
| U10-E02 | Edge | open monitoring sample; maximum permitted length | Maximum local field length follows form validation |
| U10-E03 | Edge | open monitoring sample; special characters in free text | Display special characters in local text |
| U10-E04 | Edge | open monitoring sample; retry after interrupted connection | Repeated sample action changes no operational record |
| U10-E05 | Edge | open monitoring sample; simultaneous change by another user | Simultaneous sample refresh leaves persistent data untouched |
