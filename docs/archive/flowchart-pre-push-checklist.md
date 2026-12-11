# Cacao flowcharts pre-push app checklist

Use test records on the Infinix. Check each box once you see the expected result. This checklist covers the app screens for F01–F08. [Detailed acceptance cases](test-data.md#f01-requisition-triggers-and-filing)

Sign in as a **procurement officer** to file requests, a **manager** or **admin** to review them, and an **admin** to approve dried-bean sellers and set purchasing demand. Signed-in staff can open **Purchasing**, **Receiving**, and **Supplier Quality**. Suppliers, consolidators, and cashiers are selected by name inside the workflow.

## Admin

**Home → Supplier Quality → Supplier contacts**

- [ ] Approve a dried-bean seller. Verify the seller becomes available when staff create a dry assignment or quote.
- [ ] Open the same page as an officer. Verify seller approval is unavailable and an unapproved seller cannot be used for a dry purchase.

**Home → Harvest Outlook → saved forecast → Set purchasing demand**

- [ ] Set a saved forecast with **8 kg supply** to **Lean** and enter **10 kg demand**. Open **Home → Requisitions → Purchasing reminders**, refresh, and verify one **2 kg shortfall** alert.
- [ ] Acknowledge the alert and resolve it after testing its draft link. Reopen it and verify its status. Use separate forecasts with a normal season or enough supply and verify they raise no new shortfall alert.

## Procurement officer

**Home → Requisitions**

- [ ] Tap **Urgent request** and verify the trigger is preselected. Save and reopen a draft with wet and dried bean lines. Verify each line keeps its item type and unit. Try an empty draft, a duplicate item, and a zero quantity. Each save should be blocked.
- [ ] Open **Purchasing reminders** from the top bar. Use the current weekly reminder, due Monday at **9 a.m. Manila time**, or an active lean-season alert to prepare a draft. Verify refreshes keep one reminder per week or alert per forecast month. Save one linked draft and verify the source appears on both records. Trying a second linked save should preserve the original.
- [ ] Open a low-stock alert from **Alerts** in the bottom bar for an item at its reorder level. Verify it opens a draft with the affected item prefilled once.
- [ ] Open a draft in **Requisition details**. Check **Print** and **Save/share as PDF** for complete lines and totals, then submit it. For a returned request, edit and resubmit it and verify the previous decision remains in **Review history**.

## Manager or admin

**Alerts → Requisitions awaiting your review → submitted request**

- [ ] Approve another user's submission with a signed JPEG. Reopen the image and decision from **Requisition details → History and documents**.
- [ ] Return one request for revision and cancel another. Verify both reasons remain visible and a duplicate decision is blocked.
- [ ] Try approving your own submission, approving without a signed page, and approving as a procurement officer. Each action should be blocked.

## Purchasing staff

**Home → Purchasing → approved requisition → Assignments → open an assignment**

- [ ] Assign a consolidator and issue cash. A regular supplier requires an acknowledgment number. A non-regular supplier can proceed with it empty. Attach signed cash-release and acknowledgment images, then reopen them after restarting the app.
- [ ] On a wet assignment, tap **Record wet-bean pickup inspection**. Enter **30 kg good pods**, **2 kg defective pods**, **1 kg hidden defects**, and **8 kg extracted beans**. Verify **32 kg total pods**, **29 kg adjusted good**, and **3 kg adjusted defective**. Reject negative weights, excess hidden defects, zero extraction, and a duplicate pickup.
- [ ] Try paying before wet QA, paying a different weight, and paying the same pickup twice. Verify those attempts are blocked. Save the valid **8 kg at ₱120/kg** and verify one **₱960** receipt tied to the pickup.
- [ ] On the wet assignment, attach and reopen the supplier confirmation and receipt image. Copy the weight summary and log contact with a test recipient. On a regular supplier's assignment, also test the cash-advance notice. Verify the recipient, method, and time are saved.
- [ ] On a dried assignment, use **Record quote request**, **Decline quote**, and **Agree quote** with approved sellers. Verify old quotes remain visible and cash cannot be issued before agreement. Record dry pickup QA, request a replacement, and re-inspect it. Verify both inspections remain linked and payment is blocked while replacement is pending.
- [ ] For a dry quote at **₱100/kg**, record **17 kg accepted**. Verify one **₱1,700** receipt and reopen its photo. Try a different weight, a different price, and a duplicate payment. Each action should be blocked. A fully rejected lot should close with zero payment and leave no entry in **Receiving**.
- [ ] In **Reconcile**, check that **₱1,000 issued**, **₱850 in receipts**, and **₱150 returned** produce zero difference. An officer entering **₱100 returned** should be blocked. Verify a manager or admin can authorize the difference with a recorded reason. A request with two assignments closes after both reconcile.
- [ ] As an officer, return to the requisition's **Purchasing** page and verify **Mark purchasing done** is blocked for an ordinary purchase until cash has been issued and a valid receipt exists.

**Home → Supplier Quality**

- [ ] Open wet and dried pickup histories and follow an inspection back to its assignment. Verify the supplier's pooled rate, grade, and sample count reflect the five most recent inspections.

## Receiving and inventory staff

**Home → Receiving → open an outstanding receipt**

- [ ] Record an exact wet delivery, a shortage, and an excess on separate receipts. Verify the saved variance, supplier, receipt, box, and linked batch. Check the **5-, 6-, and 7-day** choices. A **1 g wet shortage** should open a discrepancy and a **1 g wet excess** should show a match.
- [ ] Save a partial arrival. Verify the next delivery compares against the outstanding weight. Close a short delivery with an explanation and verify the line leaves the queue.
- [ ] Receive dried beans with rack **R-03**. Go to **Home → Manage Inventory → History → Dried bean storage** and verify the lot shows the rack, supplier, receipt, weight, and linked stock movement. Verify a **1 g dry variance** is recorded.
- [ ] Tap **Open delivery discrepancies** from the Receiving top bar. Resolve a discrepancy and reopen it. Verify the original variance and resolution remain visible.
- [ ] Try zero weight, a missing box or rack, and a 121-character label. Verify the app blocks them and accepts a valid 120-character label.
- [ ] Open a wet receipt and a dry receipt while online, then queue one delivery for each offline. Reconnect and retry the same arrivals. Verify there is one wet arrival and fermentation batch, and one dry arrival, storage lot, and stock movement.

**Home → Manage Inventory → In progress → Fermenting → due batch**

- [ ] With Android notifications allowed, verify a due batch sends a device notice. With notification permission declined, verify the app still shows the batch as due.
- [ ] Move a due fermentation record to an available sun-drying rack with a positive measured weight. Verify fermented stock does not increase yet. Try a duplicate move, an occupied rack, and zero or excessive weight; each must leave stock unchanged.
- [ ] Move the linked drying record to the Fermented Beans Rack with its after-drying weight. Verify History shows both stages and stock increases exactly once by the after-drying weight. A duplicate finish and direct fermentation-to-stock attempt must be rejected.
- [ ] Open an older fermentation batch in **History**, then open an older purchase from **Home → Requisitions → request → Purchasing**. Verify the records retain their historical totals and weights. A receipt already posted to stock should stay out of the receiving queue.

Use the new screens to identify the installed build. For hands-on write tests, use a test-configured build with the updated Firestore rules. [Infinix emulator setup](test-data.md#final-infinix-verification)
