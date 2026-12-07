#include "nova_qt_home.hpp"
#include "nova_mpv_window_effects.hpp"
#include <QCoreApplication>
#include <QDir>
#include <QTemporaryDir>
#include <QFile>
#include <QQmlError>
#include <QQmlEngine>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickWindow>
#include <QQuickItem>
#include <QEventLoop>
#include <QTimer>
#include <QRegularExpression>
#include <QScreen>
#include <QImage>
#include <QPixmap>
#include <QSurfaceFormat>
#include <cstdio>
#include <cstring>
#include <fstream>

// Exercise the same discovery, navigation and detail paths used by the desktop
// and paired remote. The fixture directory contains no online source config.
static bool smokeDiscovery(NovaQtHome& home,QObject* window){
    QTemporaryDir fixture;
    if(!fixture.isValid())return false;
    QFile catalog(fixture.filePath("notflix_catalog.json"));
    const QByteArray json=R"({"metas":[{"type":"movie","id":"local-a","name":"Prueba A"},{"type":"series","id":"local-b","name":"Prueba B"}]})";
    if(!catalog.open(QIODevice::WriteOnly)||catalog.write(json)!=json.size())return false;
    catalog.close();
    QEventLoop wait;
    QObject::connect(&home,&NovaQtHome::changed,&wait,[&]{
        if(home.discovery().size()==2)wait.quit();
    });
    QTimer::singleShot(3000,&wait,&QEventLoop::quit);
    home.refreshDiscovery(QDir(fixture.path()));
    wait.exec();
    if(home.discovery().size()!=2)return false;
    auto* title=window->findChild<QQuickItem*>("novaMetadataTitle");
    if(!title)return false;
    home.selectPressed();
    if(!title->isVisible() || title->property("text").toString()!="Prueba A" || home.playing())return false;
    home.backPressed();
    home.directionPressed(0,1);
    home.directionPressed(1,0);
    home.selectPressed();
    if(!title->isVisible() || title->property("text").toString()!="Prueba B" || home.playing())return false;
    home.backPressed();
    if(title->isVisible() || window->property("cardIndex").toInt()!=1)return false;
    home.openSection(3);
    if(home.items().size()!=2)return false;
    home.search("Prueba A");
    if(home.items().size()!=1 || !home.items().first().toMap().value("metadataOnly").toBool())return false;
    home.selectPressed();
    if(!title->isVisible() || title->property("text").toString()!="Prueba A" || home.playing())return false;
    home.backPressed();
    home.backPressed();
    return !home.browsing() && !title->isVisible() && !home.playing();
}


static bool smokeXuperBackup(NovaQtHome& home,QObject* window){
    QTemporaryDir fixture;
    if(!fixture.isValid())return false;
    QFile catalog(fixture.filePath("notflix_catalog.json"));
    const QByteArray json=R"({"metas":[{"type":"movie","id":"xupertv-local-a","name":"Pelicula de respaldo"},{"type":"series","id":"xupertv-local-b","name":"Serie de respaldo"},{"type":"series","id":"otro-catalogo","name":"Conservar en Descubrir"}]})";
    if(!catalog.open(QIODevice::WriteOnly)||catalog.write(json)!=json.size())return false;
    catalog.close();
    QEventLoop wait;
    QObject::connect(&home,&NovaQtHome::changed,&wait,[&]{
        if(home.discovery().size()==3)wait.quit();
    });
    QTimer::singleShot(3000,&wait,&QEventLoop::quit);
    home.refreshDiscovery(QDir(fixture.path()));
    wait.exec();
    auto* rail=window->findChild<QQuickItem*>("novaHomeMovies");
    if(!rail||!rail->isVisible()||!rail->property("heading").toString().contains("Respaldo XuperTV")||
       !home.moviesBackup()||!home.seriesBackup()||home.serviceConnected()||
       home.movies().size()!=1||home.series().size()!=1)return false;
    home.openSection(2);
    if(home.items().size()!=1||!home.items().first().toMap().value("metadataOnly").toBool()||
       !home.pageTitle().contains("Respaldo XuperTV")||home.playing())return false;
    home.selectPressed();
    auto* title=window->findChild<QQuickItem*>("novaMetadataTitle");
    if(!title||!title->isVisible()||title->property("text").toString()!="Pelicula de respaldo"||
       home.playing())return false;
    home.backPressed();
    home.backPressed();
    return !home.browsing()&&!title->isVisible();
}

int main(int argc,char** argv){
    const bool smokeFullscreen=argc>1&&std::strcmp(argv[1],"--smoke-fullscreen")==0;
    const bool smoke=smokeFullscreen||
                     (argc>1&&std::strcmp(argv[1],"--smoke")==0);
    auto checkpoint=[smoke](const char* message){
        if(!smoke)return;
        std::ofstream report("nova-qt-smoke.log",std::ios::app);
        report<<message<<'\n';
    };
    checkpoint("main_entered");
    QGuiApplication::setHighDpiScaleFactorRoundingPolicy(
        Qt::HighDpiScaleFactorRoundingPolicy::PassThrough);
    QGuiApplication app(argc,argv);
    // Request 4x multisampling on backends that support it. The QML
    // rounded-image masks also have their own antialiased render layers.
    QSurfaceFormat surface=QSurfaceFormat::defaultFormat();
    surface.setSamples(4);
    QSurfaceFormat::setDefaultFormat(surface);
    app.setApplicationName(QStringLiteral("Xuper TV Nova Qt"));
    // Share the same installation-neutral templates and artwork URLs.
    // Existing Windows/SDL player remains an untouched separate EXE.
    QDir::setCurrent(QCoreApplication::applicationDirPath());

    if(argc>1 && std::strcmp(argv[1],"--mpv-window-effects")==0)return novaMpvWindowEffects(app);
#ifdef Q_OS_WIN
    if(app.arguments().contains("--smoke-window-effects")){
        QWindow source;
        source.show();
        auto hwnd=reinterpret_cast<HWND>(source.winId());
        if(!SetPropW(hwnd,L"NovaMpvEffects",reinterpret_cast<HANDLE>(quintptr(7))))return 25;
        auto probe=[&](int mark){
            return QProcess::execute(app.applicationFilePath(),{"--mpv-window-effects",
                QString::number(quintptr(hwnd)),QString::number(app.applicationPid()),QString::number(mark),
                "24","4","2"});
        };
        qunsetenv("NOVA_VEYRA_NATIVE_DLL");
        // Reject any other window; the marked one reaches DLL loading.
        return probe(8)==3 && probe(7)==4 ? 0 : 26;
    }
#endif
    checkpoint("application_ready");
    if(smoke){
        static QTemporaryDir smokeSettings;
        if(!smokeSettings.isValid())return 21;
        QSettings::setPath(QSettings::IniFormat,QSettings::UserScope,smokeSettings.path());
        {
            NovaQtPlayer player;
            if(!player.setVeyraSetting("veyra_fg",0) ||
               !player.setVeyraSetting("veyra_sr_quality",4) ||
               player.setVeyraSetting("veyra_hdr",9))return 22;
        }
        NovaQtPlayer reopened;
        const auto saved=reopened.veyraDefaults();
        if(saved.value("veyra_fg").toBool() || !saved.value("veyra_sr").toBool() ||
           saved.value("veyra_sr_quality").toInt()!=4 || saved.value("veyra_hdr").toBool())
            return 23;
        checkpoint("veyra_defaults_restored");
    }
    // Deterministic IPC integration test. Uses a fake child engine, never a GPU claim.
    if(argc>1 && std::strcmp(argv[1],"--smoke-veyra")==0){
        app.setQuitOnLastWindowClosed(false);
        NovaQtPlayer player;
        const QString mode=qEnvironmentVariable("NOVA_VEYRA_FIXTURE_MODE");
        const bool expectEnd=mode=="ended";
        const bool fallback=mode=="failure" || mode=="crash" || mode=="unpatched" || mode=="native-strict-protected";
        xs::SourceResult source;
        source.ok=true; source.source="test.mp4";
        if(mode=="native-strict-protected")source.headers={{"Content-Auth","synthetic-test-only"}};
        int stage=0;
        QObject::connect(&player,&NovaQtPlayer::finishedPlayback,&app,[&](double position,bool ended){
            if(expectEnd){app.exit(ended && position==120 ? 0 : 15);return;}
            if(!fallback){
                app.exit(stage==2 && position>=41 ? 0 : 11);
            }
        });
        QTimer poll;
        QObject::connect(&poll,&QTimer::timeout,&app,[&]{
            if(expectEnd)return;
            if(fallback){
                if(player.videoWindow() && !player.veyraActive()){
                    if(mode=="native-strict-protected" &&
                       (!player.playbackRoute().contains("cabeceras") ||
                        player.playbackRoute().contains("synthetic-test-only"))){
                        app.exit(24);
                        return;
                    }
                    player.stop();
                    app.quit();
                }
                return;
            }
            if(!player.veyraActive())return;
            if(stage==0){
                if(player.videoWindow() || player.setVeyraSetting("veyra_multiplier",3)){
                    app.exit(12); return;
                }
                if(!player.setVeyraSetting("veyra_fg",1) ||
                   !player.setVeyraSetting("veyra_sr",1) ||
                   !player.setVeyraSetting("veyra_multiplier",4)){
                    app.exit(13); return;
                }
                player.togglePause();
                stage=1;
            }else if(stage==1){
                const auto state=player.veyraState();
                if(state.value("paused").toBool() && state.value("fgEnabled").toBool() &&
                   state.value("srEnabled").toBool() && state.value("fgMultiplier").toInt()==4 &&
                   state.value("position").toDouble()>=41){
                    stage=2;
                    player.stop();
                }
            }
        });
        player.play(source,QStringLiteral("Veyra IPC fixture"),false,42.0);
        poll.start(100);
        QTimer::singleShot(18000,&app,[&]{app.exit(14);});
        return app.exec();
    }
    const bool testRife=argc>1 && std::strcmp(argv[1],"--smoke-rife-fullscreen")==0;
    if(testRife || (argc>1 && std::strcmp(argv[1],"--smoke-video-fullscreen")==0)){
        NovaQtPlayer player;
        xs::SourceResult source;
        source.ok=true;
        source.source="test.mp4";
        player.play(source,QStringLiteral("Nova fullscreen test"),false);
        QTimer poll;
        int stage=0, moving=0;
        bool requested=false;
        QImage previous;
        QObject::connect(&poll,&QTimer::timeout,&app,[&]{
            auto* window=player.videoWindow();
            if(!window || !player.playing()){app.exit(4);return;}
            if((window->visibility()==QWindow::FullScreen)!=(stage==1))return;
            const auto size=window->size();
            const auto image=window->screen()->grabWindow(window->winId(),size.width()/2-64,
                size.height()/2-48,128,96).toImage();
            if(!image.isNull() && !previous.isNull() && image!=previous)++moving;
            previous=image;
            if(testRife && moving>=3 && !requested){
                player.requestQuality(4);
                if(!player.requestMotion(2)){app.exit(6);return;}
                requested=true;
                moving=0;
                return;
            }
            if(testRife){
                const QRegularExpression fps(QStringLiteral("FPS estimados tras filtro: ([0-9.]+)"));
                const double rate=fps.match(player.diagnostics()).captured(1).toDouble();
                if(rate<46 || rate>50)return;
            }
            if(moving<3)return;
            std::fprintf(stderr,"Moving video verified in stage %d\\n",stage);
            if(++stage==3){app.quit();return;}
            player.toggleFullscreen();
            previous=QImage();
            moving=0;
        });
        poll.start(250);
        QTimer::singleShot(testRife?90000:25000,&app,[&]{std::fprintf(stderr,"%s\\n",player.diagnostics().toUtf8().constData());app.exit(5);});
        return app.exec();
    }
    NovaQtHome home;
    QQmlApplicationEngine engine;
    // windeployqt puts importable modules beside this executable in /qml.
    // MSYS2's Qt may otherwise keep an absolute build-machine QML path.
    const QString portableQml=QDir(QCoreApplication::applicationDirPath())
                                  .absoluteFilePath(QStringLiteral("qml"));
    engine.addImportPath(portableQml);
    checkpoint(QFile::exists(QDir(portableQml).filePath(
               QStringLiteral("QtQuick/qmldir")))?
               "qtquick_module_present":"qtquick_module_missing");
    engine.rootContext()->setContextProperty(QStringLiteral("novaHome"),&home);
    QObject::connect(&engine,&QQmlEngine::warnings,&engine,
                     [smoke](const QList<QQmlError>& warnings){
        for(const auto& warning:warnings){
            const QByteArray message=warning.toString().toUtf8();
            std::fprintf(stderr,"NOVA_QML: %s\n",message.constData());
            if(smoke){
                std::ofstream report("nova-qt-smoke.log",std::ios::app);
                report<<"QML_ERROR "<<message.constData()<<'\n';
            }
        }
    });
    checkpoint(QFile::exists(QStringLiteral(":/ui/novaqt/Main.qml"))?
               "qml_resource_present":"qml_resource_missing");
    checkpoint("qml_load_begin");
    engine.load(QUrl(QStringLiteral("qrc:/ui/novaqt/Main.qml")));
    checkpoint("qml_load_end");
    if(engine.rootObjects().isEmpty()){
        std::fputs("NOVA_QT: Could not load QML home.\n",stderr);
        return 2;
    }
    auto* window=qobject_cast<QQuickWindow*>(engine.rootObjects().first());
    if(!window){
        std::fputs("NOVA_QT: QML did not create a native Qt Quick window.\n",stderr);
        return 2;
    }
    home.setWindow(window);
    if(smokeFullscreen){
        // Test responsive maximized-window layout without any real display.
        // The Qt offscreen platform provides a deterministic scene geometry.
        QObject* window=engine.rootObjects().front();
        // Notflix intentionally places the first rail at 72% of the viewport.
        // Check all supported sizes against the new layout contract, rather
        // than the old compact Nova banner's 460-580 px clamp.
        struct LayoutCase {int width,height,expectedRows;};
        double previousRows=0;
        for(const auto& layout:{LayoutCase{900,620,446},
                                LayoutCase{1280,800,576},
                                LayoutCase{1920,1080,778}}){
            window->setProperty("width",layout.width);
            window->setProperty("height",layout.height);
            QCoreApplication::processEvents();
            const double rowsTop=window->property("homeRowsTop").toDouble();
            const double fadeBottom=window->property("backdropBottom").toDouble();
            const double viewport=window->property("height").toDouble();
            // Keep at least a quarter of the viewport available to browse.
            // The dark fade must extend precisely 85px into the first rail.
            if(viewport!=layout.height ||
               rowsTop<layout.expectedRows-1||rowsTop>layout.expectedRows+1||
               rowsTop<=previousRows||viewport-rowsTop<viewport*0.25||
               fadeBottom<rowsTop+84||fadeBottom>rowsTop+86){
                std::fprintf(stderr,
                             "NOVA_FULLSCREEN_LAYOUT_FAIL %dx%d rows=%.1f expected=%d fade=%.1f viewport=%.1f\n",
                             layout.width,layout.height,rowsTop,layout.expectedRows,fadeBottom,viewport);
                return 3;
            }
            previousRows=rowsTop;
            std::fprintf(stderr,"NOVA_NOTFLIX_LAYOUT_OK %dx%d rows=%.1f fade=%.1f\n",
                         layout.width,layout.height,rowsTop,fadeBottom);
        }
        QObject* featured=window->findChild<QObject*>(
            QStringLiteral("novaFeaturedTitle"));
        if(!featured||featured->property("text").toString().trimmed().isEmpty()||
           featured->property("text").toString()==QStringLiteral("XUPER TV")){
            std::fputs("NOVA_FEATURED_TITLE_FAIL\n",stderr);
            return 4;
        }
        checkpoint("fullscreen_layout_and_featured_title_passed");
        if(!smokeDiscovery(home,window)){
            std::fputs("NOVA_DISCOVERY_NAVIGATION_FAIL\n",stderr);
            return 27;
        }
        std::puts("NOVA_DISCOVERY_NAVIGATION_OK");
        if(!smokeXuperBackup(home,window)){
            std::fputs("NOVA_XUPER_BACKUP_FAIL\n",stderr);return 28;
        }
        std::puts("NOVA_XUPER_BACKUP_OK");
    }
    if(smoke){
        QTimer::singleShot(1000,&app,[&app,&checkpoint](){
            checkpoint("timer_fired");
            std::puts("NOVA_QT_SMOKE_OK");
            app.quit();
        });
    }else home.refresh();
    checkpoint("event_loop_begin");
    const int code=app.exec();
    checkpoint("event_loop_end");
    return code;
}
