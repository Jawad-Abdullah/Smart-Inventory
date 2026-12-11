# Manual Test Cases

Run these checks on an Android phone or emulator. Use test data where a case
creates or changes records. Leave **Pass/Fail** blank until the test has been
performed on your device.

| ID | Feature | Steps | Expected result | Pass/Fail |
|---|---|---|---|---|
| TC-01 | Login | Open the app; submit with empty fields; enter an invalid email; then sign in with a valid account. | Empty or invalid input cannot sign in. Valid credentials open the inventory home screen. | |
| TC-02 | Register | On the login screen choose **Create account**; submit empty fields, mismatched passwords, and then valid new-user details. | Invalid details show validation feedback and are not saved. Valid details create an account and open the app. | |
| TC-03 | Roles | Sign in as Admin and inspect management actions; sign out and sign in as Staff. | Admin-only user-management and backup controls are unavailable to Staff; Staff can use permitted inventory screens. | |
| TC-04 | Categories | As Admin add a category; edit its name; delete it when unused. Try a duplicate name. | The list reflects successful changes; duplicate names are rejected with a clear message. | |
| TC-05 | Products - create | Add a product with a unique SKU, valid price, non-negative quantity, and category. Try missing/invalid values. | Valid product is saved and listed; invalid values are rejected with field feedback. | |
| TC-06 | Products - read and update | Open a product's details, then edit its name, SKU, price, or category and save. | Details show the saved data. Existing stock quantity remains unchanged during product editing. | |
| TC-07 | Products - delete | Delete a test product and confirm; search for it afterward. | The product is removed from normal inventory views and its stock history remains available where applicable. | |
| TC-08 | Search, filter, and sort | Search by product name and SKU; select a category; toggle low stock; change sort order; clear filters. | Results and counts update for each criterion; clearing filters restores the unfiltered list. | |
| TC-09 | Stock in | Open a product and record a positive stock change with a reason. | Quantity increases by the entered amount and a stock-history entry is created. | |
| TC-10 | Stock out | Record a stock reduction within available quantity, then try to remove more than available. | A valid reduction updates quantity and history; an overdraw is rejected and quantity remains non-negative. | |
| TC-11 | Stock history | Open History; search or filter entries and inspect a stock change. | Entries show the related product, user, change, resulting quantity, reason, and time. | |
| TC-12 | Dashboard | Open Overview with sample inventory present; compare totals and low-stock information to the product list. | Product, quantity, value, low-stock, and recent-activity summaries reflect local data. | |
| TC-13 | CSV export | Export the inventory CSV and open/share the generated file. Include product names or reasons containing commas or quotes if possible. | A CSV is produced with headers and correctly escaped field values. | |
| TC-14 | User management | As Admin create a Staff account, change a user's role, and attempt an invalid or duplicate user operation. | The user list reflects permitted changes; invalid or duplicate operations show feedback. | |
| TC-15 | Change password | From Profile change the current account password using the correct current password; retry with a wrong current password. Sign in with the updated password. | A correct change succeeds and the new password works; a wrong current password is rejected. | |
| TC-16 | Theme | In Profile switch between System, Light, and Dark; close and reopen the app. | The selected appearance is applied and the explicit preference persists after restart. | |
| TC-17 | Backup | As Admin choose **Backup database** and complete the Android share flow. | A local database backup is prepared and can be saved or shared. | |
| TC-18 | Restore | Create a backup, then restore it from Profile and confirm. Sign in again and inspect inventory. Try cancelling restore. | A valid backup restores its data and signs out; cancelling leaves current data unchanged. | |
| TC-19 | Offline use | Sign in, enable airplane mode, then browse and change local inventory. Restart the app while still offline. | Core inventory and authentication continue to use local data without a network connection. | |
| TC-20 | Empty database | On a disposable test install, remove app data or use an empty test database, then launch and inspect the app. | Startup initializes required local tables and seed data; empty lists display a useful empty state without a crash. | |
| TC-21 | Large inventory | Create or import at least 500 products; scroll through pages and use search, category, low-stock, and sort controls. | Pages load without losing records; counts and filters stay consistent and the app remains responsive. | |
| TC-22 | Rapid taps | Rapidly tap Save, stock-change, delete-confirmation, and navigation controls on test records. | A single intended operation is applied; duplicate writes or an app crash do not occur. | |
| TC-23 | Rotate screen | Rotate the device while viewing a list, a form with entered values, and product details. | The screen rebuilds without crashing; saved data remains intact. Unsaved form entry should be checked for acceptable behavior. | |
| TC-24 | Kill and reopen | Save a product or stock change, force-stop the app from Android settings or the app switcher, then reopen. | The app starts successfully and all previously committed local changes remain present. | |
