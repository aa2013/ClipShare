package top.coclyun.clipshare

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.provider.Settings
import android.util.Log
import android.widget.Toast
import top.coclyun.clipshare.service.HistoryFloatService

/**
 * 供第三方应用、快捷方式或自动化工具调用的历史悬浮窗入口 Activity。
 *
 * 该 Activity 不展示任何界面，仅根据传入的 action / extra 显示、隐藏或切换
 * [HistoryFloatService] 悬浮窗，执行完成后立即结束。
 *
 * 支持三种方式：
 * 1. 显式组件启动：`am start -n top.coclyun.clipshare/.HistoryFloatActivity`
 *    （默认切换显示/隐藏）；可附加 `--ez expand true` 直接展开历史面板。
 * 2. 自定义 action：
 *    - `top.coclyun.clipshare.action.SHOW_HISTORY_FLOAT`
 *    - `top.coclyun.clipshare.action.HIDE_HISTORY_FLOAT`
 *    - `top.coclyun.clipshare.action.TOGGLE_HISTORY_FLOAT`
 * 3. 可选 extra：
 *    - `width`(int)：把手宽度
 *    - `color`(int)：把手颜色 ARGB
 *    - `themeMode`(String)：system / light / dark
 *    - `lock`(boolean)：是否锁定位置
 *    - `expand`(boolean)：显示后是否直接展开历史面板，默认 true
 *    - `persistent`(boolean)：true 时与设置页开关一致，收起后保留侧边把手常驻；
 *      默认 false，为临时模式：面板收起 / 点击外部后立即移除悬浮窗并停止服务，
 *      不在桌面留下把手，也不会修改应用内的悬浮窗开关状态。
 */
class HistoryFloatActivity : Activity() {
    companion object {
        const val ACTION_SHOW = "top.coclyun.clipshare.action.SHOW_HISTORY_FLOAT"
        const val ACTION_HIDE = "top.coclyun.clipshare.action.HIDE_HISTORY_FLOAT"
        const val ACTION_TOGGLE = "top.coclyun.clipshare.action.TOGGLE_HISTORY_FLOAT"

        const val EXTRA_WIDTH = "width"
        const val EXTRA_COLOR = "color"
        const val EXTRA_THEME_MODE = "themeMode"
        const val EXTRA_LOCK = "lock"
        const val EXTRA_EXPAND = "expand"
        const val EXTRA_PERSISTENT = "persistent"

        private const val TAG = "HistoryFloatActivity"
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        try {
            handleIntent(intent)
        } catch (e: Exception) {
            Log.e(TAG, "handleIntent failed: ${e::class.java.name}: ${e.message}", e)
        }
        finish()
    }

    private fun handleIntent(intent: Intent?) {
        val action = intent?.action
        val active = HistoryFloatService.isActive()
        val shouldShow = when (action) {
            ACTION_HIDE -> false
            ACTION_TOGGLE -> !active
            // 默认（显式组件启动 / SHOW / 其他未知 action）都直接调出历史记录面板，
            // 而不是只显示侧边把手或把已显示的悬浮窗关掉。
            else -> true
        }

        if (!shouldShow) {
            stopService(Intent(this, HistoryFloatService::class.java))
            return
        }

        if (!Settings.canDrawOverlays(this)) {
            val language = resources.configuration.locales[0].language.lowercase()
            val message = if (language == "zh") {
                "请先授予 ClipShare 悬浮窗权限"
            } else {
                "Please grant ClipShare overlay permission first"
            }
            Toast.makeText(this, message, Toast.LENGTH_LONG).show()
            try {
                startActivity(
                    Intent(
                        Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                        Uri.parse("package:$packageName")
                    ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                )
            } catch (e: Exception) {
                Log.w(TAG, "open overlay settings failed: ${e.message}")
            }
            return
        }

        val serviceIntent = Intent(this, HistoryFloatService::class.java).apply {
            if (intent?.hasExtra(EXTRA_WIDTH) == true) {
                putExtra("width", intent.getIntExtra(EXTRA_WIDTH, 32))
            }
            if (intent?.hasExtra(EXTRA_COLOR) == true) {
                putExtra("color", intent.getIntExtra(EXTRA_COLOR, defaultHistoryFloatHandleColor))
            }
            if (intent?.hasExtra(EXTRA_THEME_MODE) == true) {
                putExtra(
                    HistoryFloatService.EXTRA_FLOAT_THEME_MODE,
                    intent.getStringExtra(EXTRA_THEME_MODE)
                )
            }
            if (intent?.hasExtra(EXTRA_LOCK) == true) {
                putExtra("lock", intent.getBooleanExtra(EXTRA_LOCK, false))
            }
            // 默认展示展开后的历史记录面板，只有显式传 expand=false 才只显示把手。
            val expand = intent?.getBooleanExtra(EXTRA_EXPAND, true) ?: true
            putExtra(HistoryFloatService.EXTRA_START_EXPANDED, expand)
            // 第三方调用默认使用临时模式：面板收起后直接退出，不保留常驻把手。
            // 若服务本身已常驻（应用内开关已开），则保持其原有常驻行为。
            val persistent = intent?.getBooleanExtra(EXTRA_PERSISTENT, false) ?: false
            if (!persistent && !active) {
                putExtra(HistoryFloatService.EXTRA_TEMPORARY, true)
            }
        }
        try {
            startService(serviceIntent)
        } catch (e: IllegalStateException) {
            // Android 8+ 后台启动限制等场景给出明确提示
            Log.e(TAG, "startService failed: ${e.message}", e)
            Toast.makeText(this, "Unable to start floating window", Toast.LENGTH_SHORT).show()
        }
    }
}
