# 🏷️v1.5.5
> Note: this version is not compatible with connections to older devices(<1.5.0).
+ 🛠️ Fixed WebDAV upload failures caused by missing parent directories
+ 🛠️ Fixed devices failing to connect directly in storage relay mode under virtual networks such as Tailscale
+ 🛠️ Fixed port leaks caused by storage relay online probing
+ ⚡ Improved local auto-copy of extracted content, now applies to all types

# 🏷️v1.5.4
> Note: this version is not compatible with connections to older devices(<1.5.0).
+ ✨ Added optional notifications after receiving files on mobile

# 🏷️v1.5.3
> Note: this version is not compatible with connections to older devices(<1.5.0).
+ 🛠️ Fixed regex rules in blacklist mode stopping even when not matched, causing subsequent rules to fail
+ 🛠️ Fixed image saving failing under default configuration
+ 🛠️ Fixed potential deletion of original file during screenshot copy

# 🏷️v1.5.2
> Note: this version is not compatible with connections to older devices(<1.5.0).
+ 🛠️ Fixed persistent GPU usage in the background
+ 🛠️ Fixed abnormal call volume issues in the storage forwarding service
+ 🛠️ Fixed the issue where direct LAN connection and storage service did not switch automatically on network change
+ 🛠️ Fixed regex rule exceptions causing short-circuit and data not being recorded
+ ⚡ Improved skip when regex rules are empty
+ ⚡ Improved storage forwarding stability, requires updating notification service to v1.2.0+
+ ⚡ Improved removing illegal characters from file names when receiving files
+ 🛠️ Fixed Android image saving not working

# 🏷️v1.5.1
> Note: this version is not very compatible with connections to older devices(<1.5.0).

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
+ ✨ Added Android 1px floating window switch to improve keepalive on some systems
+ 🛠️ Fixed occasional Android crashes caused by Flutter JNI errors
+ ⚡ Improved Android screen-off disconnect default to disabled
+ ⚡ Improved Android `Open File` action to support jumping to file sending
+ ⚡ Improved Android with customizable image save directory
+ ⚡ Improved Android with automatic accessibility authorization support
+ ⚡ Improved Shizuku to automatically request permission and start clipboard listening when available
+ ⚡ Improved Android floating window visibility behavior
+ ⚡ Improved Android floating window trigger experience

# 🏷️v1.4.4
+ 🛠️ Fixed system theme toggle did not follow
+ 🛠️ Fixed global exceptions before initialization completion were not displayed on startup
+ 🛠️ Fixed ports were not released in some environments due to incomplete connection destruction
+ 🛠️ Fixed manual disconnect and reconnect of devices was ineffective
+ 🛠️ Fixed the popup window could not be closed after local backup completion
+ ⚡ Improved device discovery scanning to use a specified network card
+ ⚡ Improved forward connection to display version number (no display indicates an older version)
+ ⚡ Improved image preview to show/hide path and other information on click
+ 🛠️ Fixed issue where saving to the photo album failed due to a missing path
+ 🛠️ Fixed issue where some systems lacked permissions for public folders during initialization, causing startup failure
+ 🛠️ Fixed process leak issue
+ ⚡ Improved to significantly reduce Android installation package size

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
+ 🛠️ Fixed screenshot capture failing on some devices due to permission issues by trying privileged commands
+ 🛠️ Fixed cases where pasted content could not be pasted into QQ, WeChat, and similar apps after copying
+ ⚡ Improved floating windows so notification content is no longer displayed

# 🏷️v1.4.2
> Note: this version may lose data because of path changes. MacOS users are not advised to use version 1.4.2.
+ ⚡ Improved some UI details
+ 🛠️ Fixed rare cases where the floating window failed to close and prevented the input method from appearing
+ 🛠️ Fixed possible crashes caused by third-party libraries in very rare scenarios
+ ⚡ Improved the history floating window so it can be opened by double-clicking the left edge of the vertical bar
+ ⚡ Improved backup restore by pausing screenshot copying to avoid false recognition
+ ⚡ Improved bottom occlusion issues on full-screen Android devices

# 🏷️v1.4.1
+ 🛠️ Fixed updates that could not be downloaded directly
+ 🛠️ Fixed the conflict caused by running database migration code repeatedly after downgrading and then upgrading again
+ ⚡ Improved initialization issues that could occur after hiding the app to the background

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
+ ✨ Added an option to stop listening after the screen turns off to save power
+ ✨ Added support for sharing synced/new data with other apps via broadcasts
+ 🛠️ Fixed some systems soft rebooting because the system layer crashed after creating a floating window
+ 🛠️ Fixed the work mode selection dialog not being closable when permission was missing
+ 🛠️ Fixed the app not being able to stay alive after being hidden to the background
+ ⚡ Greatly improved Android background keepalive capability
+ ⚡ Improved logs by supporting generation of native Android logs for the current day and adding a manual clear button

# 🏷️v1.3.1
+ 🛠️ Fixed the system app list appearing incorrectly under user apps when selecting blacklist app sources
+ 🛠️ Fixed the file-send page popup occasionally closing in a way that caused the main route to be popped
+ 🛠️ Fixed canceling on the security authentication page causing later popups to fail
+ ⚡ Improved the device list to support filtering online status and sorting by device name
+ ⚡ Improved the About page so update popups can still be checked manually even after skipping the current version
+ ⚡ Improved the text in the update dialog to avoid being auto-clicked by Li Tiaotiao
+ ⚡ Improved blacklist support by adding category conditions
+ 🛠️ Fixed the root mode selection dialog not closing automatically
+ ⚡ Improved the onboarding completion page by moving the finish button to the center
+ ⚡ Improved device connection and pairing notifications to auto-dismiss and avoid piling up in the status bar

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
+ 🛠️ Fixed exceptions on some devices during initialization when storage permission had not been granted
+ 🛠️ Fixed issues that could cause crashes
+ ⚡ Improved file selection by showing local albums and similar pickers
+ ⚡ Improved new-install device id generation to avoid duplicates on devices of the same model
+ ⚡ Improved dependencies and optimized the installed-app acquisition logic

# 🏷️v1.2.0
+ ✨ Added blacklist support
+ ✨ Added backup and restore support
+ ⚡ Improved some minor UI details
+ ⚡ Improved startup by displaying error information when initialization fails
+ 🛠️ Fixed images copied from the floating window not being pasteable

# 🏷️v1.1.2
+ ✨ Added device connection notifications
+ 🛠️ Fixed device info sync errors
+ 🛠️ Fixed clipboard source information occasionally not syncing
+ 🛠️ Fixed possible incomplete export counts in the Excel export feature
+ 🛠️ Fixed new tags not updating in the search filter after creation
+ ⚡ Improved sync behavior so data missed during disconnect does not have to be synced automatically after reconnection, while also adding manual sync in the device action popup
+ ⚡ Improved source filtering operations in search/data cleanup filters
+ ⚡ Improved some minor UI details
+ 🛠️ Fixed images being saved to the Downloads directory when the user chose not to save them to the album
+ 🛠️ Fixed Android record double-click not being able to copy images

# 🏷️v1.1.1
+ 🛠️ Fixed null-pointer crashes in the clipboard source feature under certain conditions

# 🏷️v1.1.0
+ ✨ Added clipboard source support
+ ✨ Added a device disconnect notification option
+ ⚡ Improved Android so screenshots are blocked after enabling app lock

# 🏷️v1.0.0-beta 14
+ ⚡ Improved disconnect notifications so they are shown only when a device disconnects abnormally
+ ⚡ Improved update handling by sending a system notification when an update is available
+ 🛠️ Fixed forward connections being disconnected after the screen lights up again
+ ⚡ Improved mobile devices so they do not scan the network or use broadcast discovery on mobile data

# 🏷️v1.0.0-beta 13
+ ✨ Added Excel export on the search page
+ ✨ Added data editing so historical data can be modified without changing its timestamp
+ ✨ Added notifications after device disconnection
+ 🛠️ Fixed some search filter issues
+ 🛠️ Fixed tag management search not working
+ ⚡ Improved updates so files can be downloaded directly and opened
+ ⚡ Improved cleanup so device info is automatically removed if the device has no data and is no longer paired
+ ⚡ Improved some UI details
+ 🛠️ Fixed forward reconnect failures that could happen when switching from WiFi to mobile data because the network state changed too quickly

# 🏷️v1.0.0-beta 12
+ 🛠️ Fixed incomplete theme switching
+ 🛠️ Fixed forward disconnection not reconnecting automatically
+ ⚡ Improved file transfer history so all items can be selected
+ ⚡ Improved device connection logic
+ ⚡ Improved some UI details
+ ⚡ Improved some interaction logic
+ ✨ Added Android hidden-API clipboard listening mode to solve clipboard monitoring issues on systems such as OriginOS
+ 🛠️ Fixed the Android Shizuku service process not exiting
+ ⚡ Improved Android so device scanning can be skipped when the screen turns from off to on

# 🏷️v1.0.0-beta 11
+ ✨ Added desktop history popup search
+ ✨ Added drag-and-drop file sync
+ ⚡ Improved some UI details
+ ⚡ Improved some interaction logic

# 🏷️v1.0.0-beta 10
+ ✨ Added QR-code connection when manually adding a device
+ ✨ Added data cleanup
+ ⚡ Improved some UI details
+ ✨ Added screenshot detection and auto-copy on Android

# 🏷️v1.0.0-beta 9
+ ⚡ Improved some UI details
+ ✨ Added recent-tasks show/hide option on Android

# 🏷️v1.0.0-beta 8
+ ✨ Added language options
+ 🛠️ Fixed Android jumping to the app automatically after syncing images

# 🏷️v1.0.0-beta 7
+ ✨ Added reconnect mechanism
