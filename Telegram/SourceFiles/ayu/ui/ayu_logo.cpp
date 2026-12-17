// This is the source code of AyuGram for Desktop.
//
// We do not and cannot prevent the use of our code,
// but be respectful and credit the original author.
//
// Copyright @Radolyn, 2026
#include "ayu/ui/ayu_logo.h"

#include "ayu/ayu_settings.h"
#include "ui/rect.h"

#include "styles/style_ayu_styles.h"

#include <QSvgRenderer>

#ifdef Q_OS_LINUX
#include "platform/platform_specific.h"

#include <QtCore/QStandardPaths>
#endif // Q_OS_LINUX

namespace AyuAssets {
namespace {

constexpr auto kLogoSize = 256;
constexpr auto kLogoPadding = 12;

QString LastLoadedName;
QImage LastLoaded;
QImage LastLoadedPad;

[[nodiscard]] QImage CreateImage(
		const QString &name,
		const QSize resultImageSize,
		const int padding = 0) {
	const auto iconSize = resultImageSize.shrunkBy(
		QMargins(padding, padding, padding, padding));
	const auto iconRect = QRect(
		padding,
		padding,
		iconSize.width(),
		iconSize.height());

	const auto pngPath = u":/gui/art/ayu/%1/app.png"_q.arg(name);
	if (QFile::exists(pngPath)) {
		const auto loaded = QImage(pngPath).scaled(
			iconSize,
			Qt::KeepAspectRatio,
			Qt::SmoothTransformation);
		auto res = QImage(
			resultImageSize * style::DevicePixelRatio(),
			QImage::Format_ARGB32_Premultiplied);
		res.setDevicePixelRatio(style::DevicePixelRatio());
		res.fill(Qt::transparent);
		{
			auto p = QPainter(&res);
			p.drawImage(iconRect, loaded);
		}
		return res;
	}

	const auto svgPath = u":/gui/art/ayu/%1/app.svg"_q.arg(name);
	if (!QFile::exists(svgPath)) {
		return {};
	}

	auto svg = QSvgRenderer(svgPath);
	auto image = QImage(
		resultImageSize * style::DevicePixelRatio(),
		QImage::Format_ARGB32_Premultiplied);
	image.setDevicePixelRatio(style::DevicePixelRatio());
	image.fill(Qt::transparent);
	{
		auto p = QPainter(&image);

		auto path = QPainterPath();
		path.addRoundedRect(
			iconRect,
			iconSize.width() / 2.0f,
			iconSize.height() / 2.0f);

		p.save();

		p.setRenderHint(QPainter::Antialiasing, true);
		p.setClipPath(path);
		p.setRenderHint(QPainter::Antialiasing, false);

		svg.render(&p, iconRect);

		p.restore();
	}
	return image;
}

#ifdef Q_OS_LINUX
// Docks (GNOME on Wayland) show the launcher's theme icon, not the window icon;
// a copy in ~/.local/share/icons overrides the one the package installs.
void ExportThemeIcon(const QString &name) {
	auto image = CreateImage(name, Size(512));
	if (image.isNull()) {
		return;
	}
	image.setDevicePixelRatio(1.);
	const auto root = QStandardPaths::writableLocation(
		QStandardPaths::GenericDataLocation) + u"/icons/hicolor/"_q;
	for (const auto s : { 16, 32, 48, 64, 128, 256, 512 }) {
		const auto dir = root + u"%1x%1/apps/"_q.arg(s);
		QDir().mkpath(dir);
		const auto path = dir + Platform::ApplicationIconName() + u".png"_q;
		QFile::remove(path);
		image.scaled(s, s, Qt::KeepAspectRatio, Qt::SmoothTransformation)
			.save(path);
	}
	// Icon themes rescan only when the theme folder's mtime changes.
	auto stamp = QFile(root + u".ayu-icon"_q);
	if (stamp.open(QIODevice::WriteOnly)) {
		stamp.close();
		stamp.remove();
	}
}
#endif // Q_OS_LINUX

void LoadIcons() {
	const auto &settings = AyuSettings::getInstance();
	if (LastLoadedName != settings.appIcon()) {
		LastLoadedName = settings.appIcon();
		LastLoaded = CreateImage(settings.appIcon(), Size(kLogoSize));
		LastLoadedPad = CreateImage(
			settings.appIcon(),
			Size(kLogoSize),
			kLogoPadding);
#ifdef Q_OS_LINUX
		ExportThemeIcon(LastLoadedName);
#endif // Q_OS_LINUX
	}
}

} // namespace

QString appIcoPath() {
	const auto &settings = AyuSettings::getInstance();
	return cWorkingDir()
		+ u"tdata/AyuGram-"_q
		+ settings.appIcon()
		+ u".ico"_q;
}

void loadAppIco() {
	const auto &settings = AyuSettings::getInstance();
	const auto iconPath = appIcoPath();

	auto f = QFile(iconPath);
	if (f.exists()) {
		f.setPermissions(QFile::WriteOther);
		f.remove();
	}
	f.close();
	QFile::copy(
		u":/gui/art/ayu/%1/app_icon.ico"_q.arg(settings.appIcon()),
		iconPath);
}

QImage loadPreview(const QString &name) {
	return CreateImage(
		name,
		Size(st::iconPickerIconSize),
		st::iconPickerImagePadding);
}

QString currentAppLogoName() {
	return LastLoadedName;
}

QImage currentAppLogo() {
	LoadIcons();
	return LastLoaded;
}

QImage currentAppLogoPad() {
	LoadIcons();
	return LastLoadedPad;
}

} // namespace AyuAssets
