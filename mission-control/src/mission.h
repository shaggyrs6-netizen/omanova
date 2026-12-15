#pragma once
#include <QQuickPaintedItem>
#include <QTimer>
#include <QElapsedTimer>
#include <QImage>
#include <QProcess>
#include <QLocalSocket>
#include <QJsonObject>
#include <QVariantMap>
#include <QDateTime>
#include <limits>
class Mission : public QQuickPaintedItem {
 Q_OBJECT
 Q_PROPERTY(QVariantMap options READ options NOTIFY optionsChanged)
 Q_PROPERTY(QVariantMap briefing READ briefing NOTIFY briefingChanged)
 Q_PROPERTY(bool suspended READ wallpaperSuspended NOTIFY briefingChanged)
 Q_PROPERTY(bool shaderAvailable READ shaderAvailable CONSTANT)
 Q_PROPERTY(bool accelerated MEMBER accelerated NOTIFY styleChanged)
 Q_PROPERTY(QVariantList tracks READ tracks NOTIFY tracksChanged)
 Q_PROPERTY(double longitude READ viewLongitude NOTIFY changed)
 Q_PROPERTY(int style MEMBER style NOTIFY styleChanged)
 Q_PROPERTY(QColor accent MEMBER accent NOTIFY optionsChanged)
 Q_PROPERTY(int facing MEMBER facing NOTIFY styleChanged)
 Q_PROPERTY(int overlay MEMBER overlay NOTIFY styleChanged)
 Q_PROPERTY(bool lines MEMBER lines NOTIFY styleChanged)
 Q_PROPERTY(bool atmosphere MEMBER atmosphere NOTIFY styleChanged)
 Q_PROPERTY(bool paused READ paused WRITE setPaused NOTIFY changed)
 Q_PROPERTY(bool reduced READ reduced WRITE setReduced NOTIFY changed)
 Q_PROPERTY(bool trails READ trails WRITE setTrails NOTIFY changed)
 Q_PROPERTY(int selection READ selection WRITE setSelection NOTIFY changed)
 Q_PROPERTY(int view READ view WRITE setView NOTIFY changed)
 Q_PROPERTY(double elapsed READ elapsed NOTIFY changed)
 Q_PROPERTY(QString detail READ detail NOTIFY changed)
 Q_PROPERTY(bool live READ live NOTIFY changed)
 Q_PROPERTY(bool feedFresh READ feedFresh NOTIFY changed)
 Q_PROPERTY(QString feedStatus READ feedStatus NOTIFY changed)
 Q_PROPERTY(QVariantMap liveData READ liveData NOTIFY changed)
public:
 QVariantMap options() const {return prefs;}
 QVariantMap briefing() const;
 void loadSample();
 bool checkSampleMotion();
 bool shaderAvailable() const;
 bool accelerated=false;
 QVariantList tracks() const;
 int style=-1, facing=180, overlay=1;
 QColor accent=QColor("#64ecff");
 bool lines=true, atmosphere=true;
 Mission(QQuickItem *parent=nullptr);
 ~Mission() override;
 bool live()const{return m_live;}
 bool feedFresh()const;
 QString feedStatus()const;
 QVariantMap liveData()const{return frame.toVariantMap();}
 void startLive(QString runtime,QString bridge,QString state);
 void applyFrame(QJsonObject data);
 void configureWallpaperPower(const QString &config, const QString &supplies = "/sys/class/power_supply");
 void watchWallpaperDisplay(const QString &socketPath, const QString &outputName);
 bool wallpaperSuspended() const { return m_wallpaperSuspended; }
 bool livePolling() const { return refresh.isActive(); }
 int wallpaperFrameRate() const { return m_wallpaperRate; }
 bool animationRunning() const { return timer.isActive(); }
 bool paused()const{return m_paused;} bool reduced()const{return m_reduced;} bool trails()const{return m_trails;}
 int selection()const{return m_selection;} int view()const{return m_view;} double elapsed()const{return m_elapsed;}
 void setPaused(bool);void setReduced(bool);void setTrails(bool);void setSelection(int);void setView(int);
 QString detail()const;
 void paint(QPainter*)override;
 Q_INVOKABLE void reset();
signals:void changed();
 void optionsChanged();
 void briefingChanged();
 void styleChanged();
 void tracksChanged();
protected:void mousePressEvent(QMouseEvent*)override;
private:
 bool m_paused=false,m_reduced=false,m_trails=true;int m_selection=0,m_view=0;double m_elapsed=0,m_centreLongitude=-76.;
 bool m_live=false;QJsonObject frame;QProcess helper;QTimer refresh,timeout;QByteArray pending;QString runtimePath,bridgePath,statePath;
 void poll();
 QJsonObject priorStations[2];
 qint64 previousEpoch=0, frameEpoch=0, receivedAt=0;
 bool hasSkyMotion() const;

 QVariantMap prefs;
 QImage night, daylight;
 qint64 sunMinute=-1;
 void shadeEarth();
 void desktopEarth(QPainter*);
 void horizon(QPainter*);
 bool sample=false;
 QTimer freshness;
 void refreshWallpaperPower();
 void syncAnimationTimer();
 void queryWallpaperDisplay();
 void readWallpaperDisplay();
 void setWallpaperSuspended(bool off);
 QTimer powerTimer;
 QLocalSocket displaySocket;
 QString displaySocketPath, displayOutput;
 QByteArray displayReply;
 bool m_wallpaperSuspended = false, discardDisplayFrame = false;
 QString powerConfig, powerSupplies;
 int m_wallpaperRate = -1;
 QJsonObject liveStation(int i)const;
 QPointF skyPoint(double az,double el,const QRectF&r)const;
 QPointF globePoint(double lon,double lat,const QPointF&center,double r,double scale,double *front=nullptr)const;
 double viewLongitude()const;
 void drawLiveSky(QPainter*,QRectF);void drawLiveEarth(QPainter*,QRectF);
 QTimer timer;QElapsedTimer clock;QImage texture,globe;QVector<QPointF> stars;QVector<double> sizes;
 struct GlobePixel {int destination,row;float column,light,rim;};
 QVector<GlobePixel> globeProjection;
 double paintedLongitude=std::numeric_limits<double>::quiet_NaN();
 QRectF skyRect,earthRect;QVector<QPointF> hits;
 QPointF satellite(int,double,const QRectF&)const;
 void drawSky(QPainter*,QRectF);void drawEarth(QPainter*,QRectF);void prepareGlobe();void bakeGlobe();
};

// A fixed texture. The scene graph moves it without re-rasterising its panels.
class StationIcon : public QQuickPaintedItem {
 Q_OBJECT
 Q_PROPERTY(int stationId MEMBER stationId NOTIFY designChanged)
 Q_PROPERTY(QColor ink MEMBER ink NOTIFY designChanged)
public:
 StationIcon() { setAntialiasing(true); connect(this,&StationIcon::designChanged,this,[this]{update();}); }
 int stationId=0;
 QColor ink;
 void paint(QPainter *p) override;
signals:
 void designChanged();
};
