import 'package:clipshare/core/settings/data_cleanup/data_cleanup_freq.dart';
import 'package:clipshare/features/data_cleanup/enums/week_day.dart';
import 'package:clipshare/features/data_cleanup/providers/data_cleanup_page_provider.dart';
import 'package:clipshare/features/data_cleanup/utils/data_cleanup_schedule.dart';
import 'package:clipshare/features/data_cleanup/widgets/data_cleanup_card.dart';
import 'package:clipshare/features/data_cleanup/widgets/data_cleanup_filter_row.dart';
import 'package:clipshare/features/data_cleanup/widgets/data_cleanup_hint_text.dart';
import 'package:clipshare/features/data_cleanup/widgets/data_cleanup_switch_row.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/l10n/l10n_provider.dart';
import 'package:clipshare/shared/extensions/time_extension.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Cron 频率分段与输入框的文案。
const String _cronLabel = 'Cron';

/// cron 输入框的示例表达式：每周一 03:00。
const String _cronPlaceholder = '0 3 * * 1';

/// 下次执行时间的展示格式。
const String _nextExecTimeFormat = 'yyyy-MM-dd HH:mm';

/// 未来执行时间预览的条数。
const int _upcomingExecTimesCount = 5;

/// 未来执行时间清单的键，便于定位浮层中的列表。
const Key upcomingExecTimesListKey = Key('upcomingExecTimesList');

/// 自动清理：启用开关、执行计划（每天/每周/Cron）与下次执行时间预览。
///
/// 开启后才展示计划配置；配置与预览都读写 [DataCleanupPageNotifier]。
class AutoCleanView extends ConsumerStatefulWidget {
  const AutoCleanView({super.key});

  @override
  ConsumerState<AutoCleanView> createState() => _AutoCleanViewState();
}

class _AutoCleanViewState extends ConsumerState<AutoCleanView> {
  /// cron 表达式输入控制器
  late final TextEditingController _cronController;

  @override
  void initState() {
    super.initState();
    final cronInput = ref.read(dataCleanupPageProvider).cronInput;
    _cronController = TextEditingController(text: cronInput);
  }

  @override
  void dispose() {
    _cronController.dispose();
    super.dispose();
  }

  /// 设置执行时刻。
  void _setTime(CTime time) {
    final notifier = ref.read(dataCleanupPageProvider.notifier);
    notifier.setTime(hour: time.hour, minute: time.minute);
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(appLocalizationsProvider);
    final state = ref.watch(dataCleanupPageProvider);
    final notifier = ref.read(dataCleanupPageProvider.notifier);
    final sp = context.cSpacings;
    final frequency = state.frequency;
    final nextExecTime = state.nextExecTime;
    return ListView(
      padding: EdgeInsets.only(bottom: sp.sp4),
      children: [
        DataCleanupCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DataCleanupSwitchRow(
                title: l10n.enableAutoClean,
                description: l10n.enableAutoCleanDesc,
                value: state.autoClean,
                onChanged: notifier.setAutoClean,
              ),
              if (state.autoClean) ...[
                SizedBox(height: sp.sp2),
                DataCleanupFilterRow(
                  label: l10n.autoCleanFrequency,
                  child: _buildFrequencySeg(frequency, notifier),
                ),
                if (frequency == .week)
                  DataCleanupFilterRow(
                    label: l10n.weekday,
                    child: _buildWeekDayChips(state, notifier),
                  ),
                if (frequency == .cron)
                  DataCleanupFilterRow(
                    label: _cronLabel,
                    child: _buildCronInput(state, notifier),
                  )
                else
                  DataCleanupFilterRow(
                    label: l10n.execTime,
                    child: _buildTimePicker(state),
                  ),
                if (nextExecTime != null)
                  _buildNextExecTime(
                    nextExecTime,
                    showUpcoming: frequency == .cron,
                  ),
                Align(
                  alignment: Alignment.centerRight,
                  child: CButton(
                    leading: const Icon(Icons.save_outlined),
                    label: l10n.saveAutoCleanConfig,
                    onPressed: () => notifier.saveAutoCleanConfig(context),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  /// 清理频率分段；无法识别的频率回退到第一项，避免指示块缺失。
  Widget _buildFrequencySeg(
    DataCleanupFreq frequency,
    DataCleanupPageNotifier notifier,
  ) {
    const freqs = [DataCleanupFreq.day, DataCleanupFreq.week, DataCleanupFreq.cron];
    final freqIndex = freqs.indexOf(frequency);
    // 维度行会给取值控件紧宽度，Align 抵掉紧约束，分段才能按内容宽度布局。
    return Align(
      alignment: Alignment.centerLeft,
      child: CSeg.fromStrings(
        selectedIndex: freqIndex >= 0 ? freqIndex : 0,
        options: [l10n.daily, l10n.weekly, _cronLabel],
        onChanged: (index) => notifier.setFrequency(freqs[index]),
      ),
    );
  }

  Widget _buildWeekDayChips(
    DataCleanupPageState state,
    DataCleanupPageNotifier notifier,
  ) {
    final sp = context.cSpacings;
    final selectedWeekDay = state.selectedWeekDay ?? WeekDay.values.first;
    return Wrap(
      spacing: sp.sp1,
      runSpacing: sp.sp1,
      children: [
        for (final day in WeekDay.values)
          CChip(
            label: day.label,
            selected: day == selectedWeekDay,
            onTap: () => notifier.setWeekDay(day),
          ),
      ],
    );
  }

  /// 执行时间：时、分选择器，取值回显页面状态中保存的时刻。
  Widget _buildTimePicker(DataCleanupPageState state) {
    return Align(
      alignment: Alignment.centerLeft,
      child: CTimePicker(
        value: CTime(
          hour: int.tryParse(state.selectedHour) ?? 0,
          minute: int.tryParse(state.selectedMinute) ?? 0,
        ),
        cancelLabel: l10n.dialogCancelText,
        confirmLabel: l10n.confirm,
        onChanged: _setTime,
      ),
    );
  }

  /// Cron 表达式输入：等宽字体，表达式非法时在下方展示错误。
  Widget _buildCronInput(
    DataCleanupPageState state,
    DataCleanupPageNotifier notifier,
  ) {
    return CInput(
      controller: _cronController,
      mono: true,
      placeholder: _cronPlaceholder,
      errorText: state.nextExecTime == null ? l10n.errorCronTips : null,
      onChanged: notifier.updateCronInput,
    );
  }

  /// 下次执行时间：时钟图标 + 提示 + 加粗时间；Cron 模式追加未来执行时间预览。
  ///
  /// 用小屏也会换行的 Wrap 摆放，避免整行溢出。
  Widget _buildNextExecTime(
    DateTime nextExecTime, {
    required bool showUpcoming,
  }) {
    final colors = context.appColors;
    final sp = context.cSpacings;
    return Padding(
      padding: EdgeInsets.only(bottom: sp.sp2),
      child: Wrap(
        spacing: sp.sp2,
        runSpacing: sp.sp1,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Icon(Icons.schedule, size: sp.iconSm, color: colors.muted),
          DataCleanupHintText(l10n.nextExecTime),
          Text(
            nextExecTime.format(_nextExecTimeFormat),
            style: TextStyle(
              fontSize: CTextTheme.fs100,
              height: CTextTheme.lhTight,
              fontWeight: FontWeight.w600,
              color: colors.ink,
            ),
          ),
          if (showUpcoming) _buildUpcomingExecTimesButton(),
        ],
      ),
    );
  }

  /// 未来执行时间预览按钮，点击后在浮层中列出最近几次执行时间。
  Widget _buildUpcomingExecTimesButton() {
    return CPopover(
      minWidth: 160,
      maxWidth: 220,
      maxHeight: 260,
      triggerBuilder: (context, open, toggle) => CButton(
        size: .sm,
        tone: .plain,
        leading: const Icon(Icons.remove_red_eye),
        label: l10n.upcomingExecTimes,
        onPressed: toggle,
      ),
      contentBuilder: (context, close) => _buildUpcomingExecTimes(),
    );
  }

  /// 浮层内容：标题与未来几次执行时间。
  Widget _buildUpcomingExecTimes() {
    final cron = ref.read(dataCleanupPageProvider).cronInput;
    final times = nextExecTimesOf(cron, count: _upcomingExecTimesCount);
    final colors = context.appColors;
    final sp = context.cSpacings;
    return Padding(
      key: upcomingExecTimesListKey,
      padding: EdgeInsets.all(sp.sp2),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DataCleanupHintText(l10n.upcomingExecTimesTitle),
          SizedBox(height: sp.sp2),
          for (final time in times)
            Padding(
              padding: EdgeInsets.only(bottom: sp.sp1),
              child: Text(
                time.format(_nextExecTimeFormat),
                style: TextStyle(
                  fontSize: CTextTheme.fs100,
                  height: CTextTheme.lhTight,
                  fontWeight: FontWeight.w500,
                  color: colors.ink,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
