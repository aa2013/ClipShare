// 表单类弹窗的面板最大宽度，容纳输入框且避免过宽
const double dialogFormMaxWidth = 400.0;

// 弹窗正文最大高度占屏幕高度的比例，超出后正文滚动
const double dialogMaxHeightRatio = 0.7;

// 小屏幕宽度阈值，用于判断当前是否为紧凑屏幕
const double smallScreenWidth = 640.0;

// 小屏悬浮底部导航占用的内容底部留白：条体高度 + 条体与窗口底边的间距，滚动内容据此避免末项被遮住
const double compactBottomNavInset = 88.0;

// 验证码输入框（Pinput）单个格子的边长
const double pinInputBoxSize = 56;

// 验证码输入框（Pinput）单个格子的圆角
const double pinInputBoxCornerRadius = 8;

// 验证码输入框（Pinput）格子内数字的字号
const double pinInputFontSize = 20;

// 定位到具体内容后的闪烁高亮时长：历史定位与设置搜索定位共用同一时长
const Duration locateHighlightDuration = Duration(milliseconds: 1300);
