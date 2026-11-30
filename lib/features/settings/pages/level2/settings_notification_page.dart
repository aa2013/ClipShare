import 'package:clipshare/core/constants/platform_constants.dart';
import 'package:clipshare/core/database/app_database_provider.dart';
import 'package:clipshare/core/platform/android/android_notification_listener_provider.dart';
import 'package:clipshare/core/settings/notification/notification_settings_provider.dart';
import 'package:clipshare/core/settings/preference/preference_settings_provider.dart';
import 'package:clipshare/features/settings/enums/settings_search_key.dart';
import 'package:clipshare/features/settings/enums/settings_section.dart';
import 'package:clipshare/features/settings/pages/settings_section_view_base.dart';
import 'package:clipshare/features/settings/widgets/card/setting_card.dart';
import 'package:clipshare/features/settings/widgets/card/setting_card_group.dart';
import 'package:clipshare/features/settings/widgets/card/setting_entry.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:notification_listener_service/notification_listener_service.dart';

class SettingsNotificationPage extends SettingsSectionView {
  const SettingsNotificationPage({super.key, super.embedded}) : super(section: SettingsSection.notification);

  @override
  List<Widget> buildCards(BuildContext context, WidgetRef ref) {
    return [
      SettingCardGroup(
        showHeader: showGroupHeader,
        groupName: l10n.notification,
        icon: const Icon(Icons.notifications_active_outlined),
        cardList: buildSettingEntries(context, ref),
      ),
    ];
  }

  @override
  List<SettingEntry> buildSettingEntries(BuildContext context, WidgetRef ref) {
    final notificationSettings = ref.watch(notificationSettingsProvider).requireValue;
    final preferenceSettings = ref.watch(preferenceSettingsProvider).requireValue;
    final configDao = ref.read(appDbProvider).requireValue.configDao;
    return [
      SettingCard(
        searchKeys: const [SettingsSearchKey.recordNotification],
        title: Text(l10n.recordNotification),
        value: notificationSettings.enableRecordNotification,
        action: (v) => Switch(
          value: v,
          onChanged: (checked) async {
            await HapticFeedback.mediumImpact();
            final androidNotificationListener = ref.read(androidNotificationListenerProvider.notifier);
            if (checked) {
              var isGranted = await NotificationListenerService.isPermissionGranted();
              if (!isGranted) {
                try {
                  await NotificationListenerService.requestPermission();
                } catch (_) {
                  // ignored
                }
                isGranted = await NotificationListenerService.isPermissionGranted();
                if (isGranted) {
                  await configDao.addOrUpdate(.enableRecordNotification, checked.toString());
                  final _ = await ref.refresh(notificationSettingsProvider.future);
                  androidNotificationListener.startListening();
                }
                return;
              } else {
                androidNotificationListener.startListening();
              }
            } else {
              androidNotificationListener.stopListening();
            }
            await configDao.addOrUpdate(.enableRecordNotification, checked.toString());
            final _ = await ref.refresh(notificationSettingsProvider.future);
          },
        ),
        show: (v) => isAndroid,
      ),
      SettingCard(
        searchKeys: const [SettingsSearchKey.preferenceSettingsDevConnNotification],
        title: Text(
          l10n.preferenceSettingsDevConnNotification,
        ),
        value: notificationSettings.notifyOnDevConn,
        action: (v) => Switch(
          value: v,
          onChanged: (checked) async {
            await HapticFeedback.mediumImpact();
            await configDao.addOrUpdate(.notifyOnDevConn, checked.toString());
            final _ = await ref.refresh(notificationSettingsProvider.future);
          },
        ),
      ),
      SettingCard(
        searchKeys: const [SettingsSearchKey.preferenceSettingsDevDisconnNotification],
        title: Text(
          l10n.preferenceSettingsDevDisconnNotification,
        ),
        value: notificationSettings.notifyOnDevDisconn,
        action: (v) => Switch(
          value: v,
          onChanged: (checked) async {
            await HapticFeedback.mediumImpact();
            await configDao.addOrUpdate(.notifyOnDevDisconn, checked.toString());
            final _ = await ref.refresh(notificationSettingsProvider.future);
          },
        ),
      ),
      SettingCard(
        searchKeys: const [
          SettingsSearchKey.useTrayFlashingForConnectionTitle,
          SettingsSearchKey.useTrayFlashingForConnectionDesc,
        ],
        title: Text(l10n.useTrayFlashingForConnectionTitle),
        description: Text(l10n.useTrayFlashingForConnectionDesc),
        value: preferenceSettings.useTrayFlashingForConnection,
        action: (v) {
          return Switch(
            value: v,
            onChanged: (checked) async {
              await HapticFeedback.mediumImpact();
              await configDao.addOrUpdate(.useTrayFlashingForConnection, checked.toString());
              final _ = await ref.refresh(preferenceSettingsProvider.future);
            },
          );
        },
        show: (v) => isDesktop,
      ),
      SettingCard(
        searchKeys: const [
          SettingsSearchKey.preferenceSettingsShowMobileNotificationTitle,
          SettingsSearchKey.preferenceSettingsShowMobileNotificationDesc,
        ],
        title: Text(l10n.preferenceSettingsShowMobileNotificationTitle),
        description: Text(l10n.preferenceSettingsShowMobileNotificationDesc),
        value: notificationSettings.enableShowMobileNotification,
        action: (v) => Switch(
          value: v,
          onChanged: (checked) async {
            await HapticFeedback.mediumImpact();
            await configDao.addOrUpdate(.enableShowMobileNotification, checked.toString());
            final _ = await ref.refresh(notificationSettingsProvider.future);
          },
        ),
        show: (v) => isDesktop,
      ),
      SettingCard(
        searchKeys: const [
          SettingsSearchKey.preferenceSettingsNotifyOnReceivedFile,
          SettingsSearchKey.preferenceSettingsNotifyOnReceivedFileDesc,
        ],
        title: Text(l10n.preferenceSettingsNotifyOnReceivedFile),
        description: Text(l10n.preferenceSettingsNotifyOnReceivedFileDesc),
        value: notificationSettings.notifyOnReceivedFile,
        action: (v) => Switch(
          value: v,
          onChanged: (checked) async {
            await HapticFeedback.mediumImpact();
            await configDao.addOrUpdate(.notifyOnReceivedFile, checked.toString());
            final _ = await ref.refresh(notificationSettingsProvider.future);
          },
        ),
      ),
    ];
  }
}
