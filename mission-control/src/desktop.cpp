#include "mission.h"
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QPainter>
#include <QPainterPath>
#include <QRandomGenerator>
#include <QtMath>

namespace {
const QColor gold("#ffbc76");
QColor fade(QColor c, double a) {
  c.setAlphaF(qBound(0., a, 1.));
  return c;
}
void tag(QPainter *p, QPointF at, QString value, QColor c, int px = 14) {
  QFont f("DejaVu Sans");
  f.setPixelSize(px);
  f.setWeight(QFont::DemiBold);
  p->setFont(f);
  auto bounds = QFontMetricsF(f).boundingRect(value).translated(at).adjusted(
      -6, -4, 6, 4);
  p->setPen(Qt::NoPen);
  p->setBrush(QColor(1, 10, 23, 170));
  p->drawRoundedRect(bounds, 4, 4);
  p->setPen(c);
  p->drawText(at, value);
}
void station(QPainter *p, QPointF pt, int index, QColor ink, double scale) {
  p->save();
  p->translate(pt);
  p->rotate(-26);
  p->scale(scale, scale);
  QRadialGradient glow(0, 0, 32);
  glow.setColorAt(0, fade(ink, .65));
  glow.setColorAt(1, Qt::transparent);
  p->setPen(Qt::NoPen);
  p->setBrush(glow);
  p->drawEllipse(QPointF(), 32, 32);
  p->setBrush(ink);
  p->setPen(QPen(QColor("#061524"), 1));
  p->drawRect(QRectF(-15, -1.7, 30, 3.4));
  p->drawRoundedRect(QRectF(-3, -6, 6, 12), 2, 2);
  for (int side : {-1, 1})
    for (int j = 0; j < (index ? 1 : 2); ++j)
      p->drawRect(QRectF(side * (7 + 6 * j) - 2.7, -9, 5.4, 18));
  p->restore();
}
} // namespace
void Mission::loadSample() {
  QFile f(":/assets/nashville.json");
  if (!f.open(QIODevice::ReadOnly))
    return;
  frame = QJsonDocument::fromJson(f.readAll()).object();
  sample = true;
  m_centreLongitude = -64;
  syncAnimationTimer();
  emit briefingChanged();
  update();
}
QVariantMap Mission::briefing() const {
  if (!feedFresh())
    return {};
  auto d = frame.toVariantMap();
  QVariantList objects;
  for (int i = 0; i < 2; ++i) {
    auto s = liveStation(i);
    if (!s.isEmpty())
      objects << s.toVariantMap();
  }
  d["stations"] = objects;
  d.remove("satellites");
  return d;
}

// Light the equirectangular map once per minute. Rotation moves the camera,
// never the Sun relative to the ground. ITRS axes are Greenwich, 90 E, north.
void Mission::shadeEarth() {
  auto sun = frame["sunlight"].toArray();
  if (!feedFresh() || sun.size() != 3) {
    if (!daylight.isNull() && sunMinute != -1) {
      texture = daylight;
      paintedLongitude = NAN;
      sunMinute = -1;
    }
    return;
  }
  auto minute =
      QDateTime::fromString(frame["generated"].toString(), Qt::ISODate)
          .toSecsSinceEpoch() /
      60;
  if (minute == sunMinute)
    return;
  if (daylight.isNull()) {
    daylight = texture;
    night = QImage(":/assets/night.jpg")
                .scaled(texture.size(), Qt::IgnoreAspectRatio,
                        Qt::SmoothTransformation)
                .convertToFormat(QImage::Format_RGB32);
  }
  if (night.isNull() || daylight.isNull())
    return;
  texture.detach();
  sunMinute = minute;
  paintedLongitude = NAN;
  QVector<double> equator(texture.width());
  for (int x = 0; x < equator.size(); ++x) {
    double lon = 2 * M_PI * ((x + .5) / texture.width() - .5);
    equator[x] = cos(lon) * sun[0].toDouble() + sin(lon) * sun[1].toDouble();
  }
  for (int y = 0; y < texture.height(); ++y) {
    double lat = M_PI * (.5 - (y + .5) / texture.height()), a = cos(lat),
           b = sin(lat) * sun[2].toDouble();
    auto out = reinterpret_cast<QRgb *>(texture.scanLine(y));
    auto day = reinterpret_cast<const QRgb *>(daylight.constScanLine(y));
    auto dark = reinterpret_cast<const QRgb *>(night.constScanLine(y));
    for (int x = 0; x < texture.width(); ++x) {
      double z = a * equator[x] + b, t = qBound(0., (z + .105) / .21, 1.);
      t = t * t * (3 - 2 * t);
      double l = t * (.53 + .55 * sqrt(qMax(0., z))), n = (1 - t) * 1.32;
      auto mix = [&](int d, int v, double tint) {
        return qMin(255, int(d * l + v * n + tint * (1 - t)));
      };
      out[x] = qRgb(mix(qRed(day[x]), qRed(dark[x]), 2),
                    mix(qGreen(day[x]), qGreen(dark[x]), 7),
                    mix(qBlue(day[x]), qBlue(dark[x]), 17));
    }
  }
}
void Mission::desktopEarth(QPainter *p) {
  double r = qMin(width(), height()) * .436;
  QPointF center(width() / 2, height() / 2);
  QRadialGradient halo(center, 1.14 * r);
  halo.setColorAt(.83, Qt::transparent);
  halo.setColorAt(.865, QColor(100, 205, 255, 210));
  halo.setColorAt(.878, QColor(34, 154, 255, 170));
  halo.setColorAt(.90, QColor(20, 113, 255, 56));
  halo.setColorAt(1, Qt::transparent);
  p->fillRect(boundingRect(), halo);
  shadeEarth();
  bakeGlobe();
  QRectF disc(center - QPointF(r, r), QSizeF(r * 2, r * 2));
  p->drawImage(disc, globe);
  QRadialGradient limb(center, r);
  limb.setColorAt(.67, Qt::transparent);
  limb.setColorAt(.95, QColor(18, 79, 142, 49));
  limb.setColorAt(1, QColor(79, 184, 255, 149));
  p->setBrush(limb);
  p->setPen(QPen(QColor(136, 224, 255, 180), 1.6));
  p->drawEllipse(disc);
  if (!feedFresh() || !overlay)
    return;
  double z;
  auto home = frame["observer"].toObject();
  auto h = globePoint(home["lon"].toDouble(), home["lat"].toDouble(), center, r,
                      1, &z);
  if (z > 0) {
    p->setBrush(Qt::white);
    p->setPen(QPen(QColor("#04203b"), 1));
    p->drawEllipse(h, 4, 4);
    p->setBrush(Qt::NoBrush);
    p->setPen(accent);
    p->drawEllipse(h, 9, 9);
  }
  for (int i = 1; i >= 0; --i) {
    auto sat = liveStation(i);
    if (sat.isEmpty() || (overlay > 1 && overlay != 2 + i))
      continue;
    QColor ink = i ? gold : accent;
    QPainterPath track;
    bool first = true;
    for (auto v : sat["groundTrack"].toArray()) {
      auto a = v.toArray();
      auto pt = globePoint(a[0].toDouble(), a[1].toDouble(), center, r, 1, &z);
      if (z < 0) {
        first = true;
        continue;
      }
      if (first)
        track.moveTo(pt);
      else
        track.lineTo(pt);
      first = false;
    }
    p->setBrush(Qt::NoBrush);
    for (double w : {7., 2.}) {
      p->setPen(QPen(fade(ink, w > 2 ? .16 : .94), w));
      p->drawPath(track);
    }
    auto pt = globePoint(sat["lon"].toDouble(), sat["lat"].toDouble(), center,
                         r, 1, &z);
    if (z <= 0)
      continue;
    station(p, pt, i, ink, qBound(.65, r / 310., 1.4));
    tag(p, {qBound(10., pt.x() + 18, width() - 104), pt.y() - 18},
        i ? "TIANGONG" : "ISS", ink);
  }
}

void Mission::horizon(QPainter *p) {
  double w = width(), h = height(), base = h * .815,
         scale = qMax(w / 300., qMin(w / 144., h / 82.));
  if (!feedFresh())
    return;
  auto chart = frame["chart"].toObject();
  double sun = chart["sunAltitude"].toDouble(-90);
  double day = qBound(0., (sun + 7) / 17., 1.),
         dusk = qBound(0., 1 - abs(sun + 6) / 16., 1.);
  auto point = [&](double az, double alt) {
    return QPointF(w / 2 + std::remainder(az - facing, 360.) * scale,
                   base - alt * scale);
  };
  auto at = [&](QJsonObject o) {
    return point(o["az"].toDouble(), o["el"].toDouble());
  };
  QLinearGradient sky(0, 0, 0, base);
  sky.setColorAt(0, QColor("#030818"));
  sky.setColorAt(.55, QColor("#0a1f40"));
  sky.setColorAt(1, QColor("#295276"));
  p->fillRect(boundingRect(), sky);
  QLinearGradient warm(0, 0, 0, base);
  warm.setColorAt(0, Qt::transparent);
  warm.setColorAt(.66, fade(QColor("#76558f"), dusk * .64));
  warm.setColorAt(.89, fade(QColor("#ed8586"), dusk * .9));
  warm.setColorAt(1, fade(QColor("#ffbc77"), dusk));
  p->fillRect(boundingRect(), warm);
  QLinearGradient blue(0, 0, 0, base);
  blue.setColorAt(0, fade(QColor("#0b4e92"), day));
  blue.setColorAt(1, fade(QColor("#87c7e2"), day));
  p->fillRect(boundingRect(), blue);
  QRadialGradient sunset(point(chart["sunAzimuth"].toDouble(), sun), h * .87);
  sunset.setColorAt(0, fade(QColor("#ffcd83"), dusk));
  sunset.setColorAt(1, Qt::transparent);
  p->fillRect(boundingRect(), sunset);
  double darkness = qBound(0., -sun / 12., 1.);
  if (atmosphere && sun < 0) {
    static const QImage backdrop(":/assets/dusk.png");
    p->save();
    p->setOpacity(darkness * .54);
    p->drawImage(QRectF(0, 0, w, base), backdrop,
                 QRectF(0, 0, backdrop.width(), 623));
    p->restore();
  }
  QMap<int, QPointF> catalogue;
  p->setPen(Qt::NoPen);
  for (auto v : chart["stars"].toArray()) {
    auto s = v.toObject();
    if (!s["clear"].toBool())
      continue;
    auto pos = at(s);
    catalogue[s["id"].toInt()] = pos;
    double r = qBound(.45, 2.5 - s["mag"].toDouble() * .45, 3.2) *
               qBound(.85, h / 800, 1.6);
    p->setBrush(fade(QColor("#e0f4ff"), darkness * qMin(1., r * .77)));
    p->drawEllipse(pos, r, r);
    if (r > 1.6) {
      QRadialGradient glow(pos, r * 6);
      glow.setColorAt(0, fade(QColor("#84caff"), .5 * darkness));
      glow.setColorAt(1, Qt::transparent);
      p->setBrush(glow);
      p->drawEllipse(pos, r * 6, r * 6);
    }
  }
  if (lines) {
    p->setPen(QPen(fade(accent, .29 * darkness), 1.1));
    for (auto v : chart["lines"].toArray()) {
      auto s = v.toObject();
      int a = s["a"].toInt(), b = s["b"].toInt();
      if (catalogue.contains(a) && catalogue.contains(b) &&
          abs(catalogue[a].x() - catalogue[b].x()) < 160 * scale)
        p->drawLine(catalogue[a], catalogue[b]);
    }
  }
  if (atmosphere) {
    QRandomGenerator gen(375);
    for (int n = 0; n < 44; ++n) {
      QPointF loc(gen.generateDouble() * w,
                  base - h * (.06 + gen.generateDouble() * .36));
      p->save();
      p->translate(loc);
      p->scale(1, .09);
      QRadialGradient haze(QPointF(), h * .35);
      haze.setColorAt(0, QColor(255, 199, 189, 16));
      haze.setColorAt(1, Qt::transparent);
      p->fillRect(QRectF(-h, -h, 2 * h, 2 * h), haze);
      p->restore();
    }
  }
  for (auto v : chart["objects"].toArray()) {
    auto o = v.toObject();
    if (!o["clear"].toBool())
      continue;
    auto pt = at(o);
    auto title = o["name"].toString();
    bool lunar = title == "Moon";
    double r = (lunar || title == "Sun") ? h * .024 : 3;
    p->setPen(Qt::NoPen);
    p->setBrush(gold);
    p->drawEllipse(pt, r, r);
    if (lunar) {
      p->setBrush(QColor("#263653"));
      p->drawEllipse(pt, r, r);
      p->setPen(QPen(QColor("#fff4ce"), 1.1));
      double phase =
          qDegreesToRadians(frame["moon"].toObject()["angle"].toDouble());
      for (int y = -int(r); y <= int(r); ++y) {
        double dx = sqrt(r * r - y * y) * (sin(phase) > 0 ? 1 : -1);
        p->drawLine(pt + QPointF(dx, y), pt + QPointF(dx * cos(phase), y));
      }
    }
    tag(p, pt + QPointF(r + 9, -7), title, Qt::white);
  }
  auto profile = chart["horizon"].toArray();
  auto limit = [&](double x) {
    int a = (qRound(facing + (x - w / 2) / scale) % 360 + 360) % 360;
    return profile.size() == 360 ? profile[a].toDouble() : 0.;
  };
  if (overlay)
    for (int i = 0; i < 2; ++i) {
      auto sat = liveStation(i);
      if (!sat["clear"].toBool() || (overlay > 1 && overlay != 2 + i))
        continue;
      QColor c = i ? gold : accent;
      QPainterPath path;
      bool first = true;
      for (auto v : sat["path"].toArray()) {
        auto o = v.toObject();
        auto pt = at(o);
        if (o["el"].toDouble() < limit(pt.x())) {
          first = true;
          continue;
        }
        if (first || abs(path.currentPosition().x() - pt.x()) > scale * 160)
          path.moveTo(pt);
        else
          path.lineTo(pt);
        first = false;
      }
      p->setBrush(Qt::NoBrush);
      p->setPen(QPen(c, 1.7, Qt::DashLine));
      p->drawPath(path);
      auto pt = at(sat);
      if (sample && sat["path"].toArray().size() == 25) {
        // Replay the labelled example along its calculated five-second samples.
        auto steps = sat["path"].toArray();
        double t = fmod(6 + m_elapsed / 5., 24.);
        int k = int(t);
        pt = at(steps[k].toObject()) * (1 - (t - k)) +
             at(steps[k + 1].toObject()) * (t - k);
      }
      station(p, pt, i, c, 1.05);
      tag(p, pt + QPointF(17, -20), i ? "TIANGONG" : "ISS", c);
    }
  // The actual skyline is the upper boundary. Decorative ridges stay below it.
  p->setBrush(Qt::NoBrush);
  for (int layer = 0; layer < 5; layer++) {
    QPainterPath ridge;
    ridge.moveTo(0, h);
    for (int x = 0; x <= w + 2; x += 2) {
      double terrain = 0;
      for (int k = 1; k <= 64; k *= 2)
        terrain += sin(k * x * .009 + layer * 18.2 + sin(x * .001) * k) / k;
      ridge.lineTo(x, base - scale * limit(x) +
                          (layer ? (.024 + terrain * .011) * layer * h : 0));
    }
    ridge.lineTo(w, h);
    ridge.closeSubpath();
    p->fillPath(ridge,
                QColor(34 - 8 * layer, 50 - 10 * layer, 80 - 15 * layer));
    if (!layer) {
      p->setPen(QPen(fade(accent, .68), 1.2));
      p->drawPath(ridge);
    }
  }
  p->setPen(fade(Qt::white, .68));
  for (int i = -175; i <= 175; i += 5) {
    double x = w / 2 + scale * i;
    p->drawLine(QPointF(x, base + 10), QPointF(x, base + (i % 15 ? 15 : 23)));
    if (i % 30 == 0 && x > 50 && x < w - 50)
      tag(p, {x - 17, base + qMin(42., h * .063)},
          QString::number((facing + i + 360) % 360) + "°",
          i ? Qt::white : accent, 12);
  }
}
