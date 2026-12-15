// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hyprora contributors

#include "platform/windows/qml/PanelWindow.h"
#include "platform/windows/WindowStyle.h"

#include <QGuiApplication>
#include <QScreen>
#include <QSignalSpy>
#include <QStringList>
#include <QtTest>

namespace {

QStringList g_criticalMessages;

void captureCritical(QtMsgType type, const QMessageLogContext &context, const QString &message)
{
    Q_UNUSED(context)
    if (type == QtCriticalMsg)
        g_criticalMessages.append(message);
}

} // namespace

class TestPanelWindow : public QObject
{
    Q_OBJECT

private slots:
    void defaults();
    void heightIsClamped();
    void rejectsNonTopEdge();
    void requestCloseEmitsSignal();
    void reserveWorkAreaTrueIsRejectedAndLogged();
    void geometryAndStyleFollowAvailableGeometry();
    void stackingGeometryInterpolatesBetweenTopAndBottom();
};

void TestPanelWindow::defaults()
{
    PanelWindow window;
    QCOMPARE(window.heightLogical(), 40);
    QCOMPARE(window.edge(), PanelWindow::Top);
    QCOMPARE(window.reserveWorkArea(), false);

    const Qt::WindowFlags flags = window.flags();
    QVERIFY(flags.testFlag(Qt::FramelessWindowHint));
    QVERIFY(flags.testFlag(Qt::WindowStaysOnTopHint));
    QVERIFY(flags.testFlag(Qt::WindowDoesNotAcceptFocus));
}

void TestPanelWindow::heightIsClamped()
{
    PanelWindow window;
    window.setHeightLogical(10);
    QCOMPARE(window.heightLogical(), 24);
    window.setHeightLogical(500);
    QCOMPARE(window.heightLogical(), 128);
    window.setHeightLogical(40);
    QCOMPARE(window.heightLogical(), 40);
}

void TestPanelWindow::rejectsNonTopEdge()
{
    PanelWindow window;
    window.setEdge(static_cast<PanelWindow::Edge>(1));
    QCOMPARE(window.edge(), PanelWindow::Top);
}

void TestPanelWindow::requestCloseEmitsSignal()
{
    PanelWindow window;
    QSignalSpy spy(&window, &PanelWindow::closeRequested);
    window.requestClose();
    QCOMPARE(spy.count(), 1);
}

void TestPanelWindow::reserveWorkAreaTrueIsRejectedAndLogged()
{
    PanelWindow window;
    QVERIFY(!window.reserveWorkArea());

    g_criticalMessages.clear();
    QtMessageHandler previous = qInstallMessageHandler(captureCritical);
    QSignalSpy spy(&window, &PanelWindow::reserveWorkAreaChanged);
    window.setReserveWorkArea(true);
    qInstallMessageHandler(previous);

    QCOMPARE(window.reserveWorkArea(), false);
    QCOMPARE(spy.count(), 0);
    QVERIFY2(g_criticalMessages.join(QLatin1Char('\n')).contains(QStringLiteral("reserveWorkArea=true is forbidden in P1")),
             qPrintable(g_criticalMessages.join(QLatin1Char('\n'))));
}

void TestPanelWindow::geometryAndStyleFollowAvailableGeometry()
{
    QScreen *screen = QGuiApplication::primaryScreen();
    QVERIFY(screen);

    PanelWindow window;
    window.setScreen(screen);
    window.setHeightLogical(40);
    window.prepareForShow();

    const QRect available = screen->availableGeometry();
    QCOMPARE(window.geometry(), QRect(available.x(), available.y(), available.width(), 40));

    const auto info = Hyprora::Platform::Windows::queryPanelWindowStyle(
        reinterpret_cast<void *>(window.winId()));
    QVERIFY(info.toolWindow);
    QVERIFY(info.topmost);
    QVERIFY(info.noActivate);
    QVERIFY(!info.appWindow);
    QVERIFY(!info.caption);
    QVERIFY(!info.thickFrame);
    QVERIFY(info.physicalRect.width() > 0);
    QVERIFY(info.physicalRect.height() > 0);

    if (qFuzzyCompare(screen->devicePixelRatio(), 1.0)) {
        QCOMPARE(info.physicalRect.left, available.x());
        QCOMPARE(info.physicalRect.top, available.y());
        QCOMPARE(info.physicalRect.height(), 40);
    }
}

void TestPanelWindow::stackingGeometryInterpolatesBetweenTopAndBottom()
{
    QScreen *screen = QGuiApplication::primaryScreen();
    QVERIFY(screen);

    PanelWindow window;
    window.setScreen(screen);
    // BarWrapper-style geometry: 60 DIP at the top, 40 DIP while stacking.
    window.setHeightLogical(60);
    window.setStackingHeightLogical(40);
    QCOMPARE(window.stackingProgress(), 0.0);
    QCOMPARE(window.effectiveHeightLogical(), 60);
    window.prepareForShow();

    const QRect available = screen->availableGeometry();
    QCOMPARE(window.geometry(), QRect(available.x(), available.y(), available.width(), 60));

    // Half-way: height and y are interpolated, never a hard jump.
    window.setStackingProgress(0.5);
    QCOMPARE(window.stackingProgress(), 0.5);
    QCOMPARE(window.effectiveHeightLogical(), 50);
    const int expectedMidY = available.y() + qRound((available.height() - 50) * 0.5);
    QCOMPARE(window.geometry(), QRect(available.x(), expectedMidY, available.width(), 50));

    // Fully stacked: 40 DIP flush with the bottom of the available area
    // (above the Windows taskbar), work area untouched.
    window.setStackingProgress(1.0);
    QCOMPARE(window.effectiveHeightLogical(), 40);
    QCOMPARE(window.geometry(), QRect(available.x(),
                                      available.y() + available.height() - 40,
                                      available.width(), 40));
    QCOMPARE(window.reserveWorkArea(), false);

    // Back to the top: exact original rect again.
    window.setStackingProgress(0.0);
    QCOMPARE(window.effectiveHeightLogical(), 60);
    QCOMPARE(window.geometry(), QRect(available.x(), available.y(), available.width(), 60));
}

QTEST_MAIN(TestPanelWindow)
#include "test_panelwindow.moc"
