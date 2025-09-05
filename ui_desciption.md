### **1. Global App Theme & Styling**

- **Theme:** Use Material 3 (`useMaterial3: true`).
- **Color Scheme:** The app uses a color scheme seeded from `Colors.deepPurple`. It should support both light and dark modes (`ThemeMode.system`).
- **Background Color:** A very light, off-white or light gray color for the main screen background (`#F8F7FC` or similar).
- **Card Color:** Cards for subjects have a slightly whiter background than the main screen, with a subtle shadow (`elevation: 2`).
- **Primary Action Color:** The FAB and main buttons use the deep purple theme color.

---

### **2. Home Screen (`main.dart`)**

This is the main screen of the application, displaying a list of all tracked subjects.

- **`Scaffold`:**
  - **`AppBar`:**
    - **Title:** "Attendance Tracker".
    - **Actions:**
      - A `PopupMenuButton` (three-dot icon) on the right.
      - **Popup Menu Items:**
        - **"Backup Data"**: An item with a blue `backup_outlined` icon and the text "Backup Data". Tapping this triggers the backup service.
        - **"Restore Data"**: An item with a green `settings_backup_restore` icon and the text "Restore Data". Tapping this triggers the restore service after showing a confirmation dialog.
  - **`body`:**
    - If there are no subjects, display a centered `Text` widget with a message like: "No subjects yet.\nTap the \"+\" button to add your first one!". Style it with a grayish color and a font size of 16.
    - If there are subjects, display them in a `ListView.builder`. Add padding of 8px around the `ListView`. Each item in the list is a `SubjectCard` widget.
  - **`FloatingActionButton`:**
    - Located in the bottom-right corner.
    - A circular button with a `+` (add) icon.
    - On pressed, it should open the `AddEditSubjectDialog` as a modal bottom sheet.

---

### **3. Subject Card Widget (`lib/ui/widgets/subject_card.dart`)**

This widget is a self-contained card representing a single subject on the home screen.

- **Root Widget:** A `Card` with a margin of `symmetric(vertical: 8)`. The card is wrapped in an `InkWell` to make the entire area tappable for editing.
- **Layout (inside a `Padding` of 16px):**
  - **Top Row (`Row`):**
    - **Left:** The subject name (e.g., "PSM Theory") displayed in a `Text` widget with `Theme.of(context).textTheme.titleLarge`. It should be wrapped in an `Expanded` widget to handle long names with `TextOverflow.ellipsis`.
    - **Right:** The attendance percentage (e.g., "77.8%") displayed in a `Text` widget with `Theme.of(context).textTheme.titleLarge`, bold font weight, and a dynamic color based on the percentage:
      - **Green:** if `currentPercentage >= requiredPercentage`.
      - **Orange:** if `currentPercentage` is between `requiredPercentage - 5` and `requiredPercentage`.
      - **Red:** if `currentPercentage` is less than `requiredPercentage - 5`.
  - **Middle Section (`Column`):**
    - A `Text` widget displaying the class count, e.g., "7 / 9 classes (Min: 80%)" with `Theme.of(context).textTheme.bodyMedium`.
    - A `SizedBox` for vertical spacing (height: 4).
    - A `LinearProgressIndicator` with rounded corners (`ClipRRect`).
      - `value`: `percentage / 100`.
      - `minHeight`: 8.
      - `backgroundColor`: The dynamic status color (from above) with low opacity (e.g., 0.2).
      - `valueColor`: A solid `AlwaysStoppedAnimation` of the dynamic status color.
  - **Bottom Row (`Row`):**
    - **Left:** A `TextButton.icon` for "History".
      - **Icon:** `CupertinoIcons.list_bullet` (size: 16).
      - **Label:** "History".
      - **Action:** Navigates to the `RecordBrowserScreen` for this subject.
    - **`Spacer`:** To push the buttons to the right.
    - **Missed Button:** An `IconButton.filled` with a close (`X`) icon.
      - **Tooltip:** "Mark as Missed/Bunked".
      - **Styling:** Use `Theme.of(context).colorScheme.errorContainer` for the background and `onErrorContainer` for the foreground.
      - **Action:** Calls the provider to mark an absence for the subject.
    - **Attended Button:** An `IconButton.filled` with an add (`+`) icon.
      - **Tooltip:** "Mark as Attended".
      - **Styling:** Use a light green background (`Colors.green.shade100`) and a dark green foreground (`Colors.green.shade900`).
      - **Action:** Calls the provider to mark attendance for the subject.

---

### **4. Add/Edit Subject Dialog (`lib/ui/widgets/add_edit_subject_dialog.dart`)**

This is a modal bottom sheet used to add a new subject or edit an existing one.

- **Appearance:** A sheet that slides up from the bottom with rounded top corners. It should be scrollable and resize when the keyboard appears.
- **Layout (inside `Padding` to handle `viewInsets`):**
  - **Title:** `Text` widget with "Add New Subject" or "Edit Subject" style as `headlineSmall`.
  - **Subject Name Input:** A `TextFormField` with:
    - `labelText`: "Subject Name".
    - `border`: `OutlineInputBorder()`.
    - **Validation:** Must not be empty.
  - **Minimum Attendance Section:**
    - A `Text` widget label: "Minimum Attendance: 80%" (the value should be dynamic).
    - A `Slider` widget below the text.
      - `min`: 50, `max`: 100.
      - `divisions`: 10 (for steps of 5%).
      - `label`: Should show the current percentage value of the slider.
  - **Action Button:** A full-width `FilledButton` at the bottom.
    - **Text:** "Add Subject" (for new) or "Save Changes" (for editing).
    - **Action:** Validates the form and calls the provider to add or update the subject, then closes the dialog.

---

### **5. Attendance History Screen (`lib/ui/record_browser_screen.dart`)**

This screen shows a chronological list of all attendance records for a specific subject.

- **`Scaffold`:**
  - **`AppBar`:**
    - **Title:** "[Subject Name] History" (e.g., "Surgery Theory History").
    - Includes a back arrow for navigation.
  - **`body`:**
    - If no records exist, show a centered `Text` "No attendance records yet.".
    - Otherwise, a `ListView.builder` displaying the records, sorted with the most recent first.
    - Each item in the list is a `ListTile`.
      - **`leading`:** An `Icon`.
        - `Icons.check_circle` with green color for "Attended".
        - `Icons.cancel` with red color for "Missed".
      - **`title`:** `Text` "Attended" or "Missed".
      - **`subtitle`:** `Text` showing the formatted date and time of the record (e.g., "Sep 4, 2025 1:51 PM").
      - **`trailing`:** An `IconButton` with a `delete_outline` icon. Tapping it shows a confirmation `AlertDialog` before deleting the record via the provider.

---

### **6. Backup/Restore Flow (`backup_service.dart`)**

- **Backup:**
  - When initiated, the app generates a JSON file with the attendance data.
  - It then opens the native OS Share Sheet, allowing the user to send or save this file (e.g., to Google Drive, Gmail, etc.). The sheet displays the filename, such as `attendance_backup_...json`.
- **Restore:**
  - When initiated, the app shows an `AlertDialog` to confirm the action, warning that current data will be overwritten.
  - Upon confirmation, it opens the system file picker, filtering for `.json` files.
  - After the user selects a valid backup file, the app parses it and replaces the current data with the restored data, refreshing the UI.
  - `SnackBar`s should be used to provide feedback on the success or failure of backup/restore operations.

### 7. Use sqlite for data storage.
