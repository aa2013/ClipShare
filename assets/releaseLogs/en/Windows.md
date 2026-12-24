# 🏷️v1.5.5
> Note: this version is not compatible with connections to older devices(<1.5.0).
+ 🛠️ Fixed WebDAV upload failures caused by missing parent directories
+ 🛠️ Fixed devices failing to connect directly in storage relay mode under virtual networks such as Tailscale
+ 🛠️ Fixed port leaks caused by storage relay online probing
+ ⚡ Improved local auto-copy of extracted content, now applies to all types
+ ✨ Added desktop-selected file support to the file-send hotkey
+ 🛠️ Fixed clipboard lock not being released in some cases

# 🏷️v1.5.4
> Note: this version is not compatible with connections to older devices(<1.5.0).
+ 🛠️ Fixed possible desktop drag freeze issue

# 🏷️v1.5.3
> Note: this version is not compatible with connections to older devices(<1.5.0).
+ 🛠️ Fixed regex rules in blacklist mode stopping even when not matched, causing subsequent rules to fail
+ ✨ Added history popup paste trigger behavior setting, supports single-click paste
+ ✨ Added pin for history popup when hiding on blur
+ 🛠️ Fixed history popup search box not accepting input, supports real-time search
+ 🛠️ Fixed search keyword not cleared after reopening, and popup flashing away when cursor is in search bar
+ ⚡ Improved popup hide-on-blur logic
+ 🛠️ Fixed Windows persistently prompting for location permission
+ ⚡ Improved Win+V takeover logic, only active when explicitly enabled

# 🏷️v1.5.2
> Note: this version is not compatible with connections to older devices(<1.5.0).
+ 🛠️ Fixed persistent GPU usage in the background
+ 🛠️ Fixed abnormal call volume issues in the storage forwarding service
+ 🛠️ Fixed the issue where direct LAN connection and storage service did not switch automatically on network change
+ 🛠️ Fixed regex rule exceptions causing short-circuit and data not being recorded
+ ⚡ Improved skip when regex rules are empty
+ ⚡ Improved storage forwarding stability, requires updating notification service to v1.2.0+
+ ⚡ Improved removing illegal characters from file names when receiving files
+ ⚡ Improved Win+V paste experience

# 🏷️v1.5.1
> Note: this version is not very compatible with connections to older devices(<1.5.0).
+ 🛠️ Fix desktop file drag and drop sending conflict

# 🏷️v1.5.0
> Note: this version is not very compatible with connections to older devices(<1.5.0).
+ ✨ Added custom rule scripts
+ ✨ Added a maximum record length setting; content beyond the limit will be dropped
+ ✨ Added a keep-connection-on-network-switch setting, enabled by default
+ ✨ Added optional desktop notifications after receiving files
+ ✨ Added multi-select merge support in desktop popups
+ ✨ Added desktop support for dragging history items as files
+ ✨ Added desktop support for defining file/database storage paths via files or environment variables
+ 🛠️ Fixed desktop tray text not updating after switching languages
+ 🛠️ Fixed desktop touchpad scrolling not working
+ ⚡ Improved desktop popups with optional hide-on-focus-loss; when enabled, popups also close after double-click paste
+ ⚡ Improved desktop Esc behavior to exit multi-select and drawers
+ ⚡ Improved storage forwarding and device connection stability through refactoring
+ ⚡ Improved storage forwarding so the root path can be used for storage but cannot be used to start forward service
+ ⚡ Improved S3/WebDAV with configurable User-Agent support
+ ⚡ Improved multi-select merge copy to follow selection order instead of time order
+ ⚡ Improved network adapter filtering by excluding mobile data network `rmnet_data`
+ ⚡ Improved subnet-only scanning to be enabled by default
+ ⚡ Improved settings pages with search-based navigation
+ ⚡ Improved future release notes to be fetched by language
+ ⚡ Improved some translations
+ ⚡ Removed the search page
+ ⚡ Improved themes, settings, and other UI details
+ ✨ Added support for taking over Win+V on Windows

# 🏷️v1.4.4
+ 🛠️ Fixed system theme toggle did not follow
+ 🛠️ Fixed global exceptions before initialization completion were not displayed on startup
+ 🛠️ Fixed ports were not released in some environments due to incomplete connection destruction
+ 🛠️ Fixed manual disconnect and reconnect of devices was ineffective
+ 🛠️ Fixed the popup window could not be closed after local backup completion
+ ⚡ Improved device discovery scanning to use a specified network card
+ ⚡ Improved forward connection to display version number (no display indicates an older version)
+ ⚡ Improved image preview to show/hide path and other information on click
+ ✨ Added right-click menu options (copy/delete/pin to top) in the history popup window
+ 🛠️ Fixed issue where modifying the monitoring logic conflicted with other clipboard software, causing monitoring failure
+ ⚡ Improved tray icon to show a warning color when no paired devices are connected on desktop

# 🏷️v1.4.3
> Note: updating from version 1.4.2 will cause data loss.
+ ✨ Added batch merge copy and multi-export for multi-selection
+ ✨ Added backup support for WebDAV/S3
+ 🛠️ Fixed incomplete theme switching when starting with dark theme by default
+ 🛠️ Fixed notification content being copied after sync notifications
+ 🛠️ Fixed version incompatibility prompts under WebDAV/S3 when not on the latest version
+ 🛠️ Fixed some S3 services failing to connect because Region and PathStyle parameters were not passed in
+ ⚡ Improved future update dialogs to support choosing the installer package type
+ ⚡ Improved swipe multi-select and range multi-select
+ ⚡ Improved the additional left-swipe action buttons
+ ⚡ Improved history cards by adding a copy button
+ ⚡ Improved device discovery logic
+ ⚡ Improved forward mode support for IPv6 addresses
+ ⚡ Improved data cleanup by allowing cleanup while retaining a specified number of days
+ ⚡ Improved delete behavior so data can be removed locally only instead of from all devices
+ ⚡ Improved reconnect logic
+ ✨ Added popup windows that remember their size and can be resized
+ 🛠️ Fixed the notification icon in the upper-left corner sometimes not being displayed
+ 🛠️ Fixed the blurred drawer background affecting the title bar
+ ⚡ Improved desktop history cards so they can be copied by right-click double-click
+ ⚡ Improved future update dialogs so the zip portable package can support automatic updates

# 🏷️v1.4.2
> Note: this version may lose data because of path changes. MacOS users are not advised to use version 1.4.2.
+ ⚡ Improved some UI details
+ 🛠️ Fixed the Windows exclude-format option switch. It is now available but disabled by default. It used to be enabled by default and could prevent clipboard listening in some environments
+ ⚡ Improved the desktop file-send popup to support pressing Enter to send
+ ⚡ Improved startup behavior so the security authentication page is not triggered directly when the app starts minimized

# 🏷️v1.4.1
+ 🛠️ Fixed updates that could not be downloaded directly
+ 🛠️ Fixed the conflict caused by running database migration code repeatedly after downgrading and then upgrading again
+ 🛠️ Fixed clipboard data with special formats not releasing the clipboard, which prevented other processes from using it

# 🏷️v1.4.0
+ ✨ Added Android notification forwarding with desktop display
+ ✨ Added text tokenization
+ ✨ Added encryption for parameters used during device connection
+ ✨ Added configurable sync data scope
+ 🛠️ Fixed slow deletion with large amounts of data by adding indexes
+ ⚡ Improved settings to address cases where some systems cannot auto-copy while the screen is locked
+ ⚡ Improved the updater to automatically delete update package files after updating
+ ⚡ Improved the device discovery flow with support for manual subnet scan only and excluding specific network adapters
+ ⚡ Improved tag management sort order
+ 🛠️ Fixed Windows tray dependency updates and resolved tray disappearing in some scenarios
+ 🛠️ Fixed minimize-at-start issues by removing the startup option from the Windows installer to avoid conflicts

# 🏷️v1.3.1
+ 🛠️ Fixed the system app list appearing incorrectly under user apps when selecting blacklist app sources
+ 🛠️ Fixed the file-send page popup occasionally closing in a way that caused the main route to be popped
+ 🛠️ Fixed canceling on the security authentication page causing later popups to fail
+ ⚡ Improved the device list to support filtering online status and sorting by device name
+ ⚡ Improved the About page so update popups can still be checked manually even after skipping the current version
+ ⚡ Improved the text in the update dialog to avoid being auto-clicked by Li Tiaotiao
+ ⚡ Improved blacklist support by adding category conditions

# 🏷️v1.3.0
+ ✨ Added experimental support for using WebDAV/S3 object storage as a forward method
+ ✨ Added a local database query and editor page in the About page
+ 🛠️ Fixed cases where popup windows sometimes could not close normally
+ 🛠️ Fixed possible path decoding errors during file sending where the operation actually succeeded but was shown as failed
+ 🛠️ Fixed manual single-item sync chains like A->B and B->C losing source info and tag info
+ 🛠️ Fixed image sync failures caused by missing folders under certain conditions
+ ⚡ Improved backup and restore so it can be handled module by module
+ ⚡ Improved deletion performance for cases that used to take a long time
+ ⚡ Improved forward configuration to support QR-code import
+ ⚡ Improved forward service status by adding `Connecting`
+ ⚡ Improved log output
+ 🛠️ Fixed the installer not being able to stop the running program during installation

# 🏷️v1.2.1
+ 🛠️ Fixed clearing hotkeys with default values and then restarting causing them to revert to defaults
+ 🛠️ Fixed errors after restarting when window size records existed

# 🏷️v1.2.0
+ ✨ Added blacklist support
+ ✨ Added backup and restore support
+ ⚡ Improved some minor UI details
+ ⚡ Improved startup by displaying error information when initialization fails
+ 🛠️ Fixed some Windows devices failing to obtain device information on startup

# 🏷️v1.1.2
+ ✨ Added device connection notifications
+ 🛠️ Fixed device info sync errors
+ 🛠️ Fixed clipboard source information occasionally not syncing
+ 🛠️ Fixed possible incomplete export counts in the Excel export feature
+ 🛠️ Fixed new tags not updating in the search filter after creation
+ ⚡ Improved sync behavior so data missed during disconnect does not have to be synced automatically after reconnection, while also adding manual sync in the device action popup
+ ⚡ Improved source filtering operations in search/data cleanup filters
+ ⚡ Improved some minor UI details
+ ✨ Added desktop hotkey settings for showing the main window and exiting the program
+ 🛠️ Fixed custom hotkeys containing number keys being displayed as `Unknown`
+ 🛠️ Fixed very rare cases where enabling auto-start could not reconnect to the forward service automatically
+ 🛠️ Fixed the desktop popup being unable to reopen the second time when the same hotkey was used to close it
+ ⚡ Improved storage by separating screenshots and received files (`Screenshots/files`)

# 🏷️v1.1.1
+ 🛠️ Fixed null-pointer crashes in the clipboard source feature under certain conditions

# 🏷️v1.1.0
+ ✨ Added clipboard source support
+ ✨ Added a device disconnect notification option
+ ✨ Added an app lock for Windows
+ 🛠️ Fixed copy failures when certain emoji were included on Windows

# 🏷️v1.0.0-beta 14
+ ⚡ Improved disconnect notifications so they are shown only when a device disconnects abnormally
+ ⚡ Improved update handling by sending a system notification when an update is available

# 🏷️v1.0.0-beta 13
+ ✨ Added Excel export on the search page
+ ✨ Added data editing so historical data can be modified without changing its timestamp
+ ✨ Added notifications after device disconnection
+ 🛠️ Fixed some search filter issues
+ 🛠️ Fixed tag management search not working
+ ⚡ Improved updates so files can be downloaded directly and opened
+ ⚡ Improved cleanup so device info is automatically removed if the device has no data and is no longer paired
+ ⚡ Improved some UI details
+ 🛠️ Fixed duplicate shortcuts after updating through the Windows updater causing startup launches to fail to stay minimized
+ 🛠️ Fixed slow exit through the Windows tray

# 🏷️v1.0.0-beta 12
+ 🛠️ Fixed incomplete theme switching
+ 🛠️ Fixed forward disconnection not reconnecting automatically
+ ⚡ Improved file transfer history so all items can be selected
+ ⚡ Improved device connection logic
+ ⚡ Improved some UI details
+ ⚡ Improved some interaction logic
+ ⚡ Improved Windows popups so they can be closed with the same hotkey

# 🏷️v1.0.0-beta 11
+ ✨ Added desktop history popup search
+ ✨ Added drag-and-drop file sync
+ ⚡ Improved some UI details
+ ⚡ Improved some interaction logic

# 🏷️v1.0.0-beta 10
+ ✨ Added QR-code connection when manually adding a device
+ ✨ Added data cleanup
+ ⚡ Improved some UI details
+ ✨ Added remembering the previous position of the Windows history popup

# 🏷️v1.0.0-beta 9
+ ⚡ Improved some UI details
+ 🛠️ Fixed missing multi-language translations in Windows popups
+ 🛠️ Fixed image preview not working in Windows popups

# 🏷️v1.0.0-beta 8
+ ✨ Added language options

# 🏷️v1.0.0-beta 7
+ ✨ Added reconnect mechanism
